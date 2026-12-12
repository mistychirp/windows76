# M6.2-B.5 — remaining packages, bounded by SHA-2 finalization

2026-12-12. **Maintainer approval/execution only; NOT RUN here.** Existing run-003
mount only; run-002 untouched. This block lists all five remaining packages in
accepted order but **can execute at most the first three**: KB2670838, KB4490628,
KB4474419. It then stops **before KB4536952 and KB4534310**. Microsoft requires
restart after SHA-2/SSU prerequisites before later updates; offline staging is not
a substitute for that boundary. No automatic commit/unmount/boot/continuation.

[Evidence/prerequisites/storage observation](../reports/2026-12-12-m6-remaining-sequence.md).
Original pending entries are expected only as the exact reviewed17-package
inventory and explicitly added primaries in this experiment, not a global
whitelist or completed-installation claim. Any unrelated delta, failed
applicability, nonzero/3010, missing/unknown/superseded primary or mount problem
stops the sequence after read-only diagnostics. Inspect actual outputs; no retry.
Native DISM checks applicability, but cannot prove all dependency correctness.

## One copy-paste block

Elevated native AMD64 Windows PowerShell5.1. Network/file clipboard/drag-drop off;
text clipboard permitted; no active transfer share during servicing. Approval
prompt covers only permitted pre-boundary staging, not the last two packages.
Retain original `kb3125574-probe\logs\after.out.txt` at its original guest path.

```powershell
& {
    $ErrorActionPreference = 'Continue' # retain native stderr without skipping exit capture
    function Need([bool]$ok,[string]$why) { if (-not $ok) { throw $why } }
    Need ($PSVersionTable.PSVersion.Major -eq 5 -and $PSVersionTable.PSVersion.Minor -eq 1 -and [Environment]::Is64BitProcess -and $env:PROCESSOR_ARCHITECTURE -eq 'AMD64') 'Native AMD64 PS5.1 required'
    $admin = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    Need ($admin.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) 'Elevation required'
    $dism = 'C:\Windows\system32\dism.exe'; $expand = 'C:\Windows\system32\expand.exe'
    Need ((Get-FileHash $dism -Algorithm SHA256).Hash.ToLowerInvariant() -eq '6a2bc5111b7ea9c4c6fdca0db462187b8b9b1ef009bd2d28a2a0124e3d31b95d') 'Wrong DISM'
    foreach ($tool in $dism,$expand) {
        $sig = Get-AuthenticodeSignature -LiteralPath $tool
        Need ($sig.Status -eq 'Valid' -and $null -ne $sig.SignerCertificate -and $sig.SignerCertificate.Subject -match 'O=Microsoft Corporation') 'Tool trust check failed'
    }
    Need (@(Get-Process dism,DismHost,wusa -ErrorAction SilentlyContinue).Count -eq 0) 'Concurrent servicing; leave wimserv alone'
    $mount = 'C:\W76Scratch\run-003\mount'; $root = 'C:\W76Scratch\run-003\remaining-five'
    Need (-not (Test-Path $root)) 'Preserve existing evidence; no reuse/retry'
    foreach ($path in 'C:\','C:\W76Scratch','C:\W76Scratch\run-003',$mount) {
        Need (((Get-Item -Force -LiteralPath $path -ErrorAction Stop).Attributes -band ([IO.FileAttributes]::ReparsePoint -bor [IO.FileAttributes]::Compressed -bor [IO.FileAttributes]::Encrypted)) -eq 0) 'Unsafe local storage'
    }
    $drive = New-Object IO.DriveInfo('C:\')
    Need ($drive.DriveFormat -eq 'NTFS' -and $drive.AvailableFreeSpace -ge 34359738368) 'Need NTFS/32GiB free'
    $discs = @(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=5' | Where-Object VolumeName -eq 'W76SCRATCH')
    Need ($discs.Count -eq 1) 'Expected reviewed input disc'
    $inputs = $discs[0].DeviceID + '\inputs'
    # Fixed accepted M6.1 lock; no package resolution or extra input selection.
    $packages = @(
        [pscustomobject]@{ kb='KB2670838'; bytes=11840839; msu='9fe71e7dcd2280ce323880b075ade6e56c49b68fc702a9b4c0a635f0f1fb9db8'; cab='470b9ab769a46bbd1acc5e352156e2173a57cbbff03ff6f950d0989d9a150fbc'; primary='Microsoft-Windows-PlatformUpdate-Win7-SRV08R2-Package-TopLevel~31bf3856ad364e35~amd64~~7.1.7601.16492' }
        [pscustomobject]@{ kb='KB4490628'; bytes=9543846; msu='8075f6d889bcb27be6f52ed47081675e5bb8a5390f2f5bfe4ec27a2bb70cbf5e'; cab='448866dcd989242459cba6a047eb4b28f24aea341c009b763fa8615941c83bcc'; primary='Package_for_KB4490628~31bf3856ad364e35~amd64~~6.1.1.2' }
        [pscustomobject]@{ kb='KB4474419'; bytes=55853327; msu='99312df792b376f02e25607d2eb3355725c47d124d8da253193195515fe90213'; cab='806c8e31d55fa5861b772a42bec7a1880513b5239b516f9914422e3fd512e78f'; primary='Package_for_KB4474419~31bf3856ad364e35~amd64~~6.1.3.2' }
        [pscustomobject]@{ kb='KB4536952'; bytes=9583079; msu='ce902e3ca99d912e6ceb2f20f6051094b9ebe555440959a52ffd201607ed8084'; cab='efbba4e47fbca9f356959ddbfd457e9782b993754d9cc3169037b70a5c08194c'; primary='Package_for_KB4536952~31bf3856ad364e35~amd64~~6.1.1.3' }
        [pscustomobject]@{ kb='KB4534310'; bytes=329224110; msu='6f6b4712fc2c58d4accdb5125574944121e85914630c6e0a043a3d34123c13b1'; cab='082bed52d9b0fea902e8bcaef0896a4f7214255e7d8a2334f191e0f60ff05670'; primary='Package_for_RollupFix~31bf3856ad364e35~amd64~~7601.24544.1.9' }
    )
    $baseline = 'C:\W76Scratch\run-003\kb3125574-probe\logs\after.out.txt'
    Need ((Get-FileHash $baseline -Algorithm SHA256).Hash.ToLowerInvariant() -eq '1599d8817f2e67fa06cc95172425f0268942d149d9412c9f9ebdd561bb586123') 'Reviewed rollup baseline changed'
    function Inventory([string]$file) {
        $rows = [regex]::Matches((Get-Content -Raw -LiteralPath $file -ErrorAction Stop),'(?m)^Package Identity\s*:\s*([^\r\n]+)\r?\nState\s*:\s*([^\r\n]+)')
        Need ($rows.Count -gt 0) 'Unrecognized inventory'
        $map = @{}
        foreach ($row in $rows) {
            $name = $row.Groups[1].Value.Trim(); $state = $row.Groups[2].Value.Trim()
            Need (-not $map.ContainsKey($name) -and $state -cin @('Installed','Install Pending')) 'Duplicate/unknown/superseded/uninstall state'
            $map[$name] = $state
        }
        return $map
    }
    function Same($a,$b) {
        if ($a.Count -ne $b.Count) { return $false }
        foreach ($key in $a.Keys) { if (-not $b.ContainsKey($key) -or $a[$key] -cne $b[$key]) { return $false } }
        return $true
    }
    $expected = Inventory $baseline
    Need ($expected.Count -eq 17 -and @($expected.Values | Where-Object { $_ -ceq 'Install Pending' }).Count -eq 12) 'Wrong reviewed baseline'
    New-Item -ItemType Directory $root -ErrorAction Stop | Out-Null
    foreach ($dir in 'logs','scratch','cabs') { New-Item -ItemType Directory ($root+'\'+$dir) -ErrorAction Stop | Out-Null }
    Start-Transcript -LiteralPath ($root+'\console.txt') -NoClobber -ErrorAction Stop | Out-Null
    $watch = [Diagnostics.Stopwatch]::StartNew()
    try {
        function Native([string]$id,[string[]]$options) {
            Write-Host ('[{0}] {1}' -f $watch.Elapsed.ToString(),$id)
            $timer = [Diagnostics.Stopwatch]::StartNew()
            & $dism /English @options ("/ScratchDir:"+$root+'\scratch') ("/LogPath:"+$root+'\logs\'+$id+'.dism.log') 1> ($root+'\logs\'+$id+'.out.txt') 2> ($root+'\logs\'+$id+'.err.txt')
            $exit = $LASTEXITCODE
            $timer.Stop()
            "$id exit=$exit elapsed=$($timer.Elapsed)" | Add-Content -LiteralPath ($root+'\exits.txt') -ErrorAction Stop
            Write-Host ('[{0}] {1} exit={2}; duration={3}' -f $watch.Elapsed,$id,$exit,$timer.Elapsed)
            return [int]$exit
        }
        function Mounts([string]$id) {
            Need ((Native $id @('/Get-MountedWimInfo')) -eq 0) 'Mount inventory failed'
            $text = Get-Content -Raw ($root+'\logs\'+$id+'.out.txt')
            $rows = [regex]::Matches($text,'(?m)^Mount Dir\s*:\s*([^\r\n]+)\r?\nImage File\s*:\s*([^\r\n]+)\r?\nImage Index\s*:\s*(\d+)\r?\nMounted Read/Write\s*:\s*([^\r\n]+)\r?\nStatus\s*:\s*([^\r\n]+)')
            Need ($rows.Count -eq 2 -and [regex]::Matches($text,'(?m)^Mount Dir\s*:').Count -eq 2) 'Unexpected mounts'
            foreach ($run in 'run-002','run-003') {
                $row = @($rows | Where-Object { $_.Groups[1].Value.Trim() -eq ('C:\W76Scratch\'+$run+'\mount') })
                Need ($row.Count -eq 1 -and $row[0].Groups[2].Value.Trim() -eq ('C:\W76Scratch\'+$run+'\candidate.wim') -and $row[0].Groups[3].Value -eq '1' -and $row[0].Groups[4].Value.Trim() -eq 'Yes' -and $row[0].Groups[5].Value.Trim() -eq 'Ok') 'Mount unhealthy; no remount/cleanup'
            }
        }
        Mounts 'mounts-initial'
        Need ((Native 'initial' @(("/Image:"+$mount),'/Get-Packages','/Format:List')) -eq 0) 'Current inventory failed'
        Need (Same $expected (Inventory ($root+'\logs\initial.out.txt'))) 'Current full inventory differs from reviewed rollup receipt'
        # Verify ALL five MSUs before approval, including deferred packages. No install of last two.
        foreach ($p in $packages) {
            $msu = $inputs+'\'+$p.kb+'.msu'
            Need ((Get-Item -LiteralPath $msu -ErrorAction Stop).Length -eq $p.bytes -and (Get-FileHash -LiteralPath $msu -Algorithm SHA256).Hash.ToLowerInvariant() -eq $p.msu) ('Wrong MSU '+$p.kb)
        }
        Need ((Read-Host 'Approve pre-boundary experiment: type STAGE-TO-SHA2 (NO commit/reboot/2020 updates)') -ceq 'STAGE-TO-SHA2') 'Approval not supplied'
        for ($i=0; $i -lt $packages.Count; $i++) {
            $p = $packages[$i]; $kb = $p.kb
            Write-Host ('Sequence {0}/5: {1}; elapsed {2}' -f ($i+1),$kb,$watch.Elapsed)
            if ($i -ge 3) {
                'BLOCKED before KB4536952/KB4534310: required SHA-2/SSU boot-restart boundary. No attempt.'
                break
            }
            Mounts ('mounts-before-'+$kb)
            Need ((Native ('before-'+$kb) @(("/Image:"+$mount),'/Get-Packages','/Format:List')) -eq 0) 'Before inventory failed'
            $before = Inventory ($root+'\logs\before-'+$kb+'.out.txt')
            Need (Same $expected $before) 'Unexpected baseline change; no Add-Package'
            Need (-not $before.ContainsKey($p.primary)) 'Primary already present; no retry'
            if ($kb -eq 'KB4474419') {
                Need ($expected.ContainsKey('Package_for_KB4490628~31bf3856ad364e35~amd64~~6.1.1.2')) 'SSU not staged; unresolved prerequisite'
            }
            $msu = $inputs+'\'+$kb+'.msu'; $extract = $root+'\cabs\'+$kb
            New-Item -ItemType Directory $extract -ErrorAction Stop | Out-Null
            & $expand '-F:*.cab' $msu $extract 1> ($root+'\logs\expand-'+$kb+'.out.txt') 2> ($root+'\logs\expand-'+$kb+'.err.txt')
            $expandExit = $LASTEXITCODE
            "expand-$kb exit=$expandExit" | Add-Content ($root+'\exits.txt') -ErrorAction Stop
            Need ($expandExit -eq 0) 'Extraction failed'
            $selected = @(Get-ChildItem -LiteralPath $extract -File | Where-Object { $_.Extension -eq '.cab' -and (Get-FileHash $_.FullName -Algorithm SHA256).Hash.ToLowerInvariant() -eq $p.cab })
            Need ($selected.Count -eq 1 -and $selected[0].Name -notmatch 'WSUSSCAN') 'Missing/ambiguous pinned CAB'
            $cab = $selected[0].FullName
            Get-FileHash $msu,$cab -Algorithm SHA256 | Format-List
            Need ((Native ('applicability-'+$kb) @(("/Image:"+$mount),'/Get-PackageInfo',("/PackagePath:"+$cab))) -eq 0) 'Applicability query failed'
            $details = Get-Content -Raw ($root+'\logs\applicability-'+$kb+'.out.txt')
            Need ([regex]::IsMatch($details,'(?m)^Applicable\s*:\s*Yes\s*$') -and [regex]::IsMatch($details,('(?m)^Package Identity\s*:\s*'+[regex]::Escape($p.primary)+'\s*$'))) 'Wrong identity or not applicable; stop'
            Need ((Get-FileHash $msu -Algorithm SHA256).Hash.ToLowerInvariant() -eq $p.msu -and (Get-FileHash $cab -Algorithm SHA256).Hash.ToLowerInvariant() -eq $p.cab) 'Inputs changed'
            $addExit = Native ('add-'+$kb) @(("/Image:"+$mount),'/Add-Package',("/PackagePath:"+$cab),'/NoRestart')
            # Read-only diagnostics even if Add fails; never another mutation after a failure.
            $afterExit = Native ('after-'+$kb) @(("/Image:"+$mount),'/Get-Packages','/Format:List')
            $primaryExit = Native ('primary-'+$kb) @(("/Image:"+$mount),'/Get-PackageInfo',("/PackageName:"+$p.primary))
            Get-Content ($root+'\logs\primary-'+$kb+'.out.txt')
            Mounts ('mounts-after-'+$kb)
            Get-FileHash $msu,$cab -Algorithm SHA256 | Format-List
            Need ($addExit -eq 0 -and $afterExit -eq 0 -and $primaryExit -eq 0) 'Nonzero/3010 or diagnostics failed; preserve and STOP, no retry'
            $after = Inventory ($root+'\logs\after-'+$kb+'.out.txt')
            Need ($after.ContainsKey($p.primary) -and $after[$p.primary] -cin @('Installed','Install Pending')) 'Primary absent/unknown/superseded; STOP'
            $primaryText = Get-Content -Raw ($root+'\logs\primary-'+$kb+'.out.txt')
            Need ([regex]::IsMatch($primaryText,('(?m)^Package Identity\s*:\s*'+[regex]::Escape($p.primary)+'\s*$')) -and [regex]::IsMatch($primaryText,('(?m)^State\s*:\s*'+[regex]::Escape($after[$p.primary])+'\s*$'))) 'Primary detail/state disagreement'
            # Only new expected primary permitted; every original state must remain exact.
            Need ($after.Count -eq ($before.Count+1)) 'Unexpected inventory count; STOP for review'
            foreach ($key in $before.Keys) { Need ($after.ContainsKey($key) -and $after[$key] -ceq $before[$key]) ('Unexpected inventory delta '+$key) }
            $delta = $p.primary+' | absent -> '+$after[$p.primary]
            $delta | Tee-Object -FilePath ($root+'\logs\delta-'+$kb+'.txt')
            Need ((Get-FileHash $msu -Algorithm SHA256).Hash.ToLowerInvariant() -eq $p.msu -and (Get-FileHash $cab -Algorithm SHA256).Hash.ToLowerInvariant() -eq $p.cab) 'Post-operation input mismatch'
            $expected = $after
        }
    } finally {
        # Always attempt final read-only evidence, including partial/error path. Never repair.
        if (Test-Path Function:Native) {
            $finalExit = Native 'final-inventory' @(("/Image:"+$mount),'/Get-Packages','/Format:List')
            $finalMountExit = Native 'final-mounts' @('/Get-MountedWimInfo')
            "FinalInventory=$finalExit FinalMounts=$finalMountExit TotalElapsed=$($watch.Elapsed)"
        }
        'STOP: no next KB, commit, unmount, reboot, retry or image modification.'
        Stop-Transcript | Out-Null
    }
}
```

Return all `remaining-five\logs`, exits.txt and console.txt; preserve failed and
partial evidence. If an unexpected delta appears, even potentially legitimate
supersedence, stop for review rather than weaken the contract. **No promise that
three packages will stage, or that seven-package installation is complete.**
Approval for later finalization/deployment needs a separate new-disk plan; do not
reboot the Worker to finalize an offline Win7 mount. Keep both mounts intact.
