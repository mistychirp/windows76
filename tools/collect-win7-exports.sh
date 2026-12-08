#!/usr/bin/env bash
# Run in the pinned default shell. Read the cold stock guest via a disposable overlay.
set -euo pipefail
cd "$(dirname "$0")/.."
base=lab/local/win7-baseline.qcow2
out=build/m2/dependency-inventory/stock
base_sha=180e6901b8e1026b93afa1dab616d85d6c22c0126745f332649d5ce29ad743ae
test -f "$base" && test ! -w "$base"
mkdir -p "$(dirname "$out")"
mkdir "$out"
check_base() {
    printf '%s  %s\n' "$base_sha" "$base" | sha256sum --check
}
check_base | tee "$out/base-before.txt"
trap 'rc=$?; check_base > "$out/base-after.txt" || rc=1; exit "$rc"' EXIT
qemu-img --version > "$out/qemu-img-version.txt"
qemu-img create -f qcow2 -F qcow2 -b "$(realpath "$base")" "$out/offline.qcow2"
qemu-img info --output=json --backing-chain "$out/offline.qcow2" > "$out/backing-chain.json"
qemu-img convert -O raw "$out/offline.qcow2" "$out/disk.raw"
# The M0 disk is MBR. List partitions with 7-Zip, then stream the largest
# NTFS partition to a sparse file without mounting the guest filesystem.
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
# Keep only the immediate system directories' PE module candidates.
for folder in System32 SysWOW64; do
    LC_ALL=C 7z x -y -ssc- -tNTFS -o"$out/files" "$out/windows.ntfs" \
        "Windows/$folder/*.dll" "Windows/$folder/*.exe" "Windows/$folder/*.drv" \
        "Windows/$folder/*.cpl" "Windows/$folder/*.ocx" "Windows/$folder/*.sys" \
        > "$out/extract-$folder.log"
    test -f "$out/files/Windows/$folder/kernel32.dll"
    test -f "$out/files/Windows/$folder/apisetschema.dll"
    test -f "$out/files/Windows/$folder/IPHLPAPI.DLL"
done
qemu-img check "$out/offline.qcow2" > "$out/overlay-check.txt"
