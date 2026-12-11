#requires -Version 5.1
<# Windows-only executable regression. Compiles ONLY the owned capture here-string
and a synthetic parent/child fixture. Never invokes runner body, DISM or WIMs.
Creates fresh local TEMP files; kills only fixture child PIDs after identity check.
#>
[CmdletBinding()]
param([string] $RunnerPath = (Join-Path $PSScriptRoot 'run-image-worker.ps1'))
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
if ([Environment]::OSVersion.Platform -ne [PlatformID]::Win32NT) { throw 'Windows process/job runtime required.' }
$tokens = $null; $errors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($RunnerPath, [ref]$tokens, [ref]$errors)
if ($null -ne $errors -and $errors.Count -gt 0) { throw 'Runner parse failed.' }
$assignments = @($ast.FindAll({ param($n)
    $n -is [System.Management.Automation.Language.AssignmentStatementAst] -and
    $n.Left.Extent.Text -ceq '$script:ProcessHelper'
}, $true))
if ($assignments.Count -ne 1) { throw 'Expected exact owned helper assignment.' }
$constants = @($assignments[0].Right.FindAll({ param($n)
    $n -is [System.Management.Automation.Language.StringConstantExpressionAst]
}, $true))
if ($constants.Count -ne 1) { throw 'Expected one constant helper here-string.' }
$helper = $constants[0].Value
if ($helper -isnot [string]) { throw 'Expected constant C# helper string.' }
Add-Type -TypeDefinition $helper -Language CSharp
$root = Join-Path ([IO.Path]::GetTempPath()) ('W76Lifetime-' + [Guid]::NewGuid().ToString('N'))
$null = New-Item -ItemType Directory -Path $root
$fixture = Join-Path $root 'LifetimeFixture.exe'
$fixtureSource = @'
using System;
using System.Diagnostics;
using System.IO;
using System.Threading;
public static class LifetimeFixture {
    public static int Main(string[] args) {
        if (args[0] == "child") {
            // Bounded child lifetime even if the test harness itself is interrupted.
            File.WriteAllText(args[1], Process.GetCurrentProcess().Id.ToString());
            Thread.Sleep(60000);
            return 0;
        }
        if (args[0] == "probe") { Console.WriteLine("probe"); return 0; }
        var start = new ProcessStartInfo(Process.GetCurrentProcess().MainModule.FileName,
            "child \"" + args[1] + "\"");
        start.UseShellExecute = false;
        start.CreateNoWindow = true;
        // Child has independent pipes, not handles retaining the outer capture.
        start.RedirectStandardInput = true;
        start.RedirectStandardOutput = true;
        start.RedirectStandardError = true;
        var child = Process.Start(start);
        var watch = Stopwatch.StartNew();
        while (!File.Exists(args[1]) && watch.ElapsedMilliseconds < 10000) { Thread.Sleep(10); }
        if (!File.Exists(args[1])) { return 99; }
        if (args[0] == "timeout") { Thread.Sleep(60000); }
        if (args[0] == "overflow") { Console.Write(new string('X', 65536)); }
        return args[0] == "nonzero" ? 7 : 0;
    }
}
'@
Add-Type -TypeDefinition $fixtureSource -Language CSharp -OutputAssembly $fixture -OutputType ConsoleApplication
function Assert-Lifetime([bool] $Condition, [string] $Message) {
    if (-not $Condition) { throw ('TEST FAIL: ' + $Message + '; evidence: ' + $root) }
}
function Get-FixtureChild([string] $PidFile) {
    if (-not (Test-Path -LiteralPath $PidFile)) { return $null }
    $childId = [int][IO.File]::ReadAllText($PidFile)
    $process = Get-Process -Id $childId -ErrorAction SilentlyContinue
    if ($null -eq $process) { return $null }
    if ($process.Path -ine $fixture) { throw 'PID identity changed; refusing fixture cleanup.' }
    return $process
}
$caseCount = 0
try {
    foreach ($mode in @('success', 'nonzero', 'timeout', 'overflow', 'no-preserve')) {
        $caseRoot = Join-Path $root $mode
        $evidence = Join-Path $caseRoot 'evidence'
        $null = New-Item -ItemType Directory -Path $caseRoot
        $null = New-Item -ItemType Directory -Path $evidence
        $null = New-Item -ItemType Directory -Path (Join-Path $caseRoot 'scratch')
        $pidFile = Join-Path $caseRoot 'child.pid'
        $deadline = if ($mode -eq 'timeout') { 15000 } else { 30000 }
        $streamLimit = if ($mode -eq 'overflow') { 1024 } else { 1048576 }
        $arguments = $mode + ' "' + $pidFile + '"'
        $result = [Windows76.ScratchWorkerV2.Capture]::Run($fixture, $arguments, $evidence,
            (Join-Path $evidence 'stdout.bin'), (Join-Path $evidence 'stderr.bin'),
            $deadline, $streamLimit, 8388608, ($mode -ne 'no-preserve'))
        if ($mode -eq 'success') {
            Assert-Lifetime ($result.ExitCode -eq 0 -and $result.SuccessfulDescendantsPreserved -and
                -not $result.CaptureIncomplete -and -not $result.TimedOut -and -not $result.OutputLimitExceeded) 'Complete zero exit must preserve helpers.'
            $child = Get-FixtureChild $pidFile
            Assert-Lifetime ($null -ne $child) 'Child must outlive successful captured parent.'
            # A second command/job closure must not kill the earlier helper.
            $probe = [Windows76.ScratchWorkerV2.Capture]::Run($fixture, 'probe', $evidence,
                (Join-Path $evidence 'probe.stdout.bin'), (Join-Path $evidence 'probe.stderr.bin'),
                30000, 1048576, 8388608, $true)
            Assert-Lifetime ($probe.ExitCode -eq 0 -and $null -ne (Get-FixtureChild $pidFile)) 'Helper must survive a subsequent successful command.'
        } else {
            Assert-Lifetime (-not $result.SuccessfulDescendantsPreserved) 'Failure/opt-out must not release helpers.'
            if ($mode -eq 'nonzero') { Assert-Lifetime ($result.ExitCode -eq 7) 'Nonzero exit must be preserved.' }
            if ($mode -eq 'timeout') { Assert-Lifetime $result.TimedOut 'Timeout must be explicit.' }
            if ($mode -eq 'overflow') { Assert-Lifetime $result.OutputLimitExceeded 'Output bound must be explicit.' }
            if ($mode -eq 'no-preserve') { Assert-Lifetime ($result.ExitCode -eq 0) 'Opt-out retains native exit0.' }
            # Wait only for this fixture PID; never enumerate/kill service processes.
            $child = Get-FixtureChild $pidFile
            if ($null -ne $child) { $null = $child.WaitForExit(5000) }
            Assert-Lifetime ($null -eq (Get-FixtureChild $pidFile)) 'Owned failure-job child must terminate.'
        }
        $caseCount++
    }
    Write-Output ('PASS {0} executable process-lifetime cases; Windows PowerShell/runtime {1}; NO DISM/WIM execution. Evidence: {2}' -f $caseCount, $PSVersionTable.PSVersion, $root)
} finally {
    foreach ($pidFile in [IO.Directory]::EnumerateFiles($root, 'child.pid', [IO.SearchOption]::AllDirectories)) {
        $child = Get-FixtureChild $pidFile
        if ($null -ne $child) { $child.Kill(); $null = $child.WaitForExit(5000) }
    }
    # Retain all test files, child IDs, executable and captures for review.
}
