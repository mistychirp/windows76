#!/usr/bin/env python3
"""Read pinned native signature receipts as data; never extract or execute them."""
import argparse
import csv
import gzip
import hashlib
import io
import json
from pathlib import Path
import re
import tarfile

PIN = '2a60b15da81edd5096343602764fb06e6e0a15545b6bec0c010f910d44cb7557'
PRIOR = '740d94cd0633239366fe53a74763387ba566d11bec30c7add1fb091d28e89e0e'
RUN = 'W76-B3-1/run-20261210T215505Z-74c93386edc54266b85dc95d93a87e31/'
OLD = 'W76-B3-1/run-20261210T205429Z-0f5d33a1d70b4022b4b130da34cb160b/controls/'
TOOL = '2ac86024b1fe60edc32f43ac6c21fc94999a023f8a1076e43c0806ac55ec7e1e'


def check(value, label):
    if not value:
        raise ValueError(label)


def lines(data):
    return data.decode('utf-8-sig').splitlines()


def table(data):
    return list(csv.DictReader(lines(data), delimiter='\t'))


def verify(path):
    data = path.read_bytes()
    check(hashlib.sha256(data).hexdigest() == PIN, 'archive SHA256')
    files = {}
    with tarfile.open(fileobj=io.BytesIO(data), mode='r:gz') as archive:
        for entry in archive:
            check(entry.isfile() and entry.name not in files and entry.size <= 16*1024**2
                  and re.fullmatch(r'W76-B3-1/run-[0-9TZ]+-[a-f0-9]{32}(?:/[A-Za-z0-9_.-]+)+', entry.name)
                  and '..' not in entry.name.split('/'), 'unsafe/duplicate archive entry')
            files[entry.name] = archive.extractfile(entry).read()
    check(len(files) == 358, '358 entries')
    earlier = {name: value for name, value in files.items() if not name.startswith(RUN)}
    compressed = io.BytesIO()
    with gzip.GzipFile(fileobj=compressed, mode='wb', filename='', mtime=0) as stream:
        with tarfile.open(fileobj=stream, mode='w') as archive:
            for name, value in sorted(earlier.items()):
                entry = tarfile.TarInfo(name)
                entry.size, entry.mode = len(value), 0o600
                archive.addfile(entry, io.BytesIO(value))
    check(len(earlier) == 91 and hashlib.sha256(compressed.getvalue()).hexdigest() == PRIOR,
          'prior 91 receipts reproduce accepted archive')
    def receipt(name):
        return files[RUN + 'primary/' + name]
    def text(name):
        return lines(receipt(name))
    check(receipt('controls.tsv') == files[OLD+'controls.tsv'], '7 repeated controls')
    check(all(r['status'] == 'PASS' and r['exit'] == r['expected'] for r in table(receipt('controls.tsv'))), 'control exits')
    check(receipt('operations.tsv') == files[OLD+'operations.tsv'], 'operation plan unchanged')
    check(receipt('SHA256SUMS') == files[OLD+'SHA256SUMS'], 'payload manifest unchanged')
    check(receipt('cbs-packages.tsv') == files[OLD+'cbs-packages.tsv'] and receipt('updates.txt') == files[OLD+'updates.txt'], 'CBS/QFE unchanged')
    rows = table(receipt('operations.tsv'))
    results = table(receipt('results.tsv'))
    check(len(rows) == len(results) == 24, '24 operations')
    runpath = 'C:\\' + RUN.rstrip('/').replace('/', '\\')
    target = lambda p: 'D:\\' + p.replace('/', '\\')
    expected = {}
    for row, result in zip(rows, results):
        key, kind = row['id'], row['kind']
        code = 1 if kind == 'wrapper' else 0
        argv = ['verify', '/pa' if kind == 'wrapper' else '/kp', '/v']
        if row['catalog'] != '-':
            argv += ['/c', target(row['catalog'])]
        argv += [target(row['target'])]
        check(result == dict(id=key, kind=kind, status='FAIL' if code else 'PASS', exit=str(code)), 'result '+key)
        expected[key] = (argv, code)
    xhci = r'D:\payload\usb-xhci\iusb3xhc'
    controlargs = {
        'stock-embedded-trust': (['verify','/pa','/v',r'C:\Windows\System32\ci.dll'],0),
        'unsigned-trust': (['verify','/pa','/v',runpath+r'\signature-module-observer.exe'],1),
        'known-catalog': (['verify','/kp','/v',xhci+'.cat'],0),
        'known-inf-member': (['verify','/kp','/v','/c',xhci+'.cat',xhci+'.inf'],0),
        'known-sys-member': (['verify','/kp','/v','/c',xhci+'.cat',xhci+'.sys'],0),
        'wrong-catalog': (['verify','/kp','/v','/c',r'D:\payload\usb-hub\iusb3hub.cat',xhci+'.inf'],1),
        'tampered-member': (['verify','/kp','/v','/c',xhci+'.cat',runpath+r'\primary\tampered\iusb3xhc.inf'],1),
    }
    expected.update(controlargs)
    expected['verify-help'] = (['verify','/?'],0)
    oldmodules = {}
    for name, value in files.items():
        if name.startswith(OLD) and name.endswith('.module-hashes.tsv'):
            for row in table(value):
                if row['module_path'].lower().startswith('c:\\windows\\system32\\'):
                    oldmodules[row['module_path'].lower()] = row['sha256']
    seen = {}
    for key, (argv, code) in expected.items():
        check(text(key+'.arguments.txt') == argv, 'argv '+key)
        check(text(key+'.exit.txt') == [str(code)], 'child exit '+key)
        check(text(key+'.provenance.txt') == [f'child_exit={code}',f'outer_exit={code}','provenance_complete=True'], 'provenance '+key)
        check(len(text(key+'.provenance-rejections.tsv')) == 1, 'rejections '+key)
        hashes = table(receipt(key+'.module-hashes.tsv'))
        events = text(key+'.modules.tsv')
        check(events[0] == 'image\t'+runpath+r'\standalone\signtool.exe' and events[-1] == f'child_exit\t{code}', 'events '+key)
        check([x['module_path'] for x in hashes] == [x.split('\t',1)[1] for x in events[:-1]], 'event/hash correspondence '+key)
        check(hashes[0]['sha256'] == TOOL, 'SignTool pin '+key)
        for row in hashes[1:]:
            name = row['module_path'].lower()
            check(name in oldmodules and oldmodules[name] == row['sha256'], 'System32 DLL pin '+key)
            seen[name] = row['sha256']
        if key == 'verify-help':
            check(any('/kp' in line for line in text(key+'.stderr.txt')+text(key+'.stdout.txt')), 'help /kp')
            continue
        stdout, stderr = text(key+'.stdout.txt'), text(key+'.stderr.txt')
        check([x for x in stdout if x.startswith('Number of ')] == [f'Number of files successfully Verified: {1-code}', 'Number of warnings: 0', f'Number of errors: {code}'], 'totals '+key)
        if code == 0:
            check('Successfully verified: '+argv[-1] in stdout and not any(stderr), 'success '+key)
            if '/c' in argv:
                check('File is signed in catalog: '+argv[argv.index('/c')+1] in stdout, 'catalog binding '+key)
        elif key.isdigit():
            check(any('SignTool Error:' in x for x in stderr), 'wrapper failure '+key)
        else:
            required = 'No signature found' if key == 'unsigned-trust' else 'File not found in the specified catalog'
            check(any(required in x for x in stderr), 'negative control semantic '+key)
    check(len(seen) == len(oldmodules) == 40, '40 unchanged System32 modules')
    check(text('summary.txt') == ['status=FAIL_OR_BLOCKED','passed=20','required=24'], 'preserve aggregate failure')
    bootstrap = dict(line.split('=',1) for line in lines(files[RUN+'bootstrap.txt']) if '=' in line)
    check(bootstrap.get('runner_exit') == '1', 'bootstrap preserves primary failure')
    return dict(archive_entries=358, prior_unchanged=91, controls_pass=7, primary_pass=20, primary_required=24,
                driver_pass=20, driver_required=20, wrapper_pass=0, wrapper_required=4,
                provenance_pass=len(expected), unchanged_system32_dlls=len(seen), aggregate='FAIL_OR_BLOCKED',
                scope='Native trust receipts only; no driver loading/physical compatibility conclusion')


if __name__ == '__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('archive', type=Path)
    args = cli.parse_args()
    print(json.dumps(verify(args.archive), indent=2))
