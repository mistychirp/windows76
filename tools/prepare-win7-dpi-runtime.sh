#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
root=build/m3/win7-dpi-internals
bash tools/build-win7-dpi-internals.sh
sha256sum --check "$root/SHA256SUMS"
sed 's/$/\r/' lab/win7-dpi-runtime.cmd > "$root/media/run.cmd"
sed 's/$/\r/' lab/win7-dpi-runtime.ps1 > "$root/media/run.ps1"
xorriso -as mkisofs -J -r -V W76_DPI_INTERNALS -o "$root/probes.iso" "$root/media"
sha256sum lab/win7-dpi-runtime.{cmd,ps1} tools/prepare-win7-dpi-runtime.sh \
    "$root"/media/{x86,x64}/dpi-internals.exe "$root/media/run.cmd" "$root/media/run.ps1" "$root/probes.iso" > "$root/RUNTIME-SHA256SUMS"
sha256sum --check "$root/RUNTIME-SHA256SUMS"
echo 'M3.2-B RUNTIME MEDIA READY (build only)'
