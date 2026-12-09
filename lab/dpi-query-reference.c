/* Native DPI reference observations. No injection or system modifications. */
#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef UINT (WINAPI *system_fn)(void);
typedef UINT (WINAPI *window_fn)(HWND);
static system_fn get_system;
static window_fn get_window;
static unsigned failures;
static const DWORD sentinel = 0x1234abcdUL;
static const char klass[] = "W76DpiQuery";

static int setup(const char *mode, UINT dpi)
{
    BOOL aware = !strcmp(mode,"aware");
    if (!aware && strcmp(mode,"unaware")) return 0;
    if (aware && !SetProcessDPIAware()) return 0;
    if (!!IsProcessDPIAware() != !!aware) return 0;
    HDC dc = GetDC(NULL);
    if (!dc) return 0;
    int x = GetDeviceCaps(dc,LOGPIXELSX), y = GetDeviceCaps(dc,LOGPIXELSY);
    ReleaseDC(NULL,dc);
    UINT expected = aware ? dpi : 96;
    return x == (int)expected && y == (int)expected &&
           GetSystemMetrics(SM_CMONITORS) == 1;
}

static HWND make_window(const char *title)
{
    WNDCLASSA wc = {0};
    wc.lpfnWndProc = DefWindowProcA;
    wc.hInstance = GetModuleHandleA(NULL);
    wc.lpszClassName = klass;
    if (!RegisterClassA(&wc) && GetLastError()!=ERROR_CLASS_ALREADY_EXISTS)
        return NULL;
    return CreateWindowExA(0,klass,title,WS_OVERLAPPEDWINDOW,
        40,40,320,180,NULL,NULL,wc.hInstance,NULL);
}

static int peer(const char *token)
{
    HANDLE stop = OpenEventA(SYNCHRONIZE,FALSE,token);
    if (!stop) return 1;
    HWND hwnd = make_window(token);
    if (!hwnd) { CloseHandle(stop); return 1; }
    DWORD start = GetTickCount();
    int rc = 1;
    while (GetTickCount()-start < 25000UL) {
        DWORD w = MsgWaitForMultipleObjects(1,&stop,FALSE,100,QS_ALLINPUT);
        if (w == WAIT_OBJECT_0) { rc=0; break; }
        if (w == WAIT_FAILED) break;
        MSG msg;
        while (PeekMessageA(&msg,NULL,0,0,PM_REMOVE)) {
            TranslateMessage(&msg); DispatchMessageA(&msg);
        }
    }
    DestroyWindow(hwnd);
    CloseHandle(stop);
    return rc;
}

static void record(const char *name, UINT value, DWORD error, UINT expected)
{
    printf("OBS %s dpi=%u last-error=0x%08lx expected=%u %s\n",
        name,value,(unsigned long)error,expected,value==expected?"PASS":"FAIL");
    if (value!=expected) ++failures;
}

static void query_system(const char *name, UINT expected)
{
    SetLastError(sentinel);
    UINT n=get_system();
    DWORD error=GetLastError();
    record(name,n,error,expected);
}

static void query_window(const char *name, HWND hwnd, UINT expected)
{
    SetLastError(sentinel);
    UINT n=get_window(hwnd);
    DWORD error=GetLastError();
    record(name,n,error,expected);
}

static int query_peer(const char *path, const char *arch, const char *mode,
                      UINT dpi, unsigned sequence)
{
    char token[128], cmd[2*MAX_PATH+256], label[80];
    int n=snprintf(token,sizeof(token),"Local\\W76DpiQuery-%lu-%lu-%u",
        (unsigned long)GetCurrentProcessId(),(unsigned long)GetTickCount(),sequence);
    if (n<0 || (size_t)n>=sizeof(token)) return 0;
    HANDLE stop=CreateEventA(NULL,TRUE,FALSE,token);
    DWORD event_error=GetLastError();
    if (!stop) return 0;
    if (event_error==ERROR_ALREADY_EXISTS) { CloseHandle(stop); return 0; }
    n=snprintf(cmd,sizeof(cmd),"\"%s\" peer %s %u %s",path,mode,dpi,token);
    if (n<0 || (size_t)n>=sizeof(cmd)) { CloseHandle(stop); return 0; }
    STARTUPINFOA si={0};
    PROCESS_INFORMATION pi={0};
    si.cb=sizeof(si);
    if (!CreateProcessA(path,cmd,NULL,NULL,FALSE,0,NULL,NULL,&si,&pi)) {
        printf("PEER launch-error=%lu\n",(unsigned long)GetLastError());
        CloseHandle(stop); return 0;
    }
    CloseHandle(pi.hThread);
    HWND hwnd=NULL;
    for (unsigned i=0;i<200;++i) {
        if (WaitForSingleObject(pi.hProcess,0)!=WAIT_TIMEOUT) break;
        HWND candidate=FindWindowA(klass,token);
        DWORD pid=0;
        if (candidate && GetWindowThreadProcessId(candidate,&pid) && pid==pi.dwProcessId) {
            hwnd=candidate; break;
        }
        Sleep(50);
    }
    if (hwnd) {
        snprintf(label,sizeof(label),"peer-%s-%s",arch,mode);
        query_window(label,hwnd,!strcmp(mode,"aware")?dpi:96);
    } else {
        puts("PEER window-not-ready");
    }
    BOOL released=SetEvent(stop);
    DWORD wait=WaitForSingleObject(pi.hProcess,5000), exit_code=1;
    if (wait==WAIT_OBJECT_0) GetExitCodeProcess(pi.hProcess,&exit_code);
    else {
        /* Only the child created above can be terminated. */
        TerminateProcess(pi.hProcess,1);
        WaitForSingleObject(pi.hProcess,5000);
    }
    CloseHandle(pi.hProcess); CloseHandle(stop);
    return hwnd && released && wait==WAIT_OBJECT_0 && exit_code==0;
}

int main(int argc, char **argv)
{
    if (argc!=5 || (strcmp(argv[1],"query") && strcmp(argv[1],"peer")) ||
        (strcmp(argv[3],"96") && strcmp(argv[3],"144"))) return 2;
    UINT dpi=(UINT)atoi(argv[3]);
    if (!setup(argv[2],dpi)) {
        fprintf(stderr,"SETUP FAIL mode=%s dpi=%u\n",argv[2],dpi);
        return 1;
    }
    if (!strcmp(argv[1],"peer")) return peer(argv[4]);
    HMODULE user=GetModuleHandleA("user32.dll");
    FARPROC f=user?GetProcAddress(user,"GetDpiForSystem"):NULL;
    FARPROC g=user?GetProcAddress(user,"GetDpiForWindow"):NULL;
    if (!f || !g) { puts("NATIVE EXPORTS ABSENT"); return 3; }
    _Static_assert(sizeof(f)==sizeof(get_system),"function pointer size");
    _Static_assert(sizeof(g)==sizeof(get_window),"function pointer size");
    memcpy(&get_system,&f,sizeof(f)); memcpy(&get_window,&g,sizeof(g));
    char self[MAX_PATH];
    DWORD len=GetModuleFileNameA(NULL,self,ARRAYSIZE(self));
    if (!len || len>=ARRAYSIZE(self)) return 1;
    UINT expected=!strcmp(argv[2],"aware")?dpi:96;
    printf("QUERY-BEGIN bits=%u mode=%s session-dpi=%u sentinel=0x%08lx\n",
        (unsigned)(sizeof(void *)*8),argv[2],dpi,(unsigned long)sentinel);
    query_system("system-before",expected);
    HWND own=make_window("W76DpiQuery-own");
    if (!own) return 1;
    HWND child=CreateWindowExA(0,"STATIC","child",WS_CHILD,0,0,20,20,
        own,NULL,GetModuleHandleA(NULL),NULL);
    if (!child) { DestroyWindow(own); return 1; }
    query_window("own-top",own,expected);
    query_window("own-child",child,expected);
    query_window("null",NULL,0);
    HWND stale=make_window("W76DpiQuery-stale");
    if (!stale || !DestroyWindow(stale) || IsWindow(stale)) {
        DestroyWindow(own); return 1;
    }
    query_window("destroyed",stale,0);
    const char *modes[]={"unaware","aware"};
    for (unsigned i=0;i<2;++i) {
        if (!query_peer(self,"same",modes[i],dpi,i)) ++failures;
        if (!query_peer(argv[4],"other",modes[i],dpi,i+2)) ++failures;
    }
    query_system("system-after",expected);
    DestroyWindow(own);
    printf("QUERY-END bits=%u mode=%s session-dpi=%u failures=%u\n",
        (unsigned)(sizeof(void *)*8),argv[2],dpi,failures);
    return failures?1:0;
}
