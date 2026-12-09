#!/usr/bin/env bash
# Manual M2.10 first replay: original M2.8 media on the reviewed M2.9 OS.
set -euo pipefail
cd "$(dirname "$0")/.."
root=build/m2/updated-cpython-runtime
iso=build/m2/cpython311/probes.iso
base=lab/local/win7-baseline.qcow2
lab=lab/local/win7-m2-updated-baseline-lab.qcow2
staging=lab/local/win7-m2-updated-baseline-staging.qcow2
manifest="$root/protected.sha256"
iso_sha=82f62670bd675575968b59b6e871737359ad00f0b52ffbaac1b598e95ad22ee5
qemu="$(command -v qemu-system-x86_64)"
bios="$(dirname "$(dirname "$qemu")")/share/qemu/bios-256k.bin"
verify_inputs() {
    printf '%s  %s\n' "$iso_sha" "$iso" | sha256sum --check
    printf '%s  %s\n' ae6f6aa973aaccc143f57aa960fb035fd9de4daee4ad0cd713322f8c259e7650 "$bios" | sha256sum --check
    printf '%s  %s\n' \
        180e6901b8e1026b93afa1dab616d85d6c22c0126745f332649d5ce29ad743ae "$base" \
        a76d850d2ed1db6789cd349a95604962ad5d0865c580d34b38d2fcf5fbec3de3 lab/local/win7-m2-ucrt-lab.qcow2 \
        12f8efc31382603b928d655a3036ded77ee266b65b9a39d7fdea6fd2b15abe91 lab/local/win7-m2-ucrt-staging.qcow2 | sha256sum --check
    test ! -w "$base"
}
check_parent() {
    local role=$1 parent=$2
    local source="build/m2/updated-baseline/$role"
    test "$(cat "$source/qemu-exit.txt")" = 0
    tr -d '\r' < "$source/serial.log" | grep -Fx 'W76UPDATED-SUITE-END aggregate=0'
    qemu-img info --output=json --backing-chain "$parent" |
        jq -e --arg b "$base" 'length == 2 and all(.[]; .format == "qcow2") and .[1].filename == $b' >/dev/null
    qemu-img check "$parent"
}
case "${1-}" in
    prepare)
        test "$#" = 1
        test ! -e "$root"
        verify_inputs
        check_parent lab "$lab"
        check_parent staging "$staging"
        mkdir "$root"
        sha256sum "$base" lab/local/win7-m2-ucrt-{lab,staging}.qcow2 "$lab" "$staging" > "$manifest"
        sha256sum --check "$manifest"
        sha256sum "$iso" > "$root/iso.sha256"
        df -h "$root" lab/local
        cat "$manifest"
        ;;
    run|verify)
        test "$#" = 2
        role=$2
        case "$role" in lab) parent=$lab;; staging) parent=$staging;; *) exit 2;; esac
        run="$root/replay-$role"
        disk="lab/local/win7-m2-updated-cpython-replay-$role.qcow2"
        if [[ "$1" == run ]]; then
            test ! -e "$run"
            test ! -e "$disk"
            verify_inputs
            sha256sum --check "$manifest"
            if [[ "$role" == staging ]]; then
                test -f "$root/replay-lab/verified-pass"
            fi
            for directory in lab/local "$root"; do
                available=$(df -Pk -- "$directory" | awk 'END {print $4}')
                if [[ ! "$available" =~ ^[0-9]+$ ]] || (( available < 8 * 1024 * 1024 )); then
                    echo "Need at least 8 GiB available for this bounded replay." >&2
                    exit 1
                fi
            done
            test -r /dev/kvm && test -w /dev/kvm
            mkdir "$run"
            qemu-img create -f qcow2 -F qcow2 -b "${parent##*/}" "$disk"
            qemu-img info --output=json --backing-chain "$disk" > "$run/backing-chain.json"
            jq -e --arg p "$parent" --arg b "$base" 'length == 3 and all(.[]; .format == "qcow2") and .[1].filename == $p and .[2].filename == $b' "$run/backing-chain.json" >/dev/null
            git rev-parse HEAD > "$run/commit.txt"
            "$qemu" --version > "$run/qemu-version.txt"
            echo "In guest, run D:\run.cmd. Read serial.log and shut down normally. Do not close the VM window to stop it."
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
        qemu-img check "$disk" | tee "$run/image-check.txt"
        sha256sum --check "$manifest" | tee "$run/post-run-protected.txt"
        sha256sum --check "$root/iso.sha256" | tee "$run/post-run-iso.txt"
        sha256sum "$run/serial.log" | tee "$run/serial.sha256"
        cat "$run/serial.log"
        tr -d '\r' < "$run/serial.log" | grep -Fx 'W76PY311-SUITE-END aggregate=0'
        # This marker accepts the replay only, not the full M2.10 matrix.
        printf '%s\n' 'Original M2.8 replay PASS; full M2.10 still pending.' > "$run/verified-pass"
        ;;
    *) echo "Usage: $0 prepare | run lab|staging | verify lab|staging" >&2; exit 2;;
esac
