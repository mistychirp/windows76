# M6.2-B.3 — direct KB3020369-only feasibility handoff

2026-12-12; starting `def6e0e`, branch `m6/image-builder`.
**PROPOSED: separate maintainer approval and execution only. NOT RUN.**
Automated runner remains **BLOCKED**; its V2 regression is not a prerequisite
for this direct-native experiment. No Capture helper, other KB, commit or boot.

## Recorded V2 failure

Maintainer reports both corrected script pins matched. First lifetime-success
case failed: `Complete zero exit must preserve helpers`. Separate fixture capture
returned ExitCode0, TimedOut=False, OutputLimitExceeded=False,
CaptureIncomplete=True, SuccessfulDescendantsPreserved=False; child PID file
exists, both streams empty. No DISM query ran through V2. These are supplied
native observations, not independently reviewed raw artifacts. Inherited pipe
handles are a **hypothesis**, not a proven cause. No further wrapper redesign
or claim of corrected native success in this checkpoint.

## Approval boundary / existing mount

Approval must cover exactly: new scratch export/mount and **one** KB3020369
Add-Package despite the recorded original baseline pending states, solely to
observe native CBS acceptance/refusal. This does not declare those states safe,
change the runner guard or authorize continuation. Keep Worker isolated (all
NICs none; no shares, clipboard/file transfers/drag/drop, passthrough or VRDE),
no concurrent administrator/servicer. Native elevated AMD64 PowerShell5.1 only.

**Leave `C:\W76Scratch\run-002` and its restored mount intact.** No remount,
unmount, commit, cleanup, service kills or reboot. Inventory must show exactly
that known candidate/index1 mount, Status Ok; any other/unhealthy mount means
STOP. The experiment mounts a *different*, freshly exported WIM at run-003.
If parallel mounting is refused, stop: do not alter run-002 to work around it.
Preserve run-001, both ISOs, all archives and failed fixture data.

## Direct commands — type only after separate approval

No scripts/process wrapper need transferring. Use the existing W76SCRATCH disc
and retained CAB; do not overwrite paths. Commands below use PowerShell native
redirection for text stdout/stderr plus complete per-command native DISM logs.
Capture `$LASTEXITCODE` immediately; do not pipe native DISM to a logger.

```powershell
# PS5.1 may expose native stderr as error records: retain it without skipping exit capture.
$ErrorActionPreference = 'Continue'
$dism = 'C:\Windows\system32\dism.exe'
if ((Get-FileHash $dism -Algorithm SHA256).Hash.ToLowerInvariant() -ne '6a2bc5111b7ea9c4c6fdca0db462187b8b9b1ef009bd2d28a2a0124e3d31b95d') { throw 'Wrong DISM' }
$discs = @(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=5' | Where-Object VolumeName -eq 'W76SCRATCH')
if ($discs.Count -ne 1) { throw 'Expected one reviewed input disc' }
$source = $discs[0].DeviceID + '\inputs\install.wim'
if ((Get-FileHash $source -Algorithm SHA256).Hash.ToLowerInvariant() -ne '6439b89b59bf07dda1c3a345fc76a97f207fabf698a5946271eb676de053d62f' -or (Get-Item $source).Length -ne 2954401643) { throw 'Wrong original WIM' }
$originalCab = 'C:\W76Scratch\run-002\cabs\KB3020369\servicing.cab'
$cabPin = '8055aee7505334933304c52a7e59dfb475c2745aaed1a8dc2cf55b6428cad4ae'
if ((Get-FileHash $originalCab -Algorithm SHA256).Hash.ToLowerInvariant() -ne $cabPin) { throw 'Wrong CAB' }
$root = 'C:\W76Scratch\run-003'
if (Test-Path $root) { throw 'Preserve existing run-003; stop' }
# Verify existing local parent/ancestors are not reparse/compressed/encrypted.
foreach ($p in 'C:\', 'C:\W76Scratch', $originalCab, (Split-Path $originalCab), 'C:\W76Scratch\run-002', 'C:\W76Scratch\run-002\cabs') {
    if ((Get-Item -Force -LiteralPath $p).Attributes -band ([IO.FileAttributes]::ReparsePoint -bor [IO.FileAttributes]::Compressed -bor [IO.FileAttributes]::Encrypted)) { throw 'Unsafe storage path' }
}
$volume = New-Object IO.DriveInfo('C:\')
if ($volume.DriveType -ne [IO.DriveType]::Fixed -or $volume.DriveFormat -ne 'NTFS' -or $volume.AvailableFreeSpace -lt 34359738368) { throw 'Need fixed NTFS and 32GiB free' }
New-Item -ItemType Directory $root -ErrorAction Stop | Out-Null
# Restrict the fresh root before creating child files; preserve on any error.
$acl = New-Object Security.AccessControl.DirectorySecurity
$acl.SetAccessRuleProtection($true, $false)
$admins = New-Object Security.Principal.SecurityIdentifier('S-1-5-32-544')
$acl.SetOwner($admins)
foreach ($sid in 'S-1-5-32-544','S-1-5-18') {
    $identity = New-Object Security.Principal.SecurityIdentifier($sid)
    $rule = New-Object Security.AccessControl.FileSystemAccessRule($identity,'FullControl','ContainerInherit,ObjectInherit','None','Allow')
    $acl.AddAccessRule($rule)
}
Set-Acl -LiteralPath $root -AclObject $acl -ErrorAction Stop
foreach ($name in 'logs','scratch','mount') { New-Item -ItemType Directory ($root + '\' + $name) -ErrorAction Stop | Out-Null }
Start-Transcript -LiteralPath ($root + '\console.txt') -NoClobber -ErrorAction Stop
$log = $root + '\logs'; $scratch = $root + '\scratch'; $mount = $root + '\mount'; $wim = $root + '\candidate.wim'
Copy-Item -LiteralPath $originalCab -Destination ($root + '\KB3020369.cab') -ErrorAction Stop
$cab = $root + '\KB3020369.cab'
if ((Get-FileHash $cab -Algorithm SHA256).Hash.ToLowerInvariant() -ne $cabPin) { throw 'CAB copy mismatch' }
& $dism /English /Get-MountedWimInfo "/ScratchDir:$scratch" "/LogPath:$log\initial-mounts.dism.log" 1> "$log\initial-mounts.out.txt" 2> "$log\initial-mounts.err.txt"
$code = $LASTEXITCODE; "initial-mounts=$code" | Add-Content "$root\exits.txt"
if ($code -ne 0) { throw 'Inventory failed' }
Get-Content "$log\initial-mounts.out.txt"
# STOP here unless exactly run-002\candidate.wim index1 at run-002\mount, Status Ok.
```

**Inspect that inventory before entering the next block.** Do not treat a comment
as an automated guard. Source hash fixes Ultimate index4 identity; new export is
an independent WIM, not a hardlink/copy of the currently mounted run-002 candidate.

```powershell
& $dism /English /Export-Image "/SourceImageFile:$source" /SourceIndex:4 "/DestinationImageFile:$wim" /Compress:max /CheckIntegrity "/ScratchDir:$scratch" "/LogPath:$log\export.dism.log" 1> "$log\export.out.txt" 2> "$log\export.err.txt"
$code = $LASTEXITCODE; "export=$code" | Add-Content "$root\exits.txt"
if ($code -ne 0) { throw 'Export failed; preserve and stop' }
& $dism /English /Get-WimInfo "/WimFile:$wim" "/ScratchDir:$scratch" "/LogPath:$log\image-info.dism.log" 1> "$log\image-info.out.txt" 2> "$log\image-info.err.txt"
$code = $LASTEXITCODE; "image-info=$code" | Add-Content "$root\exits.txt"
if ($code -ne 0) { throw 'Image inventory failed' }
Get-Content "$log\image-info.out.txt"
# STOP unless exactly one image: Windows 7 ULTIMATE, index1.
```

After that inspection:

```powershell
& $dism /English /Mount-Image "/ImageFile:$wim" /Index:1 "/MountDir:$mount" /CheckIntegrity "/ScratchDir:$scratch" "/LogPath:$log\mount.dism.log" 1> "$log\mount.out.txt" 2> "$log\mount.err.txt"
$code = $LASTEXITCODE; "mount=$code" | Add-Content "$root\exits.txt"
if ($code -ne 0) { throw 'Mount failed; no automatic remount or retry' }
& $dism /English "/Image:$mount" /Get-Packages /Format:List "/ScratchDir:$scratch" "/LogPath:$log\before.dism.log" 1> "$log\before.out.txt" 2> "$log\before.err.txt"
$code = $LASTEXITCODE; "before=$code" | Add-Content "$root\exits.txt"
if ($code -ne 0) { throw 'Baseline inventory failed; no Add-Package' }
Get-Content "$log\before.out.txt"
# STOP and inspect: exact baseline must match diagnostic inventory (15 packages:
# five Installed, the exact ten Install Pending identities in the B.2 report).
# Unexpected identity/state or missing pending entry: stop, do not whitelist.
```

[Exact ten pending identities](../reports/2026-12-12-m6-dism-lifetime-pending.md#exact-ten-pre-existing-pending-package-identities).
Retain the **complete** before inventory; do not filter away pending entries.
After manual baseline comparison and the specific single-attempt approval:

```powershell
if ((Get-FileHash $cab -Algorithm SHA256).Hash.ToLowerInvariant() -ne $cabPin) { throw 'CAB changed' }
& $dism /English "/Image:$mount" /Add-Package "/PackagePath:$cab" /NoRestart "/ScratchDir:$scratch" "/LogPath:$log\add-KB3020369.dism.log" 1> "$log\add-KB3020369.out.txt" 2> "$log\add-KB3020369.err.txt"
$addExit = $LASTEXITCODE; "add-KB3020369=$addExit" | Add-Content "$root\exits.txt"
# Exactly ONE attempt. Even on failure/3010, only read-only diagnostics follow.
& $dism /English "/Image:$mount" /Get-Packages /Format:List "/ScratchDir:$scratch" "/LogPath:$log\after.dism.log" 1> "$log\after.out.txt" 2> "$log\after.err.txt"
$afterExit = $LASTEXITCODE; "after=$afterExit" | Add-Content "$root\exits.txt"
& $dism /English "/Image:$mount" /Get-PackageInfo /PackageName:Package_for_KB3020369~31bf3856ad364e35~amd64~~6.1.1.1 "/ScratchDir:$scratch" "/LogPath:$log\primary.dism.log" 1> "$log\primary.out.txt" 2> "$log\primary.err.txt"
$primaryExit = $LASTEXITCODE; "primary=$primaryExit" | Add-Content "$root\exits.txt"
& $dism /English /Get-MountedWimInfo "/ScratchDir:$scratch" "/LogPath:$log\final-mounts.dism.log" 1> "$log\final-mounts.out.txt" 2> "$log\final-mounts.err.txt"
$mountExit = $LASTEXITCODE; "final-mounts=$mountExit" | Add-Content "$root\exits.txt"
Get-FileHash $source -Algorithm SHA256 | Format-List
Get-FileHash $cab -Algorithm SHA256 | Format-List
Get-Content "$log\primary.out.txt"
Stop-Transcript
```

## Stop and return evidence

- Keep both mounts and all scratch/evidence intact; **no commit**, other KB,
  automatic retry/remount, discard, reboot, service termination or cleanup.
  Later owned-mount discard requires separate approval; never global cleanup.
- Exit3010 is reboot-required evidence, not0. Exit0 alone is not baseline PASS.
  Report exact primary state (Installed / Install Pending / Superseded / absent /
  unknown) and complete before/after identity-state delta, including all original
  ten pending entries and any new pending state. A successful first staging does
  not authorize the remaining six packages or prove finalization unnecessary.
- Unsupported state, hang, RPC/remount error or diagnostic failure: preserve,
  report and stop. Do not force-kill DISM or close the Worker to manufacture exit.
- Return exits.txt, console.txt and **all** logs (stdout/stderr/native .dism.log),
  plus exact visible mount/state observations. Export is separate, only after
  servicing processes finish via reviewed restricted channel; no share during
  this experiment. Do not ZIP mounted/source WIMs or overwrite prior archives.

Checkpoint performed here: read existing accepted contracts/report; record supplied
V2 failure; prepare this procedure and STATUS only; whitespace/command review.
**No guest command, native test, new servicing, wrapper change or ISO rebuild.**
