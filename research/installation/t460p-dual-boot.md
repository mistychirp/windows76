# T460p — proposed Windows76/NixOS UEFI dual boot

M4.2-B, 2026-12-10. **Design only, no disk or firmware operations authorized.** This supersedes M4.2-A's dedicated-spare-disk proposal for this machine: the maintainer requests an existing internal partition, not replacement of NixOS or external Windows. [Driver evidence](../../reports/2026-12-10-m4-t460p-driver-admission.md) · [Policy](../../docs/lab-workflow.md)

## Confirmed facts and protection boundaries

Maintainer-supplied facts in the current handoff; not independently measured by the agent:

| Internal SATA SSD, GPT, 238.5 GiB | Role | Required treatment |
|---|---|---|
| `sda1`, 117.3 GiB NTFS, Microsoft Basic Data | Intended Win7/Windows76 target, described earlier as 120 GB; maintainer reports no important contents | Only candidate writable OS partition; **not yet authorization to format/erase**. Reidentify by physical disk, GPT partition identity, start/end and size at deployment, not Linux name or Setup partition number alone. |
| `sda2`, 735 MiB Windows Recovery | Existing recovery partition, bootability unknown | Preserve contents, type and boundaries. Do not assume it is working recovery media. |
| `sda3`, 1 GiB ESP, mounted `/boot`, 889 MiB available | Shared EFI boot files | Preserve filesystem, NixOS/systemd-boot files and existing unrelated entries; never format. Approved Windows boot files may require limited new/changed content, reviewed separately. |
| `sda4`, 119 GiB Btrfs | Existing NixOS | Preserve all contents, subvolumes and boundaries. No shrink or conversion. |
| `sda5`, 16 MiB Microsoft Reserved | Existing MSR | Preserve type, contents and boundaries; do not recreate or resize. |

Firmware UEFI 2.40 x64, Secure Boot already disabled, bootloader systemd-boot 262. No firmware change requested or needed by this design. CSM availability/current legacy-video services remain unknown; UEFI version alone does not prove Windows 7 boot compatibility. Internal controller currently SATA AHCI; do not change its mode.

`EFI/Microsoft/Boot/bootmgfw.efi` already exists; its version, BCD contents, target references, signature and bootability are **unknown**. Its presence is neither a valid Windows 7 loader pin nor a Windows install receipt. Portable 128 GB M.2 SSD is **transfer media only**, not the OS/recovery target; do not format it or reinterpret its role. Recovery backups are being prepared; completion/restore verification **not confirmed**.

No resize, repartition, GPT conversion, new partition creation, partition deletion or ESP format should be necessary. If an installer requests any of those operations, stop rather than adapt silently. The layout's unusual partition order must be preserved as received.

## Design options (future separate approval)

### Preferred design target: controlled deployment into existing sda1

Use an independently reviewed UEFI x64 installation environment and exact target identity. A controlled image-application workflow can make destination and boot-file steps more explicit than automatic Setup, but is **not yet selected or implemented**. It still writes sda1 and selected Microsoft EFI/BCD files; it is not a read-only operation or inherently safer without a verified recipe. A WinPE version capable of USB access must not be assumed to support every Windows 7 servicing operation. Validate the DISM/target pairing and boot-file tool/version separately, or use reviewed lawful tools. No image assembly/modified ISO now.

The eventual signed USB/AHCI dependencies must be present in the selected installation environment and independently in the installed Windows profile. Preserve OEM AHCI filter closure if RST is chosen; alternatively validate stock msahci before selecting it. Do not inject whole vendor bundles blindly. Native graphics is an installed-OS gate; it is not needed to prove only WIM application.

Stage and review the exact Microsoft EFI/BCD change set before allowing boot-file writes to the shared ESP. Do not let tool defaults select a different ESP, recreate boot partitions, replace systemd-boot or overwrite `EFI/BOOT/BOOTX64.EFI` unnoticed. Explicit destination selection may affect NVRAM creation depending on the exact boot-file tool/version; do not assume modern BCDBoot switches behave identically with Win7-era tools. Pin and test those semantics in separately approved staging first.

### Alternative: conventional Windows 7 x64 UEFI Custom Setup

Only after a staging review demonstrates the selected media can honor the existing GPT/ESP layout and driver requirements. Select the independently identified existing target, not unallocated space or a disk-wide install. Any reformat of sda1 needs explicit approval even though contents are reported unimportant. Setup may rewrite the Microsoft boot tree/BCD, add or reorder Windows Boot Manager NVRAM entries and potentially change recovery associations. It must not delete/recreate ESP/MSR/recovery/NixOS partitions. Hidden automatic boot-file writes mean Custom Setup is **not** a guarantee that only sda1 changes.

This option is less controlled for shared-ESP side effects. If its write set cannot be constrained/recovered, remain BLOCKED rather than use it as an exploratory physical experiment. BIOS/legacy install onto the existing GPT dual-boot disk is not an alternative proposed here. USB installation target, spare-disk replacement, kernel/bootloader patches and firmware changes are outside the selected topology.

## Required pre-deployment evidence (no commands run now)

1. **Backups/recovery:** maintainer verifies complete backup and restore path for NixOS and important data, plus GPT primary/backup metadata, ESP content/metadata, systemd-boot configuration/entries, existing Microsoft boot tree/BCD and current firmware boot entries/order. Keep serials, partition/disk GUIDs, private filenames and recovery secrets in private recovery records, not Git. A Btrfs snapshot on the same SSD alone is not a disk-failure or GPT/ESP backup. Verify external recovery media can boot and read the backups under a separately approved non-destructive check. Do not assume sda2 provides recovery.
2. **Identity:** independently map target start/end sectors, partition type, capacity and GPT identity to the existing NTFS partition; record filesystem health/encryption state and whether hibernation/dirty status needs resolution. Do not mount read-write or run repair merely to inspect. Confirm current layout still matches; stop on mismatch. No general host inventory or raw partition dump requested in public logs.
3. **Boot preservation:** record which EFI binary systemd-boot currently runs, NixOS loader entries/UKIs, fallback loader, ESP mount facts and boot order. Privately hash/version/signature-inventory `bootmgfw.efi` and existing Microsoft files without assuming they belong to Win7. Pin the intended new Microsoft loader from lawful reviewed media. [systemd-boot documentation](https://www.freedesktop.org/software/systemd/man/latest/systemd-boot.html) describes Windows auto-discovery; verify the installed 262 configuration (`auto-entries`) before relying on it. Existing `auto-windows` can point at the Microsoft path, but does not prove that BCD/OS boots. Do not set Windows as default without agreement.
4. **Driver/OS admission:** close catalog/INF membership and NT6.1 trust blockers, minimum boot/input dependencies, selected servicing input hashes, legal rights and relevant T0–T3/regression/rollback gates. BIOS legacy-video/CSM behavior and firmware boot remain explicit hardware-only unknowns, not assumed T0 passes. Relevant full input/disk audits before physical deployment follow lab policy and require agreed scope; no recurring full-image hashing now.
5. **Approval:** obtain explicit maintainer approval naming machine, existing target partition and allowed changes: sda1 contents; selected Microsoft EFI/BCD paths on sda3; exact NVRAM changes if any. Approval must explicitly forbid touching sda2/sda4/sda5 and unrelated ESP files. Confirm recovery checks complete. This document and "no important data" are not erase authorization.

## Eventual ordered validation procedure (not executable authorization)

1. Use reviewed lawful media and read-only transfer payloads, offline networking, a fresh evidence location, and a verified recovery path. No unplanned device changes. Check target identity again from the actual installation environment; Windows letters/disk numbers need not equal Linux names.
2. Perform only the approved sda1 deployment/format decision. Never use a whole-disk clean/convert action. Never delete/recreate partitions. Record expected/actual destination boundaries and preserve other partition contents.
3. Make only the reviewed Microsoft EFI/BCD updates on the existing ESP. Compare pre/post file manifests privately and identify every changed path. Preserve NixOS/systemd-boot and fallback files; any unexpected write is a rollback trigger. Capture before/after firmware boot entries/order even if no NVRAM write was intended. A change to BootOrder can bypass systemd-boot while leaving its binary intact.
4. Boot Windows from the reviewed Windows Boot Manager entry, with installation media detached. Record exact build/updates, signed boot-critical driver binding and Device Manager/Code Integrity errors. Prove input, native display/Aero and bounded target-partition I/O separately; no writes to NixOS/recovery partitions. No auto-update, driver-updater utilities or public networking. Disable no security mechanisms to pass a test.
5. Reuse x64/WOW64 M0 `lab/win7-smoke.c` artifacts and both M4 fixtures with pinned hashes. CMD exit self-test first, API/readback/visual results independent. Native Intel/NVIDIA adapter selection is a test observation, not assumed from Linux eDP wiring. Avoid sleep/thermal stress until power/thermal drivers are admitted.
6. Prove NixOS boots through preserved systemd-boot and still has its expected filesystem/boot configuration. Confirm Windows selection works from the agreed menu, cold boot/reboot/shutdown, then inspect ESP/NVRAM against expected changes. A Windows boot alone is not dual-boot acceptance. Preserve existing unknown Microsoft loader evidence rather than labeling it previously working.
7. Stop on any unexplained partition/ESP/NVRAM write or loss of NixOS boot. Use only the approved recovery procedure. Restore protected ESP/boot configuration and boot order from verified backups as necessary under explicit recovery authority; never blanket-restore GPT/ESP or remove Microsoft files without checking consistency with the approved deployment and backups. Return NixOS to confirmed bootability before declaring rollback PASS. Preserve failures and hashes.

## Status / stop point

**PASS:** documented topology/design reconciled with maintainer facts. **BLOCKED:** completed recovery receipts/restore verification, final exact write-set/tool choice, signature/dependency closure, relevant staging gates and physical approval. **NOT RUN:** disk/EFI/firmware inspection by agent, backup validation, any Windows signature execution, installation, T4 and rollback. No commands that mutate disk/ESP/NVRAM are supplied or executed in this checkpoint.
