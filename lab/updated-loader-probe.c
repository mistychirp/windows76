#include <windows.h>
#include <stdio.h>
#include <string.h>
#include <wchar.h>

#ifdef W76_FIXTURE
__declspec(dllexport) unsigned __cdecl W76FixtureValue(void)
{
    return 7601;
}
#else
static int ucrt(void)
{
    static const struct {
        const wchar_t *module;
        const char *symbol;
    } tests[] = {
        {L"ucrtbase.dll", "_initterm"},
        {L"api-ms-win-crt-runtime-l1-1-0.dll", "_cexit"},
        {L"api-ms-win-crt-heap-l1-1-0.dll", "malloc"},
        {L"api-ms-win-crt-stdio-l1-1-0.dll", "__stdio_common_vfprintf"},
    };
    unsigned present = 0, missing = 0;
    for (size_t i = 0; i < ARRAYSIZE(tests); ++i) {
        wchar_t path[MAX_PATH];
        UINT length = GetSystemDirectoryW(path, ARRAYSIZE(path));
        if (!length || length >= ARRAYSIZE(path) ||
            wcslen(tests[i].module) + 2 > ARRAYSIZE(path) - length)
            return 2;
        path[length++] = L'\\';
        wcscpy(path + length, tests[i].module);
        DWORD attrs = GetFileAttributesW(path);
        DWORD file_error = attrs == INVALID_FILE_ATTRIBUTES ? GetLastError() : 0;
        HMODULE module = LoadLibraryW(path);
        DWORD load_error = module ? 0 : GetLastError();
        FARPROC symbol = module ? GetProcAddress(module, tests[i].symbol) : NULL;
        DWORD symbol_error = module && !symbol ? GetLastError() : 0;
        printf("UCRT %ls!%s file=%lu load=%lu symbol=%lu resolved=%d\n",
               path, tests[i].symbol, file_error, load_error, symbol_error, !!symbol);
        present += file_error == 0 && symbol != NULL;
        missing += file_error == ERROR_FILE_NOT_FOUND && load_error == ERROR_MOD_NOT_FOUND;
        if (module)
            FreeLibrary(module);
    }
    if (present == ARRAYSIZE(tests))
        return 0;
    if (missing == ARRAYSIZE(tests))
        return 10;
    return 11;
}

static int load_fixture(const wchar_t *path, DWORD flags)
{
    HMODULE module = LoadLibraryExW(path, NULL, flags);
    DWORD error = module ? 0 : GetLastError();
    wchar_t loaded[MAX_PATH] = L"-";
    unsigned value = 0;
    if (module) {
        FARPROC address = GetProcAddress(module, "W76FixtureValue");
        unsigned (__cdecl *fixture_value)(void) = NULL;
        _Static_assert(sizeof(address) == sizeof(fixture_value), "pointer size");
        if (address) {
            memcpy(&fixture_value, &address, sizeof(address));
            value = fixture_value();
        }
        GetModuleFileNameW(module, loaded, ARRAYSIZE(loaded));
        FreeLibrary(module);
    }
    BOOL passed = module && value == 7601 && !_wcsicmp(loaded, path);
    printf("LoadLibraryExW flags=0x%04lx error=%lu value=%u path=%ls %s\n",
           flags, error, value, loaded, passed ? "PASS" : "FAIL");
    return !passed;
}

int wmain(int argc, wchar_t **argv)
{
    BOOL wow64;
    if (!IsWow64Process(GetCurrentProcess(), &wow64) || wow64 != (sizeof(void *) == 4))
        return 2;
    printf("arch=%s wow64=%d\n", sizeof(void *) == 8 ? "x64" : "x86", wow64);
    if (argc == 2 && !wcscmp(argv[1], L"ucrt"))
        return ucrt();
    if (argc != 1)
        return 2;

    HMODULE kernel = GetModuleHandleW(L"kernel32.dll");
    static const char *apis[] = {
        "AddDllDirectory", "RemoveDllDirectory", "SetDefaultDllDirectories",
    };
    int failures = 0;
    for (size_t i = 0; i < ARRAYSIZE(apis); ++i) {
        BOOL present = GetProcAddress(kernel, apis[i]) != NULL;
        printf("%s %s\n", apis[i], present ? "PASS" : "FAIL");
        failures += !present;
    }

    wchar_t path[MAX_PATH];
    DWORD length = GetModuleFileNameW(NULL, path, ARRAYSIZE(path));
    wchar_t *leaf = length && length < ARRAYSIZE(path) ? wcsrchr(path, L'\\') : NULL;
    if (!leaf || ARRAYSIZE(path) - (leaf - path) < ARRAYSIZE(L"\\w76fixture.dll"))
        return 2;
    wcscpy(leaf, L"\\w76fixture.dll");
    failures += load_fixture(path, 0);
    failures += load_fixture(path, LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR | LOAD_LIBRARY_SEARCH_DEFAULT_DIRS);
    return failures != 0;
}
#endif
