# M2.7 — PathCch binding and CPython 3.8.10 control

Date: 2026-12-08. Branch `m2/cpython-integration` at input
`9705586149fdf19308410840076b52bec8284fe4`. Merged the exact parity input
`26be689b24690b247b5eaf9d9cc677b4ebc17f41` in `d76e113`, preserving
both histories and resolving the STATUS conflict with both evidence sets.
[Integration plan](../research/compatibility/cpython-integration-plan.md)
· [REFERENCE comparison](2026-12-08-pathcch-parity-v1.md)
· [Verified UCRT parents](2026-12-08-m2-ucrt-servicing.md)

## A. Scratch lifecycle and owned parity

The work volume started with 50 GiB available. The next-generation
collector was exercised only on seven tiny mocked disk/VFS cases.
At exactly 20 GiB the successful collector deleted its two scratch
images and preserved its source overlay, baseline and extracted fixture
files. `W76_KEEP_RAW=1` retained both images. Injected extraction,
overlay-check and post-collection hash failures retained scratch for
review. Below the threshold and with invalid free-space output, the
collector exited before creating its output directory. No real RAW or
NTFS intermediates were created during M2.7.

```bash
bash -n tools/collect-win7-exports.sh
python3 -B tools/test-collector-scratch.py
bash tools/build-pathcch.sh --parity
sha256sum --check build/m2/pathcch-parity/SHA256SUMS
nix develop --offline .#default --command bash tools/run-import-redirection.sh lab --pathcch-parity
nix develop --offline .#default --command bash tools/run-import-redirection.sh staging --pathcch-parity
```

All four repeated binaries reproduced and matched the four REFERENCE
hashes, with no change to the prior artifacts. The two DLLs expose
the undecorated `PathCchCombineEx`, `PathCchFindExtension` and
`PathCchSkipRoot` names. Both owned assertion suites passed 95/95 on
each architecture in independent Windows 7 SP1 LAB and STAGING
overlays (380/380 checks). The logs are byte-identical with SHA-256
`6a90622593f1ff0bf395df0e96360f185ade94d1301f60a6cc7e7d16187e922b`.
Parity media SHA-256 is
`725559b8ad0697579b091c8eb60fc3b8edde10cad2eee9c7395d005d6458a56f`.

These runs used the pinned QEMU 11.1.2 KVM/i440FX/SeaBIOS profile and
the frozen Windows 7 Ultimate SP1 x64 6.1.7601 baseline. Pre/post
checks hash the frozen disk and verify the optical manifest and
qcow2 image integrity. An initial missing-tool condition was recovered
by restoring the pinned cross toolchains through the Nix cache.

For each VM command in this report, run the launcher in one terminal
and use the QMP helper in a second from the host context. The launcher
uses no guest NIC and attaches the transfer ISO read-only. Once the
guest desktop is ready, defer any stock hardware restart prompt and
run the following with `run` set to the relevant role directory.
Power down after the expected suite marker is present.

```bash
nix develop --offline .#default --command python3 -B tools/qmp-lab.py "$run" inspect
nix develop --offline .#default --command python3 -B tools/qmp-lab.py "$run" run
nix develop --offline .#default --command python3 -B tools/qmp-lab.py "$run" powerdown
```

## B. Owned static contract

```bash
bash tools/build-pathcch-contract.sh
nix develop --offline .#default --command bash tools/run-import-redirection.sh lab --pathcch-contract
nix develop --offline .#default --command bash tools/run-import-redirection.sh staging --pathcch-contract
```

The reproducible owned executables were independently linked with the
exact three observed imports from `api-ms-win-core-path-l1-1-0.dll`.
Both PE import tables and architecture-specific provider export
tables passed inspection. The stock and direct copies have identical
SHA-256 values within each architecture:

| Fixture | SHA-256 |
|---|---|
| x86 fixture.exe | `e97678e7d34183687dc2a4467e03443d7a813bc50ebb8f146f2b6692817f8a64` |
| x64 fixture.exe | `af5d42b0411636378bbf1d9be0662463b0b0706dc362699f1aa5e89208687d1b` |

Both stock controls in both overlays exited `0xc0000135`
(`STATUS_DLL_NOT_FOUND`). Placing the parity DLL beside the unchanged
fixture under the exact contract name resolved all three functions.
The fixture printed the owner of every imported function, in each
case the expected `D:\<arch>\direct\api-ms-win-core-path-l1-1-0.dll`.
The extension and root offsets were 14 and 3. All nine flag-1 cases
passed per architecture and overlay. They include bare and ordinary
drive paths, ordinary UNC paths, short extended drive and UNC paths,
aliasing and the three long-path capacity boundaries. At MAX_PATH the
fixture observed `0x800700ce`, with insufficient prefixed capacity
it observed `0x8007007a`, and exact capacity succeeded. The direct
executables and harnesses exited 0 on both overlays. The results
reduce the need for PE modification in this narrow fixture scenario.
No fallback redirection was needed or executed.

The two 2,646-byte serial logs matched with SHA-256
`e2f9ecf877f262aef66367ebdaac700e3a7844d76d5c4190014f0fb108116875`.
Transfer ISO SHA-256 is
`b9ab259aed9ee10dd52a08ad1dc7cabea5e97ff66193c4b5b08aea9c8fffa5c0`.
These observations establish owned app-local binding on the tested
stock configuration. They leave actual CPython 3.11.9 binding and
behavior untested.

## C. Unchanged CPython 3.8.10

```bash
nix develop --offline .#default --command bash tools/prepare-cpython38-media.sh
nix develop --offline .#default --command bash tools/run-import-redirection.sh lab --cpython38
nix develop --offline .#default --command bash tools/run-import-redirection.sh staging --cpython38
```

Preparation checked the successful servicing logs and qcow2 integrity
of both previously accepted parent disks. Each new child had its own
role's serviced image as the sole immediate backing file and the
frozen Win7 disk as the final backing file. The launcher verified the
three-image qcow2 chain and verifies the hashes of both serviced
parents before and after each run. The two official x86 and AMD64
3.8.10 archives matched their SHA-256 pins, publisher MD5 values and ZIP
CRC checks. Transfer ISO SHA-256 is
`8c8d68351c7352412661344c20138b3058aedaccab7c1aba95bf44479f46486b`.
The ISO contains only the two untouched 3.8.10 distributions, the
owned workload, and two pinned legacy controls. No PathCch provider is
on this media.

| Serviced parent | SHA-256 |
|---|---|
| LAB | `a76d850d2ed1db6789cd349a95604962ad5d0865c580d34b38d2fcf5fbec3de3` |
| STAGING | `12f8efc31382603b928d655a3036ded77ee266b65b9a39d7fdea6fd2b15abe91` |

Each `--version` invocation printed `Python 3.8.10` and exited 0.
The owned workload reported the expected 32- or 64-bit pointer size,
imported the standard-library modules, calculated sum of squares 285,
normalized and joined Windows paths, round-tripped JSON through a
Unicode-named local file, cleaned up the temporary directory and
started a child interpreter that printed 42. Every workload and
legacy control exited 0. Output and errors were captured together
by the guest batch and serialized to COM1. No traceback or loader
error appeared. The 771-byte logs match byte for byte with SHA-256
`9ad425b4729e8f77531c3ec2c540e1602c60c602910bb2ebaeaa5d2e96b79b61`.

| CPython 3.8.10 check | LAB AMD64 | LAB WOW64 x86 | STAGING AMD64 | STAGING WOW64 x86 |
|---|---|---|---|---|
| Startup and version exit | PASS, 0 | PASS, 0 | PASS, 0 | PASS, 0 |
| Imports, arithmetic, JSON, paths and local file roundtrip | PASS | PASS | PASS | PASS |
| Workload and legacy exits | PASS, 0/0 | PASS, 0/0 | PASS, 0/0 | PASS, 0/0 |

The static UCRT candidate classifications remain useful input for
other binaries. The runtime evidence here applies to the selected
workload on the precise 3.8.10 x86 and AMD64 packages.

## Integrity and stop point

Raw PE reports, manifests, consoles, serial, QMP logs and overlay
chain records remain in `build/m2/{pathcch-parity,pathcch-contract,cpython38}/`.
Each experiment uses its own named child overlays. Returning to the
accepted base or UCRT checkpoint consists of setting these children
aside. The M0 and serviced parent disks stay as the backing images.
No new RAW/NTFS scratch files were needed. All official application
media and VM disks remain outside Git.

**PASS** for collector mock lifecycle checks, repeat and REFERENCE
hashes, all parity assertions, the stock negative control, exact-name
app-local binding, flag-1 cases, and unchanged CPython 3.8.10 runs.
The initial cross-toolchain cache condition was recovered.
Fallback import rewriting and CPython 3.11.9 execution or modification
were **NOT RUN**. No additional Windows servicing was attempted.

All six QMP captures recorded guest shutdown, all six QEMU exit
codes were 0, and all six launcher logs recorded the suite marker
and two successful frozen-base checks. The qcow2 checks and post-run
artifact manifests passed. Both post-run CPython parent hash checks
matched both recorded inputs. The frozen base matched
`180e6901b8e1026b93afa1dab616d85d6c22c0126745f332649d5ce29ad743ae`.
The combined host tool sessions for the contract and CPython launches
returned 143 and omitted the final paired-status line. The independently
captured per-role records include successful shutdown, integrity checks
and accepted guest markers. The filesystem ended with 49 GiB available.
