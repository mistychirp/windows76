#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>
#include <d2d1_1.h>
#include <d3d11_1.h>
#include <dwrite_2.h>
#include <dxgi1_2.h>
#include <wrl/client.h>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <cwchar>
#include <initializer_list>

using Microsoft::WRL::ComPtr;

namespace
{
constexpr int width = 600;
constexpr int height = 152;
constexpr wchar_t label[] = L"W76 graphics: caf\u00e9 0123";
constexpr wchar_t windowClass[] = L"W76RenderingBaseline";
constexpr D3D_FEATURE_LEVEL levels[] = {
    D3D_FEATURE_LEVEL_11_1, D3D_FEATURE_LEVEL_11_0, D3D_FEATURE_LEVEL_10_1,
    D3D_FEATURE_LEVEL_10_0, D3D_FEATURE_LEVEL_9_3, D3D_FEATURE_LEVEL_9_2,
    D3D_FEATURE_LEVEL_9_1
};

enum class Path { gdi, dc, hwnd, dxgi, dxgi11 };
struct Mode {
    const char* name;
    Path path;
    D2D1_RENDER_TARGET_TYPE target = D2D1_RENDER_TARGET_TYPE_DEFAULT;
    D2D1_PRESENT_OPTIONS options = D2D1_PRESENT_OPTIONS_NONE;
    D3D_DRIVER_TYPE driver = D3D_DRIVER_TYPE_HARDWARE;
};
constexpr Mode modes[] = {
    {"gdi", Path::gdi}, {"dc", Path::dc},
    {"hwnd-default", Path::hwnd},
    {"hwnd-retain", Path::hwnd, D2D1_RENDER_TARGET_TYPE_DEFAULT, D2D1_PRESENT_OPTIONS_RETAIN_CONTENTS},
    {"hwnd-software", Path::hwnd, D2D1_RENDER_TARGET_TYPE_SOFTWARE},
    {"hwnd-hardware", Path::hwnd, D2D1_RENDER_TARGET_TYPE_HARDWARE},
    {"dxgi-hardware", Path::dxgi},
    {"dxgi-warp", Path::dxgi, D2D1_RENDER_TARGET_TYPE_DEFAULT, D2D1_PRESENT_OPTIONS_NONE, D3D_DRIVER_TYPE_WARP},
    {"dxgi11-hardware", Path::dxgi11},
    {"dxgi11-warp", Path::dxgi11, D2D1_RENDER_TARGET_TYPE_DEFAULT, D2D1_PRESENT_OPTIONS_NONE, D3D_DRIVER_TYPE_WARP},
};

struct FrameResult {
    bool api = false;
    bool pixelsChecked = false;
    bool pixels = false;
};

struct State {
    const Mode& mode;
    FrameResult frame;
    unsigned paint = 0;
};

using CreateD2D = HRESULT (WINAPI*)(D2D1_FACTORY_TYPE, REFIID, const D2D1_FACTORY_OPTIONS*, void**);
using CreateWrite = HRESULT (WINAPI*)(DWRITE_FACTORY_TYPE, REFIID, IUnknown**);
using CreateDXGI = HRESULT (WINAPI*)(REFIID, void**);
using Composition = HRESULT (WINAPI*)(BOOL*);

void utf8(const wchar_t* wide, char* output, int size)
{
    if (!WideCharToMultiByte(CP_UTF8, 0, wide, -1, output, size, nullptr, nullptr))
        output[0] = 0;
}

bool hrLog(const char* stage, HRESULT hr)
{
    std::printf("API stage=%s hr=0x%08lx success=%d\n", stage,
        static_cast<unsigned long>(static_cast<DWORD>(hr)), SUCCEEDED(hr));
    return SUCCEEDED(hr);
}

bool winLog(const char* stage, bool okay)
{
    const DWORD error = okay ? ERROR_SUCCESS : GetLastError();
    std::printf("WIN32 stage=%s success=%d error=%lu\n", stage, okay, error);
    return okay;
}

// Static imports are limited to the Win7 controls. A graphics DLL load failure
// remains an observable result instead of blocking the GDI test at startup.
template<class Fn>
Fn systemExport(const wchar_t* filename, const char* name)
{
    wchar_t path[MAX_PATH]{};
    const UINT length = GetSystemDirectoryW(path, MAX_PATH);
    if (!length || length + 1 + std::wcslen(filename) >= MAX_PATH)
    {
        winLog("GetSystemDirectoryW", false);
        return nullptr;
    }
    path[length] = L'\\';
    std::wcscpy(path + length + 1, filename);
    const bool secureFlags = GetProcAddress(GetModuleHandleW(L"kernel32.dll"), "SetDefaultDllDirectories") != nullptr;
    // Keep graphics modules loaded until process exit.
    const HMODULE module = LoadLibraryExW(path, nullptr,
        secureFlags ? LOAD_LIBRARY_SEARCH_SYSTEM32 : LOAD_WITH_ALTERED_SEARCH_PATH);
    char printable[MAX_PATH * 3]{};
    wchar_t actual[MAX_PATH]{};
    const DWORD loadError = module ? ERROR_SUCCESS : GetLastError();
    if (module)
        GetModuleFileNameW(module, actual, MAX_PATH);
    utf8(module ? actual : path, printable, sizeof(printable));
    const auto proc = module ? GetProcAddress(module, name) : nullptr;
    const DWORD error = !module ? loadError : proc ? ERROR_SUCCESS : GetLastError();
    std::printf("LOADER export=%s found=%d error=%lu path=\"%s\"\n", name, proc != nullptr, error, printable);
    return reinterpret_cast<Fn>(reinterpret_cast<INT_PTR>(proc));
}

void environment()
{
    OSVERSIONINFOW os{};
    os.dwOSVersionInfoSize = sizeof(os);
    if (winLog("GetVersionExW", GetVersionExW(&os)))
        std::printf("ENV version=%lu.%lu.%lu process_bits=%u\n", os.dwMajorVersion,
            os.dwMinorVersion, os.dwBuildNumber, static_cast<unsigned>(sizeof(void*) * 8));
    const HDC screen = GetDC(nullptr);
    std::printf("ENV monitors=%d screen=%dx%d aware=%d dpi=%d,%d remote=%d\n",
        GetSystemMetrics(SM_CMONITORS), GetSystemMetrics(SM_CXSCREEN), GetSystemMetrics(SM_CYSCREEN),
        IsProcessDPIAware(), screen ? GetDeviceCaps(screen, LOGPIXELSX) : 0,
        screen ? GetDeviceCaps(screen, LOGPIXELSY) : 0, GetSystemMetrics(SM_REMOTESESSION));
    if (screen)
        ReleaseDC(nullptr, screen);
    const auto composition = systemExport<Composition>(L"dwmapi.dll", "DwmIsCompositionEnabled");
    BOOL enabled = FALSE;
    if (composition && hrLog("DwmIsCompositionEnabled", composition(&enabled)))
        std::printf("ENV composition=%d\n", enabled);
}

bool describe(IDXGIAdapter* adapter, const char* role)
{
    DXGI_ADAPTER_DESC desc{};
    if (!hrLog("IDXGIAdapter.GetDesc", adapter->GetDesc(&desc)))
        return false;
    char name[384]{};
    utf8(desc.Description, name, sizeof(name));
    std::printf("ADAPTER role=%s name=\"%s\" vendor=%04x device=%04x subsystem=%08x revision=%x "
        "luid=%08lx:%08lx vram_bytes=%llu shared_bytes=%llu\n", role, name,
        desc.VendorId, desc.DeviceId, desc.SubSysId, desc.Revision,
        static_cast<unsigned long>(static_cast<DWORD>(desc.AdapterLuid.HighPart)), desc.AdapterLuid.LowPart,
        static_cast<unsigned long long>(desc.DedicatedVideoMemory),
        static_cast<unsigned long long>(desc.SharedSystemMemory));
    return true;
}

void inventory()
{
    for (DWORD i = 0; i < 16; ++i)
    {
        DISPLAY_DEVICEW display{};
        display.cb = sizeof(display);
        if (!EnumDisplayDevicesW(nullptr, i, &display, 0))
            break;
        char id[384]{}, name[384]{}, description[384]{};
        utf8(display.DeviceID, id, sizeof(id));
        utf8(display.DeviceName, name, sizeof(name));
        utf8(display.DeviceString, description, sizeof(description));
        std::printf("DISPLAY name=\"%s\" id=\"%s\" description=\"%s\" flags=0x%08lx\n",
            name, id, description, display.StateFlags);
    }

    const auto dxgi = systemExport<CreateDXGI>(L"dxgi.dll", "CreateDXGIFactory1");
    ComPtr<IDXGIFactory1> factory;
    if (dxgi && hrLog("CreateDXGIFactory1", dxgi(IID_PPV_ARGS(factory.GetAddressOf()))))
    {
        for (UINT i = 0; i < 16; ++i)
        {
            ComPtr<IDXGIAdapter1> adapter;
            const HRESULT hr = factory->EnumAdapters1(i, adapter.GetAddressOf());
            if (hr == DXGI_ERROR_NOT_FOUND)
            {
                std::printf("ENUM adapters=%u end_hr=0x%08lx\n", i, static_cast<unsigned long>(hr));
                break;
            }
            if (!hrLog("EnumAdapters1", hr))
                break;
            describe(adapter.Get(), "enumerated");
            DXGI_ADAPTER_DESC1 desc{};
            if (hrLog("IDXGIAdapter1.GetDesc1", adapter->GetDesc1(&desc)))
                std::printf("ADAPTER_FLAGS index=%u flags=0x%x software=%d\n",
                    i, desc.Flags, (desc.Flags & DXGI_ADAPTER_FLAG_SOFTWARE) != 0);
            if (i == 15)
                std::puts("ENUM adapter_cap=16");
        }
    }

    const auto create = systemExport<PFN_D3D11_CREATE_DEVICE>(L"d3d11.dll", "D3D11CreateDevice");
    if (!create)
        return;

    for (const auto driver : {D3D_DRIVER_TYPE_HARDWARE, D3D_DRIVER_TYPE_WARP})
    {
        for (const auto requested : levels)
        {
            D3D_FEATURE_LEVEL selected{};
            ComPtr<ID3D11Device> device;
            const HRESULT hr = create(nullptr, driver, nullptr, D3D11_CREATE_DEVICE_BGRA_SUPPORT,
                &requested, 1, D3D11_SDK_VERSION, device.GetAddressOf(), &selected, nullptr);
            std::printf("FEATURE driver=%s requested=0x%04x selected=0x%04x hr=0x%08lx\n",
                driver == D3D_DRIVER_TYPE_WARP ? "warp" : "hardware",
                static_cast<unsigned>(requested), static_cast<unsigned>(selected), static_cast<unsigned long>(hr));
        }
    }
}

struct TextDraw {
    ComPtr<ID2D1Factory> factory;
    ComPtr<ID2D1Factory1> factory1;
    ComPtr<IDWriteTextLayout> layout;

    bool create(bool needsFactory1)
    {
        static const auto d2d = systemExport<CreateD2D>(L"d2d1.dll", "D2D1CreateFactory");
        static const auto dwrite = systemExport<CreateWrite>(L"dwrite.dll", "DWriteCreateFactory");
        if (!d2d || !dwrite)
            return false;
        if (!hrLog("D2D1CreateFactory.base", d2d(D2D1_FACTORY_TYPE_SINGLE_THREADED,
            __uuidof(ID2D1Factory), nullptr, reinterpret_cast<void**>(factory.GetAddressOf()))))
            return false;
        const bool newerD2D = hrLog("QueryInterface.ID2D1Factory1", factory.As(&factory1));
        if (needsFactory1 && !newerD2D)
            return false;

        ComPtr<IDWriteFactory> write;
        if (!hrLog("DWriteCreateFactory.base", dwrite(DWRITE_FACTORY_TYPE_SHARED,
            __uuidof(IDWriteFactory), reinterpret_cast<IUnknown**>(write.GetAddressOf()))))
            return false;
        ComPtr<IDWriteFactory1> write1;
        ComPtr<IDWriteFactory2> write2;
        hrLog("QueryInterface.IDWriteFactory1", write.As(&write1));
        hrLog("QueryInterface.IDWriteFactory2", write.As(&write2));
        ComPtr<IDWriteTextFormat> format;
        return hrLog("CreateTextFormat", write->CreateTextFormat(L"Segoe UI", nullptr,
            DWRITE_FONT_WEIGHT_NORMAL, DWRITE_FONT_STYLE_NORMAL, DWRITE_FONT_STRETCH_NORMAL,
            24.0f, L"en-us", format.GetAddressOf()))
            && hrLog("CreateTextLayout", write->CreateTextLayout(label, ARRAYSIZE(label) - 1,
                format.Get(), width - 48.0f, 50.0f, layout.GetAddressOf()));
    }

    bool draw(ID2D1RenderTarget* target)
    {
        ComPtr<ID2D1SolidColorBrush> blue, black;
        if (!hrLog("CreateSolidColorBrush.blue",
            target->CreateSolidColorBrush(D2D1::ColorF(0x254fd8), blue.GetAddressOf()))
            || !hrLog("CreateSolidColorBrush.black",
                target->CreateSolidColorBrush(D2D1::ColorF(0x111111), black.GetAddressOf())))
            return false;
        target->SetTextAntialiasMode(D2D1_TEXT_ANTIALIAS_MODE_GRAYSCALE);
        target->BeginDraw();
        target->SetTags(1, 0);
        target->Clear(D2D1::ColorF(0xffffff));
        target->FillRectangle(D2D1::RectF(20, 18, 64, 54), blue.Get());
        target->SetTags(2, 0);
        target->DrawTextLayout(D2D1::Point2F(24, 76), layout.Get(), black.Get());
        D2D1_TAG a = 0, b = 0;
        const HRESULT flush = target->Flush(&a, &b);
        hrLog("D2D.Flush", flush);
        std::printf("DRAW flush_tags=%llu,%llu\n", static_cast<unsigned long long>(a), static_cast<unsigned long long>(b));
        a = b = 0;
        const HRESULT end = target->EndDraw(&a, &b);
        hrLog("D2D.EndDraw", end);
        std::printf("DRAW end_tags=%llu,%llu\n", static_cast<unsigned long long>(a), static_cast<unsigned long long>(b));
        return SUCCEEDED(flush) && SUCCEEDED(end);
    }
};

bool readPixels(const void* data, unsigned pitch)
{
    const auto* pixels = static_cast<const uint8_t*>(data);
    const auto sample = [&](int x, int y) { return pixels + y * pitch + 4 * x; };
    const auto* blue = sample(33, 30);
    const auto* bg = sample(width - 10, 30);
    const bool marker = blue[0] >= 180 && blue[1] < 130 && blue[2] < 85;
    const bool white = bg[0] >= 235 && bg[1] >= 235 && bg[2] >= 235;
    unsigned ink = 0;
    for (int y = 76; y < 130; ++y)
        for (int x = 24; x < width - 24; ++x)
        {
            const auto* color = sample(x, y);
            if (color[0] < 140 && color[1] < 140 && color[2] < 140)
                ++ink;
        }
    std::printf("READBACK blue=%d white=%d ink_pixels=%u\n", marker, white, ink);
    return marker && white && ink >= 20;
}

bool drawGdi(HDC dc)
{
    RECT blue{20, 18, 64, 54};
    const HBRUSH brush = CreateSolidBrush(RGB(0x25, 0x4f, 0xd8));
    const HFONT font = CreateFontW(-24, 0, 0, 0, FW_NORMAL, FALSE, FALSE, FALSE,
        DEFAULT_CHARSET, OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS, ANTIALIASED_QUALITY, 0, L"Segoe UI");
    const HGDIOBJ previous = font ? SelectObject(dc, font) : nullptr;
    SetBkMode(dc, TRANSPARENT);
    SetTextColor(dc, RGB(0x11, 0x11, 0x11));
    const bool okay = winLog("GDI.PatBlt", PatBlt(dc, 0, 0, width, height, WHITENESS))
        && winLog("GDI.FillRect", brush && FillRect(dc, &blue, brush))
        && winLog("GDI.TextOutW", previous && previous != HGDI_ERROR
            && TextOutW(dc, 24, 76, label, ARRAYSIZE(label) - 1));
    if (previous && previous != HGDI_ERROR)
        SelectObject(dc, previous);
    if (font)
        DeleteObject(font);
    if (brush)
        DeleteObject(brush);
    return okay;
}

FrameResult drawDc(const Mode& mode, HDC windowDc)
{
    BITMAPINFO info{};
    info.bmiHeader.biSize = sizeof(info.bmiHeader);
    info.bmiHeader.biWidth = width;
    info.bmiHeader.biHeight = -height;
    info.bmiHeader.biPlanes = 1;
    info.bmiHeader.biBitCount = 32;
    void* bits = nullptr;
    const HDC dc = CreateCompatibleDC(windowDc);
    const HBITMAP bitmap = dc ? CreateDIBSection(dc, &info, DIB_RGB_COLORS, &bits, nullptr, 0) : nullptr;
    const HGDIOBJ before = bitmap ? SelectObject(dc, bitmap) : nullptr;
    FrameResult result;
    if (winLog("DIB.setup", bits && before && before != HGDI_ERROR))
    {
        bool drawn = false;
        if (mode.path == Path::gdi)
            drawn = drawGdi(dc);
        else
        {
            TextDraw text;
            ComPtr<ID2D1DCRenderTarget> target;
            const auto properties = D2D1::RenderTargetProperties(D2D1_RENDER_TARGET_TYPE_DEFAULT,
                D2D1::PixelFormat(DXGI_FORMAT_B8G8R8A8_UNORM, D2D1_ALPHA_MODE_IGNORE), 96, 96);
            const RECT rect{0, 0, width, height};
            drawn = text.create(false) && hrLog("CreateDCRenderTarget",
                text.factory->CreateDCRenderTarget(&properties, target.GetAddressOf()))
                && hrLog("BindDC", target->BindDC(dc, &rect)) && text.draw(target.Get());
        }
        if (drawn && winLog("DC.GdiFlush", GdiFlush()))
        {
            result.pixelsChecked = true;
            result.pixels = readPixels(bits, width * 4);
            result.api = winLog("DC.BitBlt_to_window", BitBlt(windowDc, 0, 0, width, height, dc, 0, 0, SRCCOPY));
        }
        SelectObject(dc, before);
    }
    if (bitmap)
        DeleteObject(bitmap);
    if (dc)
        DeleteDC(dc);
    return result;
}

FrameResult drawHwnd(const Mode& mode, HWND hwnd, ComPtr<ID2D1HwndRenderTarget>& target)
{
    TextDraw text;
    if (!text.create(false))
        return {};
    const auto properties = D2D1::RenderTargetProperties(mode.target,
        D2D1::PixelFormat(DXGI_FORMAT_UNKNOWN, D2D1_ALPHA_MODE_UNKNOWN), 96, 96);
    const auto hwndProperties = D2D1::HwndRenderTargetProperties(hwnd, D2D1::SizeU(width, height), mode.options);
    if (!hrLog("CreateHwndRenderTarget", text.factory->CreateHwndRenderTarget(
        properties, hwndProperties, target.ReleaseAndGetAddressOf())))
        return {};
    const bool drawn = text.draw(target.Get());
    std::printf("PRESENT implicit_in_EndDraw=1 hwnd_state=0x%x\n", static_cast<unsigned>(target->CheckWindowState()));
    return {drawn, false, false};
}

struct DxgiFrame {
    ComPtr<ID3D11Device> device;
    ComPtr<ID3D11DeviceContext> context;
    ComPtr<IDXGIAdapter> adapter;
    ComPtr<IDXGIDevice> dxgiDevice;
    ComPtr<IDXGISwapChain> legacy;
    ComPtr<IDXGISwapChain1> modern;
    ComPtr<IDXGISurface> surface;
    ComPtr<ID2D1RenderTarget> target;
    ComPtr<ID2D1DeviceContext> d2dContext;

    bool createDevice(const Mode& mode)
    {
        static const auto create = systemExport<PFN_D3D11_CREATE_DEVICE>(L"d3d11.dll", "D3D11CreateDevice");
        if (!create)
            return false;
        const unsigned skip = mode.path == Path::dxgi11 ? 0 : 1;
        D3D_FEATURE_LEVEL selected{};
        const HRESULT hr = create(nullptr, mode.driver, nullptr, D3D11_CREATE_DEVICE_BGRA_SUPPORT,
            levels + skip, ARRAYSIZE(levels) - skip, D3D11_SDK_VERSION, device.GetAddressOf(),
            &selected, context.GetAddressOf());
        std::printf("DEVICE driver=%s list_starts=0x%04x selected=0x%04x\n",
            mode.driver == D3D_DRIVER_TYPE_WARP ? "warp" : "hardware",
            static_cast<unsigned>(levels[skip]), static_cast<unsigned>(selected));
        if (!hrLog("D3D11CreateDevice", hr))
            return false;
        if (mode.path == Path::dxgi11)
        {
            ComPtr<ID3D11Device1> device1;
            if (!hrLog("QueryInterface.ID3D11Device1", device.As(&device1)))
                return false;
        }
        if (!hrLog("QueryInterface.IDXGIDevice", device.As(&dxgiDevice))
            || !hrLog("IDXGIDevice.GetAdapter", dxgiDevice->GetAdapter(adapter.GetAddressOf())))
            return false;
        describe(adapter.Get(), "device");
        return true;
    }

    bool legacyTarget(HWND hwnd, TextDraw& text)
    {
        ComPtr<IDXGIFactory> factory;
        if (!hrLog("GetParent.IDXGIFactory", adapter->GetParent(IID_PPV_ARGS(factory.GetAddressOf()))))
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
        const auto properties = D2D1::RenderTargetProperties(D2D1_RENDER_TARGET_TYPE_DEFAULT,
            D2D1::PixelFormat(DXGI_FORMAT_B8G8R8A8_UNORM, D2D1_ALPHA_MODE_IGNORE), 96, 96);
        return hrLog("IDXGIFactory.CreateSwapChain", factory->CreateSwapChain(device.Get(), &desc, legacy.GetAddressOf()))
            && hrLog("GetBuffer.IDXGISurface", legacy->GetBuffer(0, IID_PPV_ARGS(surface.GetAddressOf())))
            && hrLog("CreateDxgiSurfaceRenderTarget", text.factory->CreateDxgiSurfaceRenderTarget(
                surface.Get(), properties, target.GetAddressOf()));
    }

    bool modernTarget(HWND hwnd, TextDraw& text)
    {
        ComPtr<ID2D1Device> d2d;
        ComPtr<IDXGIFactory2> factory;
        if (!hrLog("ID2D1Factory1.CreateDevice", text.factory1->CreateDevice(dxgiDevice.Get(), d2d.GetAddressOf()))
            || !hrLog("ID2D1Device.CreateDeviceContext",
                d2d->CreateDeviceContext(D2D1_DEVICE_CONTEXT_OPTIONS_NONE, d2dContext.GetAddressOf()))
            || !hrLog("GetParent.IDXGIFactory2", adapter->GetParent(IID_PPV_ARGS(factory.GetAddressOf()))))
            return false;
        DXGI_SWAP_CHAIN_DESC1 desc{};
        desc.Format = DXGI_FORMAT_B8G8R8A8_UNORM;
        desc.SampleDesc.Count = 1;
        desc.BufferUsage = DXGI_USAGE_RENDER_TARGET_OUTPUT;
        desc.BufferCount = 2;
        desc.Scaling = DXGI_SCALING_STRETCH;
        desc.SwapEffect = DXGI_SWAP_EFFECT_DISCARD;
        ComPtr<ID2D1Bitmap1> bitmap;
        const auto properties = D2D1::BitmapProperties1(
            D2D1_BITMAP_OPTIONS_TARGET | D2D1_BITMAP_OPTIONS_CANNOT_DRAW,
            D2D1::PixelFormat(DXGI_FORMAT_B8G8R8A8_UNORM, D2D1_ALPHA_MODE_IGNORE), 96, 96);
        if (!hrLog("IDXGIFactory2.CreateSwapChainForHwnd", factory->CreateSwapChainForHwnd(
            device.Get(), hwnd, &desc, nullptr, nullptr, modern.GetAddressOf()))
            || !hrLog("GetBuffer.IDXGISurface", modern->GetBuffer(0, IID_PPV_ARGS(surface.GetAddressOf())))
            || !hrLog("CreateBitmapFromDxgiSurface", d2dContext->CreateBitmapFromDxgiSurface(
                surface.Get(), &properties, bitmap.GetAddressOf())))
            return false;
        d2dContext->SetDpi(96, 96);
        d2dContext->SetTarget(bitmap.Get());
        return true;
    }

    bool readback()
    {
        ComPtr<ID3D11Texture2D> texture, staging;
        if (!hrLog("QueryInterface.ID3D11Texture2D", surface.As(&texture)))
            return false;
        D3D11_TEXTURE2D_DESC desc{};
        texture->GetDesc(&desc);
        if (desc.Width < width || desc.Height < height || desc.Format != DXGI_FORMAT_B8G8R8A8_UNORM)
        {
            std::printf("READBACK status=unexpected-buffer width=%u height=%u format=%u\n",
                desc.Width, desc.Height, static_cast<unsigned>(desc.Format));
            return false;
        }
        desc.Usage = D3D11_USAGE_STAGING;
        desc.BindFlags = 0;
        desc.CPUAccessFlags = D3D11_CPU_ACCESS_READ;
        desc.MiscFlags = 0;
        if (!hrLog("CreateTexture2D.staging", device->CreateTexture2D(&desc, nullptr, staging.GetAddressOf())))
            return false;
        context->CopyResource(staging.Get(), texture.Get());
        D3D11_MAPPED_SUBRESOURCE mapped{};
        if (!hrLog("Map.staging", context->Map(staging.Get(), 0, D3D11_MAP_READ, 0, &mapped)))
            return false;
        const bool okay = readPixels(mapped.pData, mapped.RowPitch);
        context->Unmap(staging.Get(), 0);
        return okay;
    }

    FrameResult draw(const Mode& mode, HWND hwnd)
    {
        if (!createDevice(mode))
            return {};
        TextDraw text;
        const bool newer = mode.path == Path::dxgi11;
        if (!text.create(newer) || !(newer ? modernTarget(hwnd, text) : legacyTarget(hwnd, text)))
            return {};

        ID2D1RenderTarget* render = newer ? static_cast<ID2D1RenderTarget*>(d2dContext.Get()) : target.Get();
        if (!text.draw(render))
        {
            hrLog("D3D11.GetDeviceRemovedReason.after_draw", device->GetDeviceRemovedReason());
            return {};
        }
        const bool pixels = readback();
        DXGI_PRESENT_PARAMETERS params{};
        const HRESULT present = newer ? modern->Present1(1, 0, &params) : legacy->Present(1, 0);
        hrLog(newer ? "Present1" : "Present", present);
        std::printf("PRESENT occluded=%d complete=%d\n", present == DXGI_STATUS_OCCLUDED, present == S_OK);
        hrLog("D3D11.GetDeviceRemovedReason.after_present", device->GetDeviceRemovedReason());
        return {present == S_OK, true, pixels};
    }
};

LRESULT CALLBACK windowProc(HWND hwnd, UINT message, WPARAM wParam, LPARAM lParam)
{
    static ComPtr<ID2D1HwndRenderTarget> hwndTarget;
    static DxgiFrame dxgi;

    if (message == WM_NCCREATE)
    {
        const auto* create = reinterpret_cast<const CREATESTRUCTW*>(lParam);
        SetWindowLongPtrW(hwnd, GWLP_USERDATA, reinterpret_cast<LONG_PTR>(create->lpCreateParams));
        return TRUE;
    }

    auto* state = reinterpret_cast<State*>(GetWindowLongPtrW(hwnd, GWLP_USERDATA));
    switch (message)
    {
    case WM_PAINT:
    {
        PAINTSTRUCT paint{};
        const HDC dc = BeginPaint(hwnd, &paint);
        if (state && dc)
        {
            const Mode& mode = state->mode;
            std::printf("FRAME mode=%s paint=%u\n", mode.name, ++state->paint);
            if (mode.path == Path::gdi || mode.path == Path::dc)
                state->frame = drawDc(mode, dc);
            else if (mode.path == Path::hwnd)
                state->frame = drawHwnd(mode, hwnd, hwndTarget);
            else
            {
                dxgi = {};
                state->frame = dxgi.draw(mode, hwnd);
            }
            std::printf("FRAME_RESULT api=%s readback=%s\n", state->frame.api ? "PASS" : "FAIL",
                !state->frame.pixelsChecked ? "NOT_RUN" : state->frame.pixels ? "PASS" : "FAIL");
        }
        EndPaint(hwnd, &paint);
        return 0;
    }
    case WM_KEYDOWN:
        if (state && (wParam == 'V' || wParam == 'C' || wParam == 'T' || wParam == 'N' || wParam == 'U'))
        {
            const char key = static_cast<char>(wParam);
            std::printf("VISUAL mode=%s paint=%u text=%s marker=%s\n", state->mode.name, state->paint,
                key == 'U' ? "unknown" : key == 'V' || key == 'T' ? "yes" : "no",
                key == 'U' ? "unknown" : key == 'V' || key == 'C' ? "yes" : "no");
            const int result = !state->frame.api ? 1 : key == 'U' ? 4 :
                key != 'V' || (state->frame.pixelsChecked && !state->frame.pixels) ? 3 : 0;
            PostQuitMessage(result);
        }
        return 0;
    case WM_CLOSE:
        std::puts("VISUAL status=NOT_RUN close_without_observation=1");
        PostQuitMessage(4);
        return 0;
    }
    return DefWindowProcW(hwnd, message, wParam, lParam);
}
}

int main(int argc, char** argv)
{
    std::setvbuf(stdout, nullptr, _IONBF, 0);
    if (argc != 2)
    {
        std::puts("Usage: render.exe inventory | gdi | dc | hwnd-{default,retain,software,hardware} | dxgi-{hardware,warp} | dxgi11-{hardware,warp}");
        return 2;
    }
    if (std::strcmp(argv[1], "inventory") == 0)
    {
        environment();
        inventory();
        return 0;
    }
    const Mode* mode = nullptr;
    for (const auto& candidate : modes)
        if (std::strcmp(argv[1], candidate.name) == 0)
            mode = &candidate;
    if (!mode)
        return 2;

    environment();
    State state{*mode, {}, 0};
    const auto instance = GetModuleHandleW(nullptr);
    WNDCLASSW cls{};
    cls.hInstance = instance;
    cls.lpszClassName = windowClass;
    cls.lpfnWndProc = windowProc;
    cls.hCursor = LoadCursorW(nullptr, IDC_ARROW);
    if (!winLog("RegisterClassW", RegisterClassW(&cls)))
        return 2;
    constexpr DWORD style = WS_OVERLAPPED | WS_CAPTION | WS_SYSMENU;
    RECT rect{0, 0, width, height};
    if (!winLog("AdjustWindowRectEx", AdjustWindowRectEx(&rect, style, FALSE, 0)))
        return 2;
    wchar_t title[128]{};
    std::swprintf(title, ARRAYSIZE(title), L"W76 %hs   V both | T text | C marker | N neither | U unknown", mode->name);
    const HWND hwnd = CreateWindowExW(0, windowClass, title, style, CW_USEDEFAULT, CW_USEDEFAULT,
        rect.right - rect.left, rect.bottom - rect.top, nullptr, nullptr, instance, &state);
    if (!winLog("CreateWindowExW", hwnd != nullptr))
        return 2;
    RECT client{};
    if (winLog("GetClientRect", GetClientRect(hwnd, &client)))
        std::printf("WINDOW client=%ldx%ld target=%dx%d\n", client.right - client.left,
            client.bottom - client.top, width, height);
    ShowWindow(hwnd, SW_SHOWNORMAL);
    UpdateWindow(hwnd);
    MSG message{};
    BOOL step;
    while ((step = GetMessageW(&message, nullptr, 0, 0)) > 0)
    {
        TranslateMessage(&message);
        DispatchMessageW(&message);
    }
    DestroyWindow(hwnd);
    if (step < 0)
        return 2;
    return static_cast<int>(message.wParam);
}
