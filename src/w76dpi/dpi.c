#include <windows.h>
#include <dwmapi.h>
#include "geometry.h"

#define DEFAULT_DPI 96U

static UINT screen_dpi(void)
{
    HDC dc = GetDC(NULL);
    if (!dc) return 0;
    int x = GetDeviceCaps(dc, LOGPIXELSX);
    int y = GetDeviceCaps(dc, LOGPIXELSY);
    ReleaseDC(NULL, dc);
    return x > 0 && x == y ? (UINT)x : 0;
}

static UINT result(UINT dpi, DWORD saved, DWORD failure)
{
    SetLastError(dpi ? saved : failure);
    return dpi;
}

UINT WINAPI GetDpiForSystem(void)
{
    DWORD saved = GetLastError();
    UINT dpi = IsProcessDPIAware() ? screen_dpi() : DEFAULT_DPI;
    return result(dpi, saved, ERROR_NOT_SUPPORTED);
}

typedef struct {
    RECT frame;
    POINT origin, end;
} Geometry;

static BOOL geometry(HWND hwnd, Geometry *g)
{
    RECT client;
    if (!IsWindowVisible(hwnd) || IsIconic(hwnd) || GetAncestor(hwnd, GA_ROOT) != hwnd ||
        !GetWindowRect(hwnd, &g->frame) || !GetClientRect(hwnd, &client))
        return FALSE;
    if (g->frame.left < 0 || g->frame.top < 0 ||
        g->frame.right > GetSystemMetrics(SM_CXSCREEN) ||
        g->frame.bottom > GetSystemMetrics(SM_CYSCREEN))
        return FALSE;
    g->origin = (POINT){client.left, client.top};
    g->end = (POINT){client.right, client.bottom};
    if (!ClientToScreen(hwnd, &g->origin) || !ClientToScreen(hwnd, &g->end))
        return FALSE;
    return (int64_t)g->end.x - g->origin.x >= 96 &&
           (int64_t)g->end.y - g->origin.y >= 96;
}

static BOOL same_geometry(const Geometry *a, const Geometry *b)
{
    return EqualRect(&a->frame, &b->frame) &&
           a->origin.x == b->origin.x && a->origin.y == b->origin.y &&
           a->end.x == b->end.x && a->end.y == b->end.y;
}

static BOOL sample(HWND hwnd, const POINT seeds[3], BOOL inverse_first, UINT dpi)
{
    DpiPoint logical[3], physical[3];
    for (unsigned i = 0; i < 3; ++i) {
        POINT p = seeds[i], roundtrip;
        if (!(inverse_first ? PhysicalToLogicalPoint(hwnd, &p)
                            : LogicalToPhysicalPoint(hwnd, &p)))
            return FALSE;
        roundtrip = p;
        if (!(inverse_first ? LogicalToPhysicalPoint(hwnd, &roundtrip)
                            : PhysicalToLogicalPoint(hwnd, &roundtrip)) ||
            distance(roundtrip.x, seeds[i].x) > 1 ||
            distance(roundtrip.y, seeds[i].y) > 1)
            return FALSE;
        logical[i] = inverse_first ? (DpiPoint){p.x, p.y}
                                   : (DpiPoint){seeds[i].x, seeds[i].y};
        physical[i] = inverse_first ? (DpiPoint){seeds[i].x, seeds[i].y}
                                    : (DpiPoint){p.x, p.y};
    }
    return scaled_samples(logical, physical, dpi);
}

static UINT foreign_dpi(HWND hwnd, UINT effective_dpi)
{
    if (GetSystemMetrics(SM_CMONITORS) != 1) return 0;
    if (effective_dpi == DEFAULT_DPI) return DEFAULT_DPI;

    BOOL composition = FALSE;
    Geometry before, after;
    if (FAILED(DwmIsCompositionEnabled(&composition)) || !composition ||
        !geometry(hwnd, &before))
        return 0;
    int64_t dx = (int64_t)before.end.x - before.origin.x;
    int64_t dy = (int64_t)before.end.y - before.origin.y;
    LONG x1 = (LONG)(before.origin.x + dx / 4), x2 = (LONG)(before.end.x - dx / 4);
    LONG y1 = (LONG)(before.origin.y + dy / 4), y2 = (LONG)(before.end.y - dy / 4);
    const POINT seeds[3] = {{x1, y1}, {x2, y1}, {x1, y2}};
    if ((!sample(hwnd, seeds, TRUE, effective_dpi) &&
         !sample(hwnd, seeds, FALSE, effective_dpi)) ||
        !geometry(hwnd, &after) || !same_geometry(&before, &after))
        return 0;
    return DEFAULT_DPI;
}

UINT WINAPI GetDpiForWindow(HWND hwnd)
{
    DWORD saved = GetLastError(), owner = 0, after_owner = 0;
    DWORD thread = hwnd ? GetWindowThreadProcessId(hwnd, &owner) : 0;
    if (!thread) return result(0, saved,
                               !hwnd || !IsWindow(hwnd) ? ERROR_INVALID_PARAMETER
                                                       : ERROR_NOT_SUPPORTED);
    BOOL aware = IsProcessDPIAware();
    UINT effective_dpi = aware ? screen_dpi() : 0;
    UINT dpi = owner == GetCurrentProcessId()
        ? (aware ? effective_dpi : DEFAULT_DPI)
        : foreign_dpi(hwnd, effective_dpi);
    DWORD after_thread = GetWindowThreadProcessId(hwnd, &after_owner);
    if (!after_thread && !IsWindow(hwnd))
        return result(0, saved, ERROR_INVALID_PARAMETER);
    if (after_thread != thread || after_owner != owner)
        dpi = 0;
    return result(dpi, saved, ERROR_NOT_SUPPORTED);
}
