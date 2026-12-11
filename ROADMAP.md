# Roadmap

## Current checkpoint: M6.2-B.1 correction; run-002 ready for maintainer

Run-001 native preflight inventory failed only in the owned PowerShell parser,
before any WIM mutation. Matches collision fixed; raw zero mounts, normal shutdown
and restored isolation verified. M6.2-A remains accepted, no collector repeat.
Corrected media-b all19 files read back PASS,102 host tests PASS/3 runtime/parser
checks SKIPPED;17 executable PowerShell cases await native execution before
fresh run-002. Corrected guest servicing/finalization/runtime NOT RUN. No security
clearance/full-remediation claim. [Actual evidence](reports/2026-12-11-m6-runner-correction.md) · [Minimal rerun/export handoff](docs/image-worker-scratch-run.md).

**Desktop selection:** existing VirtualBox7.2.22, dedicated **Windows76-WORKER**,100GiB dynamic VDI on existing external VM storage; [exact minimal commands](docs/image-worker-virtualbox.md). No existing VM/host changes. Collector/validation infrastructure reused; the separate fixed servicing runner adds no M6.1 execution mode. QEMU workflow is not selected for this worker.

## Immediate sequence

1. **M6.1 COMPLETE at read-only scope:** inspect/plan, pinned locks, strict validation, synthetic tests and actual repeat evidence; no execution subcommand.
2. **M6.2-A COMPLETE at bounded offline legacy-research scope:** recovery-d technical gates and explicit risk decision PASS. Preserve a/b/c failed evidence; no remediation/security-clearance claim.
3. **M6.2-B.1 correction/media-b COMPLETE at host/static scope; run-002 maintainer-controlled only:** exact seven-package offline servicing/finalization; preserve pending/supersedence/failures, smallest independent-disk finalization test only if needed.
4. Add machine seed/ACL/common entry and explicit current-user completion preserving updater contracts; reconstruct first private UDF installation ISO and verify full readback/source identity (not M6.2-A).
5. Independent new-disk installation, detached-media boot, actual OS/app/enrollment/rollback controls; later reproducibility/appropriate Aero/physical gates.

Missing worker/toolchain is a real build gate, not a reason to repeat M0–M5 or block read-only planning. M5.3 remains scoped feasibility success with launch-method deviation and failed uninstall; its child is excluded from builder inputs. [Acceptance/dependency backlog](docs/image-builder-acceptance.md) · [M5.3 closure](reports/2026-12-11-m5-m53-feasibility-closure.md)

DP0 fresh-child repeat, snapshot rollback, Aero, editor byte verification and native-extension STAGING remain outstanding, not erased by DP1. VxKex licensing/build provenance and broader applications remain bounded DP1 follow-ups, not part of the first update implementation. No network frontend/infrastructure, physical deployment or kernel work in this slice.

Priorities revised by maintainer decision on 2026-12-10: deliver coherent, usable integrated checkpoints rather than wait for every research track to close. These are priorities, **not strict dependencies**, dates or feature promises. M0–M4 history and failures remain in [STATUS](STATUS.md) and reports.

The historical M5 priority table below preserves track scope; the M6 dependency sequence above is current.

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
