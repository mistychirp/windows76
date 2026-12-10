# M3.4-D — Notepad++ real application routing

2026-12-10. Implementation 833a009c23832698b998c2719334fd819d375ccf. Maintainer supplied concatenated serial/trace text, 2489970 received bytes, 18421 split lines, SHA-256 ea47ee8399c073f7c2b230a8dc21a0406a1f32b0c46d411aef6565aba4860b07. Reviewer parsed supplied bytes, not original guest files or VM execution. Maintainer reports editor and Find UI continued working normally, declined redundant screenshots. GDI intended; config.xml writeTechnologyEngine receipt, exact display resolution, OS/snapshot inventory not included. All 19 trace PIDs show process_aware=1, GDI 144x144, monitors=1.

## Four arms

All four initial EXE and fixture hashes match build pins (instrumented e91b387a372572d6ad2b904066471e63dbaee2be880808730346014710f47de9, rollback e59b949cd3b364261e5fd0802782e6539dc7f810191f64f481af1cabbd94f72e, input bfedc05d2bab8555c689ee77c24746d738f05abb4eba46d71f8621ee68182c60). Disabled/present DLL CertUtil matches 9cb26144ea2a48a0491113ffc071884c04641f8d7a14fce69e702597611c1973. All four report edit exit=0, reopen exit=0, FC no differences and expected file SHA-256 3b8dad5aa345c90d77e19cd396072ef82cede55d0f2e89d99da96137d1cd58cb. Disabled/absent repeated initial hashes in later attempts already equal edited fixture; do not treat as new fresh edit trials. Exact setup/workload/reopen PID assignments not recorded, so counts include all observed launches, not independent workload repetitions. Post-exit EXE/DLL hashes not systematically captured. Find hit and reopen visual result are maintainer observations rather than separately instrumented assertions.

Independent module lists: disabled PID 2616, absent 1848, present 2376, rollback 2608. Only present maps C:\W76\NppDpi-present\w76dpi.dll. All show system MSVCRT and WinSxS AMD64 Common Controls 6.0.7601.24483. All four present loader sessions verified the exact private path and hash, secure search flags 0x900, four export address owners each (16/16). Eight disabled sessions report disabled; seven absent sessions report open-failed error=2. No rollback trace observed. Application rollback by fresh unmodified executable PASS, snapshot restore/detach NOT RUN.

## Real APP rows

| Arm | Trace PIDs | System DPI | Window DPI | Metrics | Total APP | Provider success |
|---|---:|---:|---:|---:|---:|---:|
| Disabled |8|4944|888|469|6301|0|
| Absent |7|4326|1023|573|5922|0|
| Present |4|2472|648|319|3439|3411|

Total 15662 APP rows; diagnostic/loader rows excluded. All 12223 disabled/absent rows fallback-unavailable, attempted=no. Present: 2472 system and 624 owned-window successful provider calls returning144; 315 successful metric calls; 24 NULL window and four SM_CXMINTRACK requests bypass provider by policy and use upstream fallback. No attempted provider failure. All 3411 attempted rows preserve raw sentinel 0xe0760001 (3765829633). No rectangle APP calls in any arm; fourth export resolved but real application execution NOT RUN. LastError on fallback paths may be stale despite valid results; do not count these as API failures.

## Numerical behavior

All metric queries request144. Compare actual wrapper returns across controls:

| Metric index | Disabled/absent fallback | Present provider | Provider count |
|---|---:|---:|---:|
| 2,20 (vertical scroll width/horizontal scroll height) |39|26|100|
| 45,46 (edge) |3|2|211|
| 32,33 (frame) |17|11|2|
| 4 (caption height) |50|33|1|
| 92 (padded border) |0|0|1|
| 34 (minimum tracking width) |291|291 (fallback)|0|

Pinned upstream PowerEditor/src/dpiManagerV2.cpp implements DummyGetSystemMetricsForDpi as DPIManagerV2::scale(::GetSystemMetrics(nIndex), dpi). Thus at the measured aware session the fallback scales already DPI-adjusted metrics again, consistent with 26*1.5=39 and 2*1.5=3. Provider returns session metrics without this extra scaling. This is a practical numerical correction, not proof of visually improved layout. Frame/pad decomposition here differs from earlier GRAPHICS-LAB samples; do not assume same settings or independently verified exact metric internals. Main-window DIAG examples include outer 1024x700 and client1002x615 in multiple arms; variable positions, initialization and resize samples do not establish controlled visual geometry equality. No claim of PMv2, general application support or unmodified-binary dynamic integration.

## Disposition and next work

Accept bounded M3.4-D real-app integration on APP-LAB: positive and negative loader controls, real three-API routing, upstream fallback and exact saved bytes with application-level rollback. Retain all missing receipts as limitations (independent STAGING repeat, vendor exact-fixture comparison, full PE independent review, GDI configuration, fresh inventory, controlled visual geometry, snapshot rollback, post-exit binary pins, full disk hashing NOT RUN). No need to repeat broad manual application tests now; no main merge. M3 research candidate may be checkpointed, full milestone acceptance still open.

Proposed next M4.1-A: focused owned graphics probe for previously observed Notepad++ GDI/DC success vs default/retain/DX11 failure. Review pinned Scintilla renderer code and Win7/Platform Update D2D/DWrite/D3D/DXGI contracts; record VirtualBox host/Guest Additions/driver inventory, capability levels and DWM status. Build reproducible AMD64 first (x86 if straightforward) minimal independent target tests: GDI text control, D2D DC render target, HWND render target default/software/hardware, D3D11 hardware/WARP and DXGI surface target where documented supported. Record creation/EndDraw/Present HRESULTs, feature levels, adapter identity and visible test colors/text; readback only where supported, not a substitute for presentation. Distinguish unsupported API, device creation, draw and present failures. No host/driver/VM changes, no system patch, no experimental merges by Codex. Prepare offline ISO and compact manual run on existing graphics profile; reference and controlled 3D-toggle tests only after initial evidence and maintainer approval. Preserve cursor-quality research separately.
