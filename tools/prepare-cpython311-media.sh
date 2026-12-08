#!/usr/bin/env bash
# Run in the pinned default shell. CPython archives are read as data on the host.
set -euo pipefail
cd "$(dirname "$0")/.."
out=build/m2/cpython311
downloads=build/m2/dependency-inventory/downloads
legacy=build/m2/multi-import/media
mkdir "$out"
mkdir -p "$out"/media/{x86,x64}
printf '%s  %s\n' \
    a76d850d2ed1db6789cd349a95604962ad5d0865c580d34b38d2fcf5fbec3de3 lab/local/win7-m2-ucrt-lab.qcow2 \
    12f8efc31382603b928d655a3036ded77ee266b65b9a39d7fdea6fd2b15abe91 lab/local/win7-m2-ucrt-staging.qcow2 > "$out/parents.sha256"
sha256sum --check "$out/parents.sha256"
for role in lab staging; do
    run="build/m2/ucrt/$role"
    disk="lab/local/win7-m2-ucrt-$role.qcow2"
    test "$(cat "$run/qemu-exit.txt")" = 0
    tr -d '\r' < "$run/serial.log" | grep -Fx 'W76UCRT-SUITE-END aggregate=0'
    qemu-img check "$disk" > "$out/parent-$role-check.txt"
done
printf '%s  %s\n' \
    7638cbe5b27625df83181730b0f45a2d4f4d043d6c601905eaae621f6b487201 "$legacy/x86/legacy.exe" \
    0347772b545d5ca8ac08ce2b84d6b918fc8ba60270d97b920bb53bb0e403c156 "$legacy/x64/legacy.exe" | sha256sum --check
python3 -B tools/prepare-cpython311-apps.py "$downloads" "$out/media"
for arch in x86 x64; do cp "$legacy/$arch/legacy.exe" "$out/media/$arch/"; done
nix develop --offline .#win64 --command x86_64-w64-mingw32-gcc \
    -std=c17 -O2 -Wall -Wextra -Werror -static -DWINVER=0x0601 -D_WIN32_WINNT=0x0601 \
    -Wl,--major-os-version,6,--minor-os-version,1,--subsystem,console:6.1,--no-insert-timestamp \
    lab/cpython311-runner.c -o "$out/media/runner.exe"
cp lab/cpython311-smoke.py "$out/media/smoke.py"
sed 's/$/\r/' lab/cpython311-runtime.cmd > "$out/media/run.cmd"
xorriso -as mkisofs -J -r -V WIN76_PY311 -o "$out/probes.iso" "$out/media"
sha256sum flake.{nix,lock} lab/cpython311-{runner.c,runtime.cmd,smoke.py} \
    tools/{prepare-cpython311-media.sh,prepare-cpython311-apps.py,run-import-redirection.sh,qmp-lab.py,extract-cpython-inventory.py} \
    "$downloads"/python-3.11.9-embed-{win32,amd64}.zip "$out/parents.sha256" \
    "$out"/media/{smoke.py,run.cmd,runner.exe} "$out"/media/{x86,x64}/legacy.exe \
    "$out"/media/{x86,x64}/{negative,positive}/* "$out/probes.iso" > "$out/SHA256SUMS"
sha256sum --check --quiet "$out/SHA256SUMS"
