# M2.5 PathCchCombineEx prototype

Date: 2026-12-08. Branch: `m2/pathcch-combine`. Base:
`89e7da1e994fa55d7c3605e8c4c7a9bad5f5b522`. Test implementation:
`80a73f5`. [M2.4 review](../research/compatibility/pathcch-review.md)
· [Combine scope and contract](../research/compatibility/pathcch-combine.md)

## Build and static inspection

```bash
bash tools/build-pathcch.sh
sha256sum --check build/m2/pathcch-combine/SHA256SUMS
```

All four binaries matched their repeat builds byte for byte with pinned
MinGW-w64 14.0.0 and GCC 16.2.0. The first compile failed because
`RELATIVE` collided with a Windows header macro. The corrected build
uses distinct root-kind names. The initial local build directory remains
under `build/m2/pathcch-combine-initial/`.

Cross-objdump reports are under `build/m2/pathcch-combine/pe-*.txt`.
Separate pefile inspection verified PE32/i386 and PE32+/AMD64 with
subsystem version 6.1 and these exact undecorated exports in both DLLs:
`PathCchCombineEx`, `PathCchFindExtension` and `PathCchSkipRoot`.
The x86 definition binds CombineEx to the 20-byte WINAPI stdcall
entry. The DLL imports only `GetProcessHeap`, `HeapAlloc` and
`HeapFree` from Kernel32. The fixture imports only Kernel32 and msvcrt
and resolves the three PathCch entries by name. Both binaries have
empty delay-import lists. The query source and allowlisted PE
rewriter are unchanged.

| Artifact | SHA-256 |
|---|---|
| `media/x86/runner.exe` | `fddd66ccaa7fa12b35c9cd5a520a5b65ab352643e75c5109a5d77cfe317f4a85` |
| `media/x86/w76path.dll` | `e5f77c172e9c0572ecf73fe0b984bd2115019420553e62b84a25c256b514adbd` |
| `media/x64/runner.exe` | `6dbc9d43e147c316712c0776a54a4cad3a6ecac8fd00fe65d31e0f2672dfe5f4` |
| `media/x64/w76path.dll` | `77d77e55107832c60a8d7ff7ee047589a1747d91413d3b9fa4ae768582d73dc0` |
| `media/run.cmd` | `d74a537c8797945e41f9f12daef30a6c403048b42507d88414dc0cd559a03ad6` |
| `probes.iso` | `137a9bdfa88a9576fcac66a0ecb483011def6b45ff6c5ded21cb4840ff128a6a` |

## Owned Windows 7 verification procedure

Host: ThinkPad, Intel Core i7-6700HQ, NixOS 26.11.20261121.2786a2a,
Linux 7.3.5. Guest: Windows 7 Ultimate SP1 x64 6.1.7601 with the M0
media package set KB2534111 and KB976902. QEMU 11.1.2 used KVM, host
CPU passthrough, i440FX 11.1, four vCPUs, 8192 MiB RAM, standard VGA,
SeaBIOS and IDE. The launcher checks firmware, base and artifact hashes;
it uses a fresh overlay with the frozen M0 disk as its sole parent and
attaches the transfer ISO read-only. No NIC is configured. The VM has
a 600-second timeout and a ten-second kill grace period.

```bash
nix develop --offline .#default --command bash tools/run-import-redirection.sh lab --pathcch-combine
nix develop --offline .#default --command bash tools/run-import-redirection.sh staging --pathcch-combine
```

While each launcher runs, open a second host terminal and use the
corresponding role. The `run` action types `D:\run.cmd` via QMP;
invoke it once the guest desktop is ready. Optionally use the
`screen` action to capture a local PPM for inspection.

```bash
out="build/m2/pathcch-combine/$role"
nix develop --offline .#default --command python3 -B tools/qmp-lab.py "$out" inspect
nix develop --offline .#default --command python3 -B tools/qmp-lab.py "$out" run
# After W76PATH-SUITE-END appears in the serial log:
nix develop --offline .#default --command python3 -B tools/qmp-lab.py "$out" powerdown
```

## Differential procedure

Run the same owned `runner.exe` on an authorized supported Windows
reference system under both architectures. From the directory of the
matching runner, capture `runner.exe --native > native.txt 2>&1`
and `runner.exe --observe > owned.txt 2>&1`. The latter selects the
matching app-local w76path.dll and suppresses prototype assertions.
The native mode selects PathCch from the system directory or uses
the system-only API-set contract. It runs each individual case in a
separate child with a ten-second wait, reports a crashing or timed-out
child by case ID, and continues. It performs no prototype assertions.

Record the OS edition/build and update revision, architecture, test
runner SHA-256 and provider path/hash alongside the output. The
`PROVIDER` record identifies the loaded provider module. Compare
the `OBS` lines by API and case name. They record actual HRESULTs,
query offsets in UTF-16 code units, and CombineEx's actual output
through its first NUL or buffer limit. The `terminated` and `bounds`
fields identify the inspected buffer state. The string format escapes
backslash, quote and other nonprintable UTF-16 units as `\uNNNN`.
A query offset of `-1` denotes NULL, `-2` the unchanged sentinel,
and `-3` a pointer outside the input.

Native comparison is BLOCKED. The workspace has the stock Windows 7
lab but no authorized supported Windows reference image. Native behavior
on underspecified cases remains unverified. No CPython execution or
modification, UCRT servicing, or system binding was attempted.

## Observed Windows 7 results

| Scope | LAB x64 | LAB WOW64 x86 | STAGING x64 | STAGING WOW64 x86 |
|---|---|---|---|---|
| FindExtension and SkipRoot regression | PASS 43/43 | PASS 43/43 | PASS 43/43 | PASS 43/43 |
| CombineEx result and buffer checks | PASS 52/52 | PASS 52/52 | PASS 52/52 | PASS 52/52 |
| Owned runner exit | PASS, 0 | PASS, 0 | PASS, 0 | PASS, 0 |

All 86 query observations per overlay matched the corresponding M2.4
HRESULTs and pointer offsets. Both overlay logs reported 95 observations
and zero failures on each architecture. CombineEx returned exactly
`\\srv\share\x` when combining a single-backslash second path with
a UNC base. Both long DOS and UNC cases returned their extended forms
when enabled. The flag-zero long case returned `0x800700ce`.
The aliasing short-buffer and guard-page short-buffer cases returned
`0x8007007a` with an empty terminated destination and intact bounds.
The exact-capacity and guard-input NUL cases returned the complete
path string, and the zero-capacity guard case made no write.

Both overlays displayed a stock device-detection restart prompt at the
desktop. The first keyboard launch produced no transcript. The prompt
was deferred via the guest keyboard and the same suite then completed
on each overlay. QMP confirmed KVM enabled and an empty backend list.
Both logs are 15,324 bytes with SHA-256
`79c1d58dc62bfba33b228e51f37f8894b0b38e42e840d6c42c4c25712f9ebd94`
and end in `W76PATH-SUITE-END aggregate=0`. QMP recorded guest
shutdown events and QEMU exited 0 on both overlays. Both overlay
image checks passed, the base SHA-256 matched before and after each run,
and post-run file hashes matched the build manifest.

```bash
out=build/m2/pathcch-combine
cmp "$out"/{lab,staging}/serial.log
sha256sum "$out"/{lab,staging}/serial.log
sha256sum --check "$out/SHA256SUMS"
printf '%s  %s\n' 180e6901b8e1026b93afa1dab616d85d6c22c0126745f332649d5ce29ad743ae \
    lab/local/win7-baseline.qcow2 | sha256sum --check
```

All DLL imports and the 69 x86 or 70 x64 runner import names also
matched the retained native/WOW64 stock export catalogs. Raw evidence
is local under `build/m2/pathcch-combine/{lab,staging}/`. Rollback is
to detach the ISO and set aside the disposable overlays.

**PASS** for repeat binaries, PE inspection and owned LAB/STAGING
execution. Initial compile and initial guest keyboard launch were
**FAIL**, corrected as recorded above. Native differential comparison
is **BLOCKED** pending an authorized reference. CPython execution,
UCRT servicing, hardware, and cross-host or ISO repeat builds were
**NOT RUN**.
