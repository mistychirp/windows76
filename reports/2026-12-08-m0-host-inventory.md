# M0 NixOS host inventory

- Date (UTC) 2026-12-08
- Tester Codex, with approved read-only probes outside the workspace sandbox for host KVM and systemd
- Objective Verify the development host and identify a pinned candidate for M0
- Source commit `3c63572b4e1b2b59b2cab693b9be6b2b54272f41`, with a clean `main` at entry
- Host NixOS `26.11.20261121.2786a2a` (Zokor), Linux `7.3.5` x86_64, Nix `2.35.6`
- Target Windows 7 SP1 x64, with edition, media hash, installed packages and guest devices pending
- Guest snapshot and test artifact SHA-256 pending

## Results

| Check | Observed | Status |
|---|---|---|
| Host identity and Nix | Nix has `flakes`, `nix-command` and `fetch-tree` enabled. The active NixOS generation reports Nixpkgs `2786a2a72088ecf32aea5b3ec52099e6a7cff78f`. | PASS |
| CPU and KVM module visibility | AMD Ryzen 5 3600, 12 logical CPUs, AMD-V on every reported CPU. Kernel shows modules `kvm` and `kvm_amd`, with `kvm` registered in `/proc/misc`. The workspace has no `/dev/kvm`. | PASS |
| KVM host API | Outside the sandbox, the regular host user had read/write access to the `root:kvm` character device (mode 0666). Opening it and querying `KVM_GET_API_VERSION` returned `12`. The probe allocated no VM. | PASS |
| Standard system libvirt inventory | The system manager returned `LoadState=not-found` and `ActiveState=inactive` for all queried units. No libvirt sockets or standard config directories appeared in the workspace view. The workspace systemd query returned `Operation not permitted`. | PASS |
| Run lab tools directly from the workspace | QEMU, libvirt and its clients, ISO authoring tools, Clang and both MinGW cross GCCs were absent from the workspace PATH. A package-name scan of the visible Nix store found no QEMU, libvirt, mingw-w64 or xorriso package directories. Native GCC `16.2.0` targets `x86_64-unknown-linux-gnu`. GNU objdump `2.46` lists both PE formats. Wine is on PATH and its version probe stopped with `Bad system call`. | BLOCKED |
| Read-only Nixpkgs metadata evaluation | Both MSVCRT cross triplets and the proposed shell names evaluated from the registry source. QEMU, libvirt, xorriso and compiler version metadata evaluated. Package closure evaluation is limited by the dummy store. | PASS |
| Nix daemon in the workspace | The socket was visible. `nix-instantiate --find-file nixpkgs --option eval-cache false` hit `Operation not permitted` when connecting to it. The offline source inspection below bypassed daemon access. | BLOCKED |
| QEMU launch, flake realization, probe build and Windows execution | No QEMU instance started, no compiler closure was realized, and no Windows media, base image or overlay was used. | NOT RUN |

The workspace reports `container-other`, 31 GiB total memory, 27 GiB available memory, and 168 GiB free on the filesystem backing the checkout. These are point-in-time observations.

## Reproduction commands and evidence

Host identity and workspace visibility.

```sh
date -u +%F
uname -srm
cat /etc/os-release
nixos-version --json | jq '{nixosVersion,nixpkgsRevision,configurationRevision}'
nix --version
nix config show | rg '^(experimental-features|system|extra-platforms|sandbox|build-users-group|store) ='
systemd-detect-virt
lscpu | rg '^(Architecture|CPU\(s\)|Vendor ID|Model name|Virtualization|Hypervisor vendor):'
rg '(^|[[:space:]])kvm$' /proc/misc
rg '^(kvm|kvm_amd|kvm_intel) ' /proc/modules
free -h
df -h . /tmp
gcc -dumpfullversion
gcc -dumpmachine
objdump --version | head -1
objdump -i | rg 'pei-(i386|x86-64)'
wine --version
```

PATH checks used `command -v` for `qemu-system-x86_64`, `qemu-kvm`, `kvm`, `qemu-img`, `virsh`, `virt-host-validate`, `libvirtd`, `virtqemud`, `virtlogd`, `virt-manager`, `virt-install`, `virt-viewer`, `xorriso`, `genisoimage`, `mkisofs`, `clang`, `llvm-readobj`, `llvm-objdump`, `x86_64-w64-mingw32-gcc`, `i686-w64-mingw32-gcc`, `x86_64-w64-mingw32-clang`, `i686-w64-mingw32-clang` and `zig`. All were absent from PATH.

Run the following KVM and unit probes in the ordinary host login context. No system or session libvirt client was connected. The socket and config checks in the workspace covered `/run/libvirt`, `/etc/libvirt`, `${XDG_RUNTIME_DIR}/libvirt` and `${XDG_CONFIG_HOME:-$HOME/.config}/libvirt`.

```sh
stat -c '%F %A %U:%G %n' /dev/kvm
test -r /dev/kvm && test -w /dev/kvm &&
  python3 -B -c 'import fcntl, os; fd = os.open("/dev/kvm", os.O_RDWR | os.O_CLOEXEC); print("KVM_GET_API_VERSION =", fcntl.ioctl(fd, 0xAE00)); os.close(fd)'
systemctl show libvirtd.service libvirtd.socket libvirtd-ro.socket \
  virtqemud.service virtqemud.socket virtqemud-ro.socket virtlogd.socket \
  -p Id -p LoadState -p ActiveState -p UnitFileState
```

The registry points to local source `/nix/store/qbr8hmkwvspln5nbs1qch660cfba6a1z-source`, which reports `26.11` and has no `.git-revision` file. Its recursive NAR hash is `sha256-f/VVvxf5RsQgWVhUtefoca5ktVg0DA2bnkMOcmSnozo=`. The root channel source reports `26.05` and revision `c3eea5b2156db11c7eeeada3dc737711255b253e`. Treat the registry source hash and the running generation's upstream revision as distinct observations until the GitHub lock is resolved and checked.

```sh
export WINDOWS76_NIXPKGS_PATH="$(
  jq -er '.flakes[] | select(.from.id == "nixpkgs" and .to.type == "path") | .to.path' /etc/nix/registry.json
)"
readlink -f /nix/var/nix/profiles/per-user/root/channels/nixos
cat /nix/var/nix/profiles/per-user/root/channels/nixos/.git-revision
nix hash path --mode nar --sri "$WINDOWS76_NIXPKGS_PATH"
nix eval --store dummy:// --offline --impure --json --expr '
  let
    p = import (builtins.toPath (builtins.getEnv "WINDOWS76_NIXPKGS_PATH")) { system = "x86_64-linux"; };
    cross = t: {
      target = t.stdenv.hostPlatform.config;
      prefix = t.stdenv.cc.targetPrefix;
      gcc = t.stdenv.cc.cc.version;
      binutils = t.stdenv.cc.bintools.bintools.version;
      mingw = t.stdenv.cc.libc.version;
      shell = (t.mkShell {}).name;
    };
  in {
    qemu = p.qemu.version;
    libvirt = p.libvirt.version;
    xorriso = p.xorriso.version;
    binutils = p.binutils.version;
    jq = p.jq.version;
    clang = p.clang.version;
    win64 = cross p.pkgsCross.mingw-msvcrt-x86_64;
    win32 = cross p.pkgsCross.mingw-msvcrt-i686;
  }'
```

This returned QEMU `11.1.2`, libvirt `12.8.0`, xorriso `1.5.8.pl02`, Binutils `2.46`, jq `1.8.2`, Clang `21.1.8`, and GCC `16.2.0` with mingw-w64 `14.0.0` and Binutils `2.46` for both cross targets. The native QEMU package source defaults to GTK support on this platform. Forcing QEMU build inputs hit `addToStoreFromDump` unsupported by the dummy store. The flake snippet in the proposal also evaluated to the three expected shell names when its outputs were supplied the local registry source. The upstream input remains unresolved.

The package licenses declared by local Nixpkgs metadata are GPL-2.0-or-later for QEMU and xorriso, LGPL-2.0-or-later for libvirt, GPL-3.0-or-later for GCC and Binutils, MIT for jq, and ZPL-2.1, MIT and LGPL-2.1-or-later for the mingw-w64 runtime package. These are package-level declarations. No third-party code or compiler output was incorporated.

## Rollback and next step

Host configuration, service state and VM storage required no rollback. The workspace changes are the M0 proposal, this report and the status update. Next, realize the proposed shells and run the diskless, NIC-free QEMU/KVM preflight on the host. A successful KVM API query establishes device access. Actual QEMU initialization and the Windows 7 T0 through T4 checks are still NOT RUN. See the [M0 proposal](../research/m0-development-lab.md).
