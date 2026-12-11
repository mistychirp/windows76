# M6.2-B.2 focused checkpoint: persistent DISM helpers and baseline pending

2026-12-12; topic `m6/image-builder`, starting `8c739e0`.
**Worker remains RUNNING, isolated, run-002 mount restored, per maintainer.**
Agent issued no VBoxManage/guest command, mount/unmount, shutdown, VM change or
ISO rebuild. M6.2-A stays accepted. Preserve run-001/run-002, both original ISOs
and both exported archives. Corrected native execution/Add-Package NOT RUN.

## Verified observations

Original archives hashed unchanged:
- SCRATCH-B.ZIP: `87860d3ec74e4139c2e3ad2fccddc05a00baa318758f6d0881c9cd0d0bad22ca`.
- DIAGNOSTIC-B.ZIP: `69011748a2a42dbbf2c0a4cce4e5c6f3a2eb2087fa1d54b36358aafd5610260b`.

Existing bounded servicing extraction to fresh `build/m6/scratch-evidence-b`;
existing independent response validator **PASS as FAIL receipt**, all referenced
artifact hashes verified, output under `build/m6/scratch-b2-review/response-validation`.
Diagnostic archive extracted separately to `build/m6/scratch-diagnostic-b` only
after validating exact five names (mount-after.txt, packages.log, packages.txt,
processes.txt, remount.log), no aliases/links/encryption/traversal, per-file128MiB
and total512MiB bounds. Original ZIPs and all guest data preserved.

Executed rows PASS: preflight, hash-source-before, source-index, copy-source,
export4→1, export-inventory, mount1, cab-KB3020369. before-KB3020369 FAIL native
signed exit -1051655916 =0xC1510114. Raw log: RpcCommIsImageMounted0x800706BA,
invalid target state. Failure diagnostics mount-inventory PASS but **Needs Remount**,
count1; hash-source-after PASS. No Add-Package, commit or reopen ran; no seven-KB
integration occurred. Export created a new candidate and mount did change guest
workspace state; do not call this a no-WIM-operation run. Original source-before/
after hashes both `6439b89b59bf07dda1c3a345fc76a97f207fabf698a5946271eb676de053d62f`.
Native parsing and all17 parser regressions PASS are maintainer observations.

Separate diagnostics corroborate successful manual remount, Get-Packages success,
restored mount index1 read/write **Ok**, and wimserv PID4484. RPC services running/
absence of wimserv immediately after failure are maintainer observations; these
were not independently re-executed. Original failed receipt predates recovery;
do not rewrite Needs Remount as Ok. Complete diagnostic inventory has15 entries:
10 Install Pending,5 Installed, before any newly selected package integration.

Supplied live export profiles/log show the single transient writable mapping;
log confirms automount=false/empty point/create_symlinks=false. Human profile
prints writable but does **not** print a symlink-policy enum on this build; do
not claim that missing field was independently verified. Post-removal after.txt
shows running, NIC1..8 none, disabled clipboard/file-transfer/drag-drop and no
SharedFolder mapping. This is removal/restoration evidence, **not shutdown**.
Current continued mounted/running state remains maintainer-reported; no new live
query was issued because the task expressly prohibits VM commands.

## Lifetime finding and minimal correction

Old per-command job was configured JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE, then its
last handle explicitly closed even on successful DISM parent exit. Windows
assigns child processes to the job by default; closing it kills descendants.
This code-level defect is confirmed by documented Win32 semantics. Native mount
success followed by unavailable WIM RPC helper, and recovery outside the wrapper,
strongly corroborate it as the observed failure cause; no process-termination
trace proving exactly which PID the old job killed was supplied.

Corrected helper retains suspended launch, job assignment before resume, explicit
inherited handle list, minimal child environment,2h deadline,16MiB streams and
512MiB evidence bounds. It closes the job on timeout/output failure as before.
Only after parent **exit0 AND complete bounded capture** does the native-DISM
call clear that job's kill-on-close flag before closing its handle. Windows then
retains the job until its remaining helper processes finish their mount lifetime.
No breakaway flags; no broad uncontained launch; no service-name kills; no auto
remount. Nonzero/3010/exception/incomplete capture retains owned-job kill behavior;
previously preserved helper jobs are never killed by later command failures.
Expand keeps kill-on-close even on success. A new C# namespace V2 avoids stale
in-process Add-Type reuse, and command evidence records whether successful
descendants were preserved. Failed capture remains failure, not success.

`tools/test-image-worker-process-lifetime.ps1` extracts only the constant helper
AST and compiles a synthetic parent/child executable. Five executable cases:
child survives successful capture **and a subsequent command**; nonzero retains
exit7 and kills owned child; timeout records timeout/kills owned child; bounded
output overflow records limit/kills child; opt-out kills descendant even on0.
Only fixture PID+path-verified children are cleaned up; no service processes.
Fixture children have60s self-expiry; test files/captures retained. This script
never runs the runner body, DISM or a WIM operation.

Focused runner suite **30PASS/3SKIPPED** (native parser, mount-functions runtime,
Windows process-job regression unavailable here). No host PowerShell/runtime
installed/acquired. Executable process regression/native corrected parse/C#
compile **NOT RUN**, not source checks presented as native execution. Existing
synthetic negative receipt/pending guards remain tested; no unrelated suite or
historical collector campaign. No new transfer ISO built.

## Exact ten pre-existing pending package identities

All below are **Install Pending**, not Installed or newly added:

1. `Microsoft-Windows-Client-LanguagePack-Package~31bf3856ad364e35~amd64~en-US~6.1.7601.17514`
2. `Microsoft-Windows-Client-Refresh-LanguagePack-Package~31bf3856ad364e35~amd64~en-US~6.1.7601.17514`
3. `Microsoft-Windows-IE-Troubleshooters-Package~31bf3856ad364e35~amd64~en-US~6.1.7601.17514`
4. `Microsoft-Windows-InternetExplorer-Optional-Package~31bf3856ad364e35~amd64~en-US~8.0.7601.17514`
5. `Microsoft-Windows-LocalPack-AU-Package~31bf3856ad364e35~amd64~~6.1.7601.17514`
6. `Microsoft-Windows-LocalPack-CA-Package~31bf3856ad364e35~amd64~~6.1.7601.17514`
7. `Microsoft-Windows-LocalPack-GB-Package~31bf3856ad364e35~amd64~~6.1.7601.17514`
8. `Microsoft-Windows-LocalPack-US-Package~31bf3856ad364e35~amd64~~6.1.7601.17514`
9. `Microsoft-Windows-LocalPack-ZA-Package~31bf3856ad364e35~amd64~~6.1.7601.17514`
10. `Package_for_KB2534111~31bf3856ad364e35~amd64~~6.1.1.0`

Microsoft's package servicing documentation says offline Install Pending can
represent online actions to be processed when booted; subsequent dependent
actions cannot be processed until those complete. Add-Package does not perform a
full dependency check. The documented WinPE pending-state exception does not
apply to this Windows7 Client install image. This does **not** establish that
all10 are harmless or that Win7 KB3020369→KB3125574→… can proceed without boot.
Nor does the evidence prove installation/capture is necessarily required first.
**Pending policy unresolved/BLOCKED; Assert-InventorySafe unchanged.** No global
baseline whitelist, CBS changes, pending.xml edits, PreventPending/IgnoreCheck or
required primary state weakening.

Smallest next policy experiment, **separate approval required**, not implemented:
create one fresh independent disposable source4→index1 copy, record its exact10
baseline pending identities/Get-PackageInfo, and attempt only the already-pinned
KB3020369 through native documented Add-Package with full logs and before/after
inventory. No continuation to KB3125574, no commit/boot/automatic retry; preserve
pending/new transitions and exit. This differentiates whether the first servicing
prerequisite can be staged against this baseline, but a success alone cannot
approve the complete sequence. If actual CBS rejects due pending online work,
smallest alternative is independent baseline installation to a **new disk**,
normal supported boot/finalization and supported generalized capture, with new
hash/provenance/lock review; do not silently substitute it for the original WIM.
Those deployment/capture actions remain unapproved/NOT RUN. An additional
read-only package-info inquiry is safe but alone cannot prove Add-Package works.

## Exact next maintainer actions — existing mount stays unchanged

1. Leave Worker running/offline, restored run-002 mount intact. Do not rerun the
   full runner (it correctly refuses existing root/mounts), add packages, commit,
   discard, remount again, kill wimserv, restart or shut down at this checkpoint.
2. For correction verification, stage only reviewed corrected runner + lifetime
   test via a separately approved narrow transfer; remove that transfer before
   any native image query. No multi-gigabyte ISO rebuild needed. Files need only
   reside in a new guest directory such as `C:\W76\B2`; never overwrite old scripts.
3. Verify corrected runner SHA256 `de0aa5d517986a754a187ed42b4f0a05e916ec05a29a8803f7cad6916150d134` and lifetime-test SHA256
   `3721745fc964bc3c366aa4d4c96ba81e5a5a1e7d230132df29b7d137af07a96c`. In native elevated PowerShell5.1,
   respect existing RemoteSigned/GPO (no bypass), then run this **test only**:

```powershell
& C:\W76\B2\test-image-worker-process-lifetime.ps1 -RunnerPath C:\W76\B2\run-image-worker.ps1
# Require PASS 5 executable process-lifetime cases. It compiles ONLY helper/fixture.
# The helper V2 remains loaded in this PowerShell session; runner body never ran.
```

4. Only after PASS, in that same session, make fresh read-only verification output
   (no image repair or package addition):

```powershell
$verify = 'C:\W76Scratch\b2-readonly'
if (Test-Path -LiteralPath $verify) { throw 'Preserve prior evidence; stop' }
New-Item -ItemType Directory $verify | Out-Null
New-Item -ItemType Directory ($verify + '\evidence') | Out-Null
New-Item -ItemType Directory ($verify + '\scratch') | Out-Null
$dism = 'C:\Windows\system32\dism.exe'
if ((Get-FileHash -LiteralPath $dism -Algorithm SHA256).Hash.ToLowerInvariant() -ne '6a2bc5111b7ea9c4c6fdca0db462187b8b9b1ef009bd2d28a2a0124e3d31b95d') { throw 'Wrong DISM; stop' }
foreach ($id in 1,2) {
    $argv = '/English /Image:C:\W76Scratch\run-002\mount /Get-Packages /Format:List /ScratchDir:' + $verify + '\scratch /LogPath:' + $verify + '\evidence\packages-' + $id + '.dism.log'
    $r = [Windows76.ScratchWorkerV2.Capture]::Run($dism, $argv, ($verify + '\evidence'), ($verify + '\evidence\packages-' + $id + '.stdout.bin'), ($verify + '\evidence\packages-' + $id + '.stderr.bin'), 120000, 16777216, 536870912, $true)
    $r | Format-List *
    if ($r.ExitCode -ne 0 -or $r.TimedOut -or $r.OutputLimitExceeded -or $r.CaptureIncomplete -or -not $r.SuccessfulDescendantsPreserved) { throw 'Capture failed; preserve, no remount/retry' }
}
# Independent supported inventory; read-only, capture immediate native exit.
& $dism /English /Get-MountedWimInfo "/ScratchDir:$verify\scratch" "/LogPath:$verify\evidence\mounts.dism.log" | Out-File -Encoding utf8 ($verify + '\evidence\mounts.txt')
$mountExit = $LASTEXITCODE
"MOUNT_INVENTORY_EXIT=$mountExit"
Get-Process wimserv -ErrorAction SilentlyContinue | Format-List Id,ProcessName,StartTime
# Expect run-002 index1 mount Status Ok, both package queries exit0, same10 pending.
# Keep mounted/running; return actual outputs. NO Add-Package or full runner yet.
```

A read-only query against an already manually restored wimserv may reuse that
pre-existing service; it does not by itself prove a new mount-created helper
survives. The synthetic child regression covers the corrected handle semantics;
a later separately approved **fresh disposable mount** test must establish the
full native mount→Get-Packages behavior before another servicing run. Do not use
the existing mount as an automatic remount workaround or mutate it for this test.
If test/query fails, preserve everything and stop; no cleanup of the current WIM.

## Authoritative sources and reproducibility

- [Microsoft Job Objects](https://learn.microsoft.com/en-us/windows/win32/procthread/job-objects): default child membership; closing last kill-on-close handle kills associated processes; without that flag job persists until all processes terminate.
- [Microsoft DISM package servicing](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/dism-operating-system-package-servicing-command-line-options): Install Pending online-action limitations and incomplete dependency checks. Modern documentation is not a Win7-specific certification of these10 states.

Actually run: SHA256 of both archives; bounded separate extractions; existing
`image-worker-request.py validate-response` with accepted lock/environment and
preparation-b request; diagnostic full inventory parsing; focused
`nix develop --offline --no-write-lock-file .#default --command python3 -I tools/test-image-worker-runner.py`;
`git diff --check`. No large source/media/disk rehash or VM query performed for
this focused checkpoint; accepted source pins plus actual source-before/after
receipt reused. A temporary inventory-count assertion expected16 and failed;
correct inspection finds15 complete entries (10 pending+5 installed); no input
or receipt was changed to satisfy the check.
