#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>
#include <d3d9.h>
#include <d3d11.h>
#include <dxgi1_2.h>
#include <wrl/client.h>
#include <cstdio>
#include <cstring>
#include <cwchar>

using Microsoft::WRL::ComPtr;

namespace
{
constexpr UINT width = 600, height = 152;
constexpr wchar_t windowClass[] = L"W76PresentationIsolation";
constexpr float clearColor[]{34.0f / 255, 85.0f / 255, 204.0f / 255, 1};
constexpr D3D_FEATURE_LEVEL levels[]{D3D_FEATURE_LEVEL_11_0, D3D_FEATURE_LEVEL_10_1,
    D3D_FEATURE_LEVEL_10_0, D3D_FEATURE_LEVEL_9_3, D3D_FEATURE_LEVEL_9_2, D3D_FEATURE_LEVEL_9_1};

enum class Chain { legacy, modern, d3d9 };
struct Mode {
    const char* name;
    Chain chain;
    D3D_DRIVER_TYPE driver;
    bool readback;
};

constexpr Mode modes[]{
    {"legacy-hardware-direct",   Chain::legacy, D3D_DRIVER_TYPE_HARDWARE, false},
    {"legacy-hardware-readback", Chain::legacy, D3D_DRIVER_TYPE_HARDWARE, true},
    {"legacy-warp-direct",       Chain::legacy, D3D_DRIVER_TYPE_WARP, false},
    {"legacy-warp-readback",     Chain::legacy, D3D_DRIVER_TYPE_WARP, true},
    {"modern-hardware-direct",   Chain::modern, D3D_DRIVER_TYPE_HARDWARE, false},
    {"modern-hardware-readback", Chain::modern, D3D_DRIVER_TYPE_HARDWARE, true},
    {"modern-warp-direct",       Chain::modern, D3D_DRIVER_TYPE_WARP, false},
    {"modern-warp-readback",     Chain::modern, D3D_DRIVER_TYPE_WARP, true},
    {"d3d9",                   Chain::d3d9, D3D_DRIVER_TYPE_HARDWARE, false},
};

enum class Readback { not_run, pass, fail };

struct FrameResult {
    bool api = false;
    Readback pixels = Readback::not_run;
};

struct State {
    const Mode& mode;
    FrameResult frame;
};

bool result(const char* stage, HRESULT hr)
{
    std::printf("API stage=%s hr=0x%08lx success=%d\n", stage, static_cast<unsigned long>(hr), SUCCEEDED(hr));
    return SUCCEEDED(hr);
}

template<class Fn>
Fn systemExport(const wchar_t* dll, const char* name)
{
    wchar_t path[MAX_PATH]{};
    const UINT length = GetSystemDirectoryW(path, MAX_PATH);
    if (!length || length + 1 + std::wcslen(dll) >= MAX_PATH)
    {
        std::printf("LOADER export=%s system_path_unavailable=1 error=%lu\n", name, GetLastError());
        return nullptr;
    }
    path[length] = L'\\';
    std::wcscpy(path + length + 1, dll);
    const bool secureFlags = GetProcAddress(GetModuleHandleW(L"kernel32.dll"), "SetDefaultDllDirectories") != nullptr;
    const HMODULE module = LoadLibraryExW(path, nullptr,
        secureFlags ? LOAD_LIBRARY_SEARCH_SYSTEM32 : LOAD_WITH_ALTERED_SEARCH_PATH);
    const FARPROC proc = module ? GetProcAddress(module, name) : nullptr;
    const DWORD error = proc ? ERROR_SUCCESS : GetLastError();
    wchar_t loaded[MAX_PATH]{};
    char printable[MAX_PATH * 3]{};
    if (module)
        GetModuleFileNameW(module, loaded, MAX_PATH);
    WideCharToMultiByte(CP_UTF8, 0, module ? loaded : path, -1, printable, sizeof(printable), nullptr, nullptr);
    std::printf("LOADER export=%s found=%d error=%lu path=\"%s\"\n", name, proc != nullptr, error, printable);
    return reinterpret_cast<Fn>(reinterpret_cast<INT_PTR>(proc));
}

void environment()
{
    OSVERSIONINFOW os{};
    os.dwOSVersionInfoSize = sizeof(os);
    if (GetVersionExW(&os))
        std::printf("ENV version=%lu.%lu.%lu process_bits=%u\n", os.dwMajorVersion, os.dwMinorVersion,
            os.dwBuildNumber, static_cast<unsigned>(sizeof(void*) * 8));
    HDC dc = GetDC(nullptr);
    std::printf("ENV monitors=%d screen=%dx%d aware=%d dpi=%d,%d remote=%d\n",
        GetSystemMetrics(SM_CMONITORS), GetSystemMetrics(SM_CXSCREEN), GetSystemMetrics(SM_CYSCREEN),
        IsProcessDPIAware(), dc ? GetDeviceCaps(dc, LOGPIXELSX) : 0,
        dc ? GetDeviceCaps(dc, LOGPIXELSY) : 0, GetSystemMetrics(SM_REMOTESESSION));
    if (dc)
        ReleaseDC(nullptr, dc);
    using Composition = HRESULT (WINAPI*)(BOOL*);
    const auto composition = systemExport<Composition>(L"dwmapi.dll", "DwmIsCompositionEnabled");
    BOOL enabled = FALSE;
    if (composition && result("DwmIsCompositionEnabled", composition(&enabled)))
        std::printf("ENV composition=%d\n", enabled);
}

bool stagingReadback(ID3D11Device* device, ID3D11DeviceContext* context, ID3D11Texture2D* source)
{
    D3D11_TEXTURE2D_DESC desc{};
    source->GetDesc(&desc);
    if (desc.Width != width || desc.Height != height || desc.Format != DXGI_FORMAT_B8G8R8A8_UNORM
        || desc.SampleDesc.Count != 1 || desc.MipLevels != 1 || desc.ArraySize != 1)
    {
        std::puts("READBACK status=unexpected-buffer");
        return false;
    }
    desc.Usage = D3D11_USAGE_STAGING;
    desc.BindFlags = 0;
    desc.CPUAccessFlags = D3D11_CPU_ACCESS_READ;
    desc.MiscFlags = 0;
    ComPtr<ID3D11Texture2D> staging;
    if (!result("CreateTexture2D.staging", device->CreateTexture2D(&desc, nullptr, staging.GetAddressOf())))
        return false;
    context->CopyResource(staging.Get(), source);
    std::puts("READBACK CopyResource=issued");
    D3D11_MAPPED_SUBRESOURCE map{};
    if (!result("Map.staging", context->Map(staging.Get(), 0, D3D11_MAP_READ, 0, &map)))
        return false;
    constexpr UINT points[][2]{{0, 0}, {width - 1, 0}, {width / 2, height / 2},
        {0, height - 1}, {width - 1, height - 1}};
    constexpr int expected[]{204, 85, 34, 255};
    bool okay = map.pData && map.RowPitch >= width * 4;
    if (okay)
    {
        for (const auto& point : points)
        {
            const auto* pixel = static_cast<const unsigned char*>(map.pData)
                + point[1] * map.RowPitch + point[0] * 4;
            std::printf("PIXEL x=%u y=%u bgra=%u,%u,%u,%u\n", point[0], point[1],
                static_cast<unsigned>(pixel[0]), static_cast<unsigned>(pixel[1]),
                static_cast<unsigned>(pixel[2]), static_cast<unsigned>(pixel[3]));
            for (unsigned i = 0; i < ARRAYSIZE(expected); ++i)
            {
                const int difference = static_cast<int>(pixel[i]) - expected[i];
                okay &= difference >= -1 && difference <= 1;
            }
        }
    }
    context->Unmap(staging.Get(), 0);
    std::printf("READBACK status=%s\n", okay ? "PASS" : "FAIL");
    return okay;
}

struct Frame11 {
    // Retain the presenting objects until the operator records the frame.
    ComPtr<ID3D11Device> device;
    ComPtr<IDXGISwapChain> legacy;
    ComPtr<IDXGISwapChain1> modern;

    bool createChain(HWND hwnd, Chain chain, IDXGIAdapter* adapter)
    {
        if (chain == Chain::modern)
        {
            ComPtr<IDXGIFactory2> factory;
            if (!result("GetParent.IDXGIFactory2", adapter->GetParent(IID_PPV_ARGS(factory.GetAddressOf()))))
                return false;
            DXGI_SWAP_CHAIN_DESC1 desc{};
            desc.Width = width;
            desc.Height = height;
            desc.Format = DXGI_FORMAT_B8G8R8A8_UNORM;
            desc.SampleDesc.Count = 1;
            desc.BufferUsage = DXGI_USAGE_RENDER_TARGET_OUTPUT;
            desc.BufferCount = 2;
            desc.Scaling = DXGI_SCALING_STRETCH;
            desc.SwapEffect = DXGI_SWAP_EFFECT_DISCARD;
            return result("CreateSwapChainForHwnd", factory->CreateSwapChainForHwnd(
                device.Get(), hwnd, &desc, nullptr, nullptr, modern.GetAddressOf()));
        }

        ComPtr<IDXGIFactory> factory;
        if (!result("GetParent.IDXGIFactory", adapter->GetParent(IID_PPV_ARGS(factory.GetAddressOf()))))
            return false;
        DXGI_SWAP_CHAIN_DESC desc{};
        desc.BufferDesc.Width = width;
        desc.BufferDesc.Height = height;
        desc.BufferDesc.Format = DXGI_FORMAT_B8G8R8A8_UNORM;
        desc.SampleDesc.Count = 1;
        desc.BufferUsage = DXGI_USAGE_RENDER_TARGET_OUTPUT;
        desc.BufferCount = 1;
        desc.OutputWindow = hwnd;
        desc.Windowed = TRUE;
        desc.SwapEffect = DXGI_SWAP_EFFECT_DISCARD;
        return result("CreateSwapChain", factory->CreateSwapChain(device.Get(), &desc, legacy.GetAddressOf()));
    }

    FrameResult draw(HWND hwnd, const Mode& mode)
    {
        const auto create = systemExport<PFN_D3D11_CREATE_DEVICE>(L"d3d11.dll", "D3D11CreateDevice");
        if (!create)
            return {};
        ComPtr<ID3D11DeviceContext> context;
        D3D_FEATURE_LEVEL selected{};
        const HRESULT created = create(nullptr, mode.driver, nullptr, D3D11_CREATE_DEVICE_BGRA_SUPPORT,
            levels, ARRAYSIZE(levels), D3D11_SDK_VERSION, device.GetAddressOf(), &selected, context.GetAddressOf());
        std::printf("DEVICE driver=%s feature_level=0x%x\n", mode.driver == D3D_DRIVER_TYPE_WARP ? "warp" : "hardware",
            static_cast<unsigned>(selected));
        if (!result("D3D11CreateDevice", created))
            return {};
        ComPtr<IDXGIDevice> dxgiDevice;
        ComPtr<IDXGIAdapter> adapter;
        DXGI_ADAPTER_DESC desc{};
        if (!result("QueryInterface.IDXGIDevice", device.As(&dxgiDevice))
            || !result("IDXGIDevice.GetAdapter", dxgiDevice->GetAdapter(adapter.GetAddressOf()))
            || !result("IDXGIAdapter.GetDesc", adapter->GetDesc(&desc)))
            return {};
        char name[384]{};
        WideCharToMultiByte(CP_UTF8, 0, desc.Description, -1, name, sizeof(name), nullptr, nullptr);
        std::printf("ADAPTER name=\"%s\" pci=%04x:%04x subsystem=%08x revision=%x luid=%08lx:%08lx\n",
            name, desc.VendorId, desc.DeviceId, desc.SubSysId, desc.Revision,
            static_cast<unsigned long>(static_cast<DWORD>(desc.AdapterLuid.HighPart)), desc.AdapterLuid.LowPart);
        if (!createChain(hwnd, mode.chain, adapter.Get()))
            return {};
        IDXGISwapChain* chain = modern ? static_cast<IDXGISwapChain*>(modern.Get()) : legacy.Get();
        if (modern)
        {
            DXGI_SWAP_CHAIN_DESC1 actual{};
            if (!result("IDXGISwapChain1.GetDesc1", modern->GetDesc1(&actual)))
                return {};
            std::printf("CHAIN type=modern size=%ux%u format=%u buffers=%u samples=%u effect=%u "
                "scaling=%u alpha=%u stereo=%d usage=0x%x flags=0x%x\n",
                actual.Width, actual.Height, static_cast<unsigned>(actual.Format), actual.BufferCount,
                actual.SampleDesc.Count, static_cast<unsigned>(actual.SwapEffect),
                static_cast<unsigned>(actual.Scaling), static_cast<unsigned>(actual.AlphaMode), actual.Stereo,
                actual.BufferUsage, actual.Flags);
        }
        else
        {
            DXGI_SWAP_CHAIN_DESC actual{};
            if (!result("IDXGISwapChain.GetDesc", legacy->GetDesc(&actual)))
                return {};
            std::printf("CHAIN type=legacy size=%ux%u format=%u buffers=%u samples=%u effect=%u "
                "windowed=%d usage=0x%x flags=0x%x\n",
                actual.BufferDesc.Width, actual.BufferDesc.Height, static_cast<unsigned>(actual.BufferDesc.Format),
                actual.BufferCount, actual.SampleDesc.Count, static_cast<unsigned>(actual.SwapEffect),
                actual.Windowed, actual.BufferUsage, actual.Flags);
        }
        ComPtr<ID3D11Texture2D> buffer;
        ComPtr<ID3D11RenderTargetView> view;
        if (!result("GetBuffer.ID3D11Texture2D", chain->GetBuffer(0, IID_PPV_ARGS(buffer.GetAddressOf())))
            || !result("CreateRenderTargetView", device->CreateRenderTargetView(buffer.Get(), nullptr, view.GetAddressOf())))
            return {};
        result("RemovalReason.before_clear", device->GetDeviceRemovedReason());
        context->ClearRenderTargetView(view.Get(), clearColor);
        std::puts("DRAW ClearRenderTargetView=issued");
        result("RemovalReason.after_clear", device->GetDeviceRemovedReason());

        Readback pixels = Readback::not_run;
        if (mode.readback)
            pixels = stagingReadback(device.Get(), context.Get(), buffer.Get()) ? Readback::pass : Readback::fail;
        else
            std::puts("READBACK status=NOT_RUN");

        result("RemovalReason.before_present", device->GetDeviceRemovedReason());
        DXGI_PRESENT_PARAMETERS params{};
        const HRESULT hr = modern ? modern->Present1(1, 0, &params) : legacy->Present(1, 0);
        result(modern ? "Present1" : "Present", hr);
        const HRESULT removed = device->GetDeviceRemovedReason();
        result("RemovalReason.after_present", removed);
        std::printf("PRESENT sync=1 flags=0x0 occluded=%d complete=%d\n", hr == DXGI_STATUS_OCCLUDED, hr == S_OK);
        return {hr == S_OK && removed == S_OK, pixels};
    }
};

FrameResult draw9(HWND hwnd, ComPtr<IDirect3DDevice9>& device)
{
    using Create9 = IDirect3D9* (WINAPI*)(UINT);
    const auto create = systemExport<Create9>(L"d3d9.dll", "Direct3DCreate9");
    ComPtr<IDirect3D9> d3d;
    if (create)
        d3d.Attach(create(D3D_SDK_VERSION));
    std::printf("D3D9 factory_available=%d\n", d3d.Get() != nullptr);
    if (!d3d)
        return {};
    D3DADAPTER_IDENTIFIER9 details{};
    if (!result("D3D9.GetAdapterIdentifier", d3d->GetAdapterIdentifier(D3DADAPTER_DEFAULT, 0, &details)))
        return {};
    const auto high = static_cast<DWORD>(details.DriverVersion.HighPart);
    const auto low = details.DriverVersion.LowPart;
    std::printf("ADAPTER name=\"%s\" driver=\"%s\" version=%u.%u.%u.%u pci=%04lx:%04lx subsystem=%08lx revision=%lx\n",
        details.Description, details.Driver, static_cast<unsigned>(HIWORD(high)), static_cast<unsigned>(LOWORD(high)),
        static_cast<unsigned>(HIWORD(low)), static_cast<unsigned>(LOWORD(low)),
        details.VendorId, details.DeviceId, details.SubSysId, details.Revision);
    D3DPRESENT_PARAMETERS params{};
    params.BackBufferWidth = width;
    params.BackBufferHeight = height;
    params.BackBufferFormat = D3DFMT_UNKNOWN;
    params.BackBufferCount = 1;
    params.SwapEffect = D3DSWAPEFFECT_DISCARD;
    params.hDeviceWindow = hwnd;
    params.Windowed = TRUE;
    params.PresentationInterval = D3DPRESENT_INTERVAL_ONE;
    if (!result("D3D9.CreateDevice.HAL", d3d->CreateDevice(D3DADAPTER_DEFAULT, D3DDEVTYPE_HAL, hwnd,
        D3DCREATE_SOFTWARE_VERTEXPROCESSING, &params, device.GetAddressOf())))
        return {};
    std::printf("CHAIN size=%ux%u format=%u buffers=%u effect=%u windowed=%d interval=0x%x\n",
        params.BackBufferWidth, params.BackBufferHeight, static_cast<unsigned>(params.BackBufferFormat),
        params.BackBufferCount, static_cast<unsigned>(params.SwapEffect), params.Windowed, params.PresentationInterval);
    if (!result("D3D9.Clear", device->Clear(0, nullptr, D3DCLEAR_TARGET, D3DCOLOR_XRGB(34, 85, 204), 1.0f, 0)))
        return {};
    const HRESULT present = device->Present(nullptr, nullptr, nullptr, nullptr);
    result("D3D9.Present", present);
    const HRESULT cooperative = device->TestCooperativeLevel();
    result("D3D9.TestCooperativeLevel.after_present", cooperative);
    return {present == D3D_OK && cooperative == D3D_OK, Readback::not_run};
}

LRESULT CALLBACK windowProc(HWND hwnd, UINT message, WPARAM wParam, LPARAM lParam)
{
    if (message == WM_NCCREATE)
    {
        const auto* create = reinterpret_cast<const CREATESTRUCTW*>(lParam);
        SetWindowLongPtrW(hwnd, GWLP_USERDATA, reinterpret_cast<LONG_PTR>(create->lpCreateParams));
        return TRUE;
    }
    if (message == WM_PAINT)
    {
        PAINTSTRUCT paint{};
        BeginPaint(hwnd, &paint);
        EndPaint(hwnd, &paint);
        return 0;
    }
    if (message == WM_CLOSE)
    {
        std::puts("VISUAL status=NOT_RUN close_without_observation=1");
        PostQuitMessage(4);
        return 0;
    }
    if (message == WM_KEYDOWN && (wParam == 'V' || wParam == 'N' || wParam == 'U'))
    {
        const auto* state = reinterpret_cast<State*>(GetWindowLongPtrW(hwnd, GWLP_USERDATA));
        std::printf("VISUAL mode=%s blue=%s\n", state->mode.name,
            wParam == 'V' ? "yes" : wParam == 'N' ? "no" : "unknown");
        PostQuitMessage(!state->frame.api ? 1 : wParam == 'U' ? 4 :
            wParam != 'V' || state->frame.pixels == Readback::fail ? 3 : 0);
        return 0;
    }
    return DefWindowProcW(hwnd, message, wParam, lParam);
}
}

int main(int argc, char** argv)
{
    std::setvbuf(stdout, nullptr, _IONBF, 0);
    if (argc == 3 && std::strcmp(argv[1], "exit-test") == 0 && std::strlen(argv[2]) == 1
        && argv[2][0] >= '0' && argv[2][0] <= '4')
        return argv[2][0] - '0';
    if (argc != 2)
        return 2;
    const Mode* mode = nullptr;
    for (const auto& candidate : modes)
        if (std::strcmp(argv[1], candidate.name) == 0)
            mode = &candidate;
    if (!mode)
        return 2;

    environment();
    State state{*mode, {}};
    const auto instance = GetModuleHandleW(nullptr);
    WNDCLASSW cls{};
    cls.hInstance = instance;
    cls.lpszClassName = windowClass;
    cls.lpfnWndProc = windowProc;
    cls.hCursor = LoadCursorW(nullptr, IDC_ARROW);
    constexpr DWORD style = WS_OVERLAPPED | WS_CAPTION | WS_SYSMENU;
    RECT rect{0, 0, width, height};
    if (!RegisterClassW(&cls) || !AdjustWindowRectEx(&rect, style, FALSE, 0))
    {
        std::printf("WINDOW setup_error=%lu\n", GetLastError());
        return 2;
    }
    wchar_t title[128]{};
    std::swprintf(title, ARRAYSIZE(title), L"W76 %hs   V blue | N no blue | U uncertain", mode->name);
    const HWND hwnd = CreateWindowExW(0, windowClass, title, style, CW_USEDEFAULT, CW_USEDEFAULT,
        rect.right - rect.left, rect.bottom - rect.top, nullptr, nullptr, instance, &state);
    if (!hwnd)
    {
        std::printf("WINDOW creation_error=%lu\n", GetLastError());
        return 2;
    }
    ShowWindow(hwnd, SW_SHOWNORMAL);
    UpdateWindow(hwnd);
    RECT client{};
    if (!GetClientRect(hwnd, &client) || client.right - client.left != width || client.bottom - client.top != height)
    {
        std::printf("WINDOW unexpected_client=%ldx%ld\n", client.right - client.left, client.bottom - client.top);
        DestroyWindow(hwnd);
        return 2;
    }
    std::printf("FRAME mode=%s client=%ux%u blue=#2255cc readback=%d\n", mode->name, width, height, mode->readback);
    Frame11 d3d11;
    ComPtr<IDirect3DDevice9> d3d9;
    state.frame = mode->chain == Chain::d3d9 ? draw9(hwnd, d3d9) : d3d11.draw(hwnd, *mode);
    std::printf("FRAME_RESULT api=%s readback=%s\n", state.frame.api ? "PASS" : "FAIL",
        !mode->readback ? "NOT_REQUESTED" : state.frame.pixels == Readback::pass ? "PASS" :
        state.frame.pixels == Readback::fail ? "FAIL" : "BLOCKED");

    MSG message{};
    BOOL step;
    while ((step = GetMessageW(&message, nullptr, 0, 0)) > 0)
    {
        TranslateMessage(&message);
        DispatchMessageW(&message);
    }
    DestroyWindow(hwnd);
    return step < 0 ? 2 : static_cast<int>(message.wParam);
}
