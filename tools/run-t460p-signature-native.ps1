param(
    [Parameter(Mandatory=$true)][string]$Payload,
    [Parameter(Mandatory=$true)][string]$Observer,
    [Parameter(Mandatory=$true)][string]$ObserverSha256,
    [Parameter(Mandatory=$true)][string]$SignTool,
    [Parameter(Mandatory=$true)][string]$EnvironmentNote,
    [Parameter(Mandatory=$true)][string]$Output,
    [switch]$RunPrimary
)

Set-StrictMode -Version 2
$ErrorActionPreference = 'Stop'
$toolPin = '2ac86024b1fe60edc32f43ac6c21fc94999a023f8a1076e43c0806ac55ec7e1e'
$mediaPin = '17233c60c348728e0751c6e6e0277bfacf1aef31753d551b64d9be3366527c1d'
$providerPins = @{
    'wintrust.dll' = '804c0fac9b3b0f9686b3fe8a1c60e8ffcc6f8b2cd95cda7a8c8c2ff380ec791e'
    'crypt32.dll' = 'e242fed644440dbf6b7b774e0f1fa76509ecde216a7cd69e132e74f5e16bf8c8'
    'cryptnet.dll' = '18f2190f4bbb32438ccc02d8326dcf1061c4308418a053a9ecb1d71256b12e16'
    'mssip32.dll' = '2f17b2724adb3af7fe02d4104a656b8740079efba77f887b56710892333e6799'
    'mssign32.dll' = '9e458f729a172026026d8c8714c9b2e10608d7d3351e3a53de26e3d521f88af1'
    'softpub.dll' = '0997aad9a913eece30d6d36af381c5789f911828e29127955bf2196c9bac48a5'
    'imagehlp.dll' = 'cd0c98a1c4e2bc7af925ac91a287b780cde8737c34c983efa51b2fc2d39fa560'
}
$stockPin = '79885916c1a7fe598114e05ac14aa72dd8a7e1fe14b1cf6ff264006b3c120f21'
$tamperPin = 'b8a0051eb146f80996ee1cd681895e43b86873ad2ef1a10ffcb8772e6074919f'
$run = (New-Item -ItemType Directory -Path $Output).FullName
$system = Join-Path $env:SystemRoot 'System32'

function Get-Sha256([string]$Path) {
    $stream = [IO.File]::OpenRead($Path)
    try {
        $sha = [Security.Cryptography.SHA256]::Create()
        try {
            [BitConverter]::ToString($sha.ComputeHash($stream)).Replace('-', '').ToLowerInvariant()
        } finally { $sha.Clear() }
    } finally { $stream.Close() }
}

# Both Clear() and Close() are public on the CLR 2.0 classes used above.
function Assert-Sha256Pin([string]$Name, [string]$Pin) {
    if ($Pin -cnotmatch '\A[0-9a-fA-F]{64}\z') {
        throw "Invalid SHA-256 pin for ${Name}: expected exactly 64 hexadecimal characters, got $($Pin.Length): $Pin"
    }
}

function Get-StockModuleRejection([string]$Path, [string]$Hash) {
    $name = ($Path -split '\\')[-1]
    if ($providerPins.ContainsKey($name) -and $Path -ne "$system\$name") { return 'provider-not-system32' }
    if (!$Path.StartsWith("$system\", [StringComparison]::OrdinalIgnoreCase) -and `
        !$Path.StartsWith("$env:SystemRoot\WinSxS\", [StringComparison]::OrdinalIgnoreCase)) { return 'outside-stock-paths' }
    if ($name -eq 'appxsip.dll') { return 'prohibited-module' }
    if ($providerPins.ContainsKey($name) -and $Hash -ne $providerPins[$name]) { return 'provider-hash-mismatch' }
    return ''
}

function Write-ProvenanceRejection($Log, $Module, $Expected, $Actual, $Reason) {
    "$Module`t$Expected`t$Actual`t$Reason" | Add-Content -LiteralPath $Log -Encoding UTF8
}

function Get-SignatureArgv($Row, [string]$Root) {
    $target = Join-Path $Root $Row.target
    if ($Row.kind -eq 'wrapper') { return @('verify','/pa','/v',$target) }
    if ($Row.kind -eq 'catalog') { return @('verify','/kp','/v',$target) }
    return @('verify','/kp','/v','/c',(Join-Path $Root $Row.catalog),$target)
}

function Invoke-Observed([string]$Id, [string[]]$Arguments, [bool]$RequireProviders) {
    $prefix = Join-Path $run $Id
    $Arguments | Set-Content -LiteralPath "$prefix.arguments.txt" -Encoding UTF8
    $global:LASTEXITCODE = $null
    try {
        & $observerPath "$prefix.modules.tsv" "$prefix.stdout.txt" "$prefix.stderr.txt" $toolPath @Arguments
    } catch {
        $_ | Out-String | Set-Content -LiteralPath "$prefix.observer-errors.txt" -Encoding UTF8
    }
    $code = $LASTEXITCODE
    "$code" | Set-Content -LiteralPath "$prefix.exit.txt" -Encoding ASCII

    $loaded = @{}
    $childExit = $null
    $imageCount = 0
    $imageSeen = $false
    $provenance = $true
    $rejectLog = "$prefix.provenance-rejections.tsv"
    "module`texpected_sha256`tactual_sha256`treason" | Set-Content -LiteralPath $rejectLog -Encoding UTF8
    $hashLog = "$prefix.module-hashes.tsv"
    "module_path`tsha256`tfile_version" | Set-Content -LiteralPath $hashLog -Encoding UTF8
    $moduleRows = @()
    if ([IO.File]::Exists("$prefix.modules.tsv")) {
        $moduleRows = [IO.File]::ReadAllLines("$prefix.modules.tsv", [Text.Encoding]::UTF8)
    }
    foreach ($line in $moduleRows) {
        $fields = $line.Split([char[]]@([char]9), 2)
        if ($fields.Length -ne 2) {
            $provenance = $false
            continue
        }
        if ($fields[0] -eq 'child_exit') {
            [uint32]$value = 0
            if ($null -ne $childExit -or ![UInt32]::TryParse($fields[1], [ref]$value)) {
                $provenance = $false
            } else {
                $childExit = $value
            }
        } elseif ($fields[0] -eq 'image' -or $fields[0] -eq 'load') {
            $path = $fields[1]
            $name = ($path -split '\\')[-1]
            $expected = $providerPins[$name]
            if ($fields[0] -eq 'image') { $expected = $toolPin }
            try {
                $version = [Diagnostics.FileVersionInfo]::GetVersionInfo($path)
                $hash = Get-Sha256 $path
                "$path`t$hash`t$($version.FileVersion)" | Add-Content -LiteralPath $hashLog -Encoding UTF8
                if ($fields[0] -eq 'image') {
                    $imageCount++
                    $imageSeen = $path -eq $toolPath -and $hash -eq $toolPin
                    if (!$imageSeen -or $imageCount -ne 1) {
                        $provenance = $false
                        Write-ProvenanceRejection $rejectLog $path $toolPin $hash 'unexpected-or-duplicate-image'
                    }
                } else {
                    $reason = Get-StockModuleRejection $path $hash
                    if ($reason) {
                        $provenance = $false
                        Write-ProvenanceRejection $rejectLog $path $expected $hash $reason
                    }
                    $loaded[$name] = $true
                }
            } catch {
                $provenance = $false
                Write-ProvenanceRejection $rejectLog $path $expected '' 'module-inventory-error'
                "module inventory error: $_" | Add-Content -LiteralPath "$prefix.observer-errors.txt" -Encoding UTF8
            }
        } else {
            $provenance = $false
        }
    }
    if ($RequireProviders) {
        foreach ($required in @('wintrust.dll', 'crypt32.dll')) {
            if (!$loaded.ContainsKey($required)) {
                $provenance = $false
                Write-ProvenanceRejection $rejectLog $required $providerPins[$required] '' 'required-provider-missing'
            }
        }
    }
    $exitMatches = $null -ne $childExit -and $null -ne $code -and `
        ([int64]$childExit -eq $code -or ([int64]$childExit - 4294967296) -eq $code)
    $streamsExist = [IO.File]::Exists("$prefix.stdout.txt") -and [IO.File]::Exists("$prefix.stderr.txt")
    $complete = $imageSeen -and $provenance -and $exitMatches -and $streamsExist
    @("child_exit=$childExit", "outer_exit=$code", "provenance_complete=$complete") |
        Set-Content -LiteralPath "$prefix.provenance.txt" -Encoding ASCII
    return @{complete=$complete; exit=$code}
}

function Check-Control([string]$Id, [string[]]$Arguments, [int]$Expected) {
    $result = Invoke-Observed $Id $Arguments $true
    $passed = $result.complete -and $result.exit -eq $Expected
    $status = if ($passed) { 'PASS' } else { 'BLOCKED' }
    "$Id`t$status`t$($result.exit)`t$Expected" | Add-Content -LiteralPath (Join-Path $run 'controls.tsv') -Encoding ASCII
    return $passed
}

try {
    Assert-Sha256Pin 'SignTool' $toolPin
    Assert-Sha256Pin 'B.2 manifest' $mediaPin
    Assert-Sha256Pin 'observer' $ObserverSha256
    Assert-Sha256Pin 'ci.dll control' $stockPin
    Assert-Sha256Pin 'tampered INF control' $tamperPin
    foreach ($provider in $providerPins.Keys) { Assert-Sha256Pin $provider $providerPins[$provider] }
    $os = Get-WmiObject -Class Win32_OperatingSystem
    if ($os.Version -ne '6.1.7601' -or $os.ProductType -ne 1 -or [IntPtr]::Size -ne 8 -or !$EnvironmentNote.Trim()) {
        throw 'Expected an x64 January 2020 Windows 7 client and a recorded offline child identity'
    }
    $root = (Get-Item -LiteralPath $Payload).FullName
    $observerPath = (Get-Item -LiteralPath $Observer).FullName
    $tool = Get-Item -LiteralPath $SignTool
    $toolPath = $tool.FullName
    $toolInfo = [Diagnostics.FileVersionInfo]::GetVersionInfo($toolPath)
    $toolVersion = $toolInfo.ProductVersion
    if ((Get-Sha256 $observerPath) -ne $ObserverSha256 -or (Get-Sha256 $toolPath) -ne $toolPin -or `
        $toolVersion -ne '10.0.19041.1' -or `
        @(Get-ChildItem -LiteralPath $tool.DirectoryName -Force).Count -ne 1) {
        throw 'Observer pin, SignTool pin, or exe-only private directory mismatch'
    }
    $manifestPath = Join-Path $root 'SHA256SUMS'
    if ((Get-Sha256 $manifestPath) -ne $mediaPin) { throw 'B.2 manifest pin mismatch' }
    foreach ($line in Get-Content -LiteralPath $manifestPath) {
        if ($line -notmatch '\A([a-fA-F0-9]{64})  ([a-zA-Z0-9_./-]+)\z' -or $Matches[2] -match '(^/|(^|/)\.\.(/|$))') {
            throw 'Invalid manifest line'
        }
        $pin = $Matches[1]
        $path = $Matches[2]
        if ((Get-Sha256 (Join-Path $root $path)) -ne $pin) { throw "Input SHA-256 mismatch: $path" }
    }
    Copy-Item -LiteralPath $manifestPath, (Join-Path $root 'operations.tsv') -Destination $run
    @("os=$($os.Caption) version=$($os.Version) architecture=$($os.OSArchitecture)",
        "started_utc=$([DateTime]::UtcNow.ToString('o'))", "powershell=$($PSVersionTable.PSVersion)",
        "clr=$([Environment]::Version)", "process_pointer_bytes=$([IntPtr]::Size)",
        "execution_policy=$(Get-ExecutionPolicy)", "child_and_network=$EnvironmentNote",
        "tool=$toolPath", "tool_sha256=$toolPin",
        "tool_product_version=$($toolVersion)", "observer_sha256=$ObserverSha256",
        "manifest_sha256=$mediaPin", 'policy=Windows 7 OS providers; /pa and /kp; no target override') |
        Set-Content -LiteralPath (Join-Path $run 'environment.txt') -Encoding UTF8
    Get-WmiObject -Class Win32_QuickFixEngineering | Select-Object -ExpandProperty HotFixID | Sort-Object |
        Set-Content -LiteralPath (Join-Path $run 'updates.txt') -Encoding ASCII
    $cbs = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\Packages'
    Get-ChildItem $cbs | ForEach-Object {
        "$($_.PSChildName)`t$((Get-ItemProperty -LiteralPath $_.PSPath -Name CurrentState).CurrentState)"
    } | Set-Content -LiteralPath (Join-Path $run 'cbs-packages.tsv') -Encoding UTF8
    $trust = Join-Path $run 'trust-context.txt'
    foreach ($location in @('LocalMachine', 'CurrentUser')) {
        foreach ($name in @('Root', 'CA', 'Disallowed')) {
            $storeLocation = [Security.Cryptography.X509Certificates.StoreLocation]$location
            $store = New-Object Security.Cryptography.X509Certificates.X509Store -ArgumentList $name, $storeLocation
            # OpenExistingOnly prevents creation of a store that is absent.
            try {
                $store.Open([Security.Cryptography.X509Certificates.OpenFlags]::OpenExistingOnly)
                "$location $name certificate thumbprints" | Add-Content -LiteralPath $trust -Encoding UTF8
                $store.Certificates | ForEach-Object { $_.Thumbprint } | Sort-Object |
                    Add-Content -LiteralPath $trust -Encoding UTF8
            } catch {
                "$location $name inventory error: $_" | Add-Content -LiteralPath $trust -Encoding UTF8
            } finally { $store.Close() }
        }
    }

    $env:PATH = "$system;$env:SystemRoot"
    $help = Invoke-Observed 'verify-help' @('verify','/?') $false
    if (!$help.complete -or $help.exit -ne 0) { throw 'Standalone SignTool help or module capture failed' }
    $helpText = [IO.File]::ReadAllText((Join-Path $run 'verify-help.stdout.txt'))
    $helpText += [IO.File]::ReadAllText((Join-Path $run 'verify-help.stderr.txt'))
    if ($helpText -notmatch '/kp\b') { throw 'Kernel-policy help missing' }
    $stock = Join-Path $system 'ci.dll'
    if ((Get-Sha256 $stock) -ne $stockPin) {
        throw 'Stock signed ci.dll control pin mismatch'
    }
    $cat = Join-Path $root 'payload/usb-xhci/iusb3xhc.cat'
    $inf = Join-Path $root 'payload/usb-xhci/iusb3xhc.inf'
    $sys = Join-Path $root 'payload/usb-xhci/iusb3xhc.sys'
    $wrongCat = Join-Path $root 'payload/usb-hub/iusb3hub.cat'
    $tampered = Join-Path $run 'tampered/iusb3xhc.inf'
    $null = New-Item -ItemType Directory -Path (Split-Path $tampered)
    [byte[]]$bytes = [IO.File]::ReadAllBytes($inf)
    $offset = [Array]::IndexOf($bytes, [byte]0x5b)
    if ($offset -lt 0) { throw 'Tamper control has no expected INI section delimiter' }
    $bytes[$offset] = [byte]0x21
    [IO.File]::WriteAllBytes($tampered, $bytes)
    $tamperedHash = Get-Sha256 $tampered
    if ($tamperedHash -ne $tamperPin) {
        throw 'Tamper control does not match the prepared mutation'
    }
    $tamperedHash | Set-Content -LiteralPath (Join-Path $run 'tampered-sha256.txt') -Encoding ASCII
    "id`tstatus`texit`texpected" | Set-Content -LiteralPath (Join-Path $run 'controls.tsv') -Encoding ASCII
    $controls = @(
        (Check-Control 'stock-embedded-trust' @('verify','/pa','/v',$stock) 0)
        (Check-Control 'unsigned-trust' @('verify','/pa','/v',$observerPath) 1)
        (Check-Control 'known-catalog' @('verify','/kp','/v',$cat) 0)
        (Check-Control 'known-inf-member' @('verify','/kp','/v','/c',$cat,$inf) 0)
        (Check-Control 'known-sys-member' @('verify','/kp','/v','/c',$cat,$sys) 0)
        (Check-Control 'wrong-catalog' @('verify','/kp','/v','/c',$wrongCat,$inf) 1)
        (Check-Control 'tampered-member' @('verify','/kp','/v','/c',$cat,$tampered) 1)
    )
    if ($controls -contains $false) { throw 'Control or module-provenance gate failed' }
    if (!$RunPrimary) {
        'status=PASS_CONTROL_EXITS_PENDING_SEMANTIC_REVIEW' | Set-Content -LiteralPath (Join-Path $run 'summary.txt')
        exit 0
    }

    $passed = 0
    $rows = @(Import-Csv -Path (Join-Path $root 'operations.tsv') -Delimiter "`t")
    "id`tkind`tstatus`texit" | Set-Content -LiteralPath (Join-Path $run 'results.tsv') -Encoding ASCII
    foreach ($row in $rows) {
        $arguments = @(Get-SignatureArgv $row $root)
        $result = Invoke-Observed $row.id $arguments $true
        $status = if (!$result.complete) { 'BLOCKED' } elseif ($result.exit -ne 0) { 'FAIL' } else { 'PASS' }
        if ($status -eq 'PASS') { $passed++ }
        "$($row.id)`t$($row.kind)`t$status`t$($result.exit)" |
            Add-Content -LiteralPath (Join-Path $run 'results.tsv') -Encoding ASCII
    }
    $status = if ($passed -eq 24) { 'PASS' } else { 'FAIL_OR_BLOCKED' }
    @("status=$status", "passed=$passed", 'required=24') | Set-Content -LiteralPath (Join-Path $run 'summary.txt')
    exit [int]($passed -ne 24)
} catch {
    $_ | Out-String | Set-Content -LiteralPath (Join-Path $run 'run-error.txt')
    'status=BLOCKED' | Set-Content -LiteralPath (Join-Path $run 'summary.txt')
    Write-Error -ErrorAction Continue $_
    exit 2
}
