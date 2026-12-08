#!/usr/bin/env bash
# Run in the pinned default shell. Packages are extracted as data on the host.
set -euo pipefail
cd "$(dirname "$0")/.."
out=build/m2/cpython38
downloads=build/m2/dependency-inventory/downloads
legacy=build/m2/multi-import/media
mkdir "$out"
mkdir -p "$out"/media/{x86,x64}
for role in lab staging; do
    run="build/m2/ucrt/$role"
    disk="lab/local/win7-m2-ucrt-$role.qcow2"
    test "$(cat "$run/qemu-exit.txt")" = 0
    tr -d '\r' < "$run/serial.log" | grep -Fx 'W76UCRT-SUITE-END aggregate=0'
    qemu-img check "$disk" > "$out/parent-$role-check.txt"
    sha256sum "$disk" >> "$out/parents.sha256"
done
printf '%s  %s\n' \
    7638cbe5b27625df83181730b0f45a2d4f4d043d6c601905eaae621f6b487201 "$legacy/x86/legacy.exe" \
    0347772b545d5ca8ac08ce2b84d6b918fc8ba60270d97b920bb53bb0e403c156 "$legacy/x64/legacy.exe" | sha256sum --check
python3 -B - "$downloads" "$out/media" <<'PY'
from pathlib import Path
import importlib.util
import sys
spec = importlib.util.spec_from_file_location("extractor", "tools/extract-cpython-inventory.py")
extractor = importlib.util.module_from_spec(spec)
spec.loader.exec_module(extractor)
downloads, media = map(Path, sys.argv[1:])
for arch, tag in (("x86", "win32"), ("x64", "amd64")):
    extractor.extract(downloads / f"python-3.8.10-embed-{tag}.zip", media / arch / "python")
PY
for arch in x86 x64; do cp "$legacy/$arch/legacy.exe" "$out/media/$arch/"; done
cp lab/cpython38-smoke.py "$out/media/smoke.py"
sed 's/$/\r/' lab/cpython38-smoke.cmd > "$out/media/run.cmd"
xorriso -as mkisofs -J -r -V WIN76_PY38 -o "$out/probes.iso" "$out/media"
sha256sum lab/cpython38-smoke.{py,cmd} tools/{prepare-cpython38-media.sh,run-import-redirection.sh,qmp-lab.py,extract-cpython-inventory.py} \
    "$downloads"/python-3.8.10-embed-{win32,amd64}.zip "$out/parents.sha256" \
    "$out"/media/{smoke.py,run.cmd} "$out"/media/{x86,x64}/legacy.exe \
    "$out"/media/{x86,x64}/python/* "$out/probes.iso" > "$out/SHA256SUMS"
sha256sum --check --quiet "$out/SHA256SUMS"
