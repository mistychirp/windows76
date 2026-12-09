#!/usr/bin/env bash
# Build the manual DPI probe in the pinned default shell. No VM access.
set -euo pipefail
cd "$(dirname "$0")/.."
root=build/m3/win7-dpi-internals
mkdir -p "$(dirname "$root")"
mkdir "$root"
mkdir -p "$root"/{media,repeat}/{x86,x64}
for arch in x86 x64; do
    case "$arch" in
        x86) shell=win32; target=i686-w64-mingw32 ;;
        x64) shell=win64; target=x86_64-w64-mingw32 ;;
    esac
    nix develop --offline ".#$shell" --command bash -euc '
        root=$1 arch=$2 target=$3
        cc="$target-gcc"
        test "$("$cc" -dumpmachine)" = "$target"
        "$cc" --version > "$root/compiler-$arch.txt"
        for dir in media repeat; do
            "$cc" -std=c17 -O2 -Wall -Wextra -Werror -static \
                -DWINVER=0x0601 -D_WIN32_WINNT=0x0601 \
                -Wl,--major-os-version,6,--minor-os-version,1,--subsystem,console:6.1,--no-insert-timestamp \
                lab/win7-dpi-internals.c -o "$root/$dir/$arch/dpi-internals.exe" -luser32 -lgdi32 -ldwmapi
        done
        cmp "$root/media/$arch/dpi-internals.exe" "$root/repeat/$arch/dpi-internals.exe"
        "$target-objdump" -f -p "$root/media/$arch/dpi-internals.exe" > "$root/pe-$arch.txt"
    ' bash "$root" "$arch" "$target"
done
sha256sum flake.{nix,lock} lab/win7-dpi-internals.c tools/build-win7-dpi-internals.sh \
    "$root"/{media,repeat}/{x86,x64}/dpi-internals.exe > "$root/SHA256SUMS"
sha256sum --check "$root/SHA256SUMS"
