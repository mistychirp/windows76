param(
    [Parameter(Mandatory=$true)][string]$Msu,
    [Parameter(Mandatory=$true)][string]$SignTool,
    [Parameter(Mandatory=$true)][string]$Output
)
$ErrorActionPreference = 'Stop'
$pin = '43234d2986ca9b0de75d5183977964d161a8395c3396279ddfc9b20698e5bc34'
$innerPin = '374c2ef24e52c280fbdc3a0671e967a185f617e4b03761e864f5f532ba57e7d2'
$Msu = (Resolve-Path -LiteralPath $Msu).Path
$SignTool = (Resolve-Path -LiteralPath $SignTool).Path
if (Test-Path -LiteralPath $Output) { throw 'Use a new verification output directory.' }
$null = New-Item -ItemType Directory -Path $Output
$Output = (Resolve-Path -LiteralPath $Output).Path
Start-Transcript -Path (Join-Path $Output 'verification.log')
try {
    Get-CimInstance Win32_OperatingSystem | Format-List Caption,Version,BuildNumber,OSArchitecture
    Get-Item -LiteralPath $SignTool | Select-Object -ExpandProperty VersionInfo
    Get-FileHash -LiteralPath $SignTool -Algorithm SHA256
    $identity = Get-FileHash -LiteralPath $Msu -Algorithm SHA256
    $identity | Format-List
    if ($identity.Hash -ne $pin -or (Get-Item -LiteralPath $Msu).Length -ne 1034556) {
        throw 'MSU identity mismatch.'
    }
    $signature = Get-AuthenticodeSignature -FilePath $Msu
    $signature | Format-List Path,Status,StatusMessage,SignerCertificate,TimeStamperCertificate
    if ($signature.Status -ne 'Valid' -or
        $signature.SignerCertificate.Subject -notmatch '(^|,\s*)O=Microsoft Corporation(,|$)') {
        throw 'Microsoft MSU signature did not verify.'
    }
    $outer = (New-Item -ItemType Directory -Path (Join-Path $Output 'outer')).FullName
    $inner = (New-Item -ItemType Directory -Path (Join-Path $Output 'inner')).FullName
    & "$env:SystemRoot\System32\expand.exe" '-F:*' $Msu $outer
    if ($LASTEXITCODE -ne 0) { throw 'MSU extraction failed.' }
    $cab = Join-Path $outer 'Windows6.1-KB2999226-x64.cab'
    if ((Get-FileHash -LiteralPath $cab -Algorithm SHA256).Hash -ne $innerPin) {
        throw 'Update CAB identity mismatch.'
    }
    & "$env:SystemRoot\System32\expand.exe" '-F:*' $cab $inner
    if ($LASTEXITCODE -ne 0) { throw 'Update CAB extraction failed.' }
    $cats = @(Get-ChildItem -LiteralPath $inner -Filter '*.cat' -File | Sort-Object Name)
    if ($cats.Count -ne 8) { throw 'Unexpected catalog count.' }
    foreach ($cat in $cats) {
        $mum = Join-Path $inner ($cat.BaseName + '.mum')
        if (-not (Test-Path -LiteralPath $mum -PathType Leaf)) { throw "Missing $mum" }
        & $SignTool verify /pa /v $cat.FullName
        if ($LASTEXITCODE -ne 0) { throw "Catalog signature failed: $($cat.Name)" }
        & $SignTool verify /pa /v /c $cat.FullName $mum
        if ($LASTEXITCODE -ne 0) { throw "Catalog membership failed: $mum" }
    }
    [xml]$manifest = Get-Content -LiteralPath (Join-Path $inner 'update.mum') -Raw
    $assembly = $manifest.assembly.assemblyIdentity
    if ($assembly.name -ne 'Package_for_KB2999226' -or $assembly.version -ne '6.1.1.7' -or
        $assembly.processorArchitecture -ne 'amd64') { throw 'Servicing identity mismatch.' }
    [ordered]@{
        status = 'PASS'
        msu_sha256 = $identity.Hash.ToLowerInvariant()
        cab_sha256 = $innerPin
        package = 'Package_for_KB2999226~31bf3856ad364e35~amd64~~6.1.1.7'
        catalogs = @($cats.Name)
    } | ConvertTo-Json | Set-Content -Encoding Ascii -LiteralPath (Join-Path $Output 'verification.json')
    Write-Output "AUTHENTICITY_PASS sha256=$pin catalogs=8"
} finally {
    Stop-Transcript
}
