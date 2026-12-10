#!/usr/bin/env bash
# Run with the pinned win64 tools and native GNU Make and Python on PATH.
set -euo pipefail
export LC_ALL=C TZ=UTC
umask 022
if [[ $# -lt 2 || $# -gt 3 || ( $# == 3 && $3 != --dpi-adapter ) ]]; then
    echo "Usage: $0 pinned-notepad-plus-plus-source.tar.gz new-output-directory [--dpi-adapter]" >&2
    exit 2
fi
archive=$(realpath -- "$1")
out=$(realpath -m -- "$2")
target=x86_64-w64-mingw32
printf '%s  %s\n' e465d81140f97bfd34a9659f944ca6625af96f0fb51e454fcc2af3774accb590 "$archive" | sha256sum -c
mkdir -- "$out"
mkdir -- "$out/source"
tar -xzf "$archive" --strip-components=1 -C "$out/source"
if [[ ${3-} == --dpi-adapter ]]; then
    python3 -B "$(dirname "$(realpath -- "$0")")/apply-npp-dpi-adapter.py" "$out/source"
fi
{
    "$target-g++" -v
    "$target-windres" --version
    "$target-ld" --version
    make --version
    python3 --version
} > "$out/tools.txt" 2>&1
cd "$out/source"

# Mirror Windows pre-build generation and the vendor manifest inputs.
python3 - <<'PY'
from pathlib import Path
import re
import xml.etree.ElementTree as ET

versions = (
    ("scintilla/win32/ScintRes.rc", "VERSION_SCINTILLA", "NPP_SCINTILLA_VERSION"),
    ("lexilla/src/LexillaVersion.rc", "VERSION_LEXILLA", "NPP_LEXILLA_VERSION"),
    ("boostregex/boost/version.hpp", "BOOST_LIB_VERSION", "NPP_BOOST_REGEX_VERSION"),
)
lines = ["// NppLibsVersion.h", "// - maintained by NppLibsVersionH-generator.bat"]
for path, source, target in versions:
    pattern = rf'^#define\s+{source}\s+("[0-9._]+")[ \t]*$'
    matches = re.findall(pattern, Path(path).read_text(encoding="utf-8-sig"), re.MULTILINE)
    if len(matches) != 1:
        raise SystemExit(f"Expected one definition of {source} in {path}")
    lines.append(f"#define {target} {matches[0]}")
Path("PowerEditor/src/NppLibsVersion.h").write_bytes(("\r\n".join(lines) + "\r\n").encode("ascii"))

source = Path("PowerEditor/src")
base = source / "notepad++.exe.manifest"
fragment = ET.parse(source / "dpiAware.manifest").getroot()
tree = ET.parse(base)
asm_v3 = "{urn:schemas-microsoft-com:asm.v3}"
application = fragment.find(f"{asm_v3}application")
if tree.getroot().find(f"{asm_v3}application") is not None or application is None or len(fragment) != 1:
    raise SystemExit("Unexpected Notepad++ manifest inputs")
settings = application.findall(f"{asm_v3}windowsSettings")
if len(settings) != 3 or len(application) != len(settings):
    raise SystemExit("Unexpected upstream DPI settings")
# The vendor's mt.exe output groups the three settings into one container.
first, *remaining = settings
for group in remaining:
    first.extend(group)
    application.remove(group)
tree.getroot().append(application)
ET.register_namespace("", "urn:schemas-microsoft-com:asm.v1")
tree.write(base, encoding="utf-8", xml_declaration=True)
PY

unset windir WINDIR NUMBER_OF_PROCESSORS
make -f PowerEditor/gcc/makefile -j "${W76_NPP_JOBS:-6}" VERBOSE=1 \
    CROSS_COMPILE="$target-" CXX="$target-g++" AR="$target-ar" RANLIB="$target-ranlib" \
    WINDRES="$target-windres" PREBUILD_EVENT_CMD=: \
    LDFLAGS='-municode -mwindows -s -Wl,--no-insert-timestamp' \
    > "$out/build.log" 2>&1
