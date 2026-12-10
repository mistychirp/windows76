#!/usr/bin/env bash
# Scan the pinned M3.4-A inputs documented in the report. Never run the PEs.
set -euo pipefail
export LC_ALL=C
if [[ $# != 2 ]]; then
    echo "Usage: $0 staged-input-root new-report-directory" >&2
    exit 2
fi
root=$(realpath -- "$1")
out=$(realpath -m -- "$2")
scanner="$(dirname "$(realpath -- "$0")")/pe-dependencies.py"
(
    cd "$root/catalogs"
    sha256sum --check <<'PINS'
ac3488b36b53760c0ccca39fe85df4a68fcc299bf15d230c7d50b1ffa10e6ace  stock-x86.json
d3c09f211be28ab51bb1339a8a0158f4054089e004521a8678aee8c8261c3beb  stock-x64.json
PINS
)
(
    cd "$root"
    sha256sum --check <<'PINS'
9ac354aa066f08d42bbc56c998fd4b00de69f3b4c9e85fee71f0f2f3d159c53b  mozilla/115.15.0esr-Firefox%20Setup%20115.15.0esr.exe
fed13ad2485e5988f61fd6b6e39ac0ad216b520464bac4e454de37b3a8b0e123  mozilla/115.15.0esr-win32.exe
5bf1a62e5626984a9042e1204bac2e57ac4f0c2fe494a41b4364cb7afecbb62e  mozilla/128.0esr-Firefox%20Setup%20128.0esr.exe
ec31d757dd82831d201ffcf47ffeac4175df739e0c02d5122e89aeeadfb988cc  gimp/gimp-3.2.4-setup.exe
b8bc370b76653c194caf32450056030be580b9fa97348fb31b2e2e61ee8d2393  download/npp.8.8.8.portable.x64.zip
2eb210e12403b121eb5bd02aaf10e5bcd816d82abad13e785e23c7be245843a6  download/npp/notepad++.exe
PINS
)
mkdir -- "$out"
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT

scan() {
    local arch=$1 input=$2 label=$3
    python3 -B "$scanner" scan "$root/catalogs/stock-$arch.json" "$input" \
        "$out/$label" --label "$label"
}

installer() {
    local input=$1 label=$2
    mkdir "$scratch/$label"
    cp -- "$input" "$scratch/$label/"
    scan x86 "$scratch/$label" "$label"
}

for release in 115.15.0esr 115.15.0esr-win32 128.0esr; do
    arch=x64
    if [[ $release == *-win32 ]]; then
        arch=x86
        input="$root/mozilla/$release.exe"
    else
        input="$root/mozilla/$release-Firefox%20Setup%20$release.exe"
    fi
    installer "$input" "fx-$release-sfx"
    scan x86 "$root/mozilla/$release" "fx-$release-setup"
    scan "$arch" "$root/mozilla/$release/core" "fx-$release-core"
    if [[ $arch == x64 ]]; then
        installer "$root/mozilla/$release/core/maintenanceservice_installer.exe" "fx-$release-service-installer"
    fi
    scan x86 "$root/mozilla/$release/core/uninstall" "fx-$release-uninstall"
    scan "$arch" "$root/mozilla/$release/core/gmp-clearkey/0.1" "fx-$release-clearkey"
done
scan x64 "$root/download/npp" npp-8.8.8
scan x64 "$root/download/npp/updater" npp-8.8.8-updater
for plugin in Config NppConverter NppExport mimeTools; do
    scan x64 "$root/download/npp/plugins/$plugin" "npp-8.8.8-plugin-$plugin"
done
installer "$root/gimp/gimp-3.2.4-setup.exe" gimp-3.2.4-setup
