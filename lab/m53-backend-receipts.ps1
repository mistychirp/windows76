# Read-only PS2-compatible machine/target receipts; writes only a fresh receipt directory.
param(
    [Parameter(Mandatory=$true)][ValidateSet('before','after-install','disabled','layered','deactivated','regression','uninstalled')][string]$Stage,
    [string]$Output = 'C:\W76-M53-VxKex-01',
    [string]$KexDir = 'C:\Program Files\VxKex'
)
$ErrorActionPreference = 'Stop'
function Hash-File([string]$Path) {
    $sha = [Security.Cryptography.SHA256]::Create()
    $stream = [IO.File]::OpenRead($Path)
    try { return ([BitConverter]::ToString($sha.ComputeHash($stream))).Replace('-','').ToLowerInvariant() }
    finally { $stream.Close(); $sha.Clear() }
}
function Capture-Native([string]$Name,[string]$Program,[string[]]$Arguments) {
    # Native nonzero is retained, not hidden or interpreted as successful absence.
    $ErrorActionPreference = 'Continue'
    & $Program @Arguments 2>&1 | Out-File (Join-Path $dest ($Name+'.txt'))
    $code = $LASTEXITCODE
    [IO.File]::WriteAllText((Join-Path $dest ($Name+'.exit.txt')),([string]$code)+"`r`n")
}
try {
    $dest = Join-Path $Output $Stage
    if (Test-Path -LiteralPath $dest) { throw 'Receipt stage exists; preserve it' }
    foreach ($path in @($Output,$KexDir)) {
        if (Test-Path -LiteralPath $path) {
            if ((Get-Item -LiteralPath $path -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Reparse root rejected' }
        }
    }
    New-Item -ItemType Directory -Path $dest | Out-Null
    Get-WmiObject Win32_OperatingSystem | Select-Object Caption,Version,BuildNumber,OSArchitecture,LastBootUpTime | Out-File (Join-Path $dest 'os.txt')
    Capture-Native 'systeminfo' 'systeminfo.exe' @()
    Capture-Native 'task' 'schtasks.exe' @('/Query','/TN','VxKex Configuration Elevation Task','/XML')
    Capture-Native 'task-status' 'schtasks.exe' @('/Query','/TN','VxKex Configuration Elevation Task','/V','/FO','LIST')
    $keys = @(
        'HKLM\Software\VXsoft\VxKex','HKCU\Software\VXsoft\VxKex',
        'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options',
        'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\VxKex',
        'HKCR\.vxl','HKCR\vxlfile',
        'HKCR\exefile\shellex\PropertySheetHandlers',
        'HKCR\lnkfile\shellex\PropertySheetHandlers',
        'HKCR\Msi.Package\shellex\PropertySheetHandlers'
    )
    $index = 0
    foreach ($key in $keys) {
        foreach ($view in @('64','32')) {
            Capture-Native ('registry-'+$index+'-'+$view) 'reg.exe' @('query',$key,'/s',('/reg:'+$view))
        }
        $index++
    }
    $rows = New-Object 'Collections.Generic.List[string]'
    foreach ($path in @((Join-Path $env:windir 'System32\KexDll.dll'),(Join-Path $env:windir 'SysWOW64\KexDll.dll'))) {
        if (Test-Path -LiteralPath $path) {
            $item = Get-Item -LiteralPath $path -Force
            if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Linked system input rejected' }
            $rows.Add((Hash-File $path)+'  '+$path)
        } else { $rows.Add('ABSENT  '+$path) }
    }
    if (Test-Path -LiteralPath $KexDir) {
        # Enumerate one directory at a time; never descend through reparse points.
        $pending = New-Object 'Collections.Generic.Queue[string]'
        $pending.Enqueue($KexDir)
        while ($pending.Count -gt 0) {
            $dir = $pending.Dequeue()
            foreach ($item in Get-ChildItem -LiteralPath $dir -Force) {
                if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Linked install entry rejected' }
                if ($item.PSIsContainer) { $pending.Enqueue($item.FullName) }
                else { $rows.Add((Hash-File $item.FullName)+'  '+$item.FullName) }
            }
        }
    } else { $rows.Add('ABSENT  '+$KexDir) }
    $rows | Out-File (Join-Path $dest 'installed-files-sha256.txt')
    $processes = @('firefox','plugin-container','explorer','msiexec','python','notepad++','KexCfg')
    foreach ($process in Get-Process) {
        if ($processes -contains $process.ProcessName) {
            $name = 'modules-'+$process.ProcessName+'-'+$process.Id+'.txt'
            try {
                $process.Modules | ForEach-Object { $_.FileName } | Out-File (Join-Path $dest $name)
            } catch { ('BLOCKED: '+$_.Exception.Message) | Out-File (Join-Path $dest $name) }
        }
    }
    'COLLECTED: native query errors require review; this is not install/activation PASS' | Out-File (Join-Path $dest 'collection.txt')
    Write-Output ('TEXT RECEIPTS: '+$dest+'; review private paths/configuration before sharing')
    exit 0
} catch { [Console]::Error.WriteLine('RESULT FAIL: '+$_.Exception.Message); exit 1 }
