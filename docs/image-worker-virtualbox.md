# Desktop VirtualBox worker — selected workflow

2026-12-11. Supersedes the **QEMU-specific setup/lifecycle/transport** portions of
[earlier worker setup](image-worker-setup.md). Reuse the installed VirtualBox;
no host changes, additional packages, hypervisor installation or custom launcher.
Keep the existing collector, Linux verifier, accepted M6.1 lock and
[servicing request/procedure](image-worker-servicing.md) unchanged.

**Only new VM: `Windows76-WORKER`.** Never start, modify, clone, attach disks from,
unregister or remove GRAPHICS-LAB, REFERENCE or APP-LAB. All commands below are
maintainer actions, **NOT RUN** in this preparation. No VM was created or booted.

**Current follow-up:** Worker setup is now maintainer-reported complete; do not repeat creation/install. Use [M6.2-A.1 corrected collector identity-b rerun](image-worker-collector-rerun.md). Earlier observations/NOT RUN below describe the original preparation checkpoint.

## Inspected environment

- VBoxManage7.2.22r175245, API7_2, Windows10_64 guest type. Native installed binary
  SHA256 `769332c6ce780948d4598e542f172be1ef992dda3060e4861b3538a20d13110f`.
- Default VM folder `/home/misty/VMs` resolves to
  `/run/media/misty/ADATA EXT4/Windows76/VMs`, external ext4 with564510814208 bytes
  free (~526GiB). **100GiB dynamic VDI** +30GiB host reserve fits here; unlike the
  earlier checkout-filesystem proposal. Recheck free space before creation/boot.
- Four CPUs/8192MiB, BIOS/PIIX3, SATA/AHCI disk and DVD, VBoxSVGA/3Doff. No NIC,
  clipboard, drag/drop, audio or shared folders initially. Guest scratch must
  still have32GiB actual free NTFS, independently collected.
- Guest Additions ISO available from existing installation:
  `/run/current-system/sw/share/virtualbox/VBoxGuestAdditions.iso`,53207040 bytes,
  SHA256 `fc41354d8b974051fa33ca5a4f9c999a58c6e0dfc595b02a924a544392234b3d`.
  Resolves to store `VBoxGuestAdditions_7.2.22.iso`; contains Windows AMD64 installer.
  No additional download needed. Installing it is a separate guest action; not
  required for DISM. Never disable signatures/security to install it.
- Existing Windows10 ISO and missing ADK/security gates remain as recorded in
  [setup input inventory](image-worker-setup.md). Windows11 is not a fallback.

## Create new independent VM — maintainer only

Run in Desktop bash after lawful media/use review. This sequence does not start
anything. Existing name/directory must be absent. Use no `--default`, clone,
existing disk, unattended installer, host drive, snapshots or backing images.
If a command fails, retain partial state and logs; do not delete/retry blindly.

```bash
VM=Windows76-WORKER
BASE='/run/media/misty/ADATA EXT4/Windows76/VMs'
ISO='/run/media/misty/Ventoy/Win10_22H2_English_x64v1.iso'
DISK="$BASE/$VM/Windows76-WORKER.vdi"
VBoxManage --version
VBoxManage list vms
VBoxManage list runningvms
# STOP if worker name/path already exists, a conflicting VM is running,
# or host available RAM/storage is inadequate. Do not change other VMs.
test ! -e "$BASE/$VM" || exit 1
df -h "$BASE"
free -m
sha256sum "$ISO"
# Expected ISO SHA256:
# a237a67e19fc7885d33dab4f073339d3f3d17f4ba3ca12c5df1090b3ec46e743
# Compare before continuing; locally observed hash is not a license/trust grant.

VBoxManage createvm --name "$VM" --platform-architecture x86 \
  --ostype Windows10_64 --basefolder "$BASE" --register
VBoxManage modifyvm "$VM" --memory 8192 --cpus 4 --firmware bios \
  --chipset piix3 --ioapic on --graphicscontroller vboxsvga --vram 128 \
  --accelerate-3d off --nic1 none --nic2 none --nic3 none --nic4 none \
  --nic5 none --nic6 none --nic7 none --nic8 none \
  --clipboard-mode disabled --clipboard-file-transfers disabled \
  --drag-and-drop disabled --audio-enabled off --vrde off \
  --usb-ohci off --usb-ehci off --usb-xhci off \
  --boot1 dvd --boot2 disk --boot3 none --boot4 none
VBoxManage storagectl "$VM" --name SATA --add sata --controller IntelAhci --portcount 4
VBoxManage createmedium disk --filename "$DISK" --size 102400 --format VDI --variant Standard
VBoxManage storageattach "$VM" --storagectl SATA --port 0 --device 0 --type hdd --medium "$DISK"
VBoxManage storageattach "$VM" --storagectl SATA --port 1 --device 0 --type dvddrive --medium "$ISO"
# Fresh receipt directory, never overwrite a prior run:
mkdir -m 700 build/m6/vbox-worker-create-01
VBoxManage showvminfo "$VM" --machinereadable > build/m6/vbox-worker-create-01/worker.txt
VBoxManage showmediuminfo disk "$DISK" > build/m6/vbox-worker-create-01/disk.txt
```

Review before boot: VMState=poweroff, only owned normal/base VDI (no parent,
snapshot/differencing or other lab disks),100GiB/4CPU/8192MiB, no network/shared
folders/clipboard/drag-drop/USB passthrough, correct read-only DVD. Recheck media
hash. Only when ready, maintainer runs:

```bash
VBoxManage startvm Windows76-WORKER --type gui
```

Install Windows10 AMD64 normally to the **new VDI only**, licensed edition
(Pro source index6 if entitled), offline local OOBE, security defaults preserved.
No agent installation or boot is authorized by this preparation.

## Shutdown receipts and subsequent boot

Use Windows Start→Shut down. Never count closing the VM window, Save State,
`controlvm poweroff`, aborted state or a reset as normal shutdown. After actual
normal shutdown, capture fresh receipts:

```bash
mkdir -m 700 build/m6/vbox-worker-run-01
VBoxManage showvminfo Windows76-WORKER --machinereadable > build/m6/vbox-worker-run-01/after.txt
VBoxManage showvminfo Windows76-WORKER --log 0 > build/m6/vbox-worker-run-01/VBox.log
VBoxManage showmediuminfo disk "$DISK" > build/m6/vbox-worker-run-01/disk.txt
VBoxManage list runningvms > build/m6/vbox-worker-run-01/running.txt
# Record a separate truthful observation of normal Windows shutdown.
```

Review poweroff/not aborted, VBox log ACPI/guest shutdown progression, disk UUID,
base/normal media identity and attach list plus maintainer observation. These
are VirtualBox receipts, **not QEMU/QMP verification**. No qemu-img check on the
VDI and no claim structural inspection proves complete disk byte integrity.
Do not re-use old shutdown receipts after another boot. Retain each run's logs
before VirtualBox rotates them. No forced recovery/unregister/remove commands.

Only while the worker is powered off, attach reviewed private data ISO containing
ADK layout and collector to SATA DVDport1, then boot the same new VM. Reuse ADK
acquisition, installation, PS5.1 parse/collection and security gates in earlier
setup; **do not run its QEMU/FAT transport commands**.

```bash
VBoxManage storageattach Windows76-WORKER --storagectl SATA --port 1 --device 0 \
  --type dvddrive --medium "$VERIFIED_TOOLS_ISO"
```

## Guest Additions / practical receipt transfer

Guest Additions may be installed by the maintainer in this worker only if needed
for a narrow export share. Attach existing pinned ISO to DVDport2 while powered
off; verify matching version/signature in guest, run standard AMD64 installer
and reboot normally. No3D required. Do not install into the three existing VMs.

```bash
VBoxManage storageattach Windows76-WORKER --storagectl SATA --port 2 --device 0 \
  --type dvddrive --medium /run/current-system/sw/share/virtualbox/VBoxGuestAdditions.iso
```

For receipt export, after Guest Additions are installed and worker powered off,
create one **fresh empty dedicated** host directory; expose no home, checkout,
transfer archive, ISO store or other VM directory. This is the sole optional
read-write export share (initial VM has none):

```bash
mkdir -m 700 build/m6/vbox-worker-export-01
VBoxManage sharedfolder add Windows76-WORKER --name W76EXPORT \
  --hostpath "$PWD/build/m6/vbox-worker-export-01"
VBoxManage sharedfolder modify Windows76-WORKER --name W76EXPORT \
  --readonly false --automount false --auto-mount-point '' --symlink-policy forbidden
```

Run unchanged collector to a fresh **local NTFS** output under `C:\W76\Worker`,
never directly to the share. In native Windows PowerShell5.1, zip and copy without
overwrite, then shut down normally:

```powershell
Add-Type -AssemblyName System.IO.Compression.FileSystem
[IO.Compression.ZipFile]::CreateFromDirectory('C:\W76\Worker\identity-a', 'C:\W76\Worker\WORKER.ZIP', [IO.Compression.CompressionLevel]::Optimal, $false)
[IO.File]::Copy('C:\W76\Worker\WORKER.ZIP', '\\VBOXSVR\W76EXPORT\WORKER.ZIP', $false)
Stop-Computer
```

After verifying latest normal shutdown, remove **only this worker's** export
share, retain archive privately and extract with the existing bounded unpacker:

```bash
VBoxManage sharedfolder remove Windows76-WORKER --name W76EXPORT
# Run from trusted checkout, never archive/extracted directory:
python3 -I - "$PWD/build/m6/vbox-worker-export-01/WORKER.ZIP" \
  "$PWD/build/m6/vbox-worker-export-01/receipts" <<'PY'
import importlib.util, sys
from pathlib import Path
sys.dont_write_bytecode = True
p = Path('tools/image-worker-transfer.py').absolute()
s = importlib.util.spec_from_file_location('transport', p)
m = importlib.util.module_from_spec(s); s.loader.exec_module(m)
m.unpack(Path(sys.argv[1]), Path(sys.argv[2]))
PY
python3 -I tools/verify-image-worker.py \
  --receipts build/m6/vbox-worker-export-01/receipts \
  --collector-sha256 "$(sha256sum tools/collect-image-worker.ps1 | cut -d ' ' -f1)" \
  --output build/m6/vbox-worker-verified-01
```

This reuses safe ZIP extraction/collector verification, not QEMU-specific root or
shutdown checks. Guest Additions installation/share/export and native collector
execution remain NOT RUN. If Guest Additions or sharing fails, retain failure and
stop; no security bypass or package installation on the host. ADK missing/security
review, actual OS/tool/environment pin review and separate scratch-servicing
authorization remain the same blockers. No WIM servicing or ISO reconstruction.
