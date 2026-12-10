# T460p driver signature verification

The B.1 invocation table below is historical. REFERENCE rejected its combined flags in the first run. Use the [corrected B.2 workflow and two independent policy groups](../../reports/2026-12-10-m4-t460p-signature-corrected.md) for new verification.

The M4.2-B.1 workflow automates the [reviewed signature-only plan](../../reports/2026-12-10-m4-t460p-driver-admission.md#reproducible-windows-verification-proposal--not-run-approval-required). The [input pins](t460p-signature-pins.json) identify both the exact retained source paths and the minimal transfer paths. The two Intel display variants retain separate catalogs and members even where leaf names coincide.

| Operation IDs | Count | SignTool arguments after the executable |
| --- | ---: | --- |
| 01–04 | 4 | `verify /pa /v <wrapper.exe>` |
| 05–10 | 6 | `verify /kp /v /o 2:6.1.7601 <catalog.cat>` |
| 11–16 | 6 | `verify /kp /v /o 2:6.1.7601 /c <catalog.cat> <member.inf>` |
| 17–24 | 8 | `verify /kp /v /o 2:6.1.7601 /c <catalog.cat> <member.sys>` |

The runner checks the out-of-band manifest hash, every file hash, the complete operation plan and the M2.9 SignTool identity before launching any signature operation. Each operation writes its arguments and UTC timing, separate stdout and stderr files, and a numeric process exit. Launch errors get a separate receipt. A nonzero exit, including SignTool warning exit `2`, fails that row. The verification summary requires 24 zero exits. This uses explicit catalog membership and performs no catalog database installation. [Microsoft SignTool syntax, policies and exit codes](https://learn.microsoft.com/en-us/windows/win32/seccrypto/signtool)

## Trust evidence and remaining gate

The REFERENCE run exercises the Windows 11 trust engine, with `/pa` for wrappers and `/kp /o 2:6.1.7601` for catalogs and their members. The explicit target is the NT 6.1 SP1 policy input. The OS, SDK side-by-side configuration, certificate stores, time and available revocation data are those of the running REFERENCE environment. With network detached, cached chain or revocation material can affect results. Capture the SDK companion inventory alongside the tool hash and preserve full outputs for chain and timestamp analysis. A catalog failure and a member failure remain separate observations.

Actual offline Windows 7 trust evaluation needs a second session on a disposable child of the January 2020 baseline with unchanged certificate, catalog and Code Integrity configuration. A prospective tool should first pass the loader/help check and a known-good signed catalog control. Capture the selected trust-provider modules, then repeat the exact plan under its verified Win7 trust context. Use a distinct receipt and compare signer chain, timestamp, digest, member and policy failures. Driver admission still requires review of those results and the remaining package dependencies before any separate install or load test.

## Pinned tool candidates

| Official x64 SDK BuildTools package | `signtool.exe` product version | SignTool SHA-256 | January 2020 static observation |
| --- | --- | --- | --- |
| 10.0.26100.9457 | 10.0.26100.9457 | `0d0189af3356554a462c2a60d0d59f6006b68d743f5c0cc93c530b083706f075` | Exact M2.9 executable. 295/295 direct imports have stock export candidates. |
| 10.0.19041.1 | 10.0.19041.1 | `2ac86024b1fe60edc32f43ac6c21fc94999a023f8a1076e43c0806ac55ec7e1e` | Older candidate. 252/252 direct imports have stock export candidates. |

Both executables are AMD64 Windows console (subsystem version 6.0; PE OS version 10.0). Both SDK layouts ship an external `signtool.exe.manifest` with private mssign32, WinTrust and AppX SIP assemblies. Neither executable has an embedded RT_MANIFEST. With the SDK companion DLLs beside the executable, seven direct imports in each scan have both stock and local provider candidates. The 26100 AppX SIP has eight unresolved normal imports in the stock catalog (including `PathCchFindExtension`, `ResolveDelayLoadedAPI`, two MTA functions and four `opcservices.dll` ordinals), and one unresolved delay import. The 19041 AppX SIP avoids those new normal functions but still requests the same four unresolved ordinals. These are static observations; actual activation and whether the driver operation reaches the AppX SIP still need testing. [Microsoft SDK 26100.9457 package](https://www.nuget.org/packages/Microsoft.Windows.SDK.BuildTools/10.0.26100.9457) · [Microsoft SDK 19041.1 package](https://www.nuget.org/packages/Microsoft.Windows.SDK.BuildTools/10.0.19041.1)

A standalone copy of the exact M2.9 executable is a candidate for the separately approved Win7 loader check using system trust providers. Treat it as its own deployment profile and record its layout and module selection. Keep the older pin as a second candidate if the first fails to load or selects unsuitable providers. For either candidate, use a verified private directory on the disposable child, capture `signtool.exe /?` output and exit, and require a working `verify /kp /v /o 2:6.1.7601` control before reusing the 24 operations. The supplied runner enforces the REFERENCE profile for actual verification. Windows 7 loader and trust verification remain NOT RUN.

[Host evidence and exact REFERENCE commands](../../reports/2026-12-10-m4-t460p-signature-verification.md)
