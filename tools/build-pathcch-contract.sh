#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
out=build/m2/pathcch-contract
parity=build/m2/pathcch-parity/media
mkdir "$out"
mkdir -p "$out"/media/{x86,x64}/{stock,direct} "$out"/rebuild/{x86,x64}
for arch in x86 x64; do
    case "$arch" in
        x86) shell=win32; target=i686-w64-mingw32 ;;
        x64) shell=win64; target=x86_64-w64-mingw32 ;;
    esac
    nix develop --offline ".#$shell" --command bash -euc '
        out=$1 arch=$2 target=$3
        def=lab/pathcch-contract.def
        flags=()
        if [[ "$arch" == x86 ]]; then
            def="$out/x86.def"
            sed -e "s/PathCchCombineEx/PathCchCombineEx@20/" \
                -e "s/PathCchFindExtension/PathCchFindExtension@12/" \
                -e "s/PathCchSkipRoot/PathCchSkipRoot@8/" lab/pathcch-contract.def > "$def"
            flags=(--kill-at)
        fi
        "$target-dlltool" "${flags[@]}" -d "$def" -l "$out/$arch.a"
        common=(-std=c17 -O2 -Wall -Wextra -Werror -static -DWINVER=0x0601 -D_WIN32_WINNT=0x0601
                -Wl,--major-os-version,6,--minor-os-version,1,--subsystem,console:6.1,--no-insert-timestamp)
        for directory in "$out/media/$arch/stock" "$out/rebuild/$arch"; do
            "$target-gcc" "${common[@]}" lab/pathcch-contract.c "$out/$arch.a" -o "$directory/fixture.exe"
        done
        cmp "$out/media/$arch/stock/fixture.exe" "$out/rebuild/$arch/fixture.exe"
        "$target-gcc" "${common[@]}" lab/pathcch-contract-runner.c -o "$out/media/$arch/runner.exe"
        "$target-objdump" -f -p "$out/media/$arch/stock/fixture.exe" > "$out/pe-$arch.txt"
    ' bash "$out" "$arch" "$target"
    cp "$out/media/$arch/stock/fixture.exe" "$out/media/$arch/direct/"
    cp "$parity/$arch/w76path.dll" "$out/media/$arch/direct/api-ms-win-core-path-l1-1-0.dll"
done
nix develop --offline .#default --command python3 -B tools/pathcch-contract-pe.py inspect "$out/media"
sed 's/$/\r/' lab/pathcch-contract.cmd > "$out/media/run.cmd"
nix develop --offline .#default --command xorriso -as mkisofs \
    -J -r -V WIN76_CONTRACT -o "$out/probes.iso" "$out/media"
sha256sum lab/pathcch-contract.{c,def,cmd} lab/pathcch-contract-runner.c \
    tools/{build-pathcch-contract.sh,pathcch-contract-pe.py,run-import-redirection.sh,qmp-lab.py} \
    "$out"/media/{x86,x64}/{stock,direct}/* "$out"/media/{x86,x64}/runner.exe \
    "$out"/rebuild/{x86,x64}/fixture.exe "$out/media/run.cmd" "$out/probes.iso" > "$out/SHA256SUMS"
sha256sum --check --quiet "$out/SHA256SUMS"
