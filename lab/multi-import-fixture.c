#include <stdio.h>
#include <windows.h>

#ifndef LEGACY_CONTROL
__declspec(dllimport) BOOL WINAPI IsWow64Process2(HANDLE, USHORT *, USHORT *);
#endif

int main(void)
{
    DWORD pid = GetCurrentProcessId();
    int width = GetSystemMetrics(SM_CXSCREEN);
    if (!pid || width <= 0)
        return 20;

#ifdef LEGACY_CONTROL
    puts("legacy: CRT, Kernel32 and User32 PASS");
#else
#ifdef _WIN64
    const USHORT expected = IMAGE_FILE_MACHINE_UNKNOWN;
#else
    const USHORT expected = IMAGE_FILE_MACHINE_I386;
#endif
    USHORT process = 0xffff, native = 0xffff;
    if (!IsWow64Process2(GetCurrentProcess(), &process, &native))
        return 10;
    if (printf("redirected: process=0x%04x native=0x%04x\n",
               (unsigned)process, (unsigned)native) < 0)
        return 21;
    if (process != expected || native != IMAGE_FILE_MACHINE_AMD64)
        return 11;
#endif
    return fflush(stdout) == 0 ? 0 : 21;
}
