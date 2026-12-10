# M4.2-B.3.2 — provider pin correction and native loader evidence

The scoped correction starts at `e6a60de4c0b052077c28a3bb1735f725b962319b`
on `m4/hardware-inventory`. The current session did not execute a
guest. The B.3.1 observations below come from the maintainer's offline
Windows 7 disposable child. [Previous legacy correction](2026-12-10-m4-t460p-signature-legacy-correction.md) ·
[Native trust acceptance rules](2026-12-10-m4-t460p-signature-native-preparation.md#guest-commands--controls-first)

## B.3.1 archive review

The original archive remains local at
`build/m4/b31-export.R3nqPn/b31-receipts.tar.gz`. SHA-256
`348d4f2b99c739aab1e577a5207f829e98ded9ed47b5a8f23bbae721beea36df`,
14,677 bytes, and 17 unique regular-file entries passed. The review
read all gzip data and parsed the tar in memory. It confirmed the
archived manifest and operations table against the existing B.2 pins.
Two bootstrap receipts show pinned inputs and PowerShell 2.0 /
CLR 2.0.50727.8669 on native AMD64. One contains the complete controls
capture and `runner_exit=2`. The preceding record contains no
runner exit. The recorded runner exit agrees with the maintainer's
bootstrap exit of 2 because the bootstrap propagates it.

| Observation | Result |
|---|---|
| B.3.1 bootstrap and runner on native Windows 7 | PASS to the native help stage. |
| Standalone SignTool 10.0.19041.1 loading | PASS for `verify /?`. Child and observer exit 0. Stderr contains help including `/kp`. |
| Loader image and DLL evidence | PASS at observed scope. One matching SignTool image and 29 distinct loaded DLLs under `C:\Windows\System32`. The observer recorded no SDK-private DLLs. |
| Provider identity gate | BLOCKED in B.3.1. `provenance_complete=False` and the runner exited 2 before controls. |
| Trust semantics | NOT RUN. The archive has no `controls.tsv` or `results.tsv`. The seven controls and primary verification remain outstanding. |

## Independent provider audit and correction

Both accepted M2.9 AMD64 catalogs still hash to
`d3c09f211be28ab51bb1339a8a0158f4054089e004521a8678aee8c8261c3beb`.
The seven provider files and signed `ci.dll` in both cold System32
extractions independently match their respective catalog entries. The
authoritative `wintrust.dll` entry is
`804c0fac9b3b0f9686b3fe8a1c60e8ffcc6f8b2cd95cda7a8c8c2ff380ec791e`.
The 62-character B.3.1 source pin omitted `8c`, causing the false
provenance result. The guest's Wintrust, Crypt32 and Mssign32 observations
agree with the independently established pins. The other six provider
pins and the signed-control pin required no changes. Their complete
values are auditable through the runner and the reviewer below.
[Accepted baseline catalogs](2026-12-09-m2-updated-baseline.md)

```bash
receipt=build/m4/b31-export.R3nqPn/b31-receipts.tar.gz
for role in lab staging; do
  python3 -B tools/review-t460p-b31-receipts.py "$receipt" \
    "build/m2/updated-baseline/$role/results/stock-x64.json"
done
```

The runner validates every configured SHA-256 pin before starting
observation. It also checks the exact digest format of each B.2 manifest
entry. The bootstrap now validates its four embedded digest pins
before use. The per-invocation `*.provenance-rejections.tsv` records
the module path, expected digest, actual digest and reason for
rejected image/provider rows. Missing providers and inventory
failures retain explicit reasons. The stock path checks, prohibited
SDK module check, required Wintrust/Crypt32 checks for trust operations,
child/observer exit agreement and both-stream requirements still
gate admission. A valid-length digest mismatch remains a rejection.
The controls-only bootstrap remains the default.

Host PowerShell 7.6.9 tests passed the parser, four malformed-pin cases
including the truncated pin, six module-provenance cases including a
valid-length mismatch, and all 24 native command vectors. The
synthetic observer exercised four numeric exits and six blocked
receipt paths, including a zero-exit child with a wrong provider
digest and an exact diagnostic row. The original host trace and
repeated tests used owned fixture bytes. The new runner's PowerShell
2.0 runtime remains **NOT RUN**.

## ThinkPad local build and readback

Use the revised shared builder from the repository root with xorriso
1.5.8.pl02. These are the already transferred local B.3 paths on
ThinkPad. The fresh output directory will contain two independently
staged byte-identical images, the staged and readback trees, and the
outer manifest.

```bash
inputs=build/m4/b3-inputs
out=build/m4/driver-signature-native-b32
bash tools/build-t460p-signature-legacy-iso.sh "$out" \
  "$inputs/driver-signature-native-b3-handoff/media/signature-module-observer.exe" \
  "$inputs/signature-test-tools/10.0.19041.1/signtool.exe"
(cd "$out" && sha256sum --check SHA256SUMS)
```

If only the old B.3.1 tools ISO is available locally, recover the same
two already pinned executables from it. This route was also tested and
produced an identical corrected ISO. Use a fresh output directory.

```bash
(
  set -e
  old=build/m4/b3-iso/w76-b31-tools.iso
  printf '%s  %s\n' bff16708ffc7921bbd7fef11f9a0abef425f045f0e86b771a1064652935b855a "$old" |
    sha256sum --check
  scratch=$(mktemp -d)
  trap 'chmod -R u+w -- "$scratch" && rm -rf -- "$scratch"' EXIT
  xorriso -osirrox on -indev "$old" -extract / "$scratch"
  (cd "$scratch" && sha256sum --check SHA256SUMS)
  bash tools/build-t460p-signature-legacy-iso.sh build/m4/driver-signature-native-b32 \
    "$scratch/signature-module-observer.exe" "$scratch/candidate/signtool.exe"
)
```

| File | SHA-256 |
|---|---|
| `w76-b32-tools.iso` (886,784 bytes) | `675a42067105de10610909f9cf0b603100e76ccdcc9d72a0ef282eca6acbfc28` |
| Embedded `SHA256SUMS` | `1a96fcd5812846427e78c2f0ff529a4219ba1c1915fddad3cf5da67b9ca7d71e` |
| `bootstrap.ps1` | `8d4a62f313bf2c011e55b5a678ee0e9798f9ade28fdc8e928d46069288af10e6` |
| `run-t460p-signature-native.ps1` | `547b2effb0d8ba903b48a951709bb61d3340a5893d39acd9f9d314f7e8d39093` |
| Unchanged B.2 payload ISO | `155621340b819cb5076b11c24bf1656b0536e94a070482aca51ba4d8030df0e8` |
| Unchanged SignTool | `2ac86024b1fe60edc32f43ac6c21fc94999a023f8a1076e43c0806ac55ec7e1e` |
| Unchanged observer | `f6099ca5d75c888b1849e81c4519ba5147f31d1b652e1b2a96ed8e03e3769eae` |

Both fresh builds compared ISO bytes and the complete readback tree.
The reused B.2 payload files and payload ISO reverified. The first
fallback test could not remove a read-only scratch subdirectory. A
rerun restored owner write permission on that scratch tree before
cleanup and passed. No additional physical transfer is needed when
either local form is present.

For the next maintainer-operated attempt, keep the same offline
disposable child and D: payload. Replace only the read-only tools
attachment at E: with `W76_B32_TOOLS` and run `E:\run.cmd`. Return
the fresh receipt folder and console exit. Review the rejection log,
actual control semantics, and stock DLL provenance before any
explicit primary run. The new boot, trust controls, primary
verification, OS servicing, and full QCOW2 hashing were **NOT RUN**.

## Reusable cold extraction

Use an already available idle NBD device and the NTFS UUID and
partition number recorded for the specific Windows guest volume.
Keep the guest powered off and prevent anyone else from starting it
until extraction finishes. The helper requires a regular QCOW2 file,
normal QEMU locking and a root open-file check. It reserves the chosen
NBD device, verifies the read-only NBD disk and partition, checks the
NTFS identity, and mounts read-only without recovery. It uses no
whole-disk RAW image. It does not configure NBD or load a host module.

```bash
sudo bash tools/extract-guest-receipts.sh --cold "$child_qcow2" /dev/nbd0 \
  "$windows_partition_number" "$expected_ntfs_uuid" "$fresh_output" \
  W76-B3-1/run-YYYYMMDDTHHMMSSZ-replace-with-receipt-id
sudo sh -c 'cd "$1" && sha256sum --check SHA256SUMS' sh "$fresh_output"
```

Supply the exact printed guest directory. Multiple explicitly selected
`W76-*` or `Windows76-*` receipt directories are accepted. The archive
includes regular TXT, TSV, CSV, LOG, JSON and `SHA256SUMS` receipts.
The helper rejects empty selections, traversal, symlink directory
components and duplicate selected files. It writes the archive digest,
per-file inventory and source record to the fresh private output.
It unmounts before disconnecting. If unmount fails, it reports the
remaining mount and leaves its NBD device attached for recovery.
[QEMU NBD read-only option](https://www.qemu.org/docs/master/tools/qemu-nbd.html) ·
[NTFS-3G recovery options](https://github.com/tuxera/ntfs-3g/wiki/Manual)

`python3 -B tools/test-extract-guest-receipts.py` passed argument,
unavailable-device, contents and empty-archive cases, plus mocked
cleanup for attach/mount failures and refused unmount. Those tests
used ordinary temporary directories and shell fakes. A real mount by
the new helper is **NOT RUN**. The production NBD procedure is
derived from the maintainer's successful B.3.1 read-only extraction.
