# M3.2-A — native DPI query reference result

Date: 2026-12-09. Source checkpoint: 45003e0130f51c25bbd5ac7fa1628bc4213b197d. Maintainer-operated desktop Windows 11 REFERENCE (previous inventory 26300.9974; not re-inventoried for this run). Source and host artifact hashes and complete pasted guest transcript supplied. Remote reviewer did not execute builds or guests.

## Build evidence

Pinned Nix toolchain, tools/build-dpi-query-reference.sh. The helper produces its manifest only after comparing both builds for each architecture; maintainer supplied the resulting SHA256SUMS. Repeat build PASS at reported helper scope; full PE inspection and guest-side copy hashes not supplied.

| Input or artifact | SHA-256 |
|---|---|
| flake.nix | d381f1fc6ff1b6456d977474902d30e98bc4603334577b289ce58f355fc741e7 |
| flake.lock | 3bfd7c529160b63f514910e4f84e260dc71b2abad94b94fd94f4731688131d8b |
| lab/dpi-query-reference.c | ee5871496df5f4e684cc0a5ea1994fd3ff688227aa2b0a86184de50ab3cd6698 |
| lab/dpi-query-reference.cmd | 7f41a1a87ceb32f815a1e1e543a5dc7d0c14cb183a0c736eca66ed8ebb08aa77 |
| tools/build-dpi-query-reference.sh | dcc7f9ab6e17b739a726b09e8a474ec3a8a4046661aa3701d7108bd2fe37de00 |
| media/x86/dpi-query.exe | 39e5184546d051dae2ef7472953a0ef57d3eaacab3d3efb201aec8023490a9f1 |
| media/x64/dpi-query.exe | 48bda926a9dc45e13c87ba18a13bea621f2b522cb1c448334ac1d18a2f706f4a |
| media/run.cmd | 19a4189fef73943d5843a2b5c4609f79a011479e842d0dec6c07c5e4e42b6e48 |
| probes.iso | 33515c921f2eec65abdba51e021466de0b5ec1fcee5d7add704a5cc9259f8564 |

## Runtime evidence

Guest commands run.cmd 96 and run.cmd 144; logs %TEMP%/w76-dpi-query-{96,144}.txt. Both suite markers aggregate=0, all eight QUERY-END failures=0 and PROCESS exit=0. Each caller validates GDI DPI, process awareness and single-monitor setup. Four live owned peer processes per caller, with PID verification and bounded lifetime. All 80 OBS records match expected return values. Full raw log hashes and actual session/physical resolution metadata not supplied. Last-error values were observed, not asserted by the original fixture.

For both architectures and both caller modes, the observations are completely described by this matrix (S = requested session DPI, C = 96 if caller unaware else S):

| OBS case | Return value | LastError seeded with 0x1234abcd |
|---|---|---|
| system-before | C | unchanged |
| own-top | C | unchanged |
| own-child | C | unchanged |
| null | 0 | 0x00000057 (ERROR_INVALID_PARAMETER) |
| destroyed | 0 | 0x00000057 |
| peer-same-unaware | 96 | unchanged |
| peer-other-unaware | 96 | unchanged |
| peer-same-aware | S | unchanged |
| peer-other-aware | S | unchanged |
| system-after | C | unchanged |

At 96 all valid calls return 96. At 144 unaware/system-aware target returns 96/144 respectively irrespective of caller architecture and awareness. Across both scales, 64 successful queries preserve the seeded error and 16 invalid HWND observations return 0/error 87. The native fixture sets LastError immediately before invocation and captures immediately afterward. These are empirical observations for this build/profile, not a guarantee of all Windows builds or all HWND categories.

## Implementation gate

Implement GetDpiForSystem for Windows 7 process-wide awareness using caller-visible GDI DPI, explicitly preserve incoming LastError on success. A GetDpiForWindow implementation must determine target rather than caller awareness; do not infer foreign HWND DPI from caller GetDC alone. Invalid NULL/destroyed HWND behavior should match 0/ERROR_INVALID_PARAMETER. No assumption of support for arbitrary foreign, inaccessible, raced or mixed-awareness HWNDs. Investigate candidate methods in parallel M3.2-B (Codex); branch/result not yet available to reviewer. Reuse the native corpus and make both return values and observed LastError explicit assertions in implementation tests. Add negative/inaccessible/side-effect controls based on research. No system DLL patching or injection. No full disk rehash for this fixture run. M3.1 independent repeat/provenance and M2.10-B STAGING/PE review remain pending. No main merge.

Native reference PASS at observed scope; owned w76dpi implementation and Windows 7 parity NOT RUN.
