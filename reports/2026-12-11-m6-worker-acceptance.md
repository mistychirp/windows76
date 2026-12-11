# M6.2-A receipt review — identity PASS, overall acceptance BLOCKED

2026-12-11, `m6/image-builder`, starting `d01b4d7e25a0bb3f79f6165b2e5c4eec0828f31f`.
[Minimal recovery handoff](../docs/image-worker-lifecycle-recovery.md).
No guest execution, VM modification or source-media operation by the agent.

## Decision

| Gate | Result / evidence |
|---|---|
| identity-a historical bytes/contract | PASS verification; original collection remains **BLOCKED**, native/adk help87 |
| identity-b corrected bytes/contract | **PASS**, all five command observations coherent |
| OS/tool/dependency inventory | PASS at exported collector-observation scope, not independently executed Windows signature verification |
| Mounted images / storage | Both DISMs report no mounted images; NTFS free83431149568 bytes (~77.7GiB) in identity-b |
| Current host isolation | PASS observed: Worker poweroff, all8NICs none, clipboard/dragdrop disabled, no shared mappings |
| Normal shutdown | **FAIL**: supplied VBox.log records paused GUI poweroff, not normal guest shutdown |
| Security clearance/current servicing readiness | NOT ESTABLISHED; advisories and OS/ESU/use decisions still distinct |
| Overall Worker acceptance | **BLOCKED** |
| Conditional M6.2-B transfer/executor preparation | **BLOCKED by unmet acceptance gate**, not performed |

Do not turn a valid collector receipt or final poweroff state into lifecycle
PASS. No WIM extracted, transfer/installation ISO built, package serviced or new
execution infrastructure introduced behind this failed gate. Existing accepted
M6.1 lock/request definitions and seven-package procedure remain unchanged.

## Exact archive and environment identities

Original private archives retained unchanged at
`build/m6/collector-fix-export-b/{IDENTITY-a.ZIP,IDENTITY-b.ZIP}`:

| Archive | Bytes / SHA256 |
|---|---|
| IDENTITY-a.ZIP |12598 / `774e63e8d29e7639767b90dc5602498a64036c09b5c4ecf9665fd385379d1c48` |
| IDENTITY-b.ZIP |15990 / `85b5b2ae022f805974e176ec5518354c31e971b075e6a154a323c390c6ec6e3c` |

Both environment.json files are **byte-identical**,105214 bytes / SHA256
`5af01345503dd149bbc5e91eeb65178b495b7279461bb9c50ecf1ae909da472a`.
This is the verified **historical Worker identity**, not authorization or a
post-poweroff clean-state guarantee. identity-a receipt SHA256
`61102f294d1ae55e99b95ef375fe57dd3f8d6a129f8da20820d7531ddca3c6d5`;
identity-b receipt SHA256
`aea050640218f4013754378b3250a6ad7a64f3a2688aa14b37dd7dcbb7726cf4`.
Original/corrected collector pins respectively6d9221f8… /2446ac3a… match exact
repository source bytes/history (full pins in preceding correction report).

Verified OS observation: Windows10 Pro Professional AMD64 client,
**10.0.19045.6456**, native Desktop PowerShell, local NTFS output/workspace.
a collected15:56:29–15:56:36UTC; b16:11:52–16:12:04UTC. b free space above is an
actual collection-time observation, not a future storage reservation.

| Tool | File version / SHA256 | Dependencies |
|---|---|---|
| Native `C:\Windows\system32\dism.exe` |10.0.19041.1 / `6a2bc5111b7ea9c4c6fdca0db462187b8b9b1ef009bd2d28a2a0124e3d31b95d` |28 |
| ADK2004 amd64 DISM |10.0.19041.5856 / `08d46131027599b9956aefed0ef653ee41f127ace77b48002b29e5721b58d121` |18 |
| ADK amd64 oscdimg |2.56 / `1779ff09753a3327e66617e8eef680c7e35a428c0b0509173be356d270eb2ba4` |0 in selected directory inventory |

Tool inventories PASS, Valid Microsoft Authenticode observations/executionEligible
true for every tool and all46 dependency records; all lengths/hash fields checked
and contained in hash-verified environment bytes. Native runtime output reports
**10.0.19041.3636**, separately from EXE file version1; ADK runtime5856. No version
normalization or guessed hashes. Dependencies are the collector's scoped directory/
native API inventory, not proof of exhaustive Windows loader closure. Binaries
were not exported/re-executed/re-signed on Linux; publisher trust remains guest
observations, not authentication inferred from SHA256.

## Five commands / raw review

| Command | identity-a | identity-b |
|---|---|---|
| native-help |BLOCKED/87 |PASS/0 |
| native-mounted |PASS/0 |PASS/0 |
| adk-help |BLOCKED/87 |PASS/0 |
| adk-mounted |PASS/0 |PASS/0 |
| oscdimg-help |PASS/1, recognizable usage |PASS/1, recognizable usage |

All raw stderr files empty, no timeout/output-limit/incomplete flags. Both mounted
stdout streams in each run explicitly say **No mounted images found** and success.
a help stdout confirms the invalid trailing LogPath/error87. b help outputs show
DISM version and **ScratchDir-specific option help**, not the whole DISM command
catalog or proof that offline Add-Package/export works. oscdimg2.56 usage/license
text retained; usage1 is not image-generation evidence. All listed file hashes
verified (a14,b16 files, plus independently hashed receipts); no receipt rewritten.

## Lifecycle and isolation

Supplied `worker.txt`:3373 bytes / SHA256
`0b6fc2a99106a76eeb2a313b8498b706747c0e264edef42b6aae9cdac3bad32e`.
Supplied `VBox.log`:236541 bytes / SHA256
`15423e825ff327a6f7e5e579b74a608a96844c38d2085caa0a104f242052cf88`.
Log opens16:07:07.893UTC, covers identity-b timing, ends powered off.
At lines1354–1363 it records RUNNING→SUSPENDING→SUSPENDED and:

```text
GUI: Request for close-action to power VM off.
GUI: Powering VM off..
Changing the VM state from 'SUSPENDED' to 'POWERING_OFF'
```

The16:12:25 poweroff time aligns with the supplied machine profile. This is
positive evidence of GUI forced poweroff, **not missing proof to paper over with
an attestation**. A new read-only current `showvminfo` matches isolated poweroff
fields. No normal-shutdown PASS, full disk audit, repair or structural disk check
claimed. The failed log is preserved, not replaced by a later run.

Temporary NAT for ADK acquisition, process-scoped RemoteSigned and temporary
host-to-guest text clipboard usage are recorded maintainer-reported setup actions;
not independently re-created or proven by these archives. The final supplied
and current host profiles independently show network/clipboard/drag-drop/shares
restored to isolated settings. New transfer later needs a fresh restoration check.
No accepted lab VM or source/media/disk accessed or changed.

## Compatibility issue found and focused fix

Initial safe unpack rejected Windows .NET ZIP entries such as
`commands\native-help.stdout.bin` and `scratch\`. No output was created before
rejection. Updated existing unpacker to normalize **separators only** before
strict relative-name, duplicate/case-alias/link/size/type checks and extraction.
No archive/receipt bytes changed. Added regression for real Windows spelling,
Windows traversal/drive/UNC paths and mixed-separator collisions. No broad
extractor or receipt schema redesign.

An initial synthetic fixture accidentally encoded doubled separators, correctly
failed; fixture corrected to actual single Windows separators. Failed test log
retained; final25 worker tests PASS. Collector20 source checks PASS,1 local
PowerShell parser SKIPPED; unchanged M6.1 suite19 PASS. **64 PASS,1 SKIPPED**.
Native corrected execution is now corroborated by real receipts; no guest
execution by this agent. Linux tests alone are not native execution proof.

Verification/test commands (from trusted checkout; outputs must be fresh):

```bash
python3 -I build/m6/worker-acceptance-a/historical-verifier/tools/verify-image-worker.py --receipts "$PWD/build/m6/worker-acceptance-a/identity-a" --collector-sha256 6d9221f83211d67df581c5ce7023ad75e271d81002de2338f04ce036910b5460 --output "$PWD/build/m6/worker-acceptance-a/verified-a"
python3 -I tools/verify-image-worker.py --receipts "$PWD/build/m6/worker-acceptance-a/identity-b" --collector-sha256 2446ac3a64373428a7437f1f1103d7077682bbd3c863fee8d3ad8c05b1b6965a --output "$PWD/build/m6/worker-acceptance-a/verified-b"
nix develop --offline --no-write-lock-file .#default --command python3 -I tools/test-image-worker.py
nix develop --offline --no-write-lock-file .#default --command python3 -I tools/test-image-worker-collector.py
nix develop --offline --no-write-lock-file .#default --command python3 -I tools/test-image-builder.py
```

Historical verifier reconstructed **unmodified** from trusted git3b9cd60 in a
fresh private `historical-verifier/tools` tree, using its original helper/policy.
First invocation had a private directory-layout error before verification; fixed
by placing exact historical files at expected paths, not editing old code/data.
Original historical contract correctly verifies identity-a as BLOCKED. Current
d01b4d7 verifier verifies b as PASS; modern contract not relaxed to accept a.
Private reproducible outputs under `build/m6/worker-acceptance-a`: archive pins,
identity-a/b trees, original verifier sources, verified-a/b JSON, review-details,
current-worker profile, acceptance decision and failed/final test logs.

## Security review and next gate

Targeted official [ADK downloads/notices](https://learn.microsoft.com/en-us/windows-hardware/get-started/adk-install)
and [servicing patches](https://learn.microsoft.com/en-us/windows-hardware/get-started/adk-servicing)
rechecked. May2025 republished2004 addresses KitBuilder; current notices include
WSIM CVE-2026-25166 and DISM CVE-2026-50435/50409/54987. Listed patch targets are
26100/28000; applicability/remediation for actual native3636/ADK5856 is **not
established** by these pages or valid signatures. No mismatched patch install,
security weakening or Windows11 fallback. Windows10 general support ended
2025-10-14; ESU/current update/use status not established by OS build alone.
No full security clearance granted; applicable fix review or explicit isolated
legacy-research risk decision remains separate from identity acceptance.

**Next:** one maintainer-controlled normal boot/recollection/shutdown cycle per
[minimal recovery](../docs/image-worker-lifecycle-recovery.md), fresh identity-c
and raw lifecycle evidence after forced-poweroff recovery. No reinstall/recreate,
no source mutation/servicing/DP0 integration/ISO reconstruction/main merge. After
normal lifecycle, identity freshness and security/use review pass, proceed directly
with one controlled M6.2-B servicing workflow using existing lock and seven-package
contract. Its requested conditional gate did not pass here; no claim that servicing
media/runner is ready. Commit/push actual verified findings and small ZIP fix only.
Private/raw evidence remains ignored; no binaries/personal dumps published.
