#include <windows.h>
#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include "w76dpi-cross-corpus.h"

typedef int (WINAPI *Metric)(int,UINT);
typedef BOOL (WINAPI *Adjust)(LPRECT,DWORD,BOOL,DWORD,UINT);
static Metric metric;
static Adjust adjust;
static unsigned calls, successes, expected_refusals, failures, different_values;

static BOOL equal_rect(RECT a, RECT b)
{
    return a.left==b.left && a.top==b.top && a.right==b.right && a.bottom==b.bottom;
}

static void record(const char *label, UINT dpi, BOOL good, BOOL supported,
                   BOOL expected_supported, DWORD error)
{
    ++calls;
    successes += !!supported;
    expected_refusals += !expected_supported;
    failures += !good;
    printf("CROSS %s dpi=%u observed=%s expected=%s error=%lu %s\n",
           label,dpi,supported?"success":"failure",expected_supported?"success":"refusal",
           (unsigned long)error,good?"PASS":"FAIL");
}

static void check_metric(int index, const char *label, UINT dpi, int expected, BOOL allowed)
{
    SetLastError(sentinel);
    int val=metric(index,dpi);
    DWORD error=GetLastError();
    BOOL got=error==sentinel;
    different_values += got && allowed && val!=expected;
#ifdef BASELINE
    /* The historical successful scrollbar values can differ from the target corpus. */
    BOOL good=got==allowed && (allowed || (val==0 && error==ERROR_NOT_SUPPORTED));
#else
    BOOL good=allowed ? got && val==expected : val==0 && error==ERROR_NOT_SUPPORTED;
#endif
    record(label,dpi,good,got,allowed,error);
    printf("VALUE actual=%d expected-corpus=%d\n",val,expected);
}

static void corpus(UINT caller, BOOL aware)
{
    for (unsigned i=0;i<sizeof(readings)/sizeof(readings[0]);++i) {
        const Reading *r=&readings[i];
        BOOL same=r->dpi==caller;
#ifdef BASELINE
        BOOL expanded=same;
#else
        BOOL expanded=TRUE;
#endif
        const struct { int index; const char *name; int expected; BOOL allowed; } tests[] = {
            {SM_CXFRAME,"frame-x",r->frame,expanded}, {SM_CYFRAME,"frame-y",r->frame,expanded},
            {SM_CXPADDEDBORDER,"pad",r->pad,TRUE}, {SM_CYCAPTION,"caption",r->realized_caption,expanded},
            {SM_CYMENU,"menu",r->realized_menu,expanded}, {SM_CYSIZE,"caption-button-height",r->caption_height,expanded},
            {SM_CYSMCAPTION,"small-caption",r->realized_small,expanded && aware},
            {SM_CXVSCROLL,"vertical-width",r->scroll,TRUE}, {SM_CYHSCROLL,"horizontal-height",r->scroll,TRUE},
            {SM_CXHSCROLL,"horizontal-arrow",r->scroll,TRUE}, {SM_CYVSCROLL,"vertical-arrow",r->scroll,TRUE},
            {SM_CXSIZE,"caption-width",r->caption_width,same},
            {SM_CXSMSIZE,"small-button-width",r->small,same && aware},
            {SM_CYSMSIZE,"small-button-height",r->small,same && aware},
            {SM_CXCURSOR,"cursor-x",r->cursor,same && aware}, {SM_CYCURSOR,"cursor-y",r->cursor,same && aware},
            {SM_CXMIN,"min-x",r->min_x,same && aware}, {SM_CYMIN,"min-y",r->min_y,same && aware}
        };
        for (unsigned j=0;j<sizeof(tests)/sizeof(tests[0]);++j) {
            check_metric(tests[j].index,tests[j].name,r->dpi,tests[j].expected,tests[j].allowed);
            if (same && tests[j].allowed && GetSystemMetrics(tests[j].index)!=tests[j].expected) {
                printf("LEGACY-METRIC mismatch=%s\n",tests[j].name);
                ++failures;
            }
        }
        for (unsigned shape=0;shape<3;++shape) {
            static const char *labels[]={"overlapped","overlapped-menu","tool"};
            BOOL allowed=expanded && (shape!=2 || aware);
            RECT rect=client;
            SetLastError(sentinel);
            BOOL got=adjust(&rect,WS_OVERLAPPEDWINDOW,shape==1,shape==2?WS_EX_TOOLWINDOW:0,r->dpi);
            DWORD error=GetLastError();
            BOOL good=allowed ? got && error==sentinel && equal_rect(rect,r->outer[shape])
                              : !got && error==ERROR_NOT_SUPPORTED && equal_rect(rect,client);
            if (same && allowed) {
                RECT legacy=client;
                if (!AdjustWindowRectEx(&legacy,WS_OVERLAPPEDWINDOW,shape==1,shape==2?WS_EX_TOOLWINDOW:0) ||
                    !equal_rect(rect,legacy)) {
                    printf("LEGACY-RECT mismatch=%s\n",labels[shape]);
                    good=FALSE;
                }
            }
            record(labels[shape],r->dpi,good,got,allowed,error);
            printf("RECT actual=%ld,%ld,%ld,%ld expected-corpus=%ld,%ld,%ld,%ld\n",
                   (long)rect.left,(long)rect.top,(long)rect.right,(long)rect.bottom,
                   (long)r->outer[shape].left,(long)r->outer[shape].top,
                   (long)r->outer[shape].right,(long)r->outer[shape].bottom);
        }
    }
}

#ifndef _WIN32
#include <assert.h>
#include "../src/w76dpi/layout-math.h"

int WINAPI GetSystemMetricsForDpi(int,UINT);
BOOL WINAPI AdjustWindowRectExForDpi(LPRECT,DWORD,BOOL,DWORD,UINT);
static const Reading *session;
static BOOL aware_mode;
static BOOL inconsistent, legacy_changed, composition=TRUE;
static DWORD last_error;
static int scroll_delta;
static const Reading *caller(void) { return aware_mode ? session : &readings[0]; }

int GetSystemMetrics(int index)
{
    const Reading *r=caller();
    last_error=5; /* Exercise LastError preservation even if dependencies change it. */
    switch (index) {
    case SM_CMONITORS: case SM_CXBORDER: case SM_CYBORDER: return 1;
    case SM_CXEDGE: case SM_CYEDGE: return 2;
    case SM_CXFIXEDFRAME: case SM_CYFIXEDFRAME: return r->fixed_frame;
    case SM_CXFRAME: case SM_CYFRAME: return r->frame;
    case SM_CXPADDEDBORDER: return r->pad;
    case SM_CYCAPTION: return r->realized_caption;
    case SM_CYSIZE: return r->caption_height;
    case SM_CXSIZE: return r->caption_width;
    case SM_CYMENU: return r->realized_menu;
    case SM_CYSMCAPTION: return session->realized_small;
    case SM_CXSMSIZE: case SM_CYSMSIZE: return session->small;
    case SM_CXVSCROLL: case SM_CYHSCROLL: case SM_CXHSCROLL: case SM_CYVSCROLL: return r->scroll+scroll_delta;
    case SM_CXCURSOR: case SM_CYCURSOR: return session->cursor;
    case SM_CXMIN: return session->min_x;
    case SM_CYMIN: return session->min_y;
    default: return 0;
    }
}
BOOL IsProcessDPIAware(void) { return aware_mode; }
HDC GetDC(void *window) { (void)window; return &last_error; }
int GetDeviceCaps(HDC dc,int index) { (void)dc; (void)index; return (int)caller()->dpi; }
int ReleaseDC(void *window,HDC dc) { (void)window; (void)dc; return 1; }
DWORD GetLastError(void) { return last_error; }
void SetLastError(DWORD error) { last_error=error; }
LONG DwmIsCompositionEnabled(BOOL *composed) { *composed=composition; return 0; }
BOOL SystemParametersInfoW(UINT action,UINT size,void *data,UINT flags)
{
    assert(action==SPI_GETNONCLIENTMETRICS && size==sizeof(NONCLIENTMETRICSW) && flags==0);
    NONCLIENTMETRICSW *nc=data;
    assert(nc->cbSize==size);
    const Reading *r=caller();
    nc->iBorderWidth=r->border+inconsistent;
    nc->iPaddedBorderWidth=r->pad;
    nc->iCaptionHeight=r->caption_height;
    nc->iMenuHeight=r->menu;
    nc->iScrollWidth=nc->iScrollHeight=r->scroll+scroll_delta;
    nc->iSmCaptionHeight=session->small;
    return TRUE;
}
BOOL AdjustWindowRectEx(RECT *rect,DWORD style,BOOL menu,DWORD ex)
{
    assert(equal_rect(*rect,client));
    if (style==WS_BORDER) *rect=(RECT){-1,-1,321,181};
    else {
        assert(style==WS_OVERLAPPEDWINDOW);
        *rect=caller()->outer[ex==WS_EX_TOOLWINDOW?2:!!menu];
    }
    if (legacy_changed) --rect->top;
    return TRUE;
}

int main(void)
{
    metric=GetSystemMetricsForDpi;
    adjust=AdjustWindowRectExForDpi;
    aware_mode=TRUE;
    for (unsigned i=0;i<4;++i) {
        session=&readings[i];
        corpus(session->dpi,TRUE);
    }
    aware_mode=FALSE;
    session=&readings[2]; corpus(96,FALSE);
    session=&readings[3]; corpus(96,FALSE);
#ifdef BASELINE
    assert(calls==504 && successes==200 && different_values==12);
#else
    assert(calls==504 && successes==350 && different_values==0);
    unsigned anchor;
    int rounded;
    assert(normalize_pixels(26,144,&anchor) && anchor==17);
    assert(scale_pixels(anchor,96,120,&rounded) && rounded==21);
    assert(scale_pixels(anchor,96,192,&rounded) && rounded==34);
    assert(!normalize_pixels(35,192,&anchor));
    assert(!normalize_pixels(1,48,&anchor));
    assert(!scale_pixels(INT_MAX,96,192,&rounded));
    aware_mode=TRUE;
    inconsistent=TRUE;
    RECT r=client;
    assert(!adjust(&r,WS_OVERLAPPEDWINDOW,TRUE,0,96) && last_error==50 && equal_rect(r,client));
    assert(metric(SM_CXFRAME,96)==0 && last_error==50);
    inconsistent=FALSE;
    legacy_changed=TRUE;
    assert(!adjust(&r,WS_OVERLAPPEDWINDOW,FALSE,0,96) && last_error==50 && equal_rect(r,client));
    legacy_changed=FALSE;
    scroll_delta=1;
    assert(metric(SM_CXVSCROLL,96)==0 && last_error==50);
    scroll_delta=0;
    composition=FALSE;
    assert(metric(SM_CYCAPTION,96)==0 && last_error==50);
    SetLastError(sentinel);
    assert(metric(SM_CYCAPTION,192)==43 && last_error==sentinel);
    composition=TRUE;
    r=(RECT){INT32_MIN,0,100,100};
    RECT before=r;
    assert(!adjust(&r,WS_OVERLAPPEDWINDOW,FALSE,0,96) && last_error==534 && equal_rect(r,before));
    assert(!adjust(NULL,WS_BORDER,FALSE,0,96) && last_error==87);
    assert(metric(-1,96)==0 && last_error==87);
    assert(metric(SM_CXFRAME,0)==0 && last_error==87);
#endif
    printf("COVERAGE calls=%u successes=%u expected-refusals=%u wrong-success-values=%u failures=%u\n",
           calls,successes,expected_refusals,different_values,failures);
    return failures?1:0;
}
#else
typedef UINT (WINAPI *SystemDpi)(void);
typedef UINT (WINAPI *WindowDpi)(HWND);

int main(int argc,char **argv)
{
    if (argc!=3 || (strcmp(argv[1],"aware") && strcmp(argv[1],"default"))) return 2;
    UINT dpi=(UINT)atoi(argv[2]);
    BOOL supported=FALSE;
    for (unsigned i=0;i<4;++i) if (readings[i].dpi==dpi) supported=TRUE;
    if (!supported) return 2;
    BOOL requested=!strcmp(argv[1],"aware"), actual=!!IsProcessDPIAware();
    UINT caller=actual?dpi:96;
    HDC dc=GetDC(NULL);
    if (!dc) return 1;
    int x=GetDeviceCaps(dc,LOGPIXELSX), y=GetDeviceCaps(dc,LOGPIXELSY);
    ReleaseDC(NULL,dc);
    printf("ENV requested=%s actual=%s session=%u gdi=%d,%d bits=%u\n",
           argv[1],actual?"aware":"unaware",dpi,x,y,(unsigned)(sizeof(void *)*8));
    if (x!=(int)caller || x!=y || GetSystemMetrics(SM_CMONITORS)!=1 ||
        (actual!=requested && (requested || dpi!=96))) {
        puts("SETUP BLOCKED"); return 1;
    }
    NONCLIENTMETRICSW nc={0};
    nc.cbSize=sizeof(nc);
    BOOL ncm=SystemParametersInfoW(SPI_GETNONCLIENTMETRICS,sizeof(nc),&nc,0);
    printf("NCM ok=%d border=%d pad=%d scroll=%d,%d caption=%d small=%d menu=%d fixed=%d,%d\n",
           !!ncm,nc.iBorderWidth,nc.iPaddedBorderWidth,nc.iScrollWidth,nc.iScrollHeight,
           nc.iCaptionHeight,nc.iSmCaptionHeight,nc.iMenuHeight,
           GetSystemMetrics(SM_CXFIXEDFRAME),GetSystemMetrics(SM_CYFIXEDFRAME));
    char path[MAX_PATH];
    DWORD length=GetModuleFileNameA(NULL,path,sizeof(path));
    if (!length || length>=sizeof(path)) return 1;
    char *end=strrchr(path,'\\');
    if (!end || (size_t)(end-path)+sizeof("\\w76dpi.dll")>sizeof(path)) return 1;
    strcpy(end+1,"w76dpi.dll");
    HMODULE dll=LoadLibraryA(path);
    if (!dll) return 1;
    const char *names[]={"GetDpiForSystem","GetDpiForWindow","GetSystemMetricsForDpi","AdjustWindowRectExForDpi"};
    FARPROC f[4];
    for (unsigned i=0;i<4;++i) {
        f[i]=GetProcAddress(dll,names[i]);
        if (!f[i] || f[i]!=GetProcAddress(dll,MAKEINTRESOURCEA(i+1))) return 1;
    }
    SystemDpi system_query;
    WindowDpi window_query;
    _Static_assert(sizeof(f[0])==sizeof(system_query) && sizeof(f[0])==sizeof(window_query) &&
                   sizeof(f[0])==sizeof(metric) && sizeof(f[0])==sizeof(adjust),"function pointer size");
    memcpy(&system_query,&f[0],sizeof(system_query));
    memcpy(&window_query,&f[1],sizeof(window_query));
    memcpy(&metric,&f[2],sizeof(metric));
    memcpy(&adjust,&f[3],sizeof(adjust));
    HWND own=CreateWindowExW(0,L"STATIC",L"Windows76 cross layout",WS_POPUP,0,0,320,180,NULL,NULL,NULL,NULL);
    if (!own) return 1;
    SetLastError(sentinel);
    UINT value=system_query();
    BOOL system_ok=GetLastError()==sentinel && value==caller;
    SetLastError(sentinel);
    value=window_query(own);
    BOOL own_ok=GetLastError()==sentinel && value==caller;
    DestroyWindow(own);
    SetLastError(sentinel);
    value=window_query(NULL);
    BOOL invalid_ok=GetLastError()==ERROR_INVALID_PARAMETER && !value;
    printf("PREVIOUS-QUERIES system=%d own=%d invalid=%d\n",system_ok,own_ok,invalid_ok);
    if (!system_ok || !own_ok || !invalid_ok) ++failures;
    corpus(caller,actual);

    RECT rect={INT32_MIN,0,320,180}, before=rect;
    SetLastError(sentinel);
    BOOL ok=adjust(&rect,WS_OVERLAPPEDWINDOW,FALSE,0,caller==96?144:96);
    BOOL overflow_ok=!ok && GetLastError()==ERROR_ARITHMETIC_OVERFLOW && equal_rect(rect,before);
    SetLastError(sentinel);
    BOOL null_ok=!adjust(NULL,WS_BORDER,FALSE,0,96) && GetLastError()==ERROR_INVALID_PARAMETER;
    SetLastError(sentinel);
    BOOL zero_ok=metric(SM_CXFRAME,0)==0 && GetLastError()==ERROR_INVALID_PARAMETER;
    printf("NEGATIVES atomic-overflow=%d null=%d zero-dpi=%d\n",overflow_ok,null_ok,zero_ok);
    if (!overflow_ok || !null_ok || !zero_ok) ++failures;
    if (!!IsProcessDPIAware()!=actual) ++failures;
    FreeLibrary(dll);
    printf("COVERAGE calls=%u successes=%u expected-refusals=%u wrong-success-values=%u failures=%u\n",
           calls,successes,expected_refusals,different_values,failures);
    return failures?1:0;
}
#endif
