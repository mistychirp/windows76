#!/usr/bin/env python3
"""Stage a private offline DP1 transfer tree without rebuilding applications."""
import argparse
import hashlib
import importlib.util
from pathlib import Path
import shutil


def main(args):
    repo=Path(__file__).resolve().parent.parent
    if hashlib.sha256(args.engine.read_bytes()).hexdigest()!=args.engine_sha256:
        raise ValueError('engine pin mismatch')
    if hashlib.sha256(args.source.read_bytes()).hexdigest()!='e465d81140f97bfd34a9659f944ca6625af96f0fb51e454fcc2af3774accb590':
        raise ValueError('upstream source pin mismatch')
    args.output.mkdir()
    shutil.copyfile(args.engine,args.output/'w76update.exe')
    spec=importlib.util.spec_from_file_location('package',repo/'tools/package-w76dpi-update.py')
    package=importlib.util.module_from_spec(spec)
    spec.loader.exec_module(package)
    package.main(argparse.Namespace(editor=args.editor,provider=args.provider,output=args.output/'w76dpi-0.1.0-amd64.w76pkg'))
    for name in ('dp1-step.cmd','collect-dp1-receipts.ps1','developer-preview-smoke.ps1'):
        (args.output/name).write_bytes((repo/'lab'/name).read_bytes().replace(b'\n',b'\r\n'))
    shutil.copyfile(repo/'docs/developer-preview-1.md',args.output/'README.md')
    source=args.output/'SOURCE'
    source.mkdir()
    shutil.copyfile(args.source,source/'notepad-plus-plus-v8.8.8.tar.gz')
    for name in ('src/update-engine','src/npp-dpi','src/w76dpi','lab/layout-host'):
        shutil.copytree(repo/name,source/name)
    for name in ('flake.nix','flake.lock','tools/build-update-engine.sh','tools/package-w76dpi-update.py',
                 'tools/prepare-dp1-transfer.py','tools/build-npp-source-control.sh','tools/apply-npp-dpi-adapter.py',
                 'tools/build-w76dpi-cross-layout.sh','docs/update-engine.md',
                 'lab/graphics-rendering.rc','lab/graphics-rendering.manifest',
                 'lab/w76dpi-cross-test.c','lab/w76dpi-cross-test.cmd','lab/w76dpi-cross-corpus.h',
                 'lab/w76dpi-cross-aware.manifest','lab/w76dpi-cross-aware.rc',
                 'tools/test-update-baseline.cpp','tools/test-update-engine.py'):
        dest=source/name
        dest.parent.mkdir(parents=True,exist_ok=True)
        shutil.copyfile(repo/name,dest)
    rows=[]
    for p in sorted(args.output.rglob('*')):
        if p.is_file():rows.append(hashlib.sha256(p.read_bytes()).hexdigest()+'  '+p.relative_to(args.output).as_posix())
    manifest=('\n'.join(rows)+'\n').encode('ascii')
    (args.output/'SHA256SUMS').write_bytes(manifest)
    print('transfer_manifest_sha256='+hashlib.sha256(manifest).hexdigest())
    print('Private candidate transfer only; DP1 guest runtime NOT RUN')


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    for name in ('engine','editor','provider','source','output'):p.add_argument(name,type=Path)
    p.add_argument('--engine-sha256',required=True)
    main(p.parse_args())
