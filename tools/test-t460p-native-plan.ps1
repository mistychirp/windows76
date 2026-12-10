param([Parameter(Mandatory=$true)][string]$Payload)
$ErrorActionPreference = 'Stop'
$runner = Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) 'run-t460p-signature-native.ps1'
$tokens = $null
$errors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($runner, [ref]$tokens, [ref]$errors)
if ($errors.Count -ne 0) { throw ($errors | Out-String) }
foreach ($name in @('Test-StockModule','Get-SignatureArgv')) {
    $node = $ast.Find({ param($x)
        $x -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $x.Name -eq $name
    }, $true)
    . ([scriptblock]::Create($node.Extent.Text))
}
$system = 'C:\Windows\System32'
$env:SystemRoot = 'C:\Windows'
$providerPins = @{ 'wintrust.dll' = 'stock-pin'; 'crypt32.dll' = 'crypt-pin' }
$good = Test-StockModule 'c:\windows\system32\WinTrust.dll' 'stock-pin'
$badHash = Test-StockModule 'C:\Windows\System32\wintrust.dll' 'wrong'
$private = Test-StockModule 'C:\Tool\wintrust.dll' 'stock-pin'
$privateSxs = Test-StockModule 'C:\Windows\WinSxS\sdk\wintrust.dll' 'stock-pin'
$appx = Test-StockModule 'C:\Windows\System32\appxsip.dll' 'some'
$systemDependency = Test-StockModule 'C:\Windows\System32\kernel32.dll' 'some'
if (!$good -or $badHash -or $private -or $privateSxs -or $appx -or !$systemDependency) {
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
Write-Output 'PASS: runner parse, six module-provenance controls and all 24 native command vectors'
