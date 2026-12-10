#!/usr/bin/env bash
# Build the small private tools disc. Reuse the B.2 payload disc unchanged.
set -euo pipefail
export LC_ALL=C TZ=UTC SOURCE_DATE_EPOCH=1767225600
cd "$(dirname "$0")/.."
out=${1:?provide a fresh output directory}
observer=${2:?provide the pinned observer EXE}
candidate=${3:?provide the pinned SDK 19041.1 SignTool EXE}
test ! -e "$out"
printf '%s  %s\n' \
    f6099ca5d75c888b1849e81c4519ba5147f31d1b652e1b2a96ed8e03e3769eae "$observer" \
    2ac86024b1fe60edc32f43ac6c21fc94999a023f8a1076e43c0806ac55ec7e1e "$candidate" |
    sha256sum --check
runner=tools/run-t460p-signature-native.ps1
bootstrap=lab/t460p-signature-bootstrap.ps1
runner_hash=$(sha256sum "$runner" | cut -d' ' -f1)
grep -Fx "\$runnerPin = '$runner_hash'" "$bootstrap" >/dev/null

mkdir -p "$out"/{media,repeat}/candidate
for dir in media repeat; do
    stage="$out/$dir"
    cp "$runner" "$stage/"
    cp "$bootstrap" "$stage/bootstrap.ps1"
    cp "$observer" "$stage/signature-module-observer.exe"
    cp "$candidate" "$stage/candidate/signtool.exe"
    sed 's/$/\r/' lab/t460p-signature-run.cmd >"$stage/run.cmd"
    sed 's/$/\r/' lab/t460p-signature-primary.cmd >"$stage/primary.cmd"
    (
        cd "$stage"
        sha256sum bootstrap.ps1 candidate/signtool.exe primary.cmd run-t460p-signature-native.ps1 \
            run.cmd signature-module-observer.exe >SHA256SUMS
        sha256sum --check SHA256SUMS
    )
    find "$stage" -exec touch -h -d "@$SOURCE_DATE_EPOCH" {} +
    xorriso -as mkisofs -J -r -V W76_B33_TOOLS -o "$out/$dir.iso" "$stage"
done
cmp "$out/media.iso" "$out/repeat.iso"
mv "$out/media.iso" "$out/w76-b33-tools.iso"
xorriso -osirrox on -indev "$out/w76-b33-tools.iso" -extract / "$out/readback"
diff -qr "$out/media" "$out/readback"
(cd "$out/readback" && sha256sum --check SHA256SUMS)
(cd "$out" && sha256sum w76-b33-tools.iso media/SHA256SUMS >SHA256SUMS)
