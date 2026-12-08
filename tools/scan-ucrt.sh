#!/usr/bin/env bash
# Run in the pinned default shell after cold extraction of an updated overlay.
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ $# != 1 || ( "$1" != lab && "$1" != staging ) ]]; then
    echo "Usage: $0 lab|staging" >&2
    exit 2
fi
root=build/m2/dependency-inventory
run="build/m2/ucrt/$1"
out="$run/results"
mkdir "$out"
for arch in x86 x64; do
    case "$arch" in
        x86) folder=SysWOW64; tag=win32 ;;
        x64) folder=System32; tag=amd64 ;;
    esac
    source="$run/stock/files/Windows/$folder"
    catalog="$out/stock-$arch.json"
    python3 -B tools/pe-dependencies.py catalog "$arch" "$source" "$catalog"
    for version in 3.8.10 3.11.9; do
        package="python-$version-embed-$tag"
        python3 -B tools/pe-dependencies.py scan "$catalog" "$root/packages/$package" \
            "$out/$package" --label "$package"
    done
    python3 -B - "$source" "$root/results/stock-$arch.json" "$catalog" "$out" "$arch" <<'PY'
from pathlib import Path
import json
import shutil
import sys

source, baseline, current, out = map(Path, sys.argv[1:5])
arch = sys.argv[5]
old = json.loads(baseline.read_bytes())
new = json.loads(current.read_bytes())
old_hashes = {item["module"].lower(): item["sha256"] for item in old["modules"]}

def is_ucrt(name):
    return name == "ucrtbase.dll" or name.startswith("api-ms-win-crt-")

cohort = [item for item in new["modules"]
          if is_ucrt(item["module"].lower()) and item.get("arch") == arch and "error" not in item]
if not any(item["module"].lower() == "ucrtbase.dll" for item in cohort) or len(cohort) < 2:
    sys.exit("Updated catalog is missing the UCRT provider or forwarders")
inputs = out / f"ucrt-modules-{arch}"
inputs.mkdir()
for item in cohort:
    shutil.copyfile(source / item["module"], inputs / item["module"])
names = {item["module"].lower() for item in cohort}
new["modules"] = [item for item in new["modules"] if item["module"].lower() not in names]
for name, record in (
    (f"system-catalog-{arch}.json", new),
    (f"ucrt-changes-{arch}.json", [{"module": item["module"],
        "before": old_hashes.get(item["module"].lower()), "after": item["sha256"],
        "exports": len(item["exports"])} for item in cohort]),
):
    with (out / name).open("x", encoding="utf-8") as file:
        json.dump(record, file, indent=2, sort_keys=True)
        file.write("\n")
PY
    python3 -B tools/pe-dependencies.py scan "$out/system-catalog-$arch.json" "$out/ucrt-modules-$arch" \
        "$out/system-ucrt-$arch" --label "system-ucrt-$arch"
done
