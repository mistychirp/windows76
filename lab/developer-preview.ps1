# Windows 7 PowerShell 2.0; no registry, PATH, system DLL or driver changes.
param([ValidateSet('verify','install','uninstall')][string]$Action = 'verify',
      [string]$ExpectedManifest)
$ErrorActionPreference = 'Stop'
$kit = Split-Path -Parent $MyInvocation.MyCommand.Path
$base = Join-Path $env:LOCALAPPDATA 'Windows76'
$target = Join-Path $base 'DeveloperPreview0'
function Hash([string]$path) {
    $stream = [IO.File]::OpenRead($path)
    try {
        $sha = [Security.Cryptography.SHA256]::Create()
        try { return ([BitConverter]::ToString($sha.ComputeHash($stream))).Replace('-','').ToLowerInvariant() }
        finally { $sha.Clear() }
    } finally { $stream.Close() }
}
function RelativePath([string]$root, [string]$file) {
    # Keep exactly one separator, including when root is D:\ or a UNC share root.
    $prefix = $root.Replace('\','/').TrimEnd('/') + '/'
    $normalized = $file.Replace('\','/')
    if (-not $normalized.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)) { throw 'File outside kit root' }
    return $normalized.Substring($prefix.Length)
}
function Verify([string]$root) {
    if ($ExpectedManifest -notmatch '^[a-f0-9]{64}$') { throw 'Supply the independently recorded host manifest SHA256.' }
    if ((Hash (Join-Path $root 'SHA256SUMS')) -ne $ExpectedManifest) { throw 'Manifest pin mismatch' }
    $expected = @{}
    foreach ($line in [IO.File]::ReadAllLines((Join-Path $root 'SHA256SUMS'))) {
        if ($line -notmatch '^([a-f0-9]{64})  ([A-Za-z0-9_./+-]+)$') { throw 'Invalid manifest record' }
        $pin = $matches[1]; $name = $matches[2]
        if ($name.StartsWith('/') -or $name.Split('/') -contains '..' -or $expected.ContainsKey($name)) { throw 'Unsafe/duplicate manifest path' }
        $expected[$name] = $pin
    }
    # Check reparse points before descending. Payload is data, never a script source.
    function Walk([string]$dir) {
        foreach ($item in Get-ChildItem -LiteralPath $dir -Force) {
            if (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) { throw 'Reparse point forbidden' }
            if ($item.PSIsContainer) { Walk $item.FullName } else { $item }
        }
    }
    $actual = @{}
    foreach ($file in Walk $root) {
        $name = RelativePath $root $file.FullName
        if ($name -eq 'SHA256SUMS') { continue }
        if (-not $expected.ContainsKey($name) -or (Hash $file.FullName) -ne $expected[$name]) { throw ('Unlisted/modified file: '+$name) }
        $actual[$name] = $true
    }
    if ($actual.Count -ne $expected.Count) { throw 'Missing files' }
}
try {
    if ($Action -eq 'uninstall') {
        # Non-destructive deactivation: never delete applications or user documents.
        if (-not (Test-Path -LiteralPath (Join-Path $target 'DP0.json'))) { throw 'No managed installation marker' }
        if ((Get-Item -LiteralPath $target -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Reparse point forbidden' }
        $retired = Join-Path $base ('DeveloperPreview0-retired-'+[Guid]::NewGuid().ToString('N'))
        Move-Item -LiteralPath $target -Destination $retired
        Write-Output ('DEACTIVATED; all files and user data retained at '+$retired)
    } else {
        Verify $kit
        if ($Action -eq 'install') {
            if (Test-Path -LiteralPath $target) { throw 'Installation exists; deactivate it first' }
            if (Test-Path -LiteralPath $base) {
                if ((Get-Item -LiteralPath $base -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Reparse point forbidden' }
            } else { New-Item -ItemType Directory -Path $base | Out-Null }
            $stage = Join-Path $base ('DP0-stage-'+[Guid]::NewGuid().ToString('N'))
            New-Item -ItemType Directory -Path $stage | Out-Null
            Get-ChildItem -LiteralPath $kit -Force | ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination $stage -Recurse }
            Verify $stage
            Move-Item -LiteralPath $stage -Destination $target
            Write-Output ('INSTALLED: '+$target)
        } else { Write-Output 'KIT VERIFY PASS' }
    }
    exit 0
} catch { [Console]::Error.WriteLine('RESULT FAIL: ' + $_.Exception.Message); exit 1 }
