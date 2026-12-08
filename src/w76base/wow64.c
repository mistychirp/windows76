/* Independent AMD64 Windows 7 compatibility prototype.
 * Contracts: Microsoft IsWow64Process2, IsWow64Process, GetNativeSystemInfo.
 * No external compatibility-layer code. No system-wide installation.
 */
#include <windows.h>

_Static_assert(sizeof(USHORT) == 2, "machine identifiers must be 16-bit");

BOOL WINAPI W76IsWow64Process2(HANDLE process, USHORT *process_machine,
                              USHORT *native_machine)
{
    SYSTEM_INFO info;
    BOOL wow64;

    /* The public contract requires a writable process_machine. Reject NULL
       explicitly; native behavior for invalid output pointers is unverified. */
    if (!process_machine) {
        SetLastError(ERROR_INVALID_PARAMETER);
        return FALSE;
    }

    GetNativeSystemInfo(&info);
    if (info.wProcessorArchitecture != PROCESSOR_ARCHITECTURE_AMD64) {
        SetLastError(ERROR_NOT_SUPPORTED);
        return FALSE;
    }

    /* Query the supplied process, never infer its bitness from the caller. */
    if (!IsWow64Process(process, &wow64))
        return FALSE;

    *process_machine = wow64 ? IMAGE_FILE_MACHINE_I386
                             : IMAGE_FILE_MACHINE_UNKNOWN;
    if (native_machine)
        *native_machine = IMAGE_FILE_MACHINE_AMD64;
    return TRUE;
}
