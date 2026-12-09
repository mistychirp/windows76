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

static unsigned total, failed;
static MetricsForDpi metric;
static RectForDpi adjust;

static void assertion(BOOL pass)
{
    ++total;
    if (!pass) ++failed;
}

static BOOL same_rect(RECT a, RECT b)
{
    return a.left == b.left && a.top == b.top && a.right == b.right && a.bottom == b.bottom;
}

static void rect_case(const char *label, unsigned input_id, RECT *r, DWORD style, BOOL menu,
                      DWORD ex, UINT dpi, RECT expected, DWORD want_error)
{
    SetLastError(sentinel);
    BOOL ok = adjust(r,style,menu,ex,dpi);
    DWORD error = GetLastError();
    BOOL pass = (!!ok == (want_error == sentinel)) && error == want_error &&
                (!r || same_rect(*r,expected));
    printf("RECT %s input=%u dpi=%u ok=%d error=0x%08lx expected-error=0x%08lx "
           "out=%ld,%ld,%ld,%ld expected=%ld,%ld,%ld,%ld %s\n",
           label,input_id,dpi,!!ok,(unsigned long)error,(unsigned long)want_error,
           r?r->left:0L,r?r->top:0L,r?r->right:0L,r?r->bottom:0L,
           expected.left,expected.top,expected.right,expected.bottom,pass?"PASS":"FAIL");
    assertion(pass);
}

static void metric_case(unsigned i, UINT dpi, int expected, DWORD want_error)
{
    SetLastError(sentinel);
    int value = metric(metrics[i].index,dpi);
    DWORD error = GetLastError();
    BOOL pass = value == expected && error == want_error;
    printf("METRIC %s dpi=%u value=%d expected=%d error=0x%08lx expected-error=0x%08lx %s\n",
           metrics[i].name,dpi,value,expected,(unsigned long)error,(unsigned long)want_error,
           pass?"PASS":"FAIL");
    assertion(pass);
}

static void metric_cases(UINT caller_dpi, BOOL aware)
{
    /* Categories refer to positions in the unchanged reference corpus above. */
    for (unsigned i=0;i<ARRAYSIZE(metrics);++i) {
        int index=metrics[i].index;
        int legacy=GetSystemMetrics(index);
        BOOL passthrough = i<10 || (i>=13 && i<=18) || i==38 || i==39;
        BOOL session = i==20 || i==24 || i==25 || (i>=34 && i<=37);
        BOOL scale = i==12 || (i>=26 && i<=33);
        for (unsigned j=0;j<ARRAYSIZE(dpis);++j) {
            UINT dpi=dpis[j];
            if (index<0 || index==32767) metric_case(i,dpi,0,ERROR_INVALID_PARAMETER);
            else if (passthrough || (dpi==caller_dpi && (!session || aware)))
                metric_case(i,dpi,legacy,sentinel);
            else if (scale) metric_case(i,dpi,MulDiv(legacy,(int)dpi,(int)caller_dpi),sentinel);
            else metric_case(i,dpi,0,ERROR_NOT_SUPPORTED);
        }
    }
    metric_case(0,0,0,ERROR_INVALID_PARAMETER);
}

static void rectangle_cases(UINT caller_dpi, BOOL aware)
{
    for (unsigned i=0;i<ARRAYSIZE(styles);++i) for (unsigned k=0;k<ARRAYSIZE(inputs);++k) {
        RECT legacy=inputs[k];
        if (!AdjustWindowRectEx(&legacy,styles[i].style,styles[i].menu,styles[i].ex)) {
            puts("LEGACY RECT CONTROL FAIL");
            assertion(FALSE);
            continue;
        }
        for (unsigned j=0;j<ARRAYSIZE(dpis);++j) {
            RECT output=inputs[k];
            UINT dpi=dpis[j];
            BOOL supported=i==0 || i==1 || i==3 || i==9 || i==10 ||
                (dpi==caller_dpi && (i!=7 || aware));
            rect_case(styles[i].name,k,&output,styles[i].style,styles[i].menu,styles[i].ex,dpi,
                      supported?legacy:inputs[k],supported?sentinel:ERROR_NOT_SUPPORTED);
        }
    }
    RECT output=inputs[0];
    rect_case("zero-dpi",0,&output,WS_BORDER,FALSE,0,0,output,ERROR_INVALID_PARAMETER);
    rect_case("null",0,NULL,WS_BORDER,FALSE,0,96,output,ERROR_INVALID_PARAMETER);
    rect_case("unsupported-style",0,&output,WS_VISIBLE,FALSE,0,96,output,ERROR_NOT_SUPPORTED);
    output=(RECT){10,0,0,10};
    rect_case("inverted",0,&output,WS_BORDER,FALSE,0,96,output,ERROR_INVALID_PARAMETER);
    output=(RECT){-2147483647L-1,0,100,100};
    rect_case("overflow",0,&output,WS_BORDER,FALSE,0,96,output,ERROR_ARITHMETIC_OVERFLOW);
}

static void settings_snapshot(void)
{
    NONCLIENTMETRICSW nc={0};
    nc.cbSize=sizeof(nc);
    ICONMETRICSW icons={0};
    icons.cbSize=sizeof(icons);
    BOOL have_nc=SystemParametersInfoW(SPI_GETNONCLIENTMETRICS,sizeof(nc),&nc,0);
    BOOL have_icons=SystemParametersInfoW(SPI_GETICONMETRICS,sizeof(icons),&icons,0);
    printf("SETTINGS ncm=%d border=%d pad=%d scroll=%d,%d "
           "caption=%d,%d font-height=%ld small=%d,%d font-height=%ld "
           "menu=%d,%d font-height=%ld icons=%d spacing=%d,%d font-height=%ld\n",
           !!have_nc,nc.iBorderWidth,nc.iPaddedBorderWidth,nc.iScrollWidth,nc.iScrollHeight,
           nc.iCaptionWidth,nc.iCaptionHeight,nc.lfCaptionFont.lfHeight,
           nc.iSmCaptionWidth,nc.iSmCaptionHeight,nc.lfSmCaptionFont.lfHeight,
           nc.iMenuWidth,nc.iMenuHeight,nc.lfMenuFont.lfHeight,
           !!have_icons,icons.iHorzSpacing,icons.iVertSpacing,icons.lfFont.lfHeight);
}

int main(int argc, char **argv)
{
    if (argc!=3 || (strcmp(argv[1],"default") && strcmp(argv[1],"aware")) ||
        (strcmp(argv[2],"96") && strcmp(argv[2],"120") &&
         strcmp(argv[2],"144") && strcmp(argv[2],"192"))) return 2;
    BOOL requested=!strcmp(argv[1],"aware");
    if (requested && !IsProcessDPIAware() && !SetProcessDPIAware()) return 1;
    BOOL aware=!!IsProcessDPIAware();
    UINT session=(UINT)atoi(argv[2]), caller_dpi=aware?session:96;
    HDC dc=GetDC(NULL);
    if (!dc) return 1;
    int x=GetDeviceCaps(dc,LOGPIXELSX), y=GetDeviceCaps(dc,LOGPIXELSY);
    ReleaseDC(NULL,dc);
    DEVMODEW mode={0};
    mode.dmSize=sizeof(mode);
    BOOL physical=EnumDisplaySettingsW(NULL,ENUM_CURRENT_SETTINGS,&mode);
    printf("LAYOUT-ENV bits=%u requested=%s actual=%s session=%u gdi=%d,%d "
           "mode-ok=%d mode=%lu,%lu monitors=%d\n",
           (unsigned)(sizeof(void *)*8),argv[1],aware?"aware":"unaware",session,x,y,
           !!physical,(unsigned long)mode.dmPelsWidth,(unsigned long)mode.dmPelsHeight,
           GetSystemMetrics(SM_CMONITORS));
    if (aware != requested) puts("AWARENESS-MISMATCH");
    if (!physical || GetSystemMetrics(SM_CMONITORS)!=1 ||
        x!=(int)caller_dpi || y!=x || (aware!=requested && (requested || session!=96))) {
        puts("SETUP FAIL"); return 1;
    }
    settings_snapshot();
    char path[MAX_PATH];
    DWORD len=GetModuleFileNameA(NULL,path,ARRAYSIZE(path));
    if (!len || len>=ARRAYSIZE(path)) return 1;
    char *end=strrchr(path,'\\');
    if (!end || (size_t)(end-path)+sizeof("\\w76dpi.dll")>sizeof(path)) return 1;
    strcpy(end+1,"w76dpi.dll");
    HMODULE dll=LoadLibraryA(path);
    if (!dll) return 1;
    FARPROC f=GetProcAddress(dll,"GetSystemMetricsForDpi"), g=GetProcAddress(dll,"AdjustWindowRectExForDpi");
    if (!f || !g) return 1;
    _Static_assert(sizeof(f)==sizeof(metric) && sizeof(g)==sizeof(adjust),"function pointer size");
    memcpy(&metric,&f,sizeof(f)); memcpy(&adjust,&g,sizeof(g));
    const char *names[] = {"GetDpiForSystem","GetDpiForWindow",
                           "GetSystemMetricsForDpi","AdjustWindowRectExForDpi"};
    for (unsigned i=0;i<ARRAYSIZE(names);++i) {
        FARPROC by_name=GetProcAddress(dll,names[i]);
        BOOL pass=by_name && by_name==GetProcAddress(dll,MAKEINTRESOURCEA(i+1));
        printf("EXPORT %s ordinal=%u %s\n",names[i],i+1,pass?"PASS":"FAIL");
        assertion(pass);
    }
    metric_cases(caller_dpi,aware);
    rectangle_cases(caller_dpi,aware);
    assertion(aware==!!IsProcessDPIAware());
    FreeLibrary(dll);
    printf("LAYOUT-END assertions=%u failed=%u\n",total,failed);
    return failed?1:0;
}
