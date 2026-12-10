#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
out=${1:-build/m4/graphics-rendering-baseline}
test ! -e "$out"
mkdir -p "$out"/{media,repeat}/{x86,x64}
for arch in x86 x64; do
    case "$arch" in
        x86) shell=win32; target=i686-w64-mingw32 ;;
        x64) shell=win64; target=x86_64-w64-mingw32 ;;
    esac
    nix develop --offline --no-write-lock-file ".#$shell" --command bash -euc '
        out=$1 arch=$2 target=$3
        cxx="$target-g++"
        test "$("$cxx" -dumpmachine)" = "$target"
        "$cxx" -v 2>"$out/compiler-$arch.log"
        "$target-windres" --version >"$out/windres-$arch.log"
        "$target-windres" --codepage=65001 lab/graphics-rendering.rc -O coff -o "$out/manifest-$arch.o"
        for dir in media repeat; do
            "$cxx" -std=c++20 -O2 -Wall -Wextra -Wformat=2 -Werror -static -s                 -DWINVER=0x0601 -D_WIN32_WINNT=0x0601 -DUNICODE -D_UNICODE                 -Wl,--major-os-version,6,--minor-os-version,1,--subsystem,console:6.1,--no-insert-timestamp                 -Wl,--dynamicbase,--nxcompat lab/graphics-rendering.cpp "$out/manifest-$arch.o"                 -o "$out/$dir/$arch/render.exe" -lgdi32 -luser32
        done
        cmp "$out/media/$arch/render.exe" "$out/repeat/$arch/render.exe"
        "$target-objdump" -f -p "$out/media/$arch/render.exe" >"$out/pe-$arch.txt"
    ' bash "$out" "$arch" "$target"
done

for dir in media repeat; do
    sed 's/$/\r/' lab/graphics-rendering.cmd >"$out/$dir/run.cmd"
    sed 's/$/\r/' lab/graphics-rendering.txt >"$out/$dir/README.txt"
    (
        cd "$out/$dir"
        sha256sum x86/render.exe x64/render.exe run.cmd README.txt >SHA256SUMS
        sha256sum --check SHA256SUMS
    )
    find "$out/$dir" -exec touch -h -d '2026-01-01 00:00:00 UTC' {} +
    nix develop --offline --no-write-lock-file .#default --command env TZ=UTC LC_ALL=C SOURCE_DATE_EPOCH=1767225600         xorriso -as mkisofs -J -r -V W76_GRAPHICS -o "$out/$dir.iso" "$out/$dir"
done
diff -qr "$out/media" "$out/repeat"
cmp "$out/media.iso" "$out/repeat.iso"
sha256sum flake.{nix,lock} tools/build-graphics-rendering.sh lab/graphics-rendering.{cpp,rc,manifest,cmd,txt}     "$out"/media/{x86,x64}/render.exe "$out"/media/{run.cmd,README.txt,SHA256SUMS}     "$out"/media.iso "$out"/pe-*.txt >"$out/SHA256SUMS"
sha256sum --check "$out/SHA256SUMS"
