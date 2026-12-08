#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
out=build/m2/ucrt-stock
mkdir -p build/m2
mkdir "$out"
mkdir -p "$out"/{media,rebuild}/{x86,x64}
for arch in x86 x64; do
    case "$arch" in
        x86) shell=win32; target=i686-w64-mingw32 ;;
        x64) shell=win64; target=x86_64-w64-mingw32 ;;
    esac
    nix develop --offline ".#$shell" --command bash -euc '
        out=$1 arch=$2 target=$3
        cc="$target-gcc"
        "$cc" -v 2>"$out/compiler-$arch.log"
        test "$("$cc" -dumpmachine)" = "$target"
        for directory in media rebuild; do
            "$cc" -std=c17 -O2 -Wall -Wextra -Werror -static -DWINVER=0x0601 -D_WIN32_WINNT=0x0601 \
                -Wl,--major-os-version,6,--minor-os-version,1,--subsystem,console:6.1,--no-insert-timestamp \
                lab/ucrt-probe.c -o "$out/$directory/$arch/probe.exe"
        done
        cmp "$out/media/$arch/probe.exe" "$out/rebuild/$arch/probe.exe"
        "$target-objdump" -f -p "$out/media/$arch/probe.exe" > "$out/pe-$arch.txt"
    ' bash "$out" "$arch" "$target"
done
sed 's/$/\r/' lab/ucrt-stock.cmd > "$out/media/run.cmd"
nix develop --offline .#default --command xorriso -as mkisofs \
    -J -r -V WIN76_UCRT_STOCK -o "$out/probes.iso" "$out/media"
sha256sum flake.{nix,lock} lab/ucrt-{probe.c,stock.cmd} \
    tools/{build-ucrt-probes.sh,run-import-redirection.sh,qmp-lab.py} \
    "$out"/{media,rebuild}/{x86,x64}/probe.exe "$out/media/run.cmd" "$out/probes.iso" > "$out/SHA256SUMS"
sha256sum --check "$out/SHA256SUMS"
