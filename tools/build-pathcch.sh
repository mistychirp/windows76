#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
out=build/m2/pathcch-combine
if [[ "${1-}" == --parity ]]; then out=build/m2/pathcch-parity; fi
mkdir -p build/m2
mkdir "$out"
mkdir -p "$out"/{media,rebuild}/{x86,x64}
for arch in x86 x64; do
    case "$arch" in
        x86) shell=win32; target=i686-w64-mingw32; base=0x6a000000 ;;
        x64) shell=win64; target=x86_64-w64-mingw32; base=0x182000000 ;;
    esac
    nix develop --offline ".#$shell" --command bash -euc '
        out=$1 arch=$2 target=$3 base=$4
        cc="$target-gcc"
        "$cc" -v 2>"$out/compiler-$arch.log"
        test "$("$cc" -dumpmachine)" = "$target"
        common=(-std=c17 -O2 -Wall -Wextra -Werror -static
                -DWINVER=0x0601 -D_WIN32_WINNT=0x0601
                -Wl,--major-os-version,6,--minor-os-version,1,--no-insert-timestamp,--dynamicbase,--nxcompat)
        for directory in media rebuild; do
            dest="$out/$directory/$arch"
            "$cc" "${common[@]}" -nostdlib -ffreestanding -shared \
                -Wl,--subsystem,windows:6.1,--entry,0,--image-base,"$base" \
                src/w76path/{pathcch,combine}.c "src/w76path/$arch.def" -lkernel32 -o "$dest/w76path.dll"
            "$cc" "${common[@]}" -Wl,--subsystem,console:6.1 \
                lab/pathcch-fixture.c -o "$dest/runner.exe"
        done
        for file in w76path.dll runner.exe; do
            cmp "$out/media/$arch/$file" "$out/rebuild/$arch/$file"
            "$target-objdump" -f -p "$out/media/$arch/$file" > "$out/pe-$arch-$file.txt"
        done
    ' bash "$out" "$arch" "$target" "$base"
done
sed 's/$/\r/' lab/pathcch-fixture.cmd > "$out/media/run.cmd"
nix develop --offline .#default --command xorriso -as mkisofs \
    -J -r -V WIN76_PATH -o "$out/probes.iso" "$out/media"
sha256sum flake.{nix,lock} src/w76path/* lab/pathcch-fixture.{c,cmd} \
    tools/{build-pathcch.sh,run-import-redirection.sh,qmp-lab.py} \
    "$out"/{media,rebuild}/{x86,x64}/* "$out/media/run.cmd" "$out/probes.iso" > "$out/SHA256SUMS"
sha256sum --check "$out/SHA256SUMS"
