# M4.1-C — Windows 11 reference presentation comparison

2026-12-10. Fixture commit 0c4c4949f794796d611af283cd4eaea3f8abb5f7, APP-LAB runtime checkpoint 01cfc7e5a15ded3aaa7d0ee332bb199f2f4cd968. Maintainer supplied two concatenated transcripts from separate scratch directories in REFERENCE. Reviewer inspected pasted text; original log files, raw hashes, VM execution and builds were not independently accessed.

## Profile and procedure

Prior to boot, VBoxManage showed REFERENCE powered off, VBoxSVGA, 128 MiB VRAM, 3D enabled. No graphics setting changes requested or reported. Guest logs: Windows 10.0.26300.9974 (Windows 11 reference), AMD64, one monitor, screen1884x1898, 144 DPI both axes, aware=1, remote=0, DWM=1, client600x152. Adapter VirtualBox Graphics Adapter (WDDM), PCI 80ee:beef subsystem040515ad, revision0, DXGI LUID 00000000:0000594d. D3D9 reports VBoxDispD3D.dll version7.2.22.25245 and Mesa SVGA3D 24.0.2. The D3D9 driver version matches APP-LAB's reported version; identity of the complete OS-specific graphics stack is not established.

The existing ISO media tree was staged through the REFERENCE shared folder Z:\presentation-isolation rather than mounting a DVD. All six guest CertUtil records match the original AMD64 fixture pin e86e0c5164933cecb6bd4c008a433b229549aa1e458af6f1236601fd14ebd0d1. No rebuild. The batch runner's WMIC inventory calls failed because wmic was unavailable on REFERENCE; case logs and exit receipts were still produced. Full CIM inventory, fresh Guest Additions version, snapshot ID and matching REFERENCE VBox.log not supplied. Host backend was recorded for APP-LAB, not independently verified for this REFERENCE boot.

Manual PowerShell procedure used fresh per-case directories under C:\W76\PresentRef and C:\W76\PresentRef-R2; Set-Location to each directory and invoke & Z:\presentation-isolation\run.cmd x64 $case for legacy-hardware-direct, modern-hardware-direct and d3d9. Attempts to reuse a directory were rejected by the runner. Results copied separately to the shared folder, then concatenated on Linux. No readback or WARP cases requested for reference.

## Observations

| Case | APP-LAB Windows 7 API / visual / exit | REFERENCE R1 | REFERENCE R2 |
|---|---|---|---|
| legacy-hardware-direct | DEVICE_REMOVED / no / 1 | S_OK / blue / 0 | S_OK / blue / 0 |
| modern-hardware-direct | DEVICE_REMOVED / no / 1 | S_OK / blue / 0 | S_OK / blue / 0 |
| d3d9 | S_OK / blue / 0 | S_OK / no / 3 | S_OK / blue / 0 |

All four reference D3D11 cases select FL11.0, use the same respective chain parameters as APP-LAB (BGRA8, discard, windowed, sync1 flags0; legacy one buffer, modern two), create the device, swap chain and RTV successfully and issue clear. Removal reason is S_OK at all four checkpoints, Present/Present1 S_OK, complete=1, occluded=0, operator reports blue. D3D9 HAL create/Clear/Present/TestCooperativeLevel S_OK in both runs. First D3D9 visual no-blue despite API success, exit3 correctly records that distinction; second visual blue, exit0. Preserve the first failure, not a clean 6/6 visual pass. One-frame observation cannot distinguish transient presentation, repaint, timing or operator/window effects. Cause unknown. Aggregate reference API 6/6 PASS; visual/workload 5/6 PASS, 1/6 FAIL. Repeated same-session observations, not independent boot or physical reproduction.

## Disposition

M4.1-C bounded comparison complete. Hardware D3D11 presentation succeeds on this Windows 11 VM while the same fixture fails consistently on the recorded Windows 7 APP-LAB profile. This strengthens an OS/guest graphics stack interaction hypothesis and demonstrates that hardware presentation is possible on the host/VirtualBox combination. It does not isolate a particular driver defect, establish identical host backend state, exclude an OS-specific host interaction, or establish native Windows 7 hardware behavior. The VM display resolution, OS, driver/runtime internals and deployment path differ. D3D9 intermittent visual discrepancy remains open; no broad retest needed for current diagnostic objective.

No full disk hashing, guest configuration changes, driver installation, system patches or experimental merge performed by reviewer. Physical execution and x86/reference WARP/readback NOT RUN. Preserve original M4.1-A/B logs and pins.

## Next M4.2-A

Prepare a read-only hardware compatibility inventory and recoverable physical validation plan, not an installer or driver deployment. Start with maintainer-supplied Linux hardware inventory from the ThinkPad T460p and desktop (do not assume exact device IDs from model names). Document safe commands for PCI/USB, storage/controller, GPU, firmware/CSM, display and current driver identity, avoiding serial numbers and personal data. Map exact IDs to official Windows 7 x64 OEM/vendor or Microsoft packages; distinguish documented support, INF match, verified signature/provenance, runtime evidence and unknowns. Keep source URLs, dates, version, architecture and licensing status; no redistribution or installation. Prioritize a candidate with native graphics support and a dedicated spare disk/recovery plan, subject to maintainer approval. Include both installation and independently booted installed-OS gates, basic input/display/storage and existing M0/M4 fixtures, T0–T3 and rollback prerequisites before T4, offline networking and relevant full audits per lab workflow. No physical execution, partitioning, firmware changes, driver install or host modifications. Keep modern installation track separate where needed. Retain all M1–M3 outstanding gates and no main merge.
