# M4.2-B.3.3 native trust controls and primary handoff

The maintainer's B.3.2 run passed all seven Windows 7 trust controls. The receipt and backing-chain review clears the existing disposable child for the bounded 24-operation primary verification. The primary run is **NOT RUN**. The handoff changes only the tools-disc launcher and bootstrap dispatch. The verification runner, observer, standalone SignTool and B.2 payload retain their accepted bytes. [B.3.2 correction and pins](2026-12-10-m4-t460p-signature-provider-correction.md)

## Independent review

The native run was `run-20261210T205429Z-0f5d33a1d70b4022b4b130da34cb160b` on Windows 7 Ultimate AMD64 6.1.7601, with PowerShell 2.0, CLR 2.0.50727.8669 and RemoteSigned. Bootstrap exit was 0. SignTool 10.0.19041.1 returned 0 for `verify /?` with the `/kp` policy documented in its output. The guest summary was `PASS_CONTROL_EXITS_PENDING_SEMANTIC_REVIEW`. The table records the subsequent semantic review.

| Control | Child and observer exit | Reviewed result |
| --- | ---: | --- |
| Stock embedded signature | 0 | PASS. `/pa /v` verified System32 `ci.dll`. |
| Unsigned observer | 1 | PASS. `/pa /v` returned `No signature found` for the pinned observer. |
| Known xHCI catalog | 0 | PASS. `/kp /v` verified `iusb3xhc.cat`. |
| Known INF member | 0 | PASS. `/kp /v /c` verified `iusb3xhc.inf` and named `iusb3xhc.cat`. |
| Known SYS member | 0 | PASS. `/kp /v /c` verified `iusb3xhc.sys` and named `iusb3xhc.cat`. |
| Wrong catalog | 1 | PASS. `iusb3hub.cat` rejected `iusb3xhc.inf` with `File not found in the specified catalog` and `File not valid`. |
| Tampered INF | 1 | PASS. The correct xHCI catalog rejected the mutated INF with the same two specific errors. |

All four positive controls each reported one success, zero warnings and zero errors. Each negative reported zero successes, zero warnings and one error. The review matched all eight exact argument vectors, process exits, paired module event and hash records, and header-only provenance rejection files. All 40 distinct observed DLLs were in native System32 and all 40 digests matched the pinned M2.9 AMD64 STAGING export catalog. The seven configured provider pins also matched that catalog. The five observed providers were Crypt32, Cryptnet, ImageHlp, Mssign32 and Wintrust. No load of Mssip32 or Softpub was observed. No conflicting module digest or SDK-private DLL was observed.

The receipt matched all 22 installed package identities reported by M2.9 STAGING DISM against CBS state 112, including the seven profile updates. The nine QFE IDs matched exactly: KB2534111, KB2670838, KB3020369, KB3125574, KB4474419, KB4490628, KB4534310, KB4536952 and KB976902. The receipts contained six trust-store thumbprint inventories, with no error markers. This is native verification in the observed offline trust context. Driver loading, installation and physical admission are **NOT RUN**. [M2.9 profile](2026-12-09-m2-updated-baseline.md)

The 33,581-byte archive SHA-256 is `740d94cd0633239366fe53a74763387ba566d11bec30c7add1fb091d28e89e0e`. Gzip integrity, all 91 unique regular entries, sidecar inventory, 74 latest-run files and byte equality of the 17 prior B.3.1 files passed. The bootstrap pins, copied B.2 manifest and plan, all local B.2 manifest members and the deterministic tampered INF hash passed. The pinned B.2 ISO was rehashed separately.

```bash
bundle=build/m4/b32-export.criKsP/receipts
python3 -B tools/review-t460p-b33-receipts.py \
  "$bundle/guest-receipts.tar.gz" \
  build/m4/b31-export.R3nqPn/b31-receipts.tar.gz \
  build/m4/b3-inputs/driver-signature-verification-b2 \
  build/m2/updated-baseline/staging
```

## Host evidence and cold extraction

The retained B.3.2 host session `build/m4/b32-session.h2H1kA` recorded QEMU exit 0, the backing chain and a clean image check. The image check predates the last child write. A fresh normally locked, read-only `qemu-img info --output=json --backing-chain` and `qemu-img check --output=json` passed after extraction. The chain matched both retained records and consists of three 80-GiB virtual QCOW2 images: `win7-t460p-signature-b3.qcow2` → `win7-m2-updated-baseline-staging.qcow2` → `win7-baseline.qcow2`. The fresh child check reported zero errors. The retained `build/m4/b3-run02/parent-hashes.txt` shows both protected paths passed the earlier hash check. The repository pins are `d425cf4a1b52469830bf0d90e7123736f7a6c9faddc5440b42f380a91187d10f` for STAGING and `180e6901b8e1026b93afa1dab616d85d6c22c0126745f332649d5ce29ad743ae` for M0. Both files retained zero write bits and modification times preceding that hash receipt. Fresh full parent rehashes were **NOT RUN**. The guest operator note records KVM with no NIC. The retained B.3.2 host directory has no launch argv receipt. The unprivileged sandbox `fuser` check could not open a socket. The maintainer's cold extraction, QEMU exit and normal QEMU locking supplied the disk evidence for this review. [Fast parent pins and checks](../tools/run-dpi-baseline-fast.sh)

The maintainer observed `No process specification given` with `fuser --` and `No device is specified` with `ntfs-3g ... --`. Cleanup succeeded after the failed attempts. The temporary successful helper differs from the original in those two argv delimiters. Its `source.txt` binds the child to `/dev/nbd0p2` with NTFS UUID `38CC71FCCC71B4AA`. The recorded mount flags include `ro,nosuid,nodev,noexec` and the successful command requested `norecover`. It exported the archive and inventory without an intermediate RAW disk. The tracked helper now uses the same argument vectors. It retains strict open-file and lock checks, read-only disk and partition verification, UUID and mount checks, cleanup and archive restrictions. Mocked argument, failure, cleanup and archive tests passed. A privileged rerun by Codex was **NOT RUN**.

## ThinkPad preparation and primary run

Use the existing pinned Nix shell and the files already transferred to the ThinkPad. The build reuses local SignTool and observer files and checks their pins. It stages the media twice, compares the complete ISO bytes and verifies the readback. The four shared files `run.cmd`, the runner, the observer and SignTool matched the B.3.2 ISO readback byte-for-byte.

```bash
nix develop --offline --command bash
inputs=build/m4/b3-inputs
out=build/m4/driver-signature-native-b33
payload="$PWD/build/m4/b3-iso/payload.iso"
bash tools/build-t460p-signature-legacy-iso.sh "$out" \
  "$inputs/driver-signature-native-b3-handoff/media/signature-module-observer.exe" \
  "$inputs/signature-test-tools/10.0.19041.1/signtool.exe"
(cd "$out" && sha256sum --check SHA256SUMS)
printf '%s  %s\n' \
  effb2edc9c108e14e077cb5ddde668271af85d2f1a660404d52d9e0e904b9236 "$out/w76-b33-tools.iso" \
  155621340b819cb5076b11c24bf1656b0536e94a070482aca51ba4d8030df0e8 "$payload" |
  sha256sum --check
```

If the output already exists, verify it in place with the two checksum commands or select another fresh directory and update `out`. No physical SSD transfer is required.

| Artifact | SHA-256 |
| --- | --- |
| `w76-b33-tools.iso` (888,832 bytes) | `effb2edc9c108e14e077cb5ddde668271af85d2f1a660404d52d9e0e904b9236` |
| Tools media `SHA256SUMS` | `2f58a9ebac8f6e5043317290e562f06825210ce5dfa425b0123a94fc2343f5f0` |
| `bootstrap.ps1` | `7e77a12405e1ca427fd4adf378f1240e281cd767b1c916231a20a79cad4236c9` |
| `primary.cmd` (CRLF media bytes) | `3d5dbae9b807e94d58593e7ddc64c00445f0cf59d76ccba9717bd73949269f3b` |
| Tested runner | `547b2effb0d8ba903b48a951709bb61d3340a5893d39acd9f9d314f7e8d39093` |
| B.2 payload manifest | `17233c60c348728e0751c6e6e0277bfacf1aef31753d551b64d9be3366527c1d` |
| Observer | `f6099ca5d75c888b1849e81c4519ba5147f31d1b652e1b2a96ed8e03e3769eae` |
| SignTool | `2ac86024b1fe60edc32f43ac6c21fc94999a023f8a1076e43c0806ac55ec7e1e` |

Before launch, confirm the child is shut down, no NBD session holds it and both parent paths remain protected. The following uses the existing lab QEMU profile, a fresh host receipt directory, the same child and two read-only CDs. The command records the NIC-free launch argv. Check the existing hardware profile before starting.

```bash
(
  set -euo pipefail
  child="$PWD/lab/local/win7-t460p-signature-b3.qcow2"
  parent="$PWD/lab/local/win7-m2-updated-baseline-staging.qcow2"
  base="$PWD/lab/local/win7-baseline.qcow2"
  payload="$PWD/build/m4/b3-iso/payload.iso"
  media="$PWD/build/m4/driver-signature-native-b33/w76-b33-tools.iso"
  qemu=$(command -v qemu-system-x86_64)
  bios="$(dirname "$(dirname "$qemu")")/share/qemu/bios-256k.bin"
  test ! -w "$parent" && test ! -w "$base"
  test "$(df -Pk -- "$child" | awk 'END {print $4}')" -ge 8388608
  run=$(mktemp -d "$PWD/build/m4/b33-session.XXXXXX")
  echo "$run"
  qemu-img info --output=json --backing-chain "$child" > "$run/before-chain.json"
  jq -e --arg c "$child" --arg p "$parent" --arg b "$base" '
    (map(.filename) == [$c,$p,$b]) and
    all(.[]; .format == "qcow2" and .["virtual-size"] == 85899345920)
  ' "$run/before-chain.json"
  qemu-img check "$child" > "$run/before-check.txt"
  printf '%s  %s\n' ae6f6aa973aaccc143f57aa960fb035fd9de4daee4ad0cd713322f8c259e7650 "$bios" |
    sha256sum --check
  cmd=("$qemu" -no-user-config -nodefaults -machine pc-i440fx-11.1 -accel kvm
    -cpu host -smp 4 -m 8192 -bios "$bios" -nic none -vga std -display gtk
    -serial "file:$run/serial.log" -monitor none -boot order=c
    -drive "file=$child,format=qcow2,if=ide,index=0"
    -drive "file=$payload,format=raw,if=ide,index=2,media=cdrom,readonly=on"
    -drive "file=$media,format=raw,if=ide,index=3,media=cdrom,readonly=on")
  printf '%q ' "${cmd[@]}" > "$run/launch.txt"
  printf '\n' >> "$run/launch.txt"
  rc=0
  "${cmd[@]}" || rc=$?
  printf '%s\n' "$rc" > "$run/qemu-exit.txt"
  qemu-img info --output=json --backing-chain "$child" > "$run/after-chain.json"
  qemu-img check "$child" > "$run/after-check.txt"
  exit "$rc"
)
```

Confirm D: is the B.2 payload and E: is `W76_B33_TOOLS`. From the guest CMD:

```cmd
E:\primary.cmd
```

At the prompt enter `B3.2 child, M2.9 STAGING parent, QEMU KVM, NIC absent`. Capture the printed receipt path and bootstrap exit. `E:\run.cmd` remains controls-only. The primary launcher requests a new `C:\W76-B3-1\run-<UTC>-<GUID>\primary` directory. The pinned runner revalidates the input, checks help and provenance, and repeats all seven controls before evaluating the 24 operations. There is no resume into a prior receipt directory. On any failure, retain the receipt and stop for review. PowerShell 7 host tests confirmed both switch and exit forwarding to a stand-in child process, and the existing plan tests verified the 24 native argv vectors. End-to-end execution of the new bootstrap and launcher on PowerShell 2 is **NOT RUN**.

| Operations | Fixed plan from B.2 |
| --- | --- |
| 01–04 | Four Lenovo wrapper embedded signatures with `verify /pa /v`. |
| 05–10 | Six catalog signatures with `verify /kp /v`: Optimus Intel, Optimus NVIDIA, standalone Intel, xHCI, USB hub and RST AHCI. |
| 11–16 | Six INF members in that catalog order with `verify /kp /v /c` and the exact catalog path. |
| 17–24 | Eight SYS members with `verify /kp /v /c`: Optimus Intel, two Optimus NVIDIA SYS files, standalone Intel, xHCI, USB hub and two RST AHCI SYS files. |

Keep the entire fresh run receipt tree. After normal shutdown, use an available idle NBD device and the verified NTFS identity. The command below uses the observed `/dev/nbd0p2` and selects only the new run.

```bash
read -r -p 'Fresh run directory basename: ' receipt
[[ $receipt =~ ^run-[0-9]{8}T[0-9]{6}Z-[0-9a-f]{32}$ ]] &&
  sudo bash tools/extract-guest-receipts.sh --cold \
    "$PWD/lab/local/win7-t460p-signature-b3.qcow2" /dev/nbd0 2 38CC71FCCC71B4AA \
    "$PWD/build/m4/b33-${receipt}-receipts" "W76-B3-1/$receipt"
```

Return the archive SHA-256, bootstrap exit and fresh host session receipts. Review all seven repeated control messages, all 24 exact argv and their observed modules, successful SignTool target lines, warning and error totals and the named catalogs for member operations. The automatic primary exit checks provenance and expected process exits. Semantic acceptance requires reviewing the returned streams. Rollback is detachment of the two CDs and retirement of the child after receipt review. Retain the protected parents and all earlier receipts.
