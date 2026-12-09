#!/usr/bin/env bash
# Run in the pinned default shell after cold export collection.
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ $# != 1 || ( "$1" != lab && "$1" != staging ) ]]; then
    echo "Usage: $0 lab|staging" >&2
    exit 2
fi
root=build/m2/updated-baseline
out="$root/$1/results"
mkdir "$out"
packages=$(mktemp -d "$out/archives.XXXXXX")
trap 'rm -rf -- "$packages"' EXIT
python3 -B tools/extract-cpython-inventory.py build/m2/dependency-inventory/downloads "$packages/verified"
for arch in x86 x64; do
    case "$arch" in
        x86) folder=SysWOW64; tag=win32 ;;
        x64) folder=System32; tag=amd64 ;;
    esac
    source="$root/$1/stock/files/Windows/$folder"
    catalog="$out/stock-$arch.json"
    python3 -B tools/pe-dependencies.py catalog "$arch" "$source" "$catalog"
    for version in 3.8.10 3.11.9; do
        package="python-$version-embed-$tag"
        python3 -B tools/pe-dependencies.py scan "$catalog" "$packages/verified/$package" \
            "$out/$package" --label "$package"
    done
done
sha256sum --check "$root/preparation/disks.sha256" > "$out/post-scan-disks.txt"
printf '%s\n' 'Both export catalogs and all four CPython static scans completed.' > "$out/scan-complete.txt"
