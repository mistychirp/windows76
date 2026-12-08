# M2.2 CRT-linked static import redirection

Date: 2026-12-08. Branch: `m2/multi-import-poc`. Base:
`3ee1897b2e9a7282cddb6acc8cc5e4fc624284de`. Test implementation:
`2fbc8a8`. [Design and supported inputs](../research/compatibility/multi-import-poc.md)
· [M2.1 review](../research/compatibility/import-redirection-review.md).

## Host build and static checks

```bash
bash tools/build-multi-import.sh
nix develop --offline .#default --command python3 -B tools/test-import-redirection.py \
    build/m2/multi-import/media
sha256sum --check build/m2/multi-import/SHA256SUMS
```

The existing Nix lock pins nixpkgs
`2786a2a72088ecf32aea5b3ec52099e6a7cff78f`. The build used GCC 16.2.0
and the MinGW-w64 14.0.0 import libraries, Python 3.14.10 in the
default shell, and xorriso 1.5.8.pl02. All twelve binaries and both
generated definitions matched their repeat artifacts byte for byte.
Both w76base DLLs matched the M2.1 hashes. ISO repeat and cross-host
binary comparison were NOT RUN.

Pinned objdump reports under `build/m2/multi-import/pe-*.txt` show
PE32/i386 and PE32+/AMD64, console subsystem version 6.1 for the fixtures,
and KERNEL32.dll, msvcrt.dll and USER32.dll imports. After redirection,
w76proxy.dll replaces the KERNEL32.dll import name at file offset
`0x3414` (x86) or `0x3784` (x64). Both architecture-specific proxies
export the complete 13-name Kernel32 descriptor, with the original
system DLL as the forwarder target for all legacy symbols and w76base
as the target for IsWow64Process2. The CRT and User32 descriptors,
including all their symbol names and IAT entries, matched entirely.
The unchanged legacy controls statically import the three stock DLLs
and omit IsWow64Process2.

All five tracked test methods passed with x86 and x64 inputs. They
cover header truncation, invalid PE offsets and section ranges,
wrong architecture, invalid import RVA, ordinal and delay imports,
separate pin modes, altered fixture bytes, altered proxy forwarders,
wrong proxy architecture and an existing destination hard-linked to
the input. The positive test checks exact output bytes and all import
descriptors, and verifies the legacy control's stock imports. The
first fixture build produced the pin candidates before the multi-import
mode was available, so that attempt stopped ahead of proxy generation.
The complete pinned build passed after the mode and tests were in place.

The earlier frozen fixture sources and pins are unchanged. The shared
rewriter was rerun in original mode on temporary copies of the M2.1
build artifacts, and the original and redirected bytes matched the
retained M2.1 artifacts.

| Artifact | SHA-256 |
|---|---|
| `media/x86/legacy.exe` | `7638cbe5b27625df83181730b0f45a2d4f4d043d6c601905eaae621f6b487201` |
| `media/x86/original.exe` | `9e744dfef839c242212b7a5fa557327fba47a1271cf2d1674f76c0af65e5bf98` |
| `media/x86/redirected.exe` | `9976d8116fb51902dd8d7bb319cc1cfafce3a24c41a152e712fde5b475772bf7` |
| `media/x86/runner.exe` | `c473786da5d63a4e2a2168f5aad6d7d8b24db249fc1d01f4e8c17a2f680de873` |
| `media/x86/w76base.dll` | `c2906d76cbc80b098fb7cc430e62747d3c3afe9d0fd2ee29be17f39a4a006f34` |
| `media/x86/w76proxy.dll` | `c304e95b05a5093781ca70e3428af6ae0a682ef609d393411f4727b3cdc0c612` |
| `media/x64/legacy.exe` | `0347772b545d5ca8ac08ce2b84d6b918fc8ba60270d97b920bb53bb0e403c156` |
| `media/x64/original.exe` | `ac977eb876d454c93090d51a379832b64574e481b379152abcde9331d6836d0b` |
| `media/x64/redirected.exe` | `30768982e11e66271d13636933a5ed01ab9b6e0e5629567e5a58437694402465` |
| `media/x64/runner.exe` | `d3ba4ef528faaa0c7eed5f14bbc04ea3591c30a0ff30556230d71cbab2c9e8d8` |
| `media/x64/w76base.dll` | `e9a37e617412b62f873322169aa89895a86c6015bae642a0569dd3bf809389c2` |
| `media/x64/w76proxy.dll` | `bbb64ca180e0e18d922a8e1956858941ad39dcea2d4311c93503b1b5840449d1` |
| `media-w76proxy-x64.def` | `adf0238052c8c06160b416b227434857005515045806c294fff16abfd7633435` |
| `media-w76proxy-x86.def` | `adf0238052c8c06160b416b227434857005515045806c294fff16abfd7633435` |
| `media/run.cmd` | `7eb806ecdc60f3f2d296f71928cb7a761f2211bad0a64355be11c95e90905a69` |
| `probes.iso` | `7daa299e2bd6bb1bc2f0d3b2edbbff8705f8f03b47d4839a32db47f792ece657` |

## Windows 7 verification procedure

Host: ThinkPad, Intel Core i7-6700HQ, NixOS 26.11.20261121.2786a2a,
Linux 7.3.5. Guest: Windows 7 Ultimate SP1 x64 6.1.7601 with the M0
media package set KB2534111 and KB976902. QEMU 11.1.2 uses KVM, host
CPU passthrough, i440FX 11.1, four vCPUs, 8192 MiB RAM, standard VGA,
SeaBIOS and IDE. The guarded launcher checks the base and firmware
hashes, verifies the transfer artifacts and opens the optical drive
read-only. Each role creates a fresh overlay with the frozen M0 disk
as its sole backing image. No NIC is configured.

```bash
nix develop --offline .#default --command bash tools/run-import-redirection.sh lab --multi
nix develop --offline .#default --command bash tools/run-import-redirection.sh staging --multi
```

With a launcher running, use a second terminal in the host context
to check the guest and operate its keyboard. Use `role=staging` for
the staging repeat. The optional `screen` action saves a local PPM
for confirming the desktop is ready. The `run` action types
`D:\run.cmd` through the guest keyboard.

```bash
role=lab
out="build/m2/multi-import/$role"
nix develop --offline .#default --command python3 -B tools/qmp-lab.py "$out" inspect
nix develop --offline .#default --command python3 -B tools/qmp-lab.py "$out" run
```

After `W76IMPORT-SUITE-END` appears in `$out/serial.log`, request a
graceful shutdown. Child processes have a 10-second waiting limit
and a two-second cleanup wait. The launcher caps each QEMU run at
600 seconds with a 10-second kill grace period.

```bash
nix develop --offline .#default --command python3 -B tools/qmp-lab.py "$out" powerdown
```

The stock check expects the Kernel32 export to be absent and the
original to fail at loader startup. The redirected fixture checks
its own machine identifiers, exercises stock imports and prints the
returned pair. The runner also starts the untouched legacy control
before and after each original/redirected pair.

## Observed results

| Check | LAB x64 | LAB WOW64 x86 | STAGING x64 | STAGING WOW64 x86 |
|---|---|---|---|---|
| Stock Kernel32 export lookup | PASS, absent | PASS, absent | PASS, absent | PASS, absent |
| Original startup | PASS, loader exit 0xc0000139 | PASS, loader exit 0xc0000139 | PASS, loader exit 0xc0000139 | PASS, loader exit 0xc0000139 |
| Redirected process/native machine | PASS, 0x0000/0x8664 | PASS, 0x014c/0x8664 | PASS, 0x0000/0x8664 | PASS, 0x014c/0x8664 |
| Redirected exit | PASS, 0 | PASS, 0 | PASS, 0 | PASS, 0 |
| Untouched legacy control before and after | PASS, both exit 0 | PASS, both exit 0 | PASS, both exit 0 | PASS, both exit 0 |

The runner obtained process handles for the originals and collected
STATUS_ENTRYPOINT_NOT_FOUND (0xc0000139) before fixture code executed.
The redirected output included the actual machine identifiers printed
through msvcrt. Both serial logs reported Windows 6.1.7601 and ended
with `W76IMPORT-SUITE-END aggregate=0`. Each 838-byte log hashed to
`64d648ecf8600bb58ae548c4515a5116e72877562ef69152835dcbc5a465ab8a`.

```bash
out=build/m2/multi-import
cmp "$out"/{lab,staging}/serial.log
sha256sum "$out"/{lab,staging}/serial.log
sha256sum --check "$out/SHA256SUMS"
printf '%s  %s\n' 180e6901b8e1026b93afa1dab616d85d6c22c0126745f332649d5ce29ad743ae \
    lab/local/win7-baseline.qcow2 | sha256sum --check
```

QMP confirmed KVM enabled, an empty network backend list and
read-only optical media for each run. Rollback consists of retaining
or setting aside the two disposable overlays and detaching the transfer
ISO. The test ran from the ISO and made no system DLL changes.

Both guests reported `guest-shutdown`, and both launcher processes and
QEMU instances exited 0. Both overlays passed `qemu-img check`.
Original executables, other transfer artifacts and the frozen M0
backing image matched their SHA-256 values after execution. The original
M2.1 fixture hashes also matched their tracked pins after the runs.
Raw serial, QMP, backing-chain, checksum and image-check logs are
retained under `build/m2/multi-import/{lab,staging}/`.

T0 deterministic build, PE checks and tracked rejection suite: PASS.
T1 stock loader rejection, redirected calls and unchanged legacy
controls on LAB and STAGING: PASS. Baseline and fixture integrity:
PASS. The initial incomplete build stopped before generating the
proxy. No execution was attempted with those artifacts. No validation
remains BLOCKED for this scope. Broader integration, general regression
coverage, cross-host and ISO repeat builds, and bare-metal tests: NOT RUN.
