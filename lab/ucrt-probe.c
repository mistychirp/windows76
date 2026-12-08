#include <windows.h>
#include <stdio.h>
#include <string.h>
#include <wchar.h>

enum expectation { OBSERVE, PRESENT, ABSENT, UCRT };
struct test {
    PCWSTR dll;
    const char *symbol;
    enum expectation expected;
};

static const struct test cases[] = {
    {L"kernel32.dll", "GetSystemTimeAsFileTime", PRESENT},
    {L"kernel32.dll", "Windows76MissingExport", ABSENT},
    {L"api-ms-win-windows76-absent-l1-1-0.dll", "Windows76MissingExport", ABSENT},
    {L"ucrtbase.dll", "_initterm", UCRT},
    {L"api-ms-win-crt-runtime-l1-1-0.dll", "_cexit", UCRT},
    {L"api-ms-win-crt-runtime-l1-1-0.dll", "_initialize_onexit_table", UCRT},
    {L"api-ms-win-crt-runtime-l1-1-0.dll", "_initterm", UCRT},
    {L"api-ms-win-crt-runtime-l1-1-0.dll", "_initterm_e", UCRT},
    {L"api-ms-win-crt-heap-l1-1-0.dll", "malloc", UCRT},
    {L"api-ms-win-crt-stdio-l1-1-0.dll", "__stdio_common_vfprintf", UCRT},
    {L"kernel32.dll", "SetWaitableTimerEx", OBSERVE},
    {L"kernelbase.dll", "SetWaitableTimerEx", OBSERVE},
    {L"api-ms-win-core-threadpool-l1-1-0.dll", "SetWaitableTimerEx", OBSERVE},
    {L"kernel32.dll", "InitializeProcThreadAttributeList", OBSERVE},
    {L"kernel32.dll", "UpdateProcThreadAttribute", OBSERVE},
    {L"kernel32.dll", "DeleteProcThreadAttributeList", OBSERVE},
    {L"api-ms-win-core-processthreads-l1-1-0.dll", "InitializeProcThreadAttributeList", OBSERVE},
    {L"api-ms-win-core-processthreads-l1-1-0.dll", "UpdateProcThreadAttribute", OBSERVE},
    {L"api-ms-win-core-processthreads-l1-1-0.dll", "DeleteProcThreadAttributeList", OBSERVE},
};

static int inspect(const struct test *test, BOOL physical, BOOL installed)
{
    WCHAR path[MAX_PATH], module[MAX_PATH] = L"-", owner[MAX_PATH] = L"-";
    PCWSTR requested = test->dll;
    DWORD attributes = INVALID_FILE_ATTRIBUTES, file_error = 0;
    if (physical) {
        UINT n = GetSystemDirectoryW(path, ARRAYSIZE(path));
        if (!n || n >= ARRAYSIZE(path) || wcslen(test->dll) >= ARRAYSIZE(path) - n - 1)
            return 1;
        path[n++] = L'\\';
        wcscpy(path + n, test->dll);
        requested = path;
        attributes = GetFileAttributesW(path);
        if (attributes == INVALID_FILE_ATTRIBUTES)
            file_error = GetLastError();
    }
    HMODULE handle = LoadLibraryW(requested);
    DWORD load_error = handle ? 0 : GetLastError();
    FARPROC symbol = NULL;
    DWORD symbol_error = 0;
    if (handle) {
        GetModuleFileNameW(handle, module, ARRAYSIZE(module));
        symbol = GetProcAddress(handle, test->symbol);
        if (!symbol) {
            symbol_error = GetLastError();
        } else {
            HMODULE provider;
            if (GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS |
                                  GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT,
                                  (LPCWSTR)(const void *)symbol, &provider))
                GetModuleFileNameW(provider, owner, ARRAYSIZE(owner));
        }
    }

    BOOL expected = test->expected == PRESENT || (test->expected == UCRT && installed);
    BOOL passed = test->expected == OBSERVE || !!symbol == expected;
    if (test->expected == UCRT && physical)
        passed = passed && (attributes != INVALID_FILE_ATTRIBUTES) == installed;
    printf("%s %ls!%s file_error=%lu load_error=%lu symbol_error=%lu resolved=%d "
           "module=%ls symbol_owner=%ls %s\n",
           physical ? "system-path" : "loader-name", test->dll, test->symbol,
           file_error, load_error, symbol_error, !!symbol, module, owner,
           test->expected == OBSERVE ? "OBS" : passed ? "PASS" : "FAIL");
    if (handle)
        FreeLibrary(handle);
    return !passed;
}

int main(int argc, char **argv)
{
    if (argc != 2 || (strcmp(argv[1], "stock") && strcmp(argv[1], "installed")))
        return 2;
    BOOL installed = !strcmp(argv[1], "installed");
    BOOL wow64;
    if (!IsWow64Process(GetCurrentProcess(), &wow64))
        return 2;
    printf("W76UCRT-PROBE arch=%s wow64=%d phase=%s\n", sizeof(void *) == 8 ? "x64" : "x86",
           wow64, argv[1]);
    int failures = 0;
    for (size_t i = 0; i < ARRAYSIZE(cases); ++i) {
        failures += inspect(&cases[i], FALSE, installed);
        failures += inspect(&cases[i], TRUE, installed);
    }
    printf("W76UCRT-PROBE failures=%d\n", failures);
    return failures != 0;
}
