#include <windows.h>
#include <pathcch.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <wchar.h>

typedef HRESULT (WINAPI *FindExtension)(PCWSTR, size_t, PCWSTR *);
typedef HRESULT (WINAPI *SkipRoot)(PCWSTR, PCWSTR *);
typedef HRESULT (WINAPI *CombineEx)(PWSTR, size_t, PCWSTR, PCWSTR, ULONG);

static const WCHAR sentinel[] = L"sentinel";
static unsigned tests, failures;

static BOOL observe, native_parent;
static unsigned selected_case, case_number;

static void native_child(const char *name)
{
    WCHAR exe[MAX_PATH], command[2 * MAX_PATH];
    DWORD length = GetModuleFileNameW(NULL, exe, ARRAYSIZE(exe));
    if (!length || length >= ARRAYSIZE(exe) ||
        _snwprintf(command, ARRAYSIZE(command), L"\"%ls\" --native-case %u", exe, case_number) < 0) {
        ++failures;
        return;
    }
    printf("NATIVE_CASE id=%u name=%s\n", case_number, name);
    fflush(stdout);
    STARTUPINFOW startup = {0};
    PROCESS_INFORMATION process;
    startup.cb = sizeof(startup);
    if (!CreateProcessW(exe, command, NULL, NULL, TRUE, 0, NULL, NULL, &startup, &process)) {
        printf("NATIVE_CREATE_ERROR id=%u error=%lu\n", case_number, GetLastError());
        ++failures;
        return;
    }
    DWORD status = 0;
    DWORD waited = WaitForSingleObject(process.hProcess, 10000);
    if (waited != WAIT_OBJECT_0) {
        TerminateProcess(process.hProcess, 1);
        WaitForSingleObject(process.hProcess, 2000);
        printf("NATIVE_WAIT_ERROR id=%u wait=0x%08lx\n", case_number, waited);
        ++failures;
    } else if (!GetExitCodeProcess(process.hProcess, &status) || status) {
        printf("NATIVE_CASE_ERROR id=%u exit=0x%08lx\n", case_number, status);
        ++failures;
    }
    CloseHandle(process.hThread);
    CloseHandle(process.hProcess);
}

static BOOL start_case(const char *name)
{
    ++case_number;
    if (native_parent) {
        native_child(name);
        return FALSE;
    }
    return !selected_case || selected_case == case_number;
}

static HMODULE load_native(void)
{
    WCHAR system[MAX_PATH];
    const WCHAR file[] = L"\\pathcch.dll";
    UINT length = GetSystemDirectoryW(system, ARRAYSIZE(system));
    if (!length || length > ARRAYSIZE(system) - ARRAYSIZE(file))
        return NULL;
    wmemcpy(system + length, file, ARRAYSIZE(file));
    HMODULE dll = LoadLibraryW(system);
    if (!dll)
        dll = LoadLibraryExW(L"api-ms-win-core-path-l1-1-0.dll", NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
    return dll;
}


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
    printf("OBS %s %s hr=0x%08lx offset=%d\n", api, name, (unsigned long)actual, offset);
    ++tests;
    if (!observe && (actual != expected || offset != expected_offset)) {
        printf("FAIL %s %s expected=0x%08lx/%d\n", api, name,
               (unsigned long)expected, expected_offset);
        ++failures;
    }
}

static void run_find(FindExtension find, const char *name, PCWSTR path, size_t count,
                     HRESULT hr, int offset)
{
    if (!start_case(name))
        return;
    PCWSTR result = sentinel;
    HRESULT actual = find(path, count, &result);
    check("find", name, actual, offset_of(path, count, result), hr, offset);
}

static void run_root(SkipRoot root, const char *name, PCWSTR path, HRESULT hr, int offset)
{
    if (!start_case(name))
        return;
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

struct combine_case {
    const char *name;
    PCWSTR first, more;
    size_t capacity;
    ULONG flags;
    HRESULT hr;
    PCWSTR expected;
};

#define SHORT_BUFFER HRESULT_FROM_WIN32(ERROR_INSUFFICIENT_BUFFER)
#define TOO_LONG HRESULT_FROM_WIN32(ERROR_FILENAME_EXCED_RANGE)
#define CASE(name, first, more, expected) {name, first, more, 64, 0, S_OK, expected}

static const struct combine_case combine_cases[] = {
    CASE("relative", L"one", L"two", L"one\\two"),
    CASE("relative_empty", NULL, L"two", L"two"),
    CASE("absolute_replaces", L"C:\\base", L"D:\\other\\.\\file", L"D:\\other\\file"),
    CASE("unc_replaces", L"C:\\base", L"\\\\srv\\share\\file", L"\\\\srv\\share\\file"),
    CASE("rooted_keeps_drive", L"C:\\base", L"\\x", L"C:\\x"),
    CASE("rooted_keeps_unc", L"\\\\srv\\share\\base", L"\\x", L"\\\\srv\\share\\x"),
    CASE("rooted_unc_no_separator", L"\\\\srv\\share", L"\\x", L"\\\\srv\\share\\x"),
    CASE("rooted_relative_base", L"base", L"\\x", L"\\x"),
    CASE("rooted_drive_relative_base", L"C:base", L"\\x", L"C:\\x"),
    CASE("drive_relative_same", L"C:\\base", L"c:leaf", L"C:\\base\\leaf"),
    CASE("drive_relative_other", L"C:\\base", L"D:leaf", L"D:leaf"),
    CASE("drive_relative_base", L"C:", L"leaf", L"C:leaf"),
    CASE("drive_only", L"e:", NULL, L"e:\\"),
    CASE("parent", L"C:\\one\\two", L"..\\.\\three", L"C:\\one\\three"),
    CASE("parent_at_drive", L"C:\\one", L"..\\..\\three", L"C:\\three"),
    CASE("parent_at_unc", L"\\\\srv\\share\\base", L"..\\..\\x", L"\\\\srv\\share\\x"),
    CASE("relative_cancels", L"one", L"..", L"\\"),
    CASE("empty_both", L"", L"", L"\\"),
    CASE("null_both", NULL, NULL, L"\\"),
    CASE("null_second", L"C:\\dir\\.\\file", NULL, L"C:\\dir\\file"),
    CASE("extended_drive", L"\\\\?\\C:\\base", L"..\\file", L"\\\\?\\C:\\file"),
    CASE("extended_unc", L"\\\\?\\UNC\\srv\\share\\base", L"\\file", L"\\\\?\\UNC\\srv\\share\\file"),
    CASE("extended_volume", L"\\\\?\\Volume{12345678-9abc-4def-8888-001122334455}\\base", L"..\\x",
         L"\\\\?\\Volume{12345678-9abc-4def-8888-001122334455}\\x"),
    CASE("trailing_periods", L"C:\\base", L"file...", L"C:\\base\\file"),
    CASE("wildcard_periods", L"C:\\base", L"*...", L"C:\\base\\*."),
    CASE("forward_slash_preserved", L"C:\\base", L"a/b", L"C:\\base\\a/b"),
    CASE("trailing_separator", L"C:\\base", L"x\\", L"C:\\base\\x\\"),
    CASE("unicode", L"C:\\caf\u00e9", L"\U0001f600", L"C:\\caf\u00e9\\\U0001f600"),
    {"unc_missing_share", L"\\\\srv", L"file", 64, 0, E_INVALIDARG, L""},
    {"device_rejected", L"\\\\.\\C:\\file", NULL, 64, 0, E_INVALIDARG, L""},
    {"extended_drive_relative", L"\\\\?\\c:relative", NULL, 64, 0, E_INVALIDARG, L""},
    {"unsupported_flag", L"C:\\base", L"x", 64, 0x10, E_INVALIDARG, L""},
    {"unknown_flag", L"C:\\base", L"x", 64, 0x80000000u, E_INVALIDARG, L""},
    {"exact_capacity", L"C:\\", L"x", 5, 0, S_OK, L"C:\\x"},
    {"insufficient_capacity", L"C:\\", L"x", 4, 0, SHORT_BUFFER, L""},
    {"zero_capacity", L"C:\\", L"x", 0, 0, E_INVALIDARG, NULL},
    {"oversize_capacity", L"C:\\", L"x", PATHCCH_MAX_CCH + 1, 0, E_INVALIDARG, NULL},
};
#undef CASE

static void print_units(PCWSTR buffer, size_t count)
{
    putchar('"');
    for (size_t i = 0; i < count; ++i) {
        WCHAR ch = buffer[i];
        if (ch >= 32 && ch <= 126 && ch != L'\\' && ch != L'"')
            putchar((char)ch);
        else
            printf("\\u%04x", (unsigned)ch);
    }
    putchar('"');
}

static void record_combine(const struct combine_case *test, HRESULT hr, PWSTR output,
                           size_t inspected, BOOL bounds, PCWSTR before)
{
    size_t len = 0;
    while (len < inspected && output[len])
        ++len;
    BOOL terminated = len < inspected;
    BOOL matched = hr == test->hr && bounds;
    size_t changed = 0;
    if (test->expected) {
        size_t expected_len = wcslen(test->expected);
        matched = matched && terminated && len == expected_len &&
                  !wmemcmp(output, test->expected, expected_len);
        changed = expected_len + 1;
    }
    if (before && inspected > changed)
        matched = matched && !wmemcmp(output + changed, before + changed, inspected - changed);
    printf("OBS combine %s hr=0x%08lx terminated=%d bounds=%d output=",
           test->name, (unsigned long)hr, terminated, bounds);
    print_units(output, len);
    putchar('\n');
    if (!observe && !matched) {
        printf("FAIL combine %s expected_hr=0x%08lx output=",
               test->name, (unsigned long)test->hr);
        if (test->expected)
            print_units(test->expected, wcslen(test->expected));
        else
            fputs("<unchanged>", stdout);
        putchar('\n');
        ++failures;
    }
    ++tests;
}

static void run_combine(CombineEx combine, const struct combine_case *test, int alias)
{
    if (!start_case(test->name))
        return;
    WCHAR storage[322], before[320];
    for (size_t i = 0; i < ARRAYSIZE(storage); ++i)
        storage[i] = L'#';
    PWSTR output = storage + 1;
    PCWSTR first = test->first, more = test->more;
    if (alias) {
        PCWSTR input = alias == 1 ? first : more;
        wcscpy(output, input);
        if (alias == 1)
            first = output;
        else
            more = output;
    }
    wmemcpy(before, output, ARRAYSIZE(before));
    HRESULT hr = combine(output, test->capacity, first, more, test->flags);
    size_t inspected = test->capacity <= ARRAYSIZE(before) ? test->capacity : 0;
    BOOL bounds = storage[0] == L'#' && storage[ARRAYSIZE(storage) - 1] == L'#' &&
                  !wmemcmp(output + inspected, before + inspected, ARRAYSIZE(before) - inspected);
    record_combine(test, hr, output, inspected, bounds, before);
}

static void combine_guards(CombineEx combine)
{
    SYSTEM_INFO info;
    GetSystemInfo(&info);
    SIZE_T page = info.dwPageSize;
    WCHAR *memory = VirtualAlloc(NULL, 2 * page, MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE);
    if (!memory) {
        ++failures;
        return;
    }
    WCHAR *edge = memory + page / sizeof(WCHAR);
    DWORD old;
    if (!VirtualProtect(edge, page, PAGE_NOACCESS, &old)) {
        ++failures;
    } else {
        static const struct combine_case cases[] = {
            {"guard_output_exact", L"C:\\", L"x", 5, 0, S_OK, L"C:\\x"},
            {"guard_output_short", L"C:\\", L"x", 4, 0, SHORT_BUFFER, L""},
            {"guard_zero_capacity", L"C:\\", L"x", 0, 0, E_INVALIDARG, NULL},
        };
        for (size_t i = 0; i < ARRAYSIZE(cases); ++i) {
            const struct combine_case *test = &cases[i];
            if (start_case(test->name)) {
                PWSTR output = edge - test->capacity;
                WCHAR before[] = L"#####";
                wmemcpy(output - 1, L"######", test->capacity + 1);
                HRESULT hr = combine(output, test->capacity, test->first, test->more, test->flags);
                record_combine(test, hr, output, test->capacity, output[-1] == L'#', before);
            }
        }
        if (start_case("guard_input_nul")) {
            WCHAR output[8] = L"#######";
            wmemcpy(edge - 2, L"x", 2);
            HRESULT hr = combine(output, 7, L"C:\\", edge - 2, 0);
            const struct combine_case test = {"guard_input_nul", NULL, NULL, 7, 0, S_OK, L"C:\\x"};
            record_combine(&test, hr, output, 7, output[7] == 0, L"#######");
        }
    }
    if (!VirtualFree(memory, 0, MEM_RELEASE))
        ++failures;
}

static void run_combinations(CombineEx combine)
{
    for (size_t i = 0; i < ARRAYSIZE(combine_cases); ++i)
        run_combine(combine, &combine_cases[i], 0);
    const struct combine_case alias_first = {"alias_first", L"C:\\base", L"..\\x", 64, 0, S_OK, L"C:\\x"};
    const struct combine_case alias_more = {"alias_more", L"C:\\base", L"x", 64, 0, S_OK, L"C:\\base\\x"};
    const struct combine_case alias_failure = {"alias_failure", L"C:\\base", L"x", 8, 0, SHORT_BUFFER, L""};
    run_combine(combine, &alias_first, 1);
    run_combine(combine, &alias_more, 2);
    run_combine(combine, &alias_failure, 1);

    WCHAR long_more[272], long_dos[290], long_unc[300];
    for (size_t i = 0; i < ARRAYSIZE(long_more) - 1; ++i)
        long_more[i] = i == 134 ? L'\\' : L'a';
    long_more[ARRAYSIZE(long_more) - 1] = 0;
    wcscpy(long_dos, L"\\\\?\\C:\\");
    wcscat(long_dos, long_more);
    wcscpy(long_unc, L"\\\\?\\UNC\\srv\\share\\");
    wcscat(long_unc, long_more);
    static WCHAR overlong[PATHCCH_MAX_CCH + 1];
    for (size_t i = 0; i < PATHCCH_MAX_CCH; ++i)
        overlong[i] = L'a';
    const struct combine_case limits[] = {
        {"long_flag_zero", L"C:\\", long_more, 320, 0, TOO_LONG, L""},
        {"long_dos", L"C:\\", long_more, 320, PATHCCH_ALLOW_LONG_PATHS, S_OK, long_dos},
        {"long_unc", L"\\\\srv\\share", long_more, 320, PATHCCH_ALLOW_LONG_PATHS, S_OK, long_unc},
        {"long_existing_prefix", L"\\\\?\\C:\\", long_more, 320, PATHCCH_ALLOW_LONG_PATHS, S_OK, long_dos},
        {"long_flag_ignored_at_max_path", L"C:\\", long_more, MAX_PATH, PATHCCH_ALLOW_LONG_PATHS, TOO_LONG, L""},
        {"long_qualifying_but_short_capacity", L"C:\\", long_more, MAX_PATH + 1, PATHCCH_ALLOW_LONG_PATHS,
         SHORT_BUFFER, L""},
        {"input_above_limit", L"C:\\", overlong, 320, PATHCCH_ALLOW_LONG_PATHS, TOO_LONG, L""},
    };
    for (size_t i = 0; i < ARRAYSIZE(limits); ++i)
        run_combine(combine, &limits[i], 0);
    if (start_case("combine_null_output")) {
        const struct combine_case test = {"null_output", NULL, NULL, 0, 0, E_INVALIDARG, NULL};
        record_combine(&test, combine(NULL, 5, L"C:\\", L"x", 0), NULL, 0, TRUE, NULL);
    }
    combine_guards(combine);
}

int main(int argc, char **argv)
{
    if (argc == 2 && !strcmp(argv[1], "--native")) {
        observe = native_parent = TRUE;
    } else if (argc == 2 && !strcmp(argv[1], "--observe")) {
        observe = TRUE;
    } else if (argc == 3 && !strcmp(argv[1], "--native-case")) {
        selected_case = (unsigned)strtoul(argv[2], NULL, 10);
        if (!selected_case)
            return 2;
        observe = TRUE;
    } else if (argc != 1) {
        return 2;
    }
    SetErrorMode(SEM_FAILCRITICALERRORS | SEM_NOGPFAULTERRORBOX);
    HMODULE dll = native_parent || selected_case ? load_native() : LoadLibraryW(L".\\w76path.dll");
    if (!dll) {
        printf("LOAD_FAIL error=%lu\n", GetLastError());
        return 2;
    }
    FindExtension find = (FindExtension)(void *)GetProcAddress(dll, "PathCchFindExtension");
    SkipRoot root = (SkipRoot)(void *)GetProcAddress(dll, "PathCchSkipRoot");
    CombineEx combine = (CombineEx)(void *)GetProcAddress(dll, "PathCchCombineEx");
    if (!find || !root || !combine) {
        FreeLibrary(dll);
        return 2;
    }
    if (!selected_case) {
        WCHAR loaded[MAX_PATH];
        DWORD length = GetModuleFileNameW(dll, loaded, ARRAYSIZE(loaded));
        if (!length || length >= ARRAYSIZE(loaded)) {
            FreeLibrary(dll);
            return 2;
        }
        fputs("PROVIDER path=", stdout);
        print_units(loaded, length);
        printf(" architecture=%s\n", sizeof(void *) == 8 ? "x64" : "x86");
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
    if (start_case("find_null_output"))
        check("find", "null_output", find(L"x.txt", 6, NULL), -1, E_INVALIDARG, -1);
    if (start_case("root_null_output"))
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
    if (!guard_test(find, root))
        ++failures;
    run_combinations(combine);
    if (!FreeLibrary(dll) || (selected_case && !tests))
        ++failures;
    if (!selected_case)
        printf("W76PATH cases=%u observations=%u failures=%u\n", case_number, tests, failures);
    return failures ? 1 : 0;
}
