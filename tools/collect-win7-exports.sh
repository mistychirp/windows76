#!/usr/bin/env bash
# Run in the pinned default shell. Read from a cold disposable overlay.
set -euo pipefail
cd "$(dirname "$0")/.."
base=lab/local/win7-baseline.qcow2
out=build/m2/dependency-inventory/stock
overlay=
if [[ $# != 0 ]]; then
    if [[ $# != 2 || ( "$1" != --ucrt && "$1" != --updated && "$1" != --updated-evidence ) || ( "$2" != lab && "$2" != staging ) ]]; then
        echo "Usage: $0 [--ucrt|--updated|--updated-evidence lab|staging]" >&2
        exit 2
    fi
    role=$2
    if [[ "$1" == --updated* ]]; then
        profile=updated-baseline
        marker='W76UPDATED-SUITE-END aggregate=0'
    else
        profile=ucrt
        marker='W76UCRT-END aggregate=0'
    fi
    run="build/m2/$profile/$role"
    test "$(cat "$run/qemu-exit.txt")" = 0
    if [[ "$1" != --updated-evidence ]]; then
        tr -d '\r' < "$run/serial.log" | grep -Fx "$marker"
    fi
    overlay="lab/local/win7-m2-$profile-$role.qcow2"
    out="$run/stock"
    if [[ "$1" == --updated-evidence ]]; then out="$run/failure"; fi
fi
base_sha=180e6901b8e1026b93afa1dab616d85d6c22c0126745f332649d5ce29ad743ae
test -f "$base" && test ! -w "$base"
mkdir -p "$(dirname "$out")"
# Conservative headroom for sparse scratch images plus extracted PE files.
# This is a minimum, not a guarantee of peak allocation.
available_kib=$(df -Pk -- "$(dirname "$out")" | awk 'END {print $4}')
if [[ ! "$available_kib" =~ ^[0-9]+$ ]] || (( available_kib < 20 * 1024 * 1024 )); then
    echo "Cold collection requires at least 20 GiB available; inspect lab artifacts first." >&2
    exit 1
fi
mkdir "$out"
printf '%s\n' "$available_kib" > "$out/free-before-kib.txt"
check_base() {
    printf '%s  %s\n' "$base_sha" "$base" | sha256sum --check
}
check_base | tee "$out/base-before.txt"
scratch=("$out/windows.ntfs")
if [[ "${profile-}" != updated-baseline ]]; then scratch+=("$out/disk.raw"); fi
finish_collection() {
    local rc=$?
    trap - EXIT
    check_base > "$out/base-after.txt" || rc=1
    if (( rc == 0 )) && [[ "${W76_KEEP_RAW:-0}" != 1 ]]; then
        # These exact files were created in the new output directory by
        # this invocation. Never remove the source overlay or PE evidence.
        du -h -- "${scratch[@]}" > "$out/scratch-sizes.txt" || rc=1
        if (( rc == 0 )); then
            rm -- "${scratch[@]}" || rc=1
        fi
        if (( rc == 0 )); then
            printf '%s\n' 'Temporary disk images removed after successful extraction.' > "$out/scratch-cleanup.txt" || rc=1
        fi
    fi
    if (( rc != 0 )) && [[ "${profile-}" == updated-baseline ]]; then
        rm -f -- "${scratch[@]}"
    fi
    exit "$rc"
}
trap finish_collection EXIT
qemu-img --version > "$out/qemu-img-version.txt"
if [[ -z "$overlay" ]]; then
    overlay="$out/offline.qcow2"
    qemu-img create -f qcow2 -F qcow2 -b "$(realpath "$base")" "$overlay"
fi
qemu-img info --output=json --backing-chain "$overlay" > "$out/backing-chain.json"
backing=$(jq -er '
    select(length == 2 and .[0]["backing-filename-format"] == "qcow2") | .[1].filename
' "$out/backing-chain.json")
test "$(realpath "$backing")" = "$(realpath "$base")"
if [[ "${profile-}" == updated-baseline ]]; then
    qemu-img dd -f qcow2 if="$overlay" of="$out/mbr.bin" bs=512 count=1
    disk_size=$(jq -er '.[0]["virtual-size"]' "$out/backing-chain.json")
    extent=$(python3 -B tools/win7-mbr-ntfs.py "$out/mbr.bin" "$disk_size")
    read -r offset size <<< "$extent"
    opts=$(jq -nc --arg file "$(realpath "$overlay")" --argjson offset "$offset" --argjson size "$size" \
        '{driver:"raw",offset:$offset,size:$size,file:{driver:"qcow2",file:{driver:"file",filename:$file}}}')
    printf '%s\n' "$opts" > "$out/partition-source.json"
    qemu-img convert -O raw "json:$opts" "$out/windows.ntfs"
else
    qemu-img convert -O raw "$overlay" "$out/disk.raw"
    # List the M0 partitions with 7-Zip, then stream the largest NTFS partition.
    LC_ALL=C 7z l -tMBR -slt "$out/disk.raw" > "$out/partitions.txt"
    partition=$(python3 - "$out/partitions.txt" <<'PY'
from pathlib import Path
import re
import sys
entries = []
for record in Path(sys.argv[1]).read_text().split("\n\n"):
    path = re.search(r"^Path = ([0-9]+\.ntfs)$", record, re.M | re.I)
    size = re.search(r"^Size = ([0-9]+)$", record, re.M)
    if path and size:
        entries.append((int(size[1]), path[1]))
if not entries:
    sys.exit("No NTFS partition in the M0 disk")
print(max(entries)[1])
PY
)
    7z x -tMBR -so "$out/disk.raw" "$partition" |
        dd of="$out/windows.ntfs" bs=4M iflag=fullblock conv=sparse status=none
fi
# Keep only the immediate system directories' PE module candidates.
for folder in System32 SysWOW64; do
    if [[ "${1-}" == --updated-evidence ]]; then break; fi
    LC_ALL=C 7z x -y -ssc- -tNTFS -o"$out/files" "$out/windows.ntfs" \
        "Windows/$folder/*.dll" "Windows/$folder/*.exe" "Windows/$folder/*.drv" \
        "Windows/$folder/*.cpl" "Windows/$folder/*.ocx" "Windows/$folder/*.sys" \
        > "$out/extract-$folder.log"
    test -f "$out/files/Windows/$folder/kernel32.dll"
    test -f "$out/files/Windows/$folder/apisetschema.dll"
    test -f "$out/files/Windows/$folder/IPHLPAPI.DLL"
done
if [[ "${profile-}" == updated-baseline ]]; then
    LC_ALL=C 7z x -ssc- -tNTFS -o"$out/evidence" "$out/windows.ntfs" \
        'Windows76-Updated/*' 'Windows/Logs/CBS/*.log' 'Windows/Logs/CBS/*.cab' 'Windows/Logs/DISM/dism.log' \
        'Windows/WindowsUpdate.log' > "$out/extract-servicing.log"
    if [[ "${1-}" != --updated-evidence ]]; then
        test -f "$out/evidence/Windows76-Updated/after-packages.txt"
    fi
elif [[ -n "${role-}" ]]; then
    LC_ALL=C 7z x -ssc- -tNTFS -o"$out/evidence" "$out/windows.ntfs" \
        'Windows76-UCRT/*.txt' 'Windows76-UCRT/*.log' 'Windows/Logs/CBS/CBS.log' > "$out/extract-servicing.log"
    test -f "$out/evidence/Windows76-UCRT/after-kb2999226.txt"
fi
qemu-img check "$overlay" > "$out/overlay-check.txt"
