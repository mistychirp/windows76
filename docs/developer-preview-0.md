# Developer Preview 0 — maintainer-operated VM handoff

This is a **candidate experiment**, not a released integrated image. No guest has been launched by the M5 agent. Use only disposable offline guests; no physical deployment, main merge, trust changes or new servicing is authorized. [Architecture](architecture.md) · [Readiness matrix](../research/integration/developer-preview-0.md)

## 1. Prepare/reuse the private kit

**Current pre-runtime corrected kit:** `build/m5/dp0-kit-preruntime-fix-a`, manifest SHA256 `2751cedc1b811a79749b38d32d7358526e5c4006cfff5d38e71b762aa12982a4`. Reuse it without rebuilding. Original `dp0-kit-release-a/b` remain preserved historical inputs but contain the superseded CLR cleanup/drive-root bugs. The corrected copy changes only installer/README/manifest; application/provider binaries are unchanged. [Focused correction evidence](../reports/2026-12-10-m5-preruntime-correction.md)

The original assembly commands are retained below for reference. Skip assembly for the first runtime test and use the pinned corrected kit above.

```bash
mkdir -p build/m5
python3 -I tools/prepare-developer-preview.py \
  build/m5/inputs/python-archives \
  /home/misty/Windows76-transfer/parity-v1 \
  /home/misty/windows76/build/m3/npp-source-build-worktree/build/m3/npp-source-build/media-final-a/media/APP/notepad++.exe \
  /home/misty/windows76/build/m3/npp-source-build-worktree/build/m3/npp-source-build/media-final-a/media/SOURCE/notepad-plus-plus-v8.8.8.tar.gz \
  build/m5/dp0-kit-new
(cd build/m5/dp0-kit-new && sha256sum --check SHA256SUMS)
sha256sum build/m5/dp0-kit-new/SHA256SUMS
```

The Python archive directory contains the pinned `python-3.11.9-embed-win32.zip` and `python-3.11.9-embed-amd64.zip`. Exact SHA256 pins are in the builder/readiness matrix. If missing, request maintainer sync or retrieve official Python.org artifacts into separate new empty directories and verify pins; no unpinned substitutes or rebuilds. Reuse a verified retained kit rather than recreating it. Record kit manifest SHA256 independently for the guest operator. Public distribution/licensing not cleared.

Optional **data transfer disc only**, created locally by maintainer after review (not a combined modified Windows ISO):

```bash
nix develop --offline --no-write-lock-file .#default --command \
  xorriso -as mkisofs -J -r -V W76_DP0 -o build/m5/dp0-transfer-new.iso build/m5/dp0-kit-preruntime-fix-a
sha256sum build/m5/dp0-transfer-new.iso
# Read back to a fresh directory with 7z; compare trees/check SHA256SUMS before use.
```

Keep Windows input media and proprietary driver bundles out of the kit. Existing media transfer by private read-only method is also acceptable if it does not add broad shared-folder access or expose host secrets.

## 2. Prepare a fresh guest from the accepted M2.9 parent

On the machine holding the accepted disks, use the existing pinned `nix develop --offline` environment. Confirm parent/M0 are shut down, immutable and not mounted/NBD-attached. Resolve absolute paths from that machine's checkout; no disk assumed present here. Parent pins:

- M2.9 STAGING: `d425cf4a1b52469830bf0d90e7123736f7a6c9faddc5440b42f380a91187d10f`.
- M0: `180e6901b8e1026b93afa1dab616d85d6c22c0126745f332649d5ce29ad743ae`.

Follow fast structural policy for routine repeats and relevant full audits for baseline adoption/integrity/acceptance gates; record FAST PASS vs full SHA256 NOT RUN explicitly. No hashing unrelated five-parent histories. If prior integrity receipt is unavailable or path/metadata/chain changed, stop for the relevant audit. Never use repair mode or clear a live lock.

The following is a **maintainer-run template**, not executed by the agent. It creates only a new disposable child and output directory; never reuse the signature child as DP0. Input dirs must already exist. Set `MEDIA` to the verified read-only data ISO and `ISO_PIN` to its independently recorded SHA256. Use fresh child/session names for each repeat.

```bash
set -euo pipefail
parent=$(realpath lab/local/win7-m2-updated-baseline-staging.qcow2)
base=$(realpath lab/local/win7-baseline.qcow2)
child="$PWD/lab/local/win7-dp0-lab-01.qcow2"
run="$PWD/build/m5/dp0-vm-lab-01"
: "${MEDIA:?absolute verified data ISO path required}"
: "${ISO_PIN:?SHA256 of data ISO required}"
test ! -e "$child" && test ! -e "$run"
test ! -w "$parent" && test ! -w "$base"
test "$(df -Pk lab/local | awk 'END {print $4}')" -ge 8388608
mkdir "$run"
qemu-img info --output=json --backing-chain "$parent" > "$run/parent-chain.json"
jq -e --arg p "$parent" --arg b "$base" '
  length == 2 and map(.filename) == [$p,$b] and
  all(.[]; .format == "qcow2" and .["virtual-size"] == 85899345920)
' "$run/parent-chain.json"
printf '%s  %s\n' "$ISO_PIN" "$MEDIA" | sha256sum --check
qemu-img create -f qcow2 -F qcow2 -b "$parent" "$child"
qemu-img info --output=json --backing-chain "$child" > "$run/before-chain.json"
jq -e --arg c "$child" --arg p "$parent" --arg b "$base" '
  length == 3 and map(.filename) == [$c,$p,$b] and all(.[]; .format == "qcow2")
' "$run/before-chain.json"
qemu=$(command -v qemu-system-x86_64)
bios="$(dirname "$(dirname "$qemu")")/share/qemu/bios-256k.bin"
printf '%s  %s\n' ae6f6aa973aaccc143f57aa960fb035fd9de4daee4ad0cd713322f8c259e7650 "$bios" | sha256sum --check
"$qemu" --version > "$run/qemu-version.txt"
git rev-parse HEAD > "$run/commit.txt"
cmd=("$qemu" -no-user-config -nodefaults -machine pc-i440fx-11.1 -accel kvm
  -cpu host -smp 4 -m 8192 -bios "$bios" -nic none -vga std -display gtk
  -serial "file:$run/serial.log" -monitor none -boot order=c
  -drive "file=$child,format=qcow2,if=ide,index=0"
  -drive "file=$MEDIA,format=raw,if=ide,index=2,media=cdrom,readonly=on")
printf '%q ' "${cmd[@]}" > "$run/launch.txt"
printf '\n' >> "$run/launch.txt"
rc=0; "${cmd[@]}" || rc=$?
printf '%s\n' "$rc" > "$run/qemu-exit.txt"
qemu-img info --output=json --backing-chain "$child" > "$run/after-chain.json"
jq -e --arg c "$child" --arg p "$parent" --arg b "$base" '
  length == 3 and map(.filename) == [$c,$p,$b] and
  all(.[]; .format == "qcow2" and .["virtual-size"] == 85899345920)
' "$run/after-chain.json"
qemu-img check --output=json "$child" > "$run/after-check.json"
jq -e '.["check-errors"] == 0 and ((.corruptions // 0) == 0)' "$run/after-check.json"
printf '%s  %s\n' "$ISO_PIN" "$MEDIA" | sha256sum --check
test "$rc" = 0
```

Post-run review requires zero image-check errors and exactly the same protected parent/base links; mutable allocation metadata need not compare byte-for-byte. Use normal shutdown, not abrupt window close. No fresh baseline acceptance merely from `qemu-exit=0`. Do not change firmware, enable a NIC or install guest display drivers to satisfy this template.

## 3. Actual guest workload

In native standard-user CMD/PowerShell, confirm transfer drive/volume, snapshot/child identity and M2.9 build/package state. Use [kit README](../lab/developer-preview.txt) verbatim with the independent manifest pin:

Stock Windows 7 defaults to **Restricted**, so bare `-File` commands can be blocked. After independent hash verification and script review, the maintainer may explicitly choose **process-scoped RemoteSigned** for each invocation, without persistent policy changes:

```bat
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -Command "Get-ExecutionPolicy -List"
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File D:\developer-preview.ps1 -Action verify -ExpectedManifest HHH
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File D:\developer-preview.ps1 -Action install -ExpectedManifest HHH
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File "%LOCALAPPDATA%\Windows76\DeveloperPreview0\developer-preview-smoke.ps1" -Output C:\W76-DP0-smoke-01
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File D:\developer-preview.ps1 -Action uninstall
```

Replace `HHH` with the corrected independently recorded manifest pin; stop on any nonzero exit. The process switch does not persist CurrentUser/LocalMachine policy or override Group Policy. Remote-marked unsigned files can still be blocked by RemoteSigned: report and stop rather than using Bypass, automatically unblocking files, importing trust roots or making persistent `Set-ExecutionPolicy` changes. This is an explicit maintainer-controlled option, not an action performed by the installer. Repeat the same process option for reinstall and second smoke if selected.

1. Record stock desktop/apps and DWM/Aero before installation; run retained x64/WOW64 M0 smoke and legacy controls if available, checking their accepted pins first.
2. Verify transfer kit; install to `%LOCALAPPDATA%\Windows76\DeveloperPreview0` with the pinned manifest. Stop on any nonzero exit. No elevation/ExecutionPolicy bypass.
3. Run both-bitness Python smoke with a fresh external scratch path. Require correct app-local provider paths, Unicode roundtrip, subprocess and exits0. Run selected native extension/Toolhelp controls using existing unchanged M2.10-B media when available.
4. Use installed source-control editor for UTF-8 create/save/Find/close/reopen; record clean exits and exact saved bytes. Select GDI app-locally only if required. Failure is evidence, not a reason to force WARP or inject graphics/DPI globally.
5. Recheck stock shell/apps, then close all DP0 processes. Run trusted transfer deactivation; active path must disappear and retired tree must preserve user file/config. Reinstall and repeat smoke. Verify immutable payload hashes against media (user editor config/working files are expected changes and must not be mistaken for immutable input corruption).
6. Shut down normally, review host checks. Archive only sanitized logs/hashes, not proprietary memory/binaries or personal paths. Restore/discard only the disposable child according to the approved workflow; prove snapshot rollback separately, not from directory rename.

QEMU standard VGA does not establish Aero. For the Aero desktop gate, use a separately reviewed disposable child of the existing accepted graphics-profile lineage and capture driver/transfer provenance and snapshot identity first. Do not silently call it the byte-identical M2.9 QEMU parent. Existing VirtualBox presentation failures are limitations, not a new repair task.

## 4. Independent repeat / smallest missing gates

- Repeat DP0 from a **new** child and standard-user install, not reuse the previous installed profile. Compare immutable kit pins and workload results; retain all failures.
- Close existing M2.10-B STAGING and PE review with unchanged controls ISO `fc7866e62a332cad2a531fcb8eef4a2008a879d0c102078c7b1a2181db85aab6`. Existing `tools/run-cpython-native-controls.sh run staging` / `verify staging` includes historical broad parent hashing; use only when its documented inputs are actually present and approved. It is not launched here. Do not weaken historical helper checks just to avoid a blocked prerequisite.
- First real DP0 Windows7 PS2 lifecycle run is essential. Host tests are not Windows tests. Native extension staging, graphical guest lineage, full acceptance audit and snapshot rollback remain explicit gates, not hidden prerequisites that stop useful initial candidate testing.
- No physical T460p deployment until recovery, separate approval and relevant verification gates. No combined Windows image, driver bundle or image-builder implementation in this slice.
