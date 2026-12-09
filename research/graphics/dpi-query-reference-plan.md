# M3.2-A — native DPI query reference

Start from M3.1 observed GRAPHICS-LAB result at 76b44976f2fbfe002d50a6aa67a9fac5529e941a. M3.1 independent repeat and driver/transfer provenance gates remain outstanding. Preserve its WDDM configuration with a powered-off snapshot before any extension tests.

## Contract and scope

Microsoft documents GetDpiForSystem (calling thread's awareness) and GetDpiForWindow (target HWND awareness; invalid HWND returns zero). References:
- https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-getdpiforsystem
- https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-getdpiforwindow
- https://learn.microsoft.com/en-us/windows/win32/hidpi/high-dpi-improvements-for-desktop-applications

First characterize only single-monitor, process-wide default unaware and explicit system-aware modes. No per-monitor or mixed-mode implementation claim. Native error behavior is observational, not assumed; record GetLastError immediately after each call, seeded with 0x1234abcd. Native thread-context switching is a later case group. Windows 7 lacks native per-window context queries; a cross-process solution must not assume the target's awareness equals the caller's. If supported behavior cannot be determined reliably, document the bounded contract and unsupported cases rather than silently returning invented DPI.

## Procedure

On desktop clone branch m3/dpi-query-reference into a new checkout. Run nix develop .#default --command bash tools/build-dpi-query-reference.sh. No disk or VM operations. Both x86 and AMD64 built twice and compared, PE reports, source/artifact SHA256SUMS, standalone media directory and ISO under build/m3/dpi-query-reference. Exact compile flags and Nix pins in helper/flake. Refuse existing build directory to preserve previous output.

Shut down GRAPHICS-LAB normally before starting QEMU Windows 11 REFERENCE to avoid host hypervisor conflicts. Use existing dedicated RDP transfer folder to copy the media directory into C:\Windows76\dpi-query-reference. Use console (not RDP) for measurements; one display, same resolution at both scales, set 100% then 150% and sign out/in when changing. Run run.cmd 96 and run.cmd 144 in a local CMD. Logs %TEMP%\w76-dpi-query-96.txt and %TEMP%\w76-dpi-query-144.txt; copy through RDP after measurement. Record actual reference build and file hashes, no personal accounts. No installation, registry edits, driver changes, system file patches or injection.

Four fresh callers per scale: AMD64/WOW64 unaware/aware. Validate legacy process awareness, GDI DPI and one monitor before measuring. Each caller performs ten observations: system before/after, own top/child, NULL/destroyed HWND, four owned live peer windows (same/other architecture and unaware/aware). Peer launch uses unique named stop event and title, PID verification and bounded lifetime; no arbitrary process termination. Explicit return value assertions follow documented single-system-DPI behavior. Last error is logged only. Expected 80 observations and two aggregate=0 markers. A failed setup or peer is a test failure, not a fabricated observation. Preserve failures and raw logs. Independent reference and Windows 7 parity remain NOT RUN.

Next: review native values and last-error results, design w76dpi in a separate implementation checkpoint, reuse the corpus where applicable. No main merge.
