/* Explicit-load DLL test; executes only our own fixture processes. */
#include <windows.h>
#include <stdio.h>
#include <string.h>

typedef BOOL (WINAPI *query_fn)(HANDLE, USHORT *, USHORT *);
_Static_assert(sizeof(query_fn) == sizeof(FARPROC), "function pointer size");

static int failures;
static void check(const char *name, BOOL ok)
{
    printf("test=%s status=%s\n", name, ok ? "PASS" : "FAIL");
    if (!ok)
        ++failures;
}

static void query_case(query_fn fn, const char *name, HANDLE process,
                       USHORT expected, BOOL optional_native)
{
    USHORT machine = 0xffff, native = 0xffff;
    SetLastError(0x1234);
    BOOL ok = fn(process, &machine, optional_native ? NULL : &native);
    DWORD error = GetLastError();
    printf("case=%s return=%d machine=0x%04x native=0x%04x last_error=%lu\n",
           name, ok != FALSE, (unsigned int)machine, (unsigned int)native,
           (unsigned long)error);
    check(name, ok && machine == expected &&
          (optional_native || native == IMAGE_FILE_MACHINE_AMD64));
}

static void invalid_case(query_fn fn)
{
    BOOL legacy = FALSE;
    USHORT machine = 0xffff, native = 0xffff;
    SetLastError(0x1234);
    BOOL legacy_ok = IsWow64Process(NULL, &legacy);
    DWORD legacy_error = GetLastError();
    SetLastError(0x1234);
    BOOL ok = fn(NULL, &machine, &native);
    DWORD error = GetLastError();
    printf("case=invalid_handle return=%d error=%lu legacy_return=%d legacy_error=%lu\n",
           ok != FALSE, (unsigned long)error, legacy_ok != FALSE,
           (unsigned long)legacy_error);
    check("invalid_handle", !legacy_ok && !ok && error != 0 &&
          error != 0x1234 && error == legacy_error);
}

static void cross_case(query_fn fn, const char *child_path, USHORT expected)
{
    STARTUPINFOA si = {0};
    PROCESS_INFORMATION pi = {0};
    char command[] = "w76-test.exe --child";
    si.cb = sizeof(si);
    if (!CreateProcessA(child_path, command, NULL, NULL, FALSE,
                        CREATE_SUSPENDED, NULL, NULL, &si, &pi)) {
        printf("child_start_error=%lu\n", (unsigned long)GetLastError());
        check("child_start", FALSE);
        return;
    }
    query_case(fn, "opposite_bitness", pi.hProcess, expected, FALSE);
    HANDLE limited = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION,
                                 FALSE, pi.dwProcessId);
    if (limited) {
        query_case(fn, "limited_query_handle", limited, expected, FALSE);
        CloseHandle(limited);
    } else {
        check("limited_query_handle", FALSE);
    }

    BOOL resumed = ResumeThread(pi.hThread) != (DWORD)-1;
    DWORD waited = resumed ? WaitForSingleObject(pi.hProcess, 10000) : WAIT_FAILED;
    DWORD exit_code = 0xffffffff;
    BOOL exited = waited == WAIT_OBJECT_0 &&
                  GetExitCodeProcess(pi.hProcess, &exit_code);
    check("child_cleanup", exited && exit_code == 0);
    if (waited != WAIT_OBJECT_0) {
        /* Only the fixture process created above can be terminated. */
        if (TerminateProcess(pi.hProcess, 2))
            WaitForSingleObject(pi.hProcess, 5000);
    }
    CloseHandle(pi.hThread);
    CloseHandle(pi.hProcess);
}

int main(int argc, char **argv)
{
    if (argc == 2 && !strcmp(argv[1], "--child"))
        return 0;
    if (argc != 3) {
        fputs("Usage: w76-test.exe <absolute DLL path> <opposite-bitness fixture path>\n", stderr);
        return 2;
    }
    setvbuf(stdout, NULL, _IONBF, 0);
    printf("W76BASE-BEGIN bits=%u\n", (unsigned int)(sizeof(void *) * 8));
    HMODULE kernel = GetModuleHandleA("kernel32.dll");
    SYSTEM_INFO info;
    BOOL wow64;
    GetNativeSystemInfo(&info);
    if (!kernel || info.wProcessorArchitecture != PROCESSOR_ARCHITECTURE_AMD64 ||
        !IsWow64Process(GetCurrentProcess(), &wow64) ||
        ((sizeof(void *) == 4) != (wow64 != FALSE))) {
        fputs("Unexpected host architecture or WOW64 query failure\n", stderr);
        return 2;
    }
    check("stock_export_absent_before", GetProcAddress(kernel, "IsWow64Process2") == NULL);
    HMODULE dll = LoadLibraryA(argv[1]);
    if (!dll) {
        printf("dll_load_error=%lu\n", (unsigned long)GetLastError());
        return 2;
    }
    FARPROC raw = GetProcAddress(dll, "IsWow64Process2");
    if (!raw) {
        printf("dll_export_error=%lu\n", (unsigned long)GetLastError());
        FreeLibrary(dll);
        return 2;
    }
    query_fn fn;
    memcpy(&fn, &raw, sizeof(fn));
    USHORT own = wow64 ? IMAGE_FILE_MACHINE_I386 : IMAGE_FILE_MACHINE_UNKNOWN;
    USHORT other = wow64 ? IMAGE_FILE_MACHINE_UNKNOWN : IMAGE_FILE_MACHINE_I386;
    query_case(fn, "self", GetCurrentProcess(), own, FALSE);
    query_case(fn, "optional_native", GetCurrentProcess(), own, TRUE);
    invalid_case(fn);
    cross_case(fn, argv[2], other);
    check("dll_unload", FreeLibrary(dll));
    check("stock_export_absent_after", GetProcAddress(kernel, "IsWow64Process2") == NULL);
    printf("W76BASE-END failures=%d\n", failures);
    return failures ? 1 : 0;
}
