#include <stdio.h>
#include <windows.h>

static int run(const char *image, DWORD expected)
{
    STARTUPINFOA startup = {0};
    PROCESS_INFORMATION process;
    DWORD status;
    int passed = 0;

    startup.cb = sizeof(startup);
    if (!CreateProcessA(image, NULL, NULL, NULL, FALSE, 0, NULL, NULL,
                        &startup, &process)) {
        DWORD error = GetLastError();
        passed = expected == 0xc0000139u && error == ERROR_PROC_NOT_FOUND;
        printf("%s create_error=%lu %s\n", image, error, passed ? "PASS" : "FAIL");
        return !passed;
    }

    DWORD wait = WaitForSingleObject(process.hProcess, 10000);
    if (wait == WAIT_OBJECT_0 && GetExitCodeProcess(process.hProcess, &status)) {
        passed = status == expected;
        printf("%s exit=0x%08lx %s\n", image, status, passed ? "PASS" : "FAIL");
    } else {
        printf("%s wait=0x%08lx FAIL\n", image, wait);
        if (TerminateProcess(process.hProcess, 13))
            WaitForSingleObject(process.hProcess, 2000);
    }
    CloseHandle(process.hThread);
    CloseHandle(process.hProcess);
    return !passed;
}

int main(void)
{
    HMODULE kernel = GetModuleHandleA("KERNEL32.dll");
    SetErrorMode(SEM_FAILCRITICALERRORS | SEM_NOGPFAULTERRORBOX | SEM_NOOPENFILEERRORBOX);
    printf("architecture=%s\n", sizeof(void *) == 8 ? "x64" : "x86");
    if (!kernel || GetProcAddress(kernel, "IsWow64Process2")) {
        puts("stock_export_absent FAIL");
        return 1;
    }
    puts("stock_export_absent PASS");
#ifdef MULTI_IMPORT
    puts("legacy_before");
    fflush(stdout);
    int legacy_before = run(".\\legacy.exe", 0);
#endif
    int stock = run(".\\original.exe", 0xc0000139u);
    fflush(stdout);
    int redirected = run(".\\redirected.exe", 0);
#ifdef MULTI_IMPORT
    puts("legacy_after");
    fflush(stdout);
    int legacy_after = run(".\\legacy.exe", 0);
    return legacy_before || stock || redirected || legacy_after;
#else
    return stock || redirected;
#endif
}
