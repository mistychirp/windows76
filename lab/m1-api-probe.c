/*
 * Windows76 M1 API probe: independent tests based on documented Win32 contracts.
 * One case per process. No compatibility-layer code or newer static imports.
 */
#include <limits.h>
#include <stdio.h>
#include <stdint.h>
#include <string.h>
#include <windows.h>

enum { OK = 0, MISMATCH = 1, HARNESS = 2, ABSENT = 3 };
typedef VOID (WINAPI *native_fn)(LPSYSTEM_INFO);
typedef BOOL (WINAPI *wow64_2_fn)(HANDLE, USHORT *, USHORT *);
typedef UINT (WINAPI *dpi_window_fn)(HWND);

_Static_assert(sizeof(USHORT) == 2, "Win32 USHORT width");
_Static_assert(sizeof(UINT) == 4, "Win32 UINT width");
_Static_assert(sizeof(BOOL) == 4, "Win32 BOOL width");
_Static_assert(sizeof(native_fn) == sizeof(FARPROC), "native function pointer");
_Static_assert(sizeof(wow64_2_fn) == sizeof(FARPROC), "WOW64 function pointer");
_Static_assert(sizeof(dpi_window_fn) == sizeof(FARPROC), "DPI function pointer");

static void json_string(const char *s)
{
    putchar('"');
    for (; *s; ++s) {
        unsigned char c = (unsigned char)*s;
        if (c == '"' || c == '\\')
            printf("\\%c", c);
        else if (c < 32)
            printf("\\u%04x", (unsigned int)c);
        else
            putchar(c);
    }
    putchar('"');
}

static void module_path(HMODULE module)
{
    WCHAR wide[4096];
    char utf8[16384];
    DWORD n = GetModuleFileNameW(module, wide, 4096);
    if (!n || n >= 4096 ||
        !WideCharToMultiByte(CP_UTF8, WC_ERR_INVALID_CHARS, wide, -1,
                             utf8, sizeof(utf8), NULL, NULL)) {
        fputs("null", stdout);
        return;
    }
    json_string(utf8);
}

/* Only explicitly named, already loaded system modules are queried here.
 * The address owner is an observation, not proof of export forwarding. */
static int resolve(const char *module, const char *name, FARPROC *result)
{
    HMODULE h = GetModuleHandleA(module), owner = NULL;
    if (!h) {
        DWORD err = GetLastError();
        printf("{\"event\":\"module_error\",\"error\":%lu}\n",
               (unsigned long)err);
        return HARNESS;
    }
    SetLastError(0);
    *result = GetProcAddress(h, name);
    DWORD err = GetLastError();
    printf("{\"event\":\"resolve\",\"module\":");
    json_string(module);
    fputs(",\"export\":", stdout);
    json_string(name);
    printf(",\"resolved\":%d,\"lookup_error\":", *result != NULL);
    if (*result)
        fputs("null", stdout);
    else
        printf("%lu", (unsigned long)err);
    fputs(",\"requested_module_path\":", stdout);
    module_path(h);
    fputs(",\"address_owner_path\":", stdout);
    if (*result &&
        GetModuleHandleExA(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS |
                           GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT,
                           (LPCSTR)(uintptr_t)*result, &owner))
        module_path(owner);
    else
        fputs("null", stdout);
    puts("}");
    if (*result)
        return OK;
    return err == ERROR_PROC_NOT_FOUND ? ABSENT : HARNESS;
}

static int native_control(void)
{
    FARPROC p;
    native_fn fn;
    SYSTEM_INFO direct, dynamic;
    int rc = resolve("kernel32.dll", "GetNativeSystemInfo", &p);
    if (rc != OK)
        return MISMATCH;
    memcpy(&fn, &p, sizeof(fn));
    GetNativeSystemInfo(&direct);
    fn(&dynamic);
    printf("{\"event\":\"native\",\"direct_arch\":%u,\"dynamic_arch\":%u}\n",
           (unsigned int)direct.wProcessorArchitecture,
           (unsigned int)dynamic.wProcessorArchitecture);
    return direct.wProcessorArchitecture == PROCESSOR_ARCHITECTURE_AMD64 &&
           dynamic.wProcessorArchitecture == direct.wProcessorArchitecture
           ? OK : MISMATCH;
}

static int missing_control(void)
{
    FARPROC p;
    int rc = resolve("kernel32.dll", "Windows76NonexistentExport_7E0BA2F1", &p);
    return rc == ABSENT ? OK : (rc == OK ? MISMATCH : HARNESS);
}

static int wow64_case(void)
{
    FARPROC p;
    wow64_2_fn fn;
    SYSTEM_INFO info;
    BOOL wow64;
    USHORT process = 0xffff, native = 0xffff;
    GetNativeSystemInfo(&info);
    if (info.wProcessorArchitecture != PROCESSOR_ARCHITECTURE_AMD64 ||
        !IsWow64Process(GetCurrentProcess(), &wow64))
        return HARNESS;
    if ((sizeof(void *) == 4) != (wow64 != FALSE))
        return HARNESS;

    int rc = resolve("kernel32.dll", "IsWow64Process2", &p);
    if (rc != OK)
        return rc;
    memcpy(&fn, &p, sizeof(fn));
    USHORT expected = wow64 ? IMAGE_FILE_MACHINE_I386 : IMAGE_FILE_MACHINE_UNKNOWN;
    SetLastError(0x1234);
    BOOL result = fn(GetCurrentProcess(), &process, &native);
    DWORD err = GetLastError();
    printf("{\"event\":\"wow64_valid\",\"return\":%d,\"process_machine\":%u,"
           "\"native_machine\":%u,\"expected_process\":%u,\"last_error_raw\":%lu}\n",
           result != FALSE, (unsigned int)process, (unsigned int)native,
           (unsigned int)expected, (unsigned long)err);
    int valid = result && process == expected && native == IMAGE_FILE_MACHINE_AMD64;

    process = native = 0xffff;
    SetLastError(0x1234);
    result = fn(NULL, &process, &native);
    err = GetLastError();
    printf("{\"event\":\"wow64_invalid\",\"return\":%d,\"process_machine\":%u,"
           "\"native_machine\":%u,\"last_error_raw\":%lu}\n",
           result != FALSE, (unsigned int)process, (unsigned int)native,
           (unsigned long)err);
    /* Outputs on failure are observational; the contract does not promise
       they stay unchanged. Last error is not asserted on success. */
    return valid && !result && err != 0 && err != 0x1234 ? OK : MISMATCH;
}

static int dpi_case(void)
{
    FARPROC p;
    dpi_window_fn fn;
    int rc = resolve("user32.dll", "GetDpiForWindow", &p);
    if (rc != OK)
        return rc;
    memcpy(&fn, &p, sizeof(fn));
    HWND hwnd = CreateWindowExW(0, L"STATIC", L"Windows76 probe",
                                WS_OVERLAPPEDWINDOW, 0, 0, 320, 200,
                                NULL, NULL, GetModuleHandleW(NULL), NULL);
    if (!hwnd) {
        printf("{\"event\":\"window_error\",\"error\":%lu}\n",
               (unsigned long)GetLastError());
        return HARNESS;
    }
    HDC dc = GetDC(NULL);
    if (!dc) {
        DestroyWindow(hwnd);
        return HARNESS;
    }
    int logical_dpi = GetDeviceCaps(dc, LOGPIXELSX);
    if (ReleaseDC(NULL, dc) != 1 || logical_dpi <= 0) {
        DestroyWindow(hwnd);
        return HARNESS;
    }
    BOOL aware = IsProcessDPIAware();
    UINT dpi = fn(hwnd);
    UINT invalid = fn(NULL);
    printf("{\"event\":\"dpi_window\",\"dpi\":%u,\"null_hwnd_dpi\":%u,"
           "\"process_dpi_aware\":%d,\"desktop_logical_dpi_x\":%d}\n",
           dpi, invalid, aware != FALSE, logical_dpi);
    if (!DestroyWindow(hwnd))
        return HARNESS;
    /* This first case only tests basic validity, not per-monitor semantics.
       A positive return is not proof of correct scaling or awareness. */
    return dpi > 0 && invalid == 0 ? OK : MISMATCH;
}

int main(int argc, char **argv)
{
    int rc;
    if (argc != 2) {
        fputs("Usage: api-probe.exe native|missing|wow64|dpi\n", stderr);
        return HARNESS;
    }
    const char *name = argv[1];
    if (strcmp(name, "native") && strcmp(name, "missing") &&
        strcmp(name, "wow64") && strcmp(name, "dpi"))
        return HARNESS;

    /* Flush each event even when the tested function crashes afterwards. */
    setvbuf(stdout, NULL, _IONBF, 0);
    printf("{\"event\":\"begin\",\"schema\":1,\"bits\":%u,\"binding\":\"dynamic\",\"case\":",
           (unsigned int)(sizeof(void *) * CHAR_BIT));
    json_string(name);
    puts("}");

    if (!strcmp(name, "native"))
        rc = native_control();
    else if (!strcmp(name, "missing"))
        rc = missing_control();
    else if (!strcmp(name, "wow64"))
        rc = wow64_case();
    else
        rc = dpi_case();

    printf("{\"event\":\"end\",\"code\":%d}\n", rc);
    return rc;
}
