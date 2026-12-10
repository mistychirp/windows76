# Windows 7 PowerShell 2.0. Run from a standard account after kit verification.
param([string]$Output)
$ErrorActionPreference = 'Stop'
$kit = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = Join-Path $env:LOCALAPPDATA 'Windows76\DeveloperPreview0'
try {
    if (-not $Output -or (Test-Path -LiteralPath $Output)) { throw 'Supply a fresh absolute scratch directory outside the installation.' }
    $full = [IO.Path]::GetFullPath($Output)
    if ($full.StartsWith($root,[StringComparison]::OrdinalIgnoreCase) -or -not [IO.Path]::IsPathRooted($Output)) { throw 'Output must be absolute and outside installed tree' }
    New-Item -ItemType Directory -Path $full | Out-Null
    $failures = 0
    foreach ($arch in @('x86','x64')) {
        $app = Join-Path $root ('Apps\Python-'+$arch)
        $exe = Join-Path $app 'python.exe'
        $bits = '32'; if ($arch -eq 'x64') { $bits = '64' }
        $script = Join-Path $root 'python-smoke.py'
        Push-Location $app
        try {
            & $exe -E -B $script $bits $full $exe > (Join-Path $full ($arch+'.txt')) 2>&1
            $code = $LASTEXITCODE
            Add-Content -LiteralPath (Join-Path $full 'exits.txt') -Value ($arch+' exit='+$code)
            if ($code -ne 0) { $failures++ }
        } finally { Pop-Location }
    }
    # Query only: actual shell/Aero and GUI behavior require the manual checklist.
    Get-WmiObject Win32_OperatingSystem | Select-Object Caption,Version,BuildNumber,OSArchitecture | Format-List | Out-File (Join-Path $full 'os.txt')
    Get-Process explorer -ErrorAction SilentlyContinue | Select-Object ProcessName,Id | Out-File (Join-Path $full 'shell.txt')
    Write-Output ('PYTHON_SMOKE failures='+$failures+'; manual desktop/editor/rollback still required')
    if ($failures -ne 0) { exit 1 }; exit 0
} catch { [Console]::Error.WriteLine('RESULT FAIL: ' + $_.Exception.Message); exit 1 }
