# M3.3-A — DPI layout reference

Start from M3.2-D 4692abac09ab2336ac0aec4cda62cc1f63007353. Preserve existing w76dpi and its evidence. This slice measures GetSystemMetricsForDpi and AdjustWindowRectExForDpi before implementing either. Microsoft documents explicit DPI inputs, but not a universal multiplication of all metrics. See [GetSystemMetricsForDpi](https://learn.microsoft.com/windows/win32/api/winuser/nf-winuser-getsystemmetricsfordpi), [GetSystemMetrics](https://learn.microsoft.com/windows/win32/api/winuser/nf-winuser-getsystemmetrics), [AdjustWindowRectExForDpi](https://learn.microsoft.com/windows/win32/api/winuser/nf-winuser-adjustwindowrectexfordpi). Compare scaling classes (dimensions, booleans/counts, physical/virtual screen geometry), quantization, minimums and theme-dependent defaults. Do not copy Windows 11 pixel constants into Win7 or scale every metric.

## Corpus and evidence

lab/dpi-layout-reference.c records 42 metrics (including two invalid indices) and 12 style/exstyle/menu combinations with two input rectangles (origin and offset, 320x180 and 321x181). For native mode it measures each using legacy API and explicit 96,120,144,192 DPI; 330 observations per caller. Legacy mode measures the same 66 cases using only original APIs. All calls seed and immediately capture LastError; zero is not inherently a failure for metrics. No native return values asserted before evidence. No NULL pointer, zero DPI or overflow/extreme coordinates in first corpus; isolate hazardous/malformed boundary tests later if relevant. WS_HSCROLL/WS_VSCROLL and menu flag recorded, not a claim of multi-line menu or actual window rendering support.

Fresh x86 and AMD64 aware/default callers, aware witnesses first. One monitor, local console, GDI session DPI validation, record physical mode and actual awareness. Native mismatch fails; legacy numerical-only at 96 allowed and labeled. No awareness changes during measurement. Same executable runs native Windows 11 or legacy Win7; dynamically resolve modern functions. No DLL implementation or changes to prior exports.

Build on desktop in fresh checkout:
```sh
nix develop .#default --command bash tools/build-dpi-layout-reference.sh
sha256sum --check build/m3/dpi-layout-reference/SHA256SUMS
```
Helper builds each arch twice and compares, produces PE reports, compares deterministic media.iso and repeat.iso. Build and runtime NOT RUN by reviewer.

First pass: transfer media directory to REFERENCE via the existing dedicated RDP share, then use local QEMU console at 144 DPI. Run run.cmd native 144 from copied media (1320 observations expected across four successful processes). Explicit input DPI is independent of session scale. On GRAPHICS-LAB, later attach media.iso and run D:\run.cmd legacy 144 (264 expected). Use same single-monitor display mode if practical; record actual geometry rather than assuming it. 96-DPI session repeat on each OS is a follow-up only if needed for separating rounding, baseline or context behavior; no full 12-cell repeat. The batch creates unique TEMP log w76-layout-<provider>-<dpi>-<random>.txt. Copy logs through share or manually forward Win7 log to COM1. Send manifest and logs; preserve actual exit codes, no claims of equivalence solely from aggregate=0. No disk audit for routine run.

## Parallel M3.3-B

Codex can research Win7 legacy metrics, SystemParametersInfo/NONCLIENTMETRICS and theme/font/settings dependencies, nonclient style geometry, rounding, DPI awareness boundaries and upstream shim behavior. Use separate branch from this reference checkpoint, read original fixture and prior reports; source/static research and host tests only, no final implementation before native evidence, no VM interaction, system patches, injection, foreign process memory, host changes, experimental merge or full disk hashing. Distinguish OS theme differences from semantic mismatches; propose measurable implementation scope and explicit unsupported/error policies.
