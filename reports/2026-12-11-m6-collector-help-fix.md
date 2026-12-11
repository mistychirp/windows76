# M6.2-A.1 — DISM help ordering correction

2026-12-11, `m6/image-builder`, starting `3b9cd60ef5bdfdd4aa5e92ded7437dd4bed69907`.
**Host/static correction PASS; corrected native run and scratch servicing NOT RUN.**
[Minimal transfer/rerun/export/isolation commands](../docs/image-worker-collector-rerun.md).

## Maintainer-reported observations — no independently supplied receipt bundle

Windows76-WORKER operational under VirtualBox, Windows10 AMD64, ADK2004 Deployment
Tools installed. Acquisition layout exit0,245 files/1252222437 bytes; bootstrapper
10.1.19041.5856, Authenticode Valid/Microsoft Corporation, reported SHA256
`79ffc10e1a7e2e699083467db601d9747f71a419981b458063de1a86fd8c47dd`.
This is an observed bootstrapper identity, **not installed tool/environment hashes**
or a new independent publisher/security clearance. No binaries/layout inspected
or downloaded here. No reinstall needed.

Reported tools: native DISM file10.0.19041.1, reported runtime10.0.19041.3636;
ADK DISM10.0.19041.5856; oscdimg2.56. Preserve file/runtime versions separately.
Reported collector hash matches independently hashed original repo script:
`6d9221f83211d67df581c5ce7023ad75e271d81002de2338f04ce036910b5460`.
Native PS5.1 parse PASS; first collection **identity-a BLOCKED/exit2**.
All three tool/dependency identity inventories reported PASS, signatures Valid,
executionEligible True. Command observations:

| Command | Reported result/exit |
|---|---|
| native-help | BLOCKED/87 |
| native-mounted | PASS/0 |
| adk-help | BLOCKED/87 |
| adk-mounted | PASS/0 |
| oscdimg-help | PASS/1, NONZERO_HELP_OBSERVED |

Reported native stdout: Error87, invalid `/LogPath:commands\native-help.dism.log`,
**"Ensure that /? is the last option listed on the command-line."** Independent
manual invocations (maintainer, not this agent) of each DISM with/? returned full
help and0. This identifies a collector argument-order defect, not signature,
ADK installation or tool absence. Retain original identity-a/error87/logs/script.
No reinterpretation as successful help; no fake new receipt/hash/state.

Temporary Worker NAT for acquisition and process-only RemoteSigned used during
setup are recorded as maintainer-reported deviations from initially offline
preparation. Not reproduced here. Process policy expires at process close;
restore and check actual isolation before servicing, no persistent policy or
Bypass/Unrestricted/security weakening. Existing OS/ADK advisory/ESU/use decisions
remain separate from compatibility and signatures.

## Independently observed now

Read-only `VBoxManage showvminfo Windows76-WORKER --machinereadable` saved privately
as `build/m6/collector-help-fix-a/worker-profile.txt`:

- Worker poweroff; nic1..nic8=none: **current network isolation observed**.
- clipboard=bidirectional and draganddrop=bidirectional.
- Broad machine mapping Windows76-transfer→retained transfer directory present.

Thus **full restored isolation NOT PASS**: clipboard/dragdrop/broad share need
Worker-only maintainer restoration. Agent changed no VM setting, started no VM,
accessed no guest disk/share contents or existing lab VM. New instructions disable
clipboard/drag/drop, remove only the Worker mapping, use one minimal read-only
collector share and fresh empty export share temporarily, then remove/check them.
No NAT re-enable needed for correction. No host packages/configuration changes.

## Correction and regressions

Only native-help/adk-help argument arrays become:
`/English /LogPath:commands\ID.dism.log /ScratchDir:scratch /?`.
Mounted inventory/oscdimg commands unchanged. Independent Linux exact command
contract and associated fixtures updated. No change to zero-exit/signature/
dependency/process/timeout/output logic, M6.1, requests or servicing definitions.

Corrected collector SHA256:
`2446ac3a64373428a7437f1f1103d7077682bbd3c863fee8d3ad8c05b1b6965a`.
Run to fresh `C:\W76\Worker\identity-b`, not identity-a. Verifier for this revision
rejects old misordered help arguments; old receipts stay historical and can be
reviewed with original revision. No mutation to legitimize old result.

Commands run in pinned offline Nix shell:

```bash
nix develop --offline --no-write-lock-file .#default --command python3 -I tools/test-image-worker-collector.py
nix develop --offline --no-write-lock-file .#default --command python3 -I tools/test-image-worker.py
nix develop --offline --no-write-lock-file .#default --command python3 -I tools/test-image-builder.py
sha256sum tools/collect-image-worker.ps1
git diff --check
```

Private logs: `build/m6/collector-help-fix-a/{collector-tests,worker-tests,m61-tests}.txt`.
**PASS:**20 collector source-contract checks (including both DISM help arrays
end/? with retained owned options);24 worker/receipt tests (including rejection
of old ordering and error87 falsely marked PASS for both tools; coherent BLOCKED
remains BLOCKED);19 unchanged M6.1 tests. **63 PASS,1 SKIPPED**: optional local PS
parser unavailable. Previous maintainer PS5.1 parser PASS applies to the **old**
script, not a claim that corrected native parsing/execution happened. Tests are
host synthetic/static, not Windows DISM execution. No old failed artifacts deleted.

## Handoff

Maintainer transfers **only corrected collector**, verifies exact hash, runs
native parser/process-scoped reviewed RemoteSigned and identity-b, exports both
success/failure honestly, normally shuts down and restores/checks isolation.
Independent Linux receipt verification and manual signature/mount/security review
follow. No inferred OS build/UBR or tool hashes; actual receipt bundle needed.
No normal-shutdown/structural/full-disk audit in this corrective session; no guest
or protected disk touched. No WIM mutation/servicing/VM recreation/Windows or ADK
reinstall/new architecture/unrelated research/main merge. Corrected native run
and servicing **NOT RUN** until actual maintainer actions.

STATUS/ROADMAP and focused findings updated; owned code/docs/report only committed
and pushed to the existing topic branch. Private evidence remains ignored, no
upstream binary or raw personal data published. Pending: identity-b native run,
independent receipts and restored-isolation confirmation, then separate scratch
servicing authorization. Rollback is reviewed source revert; preserve identity-a
and any identity-b evidence, never reinstall or clean failed data to hide results.
