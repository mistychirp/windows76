# M0 offline Windows 7 baseline and smoke tests

- Date (UTC) 2026-12-08
- Source checkpoint `5f84440`. Nixpkgs `2786a2a72088ecf32aea5b3ec52099e6a7cff78f`.
- Host NixOS `26.11.20261121.2786a2a`, Linux `7.3.5` x86_64, QEMU/KVM `11.1.2`, xorriso `1.5.8.pl02`.
- Target maintainer-supplied Windows 7 Ultimate SP1 x64 English media. Baseline update policy uses the packages on that image, without additional offline servicing.

## Installation media and VM

The original ISO has size `3320903680` bytes and SHA-256 `36f4fa2416d0982697ab106e3a72d2e120dbcdb6cc54fd3906d06120d0653808`. The volume label is `GSP1RMCULXFRER_EN_DVD`, with Microsoft CDIMAGE UDF metadata. The El Torito catalog listed BIOS and UEFI entries. xorriso's ISO9660 view did not expose the WIMs. Read-only inspection with 7-Zip's UDF parser found `sources/boot.wim` (168645371 bytes) and `sources/install.wim` (2954401643 bytes). Setup identified the edition as Windows 7 Ultimate Service Pack 1. The source and derived artifacts stay in Git-ignored local storage.

The installation used `pc-i440fx-11.1`, KVM, host CPU passthrough on the AMD Ryzen 5 3600, four vCPUs, 8192 MiB RAM, standard VGA, an 80 GiB qcow2 IDE disk, a read-only IDE optical drive, and SeaBIOS. The bundled `bios-256k.bin` SHA-256 is `ae6f6aa973aaccc143f57aa960fb035fd9de4daee4ad0cd713322f8c259e7650`. QMP confirmed KVM present and enabled, the CD read-only, and empty `info network` output. Console interaction used QMP `screendump` and HMP `sendkey`. The regular host user ran QEMU with scoped access outside the workspace sandbox for KVM.

```sh
set -eu
qemu=/nix/store/9ip8kp9szyl3anx280wwh43z8zjjczh5-qemu-11.1.2
xorriso=/nix/store/dsnbk6p6h4nxz0pyvpnich0180064i0j-libisoburn-1.5.8.pl02/bin/xorriso
iso=lab/local/en_windows_7_ultimate_with_sp1_x64_dvd_u_677332.iso
sha256sum "$iso" "$qemu/share/qemu/bios-256k.bin" build/m0/probe-{x64,x86}.exe
blkid -p "$iso"
7z l "$iso" 'sources/boot.wim' 'sources/install.wim'
"$xorriso" -indev "$iso" -report_el_torito plain -ls /sources/boot.wim /sources/install.wim
test ! -e lab/local/win7-install.qcow2
"$qemu/bin/qemu-img" create -f qcow2 lab/local/win7-install.qcow2 80G
"$qemu/bin/qemu-system-x86_64" -no-user-config -nodefaults \
  -machine pc-i440fx-11.1 -accel kvm -cpu host -smp 4 -m 8192 \
  -bios "$qemu/share/qemu/bios-256k.bin" -nic none -vga std \
  -display none -serial none -monitor none -qmp stdio \
  -drive file=lab/local/win7-install.qcow2,format=qcow2,if=ide,index=0 \
  -drive file="$iso",format=raw,if=ide,index=2,media=cdrom,readonly=on \
  -boot order=c,once=d
```

In the graphical installer, the run used the media's English and US defaults, Custom setup, and the fresh 80 GiB unallocated disk. First-run setup used a local lab account and the recommended settings with guest networking absent. The guest reached the stock desktop. The ignored first-desktop screenshot has SHA-256 `470ca8f2b45fb59205257662c8623ddfaf538431952feee28448e18d26b3c3ae`. QMP ejected `ide1-cd0` and `info block` confirmed an empty tray. After `system_powerdown`, QEMU reported `guest-shutdown` and exited 0.

The cold disk passed `qemu-img check`. It was renamed and frozen before either probe ran. `WIN7-BASELINE` is an 80 GiB virtual disk, with qcow2 file size 7789150208 bytes, mode 0444 and SHA-256 `180e6901b8e1026b93afa1dab616d85d6c22c0126745f332649d5ce29ad743ae`. Both overlay chain inventories list this base as their sole backing image.

```sh
(
  set -eu
  cd lab/local || exit
  test ! -e win7-baseline.qcow2 && test ! -e win7-lab.qcow2 && test ! -e win7-staging.qcow2 || exit
  "$qemu/bin/qemu-img" check win7-install.qcow2 || exit
  mv -nT win7-install.qcow2 win7-baseline.qcow2
  chmod a-w win7-baseline.qcow2
  sha256sum win7-baseline.qcow2 > ../../build/m0/baseline/base.sha256
  "$qemu/bin/qemu-img" create -f qcow2 -F qcow2 -b win7-baseline.qcow2 win7-lab.qcow2
  "$qemu/bin/qemu-img" create -f qcow2 -F qcow2 -b win7-baseline.qcow2 win7-staging.qcow2
  for disk in win7-lab.qcow2 win7-staging.qcow2; do
    "$qemu/bin/qemu-img" info --output=json --backing-chain "$disk"
  done
)
```

## Probe media

The optical transfer ISO contains the two unmodified [T0 probe executables](2026-12-08-m0-toolchain-preflight.md#build-and-static-inspection) and the [inventory command file](../lab/win7-inventory.cmd) as `r.cmd`. The command file source SHA-256 is `cc6dbf28077862b1c31839ef5c9cd93b1a731a778789ee017687526dbfd7f963`. The generated ISO SHA-256 is `505728be9808af4c159b2d29d9ab616590633d610dd4b50db58bcd1ba3e12f70` for this run. The inventory script runs from the installed desktop and sends results to the virtual serial port. Capture occurs on disposable guest disks.

```sh
set -eu
mkdir -p build/m0/baseline/probe-media
cp build/m0/probe-{x64,x86}.exe build/m0/baseline/probe-media/
python3 -B -c 'from pathlib import Path; text=Path("lab/win7-inventory.cmd").read_text(); Path("build/m0/baseline/probe-media/r.cmd").write_bytes(text.replace("\n","\r\n").encode("ascii"))'
test ! -e lab/local/win7-m0-probes.iso
"$xorriso" -as mkisofs -J -r -V WIN76_M0 -o lab/local/win7-m0-probes.iso build/m0/baseline/probe-media
sha256sum lab/local/win7-m0-probes.iso lab/win7-inventory.cmd
```

## Installed-OS boot and probe command

The lab and staging VMs cold-booted independent overlays. The installer ISO was detached. Each VM used the stock display and IDE settings, a read-only probe ISO, and COM1 connected to a local capture file. Run the following in a separate terminal for each value of `role` (`lab`, `staging`).

```sh
"$qemu/bin/qemu-system-x86_64" -no-user-config -nodefaults \
  -machine pc-i440fx-11.1 -accel kvm -cpu host -smp 4 -m 8192 \
  -bios "$qemu/share/qemu/bios-256k.bin" -nic none -vga std \
  -display none -serial "file:build/m0/baseline/$role-serial.log" -monitor none -qmp stdio \
  -drive "file=lab/local/win7-$role.qcow2,format=qcow2,if=ide,index=0" \
  -drive file=lab/local/win7-m0-probes.iso,format=raw,if=ide,index=2,media=cdrom,readonly=on \
  -boot order=c
```

In each desktop, start Command Prompt as administrator for the read-only DISM inventory and run `D:\r.cmd`. Accept the stock UAC prompt for Windows Command Processor. The script collects OS/build, QFE IDs, DISM packages, display and composition state, both probe outputs and their exit codes. The serial transcript ends with `M0-END` when the script reaches the end of the inventory. Supplementary queries on the lab overlay confirmed the BuildLabEx and IDE driver version.

```bat
reg query "hklm\software\microsoft\windows nt\currentversion" /v buildlabex >com1
wmic path win32_pnpsigneddriver where "deviceclass='hdc'" get devicename,driverversion /value | more >com1
```

## Results

| Test | Expected | Observed | Status |
|---|---|---|---|
| M0-SETUP | Original media starts Setup, sees the target disk and completes the image install offline | Setup saw the blank 80 GiB disk, completed installation and reached the Ultimate desktop. KVM was enabled, with no guest NIC, and the installer CD was read-only. | PASS |
| M0-BOOT | Installed OS cold-boots from disk without the installer | Both independent overlays booted to the desktop with only the read-only data ISO on the optical drive. | PASS |
| T1-x64 | x64 image loads, reports native AMD64, and exits 0 | `process_bits=64`, `native_architecture=9`, `wow64=0`, exit 0 on both overlays. | PASS |
| T1-WOW64 | x86 image loads through WOW64 and exits 0 on the x64 OS | `process_bits=32`, `native_architecture=9`, `wow64=1`, exit 0 on both overlays. | PASS |
| T1-REPEAT | Same probe and inventory output from staging, with the original base hash intact | The original lab and staging serial transcripts matched byte-for-byte. Both VMs shut down cleanly and the base SHA-256 matched after the runs. | PASS |
| T2–T4 | Application integration, compatibility-layer regression and bare metal | Pending. | NOT RUN |

- Installed OS Microsoft Windows 7 Ultimate, 64-bit, Service Pack 1, WMI version `6.1.7601` and BuildLabEx `7601.17514.amd64fre.win7sp1_rtm.101119-1850`. DISM returned 0 and showed version `6.1.7600.16385` in its tool and image banners. WMI, BuildLabEx and the installed foundation package establish the guest build.
- QFE and DISM inventory both listed KB2534111 and KB976902. The other installed DISM rows were the foundation and basic codec packages, client and refresh en-US language packs, IE troubleshooters and IE optional packages, and local packs for AU, CA, GB, US and ZA. The Windows foundation version was `6.1.7601.17514`.
- Standard VGA Graphics Adapter driver `6.1.7600.16385`. The first desktop framebuffer was 800 × 600. WMI's current resolution fields were blank, and the user's `LogPixels` value was absent. Both probes reported `dpi_aware=1`, `desktop_logical_dpi_x=96` and `desktop_logical_dpi_y=96`. The DWM query returned `dwm_hresult=0 dwm_enabled=0`. These measurements apply to the recorded standard VGA desktop only.
- Intel(R) 82371SB PCI Bus Master IDE Controller and two IDE channels, driver version `6.1.7601.17514` for all three.

The matching 3614-byte lab and staging smoke transcripts have SHA-256 `f4d0ec17fc2158dc027c437c03a14f92c28eb5eb8589022fa7d0c3df4ed73d9b`. The lab serial log including the two supplementary queries has SHA-256 `5ca0baa1046596617bb34ac2c84949f3885a0c290baba93c74d462a5e6c93772`. Raw captures remain in `build/m0/baseline/`.

## Shutdown and rollback

Both overlay VMs received QMP `system_powerdown`, reported `guest-shutdown` and exited 0. The original ISO and base hashes matched after shutdown. All three images passed `qemu-img check`. The final disposable image hashes were `ae7c3b65276c58c7915c31daeaadb4f191621a169fe6e010609a61c3b441d580` for `win7-lab.qcow2` and `fe93ee6be6178679e531b9f5672712080ee2849d206e85904cc4bc278ca419ea` for `win7-staging.qcow2`.

```sh
cmp build/m0/baseline/{lab-smoke,staging-serial}.log
(
  cd lab/local || exit
  sha256sum --check ../../build/m0/baseline/base.sha256
  sha256sum en_windows_7_ultimate_with_sp1_x64_dvd_u_677332.iso win7-m0-probes.iso win7-lab.qcow2 win7-staging.qcow2
  for disk in win7-baseline.qcow2 win7-lab.qcow2 win7-staging.qcow2; do
    "$qemu/bin/qemu-img" check "$disk"
  done
)
```

For another experiment, leave the base read-only, set the used overlay aside and create a fresh overlay with the same base as its sole backing image. Preserve the installer and base hashes. The stock runtime result covers these two probes on this VM configuration. Modern hardware compatibility and compatibility-layer behavior are future tests.
