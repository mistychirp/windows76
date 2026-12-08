#include <windows.h>

__declspec(dllimport) BOOL WINAPI IsWow64Process2(HANDLE, USHORT *, USHORT *);

void WINAPI fixture_entry(void)
{
    USHORT process = 0xffff, native = 0xffff;
#ifdef _WIN64
    const USHORT expected = IMAGE_FILE_MACHINE_UNKNOWN;
#else
    const USHORT expected = IMAGE_FILE_MACHINE_I386;
#endif
    if (!IsWow64Process2(GetCurrentProcess(), &process, &native))
        ExitProcess(10);
    if (process != expected)
        ExitProcess(11);
    if (native != IMAGE_FILE_MACHINE_AMD64)
        ExitProcess(12);
    ExitProcess(0);
}
