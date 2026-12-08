#include <limits.h>
#include <stdio.h>
#include <windows.h>

int main(void)
{
    SYSTEM_INFO system_info;
    BOOL wow64;

    GetNativeSystemInfo(&system_info);
    if (!IsWow64Process(GetCurrentProcess(), &wow64)) {
        fprintf(stderr, "IsWow64Process failed with error %lu\n",
                (unsigned long)GetLastError());
        return 1;
    }

    HDC desktop = GetDC(NULL);
    if (desktop == NULL) {
        fputs("GetDC failed for the desktop\n", stderr);
        return 1;
    }

    int dpi_x = GetDeviceCaps(desktop, LOGPIXELSX);
    int dpi_y = GetDeviceCaps(desktop, LOGPIXELSY);
    if (ReleaseDC(NULL, desktop) != 1) {
        fputs("ReleaseDC failed for the desktop\n", stderr);
        return 1;
    }
    if (dpi_x <= 0 || dpi_y <= 0) {
        fprintf(stderr, "Invalid desktop logical DPI %d x %d\n", dpi_x, dpi_y);
        return 1;
    }

    printf("process_bits=%u\n", (unsigned int)(sizeof(void *) * CHAR_BIT));
    printf("native_architecture=%u\n", (unsigned int)system_info.wProcessorArchitecture);
    printf("wow64=%d\n", wow64 != FALSE);
    printf("dpi_aware=%d\n", IsProcessDPIAware() != FALSE);
    printf("desktop_logical_dpi_x=%d\n", dpi_x);
    printf("desktop_logical_dpi_y=%d\n", dpi_y);
    return 0;
}
