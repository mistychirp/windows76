#requires -Version 5.1
<#
M6.2-B fixed native scratch servicing runner. Preparation does NOT authorize use.
Requires a separately reviewed invocation with -ExecuteScratchServicing. Never
boots, finalizes, repairs, globally cleans mounts, or deletes a failed workspace.
Evidence is WorkspaceRoot\evidence; ZIP ONLY that directory after review.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string] $MediaRoot,
    [Parameter(Mandatory = $true)][string] $WorkspaceRoot,
    [Parameter(Mandatory = $true)][string] $ExpectedManifestSha256,
    [switch] $ExecuteScratchServicing
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$script:Utf8 = New-Object System.Text.UTF8Encoding($false, $true)
$script:EnvironmentPin = '5af01345503dd149bbc5e91eeb65178b495b7279461bb9c50ecf1ae909da472a'
$script:NativeDismPath = 'C:\Windows\system32\dism.exe'
$script:NativeDismPin = '6a2bc5111b7ea9c4c6fdca0db462187b8b9b1ef009bd2d28a2a0124e3d31b95d'
# Exact compact canonical bytes emitted by image-worker-request.py prepare with
# accepted lock a3714b60... and EnvironmentPin. JSON is NOT an execution language.
$script:MetadataPins = [ordered]@{
    'request.json' = 'de1f6e7388d2e5db1aa0e0accdebc1f602a4472ddf6716eb87480749fded79ef'
    'operations.json' = '81cc45eca1c559742bed954287c5c88433f86845b3d3f04f7951bd60ed7a5080'
    'response-template.json' = 'dc1ac0b20c53a5ed00a943b7a5de2555272c2fb18df96dc8894a7fd54ee8ecb7'
    'environment.json' = $script:EnvironmentPin
}
$script:MaxEntries = 4096
$script:MaxDepth = 12
$script:Current = $null
$script:Response = $null
$script:ArtifactMap = @{}
$script:Owned = $false
$script:Evidence = $null
$script:Workspace = $null
$script:HelperReady = $false
$script:Mutex = $null
$script:MutexHeld = $false
$script:MinFreeBytes = [long]34359738368

function Require([bool] $Condition, [string] $Message) {
    if (-not $Condition) { throw $Message }
}
function Get-LocalPath([string] $Path) {
    Require ($Path -cmatch '^[A-Za-z]:\\' -and $Path.Substring(2) -notmatch '[:"*?\x00-\x1f]' -and
        $Path -notmatch '(?:^|\\)\.\.?($|\\)') 'Only unambiguous absolute local paths are supported.'
    $full = [IO.Path]::GetFullPath($Path)
    Require ($full.Length -le 180) 'Path exceeds supported length.'
    foreach ($part in $full.Substring(3).Split('\')) {
        Require ($part -notmatch '[. ]$') 'Trailing-dot/space path alias rejected.'
    }
    if ($full.Length -eq 3) { return $full }
    return $full.TrimEnd('\')
}
function Assert-NoReparse([string] $Path, [switch] $PlainStorage) {
    $current = $Path
    while ($current) {
        try {
            $attributes = [IO.File]::GetAttributes($current)
            Require (($attributes -band [IO.FileAttributes]::ReparsePoint) -eq 0) 'Reparse path rejected.'
            if ($PlainStorage) {
                Require (($attributes -band ([IO.FileAttributes]::Compressed -bor [IO.FileAttributes]::Encrypted)) -eq 0) 'Compressed/encrypted scratch rejected.'
            }
        } catch [IO.FileNotFoundException] {
        } catch [IO.DirectoryNotFoundException] {
        }
        $parent = [IO.Directory]::GetParent($current)
        if ($null -eq $parent) { break }
        $current = $parent.FullName
    }
}
function Get-Sha256([string] $Path) {
    Assert-NoReparse $Path
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function Read-Json([string] $Path) {
    Require ((Get-Item -LiteralPath $Path).Length -le 4194304) 'Metadata exceeds 4 MiB.'
    return ConvertFrom-Json -InputObject ([IO.File]::ReadAllText($Path, $script:Utf8))
}
function Assert-Keys($Object, [string[]] $Expected) {
    $actual = @($Object.PSObject.Properties.Name | Sort-Object -CaseSensitive)
    $wanted = @($Expected | Sort-Object -CaseSensitive)
    Require (($actual -join "`n") -ceq ($wanted -join "`n")) 'Unexpected metadata keys.'
}
function Get-MediaPath([string] $Relative) {
    Require ($Relative -cmatch '^[A-Za-z0-9_. -]+(?:/[A-Za-z0-9_. -]+)*$') 'Invalid relative media path.'
    foreach ($part in $Relative.Split('/')) {
        Require ($part -notin @('.', '..') -and $part -notmatch '[. ]$' -and
            $part -notmatch '^(?i:CON|PRN|AUX|NUL|COM[0-9]|LPT[0-9])(?:\.|$)') 'Aliased relative media path.'
    }
    $path = Get-LocalPath (Join-Path $script:Media ($Relative.Replace('/', '\')))
    Require ($path.StartsWith($script:Media, [StringComparison]::OrdinalIgnoreCase)) 'Media path escaped root.'
    Assert-NoReparse $path
    return $path
}
function Get-TreeFiles([string] $Root, [string] $Pattern = '*') {
    $queue = New-Object 'System.Collections.Generic.Queue[object]'
    $paths = New-Object 'System.Collections.Generic.List[string]'
    $queue.Enqueue(@($Root, 0))
    $count = 0
    while ($queue.Count -gt 0) {
        $entry = $queue.Dequeue()
        foreach ($path in [IO.Directory]::EnumerateFileSystemEntries([string]$entry[0])) {
            $count++
            Require ($count -le $script:MaxEntries) 'Inventory entry limit exceeded.'
            $attributes = [IO.File]::GetAttributes($path)
            Require (($attributes -band [IO.FileAttributes]::ReparsePoint) -eq 0) 'Reparse inventory entry.'
            if (($attributes -band [IO.FileAttributes]::Directory) -ne 0) {
                Require ([int]$entry[1] -lt $script:MaxDepth) 'Inventory depth limit exceeded.'
                $queue.Enqueue(@($path, ([int]$entry[1] + 1)))
            } elseif ([IO.Path]::GetFileName($path) -like $Pattern) { $paths.Add($path) }
        }
    }
    return @($paths.ToArray() | Sort-Object -CaseSensitive)
}
function Assert-Manifest {
    Require ($ExpectedManifestSha256 -cmatch '^[0-9a-f]{64}$') 'An independently supplied manifest SHA256 is mandatory.'
    $manifestPath = Get-MediaPath 'input-manifest.json'
    Require ((Get-Sha256 $manifestPath) -ceq $ExpectedManifestSha256) 'Input manifest pin mismatch.'
    $manifest = Read-Json $manifestPath
    Assert-Keys $manifest @('schema', 'files')
    Require ($manifest.schema -ceq 'w76-scratch-inputs/1' -and $manifest.files -is [Array] -and
        $manifest.files.Count -ge 12 -and $manifest.files.Count -le 512) 'Invalid input manifest schema/count.'
    $seen = @{}
    $total = [long]0
    foreach ($file in $manifest.files) {
        Assert-Keys $file @('path', 'bytes', 'sha256')
        Require ($file.path -is [string] -and $file.sha256 -cmatch '^[0-9a-f]{64}$' -and
            ($file.bytes -is [int] -or $file.bytes -is [long]) -and $file.bytes -ge 0 -and $file.bytes -le 8589934592) 'Invalid input file pin.'
        Require (-not $seen.ContainsKey($file.path) -and $file.path -ine 'input-manifest.json') 'Duplicate/self-referencing manifest member.'
        $path = Get-MediaPath $file.path
        Require ([IO.File]::Exists($path) -and (Get-Item -LiteralPath $path).Length -eq $file.bytes -and
            (Get-Sha256 $path) -ceq $file.sha256) 'Input member bytes/hash mismatch.'
        $seen[$file.path] = $file
        $total += $file.bytes
        Require ($total -le 12884901888) 'Input manifest exceeds 12 GiB.'
    }
    $actual = @(Get-TreeFiles $script:Media)
    Require ($actual.Count -eq ($seen.Count + 1)) 'Unmanifested/missing media member.'
    foreach ($path in $actual) {
        $relative = $path.Substring($script:Media.Length).TrimStart('\').Replace('\', '/')
        Require ($relative -ceq 'input-manifest.json' -or $seen.ContainsKey($relative)) 'Unexpected media member.'
    }
    foreach ($name in $script:MetadataPins.Keys) {
        Require ($seen.ContainsKey($name) -and $seen[$name].sha256 -ceq $script:MetadataPins[$name]) 'Fixed contract/environment drift.'
    }
    $script:Request = Read-Json (Get-MediaPath 'request.json')
    $script:Environment = Read-Json (Get-MediaPath 'environment.json')
    $script:Response = Read-Json (Get-MediaPath 'response-template.json')
    Require ($script:Request.worker_environment_sha256 -ceq $script:EnvironmentPin -and
        $script:Request.execution_authorized -eq $false) 'Request pin/authorization drift.'
    $required = @('inputs/install.wim') + @($script:Request.packages | ForEach-Object { 'inputs/' + $_.kb + '.msu' })
    $inputNames = @($seen.Keys | Where-Object { $_ -imatch '^inputs/' })
    Require ($inputNames.Count -eq 8) 'Exactly the fixed WIM and seven MSUs are required.'
    foreach ($name in $required) { Require ($seen.ContainsKey($name)) 'Missing fixed input.' }
    Require ($seen['inputs/install.wim'].bytes -eq $script:Request.source.bytes -and
        $seen['inputs/install.wim'].sha256 -ceq $script:Request.source.sha256) 'Source WIM pin drift.'
    foreach ($pkg in $script:Request.packages) {
        Require ($seen['inputs/' + $pkg.kb + '.msu'].sha256 -ceq $pkg.msu_sha256) 'Fixed MSU pin drift.'
    }
}
function Write-NewJson([string] $Relative, $Object) {
    $path = Join-Path $script:Evidence $Relative
    Assert-NoReparse $path -PlainStorage
    $bytes = $script:Utf8.GetBytes((ConvertTo-Json -InputObject $Object -Depth 30) + "`n")
    $stream = [IO.File]::Open($path, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write, [IO.FileShare]::None)
    try { $stream.Write($bytes, 0, $bytes.Length) } finally { $stream.Dispose() }
}
function Add-Artifact([string] $Relative) {
    if ($script:ArtifactMap.ContainsKey($Relative)) { return $script:ArtifactMap[$Relative] }
    $path = Join-Path $script:Evidence $Relative
    Assert-NoReparse $path -PlainStorage
    Require ([IO.File]::Exists($path)) 'Evidence artifact missing.'
    if ($script:HelperReady) { Assert-OwnedFile $path }
    $file = Get-Item -LiteralPath $path
    Require ($file.Length -le 134217728 -and $script:Response.artifacts.Count -lt 1000) 'Evidence size/count limit.'
    $id = 'a' + $script:Response.artifacts.Count.ToString('D4')
    $script:Response.artifacts += [pscustomobject]@{ id = $id; path = $Relative; bytes = [long]$file.Length; sha256 = (Get-Sha256 $path) }
    $script:ArtifactMap[$Relative] = $id
    return $id
}
function Begin-Operation([string] $Id) {
    $rows = @($script:Response.operations | Where-Object { $_.id -ceq $Id })
    Require ($rows.Count -eq 1 -and $rows[0].status -ceq 'NOT RUN') 'Operation was unknown or already run.'
    $script:Current = $rows[0]
}
function Note-Operation($Object) {
    $relative = 'logs/' + $script:Current.id + '.note.json'
    Write-NewJson $relative $Object
    $script:Current.log_refs += (Add-Artifact $relative)
}
function Finish-Operation([int] $Code = 0) {
    $script:Current.exit_code = $Code
    $script:Current.status = if ($Code -eq 0) { 'PASS' } elseif ($Code -eq 3010) { 'BLOCKED' } else { 'FAIL' }
}
function Block-Operation([string] $Reason, [switch] $Pending) {
    $script:Current.status = 'BLOCKED'
    if ($null -eq $script:Current.exit_code) { $script:Current.exit_code = -1 }
    $script:Response.outcome = 'BLOCKED'
    if ($Pending) { $script:Response.finalization = 'REQUIRED' }
    throw $Reason
}
function Get-BinaryIdentity([string] $Path) {
    Assert-NoReparse $Path
    $file = Get-Item -LiteralPath $Path
    $hash = Get-Sha256 $Path
    $signature = Get-AuthenticodeSignature -LiteralPath $Path
    Require ($signature.Status -eq 'Valid' -and $null -ne $signature.SignerCertificate -and
        $signature.SignerCertificate.Subject -match '(^|,\s*)O=Microsoft Corporation(,|$)') 'Binary lacks valid Microsoft Authenticode.'
    Require ((Get-Sha256 $Path) -ceq $hash) 'Binary changed during signature verification.'
    return [pscustomobject]@{ path = $Path; sha256 = $hash; length = [long]$file.Length;
        fileVersion = $file.VersionInfo.FileVersion; signatureStatus = 'Valid';
        signerThumbprint = $signature.SignerCertificate.Thumbprint; signerSubject = $signature.SignerCertificate.Subject }
}
function Assert-PinnedBinary($Binary, [switch] $CheckSignature) {
    Assert-NoReparse $Binary.path
    Require ($Binary.present -and $Binary.executionEligible -and (Get-Item -LiteralPath $Binary.path).Length -eq $Binary.length -and
        (Get-Sha256 $Binary.path) -ceq $Binary.sha256) 'Pinned executable/dependency bytes changed.'
    if ($CheckSignature) {
        $actual = Get-BinaryIdentity $Binary.path
        Require ($actual.fileVersion -ceq $Binary.fileVersion -and $actual.signerThumbprint -ceq $Binary.signature.thumbprint) 'Pinned binary version/signer changed.'
    }
}
function Assert-ToolSet([switch] $CheckSignature) {
    foreach ($name in @('nativeDism', 'adkDism', 'oscdimg')) {
        $tool = $script:Environment.tools.$name
        Require ($tool.inventoryStatus -ceq 'PASS') 'Pinned tool inventory incomplete.'
        foreach ($binary in @($tool) + @($tool.dependencies)) { Assert-PinnedBinary $binary -CheckSignature:$CheckSignature }
        $root = [IO.Path]::GetDirectoryName($tool.path)
        $dependencyPaths = @($tool.dependencies | ForEach-Object { $_.path })
        $expected = $dependencyPaths + @($tool.path)
        if ($name -eq 'nativeDism') {
            $root = Join-Path ([Environment]::SystemDirectory) 'Dism'
            $expected = @($dependencyPaths | Where-Object { $_.StartsWith($root + '\', [StringComparison]::OrdinalIgnoreCase) })
        }
        $actual = @(Get-TreeFiles $root | Where-Object { [IO.Path]::GetExtension($_) -match '^\.(dll|exe)$' })
        Require ((($actual | Sort-Object) -join "`n") -ieq (($expected | Sort-Object) -join "`n")) 'Tool dependency inventory additions/removals.'
    }
}
function Quote-Argument([string] $Value) {
    Require ($Value -notmatch '["\x00-\x1f]') 'Unsafe native argument.'
    # Windows argv quoting: no embedded quotes; double terminal backslashes.
    return '"' + ($Value -replace '(\\+)$', '$1$1') + '"'
}

# Collector's suspended CreateProcess/job/handle-list capture helper, reused with
# a separate namespace and TEMP outside evidence; bounds scan evidence, NOT mounts.
$script:ProcessHelper = @'
using System;
using System.Collections;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using System.Threading.Tasks;
using Microsoft.Win32.SafeHandles;
namespace Windows76.ScratchWorkerV2 {
    public sealed class CaptureResult {
        public int? ExitCode;
        public bool TimedOut;
        public bool OutputLimitExceeded;
        public bool CaptureIncomplete;
        public bool SuccessfulDescendantsPreserved;
    }
    public static class Capture {
        [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)]
        static extern IntPtr CreateJobObject(IntPtr attributes, string name);
        [DllImport("kernel32.dll", SetLastError=true)]
        static extern bool SetInformationJobObject(IntPtr job, int infoClass, IntPtr info, uint size);
        [DllImport("kernel32.dll", SetLastError=true)]
        static extern bool AssignProcessToJobObject(IntPtr job, IntPtr process);
        [DllImport("kernel32.dll")]
        static extern bool CloseHandle(IntPtr handle);
        [DllImport("kernel32.dll", SetLastError=true)]
        static extern bool CreatePipe(out IntPtr read, out IntPtr write, ref SecurityAttributes attributes, uint size);
        [DllImport("kernel32.dll", SetLastError=true)]
        static extern bool SetHandleInformation(IntPtr handle, uint mask, uint flags);
        [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)]
        static extern IntPtr CreateFile(string name, uint access, uint share, ref SecurityAttributes attributes,
            uint disposition, uint flags, IntPtr template);
        [DllImport("kernel32.dll", SetLastError=true)]
        static extern bool InitializeProcThreadAttributeList(IntPtr list, int count, int flags, ref IntPtr size);
        [DllImport("kernel32.dll", SetLastError=true)]
        static extern bool UpdateProcThreadAttribute(IntPtr list, uint flags, IntPtr attribute,
            IntPtr value, IntPtr size, IntPtr previous, IntPtr returned);
        [DllImport("kernel32.dll")]
        static extern void DeleteProcThreadAttributeList(IntPtr list);
        [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)]
        static extern bool CreateProcess(string executable, StringBuilder commandLine, IntPtr processAttributes,
            IntPtr threadAttributes, bool inheritHandles, uint flags, IntPtr environment, string directory,
            ref StartupInfoEx startup, out ProcessInformation process);
        [DllImport("kernel32.dll", SetLastError=true)]
        static extern uint ResumeThread(IntPtr thread);
        [DllImport("kernel32.dll", SetLastError=true)]
        static extern uint WaitForSingleObject(IntPtr handle, uint milliseconds);
        [DllImport("kernel32.dll", SetLastError=true)]
        static extern bool GetExitCodeProcess(IntPtr process, out uint code);
        [DllImport("kernel32.dll", SetLastError=true)]
        static extern bool TerminateProcess(IntPtr process, uint code);
        [StructLayout(LayoutKind.Sequential)]
        struct BasicLimits {
            public long ProcessTime, JobTime;
            public uint Flags;
            public UIntPtr MinWorkingSet, MaxWorkingSet;
            public uint ActiveProcesses;
            public UIntPtr Affinity;
            public uint Priority, Scheduling;
        }
        [StructLayout(LayoutKind.Sequential)]
        struct IoCounters { public ulong A, B, C, D, E, F; }
        [StructLayout(LayoutKind.Sequential)]
        struct ExtendedLimits {
            public BasicLimits Basic;
            public IoCounters Io;
            public UIntPtr ProcessMemory, JobMemory, PeakProcessMemory, PeakJobMemory;
        }
        [StructLayout(LayoutKind.Sequential)]
        struct SecurityAttributes { public int Size; public IntPtr Descriptor; public int Inherit; }
        [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Unicode)]
        struct StartupInfo {
            public int Size;
            public string Reserved, Desktop, Title;
            public uint X, Y, XSize, YSize, XChars, YChars, Fill, Flags;
            public short ShowWindow, ReservedSize;
            public IntPtr ReservedBytes, Input, Output, Error;
        }
        [StructLayout(LayoutKind.Sequential)]
        struct StartupInfoEx { public StartupInfo Startup; public IntPtr Attributes; }
        [StructLayout(LayoutKind.Sequential)]
        struct ProcessInformation { public IntPtr Process, Thread; public uint Id, ThreadId; }
        sealed class Pump {
            public int LimitExceeded;
            public void Copy(Stream source, FileStream destination, long maximum) {
                byte[] buffer = new byte[8192];
                long written = 0;
                int count;
                while ((count = source.Read(buffer, 0, buffer.Length)) != 0) {
                    int keep = (int)Math.Min((long)count, maximum - written);
                    if (keep > 0) { destination.Write(buffer, 0, keep); written += keep; }
                    if (keep < count) { Interlocked.Exchange(ref LimitExceeded, 1); break; }
                }
                destination.Flush();
            }
        }
        // Includes directories in entry budget, never follows reparse points,
        // and yields to command deadline checks during each bounded walk.
        static bool TreeOverLimit(string root, long maximum, Stopwatch watch, int timeoutMs) {
            long total = 0;
            int count = 0;
            var queue = new Queue<KeyValuePair<string, int>>();
            queue.Enqueue(new KeyValuePair<string, int>(root, 0));
            while (queue.Count > 0) {
                var entry = queue.Dequeue();
                foreach (string path in Directory.EnumerateFileSystemEntries(entry.Key)) {
                    if (++count > 1024 || watch.ElapsedMilliseconds >= timeoutMs) { return true; }
                    FileAttributes attributes = File.GetAttributes(path);
                    if ((attributes & FileAttributes.ReparsePoint) != 0) { return true; }
                    if ((attributes & FileAttributes.Directory) != 0) {
                        if (entry.Value >= 8) { return true; }
                        queue.Enqueue(new KeyValuePair<string, int>(path, entry.Value + 1));
                    } else {
                        total += new FileInfo(path).Length;
                        if (total > maximum) { return true; }
                    }
                }
            }
            return false;
        }
        static void Close(ref IntPtr handle) {
            if (handle != IntPtr.Zero && handle != new IntPtr(-1)) { CloseHandle(handle); }
            handle = IntPtr.Zero;
        }
        [StructLayout(LayoutKind.Sequential)]
        struct FileIdentity {
            public uint Attributes, CreationLow, CreationHigh, AccessLow, AccessHigh,
                WriteLow, WriteHigh, Volume, SizeHigh, SizeLow, Links, IndexHigh, IndexLow;
        }
        [DllImport("kernel32.dll", SetLastError=true)]
        static extern bool GetFileInformationByHandle(IntPtr handle, out FileIdentity info);
        public static bool IsSingleLink(string path) {
            var security = new SecurityAttributes { Size = Marshal.SizeOf(typeof(SecurityAttributes)) };
            IntPtr handle = CreateFile(path, 0, 7, ref security, 3, 0, IntPtr.Zero);
            if (handle == new IntPtr(-1)) { throw new IOException("Cannot inspect owned file links."); }
            try {
                FileIdentity info;
                if (!GetFileInformationByHandle(handle, out info)) { throw new IOException("Cannot inspect owned file identity."); }
                return info.Links == 1;
            } finally { Close(ref handle); }
        }
        public static CaptureResult Run(string executable, string arguments, string directory,
            string stdout, string stderr, int timeoutMs, long streamLimit, long treeLimit,
            bool preserveSuccessfulDescendants) {
            var result = new CaptureResult();
            IntPtr job = IntPtr.Zero, outRead = IntPtr.Zero, outWrite = IntPtr.Zero;
            IntPtr errRead = IntPtr.Zero, errWrite = IntPtr.Zero, input = IntPtr.Zero;
            IntPtr list = IntPtr.Zero, handles = IntPtr.Zero, environment = IntPtr.Zero;
            bool listInitialized = false;
            var process = new ProcessInformation();
            Task outTask = null, errTask = null;
            FileStream output = null, error = null, outputPipe = null, errorPipe = null;
            var watch = Stopwatch.StartNew();
            try {
                if (TreeOverLimit(directory, treeLimit, watch, timeoutMs)) {
                    result.OutputLimitExceeded = true;
                    return result;
                }
                job = CreateJobObject(IntPtr.Zero, null);
                if (job == IntPtr.Zero) { throw new InvalidOperationException("Cannot create process job."); }
                var limits = new ExtendedLimits();
                limits.Basic.Flags = 0x2000; // JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE
                int size = Marshal.SizeOf(typeof(ExtendedLimits));
                IntPtr memory = Marshal.AllocHGlobal(size);
                try {
                    Marshal.StructureToPtr(limits, memory, false);
                    if (!SetInformationJobObject(job, 9, memory, (uint)size)) {
                        throw new InvalidOperationException("Cannot configure process job.");
                    }
                } finally { Marshal.FreeHGlobal(memory); }
                var security = new SecurityAttributes { Size = Marshal.SizeOf(typeof(SecurityAttributes)), Inherit = 1 };
                if (!CreatePipe(out outRead, out outWrite, ref security, 0) ||
                    !CreatePipe(out errRead, out errWrite, ref security, 0) ||
                    !SetHandleInformation(outRead, 1, 0) || !SetHandleInformation(errRead, 1, 0)) {
                    throw new InvalidOperationException("Cannot configure capture pipes.");
                }
                input = CreateFile("NUL", 0x80000000, 3, ref security, 3, 0, IntPtr.Zero);
                if (input == new IntPtr(-1)) { throw new InvalidOperationException("Cannot open null input."); }
                IntPtr listSize = IntPtr.Zero;
                InitializeProcThreadAttributeList(IntPtr.Zero, 1, 0, ref listSize);
                if (listSize == IntPtr.Zero) { throw new InvalidOperationException("Cannot size handle list."); }
                list = Marshal.AllocHGlobal(listSize);
                if (!InitializeProcThreadAttributeList(list, 1, 0, ref listSize)) {
                    throw new InvalidOperationException("Cannot initialize handle list.");
                }
                listInitialized = true;
                handles = Marshal.AllocHGlobal(3 * IntPtr.Size);
                Marshal.WriteIntPtr(handles, 0, input);
                Marshal.WriteIntPtr(handles, IntPtr.Size, outWrite);
                Marshal.WriteIntPtr(handles, 2 * IntPtr.Size, errWrite);
                if (!UpdateProcThreadAttribute(list, 0, new IntPtr(0x20002), handles,
                    new IntPtr(3 * IntPtr.Size), IntPtr.Zero, IntPtr.Zero)) {
                    throw new InvalidOperationException("Cannot restrict inherited handles.");
                }
                // Minimal environment: no inherited user secrets or loader injection overrides.
                string windows = Directory.GetParent(Environment.SystemDirectory).FullName;
                string scratch = Path.Combine(Directory.GetParent(directory).FullName, "scratch");
                string block = "PATH=" + Environment.SystemDirectory + "\0SystemRoot=" + windows +
                    "\0TEMP=" + scratch + "\0TMP=" + scratch + "\0windir=" + windows + "\0\0";
                environment = Marshal.StringToHGlobalUni(block);
                var startup = new StartupInfoEx();
                startup.Startup.Size = Marshal.SizeOf(typeof(StartupInfoEx));
                startup.Startup.Flags = 0x100; // STARTF_USESTDHANDLES
                startup.Startup.Input = input; startup.Startup.Output = outWrite; startup.Startup.Error = errWrite;
                startup.Attributes = list;
                output = new FileStream(stdout, FileMode.CreateNew, FileAccess.Write, FileShare.Read);
                error = new FileStream(stderr, FileMode.CreateNew, FileAccess.Write, FileShare.Read);
                // CREATE_SUSPENDED | CREATE_UNICODE_ENVIRONMENT | EXTENDED_STARTUPINFO_PRESENT | CREATE_NO_WINDOW
                if (!CreateProcess(executable, new StringBuilder("\"" + executable + "\" " + arguments),
                    IntPtr.Zero, IntPtr.Zero, true, 0x08080404, environment, directory, ref startup, out process)) {
                    throw new InvalidOperationException("Cannot create suspended process.");
                }
                // No child instruction executes until job assignment succeeds.
                if (!AssignProcessToJobObject(job, process.Process)) {
                    throw new InvalidOperationException("Cannot contain suspended process in job.");
                }
                Close(ref outWrite); Close(ref errWrite); Close(ref input);
                outputPipe = new FileStream(new SafeFileHandle(outRead, true), FileAccess.Read); outRead = IntPtr.Zero;
                errorPipe = new FileStream(new SafeFileHandle(errRead, true), FileAccess.Read); errRead = IntPtr.Zero;
                var outPump = new Pump();
                var errPump = new Pump();
                outTask = Task.Factory.StartNew(() => outPump.Copy(outputPipe, output, streamLimit));
                errTask = Task.Factory.StartNew(() => errPump.Copy(errorPipe, error, streamLimit));
                if (ResumeThread(process.Thread) == UInt32.MaxValue) { throw new InvalidOperationException("Cannot resume process."); }
                Close(ref process.Thread);
                uint wait;
                while ((wait = WaitForSingleObject(process.Process, 50)) == 258) {
                    if (watch.ElapsedMilliseconds >= timeoutMs) { result.TimedOut = true; break; }
                    if (outPump.LimitExceeded != 0 || errPump.LimitExceeded != 0 ||
                        TreeOverLimit(directory, treeLimit, watch, timeoutMs)) {
                        result.TimedOut = watch.ElapsedMilliseconds >= timeoutMs;
                        result.OutputLimitExceeded = !result.TimedOut;
                        break;
                    }
                }
                if (wait == UInt32.MaxValue) { throw new InvalidOperationException("Process wait failed."); }
                // Abort only this invocation's owned job on timeout/output failure.
                // On normal exit keep the job alive until capture is validated: DISM
                // may have created a persistent wimserv needed by later operations.
                if (result.TimedOut || result.OutputLimitExceeded) { Close(ref job); }
                if (WaitForSingleObject(process.Process, 5000) != 0) { result.CaptureIncomplete = true; }
                else {
                    uint exit;
                    if (!GetExitCodeProcess(process.Process, out exit)) { result.CaptureIncomplete = true; }
                    else { result.ExitCode = unchecked((int)exit); }
                }
                if (!Task.WaitAll(new Task[] {outTask, errTask}, 5000)) { result.CaptureIncomplete = true; }
                result.OutputLimitExceeded |= outPump.LimitExceeded != 0 || errPump.LimitExceeded != 0 ||
                    TreeOverLimit(directory, treeLimit, Stopwatch.StartNew(), 5000);
                if (preserveSuccessfulDescendants && result.ExitCode == 0 &&
                    !result.TimedOut && !result.OutputLimitExceeded && !result.CaptureIncomplete) {
                    // Only a complete zero-exit DISM invocation may hand persistent
                    // helpers to Windows' mount lifetime. No breakaway flags, process
                    // name kills, or automatic remount. Failure retains kill-on-close.
                    limits.Basic.Flags = 0;
                    memory = Marshal.AllocHGlobal(size);
                    try {
                        Marshal.StructureToPtr(limits, memory, false);
                        if (!SetInformationJobObject(job, 9, memory, (uint)size)) {
                            throw new InvalidOperationException("Cannot preserve successful DISM helper lifetime.");
                        }
                    } finally { Marshal.FreeHGlobal(memory); }
                    result.SuccessfulDescendantsPreserved = true;
                }
            } finally {
                Close(ref job);
                if (process.Process != IntPtr.Zero) {
                    if (WaitForSingleObject(process.Process, 0) != 0) { TerminateProcess(process.Process, 1); }
                    WaitForSingleObject(process.Process, 5000);
                }
                Close(ref outWrite); Close(ref errWrite); Close(ref input);
                if (outputPipe != null) { outputPipe.Dispose(); }
                if (errorPipe != null) { errorPipe.Dispose(); }
                try {
                    if (outTask != null && errTask != null) { Task.WaitAll(new Task[] {outTask, errTask}, 5000); }
                } catch { result.CaptureIncomplete = true; }
                if (output != null) { output.Dispose(); }
                if (error != null) { error.Dispose(); }
                Close(ref outRead); Close(ref errRead); Close(ref process.Thread); Close(ref process.Process);
                if (listInitialized) { DeleteProcThreadAttributeList(list); }
                if (list != IntPtr.Zero) { Marshal.FreeHGlobal(list); }
                if (handles != IntPtr.Zero) { Marshal.FreeHGlobal(handles); }
                if (environment != IntPtr.Zero) { Marshal.FreeHGlobal(environment); }
            }
            return result;
        }
    }
}
'@

function Assert-OwnedFile([string] $Path) {
    Assert-NoReparse $Path -PlainStorage
    Require ($Path.StartsWith($script:Workspace + '\', [StringComparison]::OrdinalIgnoreCase) -and
        [Windows76.ScratchWorkerV2.Capture]::IsSingleLink($Path)) 'Owned file is linked or escaped workspace.'
}
function Invoke-Native([string] $Id, [string[]] $Arguments, [switch] $Expand, [switch] $AllowFailure) {
    # Arguments are constructed in this script only. operations.json is never executed.
    if ($script:Current.id -cne $Id) { Begin-Operation $Id }
    $identity = $script:Environment.tools.nativeDism
    $executable = $script:NativeDismPath
    if ($Expand) {
        $executable = $script:ExpandIdentity.path
        Require ((Get-Sha256 $executable) -ceq $script:ExpandIdentity.sha256) 'expand.exe changed before extraction.'
    } else {
        foreach ($binary in @($identity) + @($identity.dependencies)) { Assert-PinnedBinary $binary }
        $Arguments = @('/English') + $Arguments + @(('/ScratchDir:' + $script:Scratch),
            ('/LogPath:' + (Join-Path $script:Evidence ('logs\' + $Id + '.dism.log'))))
    }
    if ($Arguments -contains '/Mount-Image' -or $Arguments -contains '/Unmount-Image' -or $Arguments -contains '/Get-MountedWimInfo') {
        $script:Response.mounted_images_remaining = $null
    }
    $stdout = 'logs/' + $Id + '.stdout.bin'
    $stderr = 'logs/' + $Id + '.stderr.bin'
    $result = [Windows76.ScratchWorkerV2.Capture]::Run($executable,
        (($Arguments | ForEach-Object { Quote-Argument $_ }) -join ' '), $script:Evidence,
        (Join-Path $script:Evidence $stdout), (Join-Path $script:Evidence $stderr),
        7200000, 16777216, 536870912, (-not [bool]$Expand))
    # Capture raw native exit BEFORE other calls; never normalize 3010 to success.
    $script:Current.exit_code = $result.ExitCode
    $complete = ($null -ne $result.ExitCode -and -not $result.TimedOut -and
        -not $result.OutputLimitExceeded -and -not $result.CaptureIncomplete)
    $script:Current.status = if (-not $complete) { 'BLOCKED' } elseif ($result.ExitCode -eq 0) { 'PASS' } elseif ($result.ExitCode -eq 3010) { 'BLOCKED' } else { 'FAIL' }
    if (-not $complete) { $script:Response.outcome = 'BLOCKED' }
    Note-Operation ([ordered]@{ executable = $executable; arguments = $Arguments; exit_code = $result.ExitCode;
        timed_out = $result.TimedOut; output_limit_exceeded = $result.OutputLimitExceeded;
        capture_incomplete = $result.CaptureIncomplete; successful_descendants_preserved = $result.SuccessfulDescendantsPreserved;
        environment_sha256 = $script:EnvironmentPin })
    foreach ($relative in @($stdout, $stderr, ('logs/' + $Id + '.dism.log'))) {
        if ([IO.File]::Exists((Join-Path $script:Evidence $relative))) {
            $script:Current.log_refs += (Add-Artifact $relative)
        }
    }
    if ($Expand) {
        Require ((Get-Sha256 $executable) -ceq $script:ExpandIdentity.sha256) 'expand.exe changed during extraction.'
    } else {
        foreach ($binary in @($identity) + @($identity.dependencies)) { Assert-PinnedBinary $binary }
    }
    $out = [IO.File]::ReadAllText((Join-Path $script:Evidence $stdout), [Text.Encoding]::Default)
    $err = [IO.File]::ReadAllText((Join-Path $script:Evidence $stderr), [Text.Encoding]::Default)
    $record = [pscustomobject]@{ text = $out; stderr = $err; exit_code = $result.ExitCode; complete = $complete }
    if (-not $AllowFailure -and $script:Current.status -cne 'PASS') {
        if ($result.ExitCode -eq 3010) { Block-Operation 'Native tool requested reboot; mount preserved.' -Pending }
        throw ('Native command failed/incomplete: ' + $Id)
    }
    return $record
}
function Assert-NoWorkerPending {
    foreach ($path in @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending',
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired')) {
        Require (-not (Test-Path -LiteralPath $path)) 'Worker reboot is pending.'
    }
    $sm = Get-ItemProperty -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager'
    $rename = $sm.PSObject.Properties['PendingFileRenameOperations']
    Require ($null -eq $rename -or @($rename.Value).Count -eq 0) 'Worker has pending file renames.'
    Require (@(Get-Process -Name dism, DismHost, wusa -ErrorAction SilentlyContinue).Count -eq 0) 'Another servicing process is active.'
}
function Assert-Worker {
    Require ($PSVersionTable.PSVersion.Major -eq 5 -and $PSVersionTable.PSVersion.Minor -eq 1 -and
        $PSVersionTable.PSEdition -ceq 'Desktop' -and [Environment]::Is64BitProcess -and
        [Environment]::Is64BitOperatingSystem -and $env:PROCESSOR_ARCHITECTURE -ceq 'AMD64') 'Elevated native AMD64 Windows PowerShell 5.1 Desktop required.'
    $principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    Require ($principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) 'Elevation required.'
    $os = Get-CimInstance -ClassName Win32_OperatingSystem
    $cv = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $pin = $script:Environment.operatingSystem
    Require ($os.Version -ceq $pin.version -and [int]$os.BuildNumber -eq $pin.build -and
        [int]$cv.UBR -eq $pin.ubr -and $cv.EditionID -ceq $pin.editionId -and
        $cv.InstallationType -ceq 'Client' -and [int]$os.ProductType -eq 1 -and
        $cv.ProductName -ceq $pin.productName -and $pin.build -ge 19041 -and $pin.build -le 19045 -and
        $PSVersionTable.PSVersion.ToString() -ceq $script:Environment.powershell.version) 'Worker OS/PowerShell differs from approved environment.'
    Require ([Environment]::SystemDirectory -ieq 'C:\Windows\system32' -and
        $script:Environment.tools.nativeDism.path -ceq $script:NativeDismPath -and
        $script:Environment.tools.nativeDism.sha256 -ceq $script:NativeDismPin) 'Only approved exact native DISM is permitted.'
    Assert-NoWorkerPending
}
function Read-MountInventory([string] $Text) {
    # -match/-notmatch write the case-insensitive automatic $Matches variable.
    # Keep MatchCollections separate; never let an empty result imply clean state.
    $mountMatches = [regex]::Matches($Text, '(?im)^[ \t]*Mount Dir(?:ectory)?[ \t]*:[ \t]*([^\r\n]+?)[ \t]*\r?$')
    $mountLabels = [regex]::Matches($Text, '(?im)^[ \t]*Mount Dir(?:ectory)?\b')
    Require ($mountLabels.Count -eq $mountMatches.Count) 'Malformed mounted-image inventory.'
    $emptyInventory = [regex]::IsMatch($Text, '(?im)^[ \t]*No mounted images found\.[ \t]*\r?$')
    if ($mountMatches.Count -eq 0) {
        Require $emptyInventory 'Unrecognized mounted-image inventory.'
    } else {
        Require (-not $emptyInventory) 'Conflicting mounted-image inventory.'
    }
    $paths = @($mountMatches | ForEach-Object { $_.Groups[1].Value.Trim() })
    $seen = @{}
    foreach ($path in $paths) {
        Require ([regex]::IsMatch($path, '^[A-Za-z]:\\') -and -not $seen.ContainsKey($path)) 'Malformed/duplicate mount path.'
        $seen[$path] = $true
    }
    $script:Response.mounted_images_remaining = [int]$mountMatches.Count
    return ,$paths
}
function Read-PackageInventory([string] $Text) {
    $ids = [regex]::Matches($Text, '(?im)^\s*Package Identity\s*:\s*(\S+)\s*$')
    Require ($ids.Count -gt 0) 'Empty/unrecognized package inventory.'
    $map = @{}
    for ($i = 0; $i -lt $ids.Count; $i++) {
        $end = $Text.Length
        if ($i + 1 -lt $ids.Count) { $end = $ids[$i + 1].Index }
        $block = $Text.Substring($ids[$i].Index, $end - $ids[$i].Index)
        $state = [regex]::Matches($block, '(?im)^\s*State\s*:\s*([^\r\n]+?)\s*$')
        $id = $ids[$i].Groups[1].Value
        Require ($state.Count -eq 1 -and -not $map.ContainsKey($id)) 'Ambiguous package state/identity.'
        $value = $state[0].Groups[1].Value.Trim()
        Require ($value -cin @('Installed', 'Install Pending', 'Uninstall Pending', 'Superseded', 'Staged', 'Absent')) 'Unknown package inventory state.'
        $map[$id] = $value
    }
    return $map
}
function Set-PrimaryState([int] $Index, [string] $State) {
    $allowed = $State -cin @('Installed', 'Install Pending', 'Superseded', 'Absent', 'Unknown')
    $script:Response.packages[$Index].state = if ($allowed) { $State } else { 'Unknown' }
    Require $allowed 'Primary state is not representable by the fixed response contract.'
}
function Read-Primary([string] $Text, [string] $Identity) {
    $map = Read-PackageInventory $Text
    Require ($map.Count -eq 1 -and $map.ContainsKey($Identity) -and
        @($map.Keys)[0] -ceq $Identity) 'Exact primary identity is absent/aliased.'
    return $map[$Identity]
}
function Assert-InventorySafe($Inventory, [string[]] $Required) {
    if (@($Inventory.Values | Where-Object { $_ -like '*Pending*' }).Count -gt 0) {
        Block-Operation 'Pending CBS inventory; no further mutation or commit.' -Pending
    }
    foreach ($identity in $Required) {
        if (-not $Inventory.ContainsKey($identity) -or $Inventory[$identity] -cne 'Installed') {
            Block-Operation ('Required exact primary no longer Installed: ' + $identity)
        }
    }
}
function Get-InventoryDelta($Before, $After) {
    $delta = @()
    foreach ($id in @(@($Before.Keys) + @($After.Keys) | Sort-Object -Unique -CaseSensitive)) {
        $old = if ($Before.ContainsKey($id)) { $Before[$id] } else { 'Absent' }
        $new = if ($After.ContainsKey($id)) { $After[$id] } else { 'Absent' }
        if ($old -cne $new) { $delta += [pscustomobject]@{ identity = $id; before = $old; after = $new } }
    }
    return ,$delta
}
function Assert-Wim([string] $Path, [int] $Count, [switch] $Exported) {
    Assert-NoReparse $Path
    $file = [IO.File]::Open($Path, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::Read)
    try {
        $reader = New-Object IO.BinaryReader($file)
        $header = $reader.ReadBytes(208)
        Require ($header.Length -eq 208 -and [BitConverter]::ToString($header[0..7]) -ceq '4D-53-57-49-4D-00-00-00' -and
            [BitConverter]::ToUInt32($header, 8) -eq 208 -and [BitConverter]::ToUInt32($header, 44) -eq $Count -and
            [BitConverter]::ToUInt16($header, 40) -eq 1 -and [BitConverter]::ToUInt16($header, 42) -eq 1 -and
            [BitConverter]::ToUInt32($header, 120) -eq 0) 'Unexpected WIM header/count/parts/boot index.'
        if ($Exported) {
            # Normal 1.13 WIM, 32KiB LZX, not solid/LZMS/recovery ESD.
            Require ([BitConverter]::ToUInt32($header, 12) -eq 0x10d00 -and
                ([BitConverter]::ToUInt32($header, 16) -band 0x000e0002) -eq 0x00040002 -and
                [BitConverter]::ToUInt32($header, 20) -eq 32768) 'Candidate is not normal non-solid LZX WIM.'
        }
        $sizeFlags = [BitConverter]::ToUInt64($header, 72)
        $size = $sizeFlags -band [long]0x00ffffffffffffff
        $offset = [BitConverter]::ToUInt64($header, 80)
        Require (($sizeFlags -shr 56) -in @(0, 2) -and $size -gt 0 -and $size -le 4194304 -and
            [BitConverter]::ToUInt64($header, 88) -eq $size -and $offset -ge 208 -and $offset -le ($file.Length - $size)) 'Unbounded/compressed WIM XML resource.'
        $null = $file.Seek([long]$offset, [IO.SeekOrigin]::Begin)
        $xmlBytes = $reader.ReadBytes([int]$size)
        Require ($xmlBytes.Length -eq $size) 'Truncated WIM XML.'
        $settings = New-Object Xml.XmlReaderSettings
        $settings.DtdProcessing = [Xml.DtdProcessing]::Prohibit
        $settings.XmlResolver = $null
        $stream = New-Object IO.MemoryStream(,$xmlBytes)
        $xmlReader = [Xml.XmlReader]::Create($stream, $settings)
        try {
            $doc = New-Object Xml.XmlDocument
            $doc.XmlResolver = $null
            $doc.Load($xmlReader)
        } finally { $xmlReader.Dispose(); $stream.Dispose() }
        $images = @($doc.SelectNodes('/WIM/IMAGE'))
        Require ($images.Count -eq $Count) 'WIM XML count mismatch.'
        $index = if ($Exported) { '1' } else { '4' }
        $chosen = @($images | Where-Object { $_.GetAttribute('INDEX') -ceq $index })
        Require ($chosen.Count -eq 1) 'Required exact image index missing.'
        $im = $chosen[0]
        $requiredText = [ordered]@{
            'NAME' = 'Windows 7 ULTIMATE'; 'WINDOWS/ARCH' = '9'; 'WINDOWS/EDITIONID' = 'Ultimate';
            'WINDOWS/INSTALLATIONTYPE' = 'Client'; 'WINDOWS/VERSION/MAJOR' = '6';
            'WINDOWS/VERSION/MINOR' = '1'; 'WINDOWS/VERSION/BUILD' = '7601'; 'WINDOWS/VERSION/SPLEVEL' = '1'
        }
        if (-not $Exported) { $requiredText['WINDOWS/VERSION/SPBUILD'] = '17514' }
        foreach ($xpath in $requiredText.Keys) {
            $node = $im.SelectSingleNode($xpath)
            Require ($null -ne $node -and $node.InnerText -ceq $requiredText[$xpath]) 'WIM edition/AMD64/SP1 metadata mismatch.'
        }
        $languages = @($im.SelectNodes('WINDOWS/LANGUAGES/LANGUAGE'))
        Require ($languages.Count -eq 1 -and $languages[0].InnerText -ceq 'en-US') 'WIM language metadata mismatch.'
        return [pscustomobject]@{ image_count = $Count; selected_index = [int]$index; edition = 'Ultimate'; architecture = 'AMD64'; language = 'en-US'; build = '7601' }
    } finally { $file.Dispose() }
}
function Invoke-Hash([string] $Id, [string] $Path, [string] $Pin, [string] $Field) {
    Begin-Operation $Id
    $hash = Get-Sha256 $Path
    $script:Response.$Field = $hash
    Note-Operation ([ordered]@{ path = $Path; bytes = [long](Get-Item -LiteralPath $Path).Length; sha256 = $hash; expected_sha256 = $Pin })
    Finish-Operation
    if ($Pin) { Require ($hash -ceq $Pin) 'Source hash changed.' }
}
function Save-CbsLogs([string] $Snapshot) {
    # Only known log directories on OUR mounts; never traverse the mounted OS.
    foreach ($mountName in @('mount', 'verify-mount')) {
        $directory = Join-Path $script:Workspace ($mountName + '\Windows\Logs\CBS')
        if (-not [IO.Directory]::Exists($directory)) { continue }
        Assert-NoReparse $directory
        $count = 0
        $total = [long]0
        foreach ($path in [IO.Directory]::EnumerateFiles($directory)) {
            if ([IO.Path]::GetFileName($path) -notmatch '^(?i:CBS\.log|CbsPersist_[A-Za-z0-9_.-]+\.(?:log|cab))$') { continue }
            $count++; $total += (Get-Item -LiteralPath $path).Length
            Require ($count -le 32 -and $total -le 268435456) 'CBS evidence exceeds bounds; original mount preserved.'
            Assert-NoReparse $path
            $relative = 'cbs/' + $Snapshot + '-' + $mountName + '-' + [IO.Path]::GetFileName($path)
            [IO.File]::Copy($path, (Join-Path $script:Evidence $relative), $false)
            $null = Add-Artifact $relative
        }
    }
}

function Record-Failure([string] $Message) {
    if ($null -eq $script:Current) { Begin-Operation 'preflight' }
    if ($script:Current.status -cne 'BLOCKED') { $script:Current.status = 'FAIL' }
    if ($null -eq $script:Current.exit_code) { $script:Current.exit_code = -1 }
    $relative = 'logs/' + $script:Current.id + '.error.json'
    if (-not [IO.File]::Exists((Join-Path $script:Evidence $relative))) {
        Write-NewJson $relative ([ordered]@{ error = $Message; preservation = 'No unmount, retry, delete or cleanup was attempted.' })
        $script:Current.log_refs += (Add-Artifact $relative)
    }
}

# PREPARATION IS NOT EXECUTION AUTHORIZATION. No filesystem change or native
# process is possible before this explicit, separately approved invocation gate.
$exit = 2
try {
    Require ([bool]$ExecuteScratchServicing) 'NOT RUN: separate maintainer approval and -ExecuteScratchServicing are required.'
    Require ($PSVersionTable.PSVersion.Major -eq 5 -and $PSVersionTable.PSVersion.Minor -eq 1 -and
        $PSVersionTable.PSEdition -ceq 'Desktop' -and [Environment]::Is64BitProcess) 'Native Windows PowerShell 5.1 required.'
    $script:Media = Get-LocalPath $MediaRoot
    Require ($script:Media.Length -eq 3) 'MediaRoot must be the read-only ISO drive root.'
    $mediaDrive = New-Object IO.DriveInfo($script:Media)
    Require ($mediaDrive.IsReady -and $mediaDrive.DriveType -eq [IO.DriveType]::CDRom) 'Read-only staged CD-ROM media required.'
    Assert-Manifest
    Assert-Worker
    $script:Workspace = Get-LocalPath $WorkspaceRoot
    Assert-NoReparse $script:Workspace -PlainStorage
    Require (-not (Test-Path -LiteralPath $script:Workspace)) 'WorkspaceRoot must never have existed for this run; no reuse.'
    $parent = [IO.Directory]::GetParent($script:Workspace)
    Require ($null -ne $parent -and $parent.Exists) 'Workspace parent must already exist.'
    $drive = New-Object IO.DriveInfo([IO.Path]::GetPathRoot($script:Workspace))
    Require ($drive.IsReady -and $drive.DriveType -eq [IO.DriveType]::Fixed -and $drive.DriveFormat -ceq 'NTFS' -and
        $drive.AvailableFreeSpace -ge $script:MinFreeBytes) 'Fresh fixed NTFS workspace with at least 32 GiB free required.'
    $script:Mutex = New-Object Threading.Mutex($false, 'Global\Windows76ScratchServicingV1')
    try { $script:MutexHeld = $script:Mutex.WaitOne(0) } catch [Threading.AbandonedMutexException] {
        $script:Mutex.ReleaseMutex()
        throw 'Abandoned servicing lock: inspect preserved mounts/workspaces before another run.'
    }
    Require ($script:MutexHeld) 'Another Windows76 scratch runner owns the servicing lock.'
    # New-Item without Force refuses an existing root. Protect DACL before files
    # or processes; retain explicit Administrators/SYSTEM ownership only.
    $null = New-Item -ItemType Directory -Path $script:Workspace
    $script:Owned = $true
    $acl = New-Object Security.AccessControl.DirectorySecurity
    $acl.SetAccessRuleProtection($true, $false)
    $admins = New-Object Security.Principal.SecurityIdentifier('S-1-5-32-544')
    $system = New-Object Security.Principal.SecurityIdentifier('S-1-5-18')
    $acl.SetOwner($admins)
    foreach ($sid in @($admins, $system)) {
        $rule = New-Object Security.AccessControl.FileSystemAccessRule($sid, 'FullControl', 'ContainerInherit,ObjectInherit', 'None', 'Allow')
        $acl.AddAccessRule($rule)
    }
    Set-Acl -LiteralPath $script:Workspace -AclObject $acl
    Assert-NoReparse $script:Workspace -PlainStorage
    $script:Evidence = Join-Path $script:Workspace 'evidence'
    $script:Scratch = Join-Path $script:Workspace 'scratch'
    $script:Mount = Join-Path $script:Workspace 'mount'
    $script:VerifyMount = Join-Path $script:Workspace 'verify-mount'
    $script:Candidate = Join-Path $script:Workspace 'candidate.wim'
    foreach ($name in @('source', 'scratch', 'mount', 'verify-mount', 'cabs', 'evidence', 'evidence\logs', 'evidence\cbs', 'evidence\inputs')) {
        $null = New-Item -ItemType Directory -Path (Join-Path $script:Workspace $name)
    }
    $script:Response.worker_environment_sha256 = $script:EnvironmentPin
    $script:Response.outcome = 'FAIL'
    Begin-Operation 'preflight'
    $oldTemp = $env:TEMP; $oldTmp = $env:TMP
    try {
        $env:TEMP = $script:Scratch; $env:TMP = $script:Scratch
        Add-Type -TypeDefinition $script:ProcessHelper -Language CSharp
        $script:HelperReady = $true
    } finally { $env:TEMP = $oldTemp; $env:TMP = $oldTmp }
    Assert-ToolSet -CheckSignature
    # expand.exe was NOT in the historical collector inventory. Record its real
    # current identity, require Valid Microsoft trust, and rehash before/after use.
    $script:ExpandIdentity = Get-BinaryIdentity (Join-Path ([Environment]::SystemDirectory) 'expand.exe')
    foreach ($name in @('input-manifest.json', 'request.json', 'operations.json', 'response-template.json', 'environment.json')) {
        $relative = 'inputs/' + $name
        [IO.File]::Copy((Get-MediaPath $name), (Join-Path $script:Evidence $relative), $false)
        $script:Current.log_refs += (Add-Artifact $relative)
    }
    Write-NewJson 'logs/preflight.identity.json' ([ordered]@{
        worker_environment_sha256 = $script:EnvironmentPin; manifest_sha256 = $ExpectedManifestSha256;
        native_dism_path = $script:NativeDismPath; native_dism_sha256 = $script:NativeDismPin;
        runner_sha256 = (Get-Sha256 $PSCommandPath); workspace = $script:Workspace;
        free_bytes_before = [long]$drive.AvailableFreeSpace; expand = $script:ExpandIdentity;
        expand_historical_collector_pin = $null; authorization = 'Separate explicit execution switch supplied';
        limitation = 'Isolation, security risk acceptance and absence of concurrent administrators require maintainer review.' })
    $script:Current.log_refs += (Add-Artifact 'logs/preflight.identity.json')
    $preflight = Invoke-Native 'preflight' @('/Get-MountedWimInfo')
    $mounts = Read-MountInventory $preflight.text
    Require ($mounts.Count -eq 0) 'Pre-existing mounted images: stop without cleanup.'

    $source = Get-MediaPath 'inputs/install.wim'
    Invoke-Hash 'hash-source-before' $source $script:Request.source.sha256 'source_before_sha256'
    $info = Invoke-Native 'source-index' @('/Get-WimInfo', ('/WimFile:' + $source), '/Index:4')
    $null = Assert-Wim $source 4
    foreach ($pattern in @('(?im)^\s*Index\s*:\s*4\s*$', '(?im)^\s*Name\s*:\s*Windows 7 ULTIMATE\s*$',
        '(?im)^\s*Architecture\s*:\s*(?:x64|amd64)\s*$', '(?im)^\s*Edition\s*:\s*Ultimate\s*$',
        '(?im)^\s*Version\s*:\s*6\.1\.7601\s*$', '(?im)^\s*ServicePack Level\s*:\s*1\s*$')) {
        Require ($info.text -match $pattern) 'Native source index metadata mismatch.'
    }
    Begin-Operation 'copy-source'
    $copy = Join-Path $script:Workspace 'source\install.wim'
    [IO.File]::Copy($source, $copy, $false)
    Assert-OwnedFile $copy
    $copiedHash = Get-Sha256 $copy
    Note-Operation ([ordered]@{ source = $source; destination = $copy; bytes = [long](Get-Item -LiteralPath $copy).Length; sha256 = $copiedHash; independent_copy = $true })
    Require ($copiedHash -ceq $script:Request.source.sha256) 'Independent source copy mismatch.'
    Finish-Operation
    $null = Invoke-Native 'export' @('/Export-Image', ('/SourceImageFile:' + $copy), '/SourceIndex:4',
        ('/DestinationImageFile:' + $script:Candidate), '/Compress:max', '/CheckIntegrity')
    Assert-OwnedFile $script:Candidate
    $null = Invoke-Native 'export-inventory' @('/Get-WimInfo', ('/WimFile:' + $script:Candidate))
    $null = Assert-Wim $script:Candidate 1 -Exported
    $null = Invoke-Native 'mount' @('/Mount-Image', ('/ImageFile:' + $script:Candidate), '/Index:1', ('/MountDir:' + $script:Mount), '/CheckIntegrity')
    $installed = @()
    for ($i = 0; $i -lt 7; $i++) {
        $pkg = $script:Request.packages[$i]
        $kb = $pkg.kb
        Begin-Operation ('cab-' + $kb)
        $msu = Get-MediaPath ('inputs/' + $kb + '.msu')
        Require ((Get-Sha256 $msu) -ceq $pkg.msu_sha256) 'MSU changed since preflight.'
        $cabRoot = Join-Path $script:Workspace ('cabs\' + $kb)
        $extract = Join-Path $cabRoot 'extracted'
        $null = New-Item -ItemType Directory -Path $cabRoot
        $null = New-Item -ItemType Directory -Path $extract
        $null = Invoke-Native ('cab-' + $kb) @('-F:*.cab', $msu, $extract) -Expand
        $files = @(Get-TreeFiles $extract)
        Require ($files.Count -gt 0 -and $files.Count -le 64) 'Unexpected expanded CAB count.'
        $cabMatches = @(); $selection = @()
        foreach ($file in $files) {
            Assert-OwnedFile $file
            Require ([IO.Path]::GetExtension($file) -ieq '.cab') 'Unexpected expanded non-CAB member.'
            $hash = Get-Sha256 $file
            $selection += [pscustomobject]@{ original_name = [IO.Path]::GetFileName($file); sha256 = $hash; bytes = [long](Get-Item -LiteralPath $file).Length }
            if ($hash -ceq $pkg.cab_sha256) { $cabMatches += $file }
        }
        Require ($cabMatches.Count -eq 1 -and [IO.Path]::GetFileName($cabMatches[0]) -notmatch '(?i)WSUSSCAN') 'Missing/ambiguous servicing CAB selection.'
        $cab = Join-Path $cabRoot 'servicing.cab'
        [IO.File]::Copy($cabMatches[0], $cab, $false)
        Assert-OwnedFile $cab
        Require ((Get-Sha256 $cab) -ceq $pkg.cab_sha256) 'Selected CAB copy mismatch.'
        $relative = 'logs/cab-' + $kb + '.selection.json'
        Write-NewJson $relative ([ordered]@{ msu_sha256 = $pkg.msu_sha256; accepted_cab_sha256 = $pkg.cab_sha256;
            selected_original = [IO.Path]::GetFileName($cabMatches[0]); members = $selection })
        $script:Current.log_refs += (Add-Artifact $relative)
        $beforeResult = Invoke-Native ('before-' + $kb) @(('/Image:' + $script:Mount), '/Get-Packages', '/Format:List')
        $before = Read-PackageInventory $beforeResult.text
        Assert-InventorySafe $before $installed
        Require ((Get-Sha256 $cab) -ceq $pkg.cab_sha256) 'CAB changed immediately before Add-Package.'
        $add = Invoke-Native ('add-' + $kb) @(('/Image:' + $script:Mount), '/Add-Package', ('/PackagePath:' + $cab), '/NoRestart') -AllowFailure
        $addRow = $script:Current
        # On failure, allow ONLY these two read-only diagnostics; no next package.
        $diagnosticFailed = $false; $after = $null; $delta = @()
        try {
            $afterResult = Invoke-Native ('after-' + $kb) @(('/Image:' + $script:Mount), '/Get-Packages', '/Format:List')
            $after = Read-PackageInventory $afterResult.text
            $delta = Get-InventoryDelta $before $after
            $relative = 'logs/after-' + $kb + '.delta.json'
            Write-NewJson $relative $delta
            $script:Current.log_refs += (Add-Artifact $relative)
        } catch { Record-Failure $_.Exception.Message; $diagnosticFailed = $true }
        if ($null -ne $after) {
            if ($after.ContainsKey($pkg.primary_identity)) {
                $observed = $after[$pkg.primary_identity]
                $script:Response.packages[$i].state = if ($observed -cin @('Installed', 'Install Pending', 'Superseded', 'Absent')) { $observed } else { 'Unknown' }
            } else { $script:Response.packages[$i].state = 'Absent' }
            if (@($after.Values | Where-Object { $_ -like '*Pending*' }).Count -gt 0) { $script:Response.finalization = 'REQUIRED' }
        }
        try {
            $primary = Invoke-Native ('primary-' + $kb) @(('/Image:' + $script:Mount), '/Get-PackageInfo', ('/PackageName:' + $pkg.primary_identity))
            $state = Read-Primary $primary.text $pkg.primary_identity
            Set-PrimaryState $i $state
        } catch {
            if ($script:Response.packages[$i].state -ceq 'NOT RUN') { $script:Response.packages[$i].state = 'Unknown' }
            Record-Failure $_.Exception.Message; $diagnosticFailed = $true
        }
        if ($addRow.status -cne 'PASS') {
            $script:Current = $addRow
            if ($add.exit_code -eq 3010) { Block-Operation 'Add-Package exit3010: stop and preserve owned mount.' -Pending }
            throw ('Add-Package failed/incomplete for ' + $kb)
        }
        Require (-not $diagnosticFailed) 'Post-operation inventory/primary diagnostics failed.'
        $installed += $pkg.primary_identity
        Assert-InventorySafe $after $installed
        if ($script:Response.packages[$i].state -ceq 'Install Pending') { Block-Operation 'Exact primary Install Pending; no commit.' -Pending }
        if ($script:Response.packages[$i].state -cne 'Installed') { Block-Operation 'Exact primary Superseded/Absent/Unknown; no baseline equivalence.' }
        foreach ($change in $delta) {
            Require (($change.before -ceq 'Absent' -and $change.after -cin @('Installed', 'Staged', 'Superseded')) -or
                ($change.before -ceq 'Staged' -and $change.after -ceq 'Installed') -or
                ($change.before -ceq 'Installed' -and $change.after -ceq 'Superseded')) 'Unexpected package removal/state transition.'
        }
        if ($add.text -match '(?i)(?:a (?:system )?(?:restart|reboot) is required|restart needed\s*:\s*yes)') {
            Block-Operation 'Reboot-required output despite exit0; no commit.' -Pending
        }
        if (Test-Path -LiteralPath (Join-Path $script:Mount 'Windows\WinSxS\pending.xml')) {
            Block-Operation 'CBS pending.xml exists; preserve for review, never edit.' -Pending
        }
    }
    # Conservative contract: NO unexplained pending or superseded primary commit.
    Assert-InventorySafe $after @($script:Request.packages.primary_identity)
    Assert-NoWorkerPending
    Save-CbsLogs 'precommit'
    $null = Invoke-Native 'commit' @('/Unmount-Image', ('/MountDir:' + $script:Mount), '/Commit', '/CheckIntegrity')
    $null = Invoke-Native 'committed-inventory' @('/Get-WimInfo', ('/WimFile:' + $script:Candidate))
    $null = Assert-Wim $script:Candidate 1 -Exported
    $null = Invoke-Native 'reopen' @('/Mount-Image', ('/ImageFile:' + $script:Candidate), '/Index:1', ('/MountDir:' + $script:VerifyMount), '/ReadOnly', '/CheckIntegrity')
    $reopened = Invoke-Native 'reopened-packages' @(('/Image:' + $script:VerifyMount), '/Get-Packages', '/Format:List')
    $reopenedInventory = Read-PackageInventory $reopened.text
    Assert-InventorySafe $reopenedInventory @($script:Request.packages.primary_identity)
    for ($i = 0; $i -lt 7; $i++) {
        $pkg = $script:Request.packages[$i]
        $primary = Invoke-Native ('reopened-' + $pkg.kb) @(('/Image:' + $script:VerifyMount), '/Get-PackageInfo', ('/PackageName:' + $pkg.primary_identity))
        Set-PrimaryState $i (Read-Primary $primary.text $pkg.primary_identity)
        Require ($script:Response.packages[$i].state -ceq 'Installed') 'Committed exact primary not Installed.'
    }
    $null = Invoke-Native 'close-readonly' @('/Unmount-Image', ('/MountDir:' + $script:VerifyMount), '/Discard')
    $finalMounts = Invoke-Native 'mount-inventory' @('/Get-MountedWimInfo')
    $mounts = Read-MountInventory $finalMounts.text
    Require ($mounts.Count -eq 0) 'Remaining mounts: preserve all, never global cleanup.'
    Invoke-Hash 'hash-source-after' $source $script:Request.source.sha256 'source_after_sha256'
    Assert-OwnedFile $script:Candidate
    Invoke-Hash 'hash-candidate' $script:Candidate '' 'output_wim_sha256'
    Require (@($script:Response.operations | Where-Object { $_.status -cne 'PASS' -or $_.exit_code -ne 0 }).Count -eq 0) 'Incomplete operation set cannot be CANDIDATE.'
    $script:Response.outcome = 'CANDIDATE'
    $script:Response.finalization = 'NOT REQUIRED'
    $script:Response.recovery = 'none'
    $exit = 0
} catch {
    $message = $_.Exception.Message
    if ($script:Owned -and $script:Evidence -and [IO.Directory]::Exists($script:Evidence)) {
        try { Record-Failure $message } catch { Write-Warning 'Could not record failure artifact; preserve full workspace.' }
        if ($script:Response.outcome -cne 'BLOCKED') { $script:Response.outcome = 'FAIL' }
        $script:Response.recovery = 'manual-review'
        try { Save-CbsLogs 'failure' } catch { Write-Warning 'CBS evidence copy incomplete; preserve mount and original logs.' }
        # No unmount, commit, discard, retry, reboot, registry writes, or cleanup.
        if ($script:HelperReady) {
            try {
                $row = @($script:Response.operations | Where-Object { $_.id -ceq 'mount-inventory' })[0]
                if ($row.status -ceq 'NOT RUN') {
                    $inventory = Invoke-Native 'mount-inventory' @('/Get-MountedWimInfo')
                    $null = Read-MountInventory $inventory.text
                }
            } catch { try { Record-Failure $_.Exception.Message } catch { } }
            try {
                $row = @($script:Response.operations | Where-Object { $_.id -ceq 'hash-source-after' })[0]
                if ($row.status -ceq 'NOT RUN') {
                    Invoke-Hash 'hash-source-after' (Get-MediaPath 'inputs/install.wim') $script:Request.source.sha256 'source_after_sha256'
                }
            } catch { try { Record-Failure $_.Exception.Message } catch { } }
        }
    }
    Write-Error ('STOP: ' + $message + ' Preserve the owned workspace and mounts for maintainer review.') -ErrorAction Continue
} finally {
    if ($script:Owned -and $null -ne $script:Response -and $script:Evidence -and [IO.Directory]::Exists($script:Evidence)) {
        try {
            # No added response fields; compatibility is checked independently on Linux.
            Write-NewJson 'response.json' $script:Response
            Write-Output ('{0}: evidence\response.json; runtime_acceptance NOT RUN; no boot/finalization.' -f $script:Response.outcome)
        } catch { $exit = 2; Write-Error 'Response finalization failed; preserve all workspace evidence.' -ErrorAction Continue }
    }
    if ($script:MutexHeld) { $script:Mutex.ReleaseMutex() }
    if ($null -ne $script:Mutex) { $script:Mutex.Dispose() }
}
exit $exit
