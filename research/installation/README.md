# Modern Hardware and Installation Compatibility

**Current M6.0:** [Image Builder design](../../docs/image-builder.md), [actual input readiness](image-builder-readiness.md), [draft contracts](../../docs/image-builder-contracts.md), [clean-install acceptance/M6.1](../../docs/image-builder-acceptance.md). This track below is preserved research context; no image generation/servicing/physical work in preparation. First generic profile has no added drivers or external backend.

The long-term objective is a reproducible Windows76 image builder that adapts a maintainer-supplied original Windows 7 installation image for explicitly tested hardware profiles. Work starts after the pristine, offline M0 baseline and native x64 and WOW64 smoke runs. The builder and experiments are future work. Keep the original media and M0 disk immutable, and use independent per-profile media copies and guest disks. Bootloader and kernel modifications require a separate reviewed experiment. [Project roadmap](../../ROADMAP.md) · [Laboratory workflow](../../docs/lab-workflow.md)

## Compatibility gates

| Gate | Required observations |
|---|---|
| Installation environment | The selected firmware starts Setup or WinPE. Display and keyboard work, the source media remains readable, the intended target disk is visible, and the intended WIM image applies to the correct partition. Record which firmware and drivers were used and how the first reboot was handed off. |
| Installed Windows 7 | With installer media detached, the target cold-boots from disk, loads and binds its own boot-critical storage and USB drivers, exposes working input and display, and passes the x64 and WOW64 probes. Record device IDs, provider, driver and signature status, storage read/write, and reboot and shutdown results. |

Record a separate PASS, FAIL, BLOCKED or NOT RUN for each gate. A WinPE driver may make an NVMe disk visible during image application while the installed Windows 7 image still needs its own boot-start driver. Keep emulation and physical test outcomes attached to their specific profiles.

## Research areas

- **UEFI Class 3 and CSM-free boot.** Compare the BIOS control with pinned OVMF configured without a CSM. Audit firmware-provided legacy video services and the separate startup paths for removable media and the target disk. Review UefiSeven as an upstream candidate for the early INT 10h dependency it documents. Record its exact revision, license, firmware assumptions, signature and boot-chain implications, and rollback path before any implementation. An OVMF pass applies to that build and device configuration. [UefiSeven upstream](https://github.com/manatails/uefiseven) · [OVMF firmware documentation](https://github.com/tianocore/tianocore.github.io/wiki/OVMF)
- **USB xHCI and NVMe driver integration.** Inventory native and vendor packages by architecture, INF hardware IDs, dependencies, supported Windows version and signature. Track driver staging in the selected `boot.wim` indexes and the target `install.wim` index independently. Test xHCI keyboard and installation-media access, then test target-driver binding and NVMe boot after restart. Evaluate the Microsoft NVMe hotfix and its documented follow-up only with verified artifacts. [Microsoft driver servicing](https://learn.microsoft.com/windows-hardware/manufacture/desktop/add-and-remove-drivers-to-an-offline-windows-image) · [Microsoft NVMe update](https://support.microsoft.com/en-us/topic/update-to-add-native-driver-support-in-nvm-express-in-windows-7-and-windows-server-2008-r2-03cd423b-d42e-66c2-722b-019d16455a6b)
- **Storage controllers and ACPI.** Use IDE as the control, then test AHCI and NVMe before considering vendor RAID or VMD. Record PCI IDs, controller mode, driver load phase and the first failing boot stage. Compare firmware ACPI tables and hardware IDs for enumeration, interrupt routing, restart and power-off. Preserve stock ACPI and storage binaries during initial characterization.
- **Modern WinPE.** Pin the ADK/WinPE add-on and architecture. Compare stock Setup with an offline WinPE workflow that partitions a disposable disk, applies the original Windows 7 WIM and establishes the target's boot files. Verify support for the chosen DISM/target-image pairing and record partition layout, boot files and a separate first-boot outcome. [Microsoft WinPE introduction](https://learn.microsoft.com/windows-hardware/manufacture/desktop/winpe-intro) · [DISM supported platform matrix](https://learn.microsoft.com/windows-hardware/manufacture/desktop/dism-supported-platforms)
- **WIM servicing with wimlib and DISM.** Compare wimlib for WIM inventory, integrity verification and file-level operations with DISM for supported offline driver and package servicing. Check indexes, boot index, file hashes, ACLs and relevant NTFS metadata after repacking. Verify driver and package inventories and signatures inside the output image. Record the servicing host, tool version and command. [wimlib upstream](https://www.wimlib.net/) · [Microsoft offline driver servicing](https://learn.microsoft.com/windows-hardware/manufacture/desktop/add-and-remove-drivers-to-an-offline-windows-image)

## Proposed QEMU test profiles

Use the [M0 configuration](../../research/m0-development-lab.md#qemukvm-baseline) as the control. Pin QEMU, the machine version, firmware code and variable-store template hashes, CPU, display and controller models, media bus and attachment order. Use disposable firmware variables and disks per run. Compare one hardware variable at a time where possible. Record both compatibility gates for every variant. [QEMU x86 system documentation](https://www.qemu.org/docs/master/system/target-i386.html)

| Profile | Change from its control | Main evidence |
|---|---|---|
| M0 BIOS control | SeaBIOS, i440FX, IDE and standard VGA | Stock Setup and first boot, x64 and WOW64 probe output |
| Q35 storage control | Q35/AHCI under legacy BIOS with stock media | Setup target visibility, AHCI binding and boot |
| Q35 CSM-free | OVMF with CSM absent on the same Q35 profile | Firmware handoff, Windows boot stages and display initialization |
| xHCI input and media | Add xHCI and move the tested keyboard and installer media to it | Input and media access in Setup, xHCI device binding after boot |
| NVMe boot | Replace the target disk with an emulated NVMe device | Target discovery and image apply, then cold boot and I/O from NVMe |
| Modern WinPE deployment | Change the installer environment on a recorded hardware profile | Image apply and boot-file creation, then independent target boot |

QEMU profiles do not directly exercise a board's vendor storage controller or all firmware ACPI behavior. Advance to physical testing only through the project hardware gate.

## Builder inputs and outputs

Accept an immutable original ISO by SHA-256. Pin tool and build-environment revisions, target image identity and indexes, every dependency's source and hash, signer and redistribution status, servicing order, and firmware/profile settings. Build into a fresh output directory and keep network access outside the assembly step. Record file, boot-entry, driver and package additions, replacements and removals in a machine-readable manifest with before/after hashes. Include output ISO and WIM hashes and the exact reconstruction commands.

Rebuild twice from identical inputs. Compare image bytes, manifests, boot catalog entries, WIM indexes and relevant filesystem metadata. Record any timestamp, compression or metadata inputs that prevent byte equality, and repeat both compatibility gates for the rebuilt output. Publish recipes, manifests and sanitized reports. Keep original media, Windows-derived output images, nonredistributable drivers and keys local.

Start with read-only media and dependency inventories once M0 passes. Prioritize a single QEMU profile and one change supported by a documented failure before assembling a combined hardware image.
