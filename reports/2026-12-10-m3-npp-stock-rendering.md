# M3.4-B — initial vendor Notepad++ runtime and renderer split

2026-12-10. Based on be55d1ffe386ad713b33e723104e6fefd199296d. Maintainer supplied screenshots, pasted CertUtil/module-list/file-content output and manual renderer results. Reviewer did not execute guests or independently inspect original disk or logs.

## Lab identity

Existing Windows76-APP-LAB UUID 048c28b5-2877-41a3-99cc-a35abf935a17 is registered on ADATA ext4, with differencing VDI 2391ddc7-5ea3-4e79-9dbd-4d6909a9c88f parent f2fe933d-6377-4de7-bff2-750791d28c18. This branches from an earlier GRAPHICS-LAB state than the newly created pre-app-integration snapshot f57cbaf9-2be6-4ad6-9dea-8e1aaa15a17e. Repeated clone command failed because APP-LAB already exists; existing clone was reused. No disks removed. Screenshots show Aero desktop. Exact current guest inventory, resolution, actual DPI/awareness, 3D settings and snapshot correspondence not independently recorded. Intended profile is offline one-monitor Aero 144 DPI. Full disk hashing NOT RUN.

## Original vendor executable

Notepad++ 8.8.8 AMD64 portable, archive pin b8bc370b76653c194caf32450056030be580b9fa97348fb31b2e2e61ee8d2393. Guest CertUtil before and after reports executable SHA-256 2eb210e12403b121eb5bd02aaf10e5bcd816d82abad13e785e23c7be245843a6, matching static artifact pin. Launched from private portable directory using notepad++.exe -multiInst -nosession -noPlugin test.txt. Actual loaded Common Controls is WinSxS AMD64 version 6.0.7601.24483 (directory amd64_microsoft.windows.common-controls_6595b64144ccf1df_6.0.7601.24483_none_e372d88f30fbb845), resolving the static flat-catalog ordinal concern. Module list contains D2D1.DLL, DWRITE.DLL, D3D11.DLL, dxgi.dll, VBoxDX.dll; no w76dpi.dll observed. No Windows76 provider integration performed.

Initial launch PASS, menus/toolbars and opening Find dialog PASS, editor text invisible despite status length and input. User supplied saved nonempty text and test.txt hash 09b1f1815d4b62afcdba75ed5c9547f2adee479740298bc0d77999c3fa553233. This is exploratory input, not the prescribed fixed marker workload. Search result, fixed edit/reopen equivalence, clean-exit receipt, actual awareness and measured geometry remain incomplete. Original EXE identity confirmed; not full stock workload PASS.

## Rendering modes

Maintainer manually changed rendering preference and reported these outcomes. GDI working screenshot shows visible text, line numbers and active-line highlight. Initial screenshots show blank editor and functional Find dialog. Individual restart/module/HRESULT receipts and screenshots for the other four modes were not provided. No driver change or 3D toggle reported.

| Notepad++ mode | Visible text |
|---|---|
| GDI (most compatible) | PASS |
| DirectWrite (default) | FAIL |
| DirectWrite (retain frames) | FAIL |
| DirectWrite (draw to GDI DC) | PASS |
| DirectWrite (DirectX 11) | FAIL |

This establishes a renderer-dependent symptom in the tested environment; DirectWrite is not universally broken. The split suggests render-target/presentation/driver interaction as a research direction, not a proven failing API or component. Do not equate loaded modules with execution of specific GPU calls. Preserve this M4 research lead. Later use a small owned fixture contrasting D2D HWND, DC and DXGI targets with HRESULTs and visible/readback output, plus controlled software/hardware selection and reference comparison. No need to pursue M4 now.

## Next

Select GDI and restart. Complete one fixed stock edit/save/Find/reopen/exit workload with exact contents and checksum, then proceed to the pinned upstream unmodified source-build control. Keep GDI identical across future vendor, unmodified source, instrumented provider-off and provider-on workloads. Do not require fixing accelerated rendering to proceed with bounded DPI integration. Source-build toolchain and source compatibility still unverified. Provider routing, rollback, independent staging NOT RUN. Preserve original failure and workaround as separate evidence, not a full application compatibility claim.
