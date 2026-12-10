# M4.1-A — APP-LAB graphics rendering results

2026-12-10. Fixture commit d259aa2d82264d16b9ac727a4fcc5c1570b0b1e9. Maintainer supplied VBoxManage showvminfo and concatenated guest logs (received attachment 25098 bytes, SHA-256 92d3d1d6c674e4b3dcc470fde41563b66577b275c88fcf1d1d97cf52d2facdec). Reviewer inspected received bytes, not original guest logs or VM execution.

## Profile and identity

APP-LAB 048c28b5-2877-41a3-99cc-a35abf935a17, current differencing disk 21506a84-ea5d-4877-91c6-ab7580984683, current snapshot pre-npp-dpi-integration afdfcd17-2d61-43f3-abba-6e346fdf5fd6. VBoxSVGA, configured 128 MiB VRAM, 3D enabled, 4 vCPU, 8192 MiB RAM, BIOS/PIIX3, all NICs disabled, local GUI/Qt, no shared folders. Clipboard, clipboard file transfers and drag/drop enabled; not fully isolated from host interaction. Guest Additions 7.2.22 r175245, graphics mode active. Guest WMI graphics driver 7.2.22.25245, date 2026-10-19, Oracle Corporation, VirtualBox Graphics Adapter (WDDM), PCI 80ee:beef subsystem 040515ad. Host version not freshly captured. Windows 6.1.7601, KB2670838 and KB4534310 present in QFE. All fixture cases native AMD64, one monitor, 1680x1050, aware=1, GDI 144x144, remote=0, DWM composition enabled, fixed 600x152 client. Guest CertUtil matches AMD64 fixture pin b31fa62437d690bdffb9f332f7ac57813e0bce33f43b8689cf0eda38397741d8. Attached ISO path matches planned output; actual host ISO hash receipt not supplied. Driver signature, WDDM model/DDI, full servicing inventory, x86 runtime and full disk hashing NOT RUN. The reported DXGI dedicated video memory 4294967296 bytes is a virtual adapter report, not evidence of physical memory or configured VRAM.

## Observations

| Case | Drawing/flush | Readback | Final API | Operator visual |
|---|---|---|---|---|
| gdi | PASS | PASS (1091 ink pixels) | BitBlt S_OK/TRUE | both |
| dc | PASS | PASS (1163) | EndDraw S_OK, BitBlt TRUE | both |
| hwnd-default | Flush S_OK | NOT RUN | EndDraw 0x8899000c | neither |
| hwnd-retain | Flush S_OK | NOT RUN | EndDraw 0x8899000c | neither |
| hwnd-software | Flush S_OK | NOT RUN | EndDraw S_OK | both |
| hwnd-hardware | Flush S_OK | NOT RUN | EndDraw 0x8899000c | neither |
| dxgi-hardware | EndDraw S_OK | PASS (1163) | Present 0x887a0005 | neither |
| dxgi-warp | EndDraw S_OK | PASS (1163) | Present S_OK | both |
| dxgi11-hardware | EndDraw S_OK | PASS (1163) | Present1 0x887a0005 | neither |
| dxgi11-warp | EndDraw S_OK | PASS (1163) | Present1 S_OK | both |

All ten rendering case transcripts have one FRAME_RESULT and one VISUAL observation. Five API/visual passes and five API/visual failures. No screenshots supplied. The exits.txt section contains only the five failed case names with empty exit values. Do not infer numeric exit codes or a complete runner exit receipt. Investigate CMD ERRORLEVEL capture (including shadowing environment variables) before reuse; no broad retest needed solely for this receipt. All API and visual evidence remains valid at bounded scope.

Both hardware DXGI cases select FL11.0 on VBox adapter LUID 00000000:00004051, successfully create swap chains, draw and map staging textures. Readback blue=1 white=1 ink_pixels=1163. Present/Present1 fail DXGI_ERROR_DEVICE_REMOVED (0x887a0005), GetDeviceRemovedReason returns DXGI_ERROR_DRIVER_INTERNAL_ERROR (0x887a0020). WARP selects FL11.0 on Software Adapter, same readback counts, Present/Present1 succeed, removal reason S_OK. Equal ink counts are not byte-identical image proof. Three failed HWND cases report D2DERR_RECREATE_TARGET (0x8899000c), end_tags=2,0; CheckWindowState 0; implicit presentation in EndDraw. No HWND pixel readback. Forced software HWND succeeds. D2D factory1, DWrite factory1 available, DWrite factory2 E_NOINTERFACE as expected fallback; D3D11Device1 and DXGIFactory2 available in modern cases. Both hardware/WARP singleton FL11.1 fail 0x887a0004, FL11.0/10.1/10.0/9.3/9.2/9.1 succeed. Mesa SVGA3D 24.0.2 strings reported during lower FL hardware attempts; do not identify exact host backend solely from these lines.

The observed renderer split is reproduced independently of Notepad++. Explicit hardware DXGI failure is localized to presentation after successful draw/readback; HWND failure is at EndDraw including implicit presentation. Driver internal error is reported, not a proven code-level root cause or proof of a universal Windows 7 defect. Oracle VirtualBox 7.2 documentation states D3D9 for Vista/Windows 7 and D3D11 for Windows 8 and newer, despite the observed FL11.0 creation here. This makes unsupported/limited virtual graphics behavior a strong lead. References: https://learn.microsoft.com/en-us/windows/win32/direct3ddxgi/dxgi-error ; https://learn.microsoft.com/en-us/windows/win32/direct2d/direct2d-error-codes ; https://docs.oracle.com/en/virtualization/virtualbox/7.2/user/guestadditions.html .

## Next M4.1-B

Preserve current profile. Collect existing VBox.log, host version/backend and guest dxdiag read-only; no driver changes. Focus on pure D3D11 clear + swap-chain Present, no D2D/DirectWrite, hardware versus WARP, legacy and modern chain if feasible, with separate no-readback and readback variants to isolate staging synchronization. Log removal reason before/after, actual adapter, swap-chain parameters and visual result; bounded repaint/recreate only if needed. Add D3D9 clear/Present as documented-support control, not a broad graphics matrix. Fix runner exit recording and test it separately. If useful, compare the same owned fixture on existing Win11 REFERENCE without changing guest/host graphics settings; acknowledge OS/driver confounds. Do not implement global WARP forcing, modify graphics DLLs or spend M4 solely repairing VirtualBox. A scoped WARP fallback could be evaluated later, separately from physical compatibility. Any 3D toggle, alternate driver/backend or physical experiment requires maintainer approval. Build reproducibly, record PE/import checks and manual commands. No guest launch by Codex or full disk hashing.
