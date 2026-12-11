# M6.2-B: first real scratch WIM run — maintainer only

2026-12-11. [M6.2-A bounded acceptance](../reports/2026-12-11-m6-worker-final-acceptance.md).
**Preparation only; guest execution, WIM servicing, finalization and runtime
acceptance NOT RUN.** This is not an M6.1 executor or final installation ISO.
Use only Windows76-WORKER; never attach/change accepted lab VMs or their disks.
All [bounded offline-use conditions](image-worker-recovery-c-review.md) remain
mandatory. Risk acceptance is not remediation/security clearance.

## Prepared interfaces and fixed inputs

`tools/prepare-image-worker-scratch.py` uses the retained accepted M6.1 lock,
existing private path map and verified identity-c environment. It validates
pinned Nix tools, original ISO before/after, copies exactly seven selected MSUs
and retained authenticity receipts, streams only `sources/install.wim`, and
checks its exact bytes/hash. It emits fixed request/operation/template metadata,
owned runner/collector source, manifest and a **nonbootable data disc**, then
streams every file back from the completed disc and checks each byte count/hash.
It never executes guest code. Failed output stays preserved; choose a fresh name.

```bash
nix develop --offline --no-write-lock-file .#default --command \
  python3 -I tools/prepare-image-worker-scratch.py \
  --input-lock build/m6/m61-inspect-e/input-lock.json \
  --path-map build/m6/m61-inputs/paths.json \
  --environment build/m6/worker-recovery-review-c/identity-c/environment.json \
  --output build/m6/scratch-preparation-a
```

Accepted input-lock SHA256:
`a3714b60291615cc5db3cb9ec15af9115db6e581d69cc415b121f2b42274e16f`.
Worker environment SHA256:
`5af01345503dd149bbc5e91eeb65178b495b7279461bb9c50ecf1ae909da472a`.
Source ISO:
`36f4fa2416d0982697ab106e3a72d2e120dbcdb6cc54fd3906d06120d0653808`.
Source WIM:2954401643 bytes,
`6439b89b59bf07dda1c3a345fc76a97f207fabf698a5946271eb676de053d62f`.
Package hashes/CAB identities and order remain those in the existing
[fixed servicing procedure](image-worker-servicing.md); no added input selection.
Authenticity receipts are preserved reviewed guest observations, not fresh Linux
Authenticode verification or new trust derived from hashes.

## Actual prepared media receipt

Private `build/m6/scratch-preparation-a/scratch-inputs.iso` is3893358592 bytes,
SHA256 `7eebeb52d10ae81a9d8959b4ee3f3d0cce902ba6be3c68f1ef2e1c5eb5e7236c`.
All18 files (17 payload/metadata/script files plus manifest) read back **PASS**.
Manifest2149 bytes, SHA256
`0e6dba9e03ae4b4e4fa09925d49913894e5165f2ce70b378bee5ed8649677e37`.
Runner SHA256
`48740aba7f27f851a6a8b23dd01a93142970b7316725df1796c7b829ff19347f`.
These are actual completed artifact pins, not values to regenerate or replace in
guest when a check fails. Rebuilding media may change disc/manifest identity;
review and update pins deliberately before a new run. [Evidence and101PASS/2SKIPPED](../reports/2026-12-11-m6-scratch-preparation.md).

## Attach input disc — explicit future maintainer action

Confirm Worker powered off, all8NICs none, clipboard/file transfer/drag/drop off,
no shares, USB/EHCI/XHCI/VRDE/UART/LPT off. No snapshots or guest actions by agent.
The accepted Worker topology has SATA port0 disk, port1 old tools DVD, port2
Guest Additions DVD, port3 empty. Replace **only the Worker port1 DVD**:

```bash
VBoxManage showvminfo Windows76-WORKER --machinereadable
VBoxManage storageattach Windows76-WORKER --storagectl SATA --port 1 --device 0 \
  --type dvddrive --medium "$PWD/build/m6/scratch-preparation-a/scratch-inputs.iso"
VBoxManage showvminfo Windows76-WORKER --machinereadable
VBoxManage startvm Windows76-WORKER --type gui
```

No share/NAT/clipboard transfer is needed. Do not enable one to paste commands.
Type the reviewed guest commands. The data disc has no installer/autorun/boot
payload. Do not boot or deploy candidate images.

## Guest preflight and explicit run

Use elevated **native AMD64 Windows PowerShell5.1** inside disposable Worker.
Check no other administrator/tool writer is servicing images. Existing Group
Policy/signature restrictions win; no Bypass/Unrestricted/persistent policy edit.
The actual current environment must match the accepted OS/tool/dependency pins;
the runner records current checks, not a repeat historical collector experiment.
Native System32 expand.exe was not historically collector-pinned; the runner
requires current Valid Microsoft Authenticode and records/rechecks its observed
hash/version separately. Any discrepancy/error stops; no reinstall/update/retry.

```powershell
Get-ExecutionPolicy -List
Set-ExecutionPolicy -Scope Process -ExecutionPolicy RemoteSigned -Force
$discs = @(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=5' | Where-Object VolumeName -eq 'W76SCRATCH')
if ($discs.Count -ne 1) { throw 'Expected exactly one W76SCRATCH data disc' }
$media = $discs[0].DeviceID + '\'
# Check runner and manifest against the exact host-reviewed SHA256 pins below
# before executing any script. Never replace pins with a newly observed value.
$runner = Join-Path $media 'run-image-worker.ps1'
if ((Get-FileHash -LiteralPath $runner -Algorithm SHA256).Hash.ToLowerInvariant() -ne '48740aba7f27f851a6a8b23dd01a93142970b7316725df1796c7b829ff19347f') { throw 'Wrong runner bytes; stop' }
$tokens = $null; $parseErrors = $null
[System.Management.Automation.Language.Parser]::ParseFile((Join-Path $media 'run-image-worker.ps1'), [ref]$tokens, [ref]$parseErrors) | Out-Null
if ($null -ne $parseErrors -and $parseErrors.Count -ne 0) { $parseErrors | Format-List; throw 'Runner parse failed; preserve errors' }
if (-not (Test-Path -LiteralPath C:\W76Scratch)) { New-Item -ItemType Directory C:\W76Scratch | Out-Null }
# Explicit maintainer run action only, AFTER native parse/preflight review.
if ((Get-FileHash -LiteralPath (Join-Path $media 'input-manifest.json') -Algorithm SHA256).Hash.ToLowerInvariant() -ne '0e6dba9e03ae4b4e4fa09925d49913894e5165f2ce70b378bee5ed8649677e37') { throw 'Wrong input manifest; stop' }
& $runner -MediaRoot $media -WorkspaceRoot C:\W76Scratch\run-001 -ExpectedManifestSha256 '0e6dba9e03ae4b4e4fa09925d49913894e5165f2ce70b378bee5ed8649677e37' -ExecuteScratchServicing
$servicingExit = $LASTEXITCODE
"SCRATCH_SERVICING_EXIT=$servicingExit"
# Preserve any FAIL/BLOCKED/3010/pending evidence. No automatic retry/cleanup.
```

The explicit `-ExecuteScratchServicing` switch is the maintainer run action;
request.json deliberately remains `execution_authorized:false`. It does not
authorize a general JSON command interpreter, arbitrary DISM or remote execution.
Fresh owned NTFS root, minimum32GiB actual free space, approved identities and
zero mounted images are required. Existing roots/mounts are never reused/cleaned.

Only source index4 is independently copied/exported to new sole index1 LZX/max;
original disc bytes remain immutable. Fixed per-KB CAB hash selection,
before/add/after/primary logs and inventories are retained. Exit3010 or pending
stops mutation for review, not success/retry/automatic commit. Required primary
Superseded/Absent/Unknown cannot substitute for Installed. Exact state112 booted
acceptance remains NOT RUN even if a complete reopened candidate is observed.
The runner does not automatically finalize/boot/apply/install anything.

## Evidence/export and normal shutdown

Evidence is `C:\W76Scratch\run-001\evidence\response.json` plus referenced
artifacts under that **evidence directory only**. Candidate/source WIMs, MSUs,
CABs, mount/scratch and unrelated Windows data stay outside the evidence ZIP.
Preserve the whole guest workspace including failed mounts; no deletion or
unmount is implied by making a receipt archive. Check raw exit and response;
FAIL/BLOCKED/pending is a valid negative result to return, not permission to retry.

Only **after the runner has returned and all servicing processes have ended**,
maintainer may add one fresh empty export share; do not invoke servicing again
while it exists. If execution hung or a process remains active, stop and report
instead of exporting through a broader integration channel.

```bash
# Desktop, ONLY after confirmed runner termination; new empty output required.
mkdir -m 700 build/m6/scratch-export-a
VBoxManage sharedfolder add Windows76-WORKER --name W76SCRATCHEXPORT \
  --hostpath "$PWD/build/m6/scratch-export-a" --transient
VBoxManage sharedfolder modify Windows76-WORKER --name W76SCRATCHEXPORT \
  --readonly false --automount false --auto-mount-point '' --symlink-policy forbidden
# If configuration fails or restrictions cannot be confirmed, stop/export BLOCKED.
# No other share, NIC or clipboard activation.
```

Guest elevated PowerShell, after terminated runner (not in parallel):

```powershell
if (Test-Path -LiteralPath C:\W76Scratch\SCRATCH-A.ZIP) { throw 'Preserve existing archive' }
Add-Type -AssemblyName System.IO.Compression.FileSystem
[IO.Compression.ZipFile]::CreateFromDirectory('C:\W76Scratch\run-001\evidence', 'C:\W76Scratch\SCRATCH-A.ZIP', [IO.Compression.CompressionLevel]::Optimal, $false)
[IO.File]::Copy('C:\W76Scratch\SCRATCH-A.ZIP', '\\VBOXSVR\W76SCRATCHEXPORT\SCRATCH-A.ZIP', $false)
Stop-Computer
```

Wait for Windows itself to finish shutdown. No VM close-button poweroff, pause,
reset, saved state or forced restart. If hung, preserve and report exact visible
state. Record truthful exact shutdown action/observation separately.

```bash
# Desktop, after normal guest shutdown; preserve new raw lifecycle evidence.
VBoxManage showvminfo Windows76-WORKER --log 0 > build/m6/scratch-export-a/VBox.log
# Transient share should disappear at poweroff; verify absence, do not assume it.
VBoxManage showvminfo Windows76-WORKER --machinereadable > build/m6/scratch-export-a/worker.txt
sha256sum build/m6/scratch-export-a/SCRATCH-A.ZIP
python3 -I tools/image-worker-transfer.py unpack-servicing \
  --archive build/m6/scratch-export-a/SCRATCH-A.ZIP \
  --output build/m6/scratch-evidence-a
python3 -I tools/image-worker-request.py validate-response \
  --input-lock build/m6/m61-inspect-e/input-lock.json \
  --request build/m6/scratch-preparation-a/media/request.json \
  --response build/m6/scratch-evidence-a/response.json \
  --evidence build/m6/scratch-evidence-a \
  --worker-environment-sha256 5af01345503dd149bbc5e91eeb65178b495b7279461bb9c50ecf1ae909da472a \
  --output build/m6/scratch-response-validation-a
# Independent original-media recheck after the guest experiment (no image writes).
python3 -I - <<'PY'
import hashlib, json
with open('build/m6/m61-inputs/paths.json') as f:
    rows = json.load(f)['inputs']
source = next(row['path'] for row in rows if row['id'] == 'source-iso')
with open(source, 'rb') as f:
    digest = hashlib.file_digest(f, 'sha256').hexdigest()
assert digest == '36f4fa2416d0982697ab106e3a72d2e120dbcdb6cc54fd3906d06120d0653808', digest
print('PASS original ISO unchanged:', digest)
PY
```

Extractor retains collector safeguards and uses a separate bounded servicing mode:
512MiB archive/expanded total,128MiB/file,2048 entries; no links/encryption,
traversal/UNC/drives or mixed-separator/case aliases. Oversized export is BLOCKED,
not an excuse to raise limits blindly or drop logs. Original collector32MiB/8MiB
bounds remain unchanged. Metadata validation is not authentication or proof that
an operation actually ran. Independently review raw logs/states, original ISO
identity, complete source hash agreement, exact mounts/owned paths and lifecycle.

## Stop, rollback and next gate

On error, retain response/raw outputs/DISM and CBS logs, request/environment pins,
actual owned mount/candidate/source and pending states. Never global cleanup,
delete a mounted path, edit CBS/pending metadata or disable security/signatures.
Only after separate review may maintainer authorize discard of the **exact owned
scratch mount**; the runner performs no blind failure cleanup. If unmount fails,
leave evidence/state intact. A pending candidate/finalization path requires a
separate smallest independent new-disk review, not automatic boot or ISO rebuild.

No existing VM disk was fully rehashed/audited in this host preparation; routine
read-only profile checks suffice for that scope. Original source ISO and actual
prepared transfer inputs/disc are fully hashed at this evidence gate. Test/static
results and actual media identities are recorded in the preparation report;
native PowerShell parse/run and guest scratch servicing remain NOT RUN unless
subsequent maintainer evidence establishes them.
