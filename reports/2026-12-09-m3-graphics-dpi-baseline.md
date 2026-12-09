# M3.1 — GRAPHICS-LAB DPI characterization

2026-12-09. Maintainer supplied complete pasted COM1 transcript and screenshots. Host VirtualBox 7.2.22r175245, kernel 7.3.7, VBoxSVGA, 128 MB VRAM, 3D enabled, Windows 7 SP1 x64 updated-profile clone with Guest Additions. COM1 host raw file ~/serial.log. Existing probes ISO, guest D:\run.cmd 96 and D:\run.cmd 144. Fullscreen input failure recovered by leaving fullscreen; no guest driver changes reported.

## Observations

Both 96 and 144 suite markers aggregate=0; four process passes per setting (AMD64 and WOW64, default unaware and explicit system-aware), 8/8 total. DwmIsCompositionEnabled HRESULT 0 and enabled=1 for all eight. One monitor, actual display 1884x1898, 32 bpp, 60 Hz at both settings (the earlier 4K screenshot is a separate observation). Both architectures match.

| Measurement | 96 unaware/aware | 144 unaware | 144 aware |
|---|---|---|---|
| IsProcessDPIAware | 0 / 1 | 0 | 1 |
| GDI DPI | 96 | 96 | 144 |
| GDI and screen dimensions | 1884x1898 | 1256x1265 | 1884x1898 |
| Caption / frame | 22 / 4,4 | 22 / 4,4 | 33 / 5,5 |
| Client size | 320x180 | 320x180 | 480x270 |
| Outer size | 336x218 | 336x218 | 502x325 |
| Work area | 1884x1858 | 1256x1228 | 1884x1842 |
| Logical to physical point | 208,160 -> 208,160 | 208,160 -> 312,240 | 291,219 -> 291,219 |

All inverse conversions succeed, all 12 modern User32 exports absent and Shcore load error 126 (three queried exports absent). This establishes stock system DPI virtualization in this particular Aero-enabled guest. The standard VGA 144-DPI default awareness mismatch did not recur; multiple environment variables changed, so DWM alone is not causally isolated. No modern DPI API implemented yet. Console font appearance changes at 150% noted by maintainer; exact font identity and rasterization mechanism unmeasured.

PASS at single-guest observed runtime scope; independent graphics repeat, native Windows 11 differential, original transfer/driver provenance receipts and raw serial hash remain pending. No new full disk hashes requested or performed. Existing QEMU evidence retained; no main merge. Next preserve the working WDDM snapshot and design bounded GetDpiForSystem and GetDpiForWindow behavior using native reference tests, including cross-process HWND and invalid handle cases. No arbitrary-window awareness inference from caller; no system DLL changes.
