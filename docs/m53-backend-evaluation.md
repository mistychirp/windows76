# M5.3-A — external backend evaluation / servicing approval proposal

2026-12-11. **Preparation only; installation/activation/VM execution NOT RUN and not authorized.** Reference source `i486/VxKex` `c8cc15d1ca1c4bbe64b67395a56f383ddda59b5d`. [Preparation evidence and artifact pins](../reports/2026-12-11-m5-m53-a-preparation.md) · [Standard-user browser procedure](m53-browser-handoff.md).

## M5.3-B update

This M5.3-A note preserves the earlier strict unrelated-activation exclusion. The maintainer now requests preparation of an **explicitly expanded stock-install scope**, not execution approval: see [current ThinkPad/installer procedure](m53-first-vxkex-experiment.md) and [observed failure/preparation report](../reports/2026-12-11-m5-m53-b-preparation.md). Exact ThinkPad paths supplied, actual chain/freeze/child still NOT RUN. Initial Explorer/MSI effects must be explicitly approved only inside disposable child, then supported disable/reboot/verification before browser workload. Do not treat the old blocker as permission to bypass setup or the new proposal as approval to install.

## Closure notice — historical procedure, do not repeat

M5.3 is now [closed at scoped feasibility](../reports/2026-12-11-m5-m53-feasibility-closure.md). Initial target-only arm failed; later success required Explorer CPIW/direct-double-click; clean uninstall was not achieved. Retain frozen parent and experimental child, no new VM or uninstall retry. The preparation/approval steps below preserve history and are **not fresh execution instructions**. Next recommendation is Image Builder preparation only, external backend optional/separately governed; no implementation yet.

## Four responsibilities

1. **External backend:** upstream VxKex deployment and its loader/API providers, separately identified and evaluated. It is not Windows76-owned code or automatically licensed for redistribution.
2. **Windows76 application profiles/diagnostics:** independently authored target selection, workload, provenance and regression receipts. No global activation, no security weakening, no claim of compatibility merely from startup.
3. **Existing per-user Update Engine:** retain DP0 adoption, w76dpi package/state/revisions/history unchanged. No generic privileged installer hooks or speculative second identity.
4. **Future system servicing:** explicit approval, exact before/after write set, privileged action audit, full recovery and separate provenance/rights decisions. A pointer rollback cannot undo machine servicing.

A separately maintained continuation provisionally named **W76Kex** remains a long-term option subject to inherited/contributed rights. No public fork, modified source or binary publication here. Technical evaluation, integration design, inherited-source modification/maintenance, public source publication, binary redistribution and Windows76 bundling are **six separate decisions**. Open permissions are recorded once in the readiness note; they do not require reopening a broad licensing survey before inspecting artifacts or building our owned browser media. Applicable evaluation/use terms for exact external artifacts still need maintainer acceptance; API asset digests do not confer permission.

## Reference artifact identity

Choose the release's **CI Release** artifact for its inspectable run/source association, not the differently hashed author-provided recommended installer. Do not swap them under one pin. Local private file:

`build/m5/m53-a-reference/KexSetup-Release-CI-1.2.3.2383.exe`

SHA256 `500b26634c9fbfb022511b275d5fcbc5c462ac50bfd19e94ae733fceeace3faf`, size13144711. Release tag `Version1.2.3.2383`, successful linked run47533511781 head_sha equals the exact source pin. Hash matches API asset digest. HTTPS/GitHub metadata is origin/integrity evidence, not author authentication, code safety, legal rights, reproducible build or independent binary provenance proof. The CI builder uses a repacked SDK and moving tools, as already documented. No certificate table in outer SFX, inner setup, either KexDll or native KexCfg. Authenticode trust verification NOT RUN; no detached signature/attestation independently verified. All65 extracted file hashes/architectures retained privately. Do not run installer, embedded helper or payload tools merely to inspect them. Do not commit/rehost these files.

## Protected experimental child — concrete missing input

The accepted **current DP1 disk path/format, current chain and host lifecycle receipt are not available** in this checkout. The linked local VM directory contains only older M0/M1 disks. They are not a substitute. No child was created and no image opened. Creation is BLOCKED on maintainer supplying the exact powered-off DP1 disk and protection plan; do not infer it from archive state.txt.

Maintainer-reviewed host sequence once those inputs are supplied (not an executable script with guessed paths):

1. Clean normal DP1 shutdown, confirm no QEMU/libvirt process/lock owns its full chain. Record guest identity and chain; protect accepted DP1 from writes. Never change backing path/permissions while the guest is live. Preserve historical pins; apply lab fast structural checks to known parents, or relevant full audit when freezing/adopting a new protected parent per policy.
2. Select a fresh private child path and receipt directory, adequate free space and exact recorded backing format. Use existing approved QEMU harness and `qemu-img create` overlay procedure only against the explicit protected powered-off DP1 parent. Do not use an older disk or overwrite an existing child. Record tool version, full backing-chain JSON and virtual sizes. Verify the newly created top-level child is the only writable image.
3. Keep browser ISO read-only, NIC absent/isolated, existing firmware/graphics profile unchanged; no unknown driver. VxKex artifact stays separate from browser ISO and accepted DP1. Boot by maintainer only after servicing scope approved; accepted DP1 never gets VxKex writes.
4. After experiment, normal shutdown, fresh child-chain/QEMU-exit receipts. Retain experimental child and logs. Full recovery is abandoning that child and returning to unchanged accepted DP1; do not commit/rebase into parent or delete evidence. Uninstall is separately assessed and does not substitute for child recovery.

Exact child-creation command cannot be completed honestly until actual parent/format/path are supplied. No host configuration or physical changes needed/authorized.

## Proposed write set from pinned source — NOT approved execution

| Surface | Expected action / receipt and restriction |
|---|---|
| System-directory additions | `%SystemRoot%\System32\KexDll.dll` (AMD64), `%SystemRoot%\SysWOW64\KexDll.dll` (x86); inspect absence/pre-existing versions first, never overwrite unrelated files. Optional PDB behavior depends on build. Hash exact installed files against extracted Core64/Core32. No claim of arbitrary system DLL replacement. |
| Installation directory | Reviewed KexDir, native configuration/launcher/log-viewer/shell modules, Kex32/Kex64 provider trees, data/fonts/certificates. Record full65-file artifact inventory and actual post-install filtering; not all archived files necessarily install. No font/trust-store import authorized by mere presence of data. |
| Configuration/logs | HKLM/HKCU Software\VXsoft\VxKex, version/KexDir/LogDir and ProgramData/LocalAppData logs. Record both registry views, ACLs, original values and actual written files. |
| Loader/application configuration | Per-image configuration and a propagation virtual key under machine IFEO. Preserve all unrelated verifier/application values. Only full-path-reviewed browser target and approved browser children could be eligible; WOW64 controls and unrelated executables excluded. No manual registry/injection recipe supplied or executed. |
| **Unrelated activation: blocker** | Fresh setup unconditionally enables MSI compatibility and Explorer CPIW integration. After transaction commit, when enabled, it can live-patch running Explorer (`perform.c`1261/1477). These defaults violate the requested Explorer/unrelated exclusion. |
| Shell/uninstall registration | HKCR .vxl/vxlfile, COM classes and exe/lnk/MSI property handlers, uninstall entry. Record exact keys/values/bitness and preserve original owners. Not required by browser workload, but stock setup still includes them. |
| Scheduled task | `VxKex Configuration Elevation Task`, SYSTEM/highest, on-demand configuration mechanism. Not part of per-user updater; task XML/ACL/before-state and approval mandatory. Do not invoke the task as a workaround for approval/elevation. |

This is a **source-derived proposed scope**, not an exhaustive observed write-set receipt or approved installer execution. Native installer behavior and source-to-binary equivalence remain NOT RUN. Capture before/after directory/registry/task inventories in a disposable child before accepting any actual scope.

## Supported mechanisms and concrete blocker

Source help for setup offers help, uninstall, preserve-config, unattended and install-directory options. No documented selective install switch excludes Explorer/MSI/task/shell defaults. KexCfg source exposes UI options to disable Explorer/MSI and per-application settings, but **post-install disabling does not undo the fact that initial setup already enabled or patched unrelated processes**. Silently executing default setup then disabling options would violate this checkpoint.

Therefore **the VxKex servicing/activation arm is BLOCKED under the current exact exclusions**. Do not preseed registry keys, patch installer bytes/source, kill shell processes, introduce unsupported switches or use bypasses to manufacture a narrow install. A supported upstream selective-deployment mechanism needs evidence, or the maintainer must explicitly review a different scope. Neither has been granted here. Preparing this proposal is not approval to accept stock installer defaults.

After that blocker is resolved, proposed target policy uses supported configuration UI for only the exact isolated Firefox executable, no global list, no Explorer/MSI activation, preserve unrelated application settings, review child propagation scope against actual multiprocess browser needs and retain sandbox/security. No broad child propagation, OS-spoof option or TLS changes enabled by assumption. Record configuration/module owners before launch; no combined PathCch/w76dpi provider experiments. Exact enable/disable commands are deliberately not issued while scope is blocked.

## Comparison, deactivation and recovery acceptance

- Stock M2.9: same pinned browser/workload, fresh profile, actual failure/workload. Needs separately approved stock guest.
- Existing DP1 unlayered: read-only ISO and standard-user wrapper, actual failure/workload; no layer or security changes.
- Experimental child layered: only after artifact/use/scope approval and supported selective deployment established; full useful page workload, module provenance, process/child observations, no sandbox weakening.
- Deactivate: close all target processes, supported target disable, verify unrelated configuration preserved and layer absent in new browser process; fresh profile and same baseline behavior. Configuration removal is not backend uninstall.
- Regression: unchanged DP0 x86/x64 Python/provider paths, original editor, explicit w76dpi opt-in/fallback. No need to repeat completed DP1 update cycle.
- Uninstall: only after separate servicing execution approval; use the installed version's supported uninstaller, review preserve-config policy and record actual file/task/shell/config removal versus original state. Do not manually delete shared registry keys or replace system files. If uninstall fails/changes unrelated values, preserve failure evidence and recover by abandoning experimental child. No uninstall claimed from pointer rollback.
- Full recovery: retain child as evidence, resume unchanged accepted DP1 via existing harness, confirm its original chain/controls. No agent guest launch, snapshot rollback or uninstall performed.

**Next practical action:** unlayered DP1 browser result from the prepared ISO. In parallel supply exact protected DP1 parent details and resolve the selective-install scope blocker. Do not postpone that unlayered result for a new licensing survey, speculative APIs or a combined fork.
