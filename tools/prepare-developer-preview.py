#!/usr/bin/env python3
"""Assemble a private DP0 app-local kit from exact retained inputs; no downloads/ISO."""
import argparse
import hashlib
import importlib.util
import json
from pathlib import Path
import shutil

spec = importlib.util.spec_from_file_location('extractor', Path(__file__).with_name('extract-cpython-inventory.py'))
extractor = importlib.util.module_from_spec(spec)
spec.loader.exec_module(extractor)
PINS = {
    'x86': 'e07931aaaef83b02f591c2bfe42d218cfbd1ffdac0bebef7b5faab85c427a6a9',
    'x64': 'c0596bdffefd3f6dbc953fc3e3a4784ac74be0bf1c3a8daf573f07d10ee62cc5',
    'editor': 'e59b949cd3b364261e5fd0802782e6539dc7f810191f64f481af1cabbd94f72e',
    'source': 'e465d81140f97bfd34a9659f944ca6625af96f0fb51e454fcc2af3774accb590',
}


def pinned(path, pin):
    if hashlib.sha256(path.read_bytes()).hexdigest() != pin:
        raise ValueError('input SHA256 mismatch: '+str(path))


def manifest(root):
    result = []
    for path in sorted(root.rglob('*')):
        if path.is_symlink():
            raise ValueError('symlink forbidden')
        if path.is_file() and path.name != 'SHA256SUMS':
            result.append(hashlib.sha256(path.read_bytes()).hexdigest()+'  '+path.relative_to(root).as_posix())
    return '\n'.join(result)+'\n'


def prepare(args):
    for arch in ('x86', 'x64'):
        pinned(args.providers/arch/'w76path.dll', PINS[arch])
        tag = 'win32' if arch == 'x86' else 'amd64'
        pinned(args.downloads/f'python-3.11.9-embed-{tag}.zip', extractor.ARCHIVES[f'python-3.11.9-embed-{tag}.zip'][1])
    pinned(args.editor, PINS['editor'])
    pinned(args.source, PINS['source'])
    # All required input pins pass before any output creation. Refuse overwrite.
    args.output.mkdir(parents=False, exist_ok=False)
    root = args.output
    apps = root/'Apps'
    apps.mkdir()
    for arch, tag in (('x86','win32'),('x64','amd64')):
        dest = apps/('Python-'+arch)
        extractor.extract(args.downloads/f'python-3.11.9-embed-{tag}.zip', dest)
        shutil.copyfile(args.providers/arch/'w76path.dll', dest/'api-ms-win-core-path-l1-1-0.dll')
    editor = apps/'Editor'
    editor.mkdir()
    shutil.copyfile(args.editor, editor/'notepad++.exe')
    (editor/'doLocalConf.xml').write_bytes(b'')
    source = root/'SOURCE'
    source.mkdir()
    shutil.copyfile(args.source, source/'notepad-plus-plus-v8.8.8.tar.gz')
    repo = Path(__file__).resolve().parent.parent
    for name in ('tools/build-npp-source-control.sh','tools/build-pathcch.sh','tools/prepare-developer-preview.py','tools/extract-cpython-inventory.py','flake.nix','flake.lock'):
        dest = source/name
        dest.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(repo/name, dest)
    shutil.copytree(repo/'src/w76path',source/'src/w76path')
    for name in ('developer-preview.ps1','developer-preview-smoke.ps1','developer-preview.txt'):
        dest = root/('README.txt' if name.endswith('.txt') else name)
        dest.write_bytes((repo/'lab'/name).read_bytes().replace(b'\n', b'\r\n'))
    shutil.copyfile(repo/'lab/cpython311-smoke.py',root/'python-smoke.py')
    (root/'DP0.json').write_text(json.dumps(dict(schema=1, name='Windows76 Developer Preview 0 candidate',
        baseline='M2.9 January 2020 SP1 AMD64', scope='private app-local evaluation; no system APIs replaced',
        dpi='not included; opt-in prototype deferred', input_pins=PINS), indent=2)+'\n')
    (root/'SHA256SUMS').write_text(manifest(root), encoding='ascii')
    print('KIT PREPARED; Windows install/smoke/rollback NOT RUN')
    print('manifest_sha256='+hashlib.sha256((root/'SHA256SUMS').read_bytes()).hexdigest())


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('downloads', type=Path)
    parser.add_argument('providers', type=Path, help='accepted parity media containing x86/x64/w76path.dll')
    parser.add_argument('editor', type=Path, help='accepted uninstrumented source-control EXE')
    parser.add_argument('source', type=Path, help='pinned upstream source archive')
    parser.add_argument('output', type=Path, help='new directory, parent must exist')
    prepare(parser.parse_args())
