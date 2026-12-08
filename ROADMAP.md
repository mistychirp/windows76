# Roadmap

Milestones are provisional research checkpoints, not scheduled releases or commitments to deliver every feature. Reorder based on evidence. Record changes in STATUS.md.

| Milestone | Scope | Exit criteria |
|---|---|---|
| M0 / v0.0.1 | Foundation | Documentation, pinned development environment, isolated Windows 7 SP1 x64 baseline and reproducible first smoke test. |
| M1 / v0.1.0 | Compatibility baseline | Review VxKex variants and licenses; pin a candidate; compare stock and extended guests using a versioned application/API matrix; document failures. |
| M2 / v0.2.0 | Win32 extensions | Demonstrate one independently tested missing API or compatibility improvement with ABI and regression coverage, plus rollback. |
| M3 / v0.3.0 | Modern DPI | Measure stock scaling; audit DPI APIs; demonstrate a documented DPI improvement; investigate per-monitor state and coordinate semantics without claiming full PMv2. |
| M4 / v0.4.0 | Graphics and hardware | Inventory drivers and graphics APIs; establish hardware compatibility; evaluate third-party graphics work with verified provenance and licenses. |
| M5 / v0.5.0 | Integration | Repeatable install/uninstall of validated modules; staging tests from pristine baseline; maintainer-approved hardware test. |
| M6 / v1.0.0 | Research preview | Documented capabilities and limitations, reproducible deployment and recovery, validated target workloads. Not a security-certified daily-driver OS. |

## Strategic track — Modern Hardware and Installation Compatibility

The long-term objective is a reproducible Windows76 image builder that adapts original, locally supplied Windows 7 media for selected modern hardware profiles. Research covers CSM-free UEFI boot and UefiSeven, USB xHCI and NVMe integration, storage controllers and ACPI, modern WinPE, WIM servicing with wimlib and DISM, and versioned QEMU profiles. The builder should pin inputs and tools, verify hashes, and produce a modification manifest for each output. Proprietary media and generated images stay local. [Research scope and verification criteria](research/installation/README.md)

Track installer and installed-OS compatibility independently. The installer must reach Setup or apply the image with working input and storage. The installed OS must independently cold-boot from the target disk, load its own drivers and pass the stock smoke tests with installer media detached. M0 remains the pristine, offline control. Schedule modified-media experiments after the stock baseline and use separate disposable guests.

## Non-goals for the initial milestones

- Replacing NT 6.1 with a different kernel or shipping a repackaged Windows ISO.
- Supporting every Windows 10/11 application or driver.
- Disabling signature enforcement, anti-cheat or security protections as routine compatibility fixes.
- Treating PMv2, modern WDDM or comprehensive security backports as established capabilities.

## Prioritization

Prefer a small verified vertical slice over broad untested changes. The first code deliverable should be a baseline probe and its repeatable test, not a patched kernel or global injection mechanism.
