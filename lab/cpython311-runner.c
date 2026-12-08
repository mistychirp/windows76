#include <stdio.h>
#include <string.h>
#include <windows.h>

struct outcome {
    BOOL started;
    BOOL exited;
    DWORD code;
};

static struct outcome launch(const char *label, const char *image, const char *directory,
                             const char *arguments)
{
    char command[4 * MAX_PATH + 80];
    STARTUPINFOA startup = {0};
    PROCESS_INFORMATION process;
    struct outcome result = {FALSE, FALSE, 0};

    int written = snprintf(command, sizeof(command), "\"%s\" %s", image, arguments);
    if (written < 0 || (size_t)written >= sizeof(command)) {
        puts("command line exceeds harness limit");
        return result;
    }
    printf("BEGIN %s image=%s cwd=%s\n", label, image, directory);
    fflush(stdout);
    startup.cb = sizeof(startup);
    result.started = CreateProcessA(image, command, NULL, NULL, TRUE, 0, NULL,
                                    directory, &startup, &process);
    if (!result.started) {
        result.code = GetLastError();
        printf("END %s create_error=%lu\n", label, result.code);
        return result;
    }
    DWORD wait = WaitForSingleObject(process.hProcess, 45000);
    result.exited = wait == WAIT_OBJECT_0 && GetExitCodeProcess(process.hProcess, &result.code);
    if (result.exited) {
        printf("END %s exit=0x%08lx\n", label, result.code);
    } else {
        printf("END %s wait=0x%08lx\n", label, wait);
        if (TerminateProcess(process.hProcess, 13))
            WaitForSingleObject(process.hProcess, 2000);
    }
    CloseHandle(process.hThread);
    CloseHandle(process.hProcess);
    return result;
}

static BOOL succeeded(struct outcome result)
{
    return result.started && result.exited && result.code == 0;
}

static BOOL legacy(const char *phase, const char *arch)
{
    char image[MAX_PATH], label[64];
    snprintf(image, sizeof(image), "%s\\legacy.exe", arch);
    snprintf(label, sizeof(label), "legacy-%s-%s", phase, arch);
    return succeeded(launch(label, image, ".", ""));
}

static BOOL python_case(const char *root, const char *arch, const char *bits,
                        const char *scratch, BOOL positive)
{
    char directory[MAX_PATH], image[MAX_PATH], label[64], args[3 * MAX_PATH + 40];
    const char *variant = positive ? "positive" : "negative";
    int n = snprintf(directory, sizeof(directory), "%s\\%s\\%s", root, arch, variant);
    if (n < 0 || (size_t)n >= sizeof(directory))
        return FALSE;
    n = snprintf(image, sizeof(image), "%s\\python.exe", directory);
    if (n < 0 || (size_t)n >= sizeof(image))
        return FALSE;
    snprintf(label, sizeof(label), "%s-version-%s", variant, arch);
    struct outcome result = launch(label, image, directory, "-E --version");
    if (!positive) {
        return (!result.started && result.code == ERROR_MOD_NOT_FOUND) ||
               (result.started && result.exited && result.code == 0xc0000135u);
    }
    if (!succeeded(result))
        return FALSE;

    n = snprintf(args, sizeof(args), "-E -B \"%s\\smoke.py\" %s \"%s\" \"%s\"",
                 root, bits, scratch, image);
    if (n < 0 || (size_t)n >= sizeof(args))
        return FALSE;
    snprintf(label, sizeof(label), "positive-workload-%s", arch);
    return succeeded(launch(label, image, directory, args));
}

int main(int argc, char **argv)
{
    char root[MAX_PATH], system[MAX_PATH];
    DWORD root_size = GetModuleFileNameA(NULL, root, sizeof(root));
    if (argc != 2 || !root_size || root_size >= sizeof(root))
        return 2;
    char *separator = strrchr(root, '\\');
    if (!separator)
        return 2;
    *separator = '\0';
    UINT size = GetSystemDirectoryA(system, sizeof(system));
    if (!size || size >= sizeof(system))
        return 2;
    if (!SetEnvironmentVariableA("PATH", system))
        return 2;
    SetErrorMode(SEM_FAILCRITICALERRORS | SEM_NOGPFAULTERRORBOX | SEM_NOOPENFILEERRORBOX);
    printf("PATH=%s\n", system);

    if (!legacy("before", "x64") || !legacy("before", "x86") ||
        !python_case(root, "x64", "64", argv[1], FALSE) ||
        !python_case(root, "x86", "32", argv[1], FALSE) ||
        !python_case(root, "x64", "64", argv[1], TRUE) ||
        !python_case(root, "x86", "32", argv[1], TRUE) ||
        !legacy("after", "x64") || !legacy("after", "x86")) {
        puts("unexpected result; stopping suite");
        return 1;
    }
    return 0;
}
