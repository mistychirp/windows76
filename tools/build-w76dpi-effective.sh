#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
out=${1:-build/m3/w76dpi-effective}
test ! -e "$out"
bash tools/build-w76dpi.sh "$out/control"
for dir in media repeat; do
    mkdir -p "$out/$dir"/{x86,x64,control}
    cp -R "$out/control/media/." "$out/$dir/control/"
    sed 's/$/\r/' lab/w76dpi-effective.cmd > "$out/$dir/run.cmd"
done
for arch in x86 x64; do
    case "$arch" in
        x86) shell=win32; target=i686-w64-mingw32 ;;
        x64) shell=win64; target=x86_64-w64-mingw32 ;;
    esac
    nix develop --offline --no-write-lock-file ".#$shell" --command bash -euc '
        out=$1 arch=$2 target=$3
        cc="$target-gcc"
        test "$("$cc" -dumpmachine)" = "$target"
        "$cc" -v 2>"$out/compiler-$arch.log"
        for dir in media repeat; do
            cp "$out/control/media/$arch/w76dpi.dll" "$out/$dir/$arch/"
            "$cc" -std=c17 -O2 -Wall -Wextra -Werror -static -mconsole \
                -DWINVER=0x0601 -D_WIN32_WINNT=0x0601 \
                -Wl,--major-os-version,6,--minor-os-version,1,--subsystem,console:6.1,--no-insert-timestamp \
                lab/w76dpi-effective.c -o "$out/$dir/$arch/w76dpi-effective.exe" -luser32 -lgdi32 -ldwmapi
        done
        cmp "$out/media/$arch/w76dpi-effective.exe" "$out/repeat/$arch/w76dpi-effective.exe"
        "$target-objdump" -f -p "$out/media/$arch/w76dpi-effective.exe" > "$out/pe-$arch-effective.txt"
    ' bash "$out" "$arch" "$target"
done
for dir in media repeat; do
    find "$out/$dir" -exec touch -h -d '2026-01-01 00:00:00 UTC' {} +
    nix develop --offline --no-write-lock-file .#default --command env TZ=UTC LC_ALL=C SOURCE_DATE_EPOCH=1767225600 \
        xorriso -as mkisofs -J -r -V W76DPI_DIAG -o "$out/$dir.iso" "$out/$dir"
done
cmp "$out/media.iso" "$out/repeat.iso"
{
    sha256sum flake.{nix,lock} tools/build-w76dpi-effective.sh lab/dpi-ratio{.h,-test.c} \
        lab/w76dpi-effective.{c,cmd} "$out"/pe-*-effective.txt "$out/media.iso" "$out/control/SHA256SUMS"
    find "$out/media" -type f -print0 | sort -z | xargs -0 sha256sum
} > "$out/SHA256SUMS"
sha256sum --check "$out/SHA256SUMS"
