#include <windows.h>
#include <dwmapi.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "dpi-ratio.h"

typedef UINT (WINAPI *SystemDpi)(void);
typedef UINT (WINAPI *WindowDpi)(HWND);

static const char window_class[] = "W76DpiEffective";
static const DWORD sentinel = 0x1234abcdUL;
static unsigned failures;

typedef struct {
    DisplaySize mode, desktop, gdi, metrics, dpi;
    DWORD frequency, orientation, depth;
    int monitors, composition;
} Display;

static DisplaySize positive_size(int width, int height)
{
    return width > 0 && height > 0 ? (DisplaySize){(uint32_t)width,(uint32_t)height}
                                   : (DisplaySize){0,0};
}

static Display capture(void)
{
    Display d = {0};
    DEVMODEA mode = {0};
    mode.dmSize = sizeof(mode);
    if (EnumDisplaySettingsA(NULL, ENUM_CURRENT_SETTINGS, &mode)) {
        d.mode = (DisplaySize){mode.dmPelsWidth, mode.dmPelsHeight};
        d.frequency = mode.dmDisplayFrequency;
        d.orientation = mode.dmDisplayOrientation;
        d.depth = mode.dmBitsPerPel;
    }
    HDC dc = GetDC(NULL);
    if (dc) {
        d.desktop = positive_size(GetDeviceCaps(dc, DESKTOPHORZRES), GetDeviceCaps(dc, DESKTOPVERTRES));
        d.gdi = positive_size(GetDeviceCaps(dc, HORZRES), GetDeviceCaps(dc, VERTRES));
        d.dpi = positive_size(GetDeviceCaps(dc, LOGPIXELSX), GetDeviceCaps(dc, LOGPIXELSY));
        ReleaseDC(NULL, dc);
    }
    d.metrics = positive_size(GetSystemMetrics(SM_CXSCREEN), GetSystemMetrics(SM_CYSCREEN));
    d.monitors = GetSystemMetrics(SM_CMONITORS);
    BOOL composition = FALSE;
    d.composition = SUCCEEDED(DwmIsCompositionEnabled(&composition)) ? !!composition : -1;
    return d;
}

static BOOL same_display(const Display *a, const Display *b)
{
    return same_size(a->mode,b->mode) && same_size(a->desktop,b->desktop) &&
           same_size(a->gdi,b->gdi) && same_size(a->metrics,b->metrics) &&
           same_size(a->dpi,b->dpi) && a->frequency == b->frequency &&
           a->orientation == b->orientation && a->depth == b->depth &&
           a->monitors == b->monitors && a->composition == b->composition;
}

static void ratio(const char *pair, DisplaySize physical, DisplaySize logical,
                  BOOL stable, UINT witness)
{
    static const char *names[] = {"UNSTABLE","UNAVAILABLE","UNITY-UNKNOWN","NO-COMMON-DPI",
                                  "AMBIGUOUS","CANDIDATE"};
    DpiRange r;
    DpiEvidence evidence = dpi_evidence(physical,logical,stable,&r);
    printf("RATIO %s status=%s first=%u last=%u witness-in-range=%d\n",
           pair,names[evidence],r.first,r.last,r.first && witness >= r.first && witness <= r.last);
}

static BOOL setup(BOOL requested_aware, UINT dpi, BOOL *actual)
{
    if (requested_aware && !IsProcessDPIAware() && !SetProcessDPIAware()) return FALSE;
    *actual = !!IsProcessDPIAware();
    Display first = capture();
    Sleep(50);
    Display second = capture();
    BOOL stable = same_display(&first,&second);
    BOOL mismatch = requested_aware != *actual;
    printf("ENV bits=%u requested=%s actual=%s scale=%u mismatch=%d stable=%d monitors=%d composition=%d "
           "gdi-dpi=%u,%u mode=%u,%u desktop=%u,%u gdi-res=%u,%u metrics=%u,%u hz=%lu orientation=%lu depth=%lu\n",
           (unsigned)(sizeof(void *)*8), requested_aware ? "aware" : "default",
           *actual ? "aware" : "unaware", dpi, mismatch, stable, first.monitors, first.composition,
           first.dpi.width,first.dpi.height,first.mode.width,first.mode.height,
           first.desktop.width,first.desktop.height,first.gdi.width,first.gdi.height,
           first.metrics.width,first.metrics.height,(unsigned long)first.frequency,
           (unsigned long)first.orientation,(unsigned long)first.depth);
    if (mismatch && dpi == 96 && !requested_aware)
        puts("SETUP-MISMATCH requested-default actual-aware numerical-only");
    BOOL eligible = stable && first.monitors == 1;
    printf("DISPLAY physical-agreement=%d logical-agreement=%d\n",
           have_size(first.mode) && same_size(first.mode,first.desktop),
           have_size(first.metrics) && same_size(first.metrics,first.gdi));
    ratio("mode/metrics",first.mode,first.metrics,eligible,dpi);
    ratio("desktop/metrics",first.desktop,first.metrics,eligible,dpi);
    ratio("mode/gdi",first.mode,first.gdi,eligible,dpi);
    ratio("desktop/gdi",first.desktop,first.gdi,eligible,dpi);
    UINT expected = *actual ? dpi : 96;
    return eligible && have_size(first.mode) &&
           (!mismatch || (dpi == 96 && !requested_aware)) &&
           first.dpi.width == expected && first.dpi.height == expected;
}

static HWND make_window(const char *title, BOOL visible)
{
    WNDCLASSA wc = {0};
    wc.hInstance = GetModuleHandleA(NULL);
    wc.lpfnWndProc = DefWindowProcA;
    wc.lpszClassName = window_class;
    if (!RegisterClassA(&wc) && GetLastError() != ERROR_CLASS_ALREADY_EXISTS) return NULL;
    HWND hwnd = CreateWindowExA(WS_EX_TOOLWINDOW,window_class,title,WS_POPUP,
                               100,100,420,280,NULL,NULL,wc.hInstance,NULL);
    if (hwnd && visible) ShowWindow(hwnd,SW_SHOWNOACTIVATE);
    return hwnd;
}

static HANDLE peer_event(const char *token, const char *suffix, BOOL create, DWORD access)
{
    char name[160];
    int written = snprintf(name,sizeof(name),"Local\\%s-%s",token,suffix);
    if (written < 0 || (size_t)written >= sizeof(name)) return NULL;
    if (!create) return OpenEventA(access,FALSE,name);
    HANDLE e = CreateEventA(NULL,TRUE,FALSE,name);
    if (e && GetLastError() == ERROR_ALREADY_EXISTS) { CloseHandle(e); return NULL; }
    return e;
}

static int peer(const char *token, BOOL actual)
{
    HANDLE stop = peer_event(token,"stop",FALSE,SYNCHRONIZE);
    HANDLE ready = peer_event(token,actual ? "aware" : "unaware",FALSE,EVENT_MODIFY_STATE);
    HWND hwnd = NULL;
    int rc = 1;
    if (!stop || !ready) goto done;
    hwnd = make_window(token,TRUE);
    RECT client;
    if (!hwnd || !IsWindowVisible(hwnd) || IsIconic(hwnd) || !GetClientRect(hwnd,&client) ||
        client.right < 96 || client.bottom < 96) goto done;
    HRESULT hr = DwmFlush();
    printf("READY actual=%s pid=%lu dwm-flush=0x%08lx\n", actual ? "aware" : "unaware",
           (unsigned long)GetCurrentProcessId(), (unsigned long)hr);
    fflush(stdout);
    if (!SetEvent(ready)) goto done;

    DWORD start = GetTickCount();
    while (GetTickCount()-start < 20000UL) {
        DWORD w = MsgWaitForMultipleObjects(1,&stop,FALSE,100,QS_ALLINPUT);
        if (w == WAIT_OBJECT_0) { rc=0; break; }
        if (w == WAIT_FAILED) break;
        MSG msg;
        while (PeekMessageA(&msg,NULL,0,0,PM_REMOVE)) DispatchMessageA(&msg);
    }
done:
    if (hwnd) DestroyWindow(hwnd);
    if (ready) CloseHandle(ready);
    if (stop) CloseHandle(stop);
    return rc;
}

static void check(const char *label, UINT value, DWORD error, UINT expected, DWORD want_error)
{
    BOOL pass = value == expected && error == want_error;
    printf("OBS %s dpi=%u error=0x%08lx expected=%u expected-error=0x%08lx %s\n",
           label,value,(unsigned long)error,expected,(unsigned long)want_error,pass ? "PASS" : "FAIL");
    if (!pass) ++failures;
}

static void foreign_geometry(HWND hwnd)
{
    RECT frame = {0}, dwm = {0};
    BOOL have_frame = GetWindowRect(hwnd,&frame);
    HRESULT hr = DwmGetWindowAttribute(hwnd,DWMWA_EXTENDED_FRAME_BOUNDS,&dwm,sizeof(dwm));
    RECT client = {0};
    BOOL have_client = GetClientRect(hwnd,&client);
    POINT p = {client.right/2,client.bottom/2};
    have_client = have_client && ClientToScreen(hwnd,&p);
    POINT q = p;
    BOOL forward = have_client && LogicalToPhysicalPoint(hwnd,&q);
    POINT inverse = q;
    BOOL back = forward && PhysicalToLogicalPoint(hwnd,&inverse);
    printf("GEOMETRY frame-ok=%d frame=%ld,%ld,%ld,%ld dwm-hr=0x%08lx dwm=%ld,%ld,%ld,%ld "
           "seed=%ld,%ld forward=%d mapped=%ld,%ld inverse=%d roundtrip=%ld,%ld\n",
           !!have_frame,frame.left,frame.top,frame.right,frame.bottom,(unsigned long)hr,
           dwm.left,dwm.top,dwm.right,dwm.bottom,p.x,p.y,!!forward,q.x,q.y,!!back,inverse.x,inverse.y);
}

static BOOL query_peer(const char *path, BOOL requested, BOOL caller, UINT dpi,
                       unsigned sequence, WindowDpi query)
{
    char token[128], cmd[2*MAX_PATH+256];
    snprintf(token,sizeof(token),"W76DpiEffective-%lu-%lu-%u",
             (unsigned long)GetCurrentProcessId(),(unsigned long)GetTickCount(),sequence);
    HANDLE stop = peer_event(token,"stop",TRUE,0);
    HANDLE waiters[3] = {NULL, peer_event(token,"aware",TRUE,0), peer_event(token,"unaware",TRUE,0)};
    BOOL complete = FALSE;
    if (!stop || !waiters[1] || !waiters[2]) goto done;
    int n = snprintf(cmd,sizeof(cmd),"\"%s\" peer %s %u %s",path,requested ? "aware" : "default",dpi,token);
    if (n < 0 || (size_t)n >= sizeof(cmd)) goto done;
    STARTUPINFOA si = {0};
    PROCESS_INFORMATION pi = {0};
    si.cb = sizeof(si);
    fflush(stdout);
    if (!CreateProcessA(path,cmd,NULL,NULL,FALSE,0,NULL,NULL,&si,&pi)) goto done;
    CloseHandle(pi.hThread);
    waiters[0] = pi.hProcess;
    DWORD signal = WaitForMultipleObjects(3,waiters,FALSE,8000);
    if (signal == WAIT_OBJECT_0+1 || signal == WAIT_OBJECT_0+2) {
        BOOL actual = signal == WAIT_OBJECT_0+1;
        Display before = capture();
        HWND hwnd = FindWindowA(window_class,token);
        DWORD owner = 0, after_owner = 0;
        DWORD thread = hwnd ? GetWindowThreadProcessId(hwnd,&owner) : 0;
        RECT frame, after_frame;
        if (thread && owner == pi.dwProcessId && IsWindowVisible(hwnd) && !IsIconic(hwnd) &&
            GetWindowRect(hwnd,&frame) &&
            (actual == requested || (dpi == 96 && !requested)) &&
            WaitForSingleObject(pi.hProcess,0) == WAIT_TIMEOUT) {
            printf("PEER requested=%s actual=%s owner=%lu ready=1\n",
                   requested ? "aware" : "default",actual ? "aware" : "unaware",(unsigned long)owner);
            foreign_geometry(hwnd);
            SetLastError(sentinel);
            UINT value = query(hwnd);
            DWORD error = GetLastError();
            DWORD after_thread = GetWindowThreadProcessId(hwnd,&after_owner);
            Display after = capture();
            complete = after_thread == thread && after_owner == owner &&
                       same_display(&before,&after) && IsWindowVisible(hwnd) && !IsIconic(hwnd) &&
                       GetWindowRect(hwnd,&after_frame) && EqualRect(&frame,&after_frame) &&
                       WaitForSingleObject(pi.hProcess,0) == WAIT_TIMEOUT;
            if (complete) {
                if (dpi == 96 && caller) check("foreign-numerical",value,error,96,sentinel);
                else if (actual || dpi == 96) {
                    check("foreign-indeterminate",value,error,0,ERROR_NOT_SUPPORTED);
                    if (dpi == 96) puts("NUMERIC-UNSUPPORTED foreign default-unaware caller");
                } else if (dpi == 144 && same_size(before.mode,(DisplaySize){1024,768}))
                    check("foreign-unaware-control",value,error,96,sentinel);
                else if (value) check("foreign-unaware-candidate",value,error,96,sentinel);
                else check("foreign-unaware-observation",value,error,0,ERROR_NOT_SUPPORTED);
            }
        }
    }
    if (!complete) printf("PEER diagnostic-blocked wait=0x%08lx\n",(unsigned long)signal);
    BOOL released = SetEvent(stop);
    DWORD wait = WaitForSingleObject(pi.hProcess,5000), exit_code = 1;
    if (wait == WAIT_OBJECT_0) GetExitCodeProcess(pi.hProcess,&exit_code);
    else {
        TerminateProcess(pi.hProcess,1);
        WaitForSingleObject(pi.hProcess,5000);
    }
    CloseHandle(pi.hProcess);
    complete = complete && released && wait == WAIT_OBJECT_0 && exit_code == 0;
done:
    if (waiters[1]) CloseHandle(waiters[1]);
    if (waiters[2]) CloseHandle(waiters[2]);
    if (stop) CloseHandle(stop);
    return complete;
}

int main(int argc, char **argv)
{
    if (argc != 5 || (strcmp(argv[2],"aware") && strcmp(argv[2],"default"))) return 2;
    if (strcmp(argv[3],"96") && strcmp(argv[3],"120") && strcmp(argv[3],"144") && strcmp(argv[3],"192")) return 2;
    UINT dpi = (UINT)atoi(argv[3]);
    BOOL actual = FALSE;
    if (!setup(!strcmp(argv[2],"aware"),dpi,&actual)) { puts("SETUP FAIL"); return 1; }
    if (!strcmp(argv[1],"witness")) return actual ? 0 : 1;
    if (!strcmp(argv[1],"peer")) return peer(argv[4],actual);
    if (strcmp(argv[1],"observe")) return 2;

    char self[MAX_PATH], dll[MAX_PATH];
    DWORD len = GetModuleFileNameA(NULL,self,ARRAYSIZE(self));
    if (!len || len >= ARRAYSIZE(self)) return 1;
    memcpy(dll,self,len+1);
    char *filename = strrchr(dll,'\\');
    if (!filename || (size_t)(filename-dll)+sizeof("\\w76dpi.dll") > sizeof(dll)) return 1;
    strcpy(filename+1,"w76dpi.dll");
    HMODULE provider = LoadLibraryA(dll);
    if (!provider) return 1;
    FARPROC f = GetProcAddress(provider,"GetDpiForSystem");
    FARPROC g = GetProcAddress(provider,"GetDpiForWindow");
    SystemDpi system_query;
    WindowDpi window_query;
    _Static_assert(sizeof(f) == sizeof(system_query) && sizeof(g) == sizeof(window_query),"function pointer size");
    memcpy(&system_query,&f,sizeof(f));
    memcpy(&window_query,&g,sizeof(g));
    HWND own = make_window("W76DpiEffective-own",FALSE);
    if (!f || !g || !own) return 1;
    HMODULE user = GetModuleHandleA("user32.dll");
    printf("API window-awareness=%d system-dpi-for-process=%d\n",
           GetProcAddress(user,"GetWindowDpiAwarenessContext") != NULL,
           GetProcAddress(user,"GetSystemDpiForProcess") != NULL);

    UINT expected = actual ? dpi : 96;
    SetLastError(sentinel);
    UINT value = system_query();
    DWORD error = GetLastError();
    check("system",value,error,expected,sentinel);
    SetLastError(sentinel);
    value = window_query(own);
    error = GetLastError();
    check("own",value,error,expected,sentinel);
    SetLastError(sentinel);
    value = window_query(NULL);
    error = GetLastError();
    check("invalid-null",value,error,0,ERROR_INVALID_PARAMETER);
    for (unsigned i = 0; i < 4; ++i)
        if (!query_peer(i < 2 ? self : argv[4],i % 2,actual,dpi,i,window_query)) ++failures;
    if (actual != !!IsProcessDPIAware()) ++failures;
    DestroyWindow(own);
    FreeLibrary(provider);
    printf("DIAG-END failures=%u\n",failures);
    return failures ? 1 : 0;
}
