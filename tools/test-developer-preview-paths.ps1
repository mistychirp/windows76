# Host-only focused tests: do not execute installer or inventory a drive.
param([string]$Installer)
$ErrorActionPreference = 'Stop'
$source = [IO.File]::ReadAllText($Installer)
if ($source.Contains('.Dispose(') -or -not $source.Contains('$sha.Clear()') -or -not $source.Contains('$stream.Close()')) {
    throw 'CLR2 cleanup regression'
}
# Load only the trusted source helper, not installer top-level code.
$match = [regex]::Match($source, '(?ms)^function RelativePath\([^\r\n]+\) \{\r?\n.*?^\}')
if (-not $match.Success) { throw 'RelativePath helper missing' }
. ([scriptblock]::Create($match.Value))
$cases = @(
    @('D:\', 'D:\SHA256SUMS', 'SHA256SUMS'),
    @('D:\', 'D:\Apps\Editor\notepad++.exe', 'Apps/Editor/notepad++.exe'),
    @('D:\kit', 'D:\kit\SHA256SUMS', 'SHA256SUMS'),
    @('D:\kit\', 'd:\KIT\Apps\python.exe', 'Apps/python.exe'),
    @('\\server\share\', '\\server\share\Apps\python.exe', 'Apps/python.exe'),
    @('/', '/Apps/python.exe', 'Apps/python.exe')
)
foreach ($case in $cases) {
    if ((RelativePath $case[0] $case[1]) -cne $case[2]) { throw ('RelativePath mismatch: '+$case[0]) }
}
$rejected = $false
try { RelativePath 'D:\kit' 'D:\kit-other\python.exe' | Out-Null } catch { $rejected = $true }
if (-not $rejected) { throw 'Sibling path accepted' }
Write-Output 'PASS: CLR2 cleanup source guard; 6 root/subdirectory/UNC cases; sibling rejection'
Write-Output 'Host string-helper tests only; Windows7 CLR2 and actual optical-drive execution NOT RUN'
