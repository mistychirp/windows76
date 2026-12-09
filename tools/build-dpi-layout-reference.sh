#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
root=build/m3/dpi-layout-reference
test ! -e "$root"
mkdir -p "$root"/{media,repeat}/{x86,x64}
for arch in x86 x64; do
    case "$arch" in
        x86) shell=win32; target=i686-w64-mingw32;;
        x64) shell=win64; target=x86_64-w64-mingw32;;
    esac
    nix develop --no-write-lock-file ".#$shell" --command bash -euc '
        root=$1 arch=$2 target=$3
        cc="$target-gcc"
        test "$("$cc" -dumpmachine)" = "$target"
        "$cc" -v 2>"$root/compiler-$arch.log"
        for dir in media repeat; do
            "$cc" -std=c17 -O2 -Wall -Wextra -Werror -static \
                -DWINVER=0x0601 -D_WIN32_WINNT=0x0601 \
                -Wl,--major-os-version,6,--minor-os-version,1,--subsystem,console:6.1,--no-insert-timestamp \
                lab/dpi-layout-reference.c -o "$root/$dir/$arch/dpi-layout.exe" -luser32 -lgdi32
        done
        cmp "$root/media/$arch/dpi-layout.exe" "$root/repeat/$arch/dpi-layout.exe"
        "$target-objdump" -f -p "$root/media/$arch/dpi-layout.exe" > "$root/pe-$arch.txt"
    ' bash "$root" "$arch" "$target"
done
for dir in media repeat; do
    sed 's/$/\r/' lab/dpi-layout-reference.cmd > "$root/$dir/run.cmd"
    find "$root/$dir" -exec touch -h -d '2026-01-01 00:00:00 UTC' {} +
    nix develop --no-write-lock-file .#default --command env TZ=UTC LC_ALL=C SOURCE_DATE_EPOCH=1767225600 \
        xorriso -as mkisofs -J -r -V W76DPI_LAYOUT -o "$root/$dir.iso" "$root/$dir"
done
cmp "$root/media.iso" "$root/repeat.iso"
sha256sum flake.{nix,lock} lab/dpi-layout-reference.{c,cmd} tools/build-dpi-layout-reference.sh \
    "$root"/media/{x86,x64}/dpi-layout.exe "$root/media/run.cmd" "$root"/pe-*.txt "$root/media.iso" > "$root/SHA256SUMS"
sha256sum --check "$root/SHA256SUMS"
echo 'M3.3 LAYOUT MEDIA READY (build only)'
