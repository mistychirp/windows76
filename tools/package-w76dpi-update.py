#!/usr/bin/env python3
"""Build a strict local directory .w76pkg from the reviewed AMD64 M3 pair."""
import argparse
import hashlib
from pathlib import Path
import shutil

PINS = {'notepad++.exe':'e91b387a372572d6ad2b904066471e63dbaee2be880808730346014710f47de9',
        'w76dpi.dll':'9cb26144ea2a48a0491113ffc071884c04641f8d7a14fce69e702597611c1973'}


def main(args):
    inputs = {'notepad++.exe':args.editor, 'w76dpi.dll':args.provider}
    for name,path in inputs.items():
        if path.is_symlink() or hashlib.sha256(path.read_bytes()).hexdigest() != PINS[name]:
            raise ValueError('reviewed component pin mismatch: '+name)
    if args.output.suffix != '.w76pkg':
        raise ValueError('v0.1 directory package must end in .w76pkg')
    args.output.mkdir()
    (args.output/'app').mkdir()
    lines = ['W76PKG 1','component w76dpi','version 0.1.0','arch amd64',
             'baseline win7-sp1-amd64-m2.9','requires dp0 0.0.0']
    for name,path in inputs.items():
        shutil.copyfile(path,args.output/'app'/name)
        lines.append('file '+PINS[name]+' '+str(path.stat().st_size)+' app/'+name)
    manifest = ('\n'.join(lines)+'\n').encode('ascii')
    (args.output/'manifest.txt').write_bytes(manifest)
    print('package_manifest_sha256='+hashlib.sha256(manifest).hexdigest())
    print('Reused reviewed M3 app/provider; runtime update NOT RUN')


if __name__ == '__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('editor',type=Path)
    parser.add_argument('provider',type=Path)
    parser.add_argument('output',type=Path)
    main(parser.parse_args())
