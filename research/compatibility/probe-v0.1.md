# M1 owned API probe — first vertical slice

The first independent implementation exercises a subset of P00, P03 and P04 from [test-plan.md](test-plan.md). It uses public Win32 contracts, not third-party source. The VxKex rights and source-build gate remains unresolved. No VxKex package is needed or authorized for this test.

## Scope

| Case | Expected on frozen M0 stock guest | When the modern export resolves |
|---|---|---|
| native | 0: direct and dynamic GetNativeSystemInfo agree on AMD64 | Same |
| missing | 0: deliberately nonexistent export returns ERROR_PROC_NOT_FOUND | Same |
| wow64 | 3: IsWow64Process2 absent | 0 only if own-process machine outputs match AMD64/WOW64 and invalid NULL handle reports failure with an error |
| dpi | 3: GetDpiForWindow absent | 0 only if an owned valid window returns positive DPI and NULL HWND returns zero |

Return codes: 0 = case-specific checks passed, 1 = mismatch, 2 = harness error, 3 = expected symbol absent (not API behavior PASS). An unexpected process exit or missing end marker is not a pass. Each case runs as a separate process. The stock runner compares exits against the stock expectations only; it is not an extended-guest test runner. The basic DPI case does not verify scaling, monitor awareness, or PMv2. The WOW64 case targets AMD64 hosts only. Last-error values on success and output values on failure are logged without asserting their meaning.

The probe queries already-loaded named Kernel32/User32 modules using GetProcAddress, logs requested module and address-owner paths where available, and invokes typed pointers using the documented calling convention. This is not a static import, API-set or delay-load test. Module paths are observational and may not identify forwarding or hook provenance. No per-module hashes, reference Windows run, controller timeouts, DPI manifests or mixed-monitor tests have been implemented yet. Later work must extend the schema with run/build/overlay identity and a host controller with deadlines.

Contract references: [IsWow64Process2](https://learn.microsoft.com/en-us/windows/win32/api/wow64apiset/nf-wow64apiset-iswow64process2), [GetDpiForWindow](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-getdpiforwindow), [GetProcAddress](https://learn.microsoft.com/en-us/windows/win32/api/libloaderapi/nf-libloaderapi-getprocaddress), [GetModuleHandleEx](https://learn.microsoft.com/en-us/windows/win32/api/libloaderapi/nf-libloaderapi-getmodulehandleexa). The ABI declarations use fixed Win32 widths and WINAPI. Build and runtime remain unverified.

## Build (maintainer host)

From the committed branch and the repository root, with the three M0 shells already realized:

```sh
bash tools/build-m1-probes.sh
```

This creates build/m1/api/ with two compiler logs, PE reports, repeated binaries, SHA256SUMS and probes.iso. The script refuses to reuse an existing output directory. Review PE machine, subsystem/OS versions 6.1, and direct imports before booting a guest. Specifically confirm that IsWow64Process2 and GetDpiForWindow are not static imports, and that no new unsupported runtime imports appeared. The script verifies repeat binary bytes, not ISO determinism. The hash list identifies the artifacts for the run.

## Guest test (after T0 review)

For the recorded M0 host, a guarded helper creates a new overlay and starts the guest with a local GTK display. It checks the original base and BIOS hashes and the probe artifact manifest before starting. Invoke it from the repository root with `nix develop --offline .#default --command bash tools/run-m1-stock.sh lab`. Run `D:\run.cmd` in the guest and shut down from Start. Read `build/m1/api/lab/serial.log`. After reviewing the first run, repeat with `staging` instead of `lab`. Existing overlays or run directories are never overwritten. The helper is newly authored and has not been executed on the host yet. A QEMU exit of zero does not establish a passing guest test; inspect serial markers and case exit codes.

Use a fresh disposable overlay of the unchanged frozen M0 base, no NIC, same firmware, VGA and IDE profile. Do not boot or write the base directly. Use the existing [M0 run instructions](../../reports/2026-12-08-m0-offline-baseline.md#installed-os-boot-and-probe-command), substituting a freshly named overlay, build/m1/api/probes.iso as read-only optical media, and a distinct serial log. Run D:\run.cmd from the interactive guest desktop (substitute the actual optical drive letter). This test does not require elevation. Capture the full serial output with M1-STOCK-BEGIN and M1-STOCK-END markers and the aggregate exit. Set a host-side deadline manually; if a child hangs or a crash dialog appears, stop that test and record the missing marker and failure rather than forcing a PASS. Do not reuse the stock runner's expectations for a compatibility-layer test.

Repeat from another fresh overlay, shut down cleanly, and check the original base hash. Record results with exact commands, hashes, guest packages, display profile and overlay identity. No guest tests are asserted by this document.

## Status

T0 M1 probe build / inspection: NOT RUN.
T1 M1 stock dynamic cases: NOT RUN.
T1 candidate, T2, T3 and T4: NOT RUN.
