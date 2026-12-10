param(
    [Parameter(Mandatory = $true)][string]$Output,
    [switch]$SelfTest,
    [switch]$CheckPayload,
    [string]$Payload,
    [string]$ManifestSha256,
    [string]$SignTool,
    [string]$EnvironmentNote
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$toolPin = '0d0189af3356554a462c2a60d0d59f6006b68d743f5c0cc93c530b083706f075'
$toolVersion = '10.0.26100.9457'

function Get-Sha256([string]$Path) {
    $stream = [IO.File]::OpenRead($Path)
    try {
        $sha = [Security.Cryptography.SHA256]::Create()
        try {
            [BitConverter]::ToString($sha.ComputeHash($stream)).Replace('-', '').ToLowerInvariant()
        } finally { $sha.Dispose() }
    } finally { $stream.Dispose() }
}

function Invoke-Recorded([string]$Directory, [string]$Id, [string]$Exe, [string]$Arguments) {
    $prefix = Join-Path $Directory $Id
    $started = [DateTime]::UtcNow.ToString('o')
    @("executable=$Exe", "arguments=$Arguments", "started_utc=$started") |
        Set-Content -LiteralPath "$prefix.invocation.txt" -Encoding UTF8
    try {
        $info = New-Object Diagnostics.ProcessStartInfo
        $info.FileName = $Exe
        $info.Arguments = $Arguments
        $info.WorkingDirectory = $Directory
        $info.UseShellExecute = $false
        $info.RedirectStandardOutput = $true
        $info.RedirectStandardError = $true
        $stdout = [IO.File]::Open("$prefix.stdout.txt", 'CreateNew', 'Write')
        try {
            $stderr = [IO.File]::Open("$prefix.stderr.txt", 'CreateNew', 'Write')
            try {
                $process = [Diagnostics.Process]::Start($info)
                try {
                    # Drain both pipes concurrently and preserve the original bytes.
                    $outCopy = $process.StandardOutput.BaseStream.CopyToAsync($stdout)
                    $errCopy = $process.StandardError.BaseStream.CopyToAsync($stderr)
                    $process.WaitForExit()
                    [Threading.Tasks.Task]::WaitAll([Threading.Tasks.Task[]]@($outCopy, $errCopy))
                    $code = $process.ExitCode
                } finally { $process.Dispose() }
            } finally { $stderr.Dispose() }
        } finally { $stdout.Dispose() }
        if ($null -eq $code) { throw 'Child process supplied no exit code' }
        [string]$code | Set-Content -LiteralPath "$prefix.exit.txt" -Encoding ASCII
        return [int]$code
    } catch {
        $_ | Out-String | Set-Content -LiteralPath "$prefix.launch-error.txt" -Encoding UTF8
        return $null
    } finally {
        "finished_utc=$([DateTime]::UtcNow.ToString('o'))" |
            Add-Content -LiteralPath "$prefix.invocation.txt" -Encoding UTF8
    }
}

function Write-Result([string]$Id, $Code) {
    if ($null -eq $Code) {
        "$Id`tBLOCKED`t"
    } elseif ($Code -eq 0) {
        "$Id`tPASS`t0"
    } else {
        "$Id`tFAIL`t$Code"
    }
}

function Complete-Group([string]$Directory, [string]$Name, [int]$Passed, [int]$Expected) {
    $status = if ($Passed -eq $Expected) { 'PASS' } else { 'FAIL' }
    @("status=$status", "group=$Name", "passed=$Passed", "required=$Expected") |
        Set-Content -LiteralPath (Join-Path $Directory 'summary.txt') -Encoding ASCII
    Write-Host "$Name $status ($Passed/$Expected required process results)"
    if ($status -eq 'PASS') { return 0 }
    return 1
}

function Quote-Path([string]$Path) {
    if ($Path -match '["\r\n]') { throw "Invalid file argument: $Path" }
    return ('"{0}"' -f $Path)
}

function Get-VerifiedPlans([string]$RootPath, [string]$ManifestPath) {
    $root = $RootPath
    $pinned = @{}
    foreach ($line in Get-Content -LiteralPath $manifestPath) {
        if ($line -cnotmatch '^([a-f0-9]{64})  (operations\.tsv|target-win7\.tsv|verify-t460p-signatures-b2\.ps1|payload/[a-zA-Z0-9_-]+/[a-zA-Z0-9_.-]+)$') {
            throw "Malformed manifest row: $line"
        }
        $hash = $Matches[1]
        $name = $Matches[2]
        if ($pinned.ContainsKey($name) -or $name -match '/\.\.?$') { throw "Invalid manifest path: $name" }
        $path = Join-Path $root $name
        if ((Get-Sha256 $path) -ne $hash) { throw "Input SHA-256 mismatch: $name" }
        $pinned[$name] = $hash
    }
    if ($pinned.Count -ne 27 -or !$pinned.ContainsKey('operations.tsv') -or
        !$pinned.ContainsKey('target-win7.tsv') -or !$pinned.ContainsKey('verify-t460p-signatures-b2.ps1') -or
        (Get-Sha256 $PSCommandPath) -ne $pinned['verify-t460p-signatures-b2.ps1']) {
        throw 'Input manifest or executing runner is incomplete'
    }
    $plan = Join-Path $root 'operations.tsv'
    $rows = @(Import-Csv -LiteralPath $plan -Delimiter "`t")
    $kinds = @('wrapper') * 4 + @('catalog') * 6 + @('inf') * 6 + @('sys') * 8
    $extensions = @{wrapper = '.exe'; catalog = '.cat'; inf = '.inf'; sys = '.sys'}
    $targets = @{}
    $catalogs = @{}
    if ($rows.Count -ne $kinds.Count) { throw 'Expected exactly 24 operation rows' }
    for ($i = 0; $i -lt $rows.Count; $i++) {
        $row = $rows[$i]
        $kind = $kinds[$i]
        if ($row.id -cne ('{0:00}' -f ($i + 1)) -or $row.kind -cne $kind -or
            $row.target -notlike 'payload/*' -or !$pinned.ContainsKey($row.target) -or
            $targets.ContainsKey($row.target) -or [IO.Path]::GetExtension($row.target) -ne $extensions[$kind]) {
            throw "Invalid operation row: $($row.id)"
        }
        $targets[$row.target] = $true
        if ($kind -eq 'inf' -or $kind -eq 'sys') {
            if (!$catalogs.ContainsKey($row.catalog)) { throw "Invalid catalog reference: $($row.id)" }
        } elseif ($row.catalog -cne '-') {
            throw "Unexpected catalog reference: $($row.id)"
        }
        if ($kind -eq 'catalog') { $catalogs[$row.target] = $true }
    }

    $targetRows = @(Import-Csv -LiteralPath (Join-Path $root 'target-win7.tsv') -Delimiter "`t")
    $members = @($rows | Where-Object { $_.kind -eq 'inf' -or $_.kind -eq 'sys' })
    if ($targetRows.Count -ne $members.Count) { throw 'Expected exactly 14 target operation rows' }
    for ($i = 0; $i -lt $members.Count; $i++) {
        $row = $targetRows[$i]
        $member = $members[$i]
        if ($row.id -cne $member.id -or $row.kind -cne $member.kind -or
            $row.target -cne $member.target -or $row.catalog -cne $member.catalog) {
            throw "Target operation does not match primary membership row $($member.id)"
        }
    }
    return @{primary = $rows; 'target-win7' = $targetRows}
}

function Get-SignToolArguments([string]$RootPath, [string]$Group, $Row) {
    $target = Quote-Path (Join-Path $RootPath $Row.target)
    if ($Group -eq 'primary') {
        switch ($Row.kind) {
            'wrapper' { return "verify /pa /v $target" }
            'catalog' { return "verify /kp /v $target" }
            { $_ -in 'inf', 'sys' } {
                $catalog = Quote-Path (Join-Path $RootPath $Row.catalog)
                return "verify /kp /v /c $catalog $target"
            }
        }
    } elseif ($Group -eq 'target-win7' -and $Row.kind -in 'inf', 'sys') {
        $catalog = Quote-Path (Join-Path $RootPath $Row.catalog)
        return "verify /v /o 2:6.1.7601 /c $catalog $target"
    }
    throw "Unsupported operation group or kind: $Group / $($Row.kind)"
}

function Invoke-SignatureGroup([string]$Name, [string]$Exe, [array]$Commands) {
    $directory = (New-Item -ItemType Directory -Path (Join-Path $run $Name)).FullName
    $table = Join-Path $directory 'results.tsv'
    "id`tstatus`texit_code" | Set-Content -LiteralPath $table -Encoding ASCII
    $passed = 0
    foreach ($command in $Commands) {
        $code = Invoke-Recorded $directory $command.id $Exe $command.arguments
        Write-Result $command.id $code | Add-Content -LiteralPath $table -Encoding ASCII
        if ($null -ne $code -and $code -eq 0) { $passed++ }
    }
    return (Complete-Group $directory $Name $passed $Commands.Count)
}

function Write-VerificationSummary([int]$PrimaryExit, [int]$TargetExit) {
    $primaryStatus = if ($PrimaryExit -eq 0) { 'PASS' } else { 'FAIL' }
    $targetStatus = if ($TargetExit -eq 0) { 'PASS' } else { 'FAIL' }
    @("primary_status=$primaryStatus", "primary_exit=$PrimaryExit",
        "target_win7_status=$targetStatus", "target_win7_exit=$TargetExit") |
        Set-Content -LiteralPath (Join-Path $run 'summary.txt') -Encoding ASCII
    return [int]($PrimaryExit -ne 0 -or $TargetExit -ne 0)
}

$windowsHost = [Environment]::OSVersion.Platform -eq [PlatformID]::Win32NT
$run = (New-Item -ItemType Directory -Path $Output).FullName

try {
    if ($SelfTest) {
        $table = Join-Path $run 'results.tsv'
        "id`tstatus`texit_code" | Set-Content -LiteralPath $table -Encoding ASCII
        $passed = 0
        $zeroArgs = $warningArgs = $null
        $tested = @(0, 1, 2, 37)
        foreach ($expected in $tested) {
            $id = 'synthetic-{0:00}' -f $expected
            if ($windowsHost) {
                $exe = Join-Path $env:SystemRoot 'System32\cmd.exe'
                $argsText = '/d /c "echo SYNTH_OUT&1>&2 echo SYNTH_ERR&exit /b {0}"' -f $expected
            } else {
                $exe = '/bin/sh'
                $argsText = '-c "echo SYNTH_OUT; echo SYNTH_ERR 1>&2; exit {0}"' -f $expected
            }
            if ($expected -eq 0) { $zeroArgs = $argsText }
            if ($expected -eq 2) { $warningArgs = $argsText }
            $code = Invoke-Recorded $run $id $exe $argsText
            Write-Result $id $code | Add-Content -LiteralPath $table -Encoding ASCII
            $prefix = Join-Path $run $id
            if ($null -ne $code -and $code -eq $expected -and
                [int](Get-Content -LiteralPath "$prefix.exit.txt") -eq $expected -and
                (Get-Content -Raw -LiteralPath "$prefix.stdout.txt").Trim() -eq 'SYNTH_OUT' -and
                (Get-Content -Raw -LiteralPath "$prefix.stderr.txt").Trim() -eq 'SYNTH_ERR') {
                $passed++
            }
        }
        $code = Invoke-Recorded $run 'synthetic-missing-exe' (Join-Path $run 'no-such-exe.exe') 'ignored'
        Write-Result 'synthetic-missing-exe' $code | Add-Content -LiteralPath $table -Encoding ASCII
        if ($null -eq $code -and (Test-Path -LiteralPath (Join-Path $run 'synthetic-missing-exe.launch-error.txt')) -and
            -not (Test-Path -LiteralPath (Join-Path $run 'synthetic-missing-exe.exit.txt'))) {
            $passed++
        }
        # Exercise the production group loop and summary with asymmetric outcomes.
        $ok = @{id = '01'; arguments = $zeroArgs}
        $warn = @{id = '02'; arguments = $warningArgs}
        $primary = Invoke-SignatureGroup 'primary' $exe @($ok, $warn)
        $target = Invoke-SignatureGroup 'target-win7' $exe @($ok)
        $mixedExit = Write-VerificationSummary $primary $target
        if ($primary -eq 1 -and $target -eq 0 -and $mixedExit -eq 1 -and
            (Get-Content -Raw -LiteralPath (Join-Path $run 'summary.txt')) -match
                '(?s)primary_status=FAIL.*target_win7_status=PASS') {
            $passed++
        }
        Move-Item -LiteralPath (Join-Path $run 'summary.txt') -Destination (Join-Path $run 'mixed-control-summary.txt')
        if ((Write-VerificationSummary 0 1) -eq 1 -and
            (Get-Content -Raw -LiteralPath (Join-Path $run 'summary.txt')) -match
                '(?s)primary_status=PASS.*target_win7_status=FAIL' -and
            (Write-VerificationSummary 0 0) -eq 0) {
            $passed++
        }
        exit (Complete-Group $run 'synthetic' $passed 7)
    }

    if (!$Payload -or $ManifestSha256 -notmatch '^[a-f0-9]{64}$') {
        throw 'Verification needs Payload and ManifestSha256'
    }
    $root = (Get-Item -LiteralPath $Payload).FullName
    $manifestPath = Join-Path $root 'SHA256SUMS'
    $manifestHash = Get-Sha256 $manifestPath
    if ($manifestHash -ne $ManifestSha256) { throw 'Transfer manifest SHA-256 mismatch' }
    $plans = Get-VerifiedPlans $root $manifestPath
    $commands = @{}
    $groups = @('primary', 'target-win7')
    foreach ($group in $groups) {
        $commands[$group] = @(foreach ($row in $plans[$group]) {
            [PSCustomObject]@{ id = $row.id; arguments = (Get-SignToolArguments $root $group $row) }
        })
    }
    Copy-Item -LiteralPath $manifestPath, (Join-Path $root 'operations.tsv'), (Join-Path $root 'target-win7.tsv') -Destination $run
    foreach ($group in $groups) {
        $commands[$group] | Export-Csv -LiteralPath (Join-Path $run "$group-arguments.csv") -NoTypeInformation -Encoding UTF8
    }
    if ($CheckPayload) {
        Write-Host 'Verified 27 transfer entries, 24 primary and 14 target-win7 operations. No SignTool invocation.'
        @('status=PASS', 'scope=transfer preflight', 'signtool_invocations=0') |
            Set-Content -LiteralPath (Join-Path $run 'summary.txt') -Encoding ASCII
        exit 0
    }

    if (!$windowsHost -or ![Environment]::Is64BitProcess -or !$SignTool -or
        [string]::IsNullOrWhiteSpace($EnvironmentNote)) {
        throw 'Verification needs x64 Windows PowerShell, SignTool and EnvironmentNote'
    }
    $os = Get-WmiObject -Class Win32_OperatingSystem
    $tool = Get-Item -LiteralPath $SignTool
    $toolHash = Get-Sha256 $tool.FullName
    @(
        "started_utc=$([DateTime]::UtcNow.ToString('o'))"
        "utc_offset=$([TimeZoneInfo]::Local.GetUtcOffset([DateTime]::Now))"
        "environment_note=$EnvironmentNote"
        'profile=Windows 11 REFERENCE trust engine'
        "os=$($os.Caption) $($os.Version) build=$($os.BuildNumber) architecture=$($os.OSArchitecture)"
        "powershell=$($PSVersionTable.PSVersion)"
        "tool_path=$($tool.FullName)"
        "tool_product_version=$($tool.VersionInfo.ProductVersion)"
        "tool_file_version=$($tool.VersionInfo.FileVersion)"
        "tool_sha256=$toolHash"
        "manifest_sha256=$manifestHash"
        "expected_manifest_sha256=$ManifestSha256"
        'primary=24 operations; Authenticode /pa wrappers, kernel policy /kp catalogs and members'
        'target_win7=14 explicit member checks with /o 2:6.1.7601 under the REFERENCE trust engine'
    ) | Set-Content -LiteralPath (Join-Path $run 'environment.txt') -Encoding UTF8
    if ([int]$os.BuildNumber -lt 22000 -or $os.ProductType -ne 1) { throw 'Expected a Windows 11 client' }
    if ($toolHash -ne $toolPin -or $tool.VersionInfo.ProductVersion -notmatch ('^{0}(\s|$)' -f [regex]::Escape($toolVersion))) {
        throw 'SignTool SHA-256 or product version does not match the M2.9 pin'
    }

    # Inventory the trust context read-only. Diagnostic errors have their own receipt.
    $diagnostics = Join-Path $run 'trust-context.txt'
    foreach ($name in @('signtool.exe.manifest', 'mssign32.dll', 'wintrust.dll', 'wintrust.dll.ini', 'appxsip.dll',
            'Microsoft.Windows.Build.Signing.mssign32.dll.manifest',
            'Microsoft.Windows.Build.Signing.wintrust.dll.manifest',
            'Microsoft.Windows.Build.Appx.AppxSip.dll.Manifest')) {
        $path = Join-Path $tool.DirectoryName $name
        $value = if (Test-Path -LiteralPath $path -PathType Leaf) { Get-Sha256 $path } else { 'absent' }
        "sdk_companion $name $value" | Add-Content -LiteralPath $diagnostics -Encoding UTF8
    }
    try {
        $revision = Get-ItemPropertyValue -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -Name UBR
        "os_update_build_revision=$revision" | Add-Content -LiteralPath $diagnostics -Encoding UTF8
        Get-WmiObject -Class Win32_NetworkAdapter -Filter 'NetEnabled = TRUE' |
            ForEach-Object { "enabled_adapter_index=$($_.Index) connection_status=$($_.NetConnectionStatus)" } |
            Add-Content -LiteralPath $diagnostics -Encoding UTF8
    } catch {
        "os/network inventory error: $_" | Add-Content -LiteralPath $diagnostics -Encoding UTF8
    }
    foreach ($location in @('LocalMachine', 'CurrentUser')) {
        foreach ($name in @('Root', 'CA', 'Disallowed')) {
            try {
                $store = New-Object Security.Cryptography.X509Certificates.X509Store -ArgumentList $name, $location
                $store.Open('ReadOnly')
                try {
                    "$location $name certificate thumbprints" | Add-Content -LiteralPath $diagnostics -Encoding UTF8
                    $store.Certificates | ForEach-Object { $_.Thumbprint } | Sort-Object |
                        Add-Content -LiteralPath $diagnostics -Encoding UTF8
                } finally { $store.Close() }
            } catch {
                "$location $name inventory error: $_" | Add-Content -LiteralPath $diagnostics -Encoding UTF8
            }
        }
    }

    $null = Invoke-Recorded $run 'verify-help' $tool.FullName 'verify /?'
    $primary = Invoke-SignatureGroup 'primary' $tool.FullName $commands['primary']
    $target = Invoke-SignatureGroup 'target-win7' $tool.FullName $commands['target-win7']
    exit (Write-VerificationSummary $primary $target)
} catch {
    $_ | Out-String | Set-Content -LiteralPath (Join-Path $run 'run-error.txt') -Encoding UTF8
    @('status=BLOCKED', 'see=run-error.txt') |
        Set-Content -LiteralPath (Join-Path $run 'summary.txt') -Encoding ASCII
    Write-Error -ErrorAction Continue $_
    exit 2
}
