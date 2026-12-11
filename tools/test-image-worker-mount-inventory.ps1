#requires -Version 5.1
<#
Executable, data-only mount-parser regression tests. Loads ONLY the named function
ASTs from the owned runner, never its script body, C# helper, DISM or servicing.
May run on PowerShell 5.1 or newer; output identifies the actual runtime/platform.
Passing on non-Windows PowerShell is not native Windows 5.1 or servicing evidence.
#>
[CmdletBinding()]
param([string] $RunnerPath = (Join-Path $PSScriptRoot 'run-image-worker.ps1'))
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$parseTokens = $null; $parseErrors = $null
$runnerAst = [System.Management.Automation.Language.Parser]::ParseFile($RunnerPath, [ref]$parseTokens, [ref]$parseErrors)
if ($null -ne $parseErrors -and $parseErrors.Count -gt 0) { throw 'Runner failed parsing.' }
foreach ($functionName in @('Require', 'Read-MountInventory')) {
    $definitions = @($runnerAst.FindAll({
        param($node)
        $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -ceq $functionName
    }, $true))
    if ($definitions.Count -ne 1) { throw 'Expected exactly one named runner function.' }
    # Only these two reviewed function definitions; never dot-source the runner.
    . ([scriptblock]::Create($definitions[0].Extent.Text))
}
function Assert-Test([bool] $Condition, [string] $Message) {
    if (-not $Condition) { throw ('TEST FAIL: ' + $Message) }
}
$script:Response = [pscustomobject]@{ mounted_images_remaining = $null }
$caseCount = 0
$emptyText = "Deployment Image Servicing and Management tool`r`nMounted images:`r`n`r`nNo mounted images found.`r`nThe operation completed successfully.`r`n"
# Positive control: reproduce the ORIGINAL bug with actual automatic-variable semantics.
& {
    Set-StrictMode -Version Latest
    $matches = [regex]::Matches($emptyText, '(?im)^\s*Mount Dir(?:ectory)?\s*:\s*(.+?)\s*$')
    Assert-Test ($matches -is [System.Text.RegularExpressions.MatchCollection]) 'Legacy collection setup.'
    $null = $emptyText -match '(?im)^\s*No mounted images found\.\s*$'
    Assert-Test ($matches -is [hashtable]) '-match must replace case-insensitive $matches with automatic $Matches.'
    $groupsFailed = $false
    try { $null = @($matches | ForEach-Object { $_.Groups[1].Value.Trim() }) } catch { $groupsFailed = $true }
    Assert-Test $groupsFailed 'Original Groups failure must reproduce under StrictMode.'
}
$caseCount++
$goodCases = @(
    [pscustomobject]@{ name = 'empty CRLF'; text = $emptyText; paths = @() },
    [pscustomobject]@{ name = 'empty LF'; text = "Mounted images:`nNo mounted images found.`n"; paths = @() },
    [pscustomobject]@{ name = 'single'; text = "Mount Dir : C:\W76Scratch\run-002\mount`r`nImage File : C:\candidate.wim`r`n"; paths = @('C:\W76Scratch\run-002\mount') },
    [pscustomobject]@{ name = 'multiple'; text = "Mount Dir : C:\first mount`nStatus : Ok`nMount Directory : D:\second`nStatus : Ok`n"; paths = @('C:\first mount', 'D:\second') },
    [pscustomobject]@{ name = 'tabs'; text = "`tMount Dir`t:`tC:\mount`t`r`n"; paths = @('C:\mount') }
)
foreach ($case in $goodCases) {
    $script:Response.mounted_images_remaining = $null
    $paths = Read-MountInventory $case.text
    Assert-Test ($paths -is [object[]]) ($case.name + ': return must be an object[] including zero and one elements.')
    Assert-Test ($paths.Count -eq $case.paths.Count) ($case.name + ': returned count.')
    Assert-Test ($script:Response.mounted_images_remaining -is [int] -and $script:Response.mounted_images_remaining -eq $case.paths.Count) ($case.name + ': response count type/value.')
    for ($i = 0; $i -lt $paths.Count; $i++) {
        Assert-Test ($paths[$i] -is [string] -and $paths[$i] -ceq $case.paths[$i]) ($case.name + ': exact string path.')
    }
    $caseCount++
}
$badCases = @(
    '', 'The operation completed successfully.', 'Mount Dir :', "Mount Dir :   `r`nStatus : Ok", 'Mount Dir C:\missing-colon',
    "No mounted images found.`nMount Dir : C:\contradiction", "No mounted images found.`nMount Dir :", 'Mount Dir : not-an-absolute-path',
    "Mount Dir : C:\same`nMount Dir : c:\SAME", "Mount Dir :`nMount Dir : C:\second"
)
foreach ($text in $badCases) {
    $script:Response.mounted_images_remaining = $null
    $failed = $false
    try { $null = Read-MountInventory $text } catch { $failed = $true }
    Assert-Test $failed 'Malformed/unrecognized inventory must fail closed.'
    Assert-Test ($null -eq $script:Response.mounted_images_remaining) 'Rejected input must not claim a clean mount count.'
    $caseCount++
}
# AST audit ignores C# here-string text and catches automatic-variable assignments
# or foreach variables in executable PowerShell, not deliberate $null discards.
$automaticNames = @('matches', 'args', 'input', 'error', 'host', 'pid', 'this', '_', 'psitem', 'foreach', 'switch', 'lastexitcode',
    'psboundparameters', 'pscmdlet', 'psscriptroot', 'pscommandpath', 'executioncontext', 'myinvocation', 'stacktrace')
$assignments = @($runnerAst.FindAll({ param($node)
    $node -is [System.Management.Automation.Language.AssignmentStatementAst] -or
    $node -is [System.Management.Automation.Language.ForEachStatementAst]
}, $true))
foreach ($assignment in $assignments) {
    $variable = if ($assignment -is [System.Management.Automation.Language.ForEachStatementAst]) { $assignment.Variable } else { $assignment.Left }
    if ($variable -is [System.Management.Automation.Language.VariableExpressionAst]) {
        $name = ($variable.VariablePath.UserPath -split ':')[-1].ToLowerInvariant()
        Assert-Test ($automaticNames -notcontains $name) ('Automatic-variable collision: ' + $name)
    }
}
$caseCount++
Write-Output ('PASS {0} executable mount-parser/audit cases; PowerShell {1}; platform {2}; NO servicing/runner-body execution.' -f $caseCount, $PSVersionTable.PSVersion, [Environment]::OSVersion.Platform)
