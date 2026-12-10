#!/usr/bin/env bash
# Run with the pinned default shell's xorriso and use a new output directory.
set -euo pipefail
export LC_ALL=C TZ=UTC SOURCE_DATE_EPOCH=1767225600
umask 022
if [[ $# != 3 ]]; then
    echo "Usage: $0 completed-build source-archive new-media-directory" >&2
    exit 2
fi
build=$(realpath -- "$1")
archive=$(realpath -- "$2")
out=$(realpath -m -- "$3")
repo=$(cd -- "$(dirname -- "$0")/.." && pwd)
source_tree="$build/source"
test -s "$source_tree/bin.x86_64/notepad++.exe"
test -f "$source_tree/bin.x86_64/doLocalConf.xml"
printf '%s  %s\n' e465d81140f97bfd34a9659f944ca6625af96f0fb51e454fcc2af3774accb590 "$archive" | sha256sum --check
mkdir -- "$out"
mkdir -p "$out/media"/{APP,FIXTURE,SOURCE/tools,SOURCE/lab}
cp -R "$source_tree/bin.x86_64/." "$out/media/APP/"
cp "$source_tree/LICENSE" "$out/media/APP/LICENSE.txt"
cp "$source_tree/scintilla/License.txt" "$out/media/APP/SCINTILLA-LICENSE.txt"
cp "$source_tree/lexilla/License.txt" "$out/media/APP/LEXILLA-LICENSE.txt"
cp "$source_tree/lexilla/test/unit/LICENSE_1_0.txt" "$out/media/APP/BOOST-LICENSE.txt"
cp "$archive" "$out/media/SOURCE/notepad-plus-plus-v8.8.8.tar.gz"
cp "$repo"/flake.{nix,lock} "$out/media/SOURCE/"
cp "$repo/tools/build-npp-source-control.sh" "$repo/tools/make-npp-source-control-iso.sh" "$out/media/SOURCE/tools/"
cp "$repo/lab/npp-source-control.txt" "$out/media/SOURCE/lab/"
sed 's/$/\r/' "$repo/lab/npp-source-control.txt" > "$out/media/README.txt"
printf 'Windows76 M3.4-C\r\nFindMe-144 caf\303\251\r\n' > "$out/media/FIXTURE/input.txt"
cp "$out/media/FIXTURE/input.txt" "$out/media/FIXTURE/expected.txt"
printf 'SOURCE-CONTROL' >> "$out/media/FIXTURE/expected.txt"
(
    cd "$out/media"
    find . -type f ! -name SHA256SUMS -print0 | sort -z | xargs -0 sha256sum > SHA256SUMS
    sha256sum --check SHA256SUMS > "$out/media-verify.txt"
)
find "$out/media" -exec touch -h -d "@$SOURCE_DATE_EPOCH" {} +
xorriso -as mkisofs -J -r -V W76NPP_CTRL -o "$out/media.iso" "$out/media"
sha256sum "$out/media.iso" > "$out/iso.sha256"
