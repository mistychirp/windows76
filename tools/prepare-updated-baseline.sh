#!/usr/bin/env bash
# Run in the pinned default shell.
set -euo pipefail
cd "$(dirname "$0")/.."
root=build/m2/updated-baseline
out="$root/preparation"
legacy=build/m2/multi-import/media
mkdir "$out"
python3 -B tools/verify-updated-baseline-inputs.py --stage-list > "$out/sequence.csv" \
    2> "$out/verification.txt" || { cat "$out/verification.txt" >&2; exit 1; }
cat "$out/verification.txt"
printf '%s  %s\n' \
    180e6901b8e1026b93afa1dab616d85d6c22c0126745f332649d5ce29ad743ae lab/local/win7-baseline.qcow2 \
    a76d850d2ed1db6789cd349a95604962ad5d0865c580d34b38d2fcf5fbec3de3 lab/local/win7-m2-ucrt-lab.qcow2 \
    12f8efc31382603b928d655a3036ded77ee266b65b9a39d7fdea6fd2b15abe91 lab/local/win7-m2-ucrt-staging.qcow2 > "$out/disks.sha256"
sha256sum --check "$out/disks.sha256" | tee "$out/disks-preparation.txt"
for path in "$root" lab/local; do
    available=$(df -Pk -- "$path" | awk 'END {print $4}')
    [[ "$available" =~ ^[0-9]+$ && "$available" -ge 25165824 ]]
    printf '%s available_kib=%s\n' "$path" "$available"
done | tee "$out/free-before-kib.txt"
printf '%s  %s\n' \
    7638cbe5b27625df83181730b0f45a2d4f4d043d6c601905eaae621f6b487201 "$legacy/x86/legacy.exe" \
    0347772b545d5ca8ac08ce2b84d6b918fc8ba60270d97b920bb53bb0e403c156 "$legacy/x64/legacy.exe" | sha256sum --check
mkdir -p "$out"/{media,repeat}/{x86,x64}
for arch in x86 x64; do
    case "$arch" in
        x86) shell=win32; target=i686-w64-mingw32; image_base=0x65b00000 ;;
        x64) shell=win64; target=x86_64-w64-mingw32; image_base=0x180760000 ;;
    esac
    nix develop --offline ".#$shell" --command bash -euc '
        out=$1 arch=$2 target=$3 image_base=$4
        cc="$target-gcc"
        "$cc" -v 2>"$out/compiler-$arch.log"
        test "$("$cc" -dumpmachine)" = "$target"
        flags=(-std=c17 -O2 -Wall -Wextra -Werror -static -DWINVER=0x0601 -D_WIN32_WINNT=0x0601
               -Wl,--major-os-version,6,--minor-os-version,1,--no-insert-timestamp)
        for directory in media repeat; do
            "$cc" "${flags[@]}" -municode -Wl,--subsystem,console:6.1 lab/updated-loader-probe.c \
                -o "$out/$directory/$arch/loader.exe"
            "$cc" "${flags[@]}" -DW76_FIXTURE -nostdlib -shared \
                -Wl,--subsystem,windows:6.1,--entry,0,--image-base,"$image_base" lab/updated-loader-probe.c \
                -o "$out/$directory/$arch/w76fixture.dll"
        done
        for file in loader.exe w76fixture.dll; do
            cmp "$out/media/$arch/$file" "$out/repeat/$arch/$file"
            "$target-objdump" -f -p "$out/media/$arch/$file" > "$out/pe-$arch-$file.txt"
        done
    ' bash "$out" "$arch" "$target" "$image_base"
    cp "$legacy/$arch/legacy.exe" "$out/media/$arch/"
done
sed 's/$/\r/' lab/updated-baseline.cmd > "$out/media/run.cmd"
sed 's/$/\r/' "$out/sequence.csv" > "$out/media/sequence.csv"
while IFS=$'\t' read -r kb filename; do
    if [[ "$kb" == KB4539601 ]]; then continue; fi
    cp --reflink=auto "$root/packages/$filename" "$out/media/$kb.msu"
done < <(jq -r '.packages[] | [.kb,.filename] | @tsv' research/installation/updated-baseline-inputs.json)
xorriso -as mkisofs -J -r -V WIN76_UPDATED -o "$root/probes.iso" "$out/media"
sha256sum "$root/probes.iso" "$out/disks.sha256" "$out"/media/*.msu \
    "$out/media/"{run.cmd,sequence.csv} "$out"/media/{x86,x64}/* \
    research/installation/updated-baseline-inputs.json "$root"/verification/* \
    lab/updated-{baseline.cmd,loader-probe.c} flake.{nix,lock} > "$root/SHA256SUMS"
sha256sum --check "$root/SHA256SUMS"
