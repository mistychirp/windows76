#include <windows.h>
#include <pathcch.h>
#include <stdint.h>
#include <stdio.h>
#include <wchar.h>

typedef HRESULT (WINAPI *FindExtension)(PCWSTR, size_t, PCWSTR *);
typedef HRESULT (WINAPI *SkipRoot)(PCWSTR, PCWSTR *);

static const WCHAR sentinel[] = L"sentinel";
static unsigned tests, failures;

struct path_case {
    const char *name;
    PCWSTR input;
    HRESULT hr;
    int offset;
};

static const struct path_case find_cases[] = {
    {"drive_file", L"C:\\dir\\file.txt", S_OK, 11},
    {"relative_multi_dot", L"dir\\archive.tar.gz", S_OK, 15},
    {"dotted_parent", L"C:\\a.b\\file", S_OK, 11},
    {"no_extension", L"dir\\file", S_OK, 8},
    {"empty", L"", S_OK, 0},
    {"drive_root", L"C:\\", S_OK, 3},
    {"unc_file", L"\\\\server\\share\\a.ext", S_OK, 16},
    {"long_drive", L"\\\\?\\C:\\file.txt", S_OK, 11},
    {"long_unc", L"\\\\?\\UNC\\server\\share\\file.txt", S_OK, 25},
    {"utf16_pair", L"\U0001f600.txt", S_OK, 2},
    {"null_path", NULL, E_INVALIDARG, -1},
};

static const struct path_case root_cases[] = {
    {"drive_file", L"C:\\dir\\file", S_OK, 3},
    {"drive_root", L"x:\\", S_OK, 3},
    {"drive_only", L"C:", S_OK, 2},
    {"drive_relative", L"C:file", S_OK, 2},
    {"relative", L"dir\\file", E_INVALIDARG, -1},
    {"rooted", L"\\file", S_OK, 1},
    {"rooted_only", L"\\", S_OK, 1},
    {"unc_file", L"\\\\server\\share\\file", S_OK, 15},
    {"unc_root", L"\\\\server\\share", S_OK, 14},
    {"unc_root_slash", L"\\\\server\\share\\", S_OK, 15},
    {"long_drive", L"\\\\?\\C:\\dir\\file", S_OK, 7},
    {"long_unc", L"\\\\?\\uNc\\server\\share\\file", S_OK, 21},
    {"volume_guid", L"\\\\?\\Volume{12345678-9abc-4def-8888-001122334455}\\file", S_OK, 49},
    {"volume_malformed", L"\\\\?\\Volume{123}\\file", E_INVALIDARG, -1},
    {"unc_no_share", L"\\\\server", E_INVALIDARG, -1},
    {"unc_empty_share", L"\\\\server\\", E_INVALIDARG, -1},
    {"unc_empty_server", L"\\\\\\share", E_INVALIDARG, -1},
    {"bad_extended", L"\\\\?\\thing", E_INVALIDARG, -1},
    {"bad_drive", L"1:\\file", E_INVALIDARG, -1},
    {"empty", L"", E_INVALIDARG, -1},
    {"null_path", NULL, E_INVALIDARG, -1},
};

static int offset_of(PCWSTR path, size_t count, PCWSTR result)
{
    if (!result)
        return -1;
    if (result == sentinel)
        return -2;
    uintptr_t base = (uintptr_t)path, actual = (uintptr_t)result;
    if (!path || actual < base || (actual - base) % sizeof(WCHAR) ||
        (actual - base) / sizeof(WCHAR) >= count)
        return -3;
    return (int)((actual - base) / sizeof(WCHAR));
}

static void check(const char *api, const char *name, HRESULT actual, int offset,
                  HRESULT expected, int expected_offset)
{
    BOOL passed = actual == expected && offset == expected_offset;
    printf("%s %s hr=0x%08lx offset=%d expected=0x%08lx/%d %s\n",
           api, name, (unsigned long)actual, offset, (unsigned long)expected,
           expected_offset, passed ? "PASS" : "FAIL");
    ++tests;
    failures += !passed;
}

static void run_find(FindExtension find, const char *name, PCWSTR path, size_t count,
                     HRESULT hr, int offset)
{
    PCWSTR result = sentinel;
    HRESULT actual = find(path, count, &result);
    check("find", name, actual, offset_of(path, count, result), hr, offset);
}

static void run_root(SkipRoot root, const char *name, PCWSTR path, HRESULT hr, int offset)
{
    PCWSTR result = sentinel;
    HRESULT actual = root(path, &result);
    check("root", name, actual, offset_of(path, path ? wcslen(path) + 1 : 0, result), hr, offset);
}

static BOOL guard_test(FindExtension find, SkipRoot root)
{
    SYSTEM_INFO info;
    GetSystemInfo(&info);
    SIZE_T page = info.dwPageSize;
    WCHAR *memory = VirtualAlloc(NULL, 2 * page, MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE);
    if (!memory)
        return FALSE;
    WCHAR *edge = memory + page / sizeof(WCHAR);
    DWORD old;
    BOOL guarded = VirtualProtect(edge, page, PAGE_NOACCESS, &old);
    if (guarded) {
        edge[-2] = L'x';
        edge[-1] = L'.';
        run_find(find, "guard_without_nul", edge - 2, 2, E_INVALIDARG, -1);
        edge[-1] = 0;
        run_find(find, "guard_with_nul", edge - 2, 2, S_OK, 1);
        edge[-2] = L'\\';
        run_root(root, "guard_root", edge - 2, S_OK, 1);
    }
    return VirtualFree(memory, 0, MEM_RELEASE) && guarded;
}

int main(void)
{
    HMODULE dll = LoadLibraryW(L".\\w76path.dll");
    if (!dll) {
        printf("LOAD_FAIL error=%lu\n", GetLastError());
        return 2;
    }
    FindExtension find = (FindExtension)(void *)GetProcAddress(dll, "PathCchFindExtension");
    SkipRoot root = (SkipRoot)(void *)GetProcAddress(dll, "PathCchSkipRoot");
    if (!find || !root) {
        FreeLibrary(dll);
        return 2;
    }
    for (size_t i = 0; i < ARRAYSIZE(find_cases); ++i) {
        const struct path_case *test = &find_cases[i];
        run_find(find, test->name, test->input, test->input ? wcslen(test->input) + 1 : 0,
                 test->hr, test->offset);
    }
    for (size_t i = 0; i < ARRAYSIZE(root_cases); ++i) {
        const struct path_case *test = &root_cases[i];
        run_root(root, test->name, test->input, test->hr, test->offset);
    }
    run_find(find, "zero_count", L"x.txt", 0, E_INVALIDARG, -1);
    run_find(find, "count_without_nul", L"x.txt", 5, E_INVALIDARG, -1);
    run_find(find, "count_above_limit", L"x.txt", PATHCCH_MAX_CCH + 1, E_INVALIDARG, -1);
    check("find", "null_output", find(L"x.txt", 6, NULL), -1, E_INVALIDARG, -1);
    check("root", "null_output", root(L"C:\\", NULL), -1, E_INVALIDARG, -1);

    static WCHAR long_path[PATHCCH_MAX_CCH + 1];
    long_path[0] = L'C';
    long_path[1] = L':';
    long_path[2] = L'\\';
    for (size_t i = 3; i < PATHCCH_MAX_CCH; ++i)
        long_path[i] = L'a';
    long_path[PATHCCH_MAX_CCH - 5] = L'.';
    long_path[PATHCCH_MAX_CCH - 1] = 0;
    run_find(find, "max_count", long_path, PATHCCH_MAX_CCH, S_OK, PATHCCH_MAX_CCH - 5);
    run_root(root, "max_count", long_path, S_OK, 3);
    long_path[PATHCCH_MAX_CCH - 1] = L'a';
    run_root(root, "above_limit", long_path, E_INVALIDARG, -1);
    if (!guard_test(find, root) || !FreeLibrary(dll))
        ++failures;
    printf("W76PATH cases=%u failures=%u\n", tests, failures);
    return failures ? 1 : 0;
}
