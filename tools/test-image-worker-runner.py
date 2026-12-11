#!/usr/bin/env -S python3 -I
"""Source/synthetic checks plus optional executable mount-parser regressions.

Never execute the runner body, DISM, MSU extraction or WIM mutation. Source and
synthetic receipt tests are T0 only. Optional PowerShell parsing/function tests
are skipped without a runtime; host results are not native Windows 5.1 evidence.
"""
from __future__ import annotations

import base64
import copy
import hashlib
import importlib.util
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import unittest

sys.dont_write_bytecode = True
ROOT = Path(__file__).resolve().parent.parent
SCRIPT = ROOT / 'tools/run-image-worker.ps1'
SOURCE = SCRIPT.read_text(encoding='utf-8')
spec = importlib.util.spec_from_file_location('scratch_request', ROOT / 'tools/image-worker-request.py')
r = importlib.util.module_from_spec(spec)
spec.loader.exec_module(r)
ENVIRONMENT = '5af01345503dd149bbc5e91eeb65178b495b7279461bb9c50ecf1ae909da472a'
CATALOG = json.loads((ROOT / 'research/installation/updated-baseline-inputs.json').read_text())
# Public hash metadata only, not a fabricated accepted input-lock file.
LOCK_SHAPE = {'inputs': {'msu-' + p['kb'].lower(): {'sha256': p['sha256']} for p in CATALOG['packages']}}
REQUEST = r.request_for(LOCK_SHAPE, ENVIRONMENT)


def region(start: str, end: str) -> str:
    return SOURCE.split(start, 1)[1].split(end, 1)[0]


class RunnerSourceContract(unittest.TestCase):
    def test_public_interface_has_no_tool_or_command_override(self):
        params = region('param(', '\n)\n')
        self.assertEqual(re.findall(r'\[string\] \$(\w+)', params),
                         ['MediaRoot', 'WorkspaceRoot', 'ExpectedManifestSha256'])
        self.assertIn('[switch] $ExecuteScratchServicing', params)

    def test_explicit_execution_gate_precedes_all_mutation(self):
        body = SOURCE.split('# PREPARATION IS NOT EXECUTION AUTHORIZATION.', 1)[1]
        gate = body.index('Require ([bool]$ExecuteScratchServicing)')
        for action in ('Assert-Manifest', 'Assert-Worker', 'New-Object Threading.Mutex',
                       'New-Item -ItemType Directory', 'Add-Type -TypeDefinition', 'Invoke-Native'):
            self.assertLess(gate, body.index(action))

    def test_metadata_pins_match_existing_canonical_contract(self):
        objects = {'request.json': REQUEST, 'operations.json': r.operations(REQUEST),
                   'response-template.json': r.template(REQUEST)}
        for name, obj in objects.items():
            pin = re.search(r"'" + re.escape(name) + r"' = '([0-9a-f]{64})'", SOURCE)[1]
            self.assertEqual(pin, hashlib.sha256(r.b.canonical(obj)).hexdigest(), name)
        self.assertIn("'environment.json' = $script:EnvironmentPin", SOURCE)
        self.assertIn(ENVIRONMENT, SOURCE)

    def test_operations_metadata_is_never_evaluated(self):
        self.assertNotRegex(SOURCE, r'(?i)\b(?:Invoke-Expression|Start-Process|ScriptBlock::Create|cmd\.exe|powershell\.exe)\b')
        self.assertNotIn('$operation.argv', SOURCE)
        self.assertIn('operations.json is never executed', SOURCE)
        self.assertIn('CreateProcess(executable,', SOURCE)
        self.assertIn('Quote-Argument $_', SOURCE)
        self.assertIn("$Value -notmatch '[\"\\x00-\\x1f]'", SOURCE)

    def test_only_reviewed_native_dism_exact_path_hash(self):
        self.assertIn("$script:NativeDismPath = 'C:\\Windows\\system32\\dism.exe'", SOURCE)
        self.assertIn('6a2bc5111b7ea9c4c6fdca0db462187b8b9b1ef009bd2d28a2a0124e3d31b95d', SOURCE)
        invoke = region('function Invoke-Native', 'function Assert-NoWorkerPending')
        self.assertIn('$executable = $script:NativeDismPath', invoke)
        self.assertEqual(invoke.count('Assert-PinnedBinary $binary'), 2)

    def test_native_elevated_exact_windows10_amd64_ps51(self):
        worker = region('function Assert-Worker', 'function Read-MountInventory')
        for check in ('PSVersion.Major -eq 5', 'PSVersion.Minor -eq 1', "PSEdition -ceq 'Desktop'",
                      '[Environment]::Is64BitProcess', '[Environment]::Is64BitOperatingSystem',
                      "$env:PROCESSOR_ARCHITECTURE -ceq 'AMD64'", 'WindowsBuiltInRole]::Administrator',
                      '$os.Version -ceq $pin.version', '[int]$cv.UBR -eq $pin.ubr',
                      "$cv.InstallationType -ceq 'Client'", '$pin.build -le 19045'):
            self.assertIn(check, worker)

    def test_all_tool_dependency_hashes_and_signatures_are_revalidated(self):
        self.assertIn("foreach ($name in @('nativeDism', 'adkDism', 'oscdimg'))", SOURCE)
        self.assertIn('Assert-ToolSet -CheckSignature', SOURCE)
        self.assertIn("$signature.Status -eq 'Valid'", SOURCE)
        self.assertIn('O=Microsoft Corporation', SOURCE)
        self.assertIn('$actual.signerThumbprint -ceq $Binary.signature.thumbprint', SOURCE)
        self.assertIn('Tool dependency inventory additions/removals', SOURCE)
        self.assertIn('$dependencyPaths = @($tool.dependencies | ForEach-Object { $_.path })', SOURCE)
        self.assertNotIn('$tool.dependencies.path', SOURCE)
        self.assertNotIn('$tool.dependencies.Count -gt 0', SOURCE)

    def test_expand_limitation_is_explicit_and_stable(self):
        self.assertIn('expand.exe was NOT in the historical collector inventory', SOURCE)
        self.assertIn("Get-BinaryIdentity (Join-Path ([Environment]::SystemDirectory) 'expand.exe')", SOURCE)
        self.assertIn('expand_historical_collector_pin = $null', SOURCE)
        self.assertIn('expand.exe changed before extraction', SOURCE)
        self.assertIn('expand.exe changed during extraction', SOURCE)

    def test_manifest_is_pinned_exact_bounded_iso_inventory(self):
        for check in ('w76-scratch-inputs/1', '$ExpectedManifestSha256', 'Fixed contract/environment drift',
                      '[IO.DriveType]::CDRom', '$actual.Count -eq ($seen.Count + 1)',
                      'Unexpected media member', 'Duplicate/self-referencing manifest member',
                      '$inputNames.Count -eq 8', '$file.bytes -le 8589934592', '$total -le 12884901888'):
            self.assertIn(check, SOURCE)

    def test_fresh_private_fixed_ntfs_workspace_and_exclusive_runner(self):
        for check in ('[long]34359738368', "DriveFormat -ceq 'NTFS'", '[IO.DriveType]::Fixed',
                      '$drive.AvailableFreeSpace -ge $script:MinFreeBytes',
                      '-not (Test-Path -LiteralPath $script:Workspace)',
                      '$acl.SetAccessRuleProtection($true, $false)', "'S-1-5-32-544'", "'S-1-5-18'",
                      'Global\\Windows76ScratchServicingV1', 'Abandoned servicing lock'):
            self.assertIn(check, SOURCE)
        self.assertNotRegex(SOURCE, r'New-Item[^\n]*-Force')

    def test_reparse_compressed_hardlinked_owned_paths_rejected(self):
        self.assertIn('[IO.FileAttributes]::ReparsePoint', SOURCE)
        self.assertIn('[IO.FileAttributes]::Compressed -bor [IO.FileAttributes]::Encrypted', SOURCE)
        self.assertIn('GetFileInformationByHandle', SOURCE)
        self.assertIn('return info.Links == 1', SOURCE)
        self.assertIn('Assert-OwnedFile $copy', SOURCE)
        self.assertIn('Assert-OwnedFile $cab', SOURCE)
        self.assertIn('if ($script:HelperReady) { Assert-OwnedFile $path }', SOURCE)

    def test_independent_source4_export1_lzx_and_exact_wim_xml(self):
        for check in ('[IO.File]::Copy($source, $copy, $false)', "'/SourceIndex:4'", "'/Compress:max'",
                      "'/Index:1'", "'/CheckIntegrity'", "Assert-Wim $script:Candidate 1 -Exported",
                      '0x10d00', '0x00040002', '-eq 32768', '[Xml.DtdProcessing]::Prohibit',
                      "$doc.XmlResolver = $null", "'WINDOWS/ARCH' = '9'", "'WINDOWS/EDITIONID' = 'Ultimate'",
                      "'WINDOWS/VERSION/SPBUILD'] = '17514'", "$languages[0].InnerText -ceq 'en-US'"):
            self.assertIn(check, SOURCE)

    def test_exact_seven_packages_and_cab_selection_by_hash(self):
        self.assertIn('for ($i = 0; $i -lt 7; $i++)', SOURCE)
        self.assertIn('$pkg = $script:Request.packages[$i]', SOURCE)
        self.assertIn("@('-F:*.cab', $msu, $extract) -Expand", SOURCE)
        self.assertIn('$hash -ceq $pkg.cab_sha256', SOURCE)
        self.assertIn('$cabMatches.Count -eq 1', SOURCE)
        self.assertIn("-notmatch '(?i)WSUSSCAN'", SOURCE)
        self.assertIn("('/PackageName:' + $pkg.primary_identity)", SOURCE)

    def test_all_dism_calls_log_scratch_english_no_restart(self):
        invoke = region('function Invoke-Native', 'function Assert-NoWorkerPending')
        for option in ("@('/English')", "'/ScratchDir:'", "'/LogPath:'"):
            self.assertIn(option, invoke)
        self.assertIn("'/NoRestart'", SOURCE)
        self.assertNotIn("'/Quiet'", SOURCE)

    def test_capture_reuses_suspended_job_handle_limits_not_mount_walk(self):
        self.assertLess(SOURCE.index('AssignProcessToJobObject(job, process.Process)'),
                        SOURCE.index('ResumeThread(process.Thread)'))
        self.assertIn('JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE', SOURCE)
        self.assertIn('Cannot restrict inherited handles', SOURCE)
        self.assertIn('7200000, 16777216, 536870912', SOURCE)
        self.assertIn('TreeOverLimit(directory,', SOURCE)
        self.assertIn('$script:Evidence,\n        (Join-Path', SOURCE)
        self.assertNotIn('Get-TreeFiles $script:Mount', SOURCE)
        self.assertIn('Directory.GetParent(directory).FullName, "scratch"', SOURCE)

    def test_real_exit3010_and_capture_failure_never_pass(self):
        invoke = region('function Invoke-Native', 'function Assert-NoWorkerPending')
        self.assertLess(invoke.index('$script:Current.exit_code = $result.ExitCode'), invoke.index('Note-Operation'))
        self.assertIn("if (-not $complete) { 'BLOCKED' }", invoke)
        self.assertIn("$result.ExitCode -eq 3010) { 'BLOCKED' }", invoke)
        self.assertIn('if ($add.exit_code -eq 3010)', SOURCE)
        self.assertIn('stop and preserve owned mount', SOURCE)

    def test_after_primary_diagnostics_precede_add_failure_stop(self):
        package_loop = region('$add = Invoke-Native', '# Conservative contract:')
        self.assertLess(package_loop.index("('after-' + $kb)"), package_loop.index("if ($addRow.status -cne 'PASS')"))
        self.assertLess(package_loop.index("('primary-' + $kb)"), package_loop.index("if ($addRow.status -cne 'PASS')"))
        self.assertIn('Get-InventoryDelta $before $after', package_loop)
        self.assertIn('Assert-InventorySafe $after $installed', package_loop)
        self.assertIn('pending.xml', package_loop)

    def test_no_pending_commit_or_superseded_primary_equivalence(self):
        safety = region('function Assert-InventorySafe', 'function Get-InventoryDelta')
        self.assertIn("$_ -like '*Pending*'", safety)
        self.assertIn("$Inventory[$identity] -cne 'Installed'", safety)
        body = SOURCE.split('# PREPARATION IS NOT EXECUTION AUTHORIZATION.', 1)[1]
        self.assertLess(body.index('Assert-InventorySafe $after @($script:Request.packages.primary_identity)'),
                        body.index("Invoke-Native 'commit'"))
        self.assertIn('Exact primary Superseded/Absent/Unknown', body)

    def test_response_primary_states_are_schema_normalized(self):
        normalize = region('function Set-PrimaryState', 'function Read-Primary')
        self.assertIn("@('Installed', 'Install Pending', 'Superseded', 'Absent', 'Unknown')", normalize)
        self.assertIn("else { 'Unknown' }", normalize)
        self.assertIn('Require $allowed', normalize)
        self.assertIn('Set-PrimaryState $i $state', SOURCE)
        self.assertIn('Set-PrimaryState $i (Read-Primary', SOURCE)

    def test_commit_reopen_exact_primaries_before_readonly_discard(self):
        body = SOURCE.split('# Conservative contract:', 1)[1]
        names = ["Invoke-Native 'commit'", "Invoke-Native 'committed-inventory'", "Invoke-Native 'reopen'",
                 "Invoke-Native 'reopened-packages'", "Invoke-Native ('reopened-'", "Invoke-Native 'close-readonly'",
                 "Invoke-Native 'mount-inventory'", "Invoke-Hash 'hash-source-after'", "Invoke-Hash 'hash-candidate'"]
        offsets = [body.index(name) for name in names]
        self.assertEqual(offsets, sorted(offsets))
        self.assertIn("'/ReadOnly'", body)
        self.assertIn("'/Discard'", body)
        self.assertIn("$script:Response.outcome = 'CANDIDATE'", body)

    def test_failures_preserve_mounts_without_unrelated_cleanup(self):
        failure = region("    Write-Error ('STOP:", '\nexit $exit')
        self.assertNotIn("'/Discard'", failure)
        self.assertNotRegex(SOURCE, r'(?i)/(?:Cleanup-Wim|Cleanup-Mountpoints|ResetBase|IgnoreCheck|PreventPending|Apply-Image)\b')
        self.assertNotRegex(SOURCE, r'(?i)\b(?:Remove-Item|Restart-Computer|Stop-Computer|Set-ItemProperty|reg\.exe|bcdboot|diskpart)\b')
        self.assertIn("$script:Response.recovery = 'manual-review'", SOURCE)
        self.assertIn("$script:Evidence -and [IO.Directory]::Exists($script:Evidence)", SOURCE)

    def test_evidence_export_excludes_wim_cabs_mount_and_self_hash(self):
        self.assertIn("$script:Evidence = Join-Path $script:Workspace 'evidence'", SOURCE)
        self.assertIn("Write-NewJson 'response.json' $script:Response", SOURCE)
        self.assertIn('$file.Length -le 134217728', SOURCE)
        self.assertNotIn("Add-Artifact 'response.json'", SOURCE)
        self.assertNotIn("Add-Artifact 'candidate.wim'", SOURCE)
        self.assertNotIn('$script:Response.runtime_acceptance =', SOURCE)
        self.assertNotIn("$script:Response.outcome = 'FINALIZATION REQUIRED'", SOURCE)

    def test_mount_parser_avoids_automatic_matches_and_fails_closed(self):
        parser = region('function Read-MountInventory', 'function Read-PackageInventory')
        self.assertIn('$mountMatches = [regex]::Matches', parser)
        self.assertIn('[regex]::IsMatch', parser)
        self.assertIn('return ,$paths', parser)
        self.assertIn('$mountLabels.Count -eq $mountMatches.Count', parser)
        self.assertIn('Conflicting mounted-image inventory', parser)
        self.assertNotRegex(SOURCE, re.compile(r'\$matches\s*(?:\+?=)', re.I))

    def test_successful_dism_descendants_survive_only_complete_zero_exit(self):
        helper = region('$script:ProcessHelper =', "\n'@")
        self.assertIn('bool preserveSuccessfulDescendants', helper)
        self.assertIn('if (result.TimedOut || result.OutputLimitExceeded) { Close(ref job); }', helper)
        self.assertIn('preserveSuccessfulDescendants && result.ExitCode == 0', helper)
        self.assertIn('!result.TimedOut && !result.OutputLimitExceeded && !result.CaptureIncomplete', helper)
        self.assertIn('limits.Basic.Flags = 0;', helper)
        self.assertIn('result.SuccessfulDescendantsPreserved = true', helper)
        self.assertIn('(-not [bool]$Expand)', SOURCE)
        self.assertNotIn('BREAKAWAY_OK', helper)
        self.assertNotIn('TerminateJobObject', SOURCE)

    @unittest.skipUnless(sys.platform == 'win32' and (shutil.which('powershell') or shutil.which('pwsh')),
                         'Windows PowerShell/job runtime unavailable; process-lifetime execution NOT RUN')
    def test_executable_process_lifetime(self):
        executable = shutil.which('powershell') or shutil.which('pwsh')
        result = subprocess.run([executable, '-NoLogo', '-NoProfile', '-NonInteractive', '-File',
                                 str(ROOT / 'tools/test-image-worker-process-lifetime.ps1'),
                                 '-RunnerPath', str(SCRIPT)], cwd=ROOT, capture_output=True, timeout=180, check=False)
        output = result.stdout.decode(errors='replace') + result.stderr.decode(errors='replace')
        self.assertEqual(result.returncode, 0, output)
        self.assertIn('PASS 5 executable process-lifetime cases', output)

    @unittest.skipUnless(shutil.which('powershell') or shutil.which('pwsh'),
                         'PowerShell runtime unavailable; executable mount-parser regressions NOT RUN')
    def test_executable_mount_inventory_regressions(self):
        executable = shutil.which('powershell') or shutil.which('pwsh')
        result = subprocess.run([executable, '-NoLogo', '-NoProfile', '-NonInteractive', '-File',
                                 str(ROOT / 'tools/test-image-worker-mount-inventory.ps1'),
                                 '-RunnerPath', str(SCRIPT)], cwd=ROOT, capture_output=True, timeout=60, check=False)
        output = result.stdout.decode(errors='replace') + result.stderr.decode(errors='replace')
        self.assertEqual(result.returncode, 0, output)
        self.assertIn('PASS 17 executable mount-parser/audit cases', output)

    @unittest.skipUnless(shutil.which('powershell') or shutil.which('pwsh'),
                         'PowerShell parser unavailable; native Windows execution NOT RUN')
    def test_optional_parse_only(self):
        executable = shutil.which('powershell') or shutil.which('pwsh')
        escaped = str(SCRIPT).replace("'", "''")
        command = ("$tokens=$null; $errors=$null; "
                   f"$null=[System.Management.Automation.Language.Parser]::ParseFile('{escaped}',[ref]$tokens,[ref]$errors); "
                   "if ($errors.Count) { $errors | ForEach-Object { $_.ToString() }; exit 1 }; exit 0")
        encoded = base64.b64encode(command.encode('utf-16-le')).decode('ascii')
        result = subprocess.run([executable, '-NoLogo', '-NoProfile', '-NonInteractive', '-EncodedCommand', encoded],
                                capture_output=True, timeout=30, check=False)
        self.assertEqual(result.returncode, 0, result.stdout.decode(errors='replace') + result.stderr.decode(errors='replace'))


class SyntheticPreservationReceipts(unittest.TestCase):
    """Exercise the EXISTING validator, not a simulation of native DISM behavior."""
    def receipt(self, state, exit_code=0):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        evidence = Path(tmp.name)
        raw = b'SYNTHETIC receipt evidence; NOT Windows execution\n'
        (evidence / 'synthetic.log').write_bytes(raw)
        response = copy.deepcopy(r.template(REQUEST))
        response.update(worker_environment_sha256=ENVIRONMENT, outcome='BLOCKED',
                        source_before_sha256=REQUEST['source']['sha256'],
                        source_after_sha256=REQUEST['source']['sha256'], mounted_images_remaining=1,
                        finalization='REQUIRED' if exit_code == 3010 or state == 'Install Pending' else 'NOT RUN',
                        recovery='manual-review')
        response['artifacts'] = [{'id': 'synthetic', 'path': 'synthetic.log', 'bytes': len(raw),
                                  'sha256': hashlib.sha256(raw).hexdigest()}]
        stopped = False
        for row in response['operations']:
            if row['id'] == 'add-KB3020369':
                row.update(status='BLOCKED' if exit_code == 3010 else 'PASS', exit_code=exit_code, log_refs=['synthetic'])
                stopped = True
            elif row['id'] in ('after-KB3020369', 'primary-KB3020369', 'mount-inventory', 'hash-source-after'):
                row.update(status='BLOCKED' if row['id'] == 'primary-KB3020369' else 'PASS',
                           exit_code=0, log_refs=['synthetic'])
            elif not stopped:
                row.update(status='PASS', exit_code=0, log_refs=['synthetic'])
        response['packages'][0]['state'] = state
        return response, evidence

    def test_exit3010_pending_preservation_validates_without_candidate(self):
        response, evidence = self.receipt('Install Pending', 3010)
        self.assertEqual(r.validate_response(response, REQUEST, evidence), 'BLOCKED')

    def test_zero_exit_pending_preservation_validates(self):
        response, evidence = self.receipt('Install Pending')
        self.assertEqual(r.validate_response(response, REQUEST, evidence), 'BLOCKED')

    def test_superseded_and_normalized_unknown_preservation_validate(self):
        for state in ('Superseded', 'Unknown', 'Absent'):
            response, evidence = self.receipt(state)
            with self.subTest(state=state):
                self.assertEqual(r.validate_response(response, REQUEST, evidence), 'BLOCKED')

    def test_unmapped_staged_or_uninstall_pending_is_rejected(self):
        for state in ('Staged', 'Uninstall Pending'):
            response, evidence = self.receipt(state)
            with self.subTest(state=state), self.assertRaises(ValueError):
                r.validate_response(response, REQUEST, evidence)

    def test_mutation_or_commit_after_stop_is_rejected(self):
        for name in ('add-KB3125574', 'commit'):
            response, evidence = self.receipt('Install Pending', 3010)
            row = next(row for row in response['operations'] if row['id'] == name)
            row.update(status='PASS', exit_code=0, log_refs=['synthetic'])
            with self.subTest(operation=name), self.assertRaises(ValueError):
                r.validate_response(response, REQUEST, evidence)

    def test_failed_preservation_cannot_be_promoted_to_candidate(self):
        response, evidence = self.receipt('Installed')
        response['outcome'] = 'CANDIDATE'
        with self.assertRaises(ValueError):
            r.validate_response(response, REQUEST, evidence)


if __name__ == '__main__':
    unittest.main(verbosity=2)
