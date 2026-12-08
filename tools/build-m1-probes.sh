#!/usr/bin/env bash
# Build and package only owned M1 tests. No guest or host configuration changes.
set -euo pipefail
cd "$(dirname "$0")/.."
out=build/m1/api
if [[ -e "$out" ]]; then
    echo "$out already exists; preserve it under a different name first" >&2
    exit 1
fi
mkdir -p "$out/media"
for arch in x86 x64; do
    case "$arch" in
        x86) shell=win32; target=i686-w64-mingw32 ;;
        x64) shell=win64; target=x86_64-w64-mingw32 ;;
    esac
    nix develop --offline ".#$shell" --command bash -euc '
        set -o pipefail
        arch=$1
        target=$2
        out=$3
        cc="$target-gcc"
        test "$("$cc" -dumpmachine)" = "$target"
        "$cc" -v 2>"$out/compiler-$arch.log"
        compile() {
            "$cc" -std=c17 -O2 -Wall -Wextra -Werror -static -mconsole \
                -DWINVER=0x0601 -D_WIN32_WINNT=0x0601 \
                -Wl,--major-os-version,6,--minor-os-version,1,--subsystem,console:6.1,--no-insert-timestamp \
                lab/m1-api-probe.c -o "$1" -luser32 -lgdi32
        }
        compile "$out/media/api-$arch.exe"
        compile "$out/rebuild-$arch.exe"
        cmp "$out/media/api-$arch.exe" "$out/rebuild-$arch.exe"
        "$target-objdump" -f -p "$out/media/api-$arch.exe" > "$out/pe-$arch.txt"
    ' bash "$arch" "$target" "$out"
done

# Convert tracked LF source to CRLF for cmd.exe, without external utilities.
while IFS= read -r line || [[ -n "$line" ]]; do
    printf '%s\r\n' "$line"
done < lab/m1-api-stock.cmd > "$out/media/run.cmd"

nix develop --offline .#default --command xorriso -as mkisofs \
    -J -r -V WIN76_M1 -o "$out/probes.iso" "$out/media"

sha256sum flake.nix flake.lock lab/m1-api-probe.c lab/m1-api-stock.cmd \
    tools/build-m1-probes.sh "$out"/media/* "$out"/rebuild-*.exe \
    "$out/probes.iso" > "$out/SHA256SUMS"
cat "$out/SHA256SUMS"
echo "Build and repeat comparison completed. Review PE reports before guest execution."
