# M6.2-A.1 — corrected collector rerun

Narrow correction on `m6/image-builder`: DISM requires `/?` **last**. Only the
native-help/adk-help argument order, independent verifier contract and regression
fixtures change. All owned LogPath/ScratchDir, zero-exit, signature/dependency,
process/timeout/output checks remain strict. No reinstall, VM recreation or WIM
servicing. [Results/evidence](../reports/2026-12-11-m6-collector-help-fix.md).

**Follow-up:** both archives are now independently byte/contract reviewed; identity-b passes, but VBox lifecycle evidence fails normal shutdown. Do not overwrite/rerun identity-b: use [one-boot lifecycle recovery and identity-c](image-worker-lifecycle-recovery.md). [Acceptance decision](../reports/2026-12-11-m6-worker-acceptance.md).

## Evidence to preserve

Keep `C:\W76\Worker\identity-a` **unchanged**, including failed help output,
old script/hash and exit2 receipt. Old collector SHA256:
`6d9221f83211d67df581c5ce7023ad75e271d81002de2338f04ce036910b5460`.
The corrected collector SHA256 is:
`2446ac3a64373428a7437f1f1103d7077682bbd3c863fee8d3ad8c05b1b6965a`.
Use **identity-b**, never overwrite/relabel identity-a. The corrected verifier
accepts only the new command contract; preserve the old receipt for historical
review with its original verifier revision, not by editing receipt arguments.
No supplied exported receipts have yet been independently verified.

## Restore/check Worker isolation — maintainer only

Maintainer reports temporary **Worker NAT** for ADK acquisition and process-only
RemoteSigned for running the owned collector. These are historical setup actions,
not a reason to leave networking or policy changes enabled for servicing. Do not
repeat acquisition/install or enable NAT for this rerun. Process-scoped policy
expires with that PowerShell process; no LocalMachine/CurrentUser policy change,
Bypass/Unrestricted or signature suppression is needed.

Read-only profile inspection in this checkpoint observed Worker powered off,
nic1..nic8=none, **clipboard/dragdrop bidirectional and the broad Windows76-transfer
share still present**. NIC isolation alone is not full isolation. No settings were
changed by the agent. While Worker is powered off, maintainer restores only it:

```bash
VBoxManage modifyvm Windows76-WORKER \
  --nic1 none --nic2 none --nic3 none --nic4 none \
  --nic5 none --nic6 none --nic7 none --nic8 none \
  --clipboard-mode disabled --clipboard-file-transfers disabled --drag-and-drop disabled
# Remove only this VM's mapping, not its host data or another VM's shares:
VBoxManage sharedfolder remove Windows76-WORKER --name Windows76-transfer
```

If the broad mapping has already been removed, omit that removal; stop on any
unexpected configuration. Never touch GRAPHICS-LAB/REFERENCE/APP-LAB.

## Transfer only the corrected collector

From the trusted checkout, create one new minimal read-only transfer directory
and one new empty export directory (fail if they already exist):

```bash
mkdir -m 700 build/m6/collector-fix-transfer-b build/m6/collector-fix-export-b
cp tools/collect-image-worker.ps1 build/m6/collector-fix-transfer-b/
sha256sum build/m6/collector-fix-transfer-b/collect-image-worker.ps1
VBoxManage sharedfolder add Windows76-WORKER --name W76COLLECTOR \
  --hostpath "$PWD/build/m6/collector-fix-transfer-b" --readonly
VBoxManage sharedfolder modify Windows76-WORKER --name W76COLLECTOR \
  --readonly true --automount false --auto-mount-point '' --symlink-policy forbidden
VBoxManage sharedfolder add Windows76-WORKER --name W76EXPORTB \
  --hostpath "$PWD/build/m6/collector-fix-export-b"
VBoxManage sharedfolder modify Windows76-WORKER --name W76EXPORTB \
  --readonly false --automount false --auto-mount-point '' --symlink-policy forbidden
VBoxManage startvm Windows76-WORKER --type gui
```

Reuses already working Guest Additions, no new installer/media. The export share
is narrowly writable only for this collection and removed after shutdown. No
whole home/repo/ADK layout/binaries are copied to Worker. If sharing fails, preserve
the failure; do not weaken security or reinstall Windows/ADK.

## Execute identity-b — native elevated Windows PowerShell5.1

Use a **new** elevated native PS5.1 process. Keep scripts separate from receipt
output, preserve the old script, and require exact hash before parsing/execution:

```powershell
$src = '\\VBOXSVR\W76COLLECTOR\collect-image-worker.ps1'
$dst = 'C:\W76\Worker\collect-image-worker-b.ps1'
$expected = '2446ac3a64373428a7437f1f1103d7077682bbd3c863fee8d3ad8c05b1b6965a'
if (Test-Path -LiteralPath C:\W76\Worker\identity-b) { throw 'Preserve existing identity-b; do not overwrite' }
[IO.File]::Copy($src, $dst, $false)
if ((Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash.ToLowerInvariant() -ne $expected) { throw 'Collector hash mismatch' }
$tokens = $null; $errors = $null
[void][Management.Automation.Language.Parser]::ParseFile($dst, [ref]$tokens, [ref]$errors)
if ($errors.Count) { $errors | Format-List; throw 'Parser failed' }
Get-ExecutionPolicy -List
# Only the reviewed process-scoped policy used for this owned script:
Set-ExecutionPolicy -Scope Process -ExecutionPolicy RemoteSigned -Force
& $dst -WorkspaceRoot C:\W76\Worker -OutputDirectory C:\W76\Worker\identity-b
$code = $LASTEXITCODE
"COLLECTOR_EXIT=$code"
# Retain output even if BLOCKED; do not retry into the same directory.
```

Honor overriding Group Policy/AllSigned restrictions: if RemoteSigned does not
permit execution, stop for signing/policy review. Do not Unblock-File or choose
Bypass to conceal a failure. Expected corrected result is all five commands PASS,
both DISM help exits0, mounted exits0, and recognizable oscdimg usage exit1 remains
an observation. **Expected is not observed**: corrected native execution NOT RUN.

Export identity-b even if BLOCKED, with exclusive ZIP creation/copy:

```powershell
Add-Type -AssemblyName System.IO.Compression.FileSystem
[IO.Compression.ZipFile]::CreateFromDirectory('C:\W76\Worker\identity-b', 'C:\W76\Worker\IDENTITY-B.ZIP', [IO.Compression.CompressionLevel]::Optimal, $false)
[IO.File]::Copy('C:\W76\Worker\IDENTITY-B.ZIP', '\\VBOXSVR\W76EXPORTB\IDENTITY-B.ZIP', $false)
# Close the collecting PowerShell process when finished (process policy expires).
# Use Windows Start > Shut down normally; no save-state/poweroff/reset.
```

## Export verification and final isolation gate

After actual normal shutdown, retain current VBox.log/poweroff/config and a truthful
maintainer observation in a fresh directory, as in the VirtualBox setup handoff.
Then remove just the two temporary Worker mappings:

```bash
VBoxManage sharedfolder remove Windows76-WORKER --name W76COLLECTOR
VBoxManage sharedfolder remove Windows76-WORKER --name W76EXPORTB
mkdir -m 700 build/m6/collector-fix-isolation-b
VBoxManage showvminfo Windows76-WORKER --machinereadable \
  > build/m6/collector-fix-isolation-b/worker.txt
VBoxManage showvminfo Windows76-WORKER --log 0 \
  > build/m6/collector-fix-isolation-b/VBox.log
```

**Before servicing**, review actual new profile: poweroff/normal-shutdown evidence,
nic1..8=none, clipboard=disabled, draganddrop=disabled, no shared-folder mappings
or unexpected passthrough/storage. Restore/verify—not assume—after temporary NAT
and transfer. Agent's current NIC check does not certify future isolation.

Reuse the existing bounded archive unpacker and verifier on Linux:

```bash
python3 -I - <<'PY'
import importlib.util
from pathlib import Path
import sys
sys.dont_write_bytecode = True
p = Path('tools/image-worker-transfer.py').absolute()
s = importlib.util.spec_from_file_location('transport', p)
m = importlib.util.module_from_spec(s); s.loader.exec_module(m)
m.unpack(Path('build/m6/collector-fix-export-b/IDENTITY-B.ZIP').absolute(),
         Path('build/m6/collector-fix-export-b/receipts').absolute())
PY
python3 -I tools/verify-image-worker.py \
  --receipts build/m6/collector-fix-export-b/receipts \
  --collector-sha256 2446ac3a64373428a7437f1f1103d7077682bbd3c863fee8d3ad8c05b1b6965a \
  --output build/m6/collector-fix-verified-b
```

Return identity-a **and** identity-b receipts privately for independent review;
never edit old evidence to fit new code. Tool file/runtime version differences
are observations to retain, not version normalization. Full installed tool hashes,
worker environment pin, actual empty mount inventory, free space and advisory/use
review are still required. Corrected native run and scratch WIM servicing remain
NOT RUN pending maintainer execution; this handoff authorizes neither servicing
nor new architecture/reinstallation/main merge.
