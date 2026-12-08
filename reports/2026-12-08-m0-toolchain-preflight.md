# M0 locked toolchain, PE inspection and KVM preflight

- Date (UTC) 2026-12-08
- Source `m0/pinned-toolchain-preflight`, based on `3c63572b4e1b2b59b2cab693b9be6b2b54272f41`. This report is committed with the inputs it tested.
- Host NixOS `26.11.20261121.2786a2a`, Linux `7.3.5` x86_64, Nix `2.35.6`, AMD Ryzen 5 3600.
- Target Windows 7 SP1 x64 with WOW64. Guest edition, update set, ISO hash and snapshot ID are pending.

## Results

| Test | Expected | Observed | Status |
|---|---|---|---|
| M0-ENV | Resolve one pinned input and realize all three shells | GitHub input locked to the intended revision. All shell derivations built with dependencies from the Nix binary cache or local store. | PASS |
| T0-001 | Correct x86 and x64 MSVCRT toolchains and two repeatable builds per target | Correct target triples, CRT import libraries and header versions. Each repeat executable was byte-identical to its first build. | PASS |
| T0-002 | PE32 x86 and PE32+ AMD64, Windows console, OS and subsystem versions 6.1, and direct system DLL imports | Both executables matched. Neither had a delay-import table or embedded manifest. See the import inventory below. | PASS |
| M0-KVM | KVM enabled on a paused x86 VM with no block devices or network backends | QMP showed KVM present and enabled, `prelaunch`, an empty block list and empty network output. QEMU exited 0 on `quit`. | PASS |
| T1 | Run both probes on the stock Windows 7 SP1 x64 baseline | Guest loader, CRT and probe behavior remain unverified. | NOT RUN |
| T2–T4 | Integration, regression and physical execution | None executed. | NOT RUN |

## Flake and shell realization

`flake.lock` pins NixOS/nixpkgs at [`2786a2a72088ecf32aea5b3ec52099e6a7cff78f`](https://github.com/NixOS/nixpkgs/commit/2786a2a72088ecf32aea5b3ec52099e6a7cff78f) with NAR hash `sha256-f/VVvxf5RsQgWVhUtefoca5ktVg0DA2bnkMOcmSnozo=`. This matches the registry source hash from the [read-only inventory](2026-12-08-m0-host-inventory.md).

For this run, the two flake files were kept in an isolated temporary directory for Nix input evaluation while the worktree files were still untracked. The shell commands ran from the repository root. The first sandboxed lock attempt failed with a read-only Nix fetcher-cache path. Resolving and realizing the inputs used the regular host user via scoped sandbox escalation.

```sh
stage="$(mktemp -d /tmp/windows76-flake.XXXXXXXX)"
cp flake.nix "$stage/flake.nix"
flake="path:$stage"
nix flake lock "$flake"
cp "$stage/flake.lock" flake.lock
cmp flake.nix "$stage/flake.nix"
cmp flake.lock "$stage/flake.lock"
nix build --no-link --print-out-paths \
  "$flake#devShells.x86_64-linux.default" \
  "$flake#devShells.x86_64-linux.win32" \
  "$flake#devShells.x86_64-linux.win64"
nix develop --offline "$flake#default" --command bash -euc '
  qemu-system-x86_64 --version
  qemu-img --version
  xorriso -version 2>&1
  objdump --version | sed -n "1p"
  jq --version
'
```

In the recorded run, `stage=/tmp/windows76-flake.zz3qY8w3`. Use `flake=.` with the tracked flake files to rerun the builds and version checks from the Git checkout.

| Shell | Realized output | Verified versions |
|---|---|---|
| `default` | `/nix/store/cyp3lg0akb2d0l1cpa519v7vhwf6hmrp-nix-shell` | QEMU and qemu-img 11.1.2, xorriso 1.5.8.pl02, Binutils 2.46, jq 1.8.2 |
| `win32` | `/nix/store/79syhsf1lbcdvw3wbvghb6gprpf80j5b-nix-shell-i686-w64-mingw32` | Target `i686-w64-mingw32`, GCC 16.2.0, GNU ld 2.46, mingw-w64 14.0.0 |
| `win64` | `/nix/store/g68lzgrlfhxzgb3pxq4s1c060xaai2q7-nix-shell-x86_64-w64-mingw32` | Target `x86_64-w64-mingw32`, GCC 16.2.0, GNU ld 2.46, mingw-w64 14.0.0 |

Both compilers reported the MCF thread model, found their target's mingw-w64 `libmsvcrt.a`, and defined `__MSVCRT_VERSION__` as `0x600`. The latter is a header setting. The DLL imports below identify the linked CRT.

## Build and static inspection

The [probe source](../lab/win7-smoke.c) reports process bitness, native processor architecture, WOW64 status, DPI awareness and desktop logical DPI. The compiler's Windows header target is `0x0601`. Explicit linker settings place 6.1 in the PE OS and subsystem fields, retain the console subsystem and suppress the link timestamp. `-static` selects static compiler support where available. The program still imports Windows system DLLs. [Microsoft PE format](https://learn.microsoft.com/windows/win32/debug/pe-format) · [GNU ld options](https://www.sourceware.org/binutils/docs/ld/Options.html)

```sh
mkdir -p build/m0
build_probe() {
  nix develop --offline "$flake#$1" --command bash -euc '
    set -o pipefail
    cc="$1-gcc"
    out="build/m0/probe-$2.exe"
    command -v "$cc"
    "$cc" -dumpmachine
    test "$("$cc" -dumpmachine)" = "$1"
    "$cc" -v
    "$1-ld" --version | sed -n "1p"
    msvcrt="$("$cc" -print-file-name=libmsvcrt.a)"
    printf "MSVCRT import library: %s\n" "$msvcrt"
    test -f "$msvcrt"
    "$cc" -dM -E -x c -include _mingw.h /dev/null |
      rg "^#define (__MINGW64_VERSION_(MAJOR|MINOR|BUGFIX)|__MSVCRT_VERSION__|_UCRT)( |$)"
    compile() {
      "$cc" -std=c17 -O2 -Wall -Wextra -Werror -static -mconsole \
        -DWINVER=0x0601 -D_WIN32_WINNT=0x0601 \
        -Wl,--major-os-version,6,--minor-os-version,1,--subsystem,console:6.1,--no-insert-timestamp \
        lab/win7-smoke.c -o "$1" -luser32 -lgdi32
    }
    compile "$out"
    compile "build/m0/rebuild-$2.exe"
    cmp "$out" "build/m0/rebuild-$2.exe"
    sha256sum "$out"
  ' bash "$2" "$3"
}
build_probe win32 i686-w64-mingw32 x86
build_probe win64 x86_64-w64-mingw32 x64
for arch in x86 x64; do
  objdump -f -p "build/m0/probe-$arch.exe" > "build/m0/probe-$arch.objdump"
  objdump -h "build/m0/probe-$arch.exe" > "build/m0/probe-$arch.sections"
  objdump -t "build/m0/probe-$arch.exe" | rg 'fallback_IsDBCSLeadByteEx|mingw_isleadbyte_cp'
  objdump -s -j .rdata "build/m0/probe-$arch.exe" | rg -C 1 'IsDBCSLeadByteEx|kernel32\.dll|IsDBCSLeadByte'
done
sha256sum flake.nix flake.lock lab/win7-smoke.c build/m0/{probe,rebuild}-{x86,x64}.exe
```

Inspection used `/nix/store/45qppvrgigcmyjina7a6p82f2pf5kzmr-binutils-2.46/bin/objdump`. The optional-header resource and delay-import directories are zero in both images. Both have a zero PE timestamp and the ASLR and NX flags set.

| Artifact | Machine / PE magic | OS / subsystem | Bytes | SHA-256 |
|---|---|---|---:|---|
| `probe-x86.exe` | I386 `0x014c` / PE32 `0x010b` | 6.1 / Windows CUI `3`, version 6.1 | 78560 | `2221fc11a7973f6c09e106fe4244b98b9d84939c5b78bda8fa77f5c01974444a` |
| `probe-x64.exe` | AMD64 `0x8664` / PE32+ `0x020b` | 6.1 / Windows CUI `3`, version 6.1 | 81027 | `99e99ce3f926675a611508acef119b8aa2867f49cb8a9e5e642c7699be51f35b` |

Input SHA-256 values.

```text
3d23872f27007351ca479d62101bf5d7cd4ccd6985693401f8bf799487838ddd  flake.nix
3bfd7c529160b63f514910e4f84e260dc71b2abad94b94fd94f4731688131d8b  flake.lock
8387c1b74014c044bbd73e6b31943334bf901e642af2e8a296ab9b4f1fc22cce  lab/win7-smoke.c
```

The direct import tables contain exactly `GDI32.dll` (1 symbol), `KERNEL32.dll` (18), `USER32.dll` (3) and `msvcrt.dll` (34 for x86, 35 for x64). They have no direct imports of UCRT or API-set CRT DLLs, VC redistributables or GCC/MCF DLLs. `GetNativeSystemInfo`, `IsWow64Process`, `IsProcessDPIAware` and `GetDeviceCaps` are documented stock APIs available by Windows 7. [Microsoft native system information](https://learn.microsoft.com/windows/win32/api/sysinfoapi/nf-sysinfoapi-getnativesysteminfo) · [WOW64](https://learn.microsoft.com/windows/win32/api/wow64apiset/nf-wow64apiset-iswow64process) · [DPI awareness](https://learn.microsoft.com/windows/win32/api/winuser/nf-winuser-isprocessdpiaware) · [GDI capabilities](https://learn.microsoft.com/windows/win32/api/wingdi/nf-wingdi-getdevicecaps) · [Microsoft CRT deployment](https://learn.microsoft.com/cpp/windows/universal-crt-deployment)

The common Kernel32 imports are `DeleteCriticalSection`, `EnterCriticalSection`, `GetCPInfo`, `GetCurrentProcess`, `GetLastError`, `GetModuleHandleA`, `GetNativeSystemInfo`, `GetProcAddress`, `InitializeCriticalSection`, `IsWow64Process`, `LeaveCriticalSection`, `MultiByteToWideChar`, `SetUnhandledExceptionFilter`, `Sleep`, `TlsGetValue`, `VirtualProtect`, `VirtualQuery` and `WideCharToMultiByte`. User32 imports are `GetDC`, `IsProcessDPIAware` and `ReleaseDC`. GDI32 supplies `GetDeviceCaps`. Both images contain the mingw-w64 `IsDBCSLeadByteEx` fallback and the associated `kernel32.dll` lookup string. This is a static screen. The exact guest DLL export sets, forwarded and dynamically resolved symbols, and runtime behavior require verification against the selected baseline.

## Diskless QEMU/KVM

The pinned QEMU binary was run without the workspace sandbox for access to `/dev/kvm`. `-machine help` listed `pc-i440fx-11.1` as the versioned i440FX machine. The preflight used four vCPUs, 8192 MiB, host CPU passthrough and the bundled SeaBIOS image. There was no persistent guest state. [QEMU invocation](https://www.qemu.org/docs/master/system/invocation.html) · [QMP reference](https://www.qemu.org/docs/master/interop/qemu-qmp-ref.html)

```sh
set -o pipefail
qemu=/nix/store/9ip8kp9szyl3anx280wwh43z8zjjczh5-qemu-11.1.2
"$qemu/bin/qemu-system-x86_64" -machine help
sha256sum "$qemu/share/qemu/bios-256k.bin"
printf '%s\n' \
  '{"execute":"qmp_capabilities","id":"capabilities"}' \
  '{"execute":"query-kvm","id":"kvm"}' \
  '{"execute":"query-status","id":"status"}' \
  '{"execute":"query-block","id":"block"}' \
  '{"execute":"human-monitor-command","arguments":{"command-line":"info network"},"id":"network"}' \
  '{"execute":"quit","id":"quit"}' |
  timeout 15s "$qemu/bin/qemu-system-x86_64" -no-user-config -nodefaults \
    -machine pc-i440fx-11.1 -accel kvm -cpu host -smp 4 -m 8192 \
    -bios "$qemu/share/qemu/bios-256k.bin" -nic none \
    -display none -serial none -monitor none -qmp stdio -S > build/m0/kvm-qmp.jsonl
jq -se '
  all(.[]; has("error") | not) and
  any(.[]; .id == "kvm" and .return == {"enabled": true, "present": true}) and
  any(.[]; .id == "status" and .return.running == false and .return.status == "prelaunch") and
  any(.[]; .id == "block" and .return == []) and
  any(.[]; .id == "network" and .return == "") and
  any(.[]; .id == "quit" and .return == {})
' build/m0/kvm-qmp.jsonl
sha256sum build/m0/kvm-qmp.jsonl
```

The firmware SHA-256 was `ae6f6aa973aaccc143f57aa960fb035fd9de4daee4ad0cd713322f8c259e7650`. The QMP checks returned `true`. The raw QMP log SHA-256 was `dfa87205a76590ed0314e4c99c841b41a01a0364d8e4ff441df769a5d4005567`.

```jsonl
{"return":{},"id":"capabilities"}
{"return":{"enabled":true,"present":true},"id":"kvm"}
{"return":{"status":"prelaunch","running":false},"id":"status"}
{"return":[],"id":"block"}
{"return":"","id":"network"}
{"return":{},"id":"quit"}
```

## Rollback and next checkpoint

QEMU exited at the end of the command. No disk, ISO, guest installation, host configuration, service or profile change required rollback. Nix store outputs and ignored local build artifacts remain. The next checkpoint is an approved offline baseline install from maintainer-supplied Windows 7 SP1 x64 media, followed by both stock probe runs and a staging repeat.
