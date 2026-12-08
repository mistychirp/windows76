# Project status

Last updated: 2026-12-08

## Current checkpoint

M0 / Project Foundation — COMPLETE for the recorded offline QEMU/KVM baseline.

The pinned Nix environment, both PE builds and the QEMU/KVM preflight passed. The maintainer-supplied Windows 7 Ultimate SP1 x64 media installed offline on QEMU 11.1.2 with SeaBIOS, i440FX and IDE. The clean baseline is frozen. The x64 and x86 probes both exited 0 from independent lab and staging overlays and reported the expected native AMD64 and WOW64 status. Both runs measured 96 × 96 desktop logical DPI. [Build and preflight](reports/2026-12-08-m0-toolchain-preflight.md) · [Baseline and runtime evidence](reports/2026-12-08-m0-offline-baseline.md)

## Agreed direction

- Windows 7 SP1 x64 as the initial target; preserve original desktop and legacy software behavior.
- Linux/NixOS development host, QEMU/KVM laboratory, then maintainer-approved physical testing.
- GitHub as shared project memory across ChatGPT and Codex.
- User-mode extensions first; system-level changes only when justified.
- English durable documentation. No distribution of proprietary Windows files.

## Next action

Start the M1 source and license inventory for VxKex variants. Record each upstream source, revision, license and build prerequisites. Propose a pinned candidate and a versioned stock-versus-extended test matrix before installing a compatibility layer on a fresh lab overlay. [Roadmap](ROADMAP.md)

The Modern Hardware and Installation Compatibility track is recorded for future work. Use separate media copies and guest disks, and record independent results for the installation environment and installed OS. [Installation research track](research/installation/README.md)

## Blockers / open decisions

- The test evidence applies to Ultimate SP1 x64 build `6.1.7601` with the media package set (KB2534111 and KB976902 reported). DWM composition was off on the standard VGA control. Aero and modern hardware profiles remain unverified.
- The workspace sandbox blocks the host Nix daemon and `/dev/kvm`. Scoped host-context execution passed for package realization and VM runs.
- Original project license and third-party dependency licenses need maintainer review.
- Physical test hardware has not been validated.

## Test status

T0 static/build PASS for both probes. T1 stock component PASS for native x64 and WOW64, including a staging repeat. T2 application integration, T3 compatibility-layer regression and T4 bare metal NOT RUN.

## Handoff

The lock, probe, inventory script and execution evidence are on the local `m0/pinned-toolchain-preflight` branch. The base, overlays and ISOs are ignored under `lab/local/`. Raw logs and binaries are ignored under `build/m0/`. Merging the experimental branch and any later hardware or bootloader/kernel experiments remain subject to maintainer approval. [Host inventory](reports/2026-12-08-m0-host-inventory.md) · [Offline baseline](reports/2026-12-08-m0-offline-baseline.md)
