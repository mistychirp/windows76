#!/usr/bin/env bash
# Fast M3 workflow. Original runner remains unchanged for existing media manifests.
set -euo pipefail
cd "$(dirname "$0")/.."
root=build/m3/dpi-baseline
media="$root/media"
iso="$root/probes.iso"
base=lab/local/win7-baseline.qcow2
lab=lab/local/win7-m2-updated-baseline-lab.qcow2
staging=lab/local/win7-m2-updated-baseline-staging.qcow2
qemu="$(command -v qemu-system-x86_64)"
bios="$(dirname "$(dirname "$qemu")")/share/qemu/bios-256k.bin"
audit_disks() {
    test ! -w "$base"
    printf '%s  %s\n' \
        180e6901b8e1026b93afa1dab616d85d6c22c0126745f332649d5ce29ad743ae "$base" \
        a76d850d2ed1db6789cd349a95604962ad5d0865c580d34b38d2fcf5fbec3de3 lab/local/win7-m2-ucrt-lab.qcow2 \
        12f8efc31382603b928d655a3036ded77ee266b65b9a39d7fdea6fd2b15abe91 lab/local/win7-m2-ucrt-staging.qcow2 \
        e9ed562a9a43fe31db00aae92dedaccd59ae0c5595e744e557485370f94f25d9 "$lab" \
        d425cf4a1b52469830bf0d90e7123736f7a6c9faddc5440b42f380a91187d10f "$staging" | sha256sum --check
}
check_parent() {
    local parent=$1
    test -f "$base" && test ! -w "$base"
    test -f "$parent"
    qemu-img info --output=json --backing-chain "$parent" |
        jq -e --arg p "$parent" --arg b "$base" '
            length == 2 and all(.[]; .format == "qcow2") and
            .[0].filename == $p and .[1].filename == $b and
            .[0]["virtual-size"] == .[1]["virtual-size"]
        ' >/dev/null
    printf 'FAST parent chain PASS: %s\n' "$parent"
}
check_disks() {
    if [[ -n "${parent-}" ]]; then
        check_parent "$parent"
    else
        check_parent "$lab"
        check_parent "$staging"
    fi
    echo 'Full disk SHA-256 NOT RUN (routine fast mode).'
}
check_space() {
    local avail
    avail=$(df -Pk -- lab/local | awk 'END {print $4}')
    [[ "$avail" =~ ^[0-9]+$ && "$avail" -ge 8388608 ]]
    avail=$(df -Pk -- build | awk 'END {print $4}')
    [[ "$avail" =~ ^[0-9]+$ && "$avail" -ge 8388608 ]]
}
case "${1-}" in
    audit)
        test "$#" = 1
        audit_disks
        ;;
    prepare)
        test "$#" = 1
        check_disks
        check_space
        test ! -e "$root"
        mkdir -p "$root"
        mkdir -p "$media"/{x86,x64} "$root"/repeat/{x86,x64}
        for arch in x86 x64; do
            case "$arch" in
                x86) shell=win32; target=i686-w64-mingw32;;
                x64) shell=win64; target=x86_64-w64-mingw32;;
            esac
            nix develop --offline ".#$shell" --command bash -euc '
                root=$1 arch=$2 target=$3
                cc="$target-gcc"
                test "$("$cc" -dumpmachine)" = "$target"
                for dir in media repeat; do
                    "$cc" -std=c17 -O2 -Wall -Wextra -Werror -static \
                        -DWINVER=0x0601 -D_WIN32_WINNT=0x0601 \
                        -Wl,--major-os-version,6,--minor-os-version,1,--subsystem,console:6.1,--no-insert-timestamp \
                        lab/dpi-baseline.c -o "$root/$dir/$arch/dpi.exe" -luser32 -lgdi32 -ldwmapi
                done
                cmp "$root/media/$arch/dpi.exe" "$root/repeat/$arch/dpi.exe"
                "$target-objdump" -f -p "$root/media/$arch/dpi.exe" > "$root/pe-$arch.txt"
            ' bash "$root" "$arch" "$target"
        done
        sed 's/$/\r/' lab/dpi-baseline.cmd > "$media/run.cmd"
        xorriso -as mkisofs -J -r -V WIN76_DPI -o "$iso" "$media"
        sha256sum flake.{nix,lock} lab/dpi-baseline.{c,cmd} tools/run-dpi-baseline-fast.sh \
            "$media"/{x86,x64}/dpi.exe "$media/run.cmd" "$iso" > "$root/SHA256SUMS"
        sha256sum --check "$root/SHA256SUMS"
        check_disks
        echo "M3.1 MEDIA READY"
        ;;
    run|verify)
        test "$#" = 2
        role=$2
        case "$role" in lab) parent=$lab;; staging) parent=$staging;; *) exit 2;; esac
        run="$root/$role"
        disk="lab/local/win7-m3-dpi-baseline-$role.qcow2"
        if [[ "$1" == run ]]; then
            test ! -e "$disk"
            test ! -e "$run"
            check_disks
            check_space
            sha256sum --check "$root/SHA256SUMS"
            printf '%s  %s\n' ae6f6aa973aaccc143f57aa960fb035fd9de4daee4ad0cd713322f8c259e7650 "$bios" | sha256sum --check
            if [[ "$role" == staging ]]; then test -f "$root/lab/verified-pass"; fi
            test -r /dev/kvm && test -w /dev/kvm
            mkdir "$run"
            qemu-img create -f qcow2 -F qcow2 -b "${parent##*/}" "$disk"
            qemu-img info --output=json --backing-chain "$disk" > "$run/backing-chain.json"
            jq -e --arg p "$parent" --arg b "$base" 'length == 3 and all(.[]; .format == "qcow2") and .[1].filename == $p and .[2].filename == $b' "$run/backing-chain.json" >/dev/null
            git rev-parse HEAD > "$run/commit.txt"
            "$qemu" --version > "$run/qemu-version.txt"
            echo 'Run D:\run.cmd 96 at 100%; log off/on at 150% and run D:\run.cmd 144.'
            rc=0
            "$qemu" -no-user-config -nodefaults \
                -machine pc-i440fx-11.1 -accel kvm -cpu host -smp 4 -m 8192 \
                -bios "$bios" -nic none -vga std -display gtk \
                -serial "file:$run/serial.log" -monitor none \
                -qmp "unix:$run/qmp.sock,server=on,wait=off" \
                -drive "file=$disk,format=qcow2,if=ide,index=0" \
                -drive "file=$iso,format=raw,if=ide,index=2,media=cdrom,readonly=on" \
                -boot order=c || rc=$?
            printf '%s\n' "$rc" > "$run/qemu-exit.txt"
            exit "$rc"
        fi
        test "$(cat "$run/qemu-exit.txt")" = 0
        qemu-img info --output=json --backing-chain "$disk" > "$run/post-run-backing-chain.json"
        jq -e --arg p "$parent" --arg b "$base" 'length == 3 and all(.[]; .format == "qcow2") and .[1].filename == $p and .[2].filename == $b' "$run/post-run-backing-chain.json" >/dev/null
        qemu-img check "$disk" | tee "$run/image-check.txt"
        check_disks | tee "$run/post-run-disks.txt"
        sha256sum --check "$root/SHA256SUMS" > "$run/post-run-media.txt"
        sha256sum "$run/serial.log" | tee "$run/serial.sha256"
        cat "$run/serial.log"
        for dpi in 96 144; do
            tr -d '\r' < "$run/serial.log" | grep -Fx "W76DPI-SUITE-END dpi=$dpi aggregate=0"
        done
        echo 'Stock DPI measurement matrix PASS; fast structural checks only; behavior still requires review.' > "$run/verified-pass"
        ;;
    *) echo "Usage: $0 audit | prepare | run lab|staging | verify lab|staging" >&2; exit 2;;
esac
