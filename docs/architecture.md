# Windows76 architecture and Developer Previews

## M6.0 Image Builder / initial deployment

Image Builder is now the central **planned** composition tool: Linux/Nix input locks/orchestration/audits with a separately supported pinned Windows worker for CBS and reliable UDF reconstruction. Source original UltimateSP1 AMD64/index4, exact M2.9, accepted DP0 apps and engine0.1.1; output sole Ultimate index1, preserved boot.wim/desktop, DPI package inactive. No implementation or image yet. [Architecture/stages](image-builder.md) · [Contracts](image-builder-contracts.md) · [Inputs](../research/installation/image-builder-readiness.md) · [Acceptance/M6.1](image-builder-acceptance.md)

OS servicing, builder-owned machine seed, current-user enrollment and incremental user updates are distinct ownership contexts. Preserve W76PKG1/W76STATE1/legacy DP0 pin/rollback; never synthesize adopted state or extend engine into privileged scripting. A supported Windows setup hook running SYSTEM is not a user profile. Initial v1 uses explicit standard-user completion, no copied maintainer profile. External backend remains absent/separately governed; no experimental image capture. Generic BIOS installation acceptance and later T460p boot/storage/input/ESP/NVRAM/recovery gates remain separate.

## M5.3 feasibility closure and next direction

The external-backend experiment is a **scoped feasibility success, not production servicing acceptance**. Firefox128's successful local-workload observations are corroborated by11 backend-loaded process lists, but require Explorer CPIW/direct-double-click, not the original failed target-only launch. Clean uninstall failed: installed files and machine artifacts persist. Accepted DP1/per-user Update Engine is not the experimental child and has no new privileged hook. [Evidence](../reports/2026-12-11-m5-m53-feasibility-closure.md) · [Durable interpretation](../research/compatibility/m53-backend-feasibility.md)

Recommend **Image Builder preparation only** using accepted DP1/owned inputs, lawful provenance/ownership and independent deployment/rollback requirements. External backend is optional/off by default and separately governed; failed-uninstall child state must never become a golden image. No Image Builder implementation, Windows media construction or new system servicing in this closure. Public source/binary redistribution, security/driver/physical and experimental main merges retain their existing gates.

## Developer Preview 1 / Windows76 Update Center

M5.2-A starts from reviewed DP0 `3b58895`. DP0 is retained as the installed integration control; new features arrive through **incremental component updates without reinstalling Windows**. Windows76 Update Center is now a core project component, separated into native Update Engine (verification/adoption/version/transaction/recovery), future native graphical Update Center frontend, future signed Update Repository, and future Image Builder using the same component model for initial deployment. No GUI/network infrastructure is implemented in v0.1.

The first candidate is an offline per-user native AMD64 engine plus optional reviewed w76dpi/Npp adapter package. Install stores a validated revision and changes an atomic activation record; explicit opt-in launch uses a separate portable workspace. Original DP0 editor/config/Python remain unchanged; rollback returns to DP0-only selection. This is not global injection, system DPI support or modern driver support. [Engine design and package format](update-engine.md) · [DP0→DP1 handoff](developer-preview-1.md) · [DP0 bounded runtime closure](../reports/2026-12-10-m5-dp0-runtime.md)

The sections below preserve the DP0 architecture/control. Their pre-runtime state is historical; current DP0 runtime successes and outstanding gates are in the closure report.

2026-12-10 maintainer decision. Windows76 is a compatibility extension of Windows 7, not a T460p-specific distribution. Original desktop, Aero, Explorer, Start menu and legacy behavior are preservation constraints. DP0 is a private experimental integration candidate, not a supported OS or restored security promise.

## Three independent hardware tracks

1. **Core hardware/installation compatibility (project responsibility):** CSM-free UEFI and early video, firmware, xHCI, NVMe/essential storage, ACPI, modern WinPE. Treat installation environment and independently booted installed OS as separate gates. These are supported-profile engineering goals, not delivered DP0 features.
2. **Device-specific legacy drivers (normally user responsibility):** preserve native installation of lawful Windows 7 graphics/audio/network/peripheral packages. Do not bundle arbitrary OEM drivers. Existing T460p analysis remains evidence; investigate again only for a concrete runtime/physical problem. T460p is the first proposed physical platform and historically supported Win7; this is not proof that our integrated system works there.
3. **Modern kernel/driver compatibility (long-term research):** kernel exports/ABI, WDM/KMDF/UMDF, WDDM, NDIS, memory, synchronization, power and I/O. Missing exports alone do not satisfy contracts. Feasibility unknown; no kernel patch or modern-driver support claimed. This track does not block DP0.

## Exact first integration set

- Accepted **M2.9 January 2020 Win7 SP1 AMD64** parent, with M0 backing preserved. No extra servicing. Seven profile packages already accepted; no optional KB4539601, no automatic standalone UCRT addition.
- Unmodified official **CPython 3.11.9 embeddable x86 and AMD64** payloads with the corresponding parity-v1 **app-local** `api-ms-win-core-path-l1-1-0.dll`. This is a useful offline developer runtime, not a full Python installer/pip ecosystem or universal extension guarantee.
- Accepted **uninstrumented Notepad++ 8.8.8 source-control AMD64 executable**, portable configuration. Plain-text editing/Find/save/reopen; explicit app-local GDI setting if required. Minimal EXE-based package intentionally omits plugins/translations/themes/resources; source archive and recipe retained. This is not the opt-in adapter build.
- Per-user manifest-pinned install, standalone smoke runner and **non-destructive uninstall/deactivation** by renaming active directory to a unique retired directory. No registry, PATH, services, driver installation, system files or shell replacement.

**Disabled/not installed:** VxKex (rights/build provenance blocked), w76base globally, PE import-rewriter globally, w76dpi globally or in the editor, instrumented Npp DPI adapter, WARP forcing, OEM driver bundles, kernel/boot patches. w76dpi and Npp opt-in adapter stay available as independently scoped optional research, not a checked box that silently enables them. No selectable experimental option is exposed in the first kit. Existing stock .NET/CRT/graphics behavior remains the parent state.

## Acceptance, not marketing

1. Host verifies exact inputs and kit manifests; builds are distinguishable from packaging. DP0 scripts execute only in a fresh disposable offline child; no parent writes.
2. Standard-user install/smoke/retirement/reinstall succeeds on actual Win7 PS2 with expected app-local provider paths, both bitnesses, Unicode I/O/subprocess and GUI editing. M2.10-B independent STAGING remains a separate outstanding regression; do not erase that gate by renaming the experiment DP0.
3. Original Explorer/Start/taskbar/Control Panel and stock Notepad/Calculator remain functional before/after. Record DWM/Aero and visual result independently. Standard-VGA QEMU cannot establish Aero preservation: run an existing Aero-enabled separately accepted graphics child for that gate, or label it BLOCKED. Do not silently add an unknown display driver to the M2.9 parent.
4. Review modified files, active-path absence after deactivation, user-data preservation, clean reinstall and snapshot rollback. Retirement leaves bytes on disk deliberately; it is not secure erase or an Add/Remove Programs registration. Later cleanup requires user review.
5. Repeat from independent clean child. Only then call DP0 guest integration accepted at its tested profile. Production-ready component count currently **zero**; bounded component/runtime evidence is useful but insufficient for release claims.

## Trust and distribution

Inputs are hash-pinned, not made trustworthy by a self-signed/generated manifest. Maintainer records manifest SHA256 independently of transfer, then invokes trusted installer. Existing script policy stays intact; no ExecutionPolicy bypass. Root-store/Code Integrity changes are prohibited. SHA-256 checks are integrity controls, not a security certification for obsolete software.

Keep Windows disks/ISOs, driver packages, generated kits and raw private receipts local. Upstream Notepad++ source and build recipe accompany the private kit; review full GPL/source obligations and project licensing before public distribution. Python archives retain their license files. Public visibility of owned sources is not an automatic license grant. No upstream driver or Windows binary is committed.

## Smallest unresolved experiments

- Current scripts: host syntax/synthetic lifecycle only. Run the candidate on a fresh approved M2.9 child to establish PS2 and real app behavior; preserve all exit/log results.
- Reuse unchanged M2.10-B native controls media on independent UPDATED-STAGING to close its existing gate; use existing helpers, not a new compatibility investigation.
- Inspect/approve actual Aero guest lineage and graphics-driver provenance if using APP-LAB/GRAPHICS-LAB. No new VirtualBox repair campaign.
- Physical T460p remains approval/recovery-gated and separate from preview guest acceptance. Unified image builder follows usable integrated checkpoints, not vice versa.
