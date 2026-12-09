# Project status

Last updated: 2026-12-09

## Current checkpoint

M3.2-C w76dpi prototype — independently authored app-local x86 and AMD64 DLLs and native-corpus-derived fixtures. Host geometry checks, deterministic PE and ISO builds, PE header and export review, and media hash verification PASS. GRAPHICS-LAB runtime, REFERENCE replay and full disk hashing NOT RUN. The effective session DPI remains unverified inside an unaware caller. The bounded foreign transform can infer active scaling from a coherent non-identity result, with error 50 for indeterminate cases. [Contract](research/graphics/w76dpi-prototype.md) · [Build and manual handoff](reports/2026-12-09-m3-w76dpi-prototype.md)

M3.2-B runtime follow-up — reviewed Codex static findings and unchanged probe; authored an automated 40-process-per-scale guest harness and ISO builder. Maintainer runtime transcript reviewed: 144 DPI 40/40 process exits PASS and 128/128 calibrated foreign interior comparisons match. 96 DPI 24/40 launched, 12 exit 0, 12 awareness mismatch, 16 not launched; suite failures=15 with DWM on. [Runtime evidence](reports/2026-12-09-m3-win7-dpi-runtime.md). Media manifest/guest hashes pending; full disk hashing NOT RUN. [Runtime plan](research/graphics/win7-dpi-runtime-plan.md). The separate M3.2-A native reference result at `1cbbf91` is 80/80 return values PASS, 64 successful calls preserved LastError and 16 invalid HWND cases returned 0/error 87; no branch merge.

M3.2-B / Windows 7 DPI internals — existing January 2020 User32/Win32k binaries show that both point converters reach target-window transform and geometry state. No direct supported foreign HWND awareness query was established. The owned x86 and AMD64 diagnostic builds repeat byte-for-byte, and all direct named imports are present in the corresponding Win7 catalogs. Foreign-window and invalid-handle runtime observed in the follow-up; restricted handle query denial observed, elevated-owner test NOT RUN. GRAPHICS-LAB and REFERENCE remain reserved for the maintainer. [Research and manual test commands](research/graphics/win7-dpi-internals.md)

M3.2-A / native DPI query reference — separate branch; authored reference fixture, four-caller suite and deterministic build helper (no disk dependency). Compare GetDpiForSystem and GetDpiForWindow return values and observed LastError at 96/144 DPI, own/child/invalid HWND and live same/other architecture peers. Native reference build and execution accepted on its separate branch at `1cbbf91` (80/80); no w76dpi implementation yet. [Reference plan](research/graphics/dpi-query-reference-plan.md)

M3.1 graphics-profile pivot — maintainer screenshots confirm Standard VGA without Direct3D and disabled unchecked XP-style scaling checkbox. Move graphical experiments to a separate desktop VirtualBox GRAPHICS-LAB cloned from the reviewed updated image; preserve QEMU controls and REFERENCE. Desktop VirtualBox 7.2.22r175245 boot and WDDM 1.0 / 4K60 display PASS at visual/diagnostic scope; Aero transparency visible, Direct3D reported enabled. Driver provenance and transfer hash receipts not supplied; DWM API enabled=1 and 96/144 DPI matrix PASS (8/8) on GRAPHICS-LAB. [DPI evidence](reports/2026-12-09-m3-graphics-dpi-baseline.md). [First graphics boot](reports/2026-12-09-graphics-lab-first-boot.md). [Graphics laboratory plan](research/graphics/graphics-lab-plan.md)

Maintainer decision (2026-12-09): routine experiments no longer rehash five large QCOW2 files before/after each run. Keep structural checks, immutable backing discipline, child metadata checks, media hashes and free-space checks. Full parent SHA-256 audits at evidence gates or on integrity concerns. New tools/run-dpi-baseline-fast.sh preserves the original runner and existing media manifest; fast-mode initial LAB verification observed; full disk SHA-256 NOT RUN. [Policy](docs/lab-workflow.md#disk-verification-policy-maintainer-decision-2026-12-09)

M3.1 / stock DPI characterization — maintainer directed a transition to graphics while retaining M2.10-B STAGING/PE review as outstanding work on its topic branch. New x86/AMD64 DPI measurement fixture, media/VM helper and [research plan](research/graphics/dpi-baseline-plan.md) authored. Compare 96/144 DPI, unaware/system-aware processes, GDI and display metrics, coordinate round trips, window geometry, DWM and modern exports on independent offline updated children. Build and initial LAB runtime observed. At 144 DPI system-aware x86/AMD64 pass; default processes report aware=1, suite aggregate=1. The separate Aero-enabled GRAPHICS-LAB passes both scales and all eight cases; earlier VGA failure retained. QEMU STAGING and independent graphics repeat NOT RUN. [Initial observation](reports/2026-12-09-m3-dpi-baseline-initial.md). No modern DPI API implementation or Aero claim yet.

M2.10-B / native extension controls — new native AMD64 Toolhelp supervisor, isolated Python extension tests and offline media/run helpers authored on the existing topic branch. Reuse M2.9 loader fixtures from the exact pinned ISO, four verified original CPython archives, parity v1 providers and unchanged legacy controls. Independent observation uses readiness/release files and bounded child waits, not ctypes or provider injection. Repeat build and LAB PASS (22/22 child launches; native extensions, secure loader, legacy, independent module paths and protected hashes). Full PE report inspection and STAGING remain pending. M2.10-A results remain accepted. [Native controls report](reports/2026-12-09-m2-cpython-native-controls.md)

M2.10-A / manual original M2.8 replay — independent UPDATED-LAB and UPDATED-STAGING PASS on both architectures, with byte-identical serial logs: expected negative loader failures, positive version and original workload exit 0, ctypes-based actual provider path, Unicode roundtrip and subprocess, legacy before/after, all five protected hashes and ISO integrity. Original M2.8 failure did not recur. Expanded M2.10-B LAB PASS; STAGING pending. [Replay report](reports/2026-12-09-m2-updated-cpython-replay.md)

M2.9 / updated baseline — all nine MSUs and three original REFERENCE files match the recorded pins. Independent offline UPDATED-LAB and UPDATED-STAGING both verified all seven January 2020 profile packages Installed after seven reboots. Both architectures passed the legacy controls and secure-loader probes, and resolved UCRT without the standalone KB2999226. The two export catalogs and all four CPython static scans matched across overlays. CPython 3.11.9 still has three unresolved static PathCch imports per architecture. The frozen M0 and both original UCRT parents match their accepted hashes. [Servicing report](reports/2026-12-09-m2-updated-baseline.md) · [Authenticity review](reports/2026-12-09-updated-baseline-authenticity-review.md)

M2.8 / CPython 3.11.9 app-local runtime — pinned archives, unchanged application files and architecture-matched parity DLLs verified. In offline UCRT LAB, both negative controls exited with loader status `0xc0000135`. The AMD64 positive printed `Python 3.11.9` and exited 0. The AMD64 workload failed during `_ctypes` import with “The parameter is incorrect.” The suite stopped at that failure. Provider path verification is BLOCKED. The x86 positive and independent STAGING run are NOT RUN. The baseline and both UCRT parent hashes passed post-run verification. [M2.8 report](reports/2026-12-08-m2-cpython311-runtime.md)

M2.7 / integration — parity v1 merged from `26be689` into `m2/cpython-integration`. Collector scratch mocks, repeat builds and REFERENCE hashes passed. Both stock-based LAB and STAGING overlays passed 95/95 assertions per architecture. The owned static fixture failed on stock and passed using an exact-name app-local provider. Unchanged CPython 3.8.10 passed the owned workload on x86 and AMD64 in independent serviced children. CPython 3.11.9 execution was deferred to M2.8. [Integration report](reports/2026-12-08-m2-cpython-integration.md)

M2.6 / UCRT prerequisite — KB2999226 authenticity evidence and pins validated. The update installed on independent offline LAB and STAGING overlays, reached Installed state after reboot, and passed both probe architectures and stock regression controls. Updated export catalogs and all four CPython static reports matched across overlays. The recorded UCRT gaps transitioned to physical export candidates. Three PathCch imports remain unresolved in CPython 3.11.9 on both architectures. [Phase C report](reports/2026-12-08-m2-ucrt-servicing.md)

M2.5-D / native PathCch differential — original corpus executed on REFERENCE, 76/95 exact observations per architecture, 18 differing observations and one native access violation. Parity v1 repeat builds and REFERENCE assertion runs passed (190/190); 88/95 exact observations per architecture, all twelve intended corrections confirmed. The subsequent M2.7 run verified the revised Windows 7 corpus and an additional owned flag-1 fixture. [Parity v1 evidence](reports/2026-12-08-pathcch-parity-v1.md). See [differential report](reports/2026-12-08-pathcch-native-differential.md).

M2.5 / PathCchCombineEx — the app-local w76path prototype exports all three observed CPython PathCch names. CombineEx passed 52 cases and the original queries passed all 43 regression cases per architecture on both offline LAB and STAGING. Repeat binaries and guest transcripts matched. Native comparison remains blocked pending an authorized reference. [M2.5 report](reports/2026-12-08-m2-pathcch-combine.md)

M2.4 / PathCch query prototype — both x64 and WOW64 x86 owned fixtures passed 43/43 cases on separate offline LAB and STAGING overlays. The two DLL exports are available through explicit app-local loading. Builds and serial logs matched their repeats. Native parity on ambiguous inputs remains unverified. The read-only scanner now distinguishes physical API-set DLLs from schema candidates. [M2.4 report](reports/2026-12-08-m2-pathcch.md)

M2.3 / Dependency inventory — PASS for read-only stock export catalogs, official CPython archive verification at the recorded level, deterministic reports and owned controls. The frozen Windows 7 image lacks a usable UCRT contract mapping for both releases. CPython 3.11.9 adds three unresolved PathCch imports in `python311.dll` on x86 and AMD64. [M2.3 report](reports/2026-12-08-m2-dependency-inventory.md)

M2.2 / Multi-import fixtures — T0 and Windows 7 SP1 execution PASS. Only the Kernel32 import name was redirected in the CRT-linked x86 and x64 fixtures. The 13 required forwarders resolved on separate LAB and STAGING overlays. The original images returned loader status `0xc0000139`, the redirected images returned the expected machine pairs, and the untouched legacy controls passed before and after each run. [M2.2 report](reports/2026-12-08-m2-multi-import.md)

M2 / Win32 extensions — fixture-only static import redirection PASS on Windows 7 SP1 x64 in independent LAB and STAGING overlays. Both original fixtures returned loader status `0xc0000139`. Both app-local redirected fixtures checked the expected IsWow64Process2 values and exited 0 on each overlay. Repeated binaries matched byte-for-byte, and post-run baseline and original fixture hashes passed. [M2 report](reports/2026-12-08-m2-import-redirection.md)

Owned w76base IsWow64Process2 prototype: T1 LAB selected behavior PASS (18/18, native x64 and WOW64 x86). Independent staging repeat PASS (18/18); serial logs identical and post-run base hash matches M0. [Runtime report](reports/2026-12-08-w76base-runtime.md)

M1 / Compatibility Baseline — source inventory complete; first owned API probe built reproducibly; stock dynamic lookup cases PASS (8/8 per overlay). PE review, post-run base verification and independent staging repeat PASS. [First lab report](reports/2026-12-08-m1-stock-api-probe.md)

The first external reference candidate is `i486/VxKex` `Version1.2.3.2383` at `c8cc15d1ca1c4bbe64b67395a56f383ddda59b5d`. Adoption and redistribution remain blocked on rights and build provenance. NEXT is the main comparator. [Source inventory](research/compatibility/README.md) · [Application matrix and API capability probe plan](research/compatibility/test-plan.md)

M0 / Project Foundation — COMPLETE for the recorded offline QEMU/KVM baseline.

The pinned Nix environment, both PE builds and the QEMU/KVM preflight passed. The maintainer-supplied Windows 7 Ultimate SP1 x64 media installed offline on QEMU 11.1.2 with SeaBIOS, i440FX and IDE. The clean baseline is frozen. The x64 and x86 probes both exited 0 from independent lab and staging overlays and reported the expected native AMD64 and WOW64 status. Both runs measured 96 × 96 desktop logical DPI. [Build and preflight](reports/2026-12-08-m0-toolchain-preflight.md) · [Baseline and runtime evidence](reports/2026-12-08-m0-offline-baseline.md)

## Agreed direction

- Windows 7 SP1 x64 as the initial target; preserve original desktop and legacy software behavior.
- Linux/NixOS development host, QEMU/KVM laboratory, then maintainer-approved physical testing.
- GitHub as shared project memory across ChatGPT and Codex.
- User-mode extensions first; system-level changes only when justified.
- English durable documentation. No distribution of proprietary Windows files.

## Next action

Run the verified M3.2-C data ISO manually in offline GRAPHICS-LAB at 96 and 144 DPI. Capture both suite logs and guest file hashes. Compare live GDI and physical mode diagnostics across caller awareness, and review each visible foreign 144-DPI result before expanding scope. Record the setup failure if the reported 96-DPI awareness discrepancy recurs. Keep original guests and previous evidence on their existing branches. [Run commands and expected results](reports/2026-12-09-m3-w76dpi-prototype.md#manual-graphics-lab-execution)

M3.2-A native reference evidence accepted on separate branch at 1cbbf91; no repeat needed unless a new case is required. Preserve powered-off GRAPHICS-LAB WDDM snapshot. Record media/driver/transfer provenance receipts before M3.1 milestone acceptance. Preserve earlier VGA results; causal isolation and independent repeat pending. Keep the M2.10-B independent repeat and PE review explicitly pending until evidence is supplied. No main merge.

M2.9 report reviewed and accepted for the documented scope. Adopt the January 2020 profile as the primary research baseline, preserving M0 and UCRT-only controls. M2.10-A accepted at recorded scope on both updated children; original M2.8 workload now passes with identical transcripts. M2.10-B LAB accepted at recorded scope. Repeat unchanged controls ISO on independent STAGING child with tools/run-cpython-native-controls.sh; verify and compare logs, then inspect PE report before closure. Use the same offline profile, new children, and original protected parent pins. Review both reports before closing M2.10. Preserve all prior evidence. No repeat cold extracts; about 26 GiB remained after M2.9. [Runtime plan](research/compatibility/updated-cpython-runtime-plan.md) · [Servicing report](reports/2026-12-09-m2-updated-baseline.md)

M2.8 LAB evidence reviewed. Leading unverified hypothesis: missing secure LoadLibraryExW search-flag support (KB2533623 or superseding update). Both pinned CPython versions use 0x1100; M2.7 did not explicitly exercise a .pyd import. On maintainer authorization, run diagnostic-only native loader/extension controls and external module enumeration on a fresh offline child, preserving failed LAB and all parents. No additional servicing authorized. [Loader review](research/compatibility/cpython311-loader-review.md). [M2.8 report](reports/2026-12-08-m2-cpython311-runtime.md)

In parallel, review the per-file rights, provenance and build-prerequisite manifest for the exact i486 pin. External source-build evaluation and any VxKex installation remain gated on rights, provenance and lawful pinned build prerequisites. The owned probe has no dependency on VxKex. [Source inventory](research/compatibility/README.md) · [Test plan](research/compatibility/test-plan.md)

The Modern Hardware and Installation Compatibility track is recorded for future work. Use separate media copies and guest disks, and record independent results for the installation environment and installed OS. [Installation research track](research/installation/README.md)

## Blockers / open decisions

- The test evidence applies to Ultimate SP1 x64 build `6.1.7601` with the media package set (KB2534111 and KB976902 reported). DWM composition was off on the standard VGA control. Aero and modern hardware profiles remain unverified.
- The workspace sandbox blocks the host Nix daemon and `/dev/kvm`. Scoped host-context execution passed for package realization and VM runs.
- The Windows76 project license, the VxKex-family project-wide grants and per-component rights remain unresolved. Candidate release-to-build identity and the lawful pinned SDK/toolchain need independent verification. Full MinGW cross-build feasibility remains untested.
- Physical test hardware has not been validated.

## Test status

M3.2-C T0 host arithmetic, repeat artifacts, PE checks and ISO integrity PASS. T1 prototype runtime and native replay NOT RUN.

M3.2-B public-symbol-assisted static inspection, deterministic diagnostic builds and named import presence PASS. New Windows 7 runtime comparisons and full disk hash audit NOT RUN.

M2.9 provenance and input hashes, reproducible owned builds, independent LAB and STAGING servicing, legacy and secure-loader controls, UCRT availability, paired catalogs and four static scans, and preserved-disk integrity PASS. The initial DLL repeat and several host command sessions failed. The corrected builds and independent output checks passed. CPython execution, standalone KB2999226 in this profile and optional KB4539601 servicing NOT RUN.

M2.8 archive and PE validation, exact package copies, both LAB negative controls, AMD64 positive version, both pre-run legacy controls, and post-run media and disk integrity PASS. AMD64 workload FAIL. Already-loaded provider path BLOCKED. Remaining workload assertions, x86 positive, post-run legacy controls and STAGING NOT RUN.

M2.7 mock collector lifecycle, parity binaries/REFERENCE comparison, Win7 parity runtime, owned static stock-negative and app-local controls, and CPython 3.8.10 runtime PASS for the authorized scope. Original baseline and UCRT parent hashes are preserved. No fallback rewriter needed. CPython 3.11.9 execution/modification was outside M2.7.

M2.6 original receipt and package validation PASS. Independent LAB and STAGING servicing, reboot, exact Installed state, native and WOW64 resolution and legacy probes, frozen base and artifact integrity, and cold export comparison PASS. All four CPython static dependency scans repeated identically on both overlays. CPython execution, modification, and PathCch binding NOT RUN.

M2.5 deterministic x86/x64 builds and exact PE imports/exports PASS. T1 LAB and STAGING native x64 and WOW64 x86 PASS, 95/95 per architecture per overlay, with identical logs and post-run baseline integrity PASS. Native comparison BLOCKED by reference availability. UCRT servicing, CPython execution, hardware, and cross-host and ISO repeat builds NOT RUN.

M2.4 T0 deterministic binaries, PE validation and physical API-set scanner tests PASS. T1 PathCch LAB and STAGING x64 and WOW64 x86 PASS, 43/43 per architecture per overlay, with identical logs and post-run baseline hash PASS. Differential comparison BLOCKED by reference availability. UCRT installation approved conditionally on 2026-12-08; required package verification remains pending. Package servicing, third-party execution and hardware NOT RUN.

M2.3 T0 archive acquisition and integrity at the documented verification level, native and WOW64 stock export inventory, scanner controls and negative tests, deterministic JSON/CSV and summary, and frozen base integrity PASS. CPython execution, dynamic resolution and detached signature verification NOT RUN. The initial Nix package realization and incomplete extraction failed and were recovered before accepting results.

M2.2 deterministic build, complete proxy coverage, unrelated descriptor preservation, and tracked negative tests PASS. T1 stock loader rejection, redirected API results, untouched legacy controls, original hashes and base integrity PASS on LAB and STAGING for native x64 and WOW64 x86. General application integration, ISO repeat identity, cross-host repeat identity, and hardware testing NOT RUN.

M2 T0 deterministic binaries, PE import/export validation and malformed/unsupported input rejection PASS. T1 LAB and STAGING native x64 and WOW64 x86 stock loader control and redirected execution PASS. Initial QMP stdio launch FAIL before boot, recovered with Unix QMP. Baseline, original fixture and transfer ISO integrity PASS. General application integration, broader regression coverage and hardware NOT RUN.

M0 T0 static/build PASS for both probes. M0 T1 stock component PASS for native x64 and WOW64, including a staging repeat.

M1 source inventory complete. Owned probe source, stock runner, build helper and guarded VM launch helper committed; T0 build and repeat comparison PASS, static PE report review PASS. T1 stock dynamic lookup PASS (8/8 per overlay, including expected absence); staging repeat and base hash verification PASS. Stock modern API invocation NOT RUN (exports absent). Owned w76base prototype explicit invocation T1 LAB and STAGING PASS for selected cases (18/18 per overlay). Candidate T0 build, T1 candidate execution, T2 application integration, T3 compatibility-layer regression and T4 bare metal NOT RUN. The frozen M0 baseline SHA-256 matched the M0 report. No VxKex install or upstream binary execution occurred.

## Handoff

M3.2-C topic branch `m3/w76dpi-prototype` starts at `9fcf1a5`. Local ISO, compiler logs, PE reports and manifest are under ignored `build/m3/w76dpi/` relative to the topic checkout. Guest operation is the next manual evidence gate. [Prototype report](reports/2026-12-09-m3-w76dpi-prototype.md)

M3.2-B starts at `45003e0` on `m3/win7-dpi-internals`. Local probe artifacts and manifests are under `build/m3/win7-dpi-internals/`. The supporting public symbols and static analyst output remain local under `build/m3/win7-dpi-static/`. The next milestone evidence is the manually operated Win7 matrix. No compatibility DLL was implemented.

M2.9 starts at `67ac026` on `m2/updated-baseline`. Verified inputs, original REFERENCE files, stage logs and cold evidence are local under `build/m2/updated-baseline/`. The independent overlays are based directly on frozen M0. The original UCRT parents remain separate and match their accepted hashes. Both guests shut down normally. Temporary partition images were removed, and the updated profile is held for maintainer review.

M2.8 branch `m2/cpython311-runtime` starts at `e05a9b7` and LAB used `a163faf`. Local evidence is under `build/m2/cpython311/`. The failed run's child is `lab/local/win7-m2-cpython311-lab.qcow2`. No new approval is pending for the documented work. Further VM execution is paused for maintainer review of the observed failure.

M2.7 starts at `9705586`; merge `d76e113` incorporates the exact `26be689` parity input and `94e7274` records the fixture and media preparation. Local evidence is under `build/m2/{pathcch-parity,pathcch-contract,cpython38}/`, with no new RAW/NTFS scratch. Main was not merged.

M2.6 branch `m2/ucrt-prerequisite` continues from `8939e68` for Phase C. The original verification files remain local in `build/m2/ucrt-prerequisite/verification/`. The servicing script changes are in `487b15e`; raw serial, QMP, cold extracts and dependency outputs are in `build/m2/ucrt/{lab,staging}/`. Both approved offline overlays remain available for evidence. The frozen base, PathCch implementation and allowlisted PE rewriter were preserved.

M2.5 topic branch `m2/pathcch-combine` starts at `89e7da1e994fa55d7c3605e8c4c7a9bad5f5b522`. Both accepted guest runs used `80a73f5`. Local outputs are under `build/m2/pathcch-combine/` and the initial failed compile directory is `build/m2/pathcch-combine-initial/`. The M2.4 artifacts, existing query source and allowlisted PE rewriter were preserved.

M2.4 topic branch `m2/pathcch-prototype` starts at `7027e30bafa21df3ebd92f5195aaa92c7dfe1105`. Both accepted guest runs used `9de2b60`. PathCch artifacts and execution evidence remain local in `build/m2/pathcch/`. The rescans are under `build/m2/dependency-inventory/pathcch-review/`. The M2.3 catalogs and reports, frozen base and allowlisted PE rewriter were preserved.

M2.3 topic branch `m2/dependency-inventory` starts at `a776a9c88893d4c3c146fe492eed9d8d678e6944`. The PE rewriter and its pins are unchanged. Raw catalogs, application reports, downloaded ZIPs and the cold disposable overlay are local under `build/m2/dependency-inventory/`. Build and acquisition commands are in the report. An experimental merge and a prerequisite update overlay require maintainer review.

M2.2 topic branch `m2/multi-import-poc` starts at `3ee1897b2e9a7282cddb6acc8cc5e4fc624284de`. The two accepted VM runs used implementation `2fbc8a8`. Artifacts and evidence are local under `build/m2/multi-import/`. The initial pin-candidate build is retained under `build/m2/multi-import-initial/`. The M2.1 fixture sources and hashes remain in place. No technical blocker remains for this fixture. An experimental merge requires maintainer approval.

M2 topic branch `m2/import-redirection-poc` starts at `4914e342d37ef83789dc07b13439d12bff2c06cd`. The payload implementation is `359e5a4` and both accepted VM runs used the Unix QMP runner at `075bcd9`. Local artifacts and accepted run logs are in `build/m2/import-redirection/`. The discarded launch attempts are preserved with the suffix `-stdio-attempt`. The branch needs maintainer review before any experimental merge.

Prototype branch `m1/w76base-prototype` descends from the verified stock probe checkpoint `2403a33d63b5e31759e036239f7645ed2f0cb969`. Authored remotely; the first local build attempt on ThinkPad failed repeat comparison; the linker fix resolved the mismatch and all four repeat comparisons passed. Filtered PE review passed; full symbol/relocation review pending. First Windows execution and independent repeat PASS for selected cases; raw local metadata pending. The host differs from the original Ryzen 5 3600 baseline under CPU passthrough. The stock and prototype overlays and output directories are separate. No merge to main was performed.

M1 started at `fe7f42b`; source inventory checkpoint `817173203c1dee12c836586f4ad271a2fb41d8df` is published on `m1/vxkex-inventory`. Follow-up branch `m1/api-probe` contains the first independent probe and helpers, published via GitHub. The maintainer can execute local VM steps manually while Codex is unavailable. The maintainer built and executed the new probe manually and supplied the lab transcript. The remote agent reviewed the supplied PE reports and lab/staging transcripts, not the actual VM or binary files. The M0 lock, probe, inventory script and execution evidence remain in its history. The base, overlays and ISOs are ignored under `lab/local/`. Raw logs and binaries are ignored under `build/m0/`. Merging the experimental branch and any later hardware or bootloader/kernel experiments remain subject to maintainer approval. [Host inventory](reports/2026-12-08-m0-host-inventory.md) · [Offline baseline](reports/2026-12-08-m0-offline-baseline.md)
