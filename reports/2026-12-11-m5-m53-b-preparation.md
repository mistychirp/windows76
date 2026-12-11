# M5.3-B — observed browser failure and first backend evaluation preparation

2026-12-11. Branch `m5/developer-preview-1`, starting checkpoint `cb31f3d757972ac1f63d4f4f13201b4bbea732f5`. [Maintainer procedure and final servicing gate](../docs/m53-first-vxkex-experiment.md) · [Previous artifact/media review](2026-12-11-m5-m53-a-preparation.md) · [DP1 scoped PASS](2026-12-11-m5-dp1-runtime.md).

## Independently verified unlayered DP1 startup — FAIL

Archive `/home/misty/Downloads/guest-receipts.tar(6).gz`: **PASS** SHA256 `d7eb86b820f1b134305868c8d948cf604dca9b72084ea0243b141d8c099536d3`,778 bytes,8 unique regular bounded safe files. Read using Python `-I`/tarfile as data only, BOM-aware decoding, no extraction/guest execution. Raw archive unchanged/private. Private assertion/inventory output: `build/m5/m53-backend-b/browser-failure-review.json`.

| Receipt | Observation |
|---|---|
| firefox-hash.txt | CertUtil successful, normalized hash matches `43053ab5e6c21320412364cf88e67534bd3460b394f9f038e1d95f52e84a9b8b` |
| xul-hash.txt | CertUtil successful, matches `3720d5223b63a2f9763dc37e53eb6b7a35a21b825d0bcaf07311f69b8fa5f3cb` |
| workload-hash.txt | CertUtil successful, matches `371c03df8cfbe5bebfc1748c47273f49053b6795fe67361907898f0a12c60979` |
| os.txt | Microsoft Windows Version6.1.7601 |
| invocation.txt | arm=unlayered-DP1, expected full Firefox path and fresh isolated fx128-dp1-01 profile invocation, no sandbox changes requested |
| observation.txt | Maintainer-observed dialog text: `D:\M53\firefox\firefox.exe is not a valid Win32 application` |
| launch.txt | CMD output: `Access is denied.` |
| launch.exit.txt | **5** |

**Observed DP1 browser startup FAIL; useful workload NOT REACHED.** Dialog text is a maintainer observation retained in a separate receipt; exit5 is the actual recorded CMD result. Neither is a direct instrumented CreateProcess error193. Do not equate them or claim a conclusively identified loader mechanism. Existing10.0 PE header/import findings motivate hypotheses only. Profile was invoked using a fresh-directory-enforcing wrapper, not independently imaged/enumerated. No new engine/OS image hash, clean host lifecycle/chain, snapshot, screenshot or independent module evidence in these8 receipts. Stock M2.9 **NOT RUN**. No reason to repeat this completed unlayered-DP1 launch before the first layer comparison.

## Actual ThinkPad chain and protected-child workflow

Maintainer states working DP1 is on **ThinkPad**, not Desktop. Expected chain top-to-bottom at `/home/misty/windows76/lab/local`: `win7-dp1-lab-01.qcow2 → win7-dp0-lab-01.qcow2 → win7-m2-updated-baseline-staging.qcow2 → win7-baseline.qcow2`. New child `win7-dp1-vxkex-lab-01.qcow2`.

Implemented **maintainer-operated** `tools/m53-thinkpad-vm.py` with separate prepare/launch/verify actions. It does not run automatically, and was not run against any actual image. Prepare requires a real shutdown-observation receipt and explicit clean-shutdown/freeze attestations; checks no visible QEMU-system process, normal QEMU locks, exact four QCOW2 members/format/size/no internal snapshots, ancestors already read-only,8GiB free, no child; read-only QCOW2 check (no repair), freezes only DP1 mode and records full parent SHA256 before exclusively reserving/creating a new child. Existing parents/child never overwritten or rebased. It retains all failure/partial outputs and does not restore writable parent permissions silently. Source uses a cooperative script lock plus maintainer-exclusive maintenance window; cannot prove prior guest UI shutdown or prevent unrelated launcher races/owner/root permission changes. These limitations are explicit, not a fabricated clean-shutdown PASS.

Launch requires matching prepared identity/parent hash/protection, fresh run directory, both exact read-only ISO pins and explicit accepted-profile confirmation. Uses existing repository pc-i440fx-11.1/KVM/host/4CPU/8192MiB/SeaBIOS-pinned/std/GTK/IDE profile and NIC none. Maintainer must compare to actual DP1 launch receipt and STOP if different. Only disposable child writable, browser/backend read-only IDE2/3, QMP/serial/argv/version/exit receipts. No installer automation or implied servicing approval. Verify after normal shutdown captures attestation, unchanged full DP1 hash/protection, exact post-chain, QEMU exit0 and child check. It never commits/rebases/repairs. Full recovery is retain/abandon child and return through existing approved fresh-child workflow against untouched DP1, not boot the frozen parent writable.

**NOT RUN:** real chain validation, actual shutdown/freeze/parent hashing, child creation, launch/QMP/native workload, post-run verification. Agent remains Desktop; supplied paths are inputs for ThinkPad validation, not observed disks. No actual parent hash invented. Relevant full DP1 hashing will occur at the maintainer's new freeze gate; other accepted parent hashes are reused, not repeatedly reread.

## Private media and identity

Browser ISO **unchanged**, SHA256 `518022668cb4881b848ac72fe5cdecf2505060f5dfc870245d5a893d82c5e2a4`, private absolute path:

`/home/misty/windows76/build/m4/presentation-isolation-worktree/build/m5/m53-browser-a/browser.iso`

Separate backend ISO absolute path:

`/home/misty/windows76/build/m4/presentation-isolation-worktree/build/m5/m53-backend-b/backend.iso`

| Artifact | SHA256 |
|---|---|
| backend.iso | `87b5acb4a7a5f7a61ef6f8f657ba427fd5f4258cd68f518af97b868a5efd594c` |
| repeat.iso | identical |
| media/SHA256SUMS | `4da2bf53530b4637a1c34d31ac5b05c8fd65a636ee7682d315d766cc154f866e` |
| unchanged upstream CI installer | `500b26634c9fbfb022511b275d5fcbc5c462ac50bfd19e94ae733fceeace3faf` |

**PASS** installer pin before staging,14 staged files, byte-identical ISO repeat, complete xorriso extraction/directory comparison and14 readback hashes. Generated ISOs mode0444. Backend contains unmodified reviewed outer installer,65-file payload inventory, owned read-only diagnostic PS2 candidate, browser comparison CMD wrapper, unchanged smoke/text collector, exact approval procedure and source helper recipes. No autostart, driver, modified upstream code or arbitrary privileged engine hook. Browser media stays separate and unchanged. Transfer private to ThinkPad using existing workflow, compare independent pins; generated upstream media is not published/committed.

Artifact source/run/authentication limits unchanged: GitHub CI Release asset digest matches; linked successful run47533511781 names source `c8cc15d1ca1c4bbe64b67395a56f383ddda59b5d`; **not independently reproduced** and no independently verified artifact signature/attestation. Absence of certificate table in inspected PEs was static evidence, not new trust. No new upstream download, fork survey or license investigation in this checkpoint. Applicable evaluation terms and publication/redistribution/bundling decisions remain separate.

## Proposed expanded stock-install scope — approval pending

The request is to **prepare** an expanded servicing proposal, not execute it. Final approval must explicitly cover only the disposable child:

- System32/SysWOW64 KexDll additions and reviewed install-directory/provider/data files; exact before/after hashes, preserve unrelated content.
- Machine/user VXsoft settings/logs/uninstall entry, per-image loader/propagation virtual-key configuration.
- Shell classes/property/context integration and .vxl associations.
- SYSTEM/highest on-demand `VxKex Configuration Elevation Task`.
- **Initial stock defaults for Explorer/MSI compatibility and possible live Explorer patch.** This temporarily expanded install scope differs from the previous exclusions; no silent approval inferred.
- Supported GUI disabling of Explorer/MSI afterward, normal reboot, verified persisted disabled state/no layer modules in fresh unrelated processes **before Firefox workload**. Access-denied module queries mean BLOCKED, not no module. Both MSI architectures must be checked. Stock installer is unmodified; no guessed exclusion flags, registry preseed, manual injection or patching.

`docs/m53-first-vxkex-experiment.md` enumerates exact steps/gates, supported source-verified KexCfg Firefox enable/disable CLI, narrow child policy, fresh profiles/receipt keys, useful offline workload, preserved sandbox/security, before/after install/inventory/deactivation/regression/uninstall receipts and whole-child recovery. Initial target policy disables broad child propagation and OS spoof; if a further child/version dependency blocks the browser, record it instead of broadening silently. Supported GUI behavior/actual disabled state and target configuration are native **NOT RUN** gates.

Owned diagnostics collect registry/task native outputs with separate exits, system/installation file hashes, OS/boot and relevant process module paths; write only fresh stage directory. They do not mutate registry, activate, install or copy payloads. Full configuration/ACL/trust auditing still needs maintainer review of actual unexpected writes; helper output is not an exhaustive proof. Privacy-sensitive raw machine config remains local. PS2/CLR2 compatibility is a candidate, not a host PowerShell7 parsing PASS promoted to Win7 execution.

## Verification/reproduction

```bash
python3 -I tools/test-m53-thinkpad-vm.py
bash -n tools/make-m53-backend-iso.sh
node tools/test-m53-browser-workload.cjs
nix develop --offline --no-write-lock-file .#default --command bash tools/make-m53-backend-iso.sh build/m5/m53-a-reference/KexSetup-Release-CI-1.2.3.2383.exe build/m5/m53-a-reference/payload-inventory.json build/m5/m53-backend-b
```

Fresh output required on repeats; preserve existing media. Pinned toolchain/default shell unchanged, xorriso1.5.8.pl02/p7zip17.05, UTC/SOURCE_DATE_EPOCH1767225600. **PASS nine host-only tests** with synthetic ordinary files/mocked qemu-img, not real QCOW2/QEMU: exact/bad chains, freeze/hash/child state, existing child preservation, missing confirmations/receipt, writable ancestor refusal, live-QEMU refusal and unsafe paths. **PASS host PowerShell7 parser** for collector under existing invocation-local libraries; Win7 PS2/CMD/runtime NOT RUN. **PASS owned browser logic and shell syntax/local links/whitespace**. Actual ThinkPad launch/permissions, native helper/module/registry behavior and all VxKex install/activation/uninstall/workload controls remain NOT RUN. No claim of a VxKex application rescue.

## Handoff

Shortest path: sync source/private media to ThinkPad; normal DP1 shutdown and actual profile/lifecycle receipt; maintainer prepare→launch fresh child; before-state receipts; **request/record final expanded-servicing approval**; then unmodified normal upstream install→actual inventory→supported Explorer/MSI disable/reboot/verify→Firefox-only enabled workload→deactivated fresh comparison→Python/editor/w76dpi controls→supported uninstall assessment→normal shutdown/host verify/cold extraction. All new native actions are maintainer-only; do not repeat completed DP1 update or unlayered Firefox experiment. Stop/retain failures rather than patching/security weakening.

No agent image/VM operation, actual parent chmod, child creation, VxKex installation/global activation, accepted-DP1 changes, public binary/source redistribution, Update Engine redesign, speculative APIs, physical deployment or main merge. Topic publication contains owned preparation/tests/documentation only; generated media/artifacts/receipts ignored/private. Pending approvals: actual protected-chain/profile validation, explicit stock-default expanded servicing inside child, permitted exact-artifact use. Existing stock-M2.9, host provenance, independent staging, native interruption recovery, snapshot rollback, editor bytes, Aero and physical gates remain open.
