#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
out=${1:-build/m3/w76dpi-cross-layout}
test ! -e "$out"
mkdir -p "$out"/{media,repeat}/{x86,x64}
for arch in x86 x64; do
    case "$arch" in
        x86) shell=win32; target=i686-w64-mingw32; base=0x68000000 ;;
        x64) shell=win64; target=x86_64-w64-mingw32; base=0x180000000 ;;
    esac
    nix develop --offline --no-write-lock-file ".#$shell" --command bash -euc '
        out=$1 arch=$2 target=$3 base=$4
        cc="$target-gcc"
        test "$("$cc" -dumpmachine)" = "$target"
        "$cc" -v 2>"$out/compiler-$arch.log"
        common=(-std=c17 -O2 -Wall -Wextra -Werror -static
                -DWINVER=0x0601 -D_WIN32_WINNT=0x0601
                -Wl,--major-os-version,6,--minor-os-version,1,--no-insert-timestamp)
        "$target-windres" lab/w76dpi-cross-aware.rc -O coff -o "$out/aware-$arch.o"
        for dir in media repeat; do
            "$cc" "${common[@]}" -shared -Wl,--subsystem,windows:6.1,--image-base,"$base",--dynamicbase,--nxcompat \
                src/w76dpi/dpi.c src/w76dpi/layout.c "src/w76dpi/$arch.def" -o "$out/$dir/$arch/w76dpi.dll" -luser32 -lgdi32 -ldwmapi
            "$cc" "${common[@]}" -mconsole -Wl,--subsystem,console:6.1 \
                lab/w76dpi-cross-test.c -o "$out/$dir/$arch/cross-default.exe" -luser32 -lgdi32
            "$cc" "${common[@]}" -mconsole -Wl,--subsystem,console:6.1 \
                lab/w76dpi-cross-test.c "$out/aware-$arch.o" -o "$out/$dir/$arch/cross-aware.exe" -luser32 -lgdi32
        done
        for file in w76dpi.dll cross-default.exe cross-aware.exe; do
            cmp "$out/media/$arch/$file" "$out/repeat/$arch/$file"
            "$target-objdump" -f -p "$out/media/$arch/$file" > "$out/pe-$arch-$file.txt"
        done
    ' bash "$out" "$arch" "$target" "$base"
done
for dir in media repeat; do
    sed 's/$/\r/' lab/w76dpi-cross-test.cmd > "$out/$dir/run.cmd"
    find "$out/$dir" -exec touch -h -d '2026-01-01 00:00:00 UTC' {} +
    nix develop --offline --no-write-lock-file .#default --command env TZ=UTC LC_ALL=C SOURCE_DATE_EPOCH=1767225600 \
        xorriso -as mkisofs -J -r -V W76DPI_CROSS -o "$out/$dir.iso" "$out/$dir"
done
cmp "$out/media.iso" "$out/repeat.iso"
sha256sum flake.{nix,lock} src/w76dpi/* lab/w76dpi-cross-{test.c,test.cmd,corpus.h,aware.manifest,aware.rc} \
    lab/layout-host/* tools/build-w76dpi-cross-layout.sh "$out"/media/{x86,x64}/* \
    "$out/media/run.cmd" "$out/media.iso" "$out"/pe-*.txt > "$out/SHA256SUMS"
sha256sum --check "$out/SHA256SUMS"
