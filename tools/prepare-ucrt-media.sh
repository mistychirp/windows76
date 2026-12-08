#!/usr/bin/env bash
# Run in the pinned default shell only after reviewing the trusted verification transcript.
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ $# != 1 ]]; then
    echo "Usage: bash tools/prepare-ucrt-media.sh DIRECTORY_WITH_VERIFICATION_JSON_AND_LOG" >&2
    exit 2
fi
evidence=$(realpath "$1")
root=build/m2/ucrt-prerequisite
stock=build/m2/ucrt-stock
out=build/m2/ucrt
legacy=build/m2/multi-import/media
msu="$root/package/Windows6.1-KB2999226-x64.msu"
pin=43234d2986ca9b0de75d5183977964d161a8395c3396279ddfc9b20698e5bc34
cab=374c2ef24e52c280fbdc3a0671e967a185f617e4b03761e864f5f532ba57e7d2
if [[ ! -s "$evidence/verification.log" ]] || ! jq -e --arg pin "$pin" --arg cab "$cab" '
    .status == "PASS" and .msu_sha256 == $pin and .cab_sha256 == $cab
    and .package == "Package_for_KB2999226~31bf3856ad364e35~amd64~~6.1.1.7"
    and (.catalogs | length == 8 and (unique | length == 8))
    ' "$evidence/verification.json" > /dev/null; then
    echo "Missing or invalid trusted verification evidence. Servicing media was not created." >&2
    exit 1
fi
printf '%s  %s\n' "$pin" "$msu" | sha256sum --check
sha256sum --check "$stock/SHA256SUMS"
printf '%s  %s\n' \
    7638cbe5b27625df83181730b0f45a2d4f4d043d6c601905eaae621f6b487201 "$legacy/x86/legacy.exe" \
    0347772b545d5ca8ac08ce2b84d6b918fc8ba60270d97b920bb53bb0e403c156 "$legacy/x64/legacy.exe" | sha256sum --check
mkdir "$out"
mkdir -p "$out"/media/{x86,x64}
cp "$evidence"/verification.{json,log} "$out/"
cp "$msu" "$out/media/"
for arch in x86 x64; do
    cp "$stock/media/$arch/probe.exe" "$legacy/$arch/legacy.exe" "$out/media/$arch/"
done
sed 's/$/\r/' lab/ucrt-service.cmd > "$out/media/run.cmd"
xorriso -as mkisofs -J -r -V WIN76_UCRT -o "$out/probes.iso" "$out/media"
sha256sum lab/ucrt-service.cmd tools/{prepare-ucrt-media.sh,run-import-redirection.sh,qmp-lab.py,verify-ucrt-package.ps1} \
    "$out"/verification.{json,log} "$out"/media/*.msu "$out/media/run.cmd" \
    "$out"/media/{x86,x64}/{probe,legacy}.exe "$out/probes.iso" > "$out/SHA256SUMS"
sha256sum --check "$out/SHA256SUMS"
