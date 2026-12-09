#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
root=build/m3/dpi-query-reference
test ! -e "$root"
mkdir -p "$root"/{media,repeat}/{x86,x64}
for arch in x86 x64; do
    case "$arch" in
        x86) shell=win32; target=i686-w64-mingw32;;
        x64) shell=win64; target=x86_64-w64-mingw32;;
    esac
    nix develop ".#$shell" --command bash -euc '
        root=$1 arch=$2 target=$3
        cc="$target-gcc"
        test "$("$cc" -dumpmachine)" = "$target"
        for dir in media repeat; do
            "$cc" -std=c17 -O2 -Wall -Wextra -Werror -static \
                -DWINVER=0x0601 -D_WIN32_WINNT=0x0601 \
                -Wl,--major-os-version,6,--minor-os-version,1,--subsystem,console:6.1,--no-insert-timestamp \
                lab/dpi-query-reference.c -o "$root/$dir/$arch/dpi-query.exe" -luser32 -lgdi32
        done
        cmp "$root/media/$arch/dpi-query.exe" "$root/repeat/$arch/dpi-query.exe"
        "$target-objdump" -f -p "$root/media/$arch/dpi-query.exe" > "$root/pe-$arch.txt"
    ' bash "$root" "$arch" "$target"
done
sed 's/$/\r/' lab/dpi-query-reference.cmd > "$root/media/run.cmd"
xorriso -as mkisofs -J -r -V W76_DPI_QUERY -o "$root/probes.iso" "$root/media"
sha256sum flake.{nix,lock} lab/dpi-query-reference.{c,cmd} tools/build-dpi-query-reference.sh \
    "$root"/media/{x86,x64}/dpi-query.exe "$root/media/run.cmd" "$root/probes.iso" > "$root/SHA256SUMS"
sha256sum --check "$root/SHA256SUMS"
echo 'M3.2 REFERENCE MEDIA READY (build only)'
