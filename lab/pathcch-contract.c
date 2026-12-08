#include <windows.h>
#include <pathcch.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <wchar.h>

static int owner(const char *api, uintptr_t address)
{
    HMODULE module;
    char path[MAX_PATH];
    if (!GetModuleHandleExA(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS |
                            GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT,
                            (const char *)address, &module) ||
        !GetModuleFileNameA(module, path, ARRAYSIZE(path)))
        return 1;
    printf("provider %s=%s\n", api, path);
    const char *name = strrchr(path, '\\');
    return !name || (_stricmp(name + 1, "api-ms-win-core-path-l1-1-0.dll") &&
                     _stricmp(name + 1, "w76-ms-win-core-path-l1-1-0.dll"));
}

static int combine(const char *label, PCWSTR first, PCWSTR more, size_t count,
                   HRESULT expected_hr, PCWSTR expected, BOOL alias)
{
    WCHAR storage[322];
    PWSTR output = storage + 1;
    for (size_t i = 0; i < ARRAYSIZE(storage); ++i)
        storage[i] = L'#';
    if (alias) {
        wcscpy(output, first);
        first = output;
    }
    HRESULT hr = PathCchCombineEx(output, count, first, more, PATHCCH_ALLOW_LONG_PATHS);
    BOOL passed = hr == expected_hr && storage[0] == L'#' && output[count] == L'#' &&
                  !wmemcmp(output, expected, wcslen(expected) + 1);
    printf("flag1 %s hr=0x%08lx output=%.*ls %s\n", label, (unsigned long)hr,
           (int)count, output, passed ? "PASS" : "FAIL");
    return !passed;
}

int main(void)
{
    int failures = owner("PathCchFindExtension", (uintptr_t)PathCchFindExtension);
    failures += owner("PathCchSkipRoot", (uintptr_t)PathCchSkipRoot);
    failures += owner("PathCchCombineEx", (uintptr_t)PathCchCombineEx);
    static const WCHAR sample[] = L"C:\\folder\\file.txt";
    PCWSTR result = NULL;
    HRESULT hr = PathCchFindExtension(sample, ARRAYSIZE(sample), &result);
    failures += hr != S_OK || result != sample + 14;
    printf("find hr=0x%08lx offset=%d\n", (unsigned long)hr, result == sample + 14 ? 14 : -1);
    hr = PathCchSkipRoot(sample, &result);
    failures += hr != S_OK || result != sample + 3;
    printf("skip hr=0x%08lx offset=%d\n", (unsigned long)hr, result == sample + 3 ? 3 : -1);
    static const struct { const char *label; PCWSTR first, more, expected; BOOL alias; } cases[] = {
        {"bare-drive", L"C:", L"leaf", L"C:\\leaf", FALSE},
        {"ordinary-drive", L"C:\\base", L"dir\\..\\leaf", L"C:\\base\\leaf", FALSE},
        {"ordinary-unc", L"\\\\srv\\share\\base", L"\\leaf", L"\\\\srv\\share\\leaf", FALSE},
        {"extended-drive", L"\\\\?\\C:\\base", L"leaf", L"\\\\?\\C:\\base\\leaf", FALSE},
        {"extended-unc", L"\\\\?\\UNC\\srv\\share\\base", L"\\leaf", L"\\\\?\\UNC\\srv\\share\\leaf", FALSE},
        {"alias", L"C:\\base", L"..\\leaf", L"C:\\leaf", TRUE},
    };
    for (size_t i = 0; i < ARRAYSIZE(cases); ++i)
        failures += combine(cases[i].label, cases[i].first, cases[i].more, 320, S_OK,
                            cases[i].expected, cases[i].alias);
    WCHAR part[258], expected[270];
    for (size_t i = 0; i < ARRAYSIZE(part) - 1; ++i)
        part[i] = i == 127 ? L'\\' : L'a';
    part[257] = 0;
    wcscpy(expected, L"\\\\?\\C:\\");
    wcscat(expected, part);
    failures += combine("max-path-capacity", L"C:\\", part, MAX_PATH,
                        HRESULT_FROM_WIN32(ERROR_FILENAME_EXCED_RANGE), L"", FALSE);
    failures += combine("short-after-prefix", L"C:\\", part, MAX_PATH + 1,
                        HRESULT_FROM_WIN32(ERROR_INSUFFICIENT_BUFFER), L"", FALSE);
    failures += combine("exact-extended-capacity", L"C:\\", part, wcslen(expected) + 1,
                        S_OK, expected, FALSE);
    printf("W76CONTRACT-FIXTURE failures=%d\n", failures);
    return failures != 0;
}
