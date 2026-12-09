#!/usr/bin/env bash
# Run only a new disposable M2 fixture guest. Invoke inside the pinned default shell.
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ $# -lt 1 || $# -gt 2 || ( "$1" != lab && "$1" != staging ) ]]; then
    echo "Usage: $0 lab|staging [--multi|--pathcch|--pathcch-combine|--ucrt-stock|--ucrt|--pathcch-parity|--pathcch-contract|--pathcch-redirect|--cpython38|--cpython311|--updated]" >&2
    exit 2
fi
role=$1
base=lab/local/win7-baseline.qcow2
suite=W76IMPORT
duration=600s
case "${2-}" in
    --multi) experiment=multi-import ;;
    --pathcch) experiment=pathcch; suite=W76PATH ;;
    --pathcch-combine) experiment=pathcch-combine; suite=W76PATH ;;
    --pathcch-parity) experiment=pathcch-parity; suite=W76PATH ;;
    --pathcch-contract) experiment=pathcch-contract; suite=W76CONTRACT ;;
    --pathcch-redirect) experiment=pathcch-redirect; suite=W76CONTRACT ;;
    --cpython38) experiment=cpython38; suite=W76PY38 ;;
    --cpython311) experiment=cpython311; suite=W76PY311 ;;
    --updated) experiment=updated-baseline; suite=W76UPDATED; duration=14400s ;;
    --ucrt-stock) experiment=ucrt-stock; suite=W76UCRT ;;
    --ucrt) experiment=ucrt; suite=W76UCRT; duration=1800s ;;
    '') experiment=import-redirection ;;
    *) echo "Unsupported experiment: $2" >&2; exit 2 ;;
esac
disk="lab/local/win7-m2-$experiment-$role.qcow2"
artifacts="build/m2/$experiment"
run="$artifacts/$role"
iso="$artifacts/probes.iso"
base_sha=180e6901b8e1026b93afa1dab616d85d6c22c0126745f332649d5ce29ad743ae
bios_sha=ae6f6aa973aaccc143f57aa960fb035fd9de4daee4ad0cd713322f8c259e7650
qemu="$(command -v qemu-system-x86_64)"
qemu_img="$(command -v qemu-img)"
bios="$(dirname "$(dirname "$qemu")")/share/qemu/bios-256k.bin"

if [[ ! -f "$base" || -w "$base" ]]; then
    echo "Missing or writable M0 base. Stop and inspect; do not boot it." >&2
    exit 1
fi
if [[ -e "$disk" || -e "$run" ]]; then
    echo "Run or overlay already exists. Preserve it; do not overwrite." >&2
    exit 1
fi
for directory in lab/local "$artifacts"; do
    available=$(df -Pk -- "$directory" | awk 'END {print $4}')
    minimum_gib=4
    if [[ "$experiment" == updated-baseline ]]; then minimum_gib=24; fi
    if [[ ! "$available" =~ ^[0-9]+$ ]] || (( available < minimum_gib * 1024 * 1024 )); then
        echo "VM execution requires $minimum_gib GiB available on $directory" >&2
        exit 1
    fi
done
if [[ "$experiment" == updated-baseline ]]; then
    sha256sum --check "$artifacts/preparation/disks.sha256"
    if [[ "$role" == staging ]]; then
        test -f "$artifacts/lab/results/scan-complete.txt"
        tr -d '\r' < "$artifacts/lab/serial.log" | grep -Fx "$suite-SUITE-END aggregate=0"
    fi
fi
parent=$base
if [[ "$experiment" == cpython38 || "$experiment" == cpython311 ]]; then
    parent="lab/local/win7-m2-ucrt-$role.qcow2"
    sha256sum --check "$artifacts/parents.sha256"
fi
test -r /dev/kvm && test -w /dev/kvm
printf '%s  %s\n' "$base_sha" "$base" | sha256sum --check
printf '%s  %s\n' "$bios_sha" "$bios" | sha256sum --check
sha256sum --check "$artifacts/SHA256SUMS"
test -f "$iso"
mkdir "$run"

# Relative backing filename is resolved relative to the overlay's directory.
"$qemu_img" create -f qcow2 -F qcow2 -b "${parent##*/}" "$disk"
"$qemu_img" info --output=json --backing-chain "$disk" > "$run/backing-chain.json"
if [[ "$experiment" == cpython38 || "$experiment" == cpython311 ]]; then
    test "$(jq -er 'select(length == 3 and all(.[]; .format == "qcow2")) | .[1].filename' "$run/backing-chain.json")" = "$parent"
    test "$(jq -er '.[2].filename' "$run/backing-chain.json")" = "$base"
fi
if [[ "$experiment" == updated-baseline ]]; then
    test "$(jq -er 'select(length == 2 and all(.[]; .format == "qcow2")) | .[1].filename' "$run/backing-chain.json")" = "$base"
fi
git rev-parse HEAD > "$run/commit.txt"
"$qemu" --version > "$run/qemu-version.txt"
echo "Run D:\run.cmd via $run/qmp.sock using QMP keyboard input, then send QMP system_powerdown."
echo "Serial output: $run/serial.log"
echo "No NIC; base is read-only. Do not boot the base itself."

rc=0
timeout --kill-after=10s "$duration" "$qemu" -no-user-config -nodefaults \
    -machine pc-i440fx-11.1 -accel kvm -cpu host -smp 4 -m 8192 \
    -bios "$bios" -nic none -vga std -display none \
    -serial "file:$run/serial.log" -monitor none -qmp "unix:$run/qmp.sock,server=on,wait=off" \
    -drive "file=$disk,format=qcow2,if=ide,index=0" \
    -drive "file=$iso,format=raw,if=ide,index=2,media=cdrom,readonly=on" \
    -boot order=c || rc=$?
printf '%s\n' "$rc" > "$run/qemu-exit.txt"
printf '%s  %s\n' "$base_sha" "$base" | sha256sum --check
if [[ "$experiment" == cpython38 || "$experiment" == cpython311 ]]; then
    sha256sum --check "$artifacts/parents.sha256" > "$run/post-run-parents.txt"
elif [[ "$experiment" == updated-baseline ]]; then
    sha256sum --check "$artifacts/preparation/disks.sha256" > "$run/post-run-parents.txt"
fi
"$qemu_img" check "$disk" > "$run/image-check.txt"
sha256sum --check "$artifacts/SHA256SUMS" > "$run/post-run-sha256.txt"
if [[ -f "$run/serial.log" ]]; then
    cat "$run/serial.log"
    sha256sum "$run/serial.log"
    tr -d '\r' < "$run/serial.log" | grep -Fx "$suite-SUITE-END aggregate=0" || exit 1
else
    echo "No serial log captured." >&2
    exit 1
fi
exit "$rc"
