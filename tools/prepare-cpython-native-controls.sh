#!/usr/bin/env bash
# Build the small M2.10-B read-only transfer media, never modify guest parents.
set -euo pipefail
cd "$(dirname "$0")/.."
root=build/m2/updated-cpython-runtime
out="$root/controls"
downloads=build/m2/dependency-inventory/downloads
updated_iso=build/m2/updated-baseline/probes.iso
test -f "$root/replay-lab/verified-pass"
test -f "$root/replay-staging/verified-pass"
cmp "$root/replay-lab/serial.log" "$root/replay-staging/serial.log"
sha256sum --check "$root/protected.sha256"
printf '%s  %s\n' e43da45a8962514d1c8bddfaa509b9c9e9e3c14f771e4227e95067a2189ec975 "$updated_iso" | sha256sum --check
available=$(df -Pk -- "$root" | awk 'END {print $4}')
[[ "$available" =~ ^[0-9]+$ && "$available" -ge 8388608 ]]
mkdir "$out"
mkdir -p "$out"/media/{x86,x64} "$out/repeat"
python3 -B tools/prepare-cpython311-apps.py "$downloads" "$out/media"
python3 -B - "$downloads" "$out/media" <<'PY'
from pathlib import Path
import importlib.util
import sys
spec = importlib.util.spec_from_file_location("extractor", "tools/extract-cpython-inventory.py")
extractor = importlib.util.module_from_spec(spec)
spec.loader.exec_module(extractor)
downloads, media = map(Path, sys.argv[1:])
for arch, tag in (("x86", "win32"), ("x64", "amd64")):
    extractor.extract(downloads / f"python-3.8.10-embed-{tag}.zip", media / arch / "python38")
    assert not (media / arch / "python38" / "api-ms-win-core-path-l1-1-0.dll").exists()
PY
for arch in x86 x64; do
    for file in legacy.exe loader.exe w76fixture.dll; do
        xorriso -osirrox on -indev "$updated_iso" -extract "/$arch/$file" "$out/media/$arch/$file"
    done
done
printf '%s  %s\n' \
    7638cbe5b27625df83181730b0f45a2d4f4d043d6c601905eaae621f6b487201 "$out/media/x86/legacy.exe" \
    0347772b545d5ca8ac08ce2b84d6b918fc8ba60270d97b920bb53bb0e403c156 "$out/media/x64/legacy.exe" | sha256sum --check
nix develop --offline .#win64 --command bash -euc '
    out=$1
    cc=x86_64-w64-mingw32-gcc
    test "$("$cc" -dumpmachine)" = x86_64-w64-mingw32
    for dir in media repeat; do
        "$cc" -std=c17 -O2 -Wall -Wextra -Werror -static -DWINVER=0x0601 -D_WIN32_WINNT=0x0601 \
            -Wl,--major-os-version,6,--minor-os-version,1,--subsystem,console:6.1,--no-insert-timestamp \
            lab/cpython-native-runner.c -o "$out/$dir/runner.exe"
    done
    cmp "$out/media/runner.exe" "$out/repeat/runner.exe"
    x86_64-w64-mingw32-objdump -f -p "$out/media/runner.exe" > "$out/runner-pe.txt"
' bash "$out"
cp lab/cpython38-smoke.py "$out/media/smoke38.py"
cp lab/cpython-native-controls.py "$out/media/native.py"
sed 's/$/\r/' lab/cpython-native-controls.cmd > "$out/media/run.cmd"
xorriso -as mkisofs -J -r -V WIN76_PYCONTROL -o "$out/probes.iso" "$out/media"
{
    sha256sum flake.{nix,lock} lab/cpython-native-{runner.c,controls.py,controls.cmd} \
        lab/cpython38-smoke.py tools/{prepare-cpython-native-controls.sh,run-cpython-native-controls.sh,prepare-cpython311-apps.py,extract-cpython-inventory.py} \
        "$downloads"/python-{3.8.10,3.11.9}-embed-{win32,amd64}.zip "$root/protected.sha256" "$out/probes.iso"
    find "$out/media" -type f -print0 | sort -z | xargs -0 sha256sum
} > "$out/SHA256SUMS"
sha256sum --check --quiet "$out/SHA256SUMS"
sha256sum --check "$root/protected.sha256"
sha256sum "$out/probes.iso" "$out/media/runner.exe"
echo "M2.10-B MEDIA READY"
