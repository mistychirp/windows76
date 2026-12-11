# M6.2-B.4 — one direct KB3125574 attempt on run-003

2026-12-12. **Separate explicit maintainer approval required; NOT RUN here.**
Run-002 stays untouched; run-003 remains mounted. Automated runner stays BLOCKED.
No wrapper, ISO rebuild, WIM export, commit, restart, retry or next package.

Prerequisites: retained [M2 review](../reports/2026-12-09-m2-updated-baseline.md)
records SP1 + KB3020369 + at least4GiB free for KB3125574. Original source was
verified SP1; KB3020369 is now **Install Pending**, not proven fully installed.
Existing KB URLs returned404 during this checkpoint; no fresh official assertion
that pending SSU is sufficient was obtained. Thus this is a bounded **CBS
acceptance/refusal experiment**, not proof of a supported production sequence.
No applicability bypass, pending whitelist or metadata edits. If rejected due to
pending servicing stack, stop: propose separately approved supported reproduction of KB3020369 staging on a fresh source-derived candidate, commit
of that separate candidate only, application to a new blank disposable Win7 disk, normal boot/finalization, verify KB3020369 Installed112,
then generalized supported capture/review before further offline servicing.
Do not commit run-003 or involve run-002 as an automatic fallback. This alternative
is NOT authorized/executed by this block and requires new provenance/hash review.

## Single copy-paste block — elevated native AMD64 PowerShell5.1

Approve the single experiment before pasting. The final prompt requires typing
`KB3125574`; cancellation leaves only read-only inventories/extraction evidence.
No shared directory active during servicing. Use revised policy below.

```powershell
& {
    $ErrorActionPreference = 'Continue' # PS5 native stderr must not skip exit capture.
    function Need([bool]$ok,[string]$why) { if (-not $ok) { throw $why } }
    Need ($PSVersionTable.PSVersion.Major -eq 5 -and $PSVersionTable.PSVersion.Minor -eq 1 -and [Environment]::Is64BitProcess -and $env:PROCESSOR_ARCHITECTURE -eq 'AMD64') 'Use native AMD64 PowerShell5.1'
    $admin = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    Need ($admin.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) 'Elevation required'
    $dism = 'C:\Windows\system32\dism.exe'; $expand = 'C:\Windows\system32\expand.exe'
    Need ((Get-FileHash $dism -Algorithm SHA256).Hash.ToLowerInvariant() -eq '6a2bc5111b7ea9c4c6fdca0db462187b8b9b1ef009bd2d28a2a0124e3d31b95d') 'Wrong native DISM'
    foreach ($tool in @($dism,$expand)) {
        $sig = Get-AuthenticodeSignature -LiteralPath $tool
        Need ($sig.Status -eq 'Valid' -and $null -ne $sig.SignerCertificate -and $sig.SignerCertificate.Subject -match 'O=Microsoft Corporation') 'Tool signature failed'
    }
    Need (@(Get-Process dism,DismHost,wusa -ErrorAction SilentlyContinue).Count -eq 0) 'Another servicer is active; leave wimserv alone'
    $mount = 'C:\W76Scratch\run-003\mount'
    $out = 'C:\W76Scratch\run-003\kb3125574-probe'
    Need (-not (Test-Path $out)) 'Preserve existing probe directory; do not retry'
    foreach ($p in @('C:\','C:\W76Scratch','C:\W76Scratch\run-003',$mount)) {
        Need (((Get-Item -Force -LiteralPath $p -ErrorAction Stop).Attributes -band ([IO.FileAttributes]::ReparsePoint -bor [IO.FileAttributes]::Compressed -bor [IO.FileAttributes]::Encrypted)) -eq 0) 'Unsafe scratch path'
    }
    $drive = New-Object IO.DriveInfo('C:\')
    Need ($drive.DriveFormat -eq 'NTFS' -and $drive.AvailableFreeSpace -ge 34359738368) 'Need NTFS/32GiB free'
    $discs = @(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=5' | Where-Object VolumeName -eq 'W76SCRATCH')
    Need ($discs.Count -eq 1) 'Expected one reviewed input disc'
    $msu = $discs[0].DeviceID + '\inputs\KB3125574.msu'
    $msuPin = '7bb1796827448df30356b57ac5731bccbc1336789dc884630e8d356df2e1685b'
    $cabPin = '613d93b612a9920f4bf447505bc6952fb83540eb3b74a195bfb827b043d482a1'
    Need ((Get-Item $msu -ErrorAction Stop).Length -eq 500046015 -and (Get-FileHash $msu -Algorithm SHA256).Hash.ToLowerInvariant() -eq $msuPin) 'Wrong pinned MSU'
    New-Item -ItemType Directory $out -ErrorAction Stop | Out-Null
    foreach ($n in 'logs','scratch','extracted') { New-Item -ItemType Directory ($out+'\'+$n) -ErrorAction Stop | Out-Null }
    Start-Transcript -LiteralPath ($out+'\console.txt') -NoClobber -ErrorAction Stop | Out-Null
    try {
        # Direct native invocation, no process Capture helper. Always return the real exit.
        function D([string]$id,[string[]]$options) {
            & $dism /English @options ("/ScratchDir:"+$out+'\scratch') ("/LogPath:"+$out+'\logs\'+$id+'.dism.log') 1> ($out+'\logs\'+$id+'.out.txt') 2> ($out+'\logs\'+$id+'.err.txt')
            $nativeExit = $LASTEXITCODE
            "$id=$nativeExit" | Add-Content -LiteralPath ($out+'\exits.txt') -ErrorAction Stop
            return [int]$nativeExit
        }
        Need ((D 'mounts-before' @('/Get-MountedWimInfo')) -eq 0) 'Mount inventory failed'
        $mountText = Get-Content -Raw ($out+'\logs\mounts-before.out.txt')
        $records = [regex]::Matches($mountText,'(?ims)^Mount Dir\s*:\s*([^\r\n]+)\r?\nImage File\s*:\s*([^\r\n]+)\r?\nImage Index\s*:\s*(\d+)\r?\nMounted Read/Write\s*:\s*([^\r\n]+)\r?\nStatus\s*:\s*([^\r\n]+)')
        Need ($records.Count -eq 2 -and [regex]::Matches($mountText,'(?m)^Mount Dir\s*:').Count -eq 2) 'Expected exactly two mounts'
        foreach ($run in 'run-002','run-003') {
            $r = @($records | Where-Object { $_.Groups[1].Value.Trim() -eq ('C:\W76Scratch\'+$run+'\mount') })
            Need ($r.Count -eq 1 -and $r[0].Groups[2].Value.Trim() -eq ('C:\W76Scratch\'+$run+'\candidate.wim') -and $r[0].Groups[3].Value -eq '1' -and $r[0].Groups[4].Value.Trim() -eq 'Yes' -and $r[0].Groups[5].Value.Trim() -eq 'Ok') 'Unexpected/unhealthy mount; no remount or cleanup'
        }
        Need ((D 'before' @(("/Image:"+$mount),'/Get-Packages','/Format:List')) -eq 0) 'Baseline query failed'
        $beforeText = Get-Content -Raw ($out+'\logs\before.out.txt')
        $rows = [regex]::Matches($beforeText,'(?m)^Package Identity\s*:\s*([^\r\n]+)\r?\nState\s*:\s*([^\r\n]+)')
        # Compare against the complete, preserved run-003 inventory reviewed on host.
        $baselineFile = 'C:\W76Scratch\run-003\logs\after.out.txt'
        Need ((Get-FileHash $baselineFile -Algorithm SHA256).Hash.ToLowerInvariant() -eq 'e3a16c8a6e7eda18011052ca3298e7e423acab5faf8f215da34dc63d7ff715b0') 'Approved baseline receipt changed'
        $baselineRows = [regex]::Matches((Get-Content -Raw $baselineFile),'(?m)^Package Identity\s*:\s*([^\r\n]+)\r?\nState\s*:\s*([^\r\n]+)')
        $expected = @($baselineRows | ForEach-Object { $_.Groups[1].Value.Trim()+'|'+$_.Groups[2].Value.Trim() })
        Need ($rows.Count -eq 16 -and $baselineRows.Count -eq 16) 'Baseline count changed'
        $seen = @{}; $pending = @(); $actual = @()
        foreach ($r in $rows) {
            $id = $r.Groups[1].Value.Trim(); $state = $r.Groups[2].Value.Trim()
            Need (-not $seen.ContainsKey($id) -and $state -cin @('Installed','Install Pending')) 'Duplicate/unexpected baseline state'
            $seen[$id] = $state; $actual += $id+'|'+$state
            if ($state -ceq 'Install Pending') { $pending += $id }
        }
        Need ($pending.Count -eq 11 -and @(Compare-Object ($expected | Sort-Object) ($actual | Sort-Object)).Count -eq 0) 'Baseline identities/states changed; stop'
        # The above binds THIS experiment to observed evidence, NOT a general pending whitelist.
        $primary1 = 'Package_for_KB3020369~31bf3856ad364e35~amd64~~6.1.1.1'
        $primary2 = 'Package_for_KB3125574~31bf3856ad364e35~amd64~~6.1.4.4'
        Need (-not $seen.ContainsKey($primary2)) 'Rollup already present; no repeat attempt'
        Need ((D 'ssu-before' @(("/Image:"+$mount),'/Get-PackageInfo',("/PackageName:"+$primary1))) -eq 0) 'SSU detail query failed'
        & $expand '-F:*.cab' $msu ($out+'\extracted') 1> ($out+'\logs\expand.out.txt') 2> ($out+'\logs\expand.err.txt')
        $expandExit = $LASTEXITCODE; "expand=$expandExit" | Add-Content ($out+'\exits.txt')
        Need ($expandExit -eq 0) 'CAB extraction failed'
        $selected = @(Get-ChildItem -LiteralPath ($out+'\extracted') -File | Where-Object { $_.Extension -eq '.cab' -and (Get-FileHash $_.FullName -Algorithm SHA256).Hash.ToLowerInvariant() -eq $cabPin })
        Need ($selected.Count -eq 1 -and $selected[0].Name -notmatch 'WSUSSCAN') 'Expected exactly one pinned servicing CAB'
        $cab = $selected[0].FullName
        Get-FileHash $msu,$cab,$expand -Algorithm SHA256 | Format-List
        Get-Content ($out+'\logs\ssu-before.out.txt')
        Need ((Read-Host 'Separate approval: type KB3125574 for ONE experimental Add-Package, otherwise stop') -ceq 'KB3125574') 'Not approved'
        Need ((Get-FileHash $cab -Algorithm SHA256).Hash.ToLowerInvariant() -eq $cabPin) 'CAB changed'
        $addExit = D 'add-KB3125574' @(("/Image:"+$mount),'/Add-Package',("/PackagePath:"+$cab),'/NoRestart')
        # Even on nonzero/3010, ONLY direct read-only diagnostics now; never retry.
        $afterExit = D 'after' @(("/Image:"+$mount),'/Get-Packages','/Format:List')
        $ssuExit = D 'ssu-after' @(("/Image:"+$mount),'/Get-PackageInfo',("/PackageName:"+$primary1))
        $rollupExit = D 'rollup-after' @(("/Image:"+$mount),'/Get-PackageInfo',("/PackageName:"+$primary2))
        $mountExit = D 'mounts-after' @('/Get-MountedWimInfo')
        "Add=$addExit After=$afterExit SSU=$ssuExit Rollup=$rollupExit Mounts=$mountExit"
        Get-Content ($out+'\logs\ssu-after.out.txt'),($out+'\logs\rollup-after.out.txt'),($out+'\logs\mounts-after.out.txt')
        if ($afterExit -eq 0) {
            $afterRows = [regex]::Matches((Get-Content -Raw ($out+'\logs\after.out.txt')),'(?m)^Package Identity\s*:\s*([^\r\n]+)\r?\nState\s*:\s*([^\r\n]+)')
            $afterPairs = @($afterRows | ForEach-Object { $_.Groups[1].Value.Trim()+'|'+$_.Groups[2].Value.Trim() })
            Compare-Object ($actual | Sort-Object) ($afterPairs | Sort-Object) | Format-Table -AutoSize
        }
        Get-FileHash $msu,$cab -Algorithm SHA256 | Format-List
        Need ((Get-FileHash $msu -Algorithm SHA256).Hash.ToLowerInvariant() -eq $msuPin -and (Get-FileHash $cab -Algorithm SHA256).Hash.ToLowerInvariant() -eq $cabPin) 'Post-attempt input mismatch; preserve and stop'
        'STOP FOR REVIEW: no next KB, retry, commit, unmount or reboot.'
    } finally { Stop-Transcript | Out-Null }
}
```

Stop on any guard failure before Add. After one Add retain **all** probe logs,
exits.txt and console.txt, even nonzero/3010 or absent/unknown primary; no retry.
Report exact states of both primaries and full before/after delta incl original
pending entries. Exit0/Install Pending is staging, not Installed112 or runtime
acceptance. A hang/remount error requires preservation/report, not forced cleanup.
Keep run-003 mounted and run-002 untouched pending review. Export separately only
after native servicing finishes; no share during Add. No file/WIM deletion.

## Revised research-Worker policy (effective this checkpoint)

Maintainer explicitly permits **bidirectional text clipboard** and narrow
dedicated file-transfer directories. Clipboard **file transfers and drag/drop
remain disabled**, networking disabled. Dedicated transfer channels remain scoped
to reviewed data/evidence; no broad host access/secrets or active servicing share.
Input hashes, lawful pinned inputs, logs and preservation requirements remain.
This deliberate bounded-use revision is **not** retroactive modification of
historical acceptance evidence or proof of current security remediation.
