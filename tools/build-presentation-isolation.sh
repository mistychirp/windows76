#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C TZ=UTC SOURCE_DATE_EPOCH=1767225600
cd "$(dirname "$0")/.."
out=${1:-build/m4/presentation-isolation}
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
            "$cxx" -std=c++20 -O2 -Wall -Wextra -Wformat=2 -Werror -static -s \
                -DWINVER=0x0601 -D_WIN32_WINNT=0x0601 -DUNICODE -D_UNICODE \
                -Wl,--major-os-version,6,--minor-os-version,1,--subsystem,console:6.1,--no-insert-timestamp \
                -Wl,--dynamicbase,--nxcompat lab/presentation-isolation.cpp "$out/manifest-$arch.o" \
                -o "$out/$dir/$arch/present.exe" -lgdi32 -luser32
        done
        cmp "$out/media/$arch/present.exe" "$out/repeat/$arch/present.exe"
        "$target-objdump" -f -p "$out/media/$arch/present.exe" >"$out/pe-$arch.txt"
    ' bash "$out" "$arch" "$target"
done

for dir in media repeat; do
    sed 's/$/\r/' lab/presentation-isolation.cmd >"$out/$dir/run.cmd"
    sed 's/$/\r/' lab/presentation-isolation.txt >"$out/$dir/README.txt"
    (
        cd "$out/$dir"
        sha256sum x86/present.exe x64/present.exe run.cmd README.txt >SHA256SUMS
        sha256sum --check SHA256SUMS
    )
    find "$out/$dir" -exec touch -h -d "@$SOURCE_DATE_EPOCH" {} +
    nix develop --offline --no-write-lock-file .#default --command env TZ=UTC LC_ALL=C SOURCE_DATE_EPOCH="$SOURCE_DATE_EPOCH" \
        xorriso -as mkisofs -J -r -V W76_PRESENT -o "$out/$dir.iso" "$out/$dir"
done
diff -qr "$out/media" "$out/repeat"
cmp "$out/media.iso" "$out/repeat.iso"
sha256sum flake.{nix,lock} tools/build-presentation-isolation.sh lab/graphics-rendering.{rc,manifest} \
    lab/presentation-isolation.{cpp,cmd,txt} "$out"/media/{x86,x64}/present.exe \
    "$out"/media/{run.cmd,README.txt,SHA256SUMS} "$out"/media.iso "$out"/pe-*.txt >"$out/SHA256SUMS"
sha256sum --check "$out/SHA256SUMS"
