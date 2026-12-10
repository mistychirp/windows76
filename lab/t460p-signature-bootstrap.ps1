param([string]$Payload = 'D:\.', [switch]$RunPrimary)

Set-StrictMode -Version 2
$ErrorActionPreference = 'Stop'
$toolMedia = Split-Path -Parent $MyInvocation.MyCommand.Path
$observerPin = 'f6099ca5d75c888b1849e81c4519ba5147f31d1b652e1b2a96ed8e03e3769eae'
$toolPin = '2ac86024b1fe60edc32f43ac6c21fc94999a023f8a1076e43c0806ac55ec7e1e'
$runnerPin = '547b2effb0d8ba903b48a951709bb61d3340a5893d39acd9f9d314f7e8d39093'
$payloadPin = '17233c60c348728e0751c6e6e0277bfacf1aef31753d551b64d9be3366527c1d'

function Get-Sha256([string]$Path) {
    $stream = [IO.File]::OpenRead($Path)
    try {
        $sha = [Security.Cryptography.SHA256]::Create()
        try {
            [BitConverter]::ToString($sha.ComputeHash($stream)).Replace('-', '').ToLowerInvariant()
        } finally { $sha.Clear() }
    } finally { $stream.Close() }
}

# A new leaf for every invocation keeps the original B.3 attempt and every retry separate.
$runName = 'run-' + [DateTime]::UtcNow.ToString('yyyyMMddTHHmmssZ') + '-' + [Guid]::NewGuid().ToString('N')
$receiptRoot = 'C:\W76-B3-1'
[void][IO.Directory]::CreateDirectory($receiptRoot)
$work = (New-Item -ItemType Directory -Path (Join-Path $receiptRoot $runName)).FullName
Write-Host "Receipt directory: $work"
$receipt = Join-Path $work 'bootstrap.txt'
try {
    foreach ($pin in @($observerPin, $toolPin, $runnerPin, $payloadPin)) {
        if ($pin -cnotmatch '\A[0-9a-fA-F]{64}\z') { throw 'Malformed bootstrap SHA-256 pin' }
    }
    $os = [Environment]::OSVersion
    @("started_utc=$([DateTime]::UtcNow.ToString('o'))", "os=$($os.Version)",
        "powershell=$($PSVersionTable.PSVersion)", "clr=$([Environment]::Version)",
        "pointer_bytes=$([IntPtr]::Size)", "execution_policy=$(Get-ExecutionPolicy)",
        "payload=$Payload", "tools=$toolMedia", "run_primary=$([bool]$RunPrimary)") |
        Set-Content -LiteralPath $receipt -Encoding UTF8

    if ($os.Version -lt [Version]'6.1.7601' -or
        $os.Version -ge [Version]'6.2' -or [IntPtr]::Size -ne 8) {
        throw 'Expected an AMD64 Windows 7 SP1 guest'
    }
    if ((Get-Sha256 (Join-Path $Payload 'SHA256SUMS')) -ne $payloadPin) { throw 'B.2 payload manifest mismatch' }
    $standalone = (New-Item -ItemType Directory -Path (Join-Path $work 'standalone')).FullName
    $runner = Join-Path $work 'run-t460p-signature-native.ps1'
    $observer = Join-Path $work 'signature-module-observer.exe'
    $tool = Join-Path $standalone 'signtool.exe'
    Copy-Item -LiteralPath (Join-Path $toolMedia 'run-t460p-signature-native.ps1') -Destination $runner
    Copy-Item -LiteralPath (Join-Path $toolMedia 'signature-module-observer.exe') -Destination $observer
    Copy-Item -LiteralPath (Join-Path $toolMedia 'candidate\signtool.exe') -Destination $tool
    $actualRunner = Get-Sha256 $runner
    $actualObserver = Get-Sha256 $observer
    $actualTool = Get-Sha256 $tool
    @("runner_sha256=$actualRunner", "observer_sha256=$actualObserver", "signtool_sha256=$actualTool",
        "payload_manifest_sha256=$payloadPin") | Add-Content -LiteralPath $receipt -Encoding UTF8
    if ($actualRunner -ne $runnerPin -or $actualObserver -ne $observerPin -or $actualTool -ne $toolPin) {
        throw 'Tool media file pin mismatch'
    }

    $note = Read-Host 'Enter child and parent IDs and verified offline NIC state'
    if (!$note -or !$note.Trim() -or $note.Contains('"')) {
        throw 'Enter the child identity and network note without double quotes'
    }
    "environment_note=$note" | Add-Content -LiteralPath $receipt -Encoding UTF8
    $powershell = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $leaf = 'controls'
    $primaryFlag = @()
    if ($RunPrimary) {
        $leaf = 'primary'
        $primaryFlag = @('-RunPrimary')
    }
    $output = Join-Path $work $leaf
    $global:LASTEXITCODE = $null
    & $powershell -NoProfile -ExecutionPolicy RemoteSigned -File $runner -Payload $Payload `
        -Observer $observer -ObserverSha256 $observerPin -SignTool $tool -EnvironmentNote $note -Output $output @primaryFlag
    $code = $LASTEXITCODE
    if ($null -eq $code) { throw 'Runner did not return a process exit code' }
    "runner_exit=$code" | Add-Content -LiteralPath $receipt -Encoding ASCII
    Write-Host "Runner exit (${leaf}): $code"
    exit $code
} catch {
    $_ | Out-String | Set-Content -LiteralPath (Join-Path $work 'bootstrap-error.txt') -Encoding UTF8
    'status=BLOCKED' | Add-Content -LiteralPath $receipt -Encoding ASCII
    Write-Error -ErrorAction Continue $_
    exit 2
}
