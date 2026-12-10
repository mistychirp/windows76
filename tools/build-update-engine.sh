#!/usr/bin/env bash
# Build only the native per-user engine. Never launch a guest or change parents.
set -euo pipefail
cd "$(dirname "$0")/.."
out=${1:-build/m5/dp1-engine-release}
test ! -e "$out"
mkdir -p "$out"
nix develop --offline --no-write-lock-file .#win64 --command bash -euc '
  out=$1
  cxx=x86_64-w64-mingw32-g++
  "$cxx" -v 2>"$out/compiler.txt"
  x86_64-w64-mingw32-windres lab/graphics-rendering.rc -O coff -o "$out/manifest.o"
  for copy in w76update repeat; do
    "$cxx" -std=c++17 -O2 -Wall -Wextra -Werror -Wpedantic -static -s -municode \
      -DWINVER=0x0601 -D_WIN32_WINNT=0x0601 -DUNICODE -D_UNICODE \
      -Wl,--major-os-version,6,--minor-os-version,1,--subsystem,console:6.1,--no-insert-timestamp,--dynamicbase,--nxcompat \
      src/update-engine/main.cpp "$out/manifest.o" -o "$out/$copy.exe" -ladvapi32 -lshell32 -lole32 -luuid
  done
  cmp "$out/w76update.exe" "$out/repeat.exe"
  x86_64-w64-mingw32-objdump -f -p "$out/w76update.exe" > "$out/pe.txt"
' bash "$out"
sha256sum src/update-engine/* tools/build-update-engine.sh "$out"/{w76update,repeat}.exe "$out/pe.txt" > "$out/SHA256SUMS"
sha256sum --check "$out/SHA256SUMS"
