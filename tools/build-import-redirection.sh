#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
out=build/m2/import-redirection
mkdir -p build/m2
mkdir "$out"
mkdir -p "$out"/{media,rebuild}/{x86,x64}
for arch in x86 x64; do
    case "$arch" in
        x86) shell=win32; target=i686-w64-mingw32 ;;
        x64) shell=win64; target=x86_64-w64-mingw32 ;;
    esac
    nix develop --offline ".#$shell" --command bash -euc '
        arch=$1 target=$2 out=$3
        cc="$target-gcc"
        "$cc" -v 2>"$out/compiler-$arch.log"
        test "$("$cc" -dumpmachine)" = "$target"
        case "$arch" in
            x86)
                entry=_fixture_entry@0
                base=0x68000000 proxy=0x69000000
                # The stdcall import symbol needs @12, but the PE name is undecorated.
                sed -e "s/IsWow64Process2/IsWow64Process2@12/" \
                    -e "s/ExitProcess/ExitProcess@4/" -e "s/GetCurrentProcess/GetCurrentProcess@0/" src/import-redirection/kernel32.def > "$out/kernel32-x86.def"
                "$target-dlltool" --kill-at -d "$out/kernel32-x86.def" -l "$out/fixture-$arch.a"
                ;;
            x64)
                entry=fixture_entry
                base=0x180000000 proxy=0x181000000
                "$target-dlltool" -d src/import-redirection/kernel32.def -l "$out/fixture-$arch.a"
                ;;
        esac
        common=(-std=c17 -O2 -Wall -Wextra -Werror -static
                -DWINVER=0x0601 -D_WIN32_WINNT=0x0601
                -Wl,--major-os-version,6,--minor-os-version,1,--no-insert-timestamp,--dynamicbase,--nxcompat)
        for directory in media rebuild; do
            dest="$out/$directory/$arch"
            "$cc" "${common[@]}" -nostdlib -Wl,--subsystem,console:6.1,--entry,"$entry" \
                lab/import-fixture.c "$out/fixture-$arch.a" -o "$dest/original.exe"
            "$cc" "${common[@]}" -nostdlib -shared -Wl,--subsystem,windows:6.1,--entry,0,--image-base,"$proxy" \
                src/import-redirection/w76proxy.def -o "$dest/w76proxy.dll"
            "$cc" "${common[@]}" -shared -Wl,--subsystem,windows:6.1,--image-base,"$base" \
                src/w76base/wow64.c "src/w76base/$arch.def" -o "$dest/w76base.dll"
            "$cc" "${common[@]}" -Wl,--subsystem,console:6.1 \
                lab/import-runner.c -o "$dest/runner.exe"
        done
        for file in original.exe w76proxy.dll w76base.dll runner.exe; do
            cmp "$out/media/$arch/$file" "$out/rebuild/$arch/$file"
            "$target-objdump" -f -p "$out/media/$arch/$file" > "$out/pe-$arch-$file.txt"
        done
    ' bash "$arch" "$target" "$out"
done
for arch in x86 x64; do
    for directory in media rebuild; do
        nix develop --offline .#default --command python3 -B tools/import-redirection.py "$arch" "$out/$directory/$arch"
    done
    cmp "$out/media/$arch/redirected.exe" "$out/rebuild/$arch/redirected.exe"
    nix develop --offline .#default --command objdump -f -p "$out/media/$arch/redirected.exe" > "$out/pe-$arch-redirected.exe.txt"
done
sed 's/$/\r/' lab/import-redirection.cmd > "$out/media/run.cmd"
nix develop --offline .#default --command xorriso -as mkisofs \
    -J -r -V WIN76_IMPORT -o "$out/probes.iso" "$out/media"
sha256sum flake.{nix,lock} src/{import-redirection,w76base}/* lab/import-* \
    tools/{build-import-redirection.sh,import-redirection.py,import-fixtures.sha256,run-import-redirection.sh} \
    "$out"/{media,rebuild}/{x86,x64}/* "$out/media/run.cmd" "$out/probes.iso" > "$out/SHA256SUMS"
sha256sum --check "$out/SHA256SUMS"
