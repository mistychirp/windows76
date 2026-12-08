#include <stdio.h>
#include <windows.h>

enum outcome { SUCCESS, LOADER_REJECTED, OTHER };

static enum outcome run(const char *image)
{
    STARTUPINFOA startup = {0};
    PROCESS_INFORMATION process;
    startup.cb = sizeof(startup);
    fflush(stdout);
    if (!CreateProcessA(image, NULL, NULL, NULL, TRUE, 0, NULL, NULL, &startup, &process)) {
        DWORD error = GetLastError();
        printf("%s create_error=%lu\n", image, error);
        return (error == ERROR_MOD_NOT_FOUND || error == ERROR_PROC_NOT_FOUND) ? LOADER_REJECTED : OTHER;
    }
    DWORD wait = WaitForSingleObject(process.hProcess, 10000);
    DWORD code;
    enum outcome result = OTHER;
    if (wait == WAIT_OBJECT_0 && GetExitCodeProcess(process.hProcess, &code)) {
        printf("%s exit=0x%08lx\n", image, code);
        if (!code)
            result = SUCCESS;
        else if (code == 0xc0000135u || code == 0xc0000139u || code == 0xc0000142u)
            result = LOADER_REJECTED;
    } else {
        printf("%s wait=0x%08lx\n", image, wait);
        if (TerminateProcess(process.hProcess, 13))
            WaitForSingleObject(process.hProcess, 2000);
    }
    CloseHandle(process.hThread);
    CloseHandle(process.hProcess);
    return result;
}

int main(int argc, char **argv)
{
    (void)argv;
    SetErrorMode(SEM_FAILCRITICALERRORS | SEM_NOGPFAULTERRORBOX | SEM_NOOPENFILEERRORBOX);
    printf("architecture=%s\n", sizeof(void *) == 8 ? "x64" : "x86");
    enum outcome stock = run(".\\stock\\fixture.exe");
    printf("stock_loader_rejection=%s\n", stock == LOADER_REJECTED ? "PASS" : "FAIL");
    enum outcome direct = run(".\\direct\\fixture.exe");
    printf("direct_contract=%s\n", direct == SUCCESS ? "PASS" :
           direct == LOADER_REJECTED ? "LOADER_REJECTED" : "FAIL");
    if (argc == 1)
        return stock != LOADER_REJECTED || direct == OTHER;
    enum outcome redirected = run(".\\redirect\\fixture.exe");
    printf("redirected_contract=%s\n", redirected == SUCCESS ? "PASS" : "FAIL");
    return stock != LOADER_REJECTED || direct != LOADER_REJECTED || redirected != SUCCESS;
}
