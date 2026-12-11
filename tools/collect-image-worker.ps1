#requires -Version 5.1
<#
.SYNOPSIS
Collect a read-only Windows 10 AMD64 image-worker identity, not image readiness.
.DESCRIPTION
Run in elevated, 64-bit Windows PowerShell 5.1 on a Windows 10 workstation.
No installation, mounting, servicing, image access, online edition inventory,
or explicit network requests are performed. Only a NEW output directory is
written. Existing NTFS WorkspaceRoot is optional; when supplied, OutputDirectory
must be below it. The output's immediate parent must already exist.

Only native System32 DISM and the standard Program Files (x86) Windows 10 ADK
Deployment Tools amd64 DISM/Oscdimg locations are considered. There is deliberately
no AdkRoot override or PATH lookup. Reparse-point ancestors/entries are rejected.
Executable/dependency hashes identify bytes, NOT trust: execution also requires
Valid Authenticode and a Microsoft Corporation signing certificate. Signature
verification may consult certificate revocation services according to Windows
policy; this script neither forces networking nor disables verification. Use the
lab's normal isolated network policy. No Windows security settings are changed.

PASS/exit 0 means identity and all FIVE allowlisted read-only command captures
completed. It does NOT establish image compatibility, servicing readiness, or
security clearance. Oscdimg /? nonzero exit is recorded as observed help, not a
servicing failure; DISM nonzero exits block collection. Missing tools, untrusted
signatures, incomplete inventory, unsuccessful DISM commands, insufficient space,
or limits produce BLOCKED/exit 2. Preconditions fail closed (exit 2)
before creating output. No partial-readiness success option exists.

Limits: each command 120 seconds, 4 MiB per raw stream, 32 MiB output-tree
polling threshold (logs may transiently overshoot before termination); final file
inventory stops at 32 MiB/1024 entries/depth 8/30 seconds and is marked incomplete
rather than hashing unbounded data. Dependency walk: 512 entries, depth 4,
128 MiB per binary. At least 32 GiB workspace free space is required for PASS;
insufficient space is recorded BLOCKED, not repaired. Windows process jobs
kill command descendants on completion/timeout. Concurrent privileged mutation
of paths/binaries is outside this collector's threat model; use an isolated,
admin-controlled scratch root with no other writers. Signature checks themselves
use the OS trust provider and are not subject to the child-process timeout.

JSON is UTF-8 without BOM, LF terminated. environment.json's SHA256 hashes its
EXACT bytes. It excludes timestamps, free space, output/workspace paths, and
host/user IDs; file/signature/tool paths are fixed installation paths. receipt.json
records commands, statuses and every fresh file's size/hash EXCEPT itself (no
recursive self-hash). source-script.sha256 pins this script, not a copied binary.
Raw tool outputs/DISM logs can disclose existing mounted-image paths and local
policy details. Keep output private and inspect before sharing; no deliberate
host/user identifiers, keys, environment dump or full registry dump is collected.
Rollback: remove only the newly created output tree after preserving evidence.
Native Windows execution is required to validate behavior; static tests are not
Windows execution evidence.
.PARAMETER OutputDirectory
An absolute local drive path that does not exist; parent exists on NTFS.
.PARAMETER WorkspaceRoot
Optional existing absolute, local NTFS scratch root containing OutputDirectory.
.EXAMPLE
.\collect-image-worker.ps1 -OutputDirectory C:\Lab\worker-identity-001 -WorkspaceRoot C:\Lab
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string] $OutputDirectory,
    [string] $WorkspaceRoot
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$script:Utf8 = New-Object System.Text.UTF8Encoding($false)
$script:Blockers = New-Object 'System.Collections.Generic.List[string]'
$script:Commands = New-Object 'System.Collections.Generic.List[object]'
$script:MaxEntries = 512
$script:MaxDepth = 4
$script:MaxBinaryBytes = 134217728
$script:MaxOutputBytes = 33554432
$script:MinWorkspaceFreeBytes = [long]34359738368 # 32 GiB, measured before collection.

function Add-Blocker([string] $Message) {
    if (-not $script:Blockers.Contains($Message)) { $script:Blockers.Add($Message) }
}

function Get-LocalPath([string] $Path) {
    # No UNC, provider, device, alternate-stream, wildcard, or drive-relative paths.
    if ($Path -notmatch '^[A-Za-z]:\\' -or $Path.Substring(2).Contains(':') -or
        $Path.IndexOfAny([char[]]'*?') -ge 0) { throw 'An absolute local drive path is required.' }
    $full = [System.IO.Path]::GetFullPath($Path)
    if ($full.Length -gt 240) { throw 'Paths longer than 240 characters are not supported.' }
    return $full.TrimEnd('\') + $(if ($full.Length -eq 3) { '\' } else { '' })
}

function Assert-NoReparse([string] $Path) {
    $current = $Path
    while ($current) {
        if ([System.IO.File]::Exists($current) -or [System.IO.Directory]::Exists($current)) {
            $attributes = [System.IO.File]::GetAttributes($current)
            if (($attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
                throw 'Reparse points are not allowed in collector paths.'
            }
        } else {
            # GetAttributes also detects dangling reparse entries that Exists hides.
            try {
                $attributes = [System.IO.File]::GetAttributes($current)
                if (($attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
                    throw 'Reparse points are not allowed in collector paths.'
                }
            } catch [System.IO.FileNotFoundException] {
            } catch [System.IO.DirectoryNotFoundException] {
            }
        }
        $parent = [System.IO.Directory]::GetParent($current)
        if ($null -eq $parent) { break }
        $current = $parent.FullName
    }
}

function Get-NtfsDrive([string] $Path) {
    Assert-NoReparse $Path
    $drive = New-Object System.IO.DriveInfo([System.IO.Path]::GetPathRoot($Path))
    if (-not $drive.IsReady -or $drive.DriveType -ne [System.IO.DriveType]::Fixed -or
        $drive.DriveFormat -ne 'NTFS') { throw 'A ready local fixed NTFS volume is required.' }
    return $drive
}

function Get-Sha256([string] $Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Write-NewText([string] $RelativePath, [string] $Text) {
    $path = Join-Path $script:Output $RelativePath
    Assert-NoReparse $path
    $bytes = $script:Utf8.GetBytes($Text)
    $stream = [System.IO.File]::Open($path, [System.IO.FileMode]::CreateNew,
        [System.IO.FileAccess]::Write, [System.IO.FileShare]::None)
    try { $stream.Write($bytes, 0, $bytes.Length) } finally { $stream.Dispose() }
}

function Write-NewJson([string] $RelativePath, $Value) {
    $json = ConvertTo-Json -InputObject $Value -Depth 18
    Write-NewText $RelativePath (($json -replace "`r`n", "`n") + "`n")
}

function Get-BinaryIdentity([string] $Path) {
    $record = [ordered]@{
        path = $Path; present = $false; fileVersion = $null; productVersion = $null
        length = $null; sha256 = $null; signature = $null; executionEligible = $false
    }
    Assert-NoReparse $Path
    if (-not [System.IO.File]::Exists($Path)) { return $record }
    $record.present = $true
    $file = Get-Item -LiteralPath $Path -Force
    if ($file.Length -gt $script:MaxBinaryBytes) { throw 'Binary exceeds identity size limit.' }
    $record.length = [long]$file.Length
    $record.sha256 = Get-Sha256 $Path
    $record.fileVersion = $file.VersionInfo.FileVersion
    $record.productVersion = $file.VersionInfo.ProductVersion
    $signature = Get-AuthenticodeSignature -LiteralPath $Path
    $certificate = $signature.SignerCertificate
    $record.signature = [ordered]@{
        status = $signature.Status.ToString()
        statusMessage = $signature.StatusMessage
        subject = $null; issuer = $null; thumbprint = $null; serialNumber = $null
        notBeforeUtc = $null; notAfterUtc = $null
    }
    if ($null -ne $certificate) {
        $record.signature.subject = $certificate.Subject
        $record.signature.issuer = $certificate.Issuer
        $record.signature.thumbprint = $certificate.Thumbprint
        $record.signature.serialNumber = $certificate.SerialNumber
        $record.signature.notBeforeUtc = $certificate.NotBefore.ToUniversalTime().ToString('o')
        $record.signature.notAfterUtc = $certificate.NotAfter.ToUniversalTime().ToString('o')
        $record.executionEligible = ($signature.Status -eq 'Valid' -and
            $certificate.Subject -match '(^|,\s*)O=Microsoft Corporation(,|$)')
    }
    # Observe a concurrent change during trust/version collection; do not execute it.
    if ((Get-Sha256 $Path) -ne $record.sha256) { throw 'Binary changed during identity collection.' }
    return $record
}

function Get-DependencyPaths([string] $Root) {
    Assert-NoReparse $Root
    if (-not [System.IO.Directory]::Exists($Root)) { throw 'Dependency directory is missing.' }
    $queue = New-Object 'System.Collections.Generic.Queue[object]'
    $paths = New-Object 'System.Collections.Generic.List[string]'
    $queue.Enqueue(@($Root, 0))
    $count = 0
    while ($queue.Count -gt 0) {
        $entry = $queue.Dequeue()
        foreach ($path in [System.IO.Directory]::EnumerateFileSystemEntries([string]$entry[0])) {
            $count++
            if ($count -gt $script:MaxEntries) { throw 'Dependency entry limit exceeded.' }
            $attributes = [System.IO.File]::GetAttributes($path)
            if (($attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
                throw 'Reparse dependency entry rejected.'
            }
            if (($attributes -band [System.IO.FileAttributes]::Directory) -ne 0) {
                if ([int]$entry[1] -ge $script:MaxDepth) { throw 'Dependency depth limit exceeded.' }
                $queue.Enqueue(@($path, ([int]$entry[1] + 1)))
            } elseif ([System.IO.Path]::GetExtension($path) -match '^\.(dll|exe)$') {
                $paths.Add($path)
            }
        }
    }
    return @($paths | Sort-Object -CaseSensitive)
}

function Get-ToolIdentity([string] $Name, [string] $Executable, [string] $DependencyRoot,
    [string[]] $AdditionalDependencies = @()) {
    $record = [ordered]@{
        path = $Executable; present = $false; fileVersion = $null; productVersion = $null
        length = $null; sha256 = $null; signature = $null; executionEligible = $false
        dependencies = @(); inventoryStatus = 'BLOCKED'
    }
    try {
        $binary = Get-BinaryIdentity $Executable
        foreach ($key in $binary.Keys) { $record[$key] = $binary[$key] }
        if (-not $record.present) { Add-Blocker "$Name is missing."; return $record }
        $paths = @(Get-DependencyPaths $DependencyRoot) + $AdditionalDependencies
        $dependencies = New-Object 'System.Collections.Generic.List[object]'
        $allTrusted = $record.executionEligible
        foreach ($path in @($paths | Sort-Object -Unique -CaseSensitive)) {
            if ($path -eq $Executable) { continue }
            $dependency = Get-BinaryIdentity $path
            $dependencies.Add($dependency)
            if (-not $dependency.present -or -not $dependency.executionEligible) { $allTrusted = $false }
        }
        $record.dependencies = @($dependencies.ToArray())
        $record.executionEligible = $allTrusted
        $record.inventoryStatus = 'PASS'
        if (-not $allTrusted) { Add-Blocker "$Name or a recorded dependency lacks valid Microsoft Authenticode." }
    } catch {
        $record.executionEligible = $false
        Add-Blocker "$Name identity/dependency inventory failed (path, signature, size, or enumeration error)."
    }
    return $record
}

function Get-AdkRegistryVersions {
    $versions = New-Object 'System.Collections.Generic.List[object]'
    # Only version-bearing ADK uninstall entries; do not dump arbitrary registry values.
    foreach ($root in @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall')) {
        if (-not (Test-Path -LiteralPath $root)) { continue }
        $count = 0
        foreach ($key in Get-ChildItem -LiteralPath $root) {
            $count++
            if ($count -gt 2048) { throw 'ADK registry inventory limit exceeded.' }
            $name = $key.GetValue('DisplayName', $null)
            if ($name -is [string] -and $name -match '^Windows Assessment and Deployment Kit(?:\s|$)') {
                $versions.Add([ordered]@{
                    key = $key.Name; name = $name
                    version = $key.GetValue('DisplayVersion', $null)
                    publisher = $key.GetValue('Publisher', $null)
                })
            }
        }
    }
    return @($versions.ToArray() | Sort-Object { $_.key })
}

# The helper invokes exactly the executable and arguments supplied by the fixed
# command table below. No shell, cmd, Start-Process, PATH resolution, or profile.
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
namespace Windows76.ImageWorkerV1 {
    public sealed class CaptureResult {
        public int? ExitCode;
        public bool TimedOut;
        public bool OutputLimitExceeded;
        public bool CaptureIncomplete;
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
        public static CaptureResult Run(string executable, string arguments, string directory,
            string stdout, string stderr, int timeoutMs, long streamLimit, long treeLimit) {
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
                string scratch = Path.Combine(directory, "scratch");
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
                // Also closes descendants on normal parent exit, before final hashes.
                Close(ref job);
                if (WaitForSingleObject(process.Process, 5000) != 0) { result.CaptureIncomplete = true; }
                else {
                    uint exit;
                    if (!GetExitCodeProcess(process.Process, out exit)) { result.CaptureIncomplete = true; }
                    else { result.ExitCode = unchecked((int)exit); }
                }
                if (!Task.WaitAll(new Task[] {outTask, errTask}, 5000)) { result.CaptureIncomplete = true; }
                result.OutputLimitExceeded |= outPump.LimitExceeded != 0 || errPump.LimitExceeded != 0 ||
                    TreeOverLimit(directory, treeLimit, Stopwatch.StartNew(), 5000);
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

function Invoke-FixedCommand([string] $Id, [string] $Tool, [string[]] $Arguments, $Identity) {
    $record = [ordered]@{
        id = $Id; tool = $Tool; executable = $Identity.path; arguments = $Arguments
        workingDirectory = '.'; stdout = "commands/$Id.stdout.bin"; stderr = "commands/$Id.stderr.bin"
        exitCode = $null; timedOut = $false; outputLimitExceeded = $false
        captureIncomplete = $false; exitInterpretation = 'NOT_RUN'; status = 'BLOCKED'
    }
    $script:Commands.Add($record)
    if (-not $Identity.executionEligible) { Add-Blocker "$Id was not run: tool identity is blocked."; return }
    try {
        # Revalidate executable and dependencies immediately before use.
        foreach ($binary in @($Identity) + @($Identity.dependencies)) {
            Assert-NoReparse $binary.path
            if ((Get-Sha256 $binary.path) -ne $binary.sha256) { throw 'Tool bytes changed before execution.' }
        }
        $result = [Windows76.ImageWorkerV1.Capture]::Run($Identity.path, ($Arguments -join ' '),
            $script:Output, (Join-Path $script:Output $record.stdout),
            (Join-Path $script:Output $record.stderr), 120000, 4194304, $script:MaxOutputBytes)
        $record.exitCode = $result.ExitCode
        $record.timedOut = $result.TimedOut
        $record.outputLimitExceeded = $result.OutputLimitExceeded
        $record.captureIncomplete = $result.CaptureIncomplete
        $complete = ($null -ne $result.ExitCode -and -not $result.TimedOut -and
            -not $result.OutputLimitExceeded -and -not $result.CaptureIncomplete)
        if ($complete -and $result.ExitCode -eq 0) {
            $record.exitInterpretation = 'ZERO_EXIT'
            $record.status = 'PASS'
        } elseif ($complete -and $Id -eq 'oscdimg-help' -and
            $result.ExitCode -ge 1 -and $result.ExitCode -le 255) {
            # Treat only recognizable normal usage termination as observed help.
            # Crashes/NTSTATUS (negative or >255) are never accepted as usage.
            $help = [System.IO.File]::ReadAllText((Join-Path $script:Output $record.stdout), [Text.Encoding]::ASCII) +
                [System.IO.File]::ReadAllText((Join-Path $script:Output $record.stderr), [Text.Encoding]::ASCII)
            if ($help -match '(?i)\bOSCDIMG\b' -and $help -match '(?im)^\s*(usage\s*:|oscdimg\s+\[)') {
                $record.exitInterpretation = 'NONZERO_HELP_OBSERVED'
                $record.status = 'PASS'
            } else {
                $record.exitInterpretation = 'UNRECOGNIZED_NONZERO_HELP'
                Add-Blocker "$Id returned nonzero without recognizable usage output."
            }
        } else {
            $record.exitInterpretation = 'UNSUCCESSFUL_OR_INCOMPLETE'
            Add-Blocker "$Id failed, timed out, exceeded limits, or did not finish capture."
        }
    } catch {
        $record.captureIncomplete = $true
        $record.exitInterpretation = 'INVOCATION_FAILED'
        Add-Blocker "$Id invocation/capture failed; inspect available raw output."
    }
}

# Fail closed before any output-directory creation or external process execution.
try {
    if ($PSVersionTable.PSVersion.Major -ne 5 -or $PSVersionTable.PSVersion.Minor -ne 1 -or
        $PSVersionTable.PSEdition -ne 'Desktop' -or -not [Environment]::Is64BitProcess -or
        -not [Environment]::Is64BitOperatingSystem) { throw '64-bit Windows PowerShell 5.1 Desktop is required.' }
    $principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        throw 'An elevated administrator token is required.'
    }
    $os = Get-CimInstance -ClassName Win32_OperatingSystem -Property Version, BuildNumber, ProductType
    $processors = @(Get-CimInstance -ClassName Win32_Processor -Property Architecture)
    if ($processors.Count -eq 0 -or @($processors | Where-Object { $_.Architecture -ne 9 }).Count -gt 0) {
        throw 'Native AMD64 architecture is required; ARM64 and emulation are not supported.'
    }
    $cv = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $build = [int]$os.BuildNumber
    $knownWindows10Builds = @(10240, 10586, 14393, 15063, 16299, 17134, 17763, 18362, 18363,
        19041, 19042, 19043, 19044, 19045)
    # ProductName alone can still say Windows 10 on Windows 11. Reject build >=22000.
    if ([version]$os.Version -lt [version]'10.0' -or ([version]$os.Version).Major -ne 10 -or
        ([version]$os.Version).Minor -ne 0 -or $os.ProductType -ne 1 -or $build -ge 22000 -or
        $knownWindows10Builds -notcontains $build -or [int]$cv.CurrentBuildNumber -ne $build -or
        $cv.InstallationType -ne 'Client' -or $null -eq $cv.UBR) {
        throw 'A recognized Windows 10 workstation build with matching registry identity is required.'
    }
    $script:Output = Get-LocalPath $OutputDirectory
    Assert-NoReparse $script:Output
    if (Test-Path -LiteralPath $script:Output) { throw 'OutputDirectory must not already exist.' }
    $parent = [System.IO.Directory]::GetParent($script:Output)
    if ($null -eq $parent -or -not $parent.Exists) { throw 'OutputDirectory parent must exist.' }
    $outputDrive = Get-NtfsDrive $parent.FullName
    $workspace = $parent.FullName
    if ($WorkspaceRoot) {
        $workspace = Get-LocalPath $WorkspaceRoot
        if (-not [System.IO.Directory]::Exists($workspace)) { throw 'WorkspaceRoot must already exist.' }
        $prefix = $workspace.TrimEnd('\') + '\'
        if (-not $script:Output.StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase)) {
            throw 'OutputDirectory must be below WorkspaceRoot.'
        }
    }
    $workspaceDrive = Get-NtfsDrive $workspace
    $workspaceFreeBytes = [long]$workspaceDrive.AvailableFreeSpace
    $outputFreeBytes = [long]$outputDrive.AvailableFreeSpace
    if ($workspaceFreeBytes -lt $script:MinWorkspaceFreeBytes) {
        Add-Blocker 'Workspace free space is below required 32 GiB (34359738368 bytes).'
    }
    $systemDirectory = Get-LocalPath ([Environment]::SystemDirectory)
    Assert-NoReparse $systemDirectory
    $programFilesX86 = [Environment]::GetFolderPath([Environment+SpecialFolder]::ProgramFilesX86)
    if (-not $programFilesX86) { throw 'The standard Program Files (x86) path is unavailable.' }
    $adkRoot = Get-LocalPath (Join-Path $programFilesX86 'Windows Kits\10\Assessment and Deployment Kit\Deployment Tools')
    Assert-NoReparse $adkRoot
    if (Test-Path -LiteralPath $script:Output) { throw 'OutputDirectory appeared during preflight.' }
    # New-Item without Force refuses an existing directory; no reuse, overwrite, or cleanup.
    $null = New-Item -ItemType Directory -Path $script:Output
} catch {
    Write-Error ('BLOCKED: collector precondition failed. ' + $_.Exception.Message) -ErrorAction Continue
    exit 2
}

$startedUtc = [DateTime]::UtcNow.ToString('o')
$environmentHash = $null
$sourceHash = $null
try {
    $null = New-Item -ItemType Directory -Path (Join-Path $script:Output 'commands')
    $null = New-Item -ItemType Directory -Path (Join-Path $script:Output 'scratch')
    $sourceHash = Get-Sha256 $PSCommandPath
    Write-NewText 'source-script.sha256' ($sourceHash + "`n")
    $native = Get-ToolIdentity 'nativeDism' (Join-Path $systemDirectory 'dism.exe') `
        (Join-Path $systemDirectory 'Dism') `
        @((Join-Path $systemDirectory 'dismapi.dll'), (Join-Path $systemDirectory 'wimgapi.dll'))
    $adkDism = Get-ToolIdentity 'adkDism' (Join-Path $adkRoot 'amd64\DISM\dism.exe') `
        (Join-Path $adkRoot 'amd64\DISM')
    $oscdimg = Get-ToolIdentity 'oscdimg' (Join-Path $adkRoot 'amd64\Oscdimg\oscdimg.exe') `
        (Join-Path $adkRoot 'amd64\Oscdimg')
    $registryVersions = @()
    $registryStatus = 'PASS'
    try { $registryVersions = @(Get-AdkRegistryVersions) } catch {
        $registryStatus = 'BLOCKED'
        Add-Blocker 'ADK registry version inventory failed.'
    }
    $environment = [ordered]@{
        schemaVersion = 1; kind = 'windows76.image-worker.environment'
        operatingSystem = [ordered]@{
            version = $os.Version; build = $build; ubr = [int]$cv.UBR
            revision = ('10.0.{0}.{1}' -f $build, $cv.UBR)
            editionId = $cv.EditionID; installationType = $cv.InstallationType
            productName = $cv.ProductName; productType = [int]$os.ProductType
            architecture = 'AMD64'; preferredBuild = ($build -ge 19041 -and $build -le 19045)
        }
        powershell = [ordered]@{ version = $PSVersionTable.PSVersion.ToString(); edition = 'Desktop'; processArchitecture = 'AMD64' }
        storage = [ordered]@{ workspaceFileSystem = $workspaceDrive.DriveFormat; outputFileSystem = $outputDrive.DriveFormat }
        adk = [ordered]@{ root = $adkRoot; registryVersions = @($registryVersions); registryStatus = $registryStatus }
        tools = [ordered]@{ nativeDism = $native; adkDism = $adkDism; oscdimg = $oscdimg }
    }
    Write-NewJson 'environment.json' $environment
    $environmentHash = Get-Sha256 (Join-Path $script:Output 'environment.json')
    # Compilation intermediates, if any, stay in the owned fresh scratch directory.
    $oldTemp = $env:TEMP
    $oldTmp = $env:TMP
    try {
        $env:TEMP = Join-Path $script:Output 'scratch'
        $env:TMP = $env:TEMP
        Add-Type -TypeDefinition $script:ProcessHelper -Language CSharp
    } finally { $env:TEMP = $oldTemp; $env:TMP = $oldTmp }
    # No user-supplied command text. Relative DISM paths resolve in owned output.
    Invoke-FixedCommand 'native-help' 'nativeDism' @('/English', '/?', '/LogPath:commands\native-help.dism.log', '/ScratchDir:scratch') $native
    Invoke-FixedCommand 'native-mounted' 'nativeDism' @('/English', '/Get-MountedWimInfo', '/LogPath:commands\native-mounted.dism.log', '/ScratchDir:scratch') $native
    Invoke-FixedCommand 'adk-help' 'adkDism' @('/English', '/?', '/LogPath:commands\adk-help.dism.log', '/ScratchDir:scratch') $adkDism
    Invoke-FixedCommand 'adk-mounted' 'adkDism' @('/English', '/Get-MountedWimInfo', '/LogPath:commands\adk-mounted.dism.log', '/ScratchDir:scratch') $adkDism
    Invoke-FixedCommand 'oscdimg-help' 'oscdimg' @('/?') $oscdimg
} catch {
    Add-Blocker 'Collection failed; inspect available artifacts. No readiness claim is made.'
}

# Receipt is written last, even after a recoverable collection failure. No private
# exception stack/path dump is emitted into durable JSON.
try {
    $files = New-Object 'System.Collections.Generic.List[object]'
    $totalBytes = [long]0
    $entryCount = 0
    $fileInventoryComplete = $true
    $fileWatch = [System.Diagnostics.Stopwatch]::StartNew()
    $queue = New-Object 'System.Collections.Generic.Queue[object]'
    $queue.Enqueue(@($script:Output, 0))
    try {
        while ($queue.Count -gt 0) {
            $entry = $queue.Dequeue()
            foreach ($path in [System.IO.Directory]::EnumerateFileSystemEntries([string]$entry[0])) {
                $entryCount++
                if ($entryCount -gt 1024 -or $fileWatch.ElapsedMilliseconds -ge 30000) {
                    throw 'Final inventory entry/time limit exceeded.'
                }
                Assert-NoReparse $path
                $attributes = [System.IO.File]::GetAttributes($path)
                if (($attributes -band [System.IO.FileAttributes]::Directory) -ne 0) {
                    if ([int]$entry[1] -ge 8) { throw 'Final inventory depth limit exceeded.' }
                    $queue.Enqueue(@($path, ([int]$entry[1] + 1)))
                } else {
                    $file = New-Object System.IO.FileInfo($path)
                    $totalBytes += $file.Length
                    # Stop BEFORE hashing the first file that exceeds the byte budget.
                    if ($totalBytes -gt $script:MaxOutputBytes) { throw 'Final inventory byte limit exceeded.' }
                    $relative = $path.Substring($script:Output.Length + 1).Replace('\', '/')
                    $files.Add([ordered]@{ path = $relative; length = [long]$file.Length; sha256 = (Get-Sha256 $path) })
                }
            }
        }
    } catch {
        $fileInventoryComplete = $false
        Add-Blocker 'Final file inventory is incomplete (size, entry, depth, time, or path error).'
    }
    if ($script:Commands.Count -ne 5) { Add-Blocker 'Not all five fixed commands were recorded.' }
    if ($null -eq $environmentHash) { Add-Blocker 'environment.json identity is unavailable.' }
    $status = if ($script:Blockers.Count -eq 0) { 'PASS' } else { 'BLOCKED' }
    $receipt = [ordered]@{
        schemaVersion = 1; kind = 'windows76.image-worker.receipt'; status = $status
        environment = [ordered]@{ path = 'environment.json'; sha256 = $environmentHash }
        collector = [ordered]@{ sha256 = $sourceHash }
        runtime = [ordered]@{
            startedUtc = $startedUtc; completedUtc = [DateTime]::UtcNow.ToString('o')
            workspaceFreeBytes = $workspaceFreeBytes
            outputFreeBytes = $outputFreeBytes
        }
        limits = [ordered]@{ minimumWorkspaceFreeBytes = $script:MinWorkspaceFreeBytes; commandTimeoutSeconds = 120; rawStreamBytes = 4194304; outputTreeBytes = $script:MaxOutputBytes; dependencyEntries = $script:MaxEntries; dependencyDepth = $script:MaxDepth; binaryBytes = $script:MaxBinaryBytes }
        commands = @($script:Commands.ToArray()); blockers = @($script:Blockers.ToArray())
        fileInventoryComplete = $fileInventoryComplete
        files = @($files.ToArray() | Sort-Object { $_.path })
    }
    Write-NewJson 'receipt.json' $receipt
    Write-Output ('{0}: collector receipt written; image servicing readiness NOT tested.' -f $status)
    if ($status -eq 'PASS') { exit 0 }
    exit 2
} catch {
    Write-Error 'BLOCKED: unable to finalize collector receipt; preserve the fresh output for inspection.' -ErrorAction Continue
    exit 2
}
