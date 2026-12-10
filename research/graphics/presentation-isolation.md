# M4.1-B presentation isolation

On the recorded APP-LAB AMD64 profile, the M4.1-A hardware DXGI paths could draw and read back pixels, then failed at `Present` and `Present1` with `DXGI_ERROR_DEVICE_REMOVED` and a removal reason of `DXGI_ERROR_DRIVER_INTERNAL_ERROR`. WARP passed both paths. Forced software D2D HWND worked, while default, retain and hardware HWND failed at `EndDraw`, where drawing and implicit presentation share an API boundary. This motivates isolating the explicit DXGI failure first. [M4.1-A runtime evidence](../../reports/2026-12-10-m4-graphics-rendering-runtime.md)

## Controlled comparison

The new executable uses a fresh top-level window and device for every case. The rendered frame is one fixed BGRA8 clear to blue. No Direct2D factory, DirectWrite factory, text, application hooks or device retries enter this path. All D3D11 cases use the same feature-level list starting at 11.0, BGRA support, a single-sample windowed discard chain, sync interval 1 and zero present flags. Each API arm compares hardware and WARP, with the readback pair differing only by the staging texture, copy, map, pixel sampling and unmap before Present.

| API arm | Cases per renderer | Primary interpretation |
|---|---|---|
| DXGI legacy | `legacy-*-direct`, `legacy-*-readback` | `IDXGIFactory::CreateSwapChain`, one buffer, `Present`. |
| DXGI modern | `modern-*-direct`, `modern-*-readback` | `IDXGIFactory2::CreateSwapChainForHwnd`, stretch, two buffers, `Present1`. No `ID3D11Device1` requirement is added before this test of the DXGI interface. |
| D3D9 | `d3d9` | Default-adapter HAL device with software vertex processing, native `Clear`, then `Present`. This is a separate API control, using no vertices or staging copy. |

In each D3D11 case record the adapter LUID, selected feature level, actual chain description, and removal reason before clear, after clear, immediately before Present and after Present. The clear command returns void, so its issuance is recorded separately from execution. The direct cases issue no explicit flush, staging copy, map or GPU completion query. The readback cases validate five sampled BGRA pixels to within one channel unit. A successful map and matching pixels establish the sampled backbuffer contents before Present. They also add a synchronization point. Present still runs after an attempted readback failure so both results remain available. [CopyResource](https://learn.microsoft.com/en-us/windows/win32/api/d3d11/nf-d3d11-id3d11devicecontext-copyresource) · [Map](https://learn.microsoft.com/en-us/windows/desktop/api/d3d11/nf-d3d11-id3d11devicecontext-map) · [Removal reason](https://learn.microsoft.com/en-us/windows/win32/api/d3d11/nf-d3d11-id3d11device-getdeviceremovedreason)

The operator records actual visible blue independently of HRESULTs. Keep the fixture visible until the observation. This is a single-frame test. It excludes repaint, resizing, retention and recovery behavior. The two API arms also differ in buffer count and factory method, so the clean comparison for the staging variable is within each arm.

- Hardware failure at Present in both pairs, with WARP success and the first removal error after Present, would reproduce the failure without the D2D/DirectWrite layer or staging readback.
- Failure limited to readback variants would make staging synchronization a useful lead. Device removal already recorded before Present shifts interpretation toward an earlier stage.
- A passing D3D9 control and failing D3D11 presentation would narrow the gap to the tested D3D11 paths in that guest profile. Oracle documents D3D9 for Vista/Windows 7 and D3D11 for Windows 8 and newer in VirtualBox 7.2. A driver-internal error remains insufficient to attribute the failure to a particular host backend or establish physical Windows 7 compatibility. [VirtualBox Guest Additions graphics support](https://docs.oracle.com/en/virtualization/virtualbox/7.2/user/guestadditions.html)

Keep the existing APP-LAB graphics settings. Collect the matching read-only `VBox.log`, host graphics and VirtualBox versions, and guest dxdiag, driver and display-event diagnostics using the [manual commands](../../lab/presentation-isolation.txt). A host GL query identifies its own context. Backend attribution needs evidence from the matching VM log. A later Win11 or physical comparison has a different OS and driver stack and remains a separate test. [VirtualBox log commands](https://docs.oracle.com/en/virtualization/virtualbox/7.2/user/vboxmanage.html)
