# M0 development environment and Windows 7 lab

Date (UTC) 2026-12-08. The locked development environment, x86 and x64 probe builds, PE inspection and diskless KVM preflight passed. Windows 7 SP1 x64 installation and runtime tests are pending. [Host inventory](../reports/2026-12-08-m0-host-inventory.md) · [Build and preflight evidence](../reports/2026-12-08-m0-toolchain-preflight.md) · [Laboratory workflow](../docs/lab-workflow.md)

## Nix development shells

The [development flake](../flake.nix) and [lock file](../flake.lock) pin the same Nixpkgs revision as the host generation. The checkout uses the GitHub input at `2786a2a72088ecf32aea5b3ec52099e6a7cff78f` with NAR hash `sha256-f/VVvxf5RsQgWVhUtefoca5ktVg0DA2bnkMOcmSnozo=`. [Pinned Nixpkgs revision](https://github.com/NixOS/nixpkgs/commit/2786a2a72088ecf32aea5b3ec52099e6a7cff78f)

| Shell | Packages | Verified versions |
|---|---|---|
| `default` | `pkgs.qemu`, `pkgs.xorriso`, `pkgs.binutils`, `pkgs.jq` | QEMU 11.1.2, xorriso 1.5.8.pl02, Binutils 2.46, jq 1.8.2 |
| `win64` | `pkgsCross.mingw-msvcrt-x86_64.mkShell` | GCC 16.2.0, Binutils 2.46, mingw-w64 14.0.0 |
| `win32` | `pkgsCross.mingw-msvcrt-i686.mkShell` | GCC 16.2.0, Binutils 2.46, mingw-w64 14.0.0 |

Use the explicit MSVCRT targets to start with the CRT supplied by Windows 7, and use a separate shell for each compiler. The local source marks the older `mingwW64` and `mingw32` names as deprecated aliases. Standalone LLVM-MinGW with MSVCRT is a candidate if GCC realization or linking fails. It would need its own pinned release, checksum, license review and guest test. See the [Nixpkgs cross compilation guide](https://github.com/NixOS/nixpkgs/blob/master/doc/stdenv/cross-compilation.chapter.md), [mingw-w64 CRT notes](https://github.com/mingw-w64/mingw-w64/blob/master/mingw-w64-doc/howto-build/ucrt-vs-msvcrt.txt) and [LLVM-MinGW upstream](https://github.com/mstorsjo/llvm-mingw).

From an `x86_64-linux` Git checkout, realize the three pinned shells with the following commands. For the first realization the host Nix daemon and binary cache were accessed with maintainer approval. Keep media and guest disks in ignored local storage. A `path:` flake rooted at a checkout containing those files can copy them into the Nix store. [Nix flake locking reference](https://nix.dev/manual/nix/2.36/command-ref/new-cli/nix3-flake-lock.html)

```sh
nix build --no-link .#devShells.x86_64-linux.{default,win32,win64}
nix develop .#default --command qemu-system-x86_64 --version
nix develop .#default --command qemu-img --version
nix develop .#win64 --command x86_64-w64-mingw32-gcc -v
nix develop .#win32 --command i686-w64-mingw32-gcc -v
```

## QEMU/KVM baseline

Direct QEMU from the pinned shell passed the diskless preflight using KVM, `pc-i440fx-11.1`, host CPU passthrough, four vCPUs, 8192 MiB RAM and the bundled `bios-256k.bin`. QMP confirmed KVM enabled, CPUs paused, no block devices and no networking. Run this command from the regular host login or use scoped escalation for `/dev/kvm`. The host's system libvirt units are absent. Libvirt remains optional and any future system service or group changes require maintainer approval. [Recorded preflight command and firmware hash](../reports/2026-12-08-m0-toolchain-preflight.md#diskless-qemukvm)

For the future approved guest install, keep the same machine, KVM and SeaBIOS settings and add IDE disk and optical drives, standard VGA and a local GTK display. Set `WIN76_MACHINE=pc-i440fx-11.1` and point `WIN76_BIOS` at the recorded firmware file in the pinned QEMU package. Record effective CPU, storage and display details for the installation. CPU passthrough ties this baseline to the recorded host CPU. Record the actual Windows display adapter, driver and composition state before making claims about Aero. `-nic none` disables QEMU's default networking. Use read-only optical media for the installer, approved updates and the probe transfer. [QEMU invocation reference](https://www.qemu.org/docs/master/system/invocation.html)

Once the maintainer supplies licensed SP1 x64 media and selects the edition and offline update baseline, hash the ISO and record the edition, source provenance and update hashes. In `lab/local/`, provision a fresh 80 GiB qcow2 disk. For example, with the ISO at `windows7-sp1-x64.iso` and the selected shipped SeaBIOS path in `WIN76_BIOS`, run the installation from that directory.

```sh
set -e
sha256sum windows7-sp1-x64.iso "${WIN76_BIOS:?Set the pinned SeaBIOS path}"
test ! -e win7-baseline.qcow2
qemu-img create -f qcow2 win7-baseline.qcow2 80G
qemu-system-x86_64 -no-user-config \
  -machine "${WIN76_MACHINE:?Set the recorded machine}" \
  -accel kvm -cpu host -smp 4 -m 8192 -bios "$WIN76_BIOS" \
  -nic none -vga std -display gtk \
  -drive file=win7-baseline.qcow2,format=qcow2,if=ide,index=0 \
  -drive file=windows7-sp1-x64.iso,format=raw,if=ide,index=2,media=cdrom,readonly=on \
  -boot order=c,once=d
```

After installation and the selected updates, record the guest inventory, shut down cleanly, detach installation media and make the base read-only. Hash the closed image. Create the lab and staging overlays once each under fresh filenames in the same directory. This keeps the recorded backing paths relative. Save the backing chain and base hash in a sanitized manifest. Track actual disk use as the sparse base and overlays grow.

```sh
set -e
chmod a-w win7-baseline.qcow2
sha256sum win7-baseline.qcow2
test ! -e win7-lab.qcow2
test ! -e win7-staging.qcow2
qemu-img create -f qcow2 -F qcow2 -b win7-baseline.qcow2 win7-lab.qcow2
qemu-img create -f qcow2 -F qcow2 -b win7-baseline.qcow2 win7-staging.qcow2
qemu-img info --output=json --backing-chain win7-lab.qcow2
qemu-img info --output=json --backing-chain win7-staging.qcow2
```

Boot experiments from their own overlays with the recorded QEMU settings. Roll back by shutting down the guest, setting the used overlay aside, confirming the base hash and creating a fresh overlay. Never write to the base while any overlay depends on it. [QEMU disk image utility reference](https://www.qemu.org/docs/master/tools/qemu-img.html)

## First stock smoke test

- Build the [Win32 console probe](../lab/win7-smoke.c) for both architectures with the pinned shell and compare both hashes with the report. The T0 builds produced PE32 and PE32+ console executables with OS and subsystem versions 6.1 and direct system DLL imports, including MSVCRT. The version macros select header declarations. Verify loader and CRT compatibility in the guest. [Build commands and artifact hashes](../reports/2026-12-08-m0-toolchain-preflight.md#build-and-static-inspection) · [Microsoft Windows header reference](https://learn.microsoft.com/windows/win32/winprog/using-the-windows-headers)
- In the stock guest, record edition, build, architecture and SP with `wmic os get Caption,Version,BuildNumber,OSArchitecture,ServicePackMajorVersion /value`, installed packages with `dism /online /Get-Packages /Format:Table`, and the display adapter and driver with `wmic path Win32_VideoController get Name,DriverVersion /value`. Record the configured display scaling and desktop composition state.
- Attach both executables via a local read-only ISO created with xorriso. Run both from the same interactive desktop on a fresh lab overlay. Record stdout and exit codes. Expect exit code 0, `native_architecture=9` (AMD64) for both, and `process_bits=64` with `wow64=0` for x64 or `process_bits=32` with `wow64=1` for x86. Record `dpi_aware` and both positive desktop logical DPI values alongside the guest display settings. The probe has no embedded manifest. These DPI measurements describe the probe's desktop context. [Microsoft WOW64 API](https://learn.microsoft.com/windows/win32/api/wow64apiset/nf-wow64apiset-iswow64process) · [Process DPI awareness](https://learn.microsoft.com/windows/win32/api/winuser/nf-winuser-isprocessdpiaware) · [GDI device capabilities](https://learn.microsoft.com/windows/win32/api/wingdi/nf-wingdi-getdevicecaps)
- Repeat the stock run on the staging overlay and confirm the immutable base hash after shutdown. Save the sanitized baseline manifest and T1 stock execution results.
