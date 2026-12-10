# PS2-compatible text-only receipt collector; no payloads/documents or private config.
param([string]$Output = 'C:\W76-DP1-01')
$ErrorActionPreference = 'Stop'
try {
    $engine = Join-Path $env:LOCALAPPDATA 'Windows76\UpdateEngine'
    $dest = Join-Path $Output 'engine-evidence'
    if (-not (Test-Path -LiteralPath $Output) -or (Test-Path -LiteralPath $dest)) { throw 'Use existing receipt root with fresh engine-evidence subdirectory.' }
    foreach ($path in @($engine,$Output)) {
        if ((Get-Item -LiteralPath $path -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Reparse root rejected' }
    }
    New-Item -ItemType Directory -Path $dest | Out-Null
    foreach ($name in @('state.txt','pending.txt','engine.log','failures.log')) {
        $file = Join-Path $engine $name
        if (Test-Path -LiteralPath $file) {
            if ((Get-Item -LiteralPath $file -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Reparse receipt rejected' }
            Copy-Item -LiteralPath $file -Destination (Join-Path $dest $name)
        }
    }
    foreach ($branch in @('history','UserData')) {
        $path = Join-Path $engine $branch
        if (Test-Path -LiteralPath $path) {
            if ((Get-Item -LiteralPath $path -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Reparse branch rejected' }
            # Only controlled one-level directories and exact text trace/journal names.
            if ($branch -eq 'history') { $directories = @((Get-Item -LiteralPath $path)) }
            else { $directories = @(Get-ChildItem -LiteralPath $path -Force | Where-Object { $_.PSIsContainer }) }
            foreach ($directory in $directories) {
                if ($directory.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Reparse directory rejected' }
                foreach ($file in Get-ChildItem -LiteralPath $directory.FullName -Force) {
                    if ($file.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Reparse trace rejected' }
                    $allowed = ($branch -eq 'history' -and $file.Name -match '^[a-f0-9-]+\.txt$') -or ($branch -eq 'UserData' -and $file.Name -match '^w76dpi-trace-[0-9]+\.log$')
                    if (-not $file.PSIsContainer -and $allowed) {
                        $name = $branch + '-' + $directory.Name + '-' + $file.Name
                        Copy-Item -LiteralPath $file.FullName -Destination (Join-Path $dest $name)
                    }
                }
            }
        }
    }
    Write-Output 'TEXT RECEIPTS COLLECTED; review for private paths before sharing'
    exit 0
} catch { [Console]::Error.WriteLine('RESULT FAIL: ' + $_.Exception.Message); exit 1 }
