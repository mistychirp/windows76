/* Observe DLL load events for a single child without reading its address space. */
#define _UNICODE
#define PSAPI_VERSION 1
#include <windows.h>
#include <psapi.h>
#include <stdio.h>
#include <wchar.h>

#define PATH_CAP 32768
static wchar_t command[PATH_CAP];
static wchar_t image[PATH_CAP];
static wchar_t working_dir[PATH_CAP];
static char utf8[PATH_CAP * 3];

static int append_arg(const wchar_t *arg)
{
    size_t used = wcslen(command), size = wcslen(arg);
    /* The prepared plan has only flags and complete filenames. */
    if (!size || arg[size - 1] == L'\\' || wcspbrk(arg, L"\"\r\n") ||
        used + size + 4 >= PATH_CAP)
        return 0;
    swprintf(command + used, PATH_CAP - used, L"%ls\"%ls\"", used ? L" " : L"", arg);
    return 1;
}

static int mapped_dos_path(HANDLE process, const void *base)
{
    wchar_t device[1024], drives[128];
    DWORD size = GetMappedFileNameW(process, (void *)base, image, PATH_CAP);
    if (!size || size >= PATH_CAP - 1)
        return 0;
    size = GetLogicalDriveStringsW(128, drives);
    if (!size || size >= 128)
        return 0;
    for (wchar_t *drive = drives; *drive; drive += wcslen(drive) + 1) {
        wchar_t name[] = {drive[0], L':', L'\0'};
        if (!QueryDosDeviceW(name, device, 1024))
            continue;
        size_t prefix = wcslen(device);
        if (_wcsnicmp(image, device, prefix) || image[prefix] != L'\\')
            continue;
        memmove(image + 2, image + prefix, (wcslen(image + prefix) + 1) * sizeof(*image));
        image[0] = drive[0];
        image[1] = L':';
        return 1;
    }
    return 0;
}

static void record_image(FILE *log, const char *event, HANDLE file, HANDLE process, const void *base)
{
    DWORD size = 0;
    if (file && file != INVALID_HANDLE_VALUE) {
        size = GetFinalPathNameByHandleW(file, image, PATH_CAP, FILE_NAME_OPENED | VOLUME_NAME_DOS);
        CloseHandle(file);
    }
    if (!size || size >= PATH_CAP || wcsncmp(image, L"\\\\?\\", 4) != 0 ||
        image[5] != L':') {
        if (!mapped_dos_path(process, base)) {
            fprintf(log, "unresolved\t%s\n", event);
            return;
        }
    } else {
        memmove(image, image + 4, (wcslen(image + 4) + 1) * sizeof(*image));
    }
    if (wcspbrk(image, L"\r\n\t") ||
        !WideCharToMultiByte(CP_UTF8, WC_ERR_INVALID_CHARS, image, -1, utf8, sizeof(utf8), NULL, NULL)) {
        fprintf(log, "unresolved\t%s\n", event);
        return;
    }
    fprintf(log, "%s\t%s\n", event, utf8);
}

int wmain(int argc, wchar_t **argv)
{
    if (argc < 6 || argv[4][0] == L'\0' || argv[4][1] != L':' || argv[4][2] != L'\\') {
        fputs("usage: observer modules.tsv stdout stderr absolute-exe args...\n", stderr);
        return 125;
    }
    for (int i = 4; i < argc; ++i) {
        if (!append_arg(argv[i]))
            return 125;
    }
    wcscpy(working_dir, argv[4]);
    wchar_t *leaf = wcsrchr(working_dir, L'\\');
    leaf[1] = L'\0';
    FILE *log = _wfopen(argv[1], L"wb");
    if (!log)
        return 125;
    SECURITY_ATTRIBUTES security = {sizeof(security), NULL, TRUE};
    HANDLE out = CreateFileW(argv[2], GENERIC_WRITE, FILE_SHARE_READ, &security, CREATE_NEW, 0, NULL);
    HANDLE err = CreateFileW(argv[3], GENERIC_WRITE, FILE_SHARE_READ, &security, CREATE_NEW, 0, NULL);
    HANDLE in = CreateFileW(L"NUL", GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE, &security,
                            OPEN_EXISTING, 0, NULL);
    STARTUPINFOW startup = {0};
    startup.cb = sizeof(startup);
    startup.dwFlags = STARTF_USESTDHANDLES;
    startup.hStdInput = in;
    startup.hStdOutput = out;
    startup.hStdError = err;
    PROCESS_INFORMATION process;
    BOOL started = FALSE;
    if (out != INVALID_HANDLE_VALUE && err != INVALID_HANDLE_VALUE && in != INVALID_HANDLE_VALUE)
        started = CreateProcessW(argv[4], command, NULL, NULL, TRUE, DEBUG_ONLY_THIS_PROCESS,
                                 NULL, working_dir, &startup, &process);
    DWORD error = GetLastError();
    if (in != INVALID_HANDLE_VALUE) CloseHandle(in);
    if (out != INVALID_HANDLE_VALUE) CloseHandle(out);
    if (err != INVALID_HANDLE_VALUE) CloseHandle(err);
    if (!started) {
        fprintf(log, "observer_error\t%lu\n", error);
        fclose(log);
        return 125;
    }

    DWORD exit_code = 125;
    BOOL loader_breakpoint = FALSE;
    ULONGLONG start = GetTickCount64();
    for (;;) {
        DEBUG_EVENT event;
        if (GetTickCount64() - start > 120000 || !WaitForDebugEvent(&event, 120000)) {
            fprintf(log, "observer_wait_error\t%lu\n", GetLastError());
            break;
        }
        DWORD continuation = DBG_CONTINUE;
        switch (event.dwDebugEventCode) {
        case CREATE_PROCESS_DEBUG_EVENT:
            record_image(log, "image", event.u.CreateProcessInfo.hFile, process.hProcess,
                         event.u.CreateProcessInfo.lpBaseOfImage);
            break;
        case LOAD_DLL_DEBUG_EVENT:
            record_image(log, "load", event.u.LoadDll.hFile, process.hProcess, event.u.LoadDll.lpBaseOfDll);
            break;
        case EXCEPTION_DEBUG_EVENT:
            if (!loader_breakpoint && event.u.Exception.dwFirstChance &&
                event.u.Exception.ExceptionRecord.ExceptionCode == EXCEPTION_BREAKPOINT) {
                loader_breakpoint = TRUE;
            } else {
                continuation = DBG_EXCEPTION_NOT_HANDLED;
            }
            break;
        default:
            break;
        }
        if (!ContinueDebugEvent(event.dwProcessId, event.dwThreadId, continuation)) {
            fprintf(log, "observer_continue_error\t%lu\n", GetLastError());
            break;
        }
        if (event.dwDebugEventCode == EXIT_PROCESS_DEBUG_EVENT) {
            exit_code = event.u.ExitProcess.dwExitCode;
            fprintf(log, "child_exit\t%lu\n", exit_code);
            break;
        }
    }
    CloseHandle(process.hThread);
    CloseHandle(process.hProcess);
    if (fclose(log) != 0) return 125;
    return (int)exit_code;
}
