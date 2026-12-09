/* Observe native Win7 transforms with known owned HWNDs. */
#include <windows.h>
#include <dwmapi.h>
#include <winternl.h>
#include <errno.h>
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef NTSTATUS (NTAPI *query_process_fn)(HANDLE, PROCESSINFOCLASS, PVOID, ULONG, PULONG);
typedef BOOL (WINAPI *point_fn)(HWND, LPPOINT);

static const DWORD sentinel = 0x1234abcd;
static const char window_class[] = "W76DpiInternals";
static query_process_fn query_process;

_Static_assert(sizeof(POINT) == 8, "POINT ABI");
_Static_assert(sizeof(PROCESS_BASIC_INFORMATION) == 6 * sizeof(void *), "PBI ABI");

static BOOL transform(const char *label, point_fn fn, HWND window, POINT input,
                      POINT *output, const POINT *expected)
{
    *output = input;
    SetLastError(sentinel);
    BOOL ok = fn(window, output);
    DWORD error = GetLastError();
    printf("POINT %s ok=%d error=0x%08lx in=%ld,%ld out=%ld,%ld",
           label, (int)ok, (unsigned long)error, input.x, input.y, output->x, output->y);
    if (expected) {
        printf(" expected=%ld,%ld matches=%d", expected->x, expected->y,
               !!ok && output->x == expected->x && output->y == expected->y);
    }
    putchar('\n');
    return ok;
}

static void check_handle(DWORD pid, DWORD rights)
{
    SetLastError(sentinel);
    HANDLE process = OpenProcess(rights, FALSE, pid);
    DWORD error = GetLastError();
    printf("OPEN pid=%lu access=0x%08lx ok=%d error=0x%08lx\n",
           (unsigned long)pid, (unsigned long)rights, !!process, (unsigned long)error);
    if (!process)
        return;

    if (rights != SYNCHRONIZE) {
        BOOL wow64 = FALSE;
        SetLastError(sentinel);
        BOOL ok = IsWow64Process(process, &wow64);
        error = GetLastError();
        printf("ARCH ok=%d wow64=%d error=0x%08lx\n", (int)ok, (int)wow64,
               (unsigned long)error);
    }
    if (query_process) {
        PROCESS_BASIC_INFORMATION info = {0};
        ULONG size = 0;
        NTSTATUS status = query_process(process, ProcessBasicInformation, &info, sizeof(info), &size);
        printf("PBI access=0x%08lx status=0x%08lx size=%lu pid=%" PRIuPTR "\n",
               (unsigned long)rights, (unsigned long)(ULONG)status, (unsigned long)size,
               status >= 0 ? (uintptr_t)info.UniqueProcessId : (uintptr_t)0);
    }
    CloseHandle(process);
}

static DWORD window_owner(HWND window, const char *phase)
{
    DWORD pid = 0;
    SetLastError(sentinel);
    DWORD tid = GetWindowThreadProcessId(window, &pid);
    DWORD error = GetLastError();
    printf("OWNER %s hwnd=0x%" PRIxPTR " tid=%lu pid=%lu error=0x%08lx\n",
           phase, (uintptr_t)window, (unsigned long)tid, (unsigned long)pid, (unsigned long)error);
    return tid ? pid : 0;
}

static void measure(HWND window, const POINT logical[2], const POINT physical[2])
{
    RECT rect = {0};
    SetLastError(sentinel);
    BOOL ok = GetWindowRect(window, &rect);
    DWORD error = GetLastError();
    printf("RECT user ok=%d error=0x%08lx box=%ld,%ld,%ld,%ld\n",
           (int)ok, (unsigned long)error, rect.left, rect.top, rect.right, rect.bottom);
    memset(&rect, 0, sizeof(rect));
    HRESULT hr = DwmGetWindowAttribute(window, DWMWA_EXTENDED_FRAME_BOUNDS, &rect, sizeof(rect));
    printf("RECT dwm hr=0x%08lx box=%ld,%ld,%ld,%ld\n",
           (unsigned long)(ULONG)hr, rect.left, rect.top, rect.right, rect.bottom);

    for (unsigned i = 0; i < 2; ++i) {
        POINT result;
        printf("SAMPLE %u\n", i+1);
        transform("L2P", LogicalToPhysicalPoint, window, logical[i], &result, physical ? &physical[i] : NULL);
        if (physical)
            transform("P2L", PhysicalToLogicalPoint, window, physical[i], &result, &logical[i]);
    }
    POINT outside = {0, 0}, result;
    transform("L2P screen-origin", LogicalToPhysicalPoint, window, outside, &result, NULL);
    transform("P2L screen-origin", PhysicalToLogicalPoint, window, outside, &result, NULL);
}

static BOOL calibrate(HWND window, const char *name, BOOL child)
{
    POINT logical[2] = {{32, 32}, {128, 96}}, physical[2];
    if (!child) {
        /* Sample beyond the child, which ends at x=236 in this client. */
        logical[0].x += 240;
        logical[1].x += 240;
    }
    printf("CALIBRATE %s\n", name);
    RECT client;
    if (!GetClientRect(window, &client) ||
        !PtInRect(&client, logical[0]) || !PtInRect(&client, logical[1])) {
        puts("CALIBRATION unavailable for this client size");
        return FALSE;
    }
    for (unsigned i = 0; i < 2; ++i) {
        if (!ClientToScreen(window, &logical[i]) ||
            !transform("calibrate L2P", LogicalToPhysicalPoint, window, logical[i], &physical[i], NULL))
            return FALSE;
    }
    DWORD pid = window_owner(window, "owned");
    printf("READY %s 0x%" PRIx32 " %lu %ld %ld %ld %ld %ld %ld %ld %ld\n", name,
           (uint32_t)(uintptr_t)window, (unsigned long)pid, logical[0].x, logical[0].y, logical[1].x,
           logical[1].y, physical[0].x, physical[0].y, physical[1].x, physical[1].y);
    measure(window, logical, physical);
    return TRUE;
}

static HWND top_window(void)
{
    HINSTANCE self = GetModuleHandleA(NULL);
    WNDCLASSA wc = {0};
    wc.lpfnWndProc = DefWindowProcA;
    wc.hInstance = self;
    wc.lpszClassName = window_class;
    if (!RegisterClassA(&wc))
        return NULL;
    return CreateWindowExA(0, window_class, "Windows76 DPI probe", WS_OVERLAPPEDWINDOW,
                           100, 100, 420, 280, NULL, NULL, self, NULL);
}

static int owned_windows(BOOL serve)
{
    HWND window = top_window();
    if (!window)
        return 1;
    HWND child = CreateWindowExA(0, "STATIC", "Owned child", WS_CHILD | WS_VISIBLE,
                                 16, 16, 220, 130, window, NULL, GetModuleHandleA(NULL), NULL);
    if (!child) {
        DestroyWindow(window);
        return 1;
    }
    ShowWindow(window, SW_SHOWNOACTIVATE);
    UpdateWindow(window);
    /* Allow the stock compositor to publish the visible window before sampling. */
    Sleep(250);
    BOOL top_ok = calibrate(window, "top", FALSE);
    BOOL child_ok = calibrate(child, "child", TRUE);
    fflush(stdout);

    if (serve && (top_ok || child_ok)) {
        puts("OWNER lifetime is five minutes or until the test window is closed.");
        fflush(stdout);
        DWORD start = GetTickCount();
        while (IsWindow(window) && GetTickCount() - start < 300000UL) {
            if (MsgWaitForMultipleObjects(0, NULL, FALSE, 100, QS_ALLINPUT) == WAIT_FAILED)
                break;
            MSG message;
            while (PeekMessageA(&message, NULL, 0, 0, PM_REMOVE)) {
                TranslateMessage(&message);
                DispatchMessageA(&message);
            }
        }
    }
    if (IsWindow(window))
        DestroyWindow(window);
    if (!serve) {
        check_handle(GetCurrentProcessId(), PROCESS_QUERY_INFORMATION);
        check_handle(GetCurrentProcessId(), SYNCHRONIZE);
        const POINT points[2] = {{160, 160}, {220, 220}};
        window_owner(NULL, "null");
        measure(NULL, points, points);
        window_owner(window, "destroyed");
        measure(window, points, points);
    }
    return top_ok && child_ok ? 0 : 1;
}

static BOOL number(const char *text, int base, uint64_t *value)
{
    char *end;
    errno = 0;
    *value = strtoull(text, &end, base);
    return text[0] != '-' && end != text && !*end && !errno;
}

static BOOL coordinate(const char *text, LONG *value)
{
    char *end;
    errno = 0;
    long parsed = strtol(text, &end, 10);
    if (end == text || *end || errno)
        return FALSE;
    *value = (LONG)parsed;
    return TRUE;
}

static int inspect(char **args)
{
    uint64_t raw, pid;
    if (!number(args[0], 16, &raw) || !raw || raw > UINT32_MAX ||
        !number(args[1], 10, &pid) || !pid || pid > UINT32_MAX)
        return 2;
    POINT points[4];
    for (unsigned i = 0; i < ARRAYSIZE(points); ++i) {
        if (!coordinate(args[2+2*i], &points[i].x) || !coordinate(args[3+2*i], &points[i].y))
            return 2;
    }
    HWND window = LongToHandle((LONG)(DWORD)raw);
    if (window_owner(window, "before") != (DWORD)pid)
        return 1;
    check_handle((DWORD)pid, PROCESS_QUERY_LIMITED_INFORMATION);
    check_handle((DWORD)pid, PROCESS_QUERY_INFORMATION);
    check_handle((DWORD)pid, SYNCHRONIZE);
    measure(window, points, points+2);
    return window_owner(window, "after") == (DWORD)pid ? 0 : 1;
}

int main(int argc, char **argv)
{
    if (((argc != 3 || (strcmp(argv[1], "self") && strcmp(argv[1], "owner"))) &&
         (argc != 13 || strcmp(argv[1], "inspect"))) ||
        (strcmp(argv[2], "aware") && strcmp(argv[2], "unaware"))) {
        fputs("Usage: dpi-internals self|owner aware|unaware\n"
              "       dpi-internals inspect aware|unaware HWND PID Lx1 Ly1 Lx2 Ly2 Px1 Py1 Px2 Py2\n",
              stderr);
        return 2;
    }
    BOOL aware = !strcmp(argv[2], "aware");
    if (aware && !SetProcessDPIAware()) {
        fprintf(stderr, "SetProcessDPIAware failed: %lu\n", (unsigned long)GetLastError());
        return 1;
    }

    BOOL wow64 = FALSE, composition = FALSE;
    if (!IsWow64Process(GetCurrentProcess(), &wow64))
        return 1;
    BOOL actual = IsProcessDPIAware();
    HDC dc = GetDC(NULL);
    if (!dc)
        return 1;
    int xdpi = GetDeviceCaps(dc, LOGPIXELSX), ydpi = GetDeviceCaps(dc, LOGPIXELSY);
    ReleaseDC(NULL, dc);
    HRESULT hr = DwmIsCompositionEnabled(&composition);
    printf("ENV bits=%u wow64=%d requested=%s aware=%d dpi=%d,%d monitors=%d dwm-hr=0x%08lx dwm=%d\n",
           (unsigned)(sizeof(void *)*8), (int)wow64, argv[2], (int)actual, xdpi, ydpi,
           GetSystemMetrics(SM_CMONITORS), (unsigned long)(ULONG)hr, (int)composition);
    if (!!actual != !!aware) {
        fputs("Awareness setup did not match the requested mode.\n", stderr);
        return 1;
    }
    HMODULE ntdll = GetModuleHandleA("ntdll.dll");
    FARPROC address = ntdll ? GetProcAddress(ntdll, "NtQueryInformationProcess") : NULL;
    _Static_assert(sizeof(address) == sizeof(query_process), "function pointer ABI");
    memcpy(&query_process, &address, sizeof(address));
    if (!query_process)
        puts("NtQueryInformationProcess absent");
    if (!strcmp(argv[1], "inspect"))
        return inspect(argv+3);
    return owned_windows(!strcmp(argv[1], "owner"));
}
