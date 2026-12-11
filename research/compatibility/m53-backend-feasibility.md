# External compatibility backend — M5.3 feasibility findings

2026-12-11. **M5.3 closed as a successful scoped feasibility investigation, not full servicing/application acceptance.** [Sanitized independent evidence report](../../reports/2026-12-11-m5-m53-feasibility-closure.md). Original DP1 foundation and per-user Update Engine are unchanged; external backend remains separately governed and optional.

## What the experiment establishes

- The reviewed i486/VxKex CI reference can be deployed in an authorized disposable offline DP1 child with installed-file hashes matching its payload, and loaded by the pinned Firefox128 ESR AMD64. This is real native loading evidence, not just a source/export prediction.
- A useful local workload ran **with Explorer CPIW enabled plus target activation and direct Explorer double-click**, at maintainer-observed functional scope. Eleven Firefox module listings corroborate backend loading. Initial target-only/CPIW-off CMD arm failed; CMD and argument-bearing Win+R reportedly still failed after CPIW activation. Do not collapse these into one successful narrow launch arm.
- Successful double-click had no explicit profile arguments. Isolated-profile verification, process-role identification, in-memory provider hashes and measured backend API calls are not supplied. Loaded KxDx/system graphics modules do not establish hardware acceleration; no browser-sandbox security audit, saved-workload bytes or general website/TLS claim.
- Deactivating the Firefox target with CPIW retained changed failure to missing scaling contract / Can't load XPCOM (human observation). Target configuration removal is independently captured. This is a useful negative control but not exact restoration of the original Win32 rejection or proof that only one mechanism changed.
- Python x86/x64 regression workloads and original app-local provider paths passed. Editor/engine commands were reported, but independent new editor/engine regression receipts are missing.
- Uninstall did **not** achieve clean removal: all59 installed file hashes, system loaders, native registration, enabled task and propagation key remain. Exact cause unknown. Absence of active Firefox/Explorer modules does not mean backend absence. Frozen-parent/disposable-child isolation remains mandatory, not optional cleanup.

## Identity and source interpretation

Reference source remains `c8cc15d1ca1c4bbe64b67395a56f383ddda59b5d`, asset `KexSetup-Release-CI-1.2.3.2383.exe`, SHA256 `500b26634c9fbfb022511b275d5fcbc5c462ac50bfd19e94ae733fceeace3faf`. Tag/asset label2383 differs from **internal2384 already present in pinned generated version header and exact artifact PE resources**; guest InstalledVersion/DisplayVersion match that internal metadata. No alternate release inferred or substituted. Source/run association is not reproducible source-to-binary proof. Independent artifact signature, inherited/bundled rights and distribution decisions remain unresolved and separate from permitted evaluation.

Source-backed mechanisms include early per-image loader configuration, import redirection and Explorer admission integration. **Hypothesis only:** Explorer CPIW altered admission while target activation addressed later dependencies. The observed launch-method/logging/shell changes do not isolate one causal mechanism, and no new probe is needed merely to close feasibility. Do not implement speculative APIs or change sandbox/security to force a wider PASS.

## Architectural consequence

Keep four boundaries explicit:

1. External backend: separately pinned/deployed/evaluated, never implicitly part of accepted DP1.
2. Windows76 application profiles/diagnostics: full-path-scoped policy, documented launch context, provenance and functional controls; configuration effects may still be machine-wide.
3. Existing per-user updater: retain owned DP0/w76dpi package/state/history contracts; no arbitrary privileged installer hooks or pretend pointer rollback of system writes.
4. Future approved system servicing: actual write-set/diff, removal/recovery guarantees and explicit authorization. M5.3 does not establish production readiness for that subsystem.

Do not promote the retained experimental child to a baseline or ship its installed/failed-uninstall backend state. Do not modify/boot the frozen accepted DP1 parent writable while dependent children exist, merge/rebase child changes, retry uninstall or perform new guest tests as part of this closure. Actual booted recovery, independent staging, stock-M2.9 browser control, snapshot rollback, native interruption recovery, editor bytes, Aero, full regression and physical gates remain open.

## Recommended next milestone: Image Builder preparation only

Use accepted M2.9/DP0/DP1 receipts and owned component inputs as the foundation. Prepare requirements for lawful input identities, deterministic composition/ownership, original shell/Aero preservation, clean independent deployment controls and rollback. Keep **optional external-backend servicing off by default and separately approved**, not a required boot/install component or bundled golden-image artifact. Record rights/provenance and public distribution as separate gates; private reconstruction does not automatically authorize redistribution.

This is a next-milestone recommendation, **not Image Builder implementation**. No generator, installer, image modification, new Windows media or backend source fork is created in this closure. Retain original archives, frozen parent and experimental child as evidence; next work starts from accepted DP1, not from experimental servicing residue.
