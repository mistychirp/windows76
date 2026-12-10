param([Parameter(Mandatory=$true)][string]$Payload)
$ErrorActionPreference = 'Stop'
$runner = Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) 'run-t460p-signature-native.ps1'
$tokens = $null
$errors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($runner, [ref]$tokens, [ref]$errors)
if ($errors.Count -ne 0) { throw ($errors | Out-String) }
foreach ($name in @('Assert-Sha256Pin','Get-StockModuleRejection','Get-SignatureArgv')) {
    $node = $ast.Find({ param($x)
        $x -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $x.Name -eq $name
    }, $true)
    . ([scriptblock]::Create($node.Extent.Text))
}
$system = 'C:\Windows\System32'
$env:SystemRoot = 'C:\Windows'
$pin = 'a' * 64
$wrong = 'b' * 64
$providerPins = @{ 'wintrust.dll' = $pin; 'crypt32.dll' = 'c' * 64 }
Assert-Sha256Pin 'wintrust.dll' $pin.ToUpperInvariant()
foreach ($bad in @($pin.Substring(0, 62), ('g' * 64), ($pin + "`n"), '')) {
    $rejected = $false
    try { Assert-Sha256Pin 'wintrust.dll' $bad } catch {
        $rejected = $_.Exception.Message -like '*wintrust.dll*exactly 64*'
    }
    if (!$rejected) { throw 'Malformed pin admitted' }
}

$good = Get-StockModuleRejection 'c:\windows\system32\WinTrust.dll' $pin
$badHash = Get-StockModuleRejection 'C:\Windows\System32\wintrust.dll' $wrong
$private = Get-StockModuleRejection 'C:\Tool\wintrust.dll' $pin
$privateSxs = Get-StockModuleRejection 'C:\Windows\WinSxS\sdk\wintrust.dll' $pin
$appx = Get-StockModuleRejection 'C:\Windows\System32\appxsip.dll' $wrong
$systemDependency = Get-StockModuleRejection 'C:\Windows\System32\kernel32.dll' $wrong
if ($good -or $badHash -ne 'provider-hash-mismatch' -or
    $private -ne 'provider-not-system32' -or $privateSxs -ne 'provider-not-system32' -or
    $appx -ne 'prohibited-module' -or $systemDependency) {
    throw 'Module-provenance classification regression'
}

$rows = @(Import-Csv -LiteralPath (Join-Path $Payload 'operations.tsv') -Delimiter "`t")
$prefix = @{wrapper=@('verify','/pa','/v'); catalog=@('verify','/kp','/v'); inf=@('verify','/kp','/v','/c'); sys=@('verify','/kp','/v','/c')}
if ($rows.Count -ne 24) { throw 'Incorrect operation count' }
foreach ($row in $rows) {
    $expected = $prefix[$row.kind]
    if ($row.catalog -ne '-') { $expected += (Join-Path $Payload $row.catalog) }
    $expected += (Join-Path $Payload $row.target)
    $actual = @(Get-SignatureArgv $row $Payload)
    if (($actual -join "`t") -cne ($expected -join "`t")) { throw "Argument mismatch $($row.id)" }
}
Write-Output 'PASS: runner parse, four malformed-pin rejections, six module-provenance controls and all 24 native command vectors'
