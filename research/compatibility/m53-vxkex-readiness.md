# M5.3 — VxKex integration decision and first practical workload

2026-12-11, branch `m5/developer-preview-1`, starting checkpoint `50565a32b4e5a3315cb54ce871f697196d187e9e`. Read the existing [M1 inventory](README.md), [test plan](test-plan.md) and [M3 application inventory](dpi-app-inventory.md) first. This is a bounded readiness decision, not another fork survey or a claim of a working second component. [Execution/readiness report](../../reports/2026-12-11-m5-compatibility-readiness.md).

## M5.3 closure

This readiness note is historical. [M5.3 scoped feasibility is closed](m53-backend-feasibility.md): actual backend loading and maintainer-observed useful workload, but Explorer CPIW/direct-double-click deviation, narrow-arm failure and incomplete uninstall. No repeated experiments or new servicing. See [sanitized evidence](../../reports/2026-12-11-m5-m53-feasibility-closure.md); next recommendation Image Builder preparation only, with backend optional and separately governed.

## M5.3-A strategic update

Maintainer decision: VxKex remains a primary backend candidate; permitted artifact evaluation and owned integration design proceed separately from inherited-code modification, public-source publication, binary redistribution and bundling decisions. No repeated broad licensing survey required. The reference release artifact is now reviewed and browser media prepared; DP1 archive independently closed PASS. See [M5.3-A evidence](../../reports/2026-12-11-m5-m53-a-preparation.md) and [servicing scope/blocker](../../docs/m53-backend-evaluation.md). Historical NO-GO below refers to packaging/integration, not a ban on permitted evaluation. Stock installer has a concrete unrelated-activation conflict; no machine execution approved.

## Candidate and go/no-go

**Select for source/build feasibility only:** `i486/VxKex`, tag `Version1.2.3.2383`, commit `c8cc15d1ca1c4bbe64b67395a56f383ddda59b5d`, Git tree `c5b6fadd546610a32f4d68f86bb5d813a1fb5d99`. Reconfirmed in the retained bare source mirror, without checkout, fetching release binaries or executing upstream scripts. This retains the earlier M1 recommendation; it does not assert this is the newest release. Git identity alone does not authenticate release assets or original authorship.

**Integration/package decision: NO-GO pending rights, build provenance and separately approved servicing design.** No affirmative project-wide source/redistribution grant established at this pin. No license/copying/notice filename found in the recursive tree; the source-file header template contains structure/attribution placeholders, not a license grant. Absence of such a filename is not an exhaustive legal conclusion. Existing inherited-source rights, contributed changes, decompilation-origin questions and bundled component rights remain unresolved. Public access, permission to fork on a hosting service and a release download are not a Windows76 redistribution license. Do not vendor code, download/repackage assets or generate a VxKex .w76pkg on this evidence.

The pinned `02-Prebuilt DLLs/Readme.txt` explicitly describes DLLs extracted from newer Windows, possibly modified. The tree also carries ICU data, a font, certificates and binary tools. Each included byte needs lawful origin, exact version/hash, redistribution terms and modification/source obligations. A source-only subset would still need an affirmative grant and dependency closure; omitting one problematic binary does not license the rest. Do not replace system files or change certificate stores for a compatibility test.

NEXT remains the existing WOW64/behavior comparator, not a new integration choice: its earlier rights and source-to-artifact discrepancies are unresolved. Extended and akashiso do not supply evidence clearing the same gates. No broad new upstream search was performed; no variant is approved for distribution.

## Build and architecture boundary

The pinned solution has Win32/x64 projects, native/WOW64 loader and propagation paths. That supports a feasibility target of Win7 SP1 AMD64 plus WOW64, not an observed runtime PASS. Initial browser target is AMD64; mixed-bitness child and WOW64 safety must be checked before enabling any x86 application or existing Python controls.

Build uses VS2010-format projects, Windows7.1SDK/MSBuild, MSVC import libraries, MASM/RC and packaging tools. The pinned CI uses moving runner/action references and an SDK repack SHA256 `8d90703130c4bc735fa215ee14cddf868e27c156b72065c434ec747d5f120d44`; the checksum identifies bytes, not lawful provenance. Its builder setup copies compiler/runtime files into system locations and imports registry configuration: **do not run this workflow on the current host**. The direct future route is an isolated Windows builder with lawfully sourced, inventoried compiler/SDK, exact versions and two build outputs. MinGW compatibility, exact reproducibility and release-to-source identity are NOT RUN. No toolchain acquisition/install or source build in this slice.

## Activation, deactivation and system servicing

Source reconfirmation at the pin:

- `KexSetup/perform.c` installs KexDll to System32/SysWOW64, extension DLLs into its installation directory, registry/shell integration and a configuration scheduled task. It enables an Explorer compatibility option on fresh installs by default. These writes exceed the per-user engine boundary; do not run default setup under the current authorization.
- `KxCfgHlp/setcfg.c` configures per-image Application Verifier/loader state and removes layer-specific configuration on deactivation. `KexDll/dllmain.c` initializes propagation and optional version-reporting behavior. Per-application selection is **not** an assertion of a per-user or side-effect-free install. Child processes and shared executable names need independent isolation review.
- This note deliberately provides no registry/injection recipe. Any machine-level evaluation first needs an exact allowlisted write set, before-state/export/hash receipts, supported deactivation preserving pre-existing verifier configuration, scheduled-task/shell exclusions, child-process scope and explicit maintainer approval on a protected disposable clone. No elevation or servicing is authorized by a local component package.
- Close all target processes before deactivation and use a fresh process/profile afterward. Restoring a per-app setting is not uninstalling system deployment. Restore original registry values rather than deleting unrelated configuration; full servicing rollback must include actual written files/tasks/shell state. Snapshot rollback is a separate gate, not proven by updater pointer rollback.

## Interaction with existing Windows76 components

`KexDll/redirects.h` maps the PathCch API-set family to KxBase and User32/scaling families to KxUser. This can compete with Windows76's app-local PathCch binding or the reviewed Npp adapter's loaded-User32 assumptions. Exact precedence is NOT RUN; do not combine providers and infer ownership from a successful return.

First layered experiment must target **only the browser**, never Python, Notepad++, Explorer or a global parent. Keep original DP0 Python providers and the installed w76dpi revision/workspaces untouched. Do not copy w76dpi or the PathCch provider into the browser. Initially `W76_NPP_DPI` is unset for browser controls. Later regression requires the four Python process results with their architecture-matched provider paths, original editor, and the unchanged explicit Npp opt-in/fallback paths. KxUser semantics are not the Windows76 bounded DPI contract: no full PMv2, universal DPI compatibility or compounded scaling claim.

## First application: A04 Firefox 128.0 ESR AMD64 en-US

Choose the already pinned publisher package and source revision, not a newly acquired browser:

| Input | Pin |
|---|---|
| `Firefox Setup 128.0esr.exe` | SHA256 `5bf1a62e5626984a9042e1204bac2e57ac4f0c2fe494a41b4364cb7afecbb62e` |
| extracted `core/firefox.exe` | SHA256 `43053ab5e6c21320412364cf88e67534bd3460b394f9f038e1d95f52e84a9b8b` |
| extracted `core/xul.dll` | SHA256 `3720d5223b63a2f9763dc37e53eb6b7a35a21b825d0bcaf07311f69b8fa5f3cb` |
| Mozilla build/source | `20240703235920`, `4cff37e891cdf778f142fd8005c71b1dd88898b2` |
| owned offline workload | `lab/m53-browser-workload.html`, SHA256 `371c03df8cfbe5bebfc1748c47273f49053b6795fe67361907898f0a12c60979` |

The three retained package/payload digests were rechecked. Use the full retained extracted core directory, not just the two hashed files. Publisher checksum-signature evidence, exact extraction and prior dependencies are in the [M3 report](../../reports/2026-12-10-m3-dpi-app-inventory.md); this is not a new Authenticode/reproducible-browser-build claim. Firefox is not bundled into a Windows76 release by this decision; distribution obligations remain distinct.

**Failure classification:** a strong static candidate, with Win7 runtime failure still NOT RUN. Do not invent a stock failure observation. Existing hard imports include ProcessPrng, GetSystemTimePreciseAsFileTime, GetCurrentApplicationUserModelId, GetCurrentPackageFullName and RtlAddGrowableFunctionTable. The PE OS/subsystem version is10.0. The core has10 missing normal/3 missing delay edges and39 unresolved API-set edges in the accepted M3 model. Synchronization imports include WaitOnAddress/WakeByAddressAll/WakeByAddressSingle; WinRT and GetDpiForMonitor are additional surfaces. Delay-only names include RoGetAgileReference/CreateSyntheticPointerDevice/InjectSyntheticPointerInput. Optional/delay imports are not automatically startup failures.

The selected VxKex tree has named provider/export candidates for ProcessPrng, growable-function-table handling and GetDpiForMonitor; that is neither behavioral coverage nor browser success. Remaining OS-version, sandbox/multiprocess, cryptography, unwind/exception, compositor and optional-device paths need real workload evidence. **Do not disable Firefox's sandbox, signature/trust checks, browser mitigations or guest security to pass.** If the browser needs that, mark the arm BLOCKED and choose another target only with a recorded reason.

### Controlled comparison — one short offline workload

The owned page uses ordinary DOM/JS/Unicode editing, deterministic sorting/filtering and Find. It has no external resources/network calls. Native browser page rendering, saving, compositor and child execution remain NOT RUN; its Node test is a DOM stand-in only.

Use separately approved offline stock-M2.9 and existing DP1 guest profiles/children; no agent launches. Mount one verified browser/workload directory read-only (example `D:\M53\firefox` and `D:\M53\m53-browser-workload.html`). Use fresh distinct per-arm profiles outside DP0/UpdateEngine, record snapshot/profile, OS/build, package pins, NIC, GDI DPI, graphics and exact command.

| Arm | Expected / acceptance |
|---|---|
| Stock Win7/M2.9, no Windows76 additions | Record real startup error/exit and any loader diagnostic. Static prediction is failure, not observed FAIL. If workload succeeds, this target is not a demonstrated launch-rescue case. |
| Current DP1, no VxKex | Same unmodified browser and workload, fresh profile. No copies/rewrite or activation changes. Expect the same independent dependencies; confirm, do not infer. |
| Selected VxKex, same DP1 | **BLOCKED** until rights/build/servicing approval gates clear; only then exact target-scoped activation and provenance/module receipts. Normal sandbox must remain enabled. |
| Deactivated layer | Fresh browser process/profile, repeat same invocation, require return to original failure mode (or documented baseline). Confirm no layer modules in non-opted-in controls and no unrelated config changes. |
| Regression | DP0 Python x86/x64 with original providers; original editor and installed w76dpi opt-in/fallback. Do not repeat completed DP1 update install/rollback tests. |

For the **unlayered DP1 arm only**, standard-user CMD after hash review and approved read-only transfer; stop if destination profile exists:

```bat
if exist "%LOCALAPPDATA%\Windows76\M53\fx128-dp1-01" echo STOP: preserve existing profile
mkdir "%LOCALAPPDATA%\Windows76\M53\fx128-dp1-01"
"D:\M53\firefox\firefox.exe" -no-remote -profile "%LOCALAPPDATA%\Windows76\M53\fx128-dp1-01" "file:///D:/M53/m53-browser-workload.html"
echo Exit=%ERRORLEVEL%
```

Run separately, never proceed past STOP. Stock arm uses `fx128-stock-01` on its separately approved stock child. No installer/service, browser update, network enablement or sandbox-disabling arguments. Immediate process exit can be a launcher result rather than a complete browser result; record dialog/screenshots, surviving child processes, rendered page/workload and normal closure separately. Use text notes under a fresh `C:\W76-M53-01` with actual commands/status/error (do not create success receipts in advance).

If the app opens: click Run workload and require PASS/sum500500/sorted alpha,bravo,charlie,delta; filter delta to one row; edit Unicode text and append M53-SAVED; Ctrl+F M53-FIND-128; Save Page As complete HTML to reviewed scratch, close/reopen and rerun. Verify saved file bytes/hash independently. Textarea edits are not expected to survive normal HTML Save Page As, so record that separately rather than falsely failing/passing persistence. This is useful offline browsing/edit/DOM behavior, not only startup and not modern website/TLS acceptance.

## Smallest Update Engine evolution (design only)

No production engine/package/state changes in this slice: there is no legally/provenance/servicing-cleared second payload to activate. Keep existing DP0 pin, W76PKG1 w76dpi0.1.0 parser, W76STATE1 current/previous semantics, retained revisions and four reported transaction histories unchanged.

For a future **per-user-safe** second component, the minimum reviewed change is:

1. Explicit allowlist of a second owned identity with exact payload/architecture/dependency policy; never generic scripts, installer hooks or arbitrary executables.
2. A new state schema mapping component ID to current/previous revision while retaining the DP0 pin. Read legacy state without rewriting on status; explicit locked journaled migration only on an authorized new mutation, mapping legacy current/previous to w76dpi exactly. Retain original state/journal bytes as evidence, support interruption recovery for both schemas. Do not reinterpret old history as a second-component transaction.
3. Component-local rollback; adding/removing another component must not deactivate or relabel w76dpi. Keep W76PKG1 accepted unchanged. Qualified revision lookup includes identity/hash and fully validated payload; log dependency/refusal reasons and preserve user data.
4. Focused legacy adoption/install/status/rollback/reinstall, migration interruption/conflict and independent-component tests before any native transfer. No migration experiment against the live DP1 state.

The selected VxKex deployment does **not** meet step1's per-user boundary. Model any approved machine deployment as a separately authorized servicing receipt/prerequisite, not an engine-owned revision whose pointer rollback pretends to undo system writes. A future local launch-policy package cannot grant rights, install the external layer, raise privilege, change IFEO or promise uninstall by flipping a pointer. The current engine must reject such package identities until a reviewed implementation exists.

## Shortest next action

1. Obtain the missing pinned M5.2-B archive and independently review it; do not repeat the completed guest experiment.
2. On the next already-approved guest session, obtain the single **unlayered Firefox128 DP1** startup/workload result. A separate stock control is required to establish Win7 failure; do not create/boot a stock child without authorization.
3. In parallel, maintainer supplies affirmative inherited/contributed-source and included-component rights plus a lawful builder inventory and approves a narrow servicing write/rollback design. Until then VxKex build/package/install/activation and the third comparison arm are BLOCKED, not scheduled by implication.
