#!/usr/bin/env bash
# Private installer/diagnostic media; never execute installer or guest.
set -euo pipefail
export LC_ALL=C TZ=UTC SOURCE_DATE_EPOCH=1767225600
if [[ $# != 3 ]]; then echo "Usage: $0 reviewed-CI-installer reviewed-payload-inventory new-output" >&2; exit 2; fi
repo=$(cd -- "$(dirname -- "$0")/.." && pwd)
installer=$(realpath -- "$1")
inventory=$(realpath -- "$2")
out=$(realpath -m -- "$3")
test ! -e "$out"
printf '%s  %s\n' 500b26634c9fbfb022511b275d5fcbc5c462ac50bfd19e94ae733fceeace3faf "$installer" | sha256sum -c
python3 -I - "$inventory" <<'PY'
import json,sys
from pathlib import Path
rows=json.loads(Path(sys.argv[1]).read_text());assert len(rows)==65
files={r['path']:r['sha256'] for r in rows};assert len(files)==65
assert files['Core64/KexDll.dll']=='57c11bfcfa3649a7f174d4765eb39394a3c4da3ea8641f5e0416b0cd11137364'
assert files['Core32/KexDll.dll']=='2ec9b3b234468a3b8dd247b4f4eb7d3017b9cfd85ead29538bb9655e2432726b'
PY
mkdir "$out"
mkdir -p "$out/media/SOURCE/tools" "$out/media/SOURCE/lab"
cp "$installer" "$out/media/KexSetup-Release-CI-1.2.3.2383.exe"
cp "$inventory" "$out/media/payload-inventory.json"
cp "$repo/docs/m53-first-vxkex-experiment.md" "$out/media/README.md"
for name in m53-backend-receipts.ps1 m53-browser-step.cmd developer-preview-smoke.ps1 collect-dp1-receipts.ps1; do
    sed 's/$/\r/' "$repo/lab/$name" > "$out/media/$name"
    cp "$repo/lab/$name" "$out/media/SOURCE/lab/"
done
cp "$repo/tools/m53-thinkpad-vm.py" "$repo/tools/test-m53-thinkpad-vm.py" "$repo/tools/make-m53-backend-iso.sh" "$out/media/SOURCE/tools/"
python3 -I - "$out/media" <<'PY'
import hashlib,sys
from pathlib import Path
root=Path(sys.argv[1]);rows=[]
for p in sorted(root.rglob('*')):
    assert not p.is_symlink()
    if p.is_file():rows.append(hashlib.sha256(p.read_bytes()).hexdigest()+'  '+p.relative_to(root).as_posix())
(root/'SHA256SUMS').write_text('\n'.join(rows)+'\n',encoding='ascii')
print('PASS:',len(rows),'staged files')
PY
find "$out/media" -exec touch -h -d "@$SOURCE_DATE_EPOCH" {} +
for name in backend repeat; do
  xorriso -as mkisofs -J -r -V W76M53_BACKEND -o "$out/$name.iso" "$out/media" > "$out/$name-build.txt" 2>&1
done
cmp "$out/backend.iso" "$out/repeat.iso"
mkdir "$out/readback"
xorriso -osirrox on -indev "$out/backend.iso" -extract / "$out/readback" > "$out/readback.txt" 2>&1
diff -qr "$out/media" "$out/readback"
(cd "$out/readback"; sha256sum --check SHA256SUMS) > "$out/readback-verify.txt"
sha256sum "$out/backend.iso" "$out/repeat.iso" "$out/media/SHA256SUMS" > "$out/SHA256SUMS"
chmod 0444 "$out/backend.iso" "$out/repeat.iso"
cat "$out/SHA256SUMS"
echo 'PASS private media only; servicing/VM/helper runtime NOT RUN, explicit approval still required'
