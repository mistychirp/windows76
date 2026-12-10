#ifndef W76_LAYOUT_TEST_WINDOWS_H
#define W76_LAYOUT_TEST_WINDOWS_H

/* Host substitutes for the Win32 calls used by layout.c, not ABI declarations. */
#include <stdint.h>
#include <stddef.h>

typedef int BOOL;
typedef unsigned UINT;
typedef uint32_t DWORD;
typedef int32_t LONG;
typedef void *HDC;
typedef struct { LONG left, top, right, bottom; } RECT, *LPRECT;
typedef struct {
    UINT cbSize;
    int iBorderWidth, iPaddedBorderWidth, iScrollWidth, iScrollHeight,
        iCaptionHeight, iSmCaptionHeight, iMenuHeight;
} NONCLIENTMETRICSW;
#define WINAPI
#define FALSE 0
#define TRUE 1
#define ERROR_SUCCESS 0
#define ERROR_NOT_SUPPORTED 50
#define ERROR_INVALID_PARAMETER 87
#define ERROR_ARITHMETIC_OVERFLOW 534
enum {
    SM_CXSCREEN,SM_CYSCREEN,SM_CXVIRTUALSCREEN,SM_CYVIRTUALSCREEN,
    SM_XVIRTUALSCREEN,SM_YVIRTUALSCREEN,SM_CMONITORS,SM_MOUSEPRESENT,SM_SWAPBUTTON,SM_CLEANBOOT,
    SM_CXBORDER,SM_CYBORDER,SM_CXEDGE,SM_CYEDGE,SM_CXFIXEDFRAME,SM_CYFIXEDFRAME,
    SM_CXDOUBLECLK,SM_CYDOUBLECLK,SM_CXPADDEDBORDER,SM_CXVSCROLL,SM_CYHSCROLL,
    SM_CXHSCROLL,SM_CYVSCROLL,SM_CXICON,SM_CYICON,SM_CXSMICON,SM_CYSMICON,
    SM_CXFRAME,SM_CYFRAME,SM_CYCAPTION,SM_CYMENU,SM_CXSIZE,SM_CYSIZE,
    SM_CYSMCAPTION,SM_CXSMSIZE,SM_CYSMSIZE,SM_CXCURSOR,SM_CYCURSOR,SM_CXMIN,SM_CYMIN
};
enum { LOGPIXELSX, LOGPIXELSY, SPI_GETNONCLIENTMETRICS };
#define WS_POPUP 0x80000000U
#define WS_CHILD 0x40000000U
#define WS_BORDER 0x00800000U
#define WS_CAPTION 0x00c00000U
#define WS_SYSMENU 0x00080000U
#define WS_OVERLAPPEDWINDOW 0x00cf0000U
#define WS_HSCROLL 0x00100000U
#define WS_VSCROLL 0x00200000U
#define WS_EX_STATICEDGE 0x00020000U
#define WS_EX_DLGMODALFRAME 1U
#define WS_EX_TOOLWINDOW 0x80U
#define WS_EX_CLIENTEDGE 0x200U

int GetSystemMetrics(int index);
BOOL IsProcessDPIAware(void);
HDC GetDC(void *window);
int GetDeviceCaps(HDC dc, int index);
int ReleaseDC(void *window, HDC dc);
DWORD GetLastError(void);
void SetLastError(DWORD error);
BOOL AdjustWindowRectEx(RECT *rect, DWORD style, BOOL menu, DWORD ex);
BOOL SystemParametersInfoW(UINT action, UINT size, void *data, UINT flags);
#endif
