param(
    [Parameter(Mandatory=$true)][string]$Packages,
    [Parameter(Mandatory=$true)][string]$Manifest,
    [Parameter(Mandatory=$true)][string]$SignTool,
    [Parameter(Mandatory=$true)][string]$Output
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$Packages = (Resolve-Path -LiteralPath $Packages).Path
$Manifest = (Resolve-Path -LiteralPath $Manifest).Path
$SignTool = (Resolve-Path -LiteralPath $SignTool).Path
$expand = Join-Path $env:SystemRoot 'System32\expand.exe'
$toolPin = '0d0189af3356554a462c2a60d0d59f6006b68d743f5c0cc93c530b083706f075'
function Hash([string]$Path) {
    (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function Expand-Checked([string]$Source,[string]$Filter,[string]$Destination) {
    & $expand "-F:$Filter" $Source $Destination
    if ($LASTEXITCODE -ne 0) { throw "expand failed: $Source ($Filter)" }
}
function Verify-Signed([string]$File) {
    $signature = Get-AuthenticodeSignature -LiteralPath $File
    $signature | Format-List Path,Status,StatusMessage,SignerCertificate,TimeStamperCertificate | Out-Host
    if ($signature.Status -ne 'Valid' -or
        $null -eq $signature.SignerCertificate -or
        $signature.SignerCertificate.Subject -notmatch '(^|,\s*)O=Microsoft Corporation(,|$)') {
        throw "Microsoft signature not verified: $File"
    }
    $signature.SignerCertificate.Thumbprint
}
if ((Hash $SignTool) -ne $toolPin) { throw 'SignTool differs from the previously verified SDK binary.' }
$pins = Get-Content -LiteralPath $Manifest -Raw | ConvertFrom-Json
if (@($pins.packages).Count -ne 9) { throw 'Unexpected manifest count.' }
if (Test-Path -LiteralPath $Output) { throw 'Use a new output directory.' }
$null = New-Item -ItemType Directory -Path $Output
$Output = (Resolve-Path -LiteralPath $Output).Path
$results = @()
Start-Transcript -Path (Join-Path $Output 'verification.log')
try {
    Get-CimInstance Win32_OperatingSystem | Format-List Caption,Version,BuildNumber,OSArchitecture
    Get-Item -LiteralPath $SignTool | Select-Object -ExpandProperty VersionInfo
    Write-Host "SignTool SHA256: $(Hash $SignTool)"
    Write-Host "Manifest SHA256: $(Hash $Manifest)"
    foreach ($pin in $pins.packages) {
        $record = [ordered]@{
            kb = $pin.kb; filename = $pin.filename; expected_sha256 = $pin.sha256
            msu_sha256 = $null; signer_thumbprint = $null; cabs = @()
            status = 'FAIL'; error = $null
        }
        try {
            if ($pin.kb -notmatch '^KB[0-9]+$' -or
                $pin.filename -ne [IO.Path]::GetFileName($pin.filename) -or
                $pin.filename -notmatch '\.msu$' -or
                $pin.sha256 -notmatch '^[a-f0-9]{64}$') {
                throw 'Malformed input pin.'
            }
            $msu = Join-Path $Packages $pin.filename
            Write-Host "BEGIN $($pin.kb)"
            $record.msu_sha256 = Hash $msu
            if ($record.msu_sha256 -ne $pin.sha256) { throw 'MSU hash mismatch.' }
            $record.signer_thumbprint = Verify-Signed $msu
            $work = (New-Item -ItemType Directory -Path (Join-Path $Output $pin.kb)).FullName
            $outer = (New-Item -ItemType Directory -Path (Join-Path $work 'outer')).FullName
            Expand-Checked $msu '*' $outer
            $cabs = @(Get-ChildItem -LiteralPath $outer -Filter '*.cab' -File | Sort-Object Name)
            $payload = @($cabs | Where-Object { $_.Name -ine 'WSUSSCAN.cab' })
            if ($payload.Count -eq 0) { throw 'No servicing CAB found.' }
            foreach ($cab in $payload) {
                $entry = [ordered]@{ name = $cab.Name; sha256 = (Hash $cab.FullName); identities = @(); catalogs = @() }
                $inner = (New-Item -ItemType Directory -Path (Join-Path $work $cab.BaseName)).FullName
                # Only extract servicing manifests and catalogs, not the full payload.
                Expand-Checked $cab.FullName '*.cat' $inner
                Expand-Checked $cab.FullName '*.mum' $inner
                $cats = @(Get-ChildItem -LiteralPath $inner -Filter '*.cat' -File | Sort-Object Name)
                $mums = @(Get-ChildItem -LiteralPath $inner -Filter '*.mum' -File | Sort-Object Name)
                if ($cats.Count -eq 0 -or $mums.Count -eq 0) { throw 'Missing servicing catalogs or manifests.' }
                foreach ($cat in $cats) {
                    & $SignTool verify /pa /v $cat.FullName
                    if ($LASTEXITCODE -ne 0) { throw "Catalog signature failed: $($cat.Name)" }
                    $entry.catalogs += [ordered]@{ name = $cat.Name; sha256 = (Hash $cat.FullName) }
                }
                $top = Join-Path $inner 'update.mum'
                if (-not (Test-Path -LiteralPath $top -PathType Leaf)) { throw 'Missing update.mum; inspect package structure.' }
                foreach ($mum in $mums) {
                    $cat = Join-Path $inner ($mum.BaseName + '.cat')
                    if (-not (Test-Path -LiteralPath $cat -PathType Leaf)) {
                        throw "No same-stem catalog for $($mum.Name); inspect package structure."
                    }
                    & $SignTool verify /pa /v /c $cat $mum.FullName
                    if ($LASTEXITCODE -ne 0) { throw "Manifest membership failed: $($mum.Name)" }
                    [xml]$xml = Get-Content -LiteralPath $mum.FullName -Raw
                    $identity = $xml.DocumentElement.SelectSingleNode("*[local-name()='assemblyIdentity']")
                    if ($null -eq $identity) { throw "No assembly identity: $($mum.Name)" }
                    $entry.identities += [ordered]@{
                        manifest = $mum.Name; sha256 = (Hash $mum.FullName)
                        name = $identity.GetAttribute('name')
                        architecture = $identity.GetAttribute('processorArchitecture')
                        version = $identity.GetAttribute('version')
                        public_key_token = $identity.GetAttribute('publicKeyToken')
                    }
                }
                $topIdentity = @($entry.identities | Where-Object { $_.manifest -ieq 'update.mum' })
                if ($topIdentity.Count -ne 1 -or $topIdentity[0].architecture -ne 'amd64' -or
                    $topIdentity[0].public_key_token -ne '31bf3856ad364e35') {
                    throw 'Unexpected top-level servicing identity.'
                }
                $record.cabs += $entry
            }
            if ((Hash $msu) -ne $pin.sha256) { throw 'MSU changed during verification.' }
            $record.status = 'PASS'
            Write-Host "PACKAGE_PASS $($pin.kb)"
        } catch {
            $record.error = $_.Exception.Message
            Write-Host "PACKAGE_FAIL $($pin.kb): $($record.error)"
        }
        $results += $record
        $record | ConvertTo-Json -Depth 12 | Set-Content -Encoding UTF8 -LiteralPath (Join-Path $Output ($pin.kb + '.json'))
    }
    $failed = @($results | Where-Object { $_.status -ne 'PASS' }).Count
    $status = if ($failed -eq 0) { 'PASS' } else { 'FAIL' }
    [ordered]@{
        status = $status; manifest_sha256 = (Hash $Manifest); signtool_sha256 = (Hash $SignTool)
        package_count = $results.Count; failed = $failed; packages = $results
    } | ConvertTo-Json -Depth 15 | Set-Content -Encoding UTF8 -LiteralPath (Join-Path $Output 'verification.json')
    Write-Host "UPDATE_VERIFICATION status=$status packages=$($results.Count) failed=$failed"
    if ($failed -ne 0) { throw 'One or more packages require review. Do not install.' }
} finally {
    Stop-Transcript
}
