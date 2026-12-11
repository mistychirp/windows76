#!/usr/bin/env bash
# Private read-only browser media only. No browser/installer/guest execution.
# Run inside the pinned default shell (7z, xorriso, Python available).
set -euo pipefail
export LC_ALL=C TZ=UTC SOURCE_DATE_EPOCH=1767225600
if [[ $# != 2 ]]; then echo "Usage: $0 pinned-firefox128-installer new-output-directory" >&2; exit 2; fi
repo=$(cd -- "$(dirname -- "$0")/.." && pwd)
archive=$(realpath -- "$1")
out=$(realpath -m -- "$2")
test ! -e "$out"
printf '%s  %s\n' 5bf1a62e5626984a9042e1204bac2e57ac4f0c2fe494a41b4364cb7afecbb62e "$archive" | sha256sum -c
printf '%s  %s\n' 371c03df8cfbe5bebfc1748c47273f49053b6795fe67361907898f0a12c60979 "$repo/lab/m53-browser-workload.html" | sha256sum -c
mkdir -- "$out"
7z l -slt "$archive" > "$out/input-list.txt"
# Inspect all archived paths before extraction. Never run tools from extracted dirs.
python3 -I - "$out/input-list.txt" <<'PY'
from pathlib import Path, PurePosixPath
import sys
text=Path(sys.argv[1]).read_text()
entries=text.split('----------\n',1)[1]
count=0
for line in entries.splitlines():
    if not line.startswith('Path = '): continue
    name=line[7:].replace('\\','/')
    assert name and not name.startswith('/') and ':' not in name, name
    assert all(c not in ('','..','.') for c in name.split('/')), name
    assert not PurePosixPath(name).is_absolute(), name
    count+=1
assert count>0
assert 'Symbolic Link = ' not in entries and 'Hard Link = ' not in entries
print('PASS: input archive path inventory',count)
PY
mkdir "$out/extracted"
7z x -y "-o$out/extracted" "$archive" > "$out/extract.txt"
python3 -I - "$out/extracted" <<'PY'
from pathlib import Path
import stat,sys
for p in Path(sys.argv[1]).rglob('*'):
    mode=p.lstat().st_mode
    assert stat.S_ISREG(mode) or stat.S_ISDIR(mode), str(p)
    if stat.S_ISREG(mode): assert p.stat().st_nlink==1, str(p)
PY
printf '%s  %s\n' \
  43053ab5e6c21320412364cf88e67534bd3460b394f9f038e1d95f52e84a9b8b "$out/extracted/core/firefox.exe" \
  3720d5223b63a2f9763dc37e53eb6b7a35a21b825d0bcaf07311f69b8fa5f3cb "$out/extracted/core/xul.dll" | sha256sum -c
mkdir -p "$out/media/M53"
cp -R "$out/extracted/core" "$out/media/M53/firefox"
cp "$repo/lab/m53-browser-workload.html" "$out/media/M53/"
sed 's/$/\r/' "$repo/lab/m53-unlayered.cmd" > "$out/media/M53/run-unlayered.cmd"
cp "$repo/docs/m53-browser-handoff.md" "$out/media/README.md"
python3 -I - "$out/media" <<'PY'
import hashlib,sys
from pathlib import Path
root=Path(sys.argv[1])
rows=[]
for p in sorted(root.rglob('*')):
    if p.is_file(): rows.append(hashlib.sha256(p.read_bytes()).hexdigest()+'  '+p.relative_to(root).as_posix())
(root/'SHA256SUMS').write_text('\n'.join(rows)+'\n',encoding='ascii')
print('PASS: staged',len(rows),'files')
PY
find "$out/media" -exec touch -h -d "@$SOURCE_DATE_EPOCH" {} +
for name in browser repeat; do
  xorriso -as mkisofs -J -r -V W76M53_BROWSER -o "$out/$name.iso" "$out/media" > "$out/$name-build.txt" 2>&1
done
cmp "$out/browser.iso" "$out/repeat.iso"
mkdir "$out/readback"
xorriso -osirrox on -indev "$out/browser.iso" -extract / "$out/readback" > "$out/readback.txt" 2>&1
diff -qr "$out/media" "$out/readback"
(cd "$out/readback"; sha256sum --check SHA256SUMS) > "$out/readback-verify.txt"
sha256sum "$out/browser.iso" "$out/repeat.iso" "$out/media/SHA256SUMS" > "$out/SHA256SUMS"
chmod 0444 "$out/browser.iso" "$out/repeat.iso"
cat "$out/SHA256SUMS"
echo 'PASS: repeat ISO/readback; guest browser execution NOT RUN'
