#!/usr/bin/env bash
# Run in the pinned win64 development shell.
set -euo pipefail
export LC_ALL=C TZ=UTC SOURCE_DATE_EPOCH=1767225600
cd "$(dirname "$0")/.."
out=${1:?provide a fresh output directory}
test ! -e "$out"
mkdir -p "$out"/{media,repeat}

cc=x86_64-w64-mingw32-gcc
link_path=()
if [[ -n ${W76_MCFGTHREAD_LIBDIR:-} ]]; then
    link_path+=("-L$W76_MCFGTHREAD_LIBDIR")
fi
test "$("$cc" -dumpmachine)" = x86_64-w64-mingw32
"$cc" --version >"$out/compiler.txt"
for dir in media repeat; do
    "$cc" -std=c17 -O2 -Wall -Wextra -Werror -municode -static -s -D_WIN32_WINNT=0x0601 \
        -Wl,--major-os-version,6,--minor-os-version,1,--subsystem,console:6.1,--no-insert-timestamp \
        lab/signature-module-observer.c -o "$out/$dir/signature-module-observer.exe" "${link_path[@]}" -lpsapi
    cp tools/run-t460p-signature-native.ps1 "$out/$dir/"
    (
        cd "$out/$dir"
        sha256sum signature-module-observer.exe run-t460p-signature-native.ps1 >SHA256SUMS
        sha256sum --check SHA256SUMS
    )
done
cmp "$out/media/SHA256SUMS" "$out/repeat/SHA256SUMS"
cmp "$out/media/signature-module-observer.exe" "$out/repeat/signature-module-observer.exe"
x86_64-w64-mingw32-objdump -fp "$out/media/signature-module-observer.exe" >"$out/observer-pe.txt"
