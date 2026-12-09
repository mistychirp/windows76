# Laboratory workflow

## Host and guests

Initial host: Linux/NixOS, QEMU/KVM, preferably libvirt. Verify availability and permissions before proposing host configuration changes. Do not assume access to the host from a remote agent.

Suggested guest: 4 vCPU, 8 GiB RAM, 80 GiB virtual disk, Windows 7 SP1 x64. These are starting parameters, not a validated configuration. Record the guest edition, image SHA-256, exact OS build, installed KBs, firmware/chipset/display/storage devices and driver versions.

- WIN7-BASELINE: clean, legally obtained and updated guest. Shut down before freezing the base image; keep it immutable.
- WIN7-LAB: disposable writable overlay or clone for experiments.
- WIN7-STAGING: independent clean overlay used to reproduce a candidate deployment.

Never modify a backing image while dependent overlays exist. Use consistent image/snapshot chains and record snapshot IDs and parent image hashes. Back up before risky changes. Keep networking off by default; use isolated host-only transfer when needed, with no route to the public internet unless explicitly approved. Avoid shared host folders containing secrets. Use known, verified drivers/tools and narrowly scoped temporary downloads if necessary.

## Disk verification policy (maintainer decision, 2026-12-09)

Routine runs on previously validated parents use fast structural verification. Check existence, M0 write protection, expected backing chain and disk format, virtual size, available host storage, and fresh exclusive child/output paths. Never boot or modify an accepted parent. Keep the guest offline and transfer media read-only. Check QEMU exit, child QCOW2 metadata and post-run chain after shutdown. Continue hashing owned binaries, small transfer media and manifests. Do not repeatedly hash unrelated disk images.

The accepted parent SHA-256 values remain pinned. Routine reports must distinguish FAST structural PASS from full disk SHA-256 NOT RUN. Structural checks do not prove byte-for-byte identity or absence of silent data corruption. Perform full relevant-parent audits when freezing or adopting a baseline, at milestone acceptance gates, before physical deployment, after an unexpected shutdown, suspected corruption or external image change, or on maintainer request. Hash only relevant protected disks unless the audit covers all historical parents. Never use repair mode on accepted parent disks.

Existing scripts and historical manifests remain unchanged where necessary to preserve their evidence. New runners should use the fast policy; M3.1 provides tools/run-dpi-baseline-fast.sh with an explicit audit action for the five original pinned disks. Do not rebuild existing valid media simply to switch verification policy.

## Development cycle

1. State hypothesis, scope, expected behavior, test criteria and rollback.
2. Record baseline behavior on a pristine guest.
3. Build from pinned source and toolchain. Record commit, commands, binary SHA-256 and architecture.
4. Apply to a disposable lab snapshot. Run focused tests; capture exact observations.
5. Check stock application behavior and failure paths. Revert and confirm the baseline remains intact.
6. Reproduce in staging from scratch, without relying on undocumented lab state.
7. Update research notes, report and STATUS.md. Request maintainer review before merge or escalation.

## Verification levels

| Level | Evidence |
|---|---|
| T0 | Static/ABI/import analysis and actual build output. |
| T1 | Focused component execution on a real Windows 7 guest; compare expected return values, errors and side effects. |
| T2 | Integration execution with representative versioned applications. |
| T3 | Regression checks against the stock baseline, including install/uninstall and rollback. |
| T4 | Maintainer-approved physical machine test with recoverable installation and report. |

Use PASS, FAIL, BLOCKED or NOT RUN per test. Record failures; do not infer guest results from host builds, Wine or static analysis. Test both x64 and WOW64 when relevant.

## First smoke test

Before installing a compatibility layer, record OS build, installed updates, architecture, process and display DPI, graphics adapter/driver, and the result of a small Win32 application build and execution. Compare a clean stock run with the same test under a selected compatibility layer later. Exact commands and the probe are M0 deliverables.

## Physical hardware gate

Only proceed after relevant T0–T3 checks and rollback validation, with explicit maintainer approval. Prefer a separate physical disk, verified backups and recovery media; disconnect unrelated disks if practical. Do not assume that a guest result proves GPU, USB, NVMe, ACPI or HiDPI behavior on hardware. Record driver provenance and exact machine configuration. No sensitive accounts or data. Start with non-destructive checks, boot/shutdown, basic display, input and storage before workload-specific tests.

## Reports

Use [the report template](../reports/TEMPLATE.md). Keep large logs, proprietary binaries, private dumps and screenshots with personal information out of Git. Include sanitized excerpts or hashes where useful.
