#!/usr/bin/env python3
"""Focused SOURCE-CONTRACT tests, not execution tests of Windows/PowerShell.

Run: python3 -I tools/test-image-worker-collector.py
The optional PowerShell parser test parses only; it never invokes the collector,
DISM, Oscdimg, installation, or servicing. Passing these checks is T0 static
evidence ONLY. A native elevated Windows 10 PowerShell 5.1 test remains NOT RUN.
"""

from __future__ import annotations

import base64
from pathlib import Path
import re
import shutil
import subprocess
import unittest


SCRIPT = Path(__file__).resolve().with_name("collect-image-worker.ps1")
SOURCE = SCRIPT.read_text(encoding="utf-8")


def region(start: str, end: str) -> str:
    return SOURCE.split(start, 1)[1].split(end, 1)[0]


COMMANDS = re.findall(
    r"^    Invoke-FixedCommand '([^']+)' '([^']+)' @\(([^\n]+)\) \$(\w+)$",
    SOURCE,
    re.MULTILINE,
)


class CollectorSourceContract(unittest.TestCase):
    def test_only_two_public_parameters_no_tool_override(self) -> None:
        parameters = region("param(", "\n)\n")
        self.assertEqual(re.findall(r"\[string\] \$(\w+)", parameters),
                         ["OutputDirectory", "WorkspaceRoot"])
        self.assertNotIn("$AdkRoot", parameters)

    def test_requires_native_elevated_desktop_powershell_51(self) -> None:
        preflight = region("# Fail closed before", "$startedUtc =")
        for gate in ("PSVersion.Major -ne 5", "PSVersion.Minor -ne 1",
                     "PSEdition -ne 'Desktop'", "[Environment]::Is64BitProcess",
                     "[Environment]::Is64BitOperatingSystem", "::Administrator",
                     "Win32_Processor -Property Architecture", "Architecture -ne 9"):
            self.assertIn(gate, preflight)

    def test_windows_11_and_server_are_rejected_not_just_product_name(self) -> None:
        preflight = region("# Fail closed before", "$startedUtc =")
        for gate in ("$os.ProductType -ne 1", "$build -ge 22000",
                     "$knownWindows10Builds -notcontains $build",
                     "[int]$cv.CurrentBuildNumber -ne $build",
                     "$cv.InstallationType -ne 'Client'"):
            self.assertIn(gate, preflight)
        builds = region("$knownWindows10Builds = @(", ")")
        self.assertEqual([int(x) for x in re.findall(r"\d+", builds)],
                         [10240, 10586, 14393, 15063, 16299, 17134, 17763,
                          18362, 18363, 19041, 19042, 19043, 19044, 19045])

    def test_fresh_output_reparse_preflight_before_creation(self) -> None:
        preflight = region("# Fail closed before", "$startedUtc =")
        create = preflight.index("New-Item -ItemType Directory -Path $script:Output")
        for guard in ("Assert-NoReparse $script:Output",
                      "OutputDirectory must not already exist.",
                      "OutputDirectory parent must exist.",
                      "OutputDirectory appeared during preflight."):
            self.assertLess(preflight.index(guard), create)
        self.assertNotRegex(SOURCE, r"New-Item[^\n]*-Force")

    def test_path_and_volume_guards(self) -> None:
        paths = region("function Get-LocalPath", "function Get-Sha256")
        for gate in ("'^[A-Za-z]:\\\\'", "Substring(2).Contains(':')",
                     "FileAttributes]::ReparsePoint", "GetParent($current)",
                     "catch [System.IO.FileNotFoundException]",
                     "catch [System.IO.DirectoryNotFoundException]",
                     "DriveType]::Fixed", "DriveFormat -ne 'NTFS'"):
            self.assertIn(gate, paths)
        self.assertIn("$script:Output.StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase)", SOURCE)

    def test_scratch_space_has_explicit_32_gib_threshold_and_receipt(self) -> None:
        self.assertIn("$script:MinWorkspaceFreeBytes = [long]34359738368", SOURCE)
        self.assertIn("$workspaceFreeBytes -lt $script:MinWorkspaceFreeBytes", SOURCE)
        self.assertIn("minimumWorkspaceFreeBytes = $script:MinWorkspaceFreeBytes", SOURCE)
        self.assertIn("workspaceFreeBytes = $workspaceFreeBytes", SOURCE)

    def test_executables_only_at_fixed_native_and_adk_amd64_locations(self) -> None:
        self.assertIn("[Environment]::SystemDirectory", SOURCE)
        self.assertIn("[Environment+SpecialFolder]::ProgramFilesX86", SOURCE)
        for path in ("Windows Kits\\10\\Assessment and Deployment Kit\\Deployment Tools",
                     "amd64\\DISM\\dism.exe", "amd64\\Oscdimg\\oscdimg.exe"):
            self.assertIn(path, SOURCE)
        self.assertNotRegex(SOURCE, r"\$env:(?:ProgramFiles|SystemRoot|windir)")

    def test_fixed_five_command_allowlist(self) -> None:
        self.assertEqual([(c[0], c[1], c[3]) for c in COMMANDS], [
            ("native-help", "nativeDism", "native"),
            ("native-mounted", "nativeDism", "native"),
            ("adk-help", "adkDism", "adkDism"),
            ("adk-mounted", "adkDism", "adkDism"),
            ("oscdimg-help", "oscdimg", "oscdimg"),
        ])
        for command_id, tool, text, _identity in COMMANDS:
            args = re.findall(r"'([^']*)'", text)
            self.assertEqual(text, ", ".join("'" + arg + "'" for arg in args))
            if tool == "oscdimg":
                self.assertEqual(args, ["/?"])
            else:
                owned = [f"/LogPath:commands\\{command_id}.dism.log", "/ScratchDir:scratch"]
                expected = (["/English", *owned, "/?"] if command_id.endswith("help") else
                            ["/English", "/Get-MountedWimInfo", *owned])
                self.assertEqual(args, expected)

    def test_dism_help_question_mark_must_be_last(self) -> None:
        help_commands = [(id, re.findall(r"'([^']*)'", args))
                         for id, tool, args, _ in COMMANDS if tool != "oscdimg" and id.endswith("-help")]
        self.assertEqual([id for id, _ in help_commands], ["native-help", "adk-help"])
        for id, args in help_commands:
            with self.subTest(command=id):
                self.assertEqual(args[-1], "/?")
                self.assertEqual(args.count("/?"), 1)
                self.assertIn(f"/LogPath:commands\\{id}.dism.log", args[:-1])
                self.assertIn("/ScratchDir:scratch", args[:-1])

    def test_no_image_servicing_online_inventory_or_shell_execution(self) -> None:
        arguments = " ".join(c[2] for c in COMMANDS)
        for prohibited in ("/Online", "/Get-CurrentEdition", "/Mount-Image",
                           "/Unmount-Image", "/Apply-Image", "/Cleanup-Image",
                           "/Add-Package", "/Capture-Image", "/Commit"):
            self.assertNotIn(prohibited.lower(), arguments.lower())
        code = re.sub(r"<#.*?#>", "", SOURCE, flags=re.DOTALL)
        code = re.sub(r"(?m)^\s*#.*$", "", code)
        self.assertNotRegex(code, r"(?i)\b(?:Start-Process|Invoke-Expression|cmd\.exe|taskkill\.exe)\b")
        self.assertIn("environment, directory, ref startup, out process", code)
        self.assertIn("$script:Output, (Join-Path $script:Output $record.stdout)", code)
        self.assertIn("0x08080404", code)

    def test_hashes_are_identity_not_signature_trust(self) -> None:
        binary = region("function Get-BinaryIdentity", "function Get-DependencyPaths")
        self.assertIn("sha256 = $null; signature = $null; executionEligible = $false", binary)
        self.assertLess(binary.index("if (-not [System.IO.File]::Exists($Path))"),
                        binary.index("$record.sha256 = Get-Sha256 $Path"))
        self.assertIn("Get-AuthenticodeSignature -LiteralPath $Path", binary)
        self.assertIn("$signature.Status -eq 'Valid'", binary)
        self.assertIn("O=Microsoft Corporation", binary)
        for field in ("statusMessage", "subject", "issuer", "thumbprint", "serialNumber",
                      "notBeforeUtc", "notAfterUtc"):
            self.assertIn(field, binary)
        self.assertIn("Binary changed during identity collection.", binary)
        invoke = region("function Invoke-FixedCommand", "# Fail closed before")
        self.assertIn("foreach ($binary in @($Identity) + @($Identity.dependencies))", invoke)
        self.assertIn("(Get-Sha256 $binary.path) -ne $binary.sha256", invoke)

    def test_bounded_dependency_walk_does_not_follow_reparse_entries(self) -> None:
        walk = region("function Get-DependencyPaths", "function Get-ToolIdentity")
        for guard in ("$count -gt $script:MaxEntries", "$entry[1] -ge $script:MaxDepth",
                      "FileAttributes]::ReparsePoint", "Sort-Object -CaseSensitive"):
            self.assertIn(guard, walk)
        self.assertIn("$script:MaxEntries = 512", SOURCE)
        self.assertIn("$script:MaxDepth = 4", SOURCE)
        self.assertIn("$script:MaxBinaryBytes = 134217728", SOURCE)
        self.assertIn("$file.Length -gt $script:MaxBinaryBytes", SOURCE)

    def test_process_time_output_and_descendants_are_bounded(self) -> None:
        helper = region("$script:ProcessHelper = @'", "\n'@")
        for guard in ("FileMode.CreateNew", "new byte[8192]", "maximum - written",
                      "watch.ElapsedMilliseconds >= timeoutMs", "TreeOverLimit(directory, treeLimit",
                      "JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE", "AssignProcessToJobObject",
                      "Close(ref job)", "Task.WaitAll", "CaptureIncomplete",
                      "CREATE_SUSPENDED", "ResumeThread(process.Thread)",
                      "PROC_THREAD", "UpdateProcThreadAttribute"):
            if guard == "PROC_THREAD":
                self.assertIn("new IntPtr(0x20002)", helper)
            else:
                self.assertIn(guard, helper)
        self.assertLess(helper.index("AssignProcessToJobObject(job, process.Process)"),
                        helper.index("ResumeThread(process.Thread)"))
        self.assertIn("120000, 4194304, $script:MaxOutputBytes", SOURCE)
        self.assertIn('"\\0TEMP=" + scratch + "\\0TMP=" + scratch', helper)
        self.assertIn('Minimal environment: no inherited user secrets', helper)
        self.assertIn('if (++count > 1024', helper)
        self.assertIn('entry.Value >= 8', helper)

    def test_nonzero_oscdimg_help_preserved_not_normalized(self) -> None:
        invoke = region("function Invoke-FixedCommand", "# Fail closed before")
        self.assertIn("$record.exitCode = $result.ExitCode", invoke)
        self.assertIn("$Id -eq 'oscdimg-help'", invoke)
        self.assertIn("$result.ExitCode -ge 1 -and $result.ExitCode -le 255", invoke)
        self.assertIn("\\bOSCDIMG\\b", invoke)
        self.assertIn("usage\\s*:", invoke)
        self.assertIn("'NONZERO_HELP_OBSERVED'", invoke)
        self.assertIn("'UNSUCCESSFUL_OR_INCOMPLETE'", invoke)
        self.assertNotIn("$record.exitCode = 0", invoke)

    def test_exact_json_bytes_and_no_bom_fresh_create(self) -> None:
        self.assertIn("New-Object System.Text.UTF8Encoding($false)", SOURCE)
        write = region("function Write-NewText", "function Get-BinaryIdentity")
        self.assertIn("FileMode]::CreateNew", write)
        self.assertIn('($json -replace "`r`n", "`n") + "`n"', write)
        self.assertIn("Write-NewJson 'environment.json' $environment\n"
                      "    $environmentHash = Get-Sha256 (Join-Path $script:Output 'environment.json')", SOURCE)

    def test_environment_identity_excludes_run_specific_and_private_data(self) -> None:
        environment = region("$environment = [ordered]@{", "Write-NewJson 'environment.json'")
        for forbidden in ("$startedUtc", "$script:Output", "$workspace", "FreeBytes",
                          "UtcNow", "$PSCommandPath", "$env:"):
            self.assertNotIn(forbidden, environment.replace("$workspaceDrive.DriveFormat", "NTFS"))
        self.assertIn("revision = ('10.0.{0}.{1}' -f $build, $cv.UBR)", environment)
        self.assertIn("preferredBuild = ($build -ge 19041 -and $build -le 19045)", environment)
        self.assertIn("kind = 'windows76.image-worker.environment'", environment)

    def test_receipt_hashes_all_fresh_files_and_source_not_self(self) -> None:
        finalize = region("# Receipt is written last", "\n} catch {\n    Write-Error 'BLOCKED: unable")
        self.assertIn("Directory]::EnumerateFileSystemEntries", finalize)
        self.assertIn("sha256 = (Get-Sha256 $path)", finalize)
        self.assertIn("$entryCount -gt 1024 -or $fileWatch.ElapsedMilliseconds -ge 30000", finalize)
        self.assertLess(finalize.index("$totalBytes -gt $script:MaxOutputBytes"),
                        finalize.index("Get-Sha256 $path"))
        self.assertIn("fileInventoryComplete = $fileInventoryComplete", finalize)
        self.assertIn("collector = [ordered]@{ sha256 = $sourceHash }", finalize)
        self.assertLess(finalize.index("$files.Add("), finalize.index("Write-NewJson 'receipt.json'"))
        self.assertNotIn("Get-Sha256 (Join-Path $script:Output 'receipt.json')", finalize)
        self.assertIn("$sourceHash = Get-Sha256 $PSCommandPath", SOURCE)
        self.assertIn("Write-NewText 'source-script.sha256'", SOURCE)

    def test_blocked_is_nonzero_and_no_partial_readiness_success(self) -> None:
        finalize = region("# Receipt is written last", "\n} catch {\n    Write-Error 'BLOCKED: unable")
        self.assertIn("$script:Commands.Count -ne 5", finalize)
        self.assertIn("$null -eq $environmentHash", finalize)
        self.assertIn("if ($status -eq 'PASS') { exit 0 }\n    exit 2", finalize)
        self.assertIn("'PASS' } else { 'BLOCKED' }", finalize)

    def test_no_deliberate_networking_host_user_or_full_registry_dump(self) -> None:
        self.assertNotRegex(SOURCE, r"(?i)\b(?:Invoke-WebRequest|Invoke-RestMethod|WebClient|"
                            r"HttpClient|Start-BitsTransfer|DownloadFile|Get-Credential)\b")
        self.assertNotRegex(SOURCE, r"(?i)\$env:(?:USERNAME|USERPROFILE|COMPUTERNAME|USERDOMAIN)")
        self.assertNotRegex(SOURCE, r"(?i)\b(?:Win32_ComputerSystem|Win32_BIOS|Get-NetAdapter|Get-LocalUser)\b")
        registry = region("function Get-AdkRegistryVersions", "# The helper invokes exactly")
        self.assertIn("$count -gt 2048", registry)
        self.assertIn("$key.GetValue('DisplayVersion', $null)", registry)
        self.assertNotIn("InstallLocation", registry)
        self.assertIn("may consult certificate revocation services", SOURCE)

    def test_truthful_limits_and_sensitive_raw_artifact_warning(self) -> None:
        for disclaimer in ("Native Windows execution is required", "not image readiness",
                           "security clearance", "Keep output private", "not subject to the child-process timeout"):
            self.assertIn(disclaimer, SOURCE)

    @unittest.skipUnless(shutil.which("powershell") or shutil.which("pwsh"),
                         "PowerShell parser unavailable; native Windows collector NOT RUN")
    def test_optional_parse_only_no_collector_execution(self) -> None:
        executable = shutil.which("powershell") or shutil.which("pwsh")
        escaped = str(SCRIPT).replace("'", "''")
        parse = (
            "$tokens = $null; $errors = $null; "
            f"$null = [System.Management.Automation.Language.Parser]::ParseFile('{escaped}', "
            "[ref]$tokens, [ref]$errors); "
            "if ($errors.Count -gt 0) { $errors | ForEach-Object { $_.ToString() }; exit 1 }; exit 0"
        )
        encoded = base64.b64encode(parse.encode("utf-16-le")).decode("ascii")
        result = subprocess.run([executable, "-NoLogo", "-NoProfile", "-NonInteractive",
                                 "-EncodedCommand", encoded], capture_output=True,
                                timeout=30, check=False)
        self.assertEqual(result.returncode, 0, result.stdout.decode(errors="replace") +
                         result.stderr.decode(errors="replace"))


if __name__ == "__main__":
    unittest.main(verbosity=2)
