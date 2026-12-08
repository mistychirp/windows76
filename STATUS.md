# Project status

Last updated: 2026-12-08

## Current checkpoint

M1 / Compatibility Baseline — source inventory complete; first owned API probe built reproducibly; stock lab dynamic lookup cases PASS (8/8). PE review, post-run base verification and staging repeat pending. [First lab report](reports/2026-12-08-m1-stock-api-probe.md)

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

Review the maintainer's local `build/m1/api/pe-{x86,x64}.txt` and lab run metadata, confirm the post-run frozen M0 base hash and overlay integrity, then repeat with `nix develop --offline .#default --command bash tools/run-m1-stock.sh staging`. Use the same probe artifacts. Compare case results and capture evidence. [Probe scope and instructions](research/compatibility/probe-v0.1.md) · [First lab report](reports/2026-12-08-m1-stock-api-probe.md)

In parallel, review the per-file rights, provenance and build-prerequisite manifest for the exact i486 pin. External source-build evaluation and any VxKex installation remain gated on rights, provenance and lawful pinned build prerequisites. The owned probe has no dependency on VxKex. [Source inventory](research/compatibility/README.md) · [Test plan](research/compatibility/test-plan.md)

The Modern Hardware and Installation Compatibility track is recorded for future work. Use separate media copies and guest disks, and record independent results for the installation environment and installed OS. [Installation research track](research/installation/README.md)

## Blockers / open decisions

- The test evidence applies to Ultimate SP1 x64 build `6.1.7601` with the media package set (KB2534111 and KB976902 reported). DWM composition was off on the standard VGA control. Aero and modern hardware profiles remain unverified.
- The workspace sandbox blocks the host Nix daemon and `/dev/kvm`. Scoped host-context execution passed for package realization and VM runs.
- The Windows76 project license, the VxKex-family project-wide grants and per-component rights remain unresolved. Candidate release-to-build identity and the lawful pinned SDK/toolchain need independent verification. Full MinGW cross-build feasibility remains untested.
- Physical test hardware has not been validated.

## Test status

M0 T0 static/build PASS for both probes. M0 T1 stock component PASS for native x64 and WOW64, including a staging repeat.

M1 source inventory complete. Owned probe source, stock runner, build helper and guarded VM launch helper committed; T0 build and repeat comparison PASS, static PE report review pending. T1 stock lab dynamic lookup PASS (8/8, including expected absence); independent staging repeat pending. Modern API invocation NOT RUN. Candidate T0 build, T1 candidate execution, T2 application integration, T3 compatibility-layer regression and T4 bare metal NOT RUN. The frozen M0 baseline SHA-256 matched the M0 report. No VxKex install or upstream binary execution occurred.

## Handoff

M1 started at `fe7f42b`; source inventory checkpoint `817173203c1dee12c836586f4ad271a2fb41d8df` is published on `m1/vxkex-inventory`. Follow-up branch `m1/api-probe` contains the first independent probe and helpers, published via GitHub. The maintainer can execute local VM steps manually while Codex is unavailable. The maintainer built and executed the new probe manually and supplied the lab transcript. The remote agent reviewed the transcript, not the actual VM or raw PE files. The M0 lock, probe, inventory script and execution evidence remain in its history. The base, overlays and ISOs are ignored under `lab/local/`. Raw logs and binaries are ignored under `build/m0/`. Merging the experimental branch and any later hardware or bootloader/kernel experiments remain subject to maintainer approval. [Host inventory](reports/2026-12-08-m0-host-inventory.md) · [Offline baseline](reports/2026-12-08-m0-offline-baseline.md)
