# M4.1-B — APP-LAB presentation isolation runtime

2026-12-10. Implementation and retained build verification commit 0c4c4949f794796d611af283cd4eaea3f8abb5f7. Maintainer supplied guest serial transcript as pasted attachment (received bytes 17816, SHA-256 b0460a170b8a5ee23279c4c988dc07a59f64676ec5fea6d38c2f8655d6d05192) and VBox.log from the presentation boot. Reviewer inspected supplied evidence, did not execute the VM or rebuild the fixture.

## Environment

Host VBox 7.2.22 r175245, NixOS kernel 7.3.7. VBox.log opened 2026-12-10T07:28:44.778907Z, identifies APP-LAB UUID 048c28b5-2877-41a3-99cc-a35abf935a17, unchanged current VDI 21506a84-ea5d-4877-91c6-ab7580984683 and same parent chain as M4.1-A. Four CPUs, 8 GiB, BIOS, one monitor, 128 MiB configured VRAM, SVGA 3D enabled. Read-only DVD path ends in presentation-isolation-media/media.iso. Serial raw-file destination matches the supplied guest transcript. Clipboard and drag/drop bidirectional. Host log reports DXVK 2.6.2, Vulkan loader, AMD Radeon RX 5700 XT (RADV NAVI10), radv 26.3.1, host maximum FL12.1 and selected FL11.1. CPU llvmpipe adapter skipped. These are host initialization observations, not guest capabilities. No matching host-side graphics error explaining the guest device removal was identified in the supplied log. Host glxinfo unavailable, NOT RUN; not required for this bounded comparison. Do not equate host DXVK initialization with proof of a fault in DXVK or RADV.

Guest Windows 6.1.7601, AMD64, one monitor 1680x1050, 144 DPI both axes, aware=1, remote=0, DWM=1, client600x152. WMI Oracle driver 7.2.22.25245 (2026-10-19), PCI 80ee:beef subsystem040515ad. QFE includes KB2670838 and KB4534310. CertUtil guest EXE matches e86e0c5164933cecb6bd4c008a433b229549aa1e458af6f1236601fd14ebd0d1. Host ISO pin a7a847454e5bee679d4c971ea1b31d10ebed8a08d43c8569db23551a287ed473 retained from build report; new host hash receipt not supplied. Guest dxdiag and display event export not present in the supplied transcript. Fresh snapshot ID receipt not supplied; previous profile snapshot pre-npp-dpi-integration is retained as prior evidence, not reverified. No full disk hashing.

## CMD and graphics results

Self-test records all five exit values 0–4 correctly; expected and observed exit files compare equal with FC /B. PASS recorder correction on actual Windows. Numeric outer self-test exit not separately captured. All nine main exit rows complete and agree with per-case API/visual records.

| Case | Readback | Present result | Visual | Exit |
|---|---|---|---|---:|
| legacy-hardware-direct | NOT REQUESTED | 0x887a0005 | no blue | 1 |
| legacy-hardware-readback | PASS | 0x887a0005 | no blue | 1 |
| legacy-warp-direct | NOT REQUESTED | S_OK | blue | 0 |
| legacy-warp-readback | PASS | S_OK | blue | 0 |
| modern-hardware-direct | NOT REQUESTED | 0x887a0005 | no blue | 1 |
| modern-hardware-readback | PASS | 0x887a0005 | no blue | 1 |
| modern-warp-direct | NOT REQUESTED | S_OK | blue | 0 |
| modern-warp-readback | PASS | S_OK | blue | 0 |
| d3d9 | NOT REQUESTED | S_OK | blue | 0 |

All eight D3D11 cases select FL11.0, hardware on VBox WDDM adapter LUID 00000000:0000405a, WARP on Software Adapter. All chain/RTV creation succeeds. Removal reason S_OK before clear, after clear, immediately before Present in all eight cases. ClearRenderTargetView is void; issuance is not a GPU-completion receipt. All four requested staging maps and all 20 sampled pixels match BGRA204,85,34,255. Both chain types use BGRA8, single sample, discard, sync1 flags0; legacy one buffer and modern two buffers/stretch. All four hardware Present/Present1 fail DEVICE_REMOVED, after-present removal reason DRIVER_INTERNAL_ERROR. All four WARP present S_OK, removal reason S_OK, not occluded. D3D9 uses VBoxDispD3D.dll version7.2.22.25245, HAL with software vertex processing, format22, one buffer, windowed, interval1; Clear/Present/TestCooperativeLevel all S_OK. Mesa SVGA3D 24.0.2 strings reported by guest. D3D9 single clear does not establish full D3D9 game/rendering coverage.

## Disposition

M4.1-B diagnostic objective PASS, graphics capability outcomes 5 PASS/4 FAIL. The M4.1-A hardware presentation failure reproduces without D2D/DirectWrite and without staging readback. Readback on/off makes no observed difference in these pairs. D3D9 control and WARP succeed. This localizes an observed failure boundary to hardware D3D11 presentation on the recorded virtual profile, not to an absent D3D11 API, font engine or general NT6.1 defect. It does not identify a specific driver/backend source defect. Operator observations recorded, screenshots absent. x86 guest, physical graphics, prolonged rendering, recovery, alternate swap chains and other driver/backend profiles NOT RUN. No driver, host or VM changes by reviewer, no main merge.

## Next action

Do not turn Windows76 into a VirtualBox repair project. First inspect existing Win11 REFERENCE graphics profile read-only; if already comparable (accelerated VBoxSVGA with active supported guest driver), propose a small same-ISO reference run of legacy-hardware-direct, modern-hardware-direct and d3d9, with matched configuration and separate logs, without changing settings. Different OS, drivers and servicing confound causal attribution; if not comparable, record BLOCKED rather than changing the reference. No new fixture or repeat of full APP-LAB matrix needed. Then proceed to M4 graphics/hardware compatibility inventory and a narrowly scoped physical validation plan for maintainer approval; keep actual hardware execution and third-party changes gated. WARP is a diagnostic control, not a global fix. Retain all open M1–M3 verification gates.
