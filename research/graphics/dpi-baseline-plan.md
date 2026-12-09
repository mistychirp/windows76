# M3.1 — stock DPI characterization

Start from M2.10-B LAB checkpoint 4738a705fc3310ea33c39d9a96c053c267834329. The accepted M2.10-A results and M2.10-B LAB evidence are preserved; M2.10-B STAGING and full PE review remain outstanding on the previous branch. Starting M3 is a maintainer-directed parallel track, not a claim that all M2 tests are complete.

## Scope

Use the verified January 2020 updated parents, never boot or modify them directly. Create new offline children. Standard VGA single-monitor QEMU console first, no RDP, no driver changes or composition modifications. Record actual screen dimensions, DWM state and display settings. Use identical resolution for both scale settings where possible. If 150% or the selected resolution is unavailable, stop and record the constraint; no registry workaround or driver installation.

Build separate x86 and AMD64 probes twice with pinned MinGW/MSVCRT toolchains. Each invocation is a fresh process, either default DPI-unaware or explicitly system-aware before GUI creation. The probe checks actual awareness, records GDI DPI, display modes, virtualized metrics, frame and client geometry, monitor/work area, coordinate conversions and modern export availability. It shows a small owned GDI sample with 12 pt text and a 100 DIP ruler for six seconds. The ruler uses the caller's observed DPI; visual and numerical comparisons are separate. No shim yet, and no implication that every observation is an assertion.

## Procedure

Run `tools/run-dpi-baseline.sh prepare` inside the pinned default shell. Verify the repeat builds and PE reports. Launch `tools/run-dpi-baseline.sh run lab`. On the local QEMU desktop confirm 100% (96 DPI) using Control Panel Display settings; record resolution. Run D:\run.cmd 96. Set 150% (144 DPI) using the supported Display UI, sign out/in as requested, and run D:\run.cmd 144. Do not change DPI-related compatibility settings. Preserve screenshot if useful, record the UI's XP-style scaling setting if displayed without changing it. Shut down normally. Run the helper's verify lab action. Review all four process observations per session before independently repeating STAGING. Comparison is by recorded settings and measurements, not assumed byte-identical across profiles. Verify all five protected disk hashes and media. No cold extraction. Keep the two new children as evidence.

First implementation target after evidence: a bounded, single-system-DPI compatibility subset, initially GetDpiForSystem and GetDpiForWindow for explicitly supported cases; validate native reference semantics and invalid handles. Do not infer arbitrary-window awareness from the caller alone. Per-monitor state, DPI context APIs, WM_DPICHANGED and actual compositor behavior are separate research. Aero/DWM-on and mixed-monitor profiles require later dedicated validation. No global DLL hooks, system DLL replacements or main merge.

References: [Windows 7 High DPI](https://learn.microsoft.com/en-us/windows/win32/win7devguide/high-dpi), [DPI virtualization and DirectWrite](https://learn.microsoft.com/en-us/windows/win32/directwrite/how-to-ensure-that-your-application-displays-properly-on-high-dpi-displays), [GetDpiForWindow](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-getdpiforwindow), [GetDpiForSystem](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-getdpiforsystem), [mixed-mode DPI](https://learn.microsoft.com/en-us/windows/win32/hidpi/high-dpi-improvements-for-desktop-applications), [LogicalToPhysicalPoint](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-logicaltophysicalpoint).

Authored remotely; build and runtime NOT RUN. No new compatibility claim.
