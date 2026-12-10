#!/usr/bin/env bash
# Run as root on an already configured lab host, with the guest shut down.
set -euo pipefail
export LC_ALL=C
umask 077
fail() { printf 'Receipt extraction failed: %s\n' "$*" >&2; exit 1; }
usage() {
    echo 'Usage: extract-guest-receipts.sh --cold IMAGE.qcow2 /dev/nbdN PARTITION NTFS_UUID FRESH_OUTPUT GUEST_DIR [GUEST_DIR ...]'
}
cleanup() {
    local rc=$?
    trap - EXIT INT TERM
    if { (( mounted )) || findmnt -rn --mountpoint "$mountpoint" >/dev/null; } &&
        ! umount -- "$mountpoint"; then
        printf 'Cleanup failed: unmount %s before disconnecting %s\n' "$mountpoint" "$nbd" >&2
        exit 1
    fi
    if (( connected )) && ! qemu-nbd --disconnect "$nbd"; then
        printf 'Cleanup failed: disconnect %s manually\n' "$nbd" >&2
        rc=1
    fi
    rmdir -- "$mountpoint" || { printf 'Cleanup failed: remove empty mount point %s\n' "$mountpoint" >&2; rc=1; }
    if (( rc != 0 )); then printf 'Extraction incomplete. Preserve or inspect %s\n' "$out" >&2; fi
    exit "$rc"
}
check_closed() {
    local output rc=0
    output=$(fuser "$image" 2>&1) || rc=$?
    [[ "$rc" == 1 && -z "$output" ]] || fail "image in use or open-file check failed: $output"
}
mount_receipt_volume() {
    ntfs-3g -o ro,norecover,nodev,nosuid,noexec "$partition" "$mountpoint" ||
        fail "read-only NTFS mount without recovery failed: $partition"
}
# Let host tests exercise these functions without privileged commands.
if [[ "${BASH_SOURCE[0]}" != "$0" ]]; then return; fi

if [[ ${1-} == --help && $# == 1 ]]; then usage; exit 0; fi
if [[ $# -lt 7 || "${1-}" != --cold ]]; then usage >&2; exit 2; fi
shift
image=$1 nbd=$2 number=$3 uuid=$4 out=$5
shift 5
[[ "$nbd" =~ ^/dev/nbd[0-9]+$ && "$number" =~ ^[1-9][0-9]*$ ]] ||
    fail 'select an NBD device and a positive partition number'
[[ "$uuid" =~ ^[0-9A-Fa-f]{16}$ ]] || fail 'supply the expected 16-digit NTFS UUID'
for directory in "$@"; do
    [[ "$directory" =~ ^(W76|Windows76)-[a-zA-Z0-9_][a-zA-Z0-9_.-]*(/[a-zA-Z0-9_][a-zA-Z0-9_.-]*)*$ ]] ||
        fail "unsafe guest receipt directory: $directory"
done
[[ -f "$image" && ! -L "$image" && "$image" == *.qcow2 ]] ||
    fail 'image must name a regular QCOW2 file, not a block device or symlink'
[[ ! -e "$out" && ! -L "$out" ]] || fail "output already exists: $out"
[[ -b "$nbd" && ! -L "$nbd" ]] || fail "NBD device unavailable: $nbd"
(( EUID == 0 )) || fail 'root is required for NBD and mounting'
for cmd in qemu-img qemu-nbd jq ntfs-3g blkid blockdev findmnt fuser flock umount python3; do
    command -v "$cmd" >/dev/null || fail "missing command: $cmd"
done
image=$(realpath -- "$image")
helper=$(realpath -- "$(dirname "$0")/archive-guest-receipts.py")
dev=${nbd##*/}
sys="/sys/class/block/$dev"
partition="${nbd}p${number}"
exec 9>"/run/lock/windows76-$dev.lock"
flock -n 9 || fail "$nbd is reserved by another receipt extraction"
[[ -r "$sys/size" && $(<"$sys/size") == 0 && ! -e "$sys/pid" ]] ||
    fail "$nbd is already connected or its kernel state is unavailable"

check_closed
if ! qemu-img info --output=json "$image" | jq -e '.format == "qcow2"' >/dev/null; then
    fail 'cannot verify QCOW2 format and access with normal QEMU locking'
fi
mkdir -- "$out" || fail "cannot create fresh output directory: $out"
mountpoint=$(mktemp -d "${TMPDIR:-/tmp}/w76-receipts.XXXXXXXX") || fail 'cannot create mount point'
connected=0
mounted=0
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
check_closed
if ! qemu-nbd --read-only --format=qcow2 --connect="$nbd" "$image"; then
    fail "read-only NBD connect failed: $nbd"
fi
connected=1
for ((i=0; i<30; ++i)); do
    [[ -b "$partition" ]] && break
    sleep 1
done
partsys="$sys/${partition##*/}"
[[ -b "$partition" && ! -L "$partition" && -r "$partsys/partition" &&
   $(<"$partsys/partition") == "$number" ]] || fail "partition did not appear on $nbd: $partition"
[[ $(blockdev --getro "$nbd") == 1 && $(blockdev --getro "$partition") == 1 ]] ||
    fail 'NBD disk or partition is writable'
if findmnt -rn --source "$partition" >/dev/null; then fail "partition already mounted: $partition"; fi
kind=$(blkid -p -s TYPE -o value "$partition") || fail 'cannot identify partition filesystem'
actual=$(blkid -p -s UUID -o value "$partition") || fail 'cannot read partition UUID'
[[ "$kind" == ntfs && "${actual^^}" == "${uuid^^}" ]] ||
    fail "partition identity mismatch: type=$kind UUID=$actual expected NTFS UUID=$uuid"
mount_receipt_volume
mounted=1
options=$(findmnt -rn --mountpoint "$mountpoint" -o OPTIONS) || fail 'cannot verify mount options'
for option in ro nodev nosuid noexec; do
    [[ ",$options," == *",$option,"* ]] || fail "mount lacks expected option: $option"
done
printf 'image=%s\nnbd=%s\npartition=%s\nntfs_uuid=%s\nmount_options=%s\n' \
    "$image" "$nbd" "$partition" "$actual" "$options" > "$out/source.txt"
python3 -B "$helper" "$mountpoint" "$out" "$@" || fail 'receipt archive creation failed'
(cd "$out" && sha256sum --check SHA256SUMS)
