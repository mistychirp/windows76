param([int]$Dpi)
$ErrorActionPreference = 'Stop'
if ($Dpi -ne 96 -and $Dpi -ne 144) { exit 2 }
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$out = Join-Path $env:TEMP "w76-dpi-internals-$Dpi"
if (Test-Path -LiteralPath $out) { throw "Evidence directory already exists: $out" }
New-Item -ItemType Directory -Path $out | Out-Null
$script:failures = 0
$script:count = 0

function Start-Probe($Arch, $ProbeArgs, $Tag) {
    $exe = Join-Path $root "$Arch\dpi-internals.exe"
    $proc = Start-Process -FilePath $exe -ArgumentList $ProbeArgs -NoNewWindow -PassThru -RedirectStandardOutput (Join-Path $out "$Tag.stdout.txt") -RedirectStandardError (Join-Path $out "$Tag.stderr.txt")
    $null = $proc.Handle
    return $proc
}

function Print-Result($Proc, $Tag) {
    Write-Output "PROCESS tag=$Tag exit=$($Proc.ExitCode)"
    Get-Content -LiteralPath (Join-Path $out "$Tag.stdout.txt")
    Get-Content -LiteralPath (Join-Path $out "$Tag.stderr.txt")
    if ($Proc.ExitCode -ne 0) { $script:failures++ }
    $script:count++
}

function Invoke-Probe($Arch, $ProbeArgs, $Tag) {
    $proc = Start-Probe $Arch $ProbeArgs $Tag
    try {
        if (-not $proc.WaitForExit(20000)) {
            Write-Output "TIMEOUT tag=$Tag"
            $script:failures++
            $proc.Kill()
            $proc.WaitForExit()
        }
        Print-Result $proc $Tag
    } finally { $proc.Dispose() }
}

Write-Output "W76INTERNALS-SUITE-BEGIN dpi=$Dpi"
try {
    foreach ($arch in @('x64','x86')) {
        foreach ($mode in @('unaware','aware')) {
            Invoke-Probe $arch @('self',$mode) "self-$arch-$mode"
        }
    }
    foreach ($ta in @('x64','x86')) {
        foreach ($tm in @('unaware','aware')) {
            $tag = "owner-$ta-$tm"
            $owner = Start-Probe $ta @('owner',$tm) $tag
            try {
                $rows = @()
                $ownerLog = Join-Path $out "$tag.stdout.txt"
                for ($i=0; $i -lt 100; $i++) {
                    if ($owner.HasExited) { break }
                    $rows = @(Get-Content -LiteralPath $ownerLog -ErrorAction SilentlyContinue |
                        Where-Object { $_ -match '^READY (top|child) ' })
                    if ($rows.Count -ge 2) { break }
                    Start-Sleep -Milliseconds 100
                }
                $kinds = @()
                foreach ($row in $rows) {
                    $parts = @($row.Trim() -split '\s+')
                    if ($parts.Count -ne 12 -or $parts[0] -ne 'READY' -or
                        ($parts[1] -ne 'top' -and $parts[1] -ne 'child') -or
                        $parts[3] -ne [string]$owner.Id -or $kinds -contains $parts[1]) {
                        Write-Output "INVALID-READY tag=$tag row=$row"
                        $script:failures++
                        continue
                    }
                    $kinds += $parts[1]
                    foreach ($oa in @('x64','x86')) {
                        foreach ($om in @('unaware','aware')) {
                            $argsForProbe = @('inspect',$om) + @($parts[2..11])
                            Invoke-Probe $oa $argsForProbe "inspect-$ta-$tm-$($parts[1])-$oa-$om"
                        }
                    }
                }
                if ($kinds.Count -ne 2) {
                    Write-Output "MISSING-READY tag=$tag count=$($kinds.Count)"
                    $script:failures++
                }
            } finally {
                if (-not $owner.HasExited) {
                    $null = $owner.CloseMainWindow()
                    if (-not $owner.WaitForExit(5000)) {
                        Write-Output "OWNER-CLOSE-TIMEOUT tag=$tag"
                        $script:failures++
                        $owner.Kill()
                        $owner.WaitForExit()
                    }
                }
                Print-Result $owner $tag
                $owner.Dispose()
            }
        }
    }
} catch {
    Write-Output "SUITE-ERROR: $_"
    $script:failures++
}
if ($script:count -ne 40) { $script:failures++ }
Write-Output "W76INTERNALS-SUITE-END dpi=$Dpi processes=$script:count failures=$script:failures"
if ($script:failures -ne 0) { exit 1 }
exit 0
