/* Stock DPI observations: no hooks, no system settings changes. */
#include <windows.h>
#include <dwmapi.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <wchar.h>

static int dpi_x = 96;
static BOOL aware;
static void rect(const char *label, RECT r)
{
    printf("%s=%ld,%ld,%ld,%ld size=%ldx%ld\n", label,
           (long)r.left, (long)r.top, (long)r.right, (long)r.bottom,
           (long)(r.right-r.left), (long)(r.bottom-r.top));
}
static LRESULT CALLBACK window_proc(HWND hwnd, UINT msg, WPARAM wp, LPARAM lp)
{
    if (msg == WM_PAINT) {
        PAINTSTRUCT paint;
        HDC dc = BeginPaint(hwnd, &paint);
        if (dc) {
            HFONT font = CreateFontW(-MulDiv(12,dpi_x,72),0,0,0,FW_NORMAL,
                FALSE,FALSE,FALSE,DEFAULT_CHARSET,OUT_DEFAULT_PRECIS,
                CLIP_DEFAULT_PRECIS,DEFAULT_QUALITY,DEFAULT_PITCH,L"Segoe UI");
            HGDIOBJ old = font ? SelectObject(dc,font) : NULL;
            SetBkMode(dc,TRANSPARENT);
            const wchar_t *title = aware ? L"System DPI aware" : L"DPI unaware";
            TextOutW(dc,12,12,title,(int)wcslen(title));
            const wchar_t *sample = L"Windows76 - 12 pt / 100 DIP ruler";
            TextOutW(dc,12,MulDiv(42,dpi_x,96),sample,(int)wcslen(sample));
            int x = 12 + MulDiv(100,dpi_x,96), y = MulDiv(90,dpi_x,96);
            MoveToEx(dc,12,y,NULL); LineTo(dc,x,y);
            MoveToEx(dc,12,y-5,NULL); LineTo(dc,12,y+5);
            MoveToEx(dc,x,y-5,NULL); LineTo(dc,x,y+5);
            if (old && old != HGDI_ERROR) SelectObject(dc,old);
            if (font) DeleteObject(font);
        }
        EndPaint(hwnd,&paint);
        return 0;
    }
    if (msg == WM_TIMER || msg == WM_CLOSE) {
        DestroyWindow(hwnd);
        return 0;
    }
    if (msg == WM_DESTROY) {
        PostQuitMessage(0);
        return 0;
    }
    return DefWindowProcW(hwnd,msg,wp,lp);
}

static void inventory(HMODULE module, const char *name, const char *const *apis, size_t count)
{
    for (size_t i=0;i<count;++i)
        printf("API %s!%s %s\n",name,apis[i],
               module && GetProcAddress(module,apis[i]) ? "PRESENT" : "ABSENT");
}

int main(int argc, char **argv)
{
    if (argc != 3 || (strcmp(argv[1],"aware") && strcmp(argv[1],"unaware")) ||
        (strcmp(argv[2],"96") && strcmp(argv[2],"144")))
        return 2;
    aware = !strcmp(argv[1],"aware");
    int expected = atoi(argv[2]);
    /* Controlled fresh process; select awareness before querying or creating UI. */
    if (aware && !SetProcessDPIAware()) {
        printf("SetProcessDPIAware failed error=%lu\n",(unsigned long)GetLastError());
        return 1;
    }
    BOOL actual = IsProcessDPIAware();
    printf("DPI-BEGIN bits=%u mode=%s requested-session-dpi=%d actual-aware=%d\n",
           (unsigned)(sizeof(void *)*8),argv[1],expected,(int)actual);
    if (!!actual != !!aware) return 1;
    HDC dc = GetDC(NULL);
    if (!dc) return 1;
    dpi_x = GetDeviceCaps(dc,LOGPIXELSX);
    int dpi_y = GetDeviceCaps(dc,LOGPIXELSY);
    printf("GDI dpi=%dx%d resolution=%dx%d\n",dpi_x,dpi_y,
           GetDeviceCaps(dc,HORZRES),GetDeviceCaps(dc,VERTRES));
    ReleaseDC(NULL,dc);
    if (dpi_x <= 0 || dpi_y <= 0 || (aware && (dpi_x != expected || dpi_y != expected))) {
        puts("Unexpected DPI: check session logoff/logon and requested scale.");
        return 1;
    }
    DEVMODEW mode = {0};
    mode.dmSize = sizeof(mode);
    if (!EnumDisplaySettingsW(NULL,ENUM_CURRENT_SETTINGS,&mode)) return 1;
    printf("DISPLAY pixels=%lux%lu bpp=%lu refresh=%lu monitors=%d\n",
           (unsigned long)mode.dmPelsWidth,(unsigned long)mode.dmPelsHeight,
           (unsigned long)mode.dmBitsPerPel,(unsigned long)mode.dmDisplayFrequency,
           GetSystemMetrics(SM_CMONITORS));
    printf("METRICS screen=%dx%d virtual=%d,%d,%dx%d caption=%d frame=%d,%d\n",
           GetSystemMetrics(SM_CXSCREEN),GetSystemMetrics(SM_CYSCREEN),
           GetSystemMetrics(SM_XVIRTUALSCREEN),GetSystemMetrics(SM_YVIRTUALSCREEN),
           GetSystemMetrics(SM_CXVIRTUALSCREEN),GetSystemMetrics(SM_CYVIRTUALSCREEN),
           GetSystemMetrics(SM_CYCAPTION),GetSystemMetrics(SM_CXSIZEFRAME),GetSystemMetrics(SM_CYSIZEFRAME));
    BOOL composition=FALSE;
    HRESULT hr=DwmIsCompositionEnabled(&composition);
    printf("DWM hr=0x%08lx enabled=%d\n",(unsigned long)(DWORD)hr,(int)composition);

    static const char *const user_apis[] = {
        "GetDpiForWindow","GetDpiForSystem","GetSystemMetricsForDpi",
        "AdjustWindowRectExForDpi","SystemParametersInfoForDpi",
        "GetWindowDpiAwarenessContext","GetThreadDpiAwarenessContext",
        "SetThreadDpiAwarenessContext","SetProcessDpiAwarenessContext",
        "EnableNonClientDpiScaling","LogicalToPhysicalPointForPerMonitorDPI",
        "PhysicalToLogicalPointForPerMonitorDPI"
    };
    static const char *const shcore_apis[] = {
        "GetDpiForMonitor","GetProcessDpiAwareness","SetProcessDpiAwareness"
    };
    inventory(GetModuleHandleW(L"user32.dll"),"user32",user_apis,ARRAYSIZE(user_apis));
    wchar_t system[MAX_PATH];
    UINT len=GetSystemDirectoryW(system,ARRAYSIZE(system));
    if (!len || len>=ARRAYSIZE(system) || len+ARRAYSIZE(L"\\shcore.dll")>ARRAYSIZE(system)) return 1;
    wcscpy(system+len,L"\\shcore.dll");
    HMODULE shcore=LoadLibraryW(system);
    printf("SHCORE load=%d error=%lu\n",!!shcore,
           (unsigned long)(shcore ? 0 : GetLastError()));
    inventory(shcore,"shcore",shcore_apis,ARRAYSIZE(shcore_apis));
    if (shcore) FreeLibrary(shcore);

    WNDCLASSW cls={0};
    cls.lpfnWndProc=window_proc;
    cls.hInstance=GetModuleHandleW(NULL);
    cls.hCursor=LoadCursorW(NULL,MAKEINTRESOURCEW(32512));
    cls.hbrBackground=(HBRUSH)(INT_PTR)(COLOR_WINDOW+1);
    cls.lpszClassName=L"W76StockDpi";
    if (!RegisterClassW(&cls)) return 1;
    DWORD style=WS_OVERLAPPEDWINDOW;
    RECT wanted={0,0,MulDiv(320,dpi_x,96),MulDiv(180,dpi_y,96)};
    rect("REQUEST-client",wanted);
    if (!AdjustWindowRectEx(&wanted,style,FALSE,0)) return 1;
    rect("ADJUSTED-outer",wanted);
    HWND hwnd=CreateWindowExW(0,cls.lpszClassName,
        aware ? L"Windows76 | System DPI aware" : L"Windows76 | DPI unaware",
        style,40,40,wanted.right-wanted.left,wanted.bottom-wanted.top,
        NULL,NULL,cls.hInstance,NULL);
    if (!hwnd) return 1;
    ShowWindow(hwnd,SW_SHOWNORMAL);
    UpdateWindow(hwnd);
    RECT client, outer;
    if (!GetClientRect(hwnd,&client) || !GetWindowRect(hwnd,&outer)) {
        DestroyWindow(hwnd); return 1;
    }
    rect("CLIENT",client); rect("WINDOW",outer);
    HMONITOR monitor=MonitorFromWindow(hwnd,MONITOR_DEFAULTTONEAREST);
    MONITORINFO info={0};
    info.cbSize=sizeof(info);
    if (!GetMonitorInfoW(monitor,&info)) { DestroyWindow(hwnd); return 1; }
    rect("MONITOR",info.rcMonitor); rect("WORKAREA",info.rcWork);
    POINT p={(client.right-client.left)/2,(client.bottom-client.top)/2};
    POINT original=p;
    if (!ClientToScreen(hwnd,&p)) { DestroyWindow(hwnd); return 1; }
    POINT logical=p;
    SetLastError(0);
    BOOL converted=LogicalToPhysicalPoint(hwnd,&p);
    DWORD error=converted ? 0 : GetLastError();
    printf("POINT logical=%ld,%ld physical=%ld,%ld success=%d error=%lu\n",
           (long)logical.x,(long)logical.y,(long)p.x,(long)p.y,(int)converted,(unsigned long)error);
    if (converted) {
        SetLastError(0);
        BOOL back=PhysicalToLogicalPoint(hwnd,&p);
        DWORD back_error=back ? 0 : GetLastError();
        printf("POINT reverse=%ld,%ld success=%d error=%lu\n",
               (long)p.x,(long)p.y,(int)back,(unsigned long)back_error);
    }
    p=logical;
    if (!ScreenToClient(hwnd,&p) || p.x!=original.x || p.y!=original.y) {
        DestroyWindow(hwnd); return 1;
    }
    fflush(stdout);
    if (!SetTimer(hwnd,1,6000,NULL)) { DestroyWindow(hwnd); return 1; }
    MSG msg;
    BOOL result;
    while ((result=GetMessageW(&msg,NULL,0,0))>0) {
        TranslateMessage(&msg); DispatchMessageW(&msg);
    }
    if (result<0) return 1;
    printf("DPI-END bits=%u mode=%s requested-session-dpi=%d PASS\n",
           (unsigned)(sizeof(void *)*8),argv[1],expected);
    return 0;
}
