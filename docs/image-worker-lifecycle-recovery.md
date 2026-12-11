# Worker acceptance: lifecycle recovery before M6.2-B

**Historical checkpoint — superseded by [recovery-d acceptance](../reports/2026-12-11-m6-worker-final-acceptance.md). Prior failures remain preserved; M6.2-A now accepted for bounded offline research only.**

2026-12-11. [Verified identity / failed lifecycle evidence](../reports/2026-12-11-m6-worker-acceptance.md).
**Do not service a WIM yet.** Identity-b passes its collector contract, but supplied
VBox.log shows GUI poweroff from a paused VM, not normal guest shutdown. Current
NIC/clipboard/share isolation is good; this does not erase the shutdown failure.
Keep identity-a, identity-b, archives and original VBox.log unchanged.

**Identity-c follow-up:** collection now verifies, but its supplied log again shows paused GUI poweroff and clipboard/dragdrop remain bidirectional. Use [the smaller current correction/security decision](image-worker-recovery-c-review.md), not another automatic identity-c rerun. [Current evidence](../reports/2026-12-11-m6-worker-recovery-review.md). Earlier instructions below remain historical; preserve c output.

## Minimal maintainer recovery — one boot, no reinstall

Agent executes none of these commands. Only Windows76-WORKER is involved.
From the topic checkout, while Worker is powered off:

```bash
VBoxManage showvminfo Windows76-WORKER --machinereadable
# Confirm poweroff, all8 NICs none, clipboard/drag/drop disabled, no shares/passthrough.
mkdir -m 700 build/m6/worker-recovery-export-c
VBoxManage sharedfolder add Windows76-WORKER --name W76RECOVERY \
  --hostpath "$PWD/build/m6/worker-recovery-export-c"
VBoxManage sharedfolder modify Windows76-WORKER --name W76RECOVERY \
  --readonly false --automount false --auto-mount-point '' --symlink-policy forbidden
VBoxManage startvm Windows76-WORKER --type gui
```

This one fresh empty export share is temporary for collection only, not servicing.
No NAT or clipboard/text transfer is needed; corrected collector is already in
guest. If Windows reports unexpected shutdown/recovery, preserve that observation;
allow normal OS recovery or stop on error, no bypass/forced repair commands.
In elevated native Windows PowerShell5.1:

```powershell
$collector = 'C:\W76\Worker\collect-image-worker-b.ps1'
$expected = '2446ac3a64373428a7437f1f1103d7077682bbd3c863fee8d3ad8c05b1b6965a'
if ((Get-FileHash -LiteralPath $collector -Algorithm SHA256).Hash.ToLowerInvariant() -ne $expected) { throw 'Wrong collector; stop' }
if (Test-Path -LiteralPath C:\W76\Worker\identity-c) { throw 'Preserve existing identity-c; choose a new run' }
Get-ExecutionPolicy -List
Set-ExecutionPolicy -Scope Process -ExecutionPolicy RemoteSigned -Force
& $collector -WorkspaceRoot C:\W76\Worker -OutputDirectory C:\W76\Worker\identity-c
"COLLECTOR_EXIT=$LASTEXITCODE"
Add-Type -AssemblyName System.IO.Compression.FileSystem
[IO.Compression.ZipFile]::CreateFromDirectory('C:\W76\Worker\identity-c', 'C:\W76\Worker\IDENTITY-C.ZIP', [IO.Compression.CompressionLevel]::Optimal, $false)
[IO.File]::Copy('C:\W76\Worker\IDENTITY-C.ZIP', '\\VBOXSVR\W76RECOVERY\IDENTITY-C.ZIP', $false)
Stop-Computer
```

If collector path differs, locate only the actual existing corrected file and
verify the same hash; do not overwrite old code/evidence. Respect overriding
Group Policy/signing restrictions; no Bypass/Unrestricted. Preserve a BLOCKED
collection too. **Wait for Windows itself to shut down and the VM window to
close. Do not select VirtualBox Power Off, pause, Save State or reset.** If it
hangs, preserve evidence and report it rather than creating a false normal result.

After actual normal shutdown, Desktop shell:

```bash
mkdir -m 700 build/m6/worker-recovery-isolation-c
VBoxManage showvminfo Windows76-WORKER --log 0 \
  > build/m6/worker-recovery-isolation-c/VBox.log
VBoxManage sharedfolder remove Windows76-WORKER --name W76RECOVERY
VBoxManage showvminfo Windows76-WORKER --machinereadable \
  > build/m6/worker-recovery-isolation-c/worker.txt
# Add a truthful normal-Windows-shutdown observation only if actually observed.
```

Export files privately for review; bounded extraction and Linux verification
reuse the existing tools with the corrected collector pin. Review new native
mount inventories/free space/versions/hashes and new raw VBox log; no prior
clean-state receipt substitutes for this post-forced-poweroff cycle. Check all
NICs none, clipboard/dragdrop disabled and no remaining shares. Existing lab VMs
must remain untouched.

## M6.2-B gate

Verified historical environment digest is
`5af01345503dd149bbc5e91eeb65178b495b7279461bb9c50ecf1ae909da472a`.
It is a real checked identity, **not** restored-lifecycle acceptance or security
clearance. New identity-c may legitimately differ; review differences, do not
force its hash. Applicable ADK advisories/OS security-use decision remain explicit.

The user's conditional M6.2-B preparation gate was not met, so no source WIM was
extracted, transfer media built, execution runner introduced or servicing run
claimed/prepared as ready in this checkpoint. Existing accepted M6.1 lock and
[fixed seven-package procedure](image-worker-servicing.md) remain unchanged.
After lifecycle recovery is verified, proceed directly with one bounded native
DISM workflow and real transfer inputs; no additional infrastructure survey.
