# M6.2-A Desktop VirtualBox workflow update

2026-12-11, topic `m6/image-builder`, starting `571d5f16603be4dfcb8ab5c308e17ea57fd874b6`.
Maintainer identifies VirtualBox as already operational; **reuse it**, no host
configuration/package/reinstallation work. [Selected minimal workflow](../docs/image-worker-virtualbox.md).
Prior QEMU preparation remains historical; no second worker or hypervisor work.

## Read-only observations

- `VBoxManage --version`: **7.2.22r175245**, API7_2.
  Resolved executable `/nix/store/68sc8bp3vb32j4n62q6ckj3w9xz3nwzy-virtualbox-7.2.22/libexec/virtualbox/VBoxManage`,
  3397688 bytes, SHA256
  `769332c6ce780948d4598e542f172be1ef992dda3060e4861b3538a20d13110f`.
- Registered VM list contains exactly Windows76-GRAPHICS-LAB,
  Windows76-REFERENCE and Windows76-APP-LAB. Running list empty. Before/final
  registered/running lists byte-identical; no existing VM configuration/disk was
  inspected, changed, booted, removed, cloned or attached. **Windows76-WORKER
  absent**, corresponding directory absent. Inventory-list equality alone is
  not a whole-VM integrity audit; no such audit claimed or needed here.
- Default folder `/home/misty/VMs` resolves to external
  `/run/media/misty/ADATA EXT4/Windows76/VMs`, ext4; available564510814208 bytes
  (~526GiB), unlike the checkout filesystem in the earlier QEMU proposal.
  **100GiB independent dynamic VDI +30GiB reserve fits**;4CPU/8192MiB retained.
  Recheck capacity before actual create/boot. No VDI/directory created now.
- `VBoxManage list ostypes` includes `Windows10_64`. Installed command help
  supports createvm/platform x86/Windows10_64; dynamic Standard VDI, SATA/IntelAhci,
  BIOS/PIIX3, VBoxSVGA/3Doff, offline NIC selection, disabled clipboard/file
  transfer/drag-drop/audio, storageattach DVD and worker-only sharedfolder
  readonly/automount/symlink policy controls.
- Existing Guest Additions path from systemproperties:
  `/nix/store/68sc8bp3vb32j4n62q6ckj3w9xz3nwzy-virtualbox-7.2.22/share/virtualbox/VBoxGuestAdditions.iso`.
  Public installed link `/run/current-system/sw/share/virtualbox/VBoxGuestAdditions.iso`
  resolves to `/nix/store/l9cw55jzxr0n0s2dwsblzpfw8vqlna21-VBoxGuestAdditions_7.2.22.iso`.
  Size53207040 bytes; SHA256
  `fc41354d8b974051fa33ca5a4f9c999a58c6e0dfc595b02a924a544392234b3d`.
  7z listing confirms VBoxWindowsAdditions.exe and VBoxWindowsAdditions-amd64.exe;
  read-only `showmediuminfo dvd` identifies RAW/readonly/base, not installed guest
  additions. No extraction/installer execution, acquisition or redistribution.

## Commands/evidence

Private ignored `build/m6/vbox-worker-prep-a` retains version, identities JSON,
registered/running before/after/final lists, systemproperties, ostypes, installed
createvm/modifyvm/storagectl/storageattach/createmedium/sharedfolder/startvm/
showvminfo help, Guest Additions inventory and regression logs.

```bash
VBoxManage --version
VBoxManage list vms
VBoxManage list runningvms
VBoxManage list systemproperties
VBoxManage list ostypes
VBoxManage help createvm
VBoxManage help modifyvm
VBoxManage help storagectl
VBoxManage help storageattach
VBoxManage help createmedium
VBoxManage help sharedfolder
VBoxManage help startvm
VBoxManage help showvminfo
readlink -f /home/misty/VMs
df -B1 /home/misty/VMs
7z l -slt /run/current-system/sw/share/virtualbox/VBoxGuestAdditions.iso
VBoxManage showmediuminfo dvd /run/current-system/sw/share/virtualbox/VBoxGuestAdditions.iso
```

Initial `VBoxManage createvm --help`/`modifyvm --help` returned usage/error because
this version expects `VBoxManage help COMMAND`; no name/action operands were
provided, no mutation occurred. Correct help form then captured. No package
blocker discovered; **no host changes or additions**. No web requests/downloads.

**PASS host/static:** unchanged worker suite23 tests; collector19 source-contract
checks. Optional native PowerShell parser check **SKIPPED**, PowerShell unavailable.
Whitespace/local document links and existing source preservation checked.
These synthetic tests are not VirtualBox command/VM operational acceptance.
VBoxManage capability inspection PASS; actual createvm/modifyvm/storageattach/
startvm/Windows/Guest Additions/share/export/collector native execution all
**NOT RUN**. Protected disk hashing NOT RUN/not applicable; no accepted disks
involved. No servicing/WIM edit/generated ISO/physical operation/main merge.

## Minimal handoff / next action

Use [direct installed VBoxManage commands](../docs/image-worker-virtualbox.md),
**only Windows76-WORKER**, independent100GiB VDI at existing external VM storage,
offline Windows10 AMD64 install. No custom launcher or rewrite of existing
collector/verifier/servicing infrastructure. Guest Additions is optional for a
narrow fresh empty receipt-export share; no broad host shares, clipboard or
drag-drop. Collector runs on local NTFS; bounded existing ZIP unpacker and Linux
verifier reused. Normal Windows shutdown, poweroff/log/disk observations and
maintainer attestation replace QEMU/QMP-specific receipt checks; never claim
QEMU verification for VirtualBox, use old receipts after a newer boot or
qemu-img-check an unrelated VDI. No destructive cleanup commands supplied.

ADK2004 offline layout/current advisory review, lawful Windows10 use/ESU/update
review and actual installed native/ADK/oscdimg/dependency environment pins remain
missing/pending as in M6.2-A. No Windows11 fallback/security bypass. Maintainer
provisions/collects/exports first; real scratch servicing requires separate
explicit authorization. No DP0/engine seed integration or ISO reconstruction.

Only README/STATUS/ROADMAP and worker documentation/report changed. Existing
M6.1/collector/validator/request sources unchanged. Private evidence stays ignored;
no new binary or personal/raw guest data committed. Rollback requires no VM/host
operation because none was changed; retain inspection receipts and revert docs
by reviewed topic commit if needed. Topic commit/push only, no main merge.
