#include <windows.h>
#include <dwmapi.h>
#include "layout-math.h"

typedef enum { UNSUPPORTED, INVARIANT, CALLER_GEOMETRY, SCALE_PIXELS,
               CALLER_LAYOUT, SESSION_DERIVED } MetricKind;

static MetricKind metric_kind(int index)
{
    switch (index) {
    case SM_CXSCREEN: case SM_CYSCREEN: case SM_CXVIRTUALSCREEN: case SM_CYVIRTUALSCREEN:
    case SM_XVIRTUALSCREEN: case SM_YVIRTUALSCREEN:
        return CALLER_GEOMETRY;
    case SM_CMONITORS: case SM_MOUSEPRESENT: case SM_SWAPBUTTON: case SM_CLEANBOOT:
    case SM_CXBORDER: case SM_CYBORDER: case SM_CXEDGE: case SM_CYEDGE:
    case SM_CXFIXEDFRAME: case SM_CYFIXEDFRAME: case SM_CXDOUBLECLK: case SM_CYDOUBLECLK:
        return INVARIANT;
    case SM_CXPADDEDBORDER:
    case SM_CXVSCROLL: case SM_CYHSCROLL: case SM_CXHSCROLL: case SM_CYVSCROLL:
    case SM_CXICON: case SM_CYICON: case SM_CXSMICON: case SM_CYSMICON:
        return SCALE_PIXELS;
    case SM_CXFRAME: case SM_CYFRAME: case SM_CYCAPTION: case SM_CYMENU:
    case SM_CXSIZE: case SM_CYSIZE:
        return CALLER_LAYOUT;
    case SM_CYSMCAPTION: case SM_CXSMSIZE: case SM_CYSMSIZE:
    case SM_CXCURSOR: case SM_CYCURSOR: case SM_CXMIN: case SM_CYMIN:
        return SESSION_DERIVED;
    default:
        return UNSUPPORTED;
    }
}

typedef struct { UINT dpi; BOOL aware; } MetricSource;

static MetricSource metric_source(void)
{
    MetricSource source = {0, !!IsProcessDPIAware()};
    if (GetSystemMetrics(SM_CMONITORS) != 1) return source;
    HDC dc = GetDC(NULL);
    if (!dc) return source;
    int x = GetDeviceCaps(dc,LOGPIXELSX), y = GetDeviceCaps(dc,LOGPIXELSY);
    ReleaseDC(NULL,dc);
    if (x > 0 && x == y && (source.aware || x == 96)) source.dpi = (UINT)x;
    return source;
}

static BOOL sampled_dpi(UINT dpi)
{
    return dpi == 96 || dpi == 120 || dpi == 144 || dpi == 192;
}

static BOOL layout_settings(MetricSource source, UINT target, NONCLIENTMETRICSW *nc)
{
    BOOL composed = FALSE;
    if (!sampled_dpi(source.dpi) || !sampled_dpi(target) ||
        FAILED(DwmIsCompositionEnabled(&composed)) || !composed)
        return FALSE;
    nc->cbSize = sizeof(*nc);
    if (!SystemParametersInfoW(SPI_GETNONCLIENTMETRICS,sizeof(*nc),nc,0)) return FALSE;
    MetricSource after = metric_source();
    return after.dpi == source.dpi && after.aware == source.aware;
}

static DWORD cross_metric(int index, UINT target, MetricSource source,
                          const NONCLIENTMETRICSW *nc, int *value)
{
    int pixels, fixed = 0;
    switch (index) {
    case SM_CXFRAME: case SM_CYFRAME:
        pixels = nc->iBorderWidth;
        fixed = GetSystemMetrics(index == SM_CXFRAME ? SM_CXFIXEDFRAME : SM_CYFIXEDFRAME);
        break;
    case SM_CXPADDEDBORDER: pixels = nc->iPaddedBorderWidth; break;
    case SM_CYCAPTION: pixels = nc->iCaptionHeight; fixed = 1; break;
    case SM_CYSIZE: pixels = nc->iCaptionHeight; break;
    case SM_CYMENU: pixels = nc->iMenuHeight; fixed = 1; break;
    case SM_CYSMCAPTION:
        if (!source.aware) return ERROR_NOT_SUPPORTED;
        pixels = nc->iSmCaptionHeight; fixed = 1; break;
    case SM_CXVSCROLL: pixels = nc->iScrollWidth; break;
    case SM_CYHSCROLL: pixels = nc->iScrollHeight; break;
    case SM_CXHSCROLL: case SM_CYVSCROLL:
        /* Arrow dimensions have only been measured with square scrollbars. */
        if (nc->iScrollWidth != nc->iScrollHeight) return ERROR_NOT_SUPPORTED;
        pixels = nc->iScrollWidth; break;
    default: return ERROR_NOT_SUPPORTED;
    }
    unsigned anchor;
    if (fixed < 0 || (int64_t)pixels + fixed != GetSystemMetrics(index) ||
        !normalize_pixels(pixels,source.dpi,&anchor))
        return ERROR_NOT_SUPPORTED;
    int scaled;
    if (!scale_pixels(anchor,96,target,&scaled) || (int64_t)scaled + fixed > INT_MAX)
        return ERROR_ARITHMETIC_OVERFLOW;
    *value = scaled + fixed;
    return ERROR_SUCCESS;
}

static DWORD metric_value(int index, UINT dpi, MetricSource source, int *value)
{
    MetricKind kind = metric_kind(index);
    if (kind == UNSUPPORTED) return ERROR_NOT_SUPPORTED;
    if (kind == INVARIANT || kind == CALLER_GEOMETRY) {
        *value = GetSystemMetrics(index);
        return ERROR_SUCCESS;
    }
    if (!source.dpi || (kind == SESSION_DERIVED && !source.aware))
        return ERROR_NOT_SUPPORTED;
    if (dpi == source.dpi) {
        *value = GetSystemMetrics(index);
        return *value >= 0 ? ERROR_SUCCESS : ERROR_NOT_SUPPORTED;
    }
    if (!sampled_dpi(source.dpi) || !sampled_dpi(dpi))
        return ERROR_NOT_SUPPORTED;
    if (index == SM_CXICON || index == SM_CYICON ||
        index == SM_CXSMICON || index == SM_CYSMICON) {
        int pixels = GetSystemMetrics(index);
        if (pixels < 0) return ERROR_NOT_SUPPORTED;
        return scale_pixels((unsigned)pixels,source.dpi,dpi,value)
            ? ERROR_SUCCESS : ERROR_ARITHMETIC_OVERFLOW;
    }
    NONCLIENTMETRICSW nc = {0};
    return layout_settings(source,dpi,&nc) ? cross_metric(index,dpi,source,&nc,value)
                                          : ERROR_NOT_SUPPORTED;
}

int WINAPI GetSystemMetricsForDpi(int index, UINT dpi)
{
    DWORD saved = GetLastError();
    if (!dpi || index < 0 || index > 0x2004) {
        SetLastError(ERROR_INVALID_PARAMETER);
        return 0;
    }
    int value;
    MetricKind kind = metric_kind(index);
    MetricSource source = {0, FALSE};
    if (kind == SCALE_PIXELS || kind == CALLER_LAYOUT || kind == SESSION_DERIVED)
        source = metric_source();
    DWORD error = metric_value(index,dpi,source,&value);
    SetLastError(error ? error : saved);
    return error ? 0 : value;
}

typedef enum { SHAPE_NONE, SHAPE_BORDER, SHAPE_CAPTION, SHAPE_TOOL,
               SHAPE_CLIENT_EDGE, SHAPE_UNKNOWN } WindowShape;

static WindowShape shape_for(DWORD style, DWORD ex, BOOL menu)
{
    if (menu) return style == WS_OVERLAPPEDWINDOW && ex == 0 ? SHAPE_CAPTION : SHAPE_UNKNOWN;
    if (ex == 0) {
        switch (style) {
        case 0: case WS_POPUP: return SHAPE_NONE;
        case WS_BORDER: case WS_CHILD | WS_BORDER: return SHAPE_BORDER;
        case WS_CAPTION: case WS_OVERLAPPEDWINDOW:
        case WS_OVERLAPPEDWINDOW | WS_HSCROLL | WS_VSCROLL: return SHAPE_CAPTION;
        default: break;
        }
    }
    if (style == WS_POPUP && ex == WS_EX_STATICEDGE) return SHAPE_BORDER;
    if (style == (WS_CAPTION | WS_SYSMENU) && ex == WS_EX_DLGMODALFRAME) return SHAPE_CAPTION;
    if (style == WS_OVERLAPPEDWINDOW && ex == WS_EX_TOOLWINDOW) return SHAPE_TOOL;
    if (style == WS_OVERLAPPEDWINDOW && ex == WS_EX_CLIENTEDGE) return SHAPE_CLIENT_EDGE;
    return SHAPE_UNKNOWN;
}

static DWORD components(WindowShape shape, BOOL menu, UINT dpi, MetricSource source,
                        const NONCLIENTMETRICSW *nc, LayoutParts *parts)
{
    if (shape == SHAPE_NONE) return ERROR_SUCCESS;
    if (shape == SHAPE_BORDER) {
        int x = GetSystemMetrics(SM_CXBORDER), y = GetSystemMetrics(SM_CYBORDER);
        if (x < 0 || y < 0) return ERROR_NOT_SUPPORTED;
        parts->x = x; parts->y = y;
        return ERROR_SUCCESS;
    }
    int x, y, padding, caption, menu_height = 0, edge_x = 0, edge_y = 0;
    struct { int index; int *value; } steps[] = {
        {SM_CXFRAME,&x}, {SM_CYFRAME,&y}, {SM_CXPADDEDBORDER,&padding},
        {shape == SHAPE_TOOL ? SM_CYSMCAPTION : SM_CYCAPTION,&caption},
        {SM_CYMENU,&menu_height}
    };
    for (unsigned i=0; i < (menu ? 5U : 4U); ++i) {
        DWORD error = nc ? cross_metric(steps[i].index,dpi,source,nc,steps[i].value)
                         : metric_value(steps[i].index,dpi,source,steps[i].value);
        if (error) return error;
    }
    if (shape == SHAPE_CLIENT_EDGE) {
        edge_x = GetSystemMetrics(SM_CXEDGE);
        edge_y = GetSystemMetrics(SM_CYEDGE);
        if (edge_x < 0 || edge_y < 0) return ERROR_NOT_SUPPORTED;
    }
    *parts = (LayoutParts){(int64_t)x+padding,(int64_t)y+padding,caption,menu_height,edge_x,edge_y};
    return ERROR_SUCCESS;
}

BOOL WINAPI AdjustWindowRectExForDpi(LPRECT rect, DWORD style, BOOL menu, DWORD ex, UINT dpi)
{
    DWORD saved = GetLastError();
    if (!rect || !dpi || rect->right < rect->left || rect->bottom < rect->top) {
        SetLastError(ERROR_INVALID_PARAMETER);
        return FALSE;
    }
    WindowShape shape = shape_for(style,ex,menu);
    MetricSource source = {0,FALSE};
    if (shape != SHAPE_NONE && shape != SHAPE_BORDER && shape != SHAPE_UNKNOWN)
        source = metric_source();
    LayoutParts parts = {0};
    RECT legacy = {0,0,320,180};
    LayoutRect reference = {0,0,320,180};
    if (shape == SHAPE_UNKNOWN ||
        components(shape,menu,source.dpi,source,NULL,&parts) ||
        !expand_layout(&reference,parts) || !AdjustWindowRectEx(&legacy,style,menu,ex) ||
        reference.left != legacy.left || reference.top != legacy.top ||
        reference.right != legacy.right || reference.bottom != legacy.bottom) {
        SetLastError(ERROR_NOT_SUPPORTED);
        return FALSE;
    }
    if (source.dpi && source.dpi != dpi) {
        NONCLIENTMETRICSW nc = {0};
        DWORD error = layout_settings(source,dpi,&nc)
            ? components(shape,menu,dpi,source,&nc,&parts) : ERROR_NOT_SUPPORTED;
        if (error) { SetLastError(error); return FALSE; }
    }
    LayoutRect output = {rect->left,rect->top,rect->right,rect->bottom};
    if (!expand_layout(&output,parts)) {
        SetLastError(ERROR_ARITHMETIC_OVERFLOW);
        return FALSE;
    }
    *rect = (RECT){output.left,output.top,output.right,output.bottom};
    SetLastError(saved);
    return TRUE;
}
