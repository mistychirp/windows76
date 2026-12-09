#include <windows.h>
#include <tlhelp32.h>
#include <stdio.h>
#include <string.h>

#define CAP (4 * MAX_PATH)
static const char contract[] = "api-ms-win-core-path-l1-1-0.dll";

static BOOL observe(const PROCESS_INFORMATION *p, const char *directory,
                    const char *ready, const char *release, BOOL wow)
{
    BOOL actual = FALSE;
    if (!IsWow64Process(p->hProcess, &actual) || actual != wow)
        return FALSE;
    BOOL ready_seen = FALSE;
    for (unsigned i = 0; i < 200; ++i) {
        if (WaitForSingleObject(p->hProcess, 100) != WAIT_TIMEOUT)
            return FALSE;
        DWORD attrs = GetFileAttributesA(ready);
        if (attrs != INVALID_FILE_ATTRIBUTES && !(attrs & FILE_ATTRIBUTE_DIRECTORY)) {
            ready_seen = TRUE;
            break;
        }
    }
    if (!ready_seen) {
        puts("observer readiness timeout");
        return FALSE;
    }

    HANDLE snap = INVALID_HANDLE_VALUE;
    for (unsigned i = 0; i < 20; ++i) {
        snap = CreateToolhelp32Snapshot(TH32CS_SNAPMODULE | TH32CS_SNAPMODULE32, p->dwProcessId);
        if (snap != INVALID_HANDLE_VALUE)
            break;
        DWORD error = GetLastError();
        if (error != ERROR_BAD_LENGTH) {
            printf("snapshot error=%lu\n", error);
            return FALSE;
        }
        Sleep(50);
    }
    if (snap == INVALID_HANDLE_VALUE)
        return FALSE;
    MODULEENTRY32 entry = {0};
    entry.dwSize = sizeof(entry);
    char expected_provider[CAP], expected_python[CAP];
    snprintf(expected_provider, sizeof(expected_provider), "%s\\%s", directory, contract);
    snprintf(expected_python, sizeof(expected_python), "%s\\python311.dll", directory);
    unsigned provider = 0, python = 0, mismatches = 0;
    BOOL ok = Module32First(snap, &entry);
    while (ok) {
        if (!_stricmp(entry.szModule, contract)) {
            printf("TOOLHELP provider=%s\n", entry.szExePath);
            ++provider;
            mismatches += _stricmp(entry.szExePath, expected_provider) != 0;
        }
        if (!_stricmp(entry.szModule, "python311.dll")) {
            printf("TOOLHELP python=%s\n", entry.szExePath);
            ++python;
            mismatches += _stricmp(entry.szExePath, expected_python) != 0;
        }
        ok = Module32Next(snap, &entry);
    }
    DWORD error = GetLastError();
    CloseHandle(snap);
    if (error != ERROR_NO_MORE_FILES || provider != 1 || python != 1 || mismatches ||
        WaitForSingleObject(p->hProcess, 0) != WAIT_TIMEOUT)
        return FALSE;

    HANDLE signal = CreateFileA(release, GENERIC_WRITE, 0, NULL, CREATE_NEW,
                                FILE_ATTRIBUTE_NORMAL, NULL);
    if (signal == INVALID_HANDLE_VALUE)
        return FALSE;
    CloseHandle(signal);
    printf("TOOLHELP PASS wow64=%d\n", wow);
    fflush(stdout);
    return TRUE;
}

static BOOL launch(const char *label, const char *image, const char *cwd,
                   const char *args, const char *ready, const char *release, BOOL wow)
{
    char command[4 * CAP];
    int n = snprintf(command, sizeof(command), "\"%s\" %s", image, args);
    if (n < 0 || (size_t)n >= sizeof(command))
        return FALSE;
    STARTUPINFOA startup = {0};
    PROCESS_INFORMATION process = {0};
    startup.cb = sizeof(startup);
    printf("BEGIN %s image=%s\n", label, image);
    fflush(stdout);
    if (!CreateProcessA(image, command, NULL, NULL, TRUE, 0, NULL, cwd, &startup, &process)) {
        printf("END %s create_error=%lu FAIL\n", label, GetLastError());
        return FALSE;
    }
    BOOL observed = !ready || observe(&process, cwd, ready, release, wow);
    DWORD code = 0, wait = observed ? WaitForSingleObject(process.hProcess, 45000) : WAIT_FAILED;
    BOOL exited = wait == WAIT_OBJECT_0 && GetExitCodeProcess(process.hProcess, &code);
    if (!exited) {
        printf("END %s wait=0x%08lx FAIL\n", label, wait);
        if (TerminateProcess(process.hProcess, 13))
            WaitForSingleObject(process.hProcess, 2000);
    } else {
        printf("END %s exit=0x%08lx %s\n", label, code, code == 0 ? "PASS" : "FAIL");
    }
    CloseHandle(process.hThread);
    CloseHandle(process.hProcess);
    fflush(stdout);
    return observed && exited && code == 0;
}

static BOOL regular(const char *label, const char *image, const char *cwd, const char *args)
{
    return launch(label, image, cwd, args, NULL, NULL, FALSE);
}

static unsigned checks(const char *root, const char *scratch, const char *arch, const char *bits)
{
    char folder[MAX_PATH + 16], image[CAP], label[80], args[4 * CAP];
    unsigned failures = 0;
    snprintf(folder, sizeof(folder), "%s\\%s", root, arch);
    snprintf(image, sizeof(image), "%s\\legacy.exe", folder);
    snprintf(label, sizeof(label), "legacy-before-%s", arch);
    failures += !regular(label, image, folder, "");
    snprintf(image, sizeof(image), "%s\\loader.exe", folder);
    snprintf(label, sizeof(label), "secure-loader-%s", arch);
    failures += !regular(label, image, folder, "");

    for (unsigned i = 0; i < 2; ++i) {
        const char *version = i ? "3.11.9" : "3.8.10";
        const char *variant = i ? "positive" : "python38";
        char directory[MAX_PATH + 48];
        snprintf(directory, sizeof(directory), "%s\\%s", folder, variant);
        snprintf(image, sizeof(image), "%s\\python.exe", directory);
        const char *cases[] = {"_ctypes", "ctypes", "_decimal"};
        for (size_t j = 0; j < ARRAYSIZE(cases); ++j) {
            snprintf(label, sizeof(label), "%s-%s-%s", version, arch, cases[j]);
            snprintf(args, sizeof(args), "-E -B \"%s\\native.py\" %s %s %s",
                     root, version, bits, cases[j]);
            failures += !regular(label, image, directory, args);
        }
        if (!i) {
            snprintf(label, sizeof(label), "3.8.10-%s-original-smoke", arch);
            snprintf(args, sizeof(args), "-E -B \"%s\\smoke38.py\" %s", root, bits);
            failures += !regular(label, image, scratch, args);
        } else {
            char ready[CAP], release[CAP];
            snprintf(ready, sizeof(ready), "%s\\%s.ready", scratch, arch);
            snprintf(release, sizeof(release), "%s\\%s.release", scratch, arch);
            if (GetFileAttributesA(ready) != INVALID_FILE_ATTRIBUTES ||
                GetFileAttributesA(release) != INVALID_FILE_ATTRIBUTES) {
                puts("stale observer marker FAIL");
                ++failures;
            } else {
                snprintf(label, sizeof(label), "3.11.9-%s-observer", arch);
                snprintf(args, sizeof(args), "-E -B \"%s\\native.py\" %s %s observe \"%s\" \"%s\"",
                         root, version, bits, ready, release);
                failures += !launch(label, image, directory, args, ready, release, !strcmp(bits, "32"));
            }
        }
    }
    snprintf(image, sizeof(image), "%s\\legacy.exe", folder);
    snprintf(label, sizeof(label), "legacy-after-%s", arch);
    failures += !regular(label, image, folder, "");
    return failures;
}

int main(int argc, char **argv)
{
    char root[MAX_PATH], system[MAX_PATH];
    DWORD size = GetModuleFileNameA(NULL, root, sizeof(root));
    if (argc != 2 || !size || size >= sizeof(root) || strlen(argv[1]) >= MAX_PATH - 32 ||
        strchr(argv[1], '"') || sizeof(void *) != 8)
        return 2;
    char *separator = strrchr(root, '\\');
    if (!separator || (size_t)(separator - root) >= MAX_PATH - 32)
        return 2;
    *separator = '\0';
    size = GetSystemDirectoryA(system, sizeof(system));
    if (!size || size >= sizeof(system) || !SetEnvironmentVariableA("PATH", system))
        return 2;
    SetErrorMode(SEM_FAILCRITICALERRORS | SEM_NOGPFAULTERRORBOX | SEM_NOOPENFILEERRORBOX);
    printf("PATH=%s\n", system);
    unsigned failures = checks(root, argv[1], "x64", "64");
    failures += checks(root, argv[1], "x86", "32");
    printf("NATIVE-CONTROLS failures=%u\n", failures);
    return failures != 0;
}
