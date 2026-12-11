# Roadmap

## Current incremental checkpoint: DP1 / M5.2-B PASS → M5.3-B

Preserve the existing bounded DP0 runtime control. Deliver the first functional component update **without reinstalling Windows**: native offline Update Engine v0.1 plus optional app-local w76dpi/editor adapter, inspect/adopt/install/opt-in/rollback/reinstall with receipts. Windows76 Update Center is core architecture: Engine now, native GUI and signed Repository later; Image Builder shares the component model for initial deployment. [Design](docs/update-engine.md) · [Runtime handoff](docs/developer-preview-1.md)

Corrected incremental update and bounded DPI/rollback evidence are scoped PASS. Firefox128 unlayered-DP1 startup now observed FAIL, workload not reached; stock M2.9 remains NOT RUN. M5.3-B prepares ThinkPad exact-chain freeze/disposable child, unchanged browser ISO and separate backend ISO, source-supported target activation/deactivation controls and proposed expanded stock-installer servicing scope. Final explicit approval precedes installation; temporary Explorer/MSI defaults must be disabled/rebooted/verified before browser workload. No actual VM/servicing by agent or engine redesign. [Evidence](reports/2026-12-11-m5-m53-b-preparation.md) · [Procedure/gate](docs/m53-first-vxkex-experiment.md)

DP0 fresh-child repeat, snapshot rollback, Aero, editor byte verification and native-extension STAGING remain outstanding, not erased by DP1. VxKex licensing/build provenance and broader applications remain bounded DP1 follow-ups, not part of the first update implementation. No network frontend/infrastructure, physical deployment or kernel work in this slice.

Priorities revised by maintainer decision on 2026-12-10: deliver coherent, usable integrated checkpoints rather than wait for every research track to close. These are priorities, **not strict dependencies**, dates or feature promises. M0–M4 history and failures remain in [STATUS](STATUS.md) and reports.

| Priority / checkpoint | Scope | Acceptance evidence |
|---|---|---|
| **1. M5.0 Developer Preview 0** | Private per-user app-local kit on accepted M2.9 Win7 SP1 AMD64: modern Python + scoped PathCch provider and portable source-built editor; original shell preserved | Pinned kit, repeatable install/deactivation/reinstall, practical Python and GUI smoke. Initial candidate prepared; actual integrated guest NOT RUN. |
| **2. Integrated VM testing** | Fresh offline LAB and independent STAGING; legacy shell/apps, both architectures, native module paths, Aero separately on validated graphics lineage | Actual Win7 script/app execution, expected negative controls, deterministic inputs, logs, retirement/data preservation and snapshot rollback. Resolve only defects blocking the slice. |
| **3. Approved ThinkPad physical testing** | T460p first platform, retain NixOS dual boot | Explicit approval, completed verified recovery, reviewed EFI/NVRAM write set and relevant T0–T3 gates; separate installation and installed-OS outcomes. No physical authorization implied. |
| **4. Reproducible Windows76 image builder** | Local lawful original Windows inputs, selected components, manifest-based reconstruction/rollback; generated media local | Pinned tools/packages, source/license review, repeat builds and clean deployment/uninstall evidence. Not implemented by a transfer kit. |
| **5. Modern installation/boot compatibility** | Core CSM-free UEFI/early video, firmware, xHCI, NVMe/storage, ACPI, WinPE; explicitly supported profiles | Independent Setup/input/source/target visibility and detached-media installed-OS cold boot/driver/I/O results. No broad hardware claim from a VM or export shim. |
| **6. Application, DPI and graphics improvements** | App-specific opt-in compatibility, bounded w76dpi, useful rendering improvements driven by real workloads | Correct contracts, ABI/error/legacy regression, visual and behavioral evidence, independent repeat. No full PMv2 or global WARP claim. |
| **7. Long-term kernel/modern drivers** | Feasibility of newer kernel ABI, WDM/KMDF/UMDF, WDDM, NDIS, memory/power/I/O contracts | Research first; no feasibility or modern-driver support promise. Must not block DP0. |

## Hardware responsibilities

- **Core boot/input/storage/installation:** Windows76 engineering responsibility on declared profiles, with firmware and installed OS tested independently.
- **Device-specific legacy drivers:** normally user-installed OEM/vendor Windows 7 packages. Preserve native installation; no arbitrary bundled driver collection. Investigate only for concrete compatibility/physical-test problems.
- **Modern kernel/driver compatibility:** separate ambitious long-term track, not satisfied by adding missing exports and not a preview prerequisite.

See [architecture](docs/architecture.md), [integration readiness matrix](research/integration/developer-preview-0.md), [first VM handoff](docs/developer-preview-0.md), and [installation research](research/installation/README.md).

## Preserved research milestones

M0 foundation and M2.9 serviced baseline have bounded accepted VM evidence. M1 external compatibility-layer evaluation/licensing is incomplete. M2 owned Win32 providers and M3 DPI/application adapters are bounded prototypes, not system-wide features. M4 graphics diagnostics and native driver signature research are closed at their recorded scopes, not physical compatibility acceptance. Their outstanding relevant gates remain visible in the readiness matrix; none is silently merged or marked production-ready.

## Non-goals and gates

No NT6.1 replacement kernel, Windows redistribution, promise of modern security, all-driver support, automatic global injection, signature-enforcement bypass or unreviewed trust changes. Experimental merges, physical deployment and host/firmware/disk changes retain explicit approval boundaries. Prefer a small useful and reversible integrated guest over broad untested features; independent research can continue in parallel.
