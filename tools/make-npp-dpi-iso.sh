#!/usr/bin/env bash
# Run with the pinned default shell and use a new output directory.
set -euo pipefail
export LC_ALL=C TZ=UTC SOURCE_DATE_EPOCH=1767225600
umask 022
if [[ $# != 4 ]]; then
    echo "Usage: $0 completed-adapter-build accepted-source-media-root accepted-amd64-dll new-output-directory" >&2
    exit 2
fi
build=$(realpath -- "$1")
control=$(realpath -- "$2")
provider=$(realpath -- "$3")
out=$(realpath -m -- "$4")
repo=$(cd -- "$(dirname -- "$0")/.." && pwd)
source_tree="$build/source"

test -s "$source_tree/bin.x86_64/notepad++.exe"
test -f "$source_tree/bin.x86_64/doLocalConf.xml"
test -f "$source_tree/PowerEditor/src/W76NppDpi/adapter.cpp"
(
    cd "$control"
    sha256sum --check --quiet SHA256SUMS
    sha256sum --check --quiet <<'PINS'
e59b949cd3b364261e5fd0802782e6539dc7f810191f64f481af1cabbd94f72e  APP/notepad++.exe
bfedc05d2bab8555c689ee77c24746d738f05abb4eba46d71f8621ee68182c60  FIXTURE/input.txt
3b8dad5aa345c90d77e19cd396072ef82cede55d0f2e89d99da96137d1cd58cb  FIXTURE/expected.txt
e465d81140f97bfd34a9659f944ca6625af96f0fb51e454fcc2af3774accb590  SOURCE/notepad-plus-plus-v8.8.8.tar.gz
PINS
    test ! -e APP/w76dpi.dll
)
printf '%s  %s\n' 9cb26144ea2a48a0491113ffc071884c04641f8d7a14fce69e702597611c1973 "$provider" | sha256sum --check
mkdir -- "$out"
mkdir -p "$out/media"/{APP,PROVIDER,SOURCE/src,SOURCE/tools,SOURCE/lab}
cp -R "$source_tree/bin.x86_64/." "$out/media/APP/"
cp "$control"/APP/*LICENSE.txt "$out/media/APP/"
cp -R "$control/APP" "$out/media/ROLLBACK"
cp -R "$control/FIXTURE" "$out/media/FIXTURE"
cp "$provider" "$out/media/PROVIDER/w76dpi.dll"
cp "$control/SOURCE/notepad-plus-plus-v8.8.8.tar.gz" "$out/media/SOURCE/"
cp "$repo"/flake.{nix,lock} "$out/media/SOURCE/"
cp -R "$repo/src/npp-dpi" "$out/media/SOURCE/src/"
cp "$repo"/tools/{apply-npp-dpi-adapter.py,build-npp-source-control.sh,make-npp-dpi-iso.sh} "$out/media/SOURCE/tools/"
cp "$repo"/lab/{npp-dpi-integration.txt,npp-dpi-stage.cmd,npp-dpi-policy-test.cpp} "$out/media/SOURCE/lab/"
sed 's/$/\r/' "$repo/lab/npp-dpi-integration.txt" > "$out/media/README.txt"
sed 's/$/\r/' "$repo/lab/npp-dpi-stage.cmd" > "$out/media/stage.cmd"
(
    cd "$out/media"
    find . -type f ! -name SHA256SUMS -print0 | sort -z | xargs -0 sha256sum > SHA256SUMS
    sha256sum --check SHA256SUMS > "$out/media-verify.txt"
)
find "$out/media" -exec touch -h -d "@$SOURCE_DATE_EPOCH" {} +
xorriso -as mkisofs -J -r -V W76NPP_DPI -o "$out/media.iso" "$out/media"
sha256sum "$out/media.iso" > "$out/iso.sha256"
