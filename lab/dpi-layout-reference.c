#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef int (WINAPI *MetricsForDpi)(int, UINT);
typedef BOOL (WINAPI *RectForDpi)(LPRECT,DWORD,BOOL,DWORD,UINT);
static const DWORD sentinel = 0x1234abcdUL;
static const UINT dpis[] = {96,120,144,192};
#define M(x) {#x,x}
static const struct { const char *name; int index; } metrics[] = {
    M(SM_CXSCREEN), M(SM_CYSCREEN), M(SM_CXVIRTUALSCREEN), M(SM_CYVIRTUALSCREEN),
    M(SM_XVIRTUALSCREEN), M(SM_YVIRTUALSCREEN), M(SM_CMONITORS), M(SM_MOUSEPRESENT),
    M(SM_SWAPBUTTON), M(SM_CLEANBOOT), M(SM_CXFRAME), M(SM_CYFRAME),
    M(SM_CXPADDEDBORDER), M(SM_CXBORDER), M(SM_CYBORDER), M(SM_CXEDGE), M(SM_CYEDGE),
    M(SM_CXFIXEDFRAME), M(SM_CYFIXEDFRAME), M(SM_CYCAPTION), M(SM_CYSMCAPTION),
    M(SM_CYMENU), M(SM_CXSIZE), M(SM_CYSIZE), M(SM_CXSMSIZE), M(SM_CYSMSIZE),
    M(SM_CXVSCROLL), M(SM_CYHSCROLL), M(SM_CXHSCROLL), M(SM_CYVSCROLL),
    M(SM_CXICON), M(SM_CYICON), M(SM_CXSMICON), M(SM_CYSMICON),
    M(SM_CXCURSOR), M(SM_CYCURSOR), M(SM_CXMIN), M(SM_CYMIN),
    M(SM_CXDOUBLECLK), M(SM_CYDOUBLECLK), {"invalid-negative",-1}, {"invalid-large",32767}
};
#undef M
static const struct { const char *name; DWORD style, ex; BOOL menu; } styles[] = {
    {"bare",0,0,FALSE},
    {"popup",WS_POPUP,0,FALSE},
    {"caption",WS_CAPTION,0,FALSE},
    {"border",WS_BORDER,0,FALSE},
    {"dialog",WS_CAPTION|WS_SYSMENU,WS_EX_DLGMODALFRAME,FALSE},
    {"overlapped",WS_OVERLAPPEDWINDOW,0,FALSE},
    {"overlapped-menu",WS_OVERLAPPEDWINDOW,0,TRUE},
    {"tool",WS_OVERLAPPEDWINDOW,WS_EX_TOOLWINDOW,FALSE},
    {"client-edge",WS_OVERLAPPEDWINDOW,WS_EX_CLIENTEDGE,FALSE},
    {"static-edge",WS_POPUP,WS_EX_STATICEDGE,FALSE},
    {"child",WS_CHILD|WS_BORDER,0,FALSE},
    {"scrollbars",WS_OVERLAPPEDWINDOW|WS_HSCROLL|WS_VSCROLL,0,FALSE}
};
static const RECT inputs[] = {{0,0,320,180},{-17,23,304,204}};

int main(int argc, char **argv)
{
    if (argc != 4 ||
        (strcmp(argv[1],"native") && strcmp(argv[1],"legacy")) ||
        (strcmp(argv[2],"default") && strcmp(argv[2],"aware")) ||
        (strcmp(argv[3],"96") && strcmp(argv[3],"144"))) return 2;
    BOOL native = !strcmp(argv[1],"native");
    BOOL requested = !strcmp(argv[2],"aware");
    UINT session = (UINT)atoi(argv[3]);
    if (requested && !IsProcessDPIAware() && !SetProcessDPIAware()) return 1;
    BOOL actual = !!IsProcessDPIAware();
    HDC dc = GetDC(NULL);
    if (!dc) return 1;
    int x = GetDeviceCaps(dc,LOGPIXELSX), y = GetDeviceCaps(dc,LOGPIXELSY);
    ReleaseDC(NULL,dc);
    DEVMODEW mode = {0};
    mode.dmSize = sizeof(mode);
    BOOL have_mode = EnumDisplaySettingsW(NULL,ENUM_CURRENT_SETTINGS,&mode);
    int monitors = GetSystemMetrics(SM_CMONITORS);
    printf("ENV bits=%u provider=%s requested=%s actual=%s session=%u gdi=%d,%d monitors=%d mode-ok=%d mode=%lu,%lu\n",
           (unsigned)(sizeof(void *)*8),argv[1],argv[2],actual?"aware":"unaware",session,x,y,
           monitors,!!have_mode,(unsigned long)mode.dmPelsWidth,(unsigned long)mode.dmPelsHeight);
    if (actual != requested) puts("AWARENESS-MISMATCH");
    if (!have_mode || monitors != 1 || x != y || x != (int)(actual?session:96) ||
        (actual != requested && (native || requested || session != 96))) {
        puts("SETUP FAIL"); return 1;
    }
    HMODULE user = GetModuleHandleW(L"user32.dll");
    FARPROC f = GetProcAddress(user,"GetSystemMetricsForDpi");
    FARPROC g = GetProcAddress(user,"AdjustWindowRectExForDpi");
    MetricsForDpi metric;
    RectForDpi adjust;
    _Static_assert(sizeof(f)==sizeof(metric) && sizeof(g)==sizeof(adjust),"function pointer size");
    memcpy(&metric,&f,sizeof(f)); memcpy(&adjust,&g,sizeof(g));
    printf("EXPORTS metric=%d rect=%d\n",f!=NULL,g!=NULL);
    if (native && (!f || !g)) return 3;
    unsigned count=0;
    for (unsigned i=0;i<ARRAYSIZE(metrics);++i) {
        SetLastError(sentinel);
        int value=GetSystemMetrics(metrics[i].index);
        DWORD err=GetLastError();
        printf("METRIC %s index=%d dpi=legacy value=%d error=0x%08lx\n",
               metrics[i].name,metrics[i].index,value,(unsigned long)err);
        ++count;
        if (native) for (unsigned j=0;j<ARRAYSIZE(dpis);++j) {
            SetLastError(sentinel);
            value=metric(metrics[i].index,dpis[j]);
            err=GetLastError();
            printf("METRIC %s index=%d dpi=%u value=%d error=0x%08lx\n",
                   metrics[i].name,metrics[i].index,dpis[j],value,(unsigned long)err);
            ++count;
        }
    }
    for (unsigned i=0;i<ARRAYSIZE(styles);++i) for (unsigned k=0;k<ARRAYSIZE(inputs);++k) {
        RECT r=inputs[k];
        SetLastError(sentinel);
        BOOL ok=AdjustWindowRectEx(&r,styles[i].style,styles[i].menu,styles[i].ex);
        DWORD err=GetLastError();
        printf("RECT %s input=%u dpi=legacy ok=%d error=0x%08lx out=%ld,%ld,%ld,%ld\n",
               styles[i].name,k,!!ok,(unsigned long)err,r.left,r.top,r.right,r.bottom);
        ++count;
        if (native) for (unsigned j=0;j<ARRAYSIZE(dpis);++j) {
            r=inputs[k];
            SetLastError(sentinel);
            ok=adjust(&r,styles[i].style,styles[i].menu,styles[i].ex,dpis[j]);
            err=GetLastError();
            printf("RECT %s input=%u dpi=%u ok=%d error=0x%08lx out=%ld,%ld,%ld,%ld\n",
                   styles[i].name,k,dpis[j],!!ok,(unsigned long)err,r.left,r.top,r.right,r.bottom);
            ++count;
        }
    }
    printf("LAYOUT-END observations=%u awareness-unchanged=%d\n",count,actual==!!IsProcessDPIAware());
    return actual==!!IsProcessDPIAware()?0:1;
}
