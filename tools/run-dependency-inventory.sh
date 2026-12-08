#!/usr/bin/env bash
# Run in the pinned default shell after stock collection and package extraction.
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ $# != 1 || ( "$1" != results && "$1" != repeat ) ]]; then
    echo "Usage: bash tools/run-dependency-inventory.sh results|repeat" >&2
    exit 2
fi
root=build/m2/dependency-inventory
out="$root/$1"
mkdir "$out"
for arch in x86 x64; do
    case "$arch" in
        x86) folder=SysWOW64; tag=win32 ;;
        x64) folder=System32; tag=amd64 ;;
    esac
    catalog="$out/stock-$arch.json"
    python3 -B tools/pe-dependencies.py catalog "$arch" "$root/stock/files/Windows/$folder" "$catalog"
    for version in 3.8.10 3.11.9; do
        package="python-$version-embed-$tag"
        python3 -B tools/pe-dependencies.py scan "$catalog" "$root/packages/$package" \
            "$out/$package" --label "$package"
    done
    python3 -B tools/pe-dependencies.py scan "$catalog" "build/m2/multi-import/media/$arch" \
        "$out/owned-$arch" --label "owned-$arch"
done
python3 -B tools/pe-dependencies.py scan "$out/stock-x64.json" "$root/owned-delay-x64" \
    "$out/owned-delay-x64" --label owned-delay-x64
