# Project status

Last updated: 2026-12-08

## Current checkpoint

M0 / Project Foundation — IN PROGRESS.

The pinned Nix shells realized successfully. GCC 16.2.0 with mingw-w64 14.0.0 and MSVCRT produced byte-identical repeat builds of the x86 and x64 Win32 probe. Both PE images have OS and console subsystem versions 6.1 and direct imports from GDI32, Kernel32, User32 and MSVCRT. QEMU 11.1.2 passed the diskless, network-free KVM preflight on `pc-i440fx-11.1`. Windows 7 runtime compatibility is pending. [Build and preflight report](reports/2026-12-08-m0-toolchain-preflight.md)

## Agreed direction

- Windows 7 SP1 x64 as the initial target; preserve original desktop and legacy software behavior.
- Linux/NixOS development host, QEMU/KVM laboratory, then maintainer-approved physical testing.
- GitHub as shared project memory across ChatGPT and Codex.
- User-mode extensions first; system-level changes only when justified.
- English durable documentation. No distribution of proprietary Windows files.

## Next action

With maintainer approval for guest provisioning, install the offline Windows 7 SP1 x64 baseline on the validated QEMU/KVM configuration. Pass when the guest edition, exact build and update set are recorded, both probes exit successfully with the expected architecture and WOW64 status, and a fresh staging overlay reproduces the results with the base hash intact. [Baseline and smoke-test procedure](research/m0-development-lab.md)

1. Have the maintainer supply legally obtained Windows 7 SP1 x64 media locally and select the edition and offline update baseline.
2. Record the hashes, guest inventory and VM settings. Shut down and freeze the clean baseline, then create independent lab and staging overlays.
3. Use a read-only probe ISO to run both executables from the stock desktop. Capture output and exit codes, repeat from staging and verify the base hash.

Once M0 passes, inventory VxKex variants, source revisions, licensing and build requirements before selecting an M1 candidate.

## Blockers / open decisions

- Windows media, edition and update baseline are pending. Guest loader, CRT and graphics behavior require Windows 7 execution.
- The workspace sandbox blocks the host Nix daemon and `/dev/kvm`. Scoped host-context execution passed for package realization and the KVM preflight.
- Original project license and third-party dependency licenses need maintainer review.
- Physical test hardware has not been validated.

## Test status

T0 static/build PASS for both probes. T1 component, T2 integration, T3 regression and T4 bare metal NOT RUN.

## Handoff

The lock, probe source and evidence are on the local `m0/pinned-toolchain-preflight` branch, based on `3c63572`. Generated executables and raw output are ignored under `build/m0/`. Guest provisioning and merging the experimental branch are pending maintainer approval. [Original host inventory](reports/2026-12-08-m0-host-inventory.md)
