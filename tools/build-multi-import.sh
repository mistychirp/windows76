#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
out=build/m2/multi-import
mkdir -p build/m2
mkdir "$out"
mkdir -p "$out"/{media,rebuild}/{x86,x64}
nix develop --offline .#default --command python3 --version > "$out/python-version.txt"
for arch in x86 x64; do
    case "$arch" in
        x86) shell=win32; target=i686-w64-mingw32; base=0x68000000 ;;
        x64) shell=win64; target=x86_64-w64-mingw32; base=0x180000000 ;;
    esac
    common=(-std=c17 -O2 -Wall -Wextra -Werror -static
            -DWINVER=0x0601 -D_WIN32_WINNT=0x0601
            -Wl,--major-os-version,6,--minor-os-version,1,--no-insert-timestamp,--dynamicbase,--nxcompat)
    nix develop --offline ".#$shell" --command bash -euc '
        out=$1 arch=$2 target=$3 base=$4
        shift 4
        cc="$target-gcc"
        "$cc" -v 2>"$out/compiler-$arch.log"
        test "$("$cc" -dumpmachine)" = "$target"
        for directory in media rebuild; do
            dest="$out/$directory/$arch"
            "$cc" "$@" -Wl,--subsystem,console:6.1 -D__USE_MINGW_ANSI_STDIO=0 \
                lab/multi-import-fixture.c -luser32 -o "$dest/original.exe"
            "$cc" "$@" -Wl,--subsystem,console:6.1 -D__USE_MINGW_ANSI_STDIO=0 \
                -DLEGACY_CONTROL lab/multi-import-fixture.c -luser32 -o "$dest/legacy.exe"
            "$cc" "$@" -Wl,--subsystem,console:6.1 -DMULTI_IMPORT \
                lab/import-runner.c -o "$dest/runner.exe"
            "$cc" "$@" -shared -Wl,--subsystem,windows:6.1,--image-base,"$base" \
                src/w76base/wow64.c "src/w76base/$arch.def" -o "$dest/w76base.dll"
        done
    ' bash "$out" "$arch" "$target" "$base" "${common[@]}"
done
for arch in x86 x64; do
    case "$arch" in
        x86) shell=win32; target=i686-w64-mingw32; proxy=0x69000000 ;;
        x64) shell=win64; target=x86_64-w64-mingw32; proxy=0x181000000 ;;
    esac
    for directory in media rebuild; do
        dest="$out/$directory/$arch"
        definition="$out/$directory-w76proxy-$arch.def"
        nix develop --offline .#default --command python3 -B tools/import-redirection.py \
            --multi --emit-def "$arch" "$dest" > "$definition"
        nix develop --offline ".#$shell" --command "$target-gcc" "${common[@]}" \
            -nostdlib -shared -Wl,--subsystem,windows:6.1,--entry,0,--image-base,"$proxy" \
            "$definition" -o "$dest/w76proxy.dll"
        nix develop --offline .#default --command python3 -B tools/import-redirection.py \
            --multi "$arch" "$dest"
    done
    cmp "$out/media-w76proxy-$arch.def" "$out/rebuild-w76proxy-$arch.def"
    for file in original.exe legacy.exe runner.exe w76base.dll w76proxy.dll redirected.exe; do
        cmp "$out/media/$arch/$file" "$out/rebuild/$arch/$file"
    done
    for file in original.exe legacy.exe runner.exe w76base.dll w76proxy.dll redirected.exe; do
        nix develop --offline .#default --command objdump -f -p "$out/media/$arch/$file" > "$out/pe-$arch-$file.txt"
    done
done
nix develop --offline .#default --command python3 -B tools/test-import-redirection.py "$out/media"
sed 's/$/\r/' lab/import-redirection.cmd > "$out/media/run.cmd"
nix develop --offline .#default --command xorriso -as mkisofs \
    -J -r -V WIN76_MULTI -o "$out/probes.iso" "$out/media"
sha256sum flake.{nix,lock} src/w76base/* lab/{import-runner.c,import-redirection.cmd,multi-import-fixture.c} \
    tools/{build-multi-import.sh,import-redirection.py,multi-import-fixtures.sha256,test-import-redirection.py,run-import-redirection.sh,qmp-lab.py} \
    "$out"/{media,rebuild}/{x86,x64}/* "$out"/*-w76proxy-*.def "$out/media/run.cmd" "$out/probes.iso" > "$out/SHA256SUMS"
sha256sum --check "$out/SHA256SUMS"
