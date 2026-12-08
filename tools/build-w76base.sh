#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
out=build/m1/w76base
if [[ -e "$out" ]]; then
    echo "$out already exists; preserve it under a different name first" >&2
    exit 1
fi
mkdir -p "$out"/{media,rebuild}/{x86,x64}
for arch in x86 x64; do
    case "$arch" in
        x86) shell=win32; target=i686-w64-mingw32 ;;
        x64) shell=win64; target=x86_64-w64-mingw32 ;;
    esac
    nix develop --offline ".#$shell" --command bash -euc '
        arch=$1
        target=$2
        out=$3
        cc="$target-gcc"
        test "$("$cc" -dumpmachine)" = "$target"
        "$cc" -v 2>"$out/compiler-$arch.log"
        # Pin the preferred DLL base; ld may otherwise derive it from the output name.
        # ASLR and relocations remain enabled.
        case "$arch" in
            x86) image_base=0x68000000 ;;
            x64) image_base=0x180000000 ;;
            *) exit 2 ;;
        esac
        common=(-std=c17 -O2 -Wall -Wextra -Werror -static
                -DWINVER=0x0601 -D_WIN32_WINNT=0x0601
                -Wl,--major-os-version,6,--minor-os-version,1,--no-insert-timestamp)
        for directory in media rebuild; do
            "$cc" "${common[@]}" -shared -Wl,--subsystem,windows:6.1,--image-base,"$image_base",--dynamicbase \
                src/w76base/wow64.c "src/w76base/$arch.def" \
                -o "$out/$directory/$arch/w76base.dll"
            "$cc" "${common[@]}" -mconsole -Wl,--subsystem,console:6.1 \
                lab/w76base-test.c -o "$out/$directory/$arch/w76-test.exe"
        done
        for file in w76base.dll w76-test.exe; do
            cmp "$out/media/$arch/$file" "$out/rebuild/$arch/$file"
            "$target-objdump" -f -p "$out/media/$arch/$file" > "$out/pe-$arch-$file.txt"
        done
    ' bash "$arch" "$target" "$out"
done
while IFS= read -r line || [[ -n "$line" ]]; do
    printf '%s\r\n' "$line"
done < lab/w76base-test.cmd > "$out/media/run.cmd"
nix develop --offline .#default --command xorriso -as mkisofs \
    -J -r -V WIN76_BASE -o "$out/probes.iso" "$out/media"
sha256sum flake.nix flake.lock src/w76base/* lab/w76base-test.{c,cmd} \
    tools/build-w76base.sh tools/run-w76base.sh \
    "$out"/media/{x86,x64}/* "$out"/rebuild/{x86,x64}/* \
    "$out/media/run.cmd" "$out/probes.iso" > "$out/SHA256SUMS"
cat "$out/SHA256SUMS"
echo "Build and repeat comparison completed. Review PE exports/imports before guest execution."
