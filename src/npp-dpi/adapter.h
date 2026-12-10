#pragma once
#include <windows.h>

namespace W76NppDpi
{
using System = UINT (WINAPI*)();
using Window = UINT (WINAPI*)(HWND);
using Metric = int (WINAPI*)(int, UINT);
using Rectangle = BOOL (WINAPI*)(LPRECT, DWORD, BOOL, DWORD, UINT);

void initialize();
UINT system(System fallback);
UINT window(HWND hwnd, Window fallback, System systemFallback);
int metric(int index, UINT dpi, Metric fallback);
BOOL rectangle(LPRECT rect, DWORD style, BOOL menu, DWORD ex, UINT dpi, Rectangle fallback);
}
