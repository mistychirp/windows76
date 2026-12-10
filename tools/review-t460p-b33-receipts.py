#!/usr/bin/env python3
"""Review the pinned B.3.2 controls archive without extracting or running its contents."""
import argparse
from collections import Counter
import csv
import gzip
import hashlib
import io
import json
from pathlib import Path, PurePosixPath
import re
import tarfile

ARCHIVE = '740d94cd0633239366fe53a74763387ba566d11bec30c7add1fb091d28e89e0e'
PRIOR = '348d4f2b99c739aab1e577a5207f829e98ded9ed47b5a8f23bbae721beea36df'
RUN = 'run-20261210T205429Z-0f5d33a1d70b4022b4b130da34cb160b'
RUNNER = '547b2effb0d8ba903b48a951709bb61d3340a5893d39acd9f9d314f7e8d39093'
OBSERVER = 'f6099ca5d75c888b1849e81c4519ba5147f31d1b652e1b2a96ed8e03e3769eae'
TOOL = '2ac86024b1fe60edc32f43ac6c21fc94999a023f8a1076e43c0806ac55ec7e1e'
PAYLOAD = '17233c60c348728e0751c6e6e0277bfacf1aef31753d551b64d9be3366527c1d'
TAMPER = 'b8a0051eb146f80996ee1cd681895e43b86873ad2ef1a10ffcb8772e6074919f'
CATALOG = 'd3c09f211be28ab51bb1339a8a0158f4054089e004521a8678aee8c8261c3beb'
SYS32 = 'C:\\Windows\\System32\\'


def require(valid, label):
    if not valid:
        raise ValueError(label)


def digest(data):
    return hashlib.sha256(data).hexdigest()


def read_bundle(path, pin, size, count):
    data = path.read_bytes()
    require(len(data) == size and digest(data) == pin, f'archive size or SHA-256: {path}')
    records = {}
    with tarfile.open(fileobj=io.BytesIO(gzip.decompress(data)), mode='r:') as archive:
        for member in archive:
            require(member.isfile() and member.name not in records and
                    re.fullmatch(r'W76-B3-1/run-[0-9TZ]+-[0-9a-f]{32}(?:/[A-Za-z0-9][A-Za-z0-9_.-]*)+',
                                 member.name), f'archive member: {member.name}')
            records[member.name] = archive.extractfile(member).read()
    require(len(records) == count, 'archive entry count')
    return records


def lines(data):
    return data.decode('utf-8-sig').splitlines()


def tsv(data):
    return list(csv.DictReader(lines(data), delimiter='\t'))


def review(args):
    archive = read_bundle(args.archive, ARCHIVE, 33581, 91)
    prior = read_bundle(args.prior, PRIOR, 14677, 17)
    require(lines(args.archive.with_name('SHA256SUMS').read_bytes()) ==
            [f'{ARCHIVE}  {args.archive.name}'], 'host archive checksum receipt')
    inventory = args.archive.with_name('inventory.tsv').read_bytes()
    require(tsv(inventory) == [{'path': name, 'bytes': str(len(data)), 'sha256': digest(data)}
                               for name, data in sorted(archive.items())], 'host file inventory')
    source = dict(line.split('=', 1) for line in lines(args.archive.with_name('source.txt').read_bytes()))
    require(Path(source['image']).name == 'win7-t460p-signature-b3.qcow2' and
            source['nbd'] == '/dev/nbd0' and source['partition'] == '/dev/nbd0p2' and
            source['ntfs_uuid'] == '38CC71FCCC71B4AA' and
            {'ro', 'nodev', 'nosuid', 'noexec'} <= set(source['mount_options'].split(',')),
            'cold extraction source')
    prefix = f'W76-B3-1/{RUN}/'
    require({k: v for k, v in archive.items() if not k.startswith(prefix)} == prior, 'prior B.3.1 files')
    latest = {k.removeprefix(prefix): v for k, v in archive.items() if k.startswith(prefix)}
    require(len(latest) == 74 and all(k == 'bootstrap.txt' or k.startswith('controls/') for k in latest),
            'controls-only receipt tree')

    def read(name):
        return lines(latest['controls/' + name])

    guest = 'C:\\W76-B3-1\\' + RUN
    tool_path = guest + r'\standalone\signtool.exe'
    note = 'B3.2 child, M2.9 STAGING parent, QEMU KVM, NIC absent'
    bootstrap = dict(line.split('=', 1) for line in lines(latest['bootstrap.txt']))
    environment = dict(line.split('=', 1) for line in read('environment.txt'))
    shared = dict(powershell='2.0', clr='2.0.50727.8669', execution_policy='RemoteSigned',
                  observer_sha256=OBSERVER)
    for record, expected in (
        (bootstrap, dict(shared, os='6.1.7601.65536', pointer_bytes='8', payload='D:\\.',
                         tools='E:\\', runner_sha256=RUNNER, signtool_sha256=TOOL,
                         payload_manifest_sha256=PAYLOAD, environment_note=note, runner_exit='0')),
        (environment, dict(shared, os='Microsoft Windows 7 Ultimate  version=6.1.7601 architecture=64-bit',
                           process_pointer_bytes='8', child_and_network=note, tool=tool_path,
                           tool_sha256=TOOL, tool_product_version='10.0.19041.1', manifest_sha256=PAYLOAD)),
    ):
        for key, value in expected.items():
            require(record.get(key) == value, f'environment field: {key}')

    manifest = latest['controls/SHA256SUMS']
    require(digest(manifest) == PAYLOAD and manifest == (args.payload / 'SHA256SUMS').read_bytes(),
            'payload manifest pin and equality')
    operations = latest['controls/operations.tsv']
    require(operations == (args.payload / 'operations.tsv').read_bytes(), 'payload plan equality')
    rows = tsv(operations)
    require(len({row['id'] for row in rows}) == 24 and
            Counter(row['kind'] for row in rows) == {'wrapper': 4, 'catalog': 6, 'inf': 6, 'sys': 8},
            '24-operation plan')
    for line in lines(manifest):
        pin, name = line.split('  ', 1)
        path = PurePosixPath(name.replace('\\', '/'))
        require(re.fullmatch('[0-9a-f]{64}', pin) and not path.is_absolute() and
                '..' not in path.parts and digest((args.payload / path).read_bytes()) == pin,
                f'payload file: {name}')
    inf = (args.payload / 'payload/usb-xhci/iusb3xhc.inf').read_bytes()
    require(b'[' in inf and digest(inf.replace(b'[', b'!', 1)) == TAMPER and
            read('tampered-sha256.txt') == [TAMPER], 'tampered INF receipt')

    runner = Path(__file__).with_name('run-t460p-signature-native.ps1').read_bytes()
    require(digest(runner) == RUNNER, 'tested runner file pin')
    providers = dict(re.findall(rb"'([a-z0-9]+\.dll)' = '([0-9a-f]{64})'", runner))
    providers = {name.decode(): pin.decode() for name, pin in providers.items()}
    catalog = (args.staging / 'results/stock-x64.json').read_bytes()
    require(digest(catalog) == CATALOG, 'accepted M2.9 STAGING catalog pin')
    stock = {row['module'].lower(): row['sha256'] for row in json.loads(catalog)['modules']}
    require(len(providers) == 7 and all(stock.get(name) == pin for name, pin in providers.items()),
            'provider pins versus accepted M2.9 catalog')

    evidence = args.staging / 'stock/evidence/Windows76-Updated'
    packages = (evidence / 'after-packages.txt').read_bytes()
    qfe = (evidence / 'after-qfe.txt').read_bytes()
    require(digest(packages) == '51ded2a2bfe002ad84025ca9f47a039520a77fa87e73293efe2c35c8e6e1c3e6' and
            digest(qfe) == 'ec4f9a86082120579643a03f541cfbd9a1237900e21305c1b0479cb449a7684d',
            'retained M2.9 STAGING CBS and QFE evidence')
    installed = {line.split('|')[0].strip().lower() for line in lines(packages)
                 if '| Installed |' in line}
    cbs = dict(line.lower().split('\t') for line in read('cbs-packages.tsv'))
    require(len(installed) == 22 and len(cbs) == 1280 and
            all(cbs.get(package) == '112' for package in installed), 'CBS installed identities')
    require(read('updates.txt') == sorted(re.findall('KB[0-9]+', qfe.decode('utf-16'))),
            'exact QFE list')
    trust_headers = [line for line in read('trust-context.txt') if not re.fullmatch('[A-F0-9]{40}', line)]
    require(trust_headers == [f'{location} {name} certificate thumbprints'
                              for location in ('LocalMachine', 'CurrentUser')
                              for name in ('Root', 'CA', 'Disallowed')], 'trust store inventory')

    xhci = r'D:\payload\usb-xhci\iusb3xhc'
    cat = xhci + '.cat'
    wrong = r'D:\payload\usb-hub\iusb3hub.cat'
    tampered = guest + r'\controls\tampered\iusb3xhc.inf'
    pa, kp = ['verify', '/pa', '/v'], ['verify', '/kp', '/v']
    controls = {
        'stock-embedded-trust': (pa + [SYS32 + 'ci.dll'], 0),
        'unsigned-trust': (pa + [guest + r'\signature-module-observer.exe'], 1),
        'known-catalog': (kp + [cat], 0),
        'known-inf-member': (kp + ['/c', cat, xhci + '.inf'], 0),
        'known-sys-member': (kp + ['/c', cat, xhci + '.sys'], 0),
        'wrong-catalog': (kp + ['/c', wrong, xhci + '.inf'], 1),
        'tampered-member': (kp + ['/c', cat, tampered], 1),
    }
    require(read('controls.tsv') == ['id\tstatus\texit\texpected'] +
            [f'{name}\tPASS\t{code}\t{code}' for name, (_, code) in controls.items()],
            'control exit table')
    seen = {}
    for name, (argv, code) in {'verify-help': (['verify', '/?'], 0), **controls}.items():
        def receipt(suffix):
            return read(f'{name}.{suffix}')

        require(receipt('arguments.txt') == argv and receipt('exit.txt') == [str(code)] and
                receipt('provenance.txt') ==
                [f'child_exit={code}', f'outer_exit={code}', 'provenance_complete=True'] and
                receipt('provenance-rejections.tsv') == ['module\texpected_sha256\tactual_sha256\treason'],
                f'{name}: arguments and process receipts')
        modules = receipt('modules.tsv')
        require(modules[0] == 'image\t' + tool_path and modules[-1] == f'child_exit\t{code}' and
                all(row.lower().startswith('load\t' + SYS32.lower()) for row in modules[1:-1]),
                f'{name}: module event scope')
        hashes = tsv(latest[f'controls/{name}.module-hashes.tsv'])
        require([row['module_path'] for row in hashes] == [line.split('\t', 1)[1] for line in modules[:-1]]
                and hashes[0]['sha256'] == TOOL, f'{name}: event/hash correspondence and SignTool image')
        loaded = {}
        for row in hashes[1:]:
            dll = row['module_path'][len(SYS32):].lower()
            pin = row['sha256']
            require(re.fullmatch(r'[a-z0-9_.-]+\.dll', dll) and dll != 'appxsip.dll' and
                    re.fullmatch('[0-9a-f]{64}', pin) and pin == seen.get(dll, pin) and
                    (dll not in stock or stock[dll] == pin), f'{name}: module digest for {dll}')
            seen[dll] = loaded[dll] = pin
        require(name == 'verify-help' or {'wintrust.dll', 'crypt32.dll'} <= loaded.keys(),
                f'{name}: required OS providers')
        stdout, stderr = receipt('stdout.txt'), receipt('stderr.txt')
        if name == 'verify-help':
            require(any(re.match(r'/kp\s+Perform the verification', line) for line in stdout + stderr),
                    '/kp help')
            continue
        require([line for line in stdout if line.startswith('Number of ')] ==
                [f'Number of files successfully Verified: {1 - code}',
                 'Number of warnings: 0', f'Number of errors: {code}'], f'{name}: totals')
        success = [line for line in stdout if line.startswith('Successfully verified:')]
        if code == 0:
            require(success == ['Successfully verified: ' + argv[-1]] and not stderr,
                    f'{name}: successful verification')
        else:
            rejected = ['SignTool Error: No signature found.'] if name == 'unsigned-trust' else [
                'SignTool Error: File not found in the specified catalog.',
                'SignTool Error: File not valid: ' + argv[-1]]
            require(not success and [line for line in stderr if line] == rejected,
                    f'{name}: expected rejection')
        if name in ('known-inf-member', 'known-sys-member'):
            require('File is signed in catalog: ' + cat in stdout, f'{name}: actual catalog')
        print(f'PASS {name}: exit {code}, {len(hashes) - 1} DLL load receipts')

    observed = sorted(seen.keys() & providers.keys())
    require(len(seen) == 40 and observed ==
            ['crypt32.dll', 'cryptnet.dll', 'imagehlp.dll', 'mssign32.dll', 'wintrust.dll'],
            'module union and observed providers')
    require(read('summary.txt') == ['status=PASS_CONTROL_EXITS_PENDING_SEMANTIC_REVIEW'],
            'controls-only summary')
    print(f'PASS archive 91/91, controls 7/7, provenance 8/8, CBS {len(installed)}/22, QFE 9/9')
    print(f'PASS {len(seen)} distinct System32 DLLs, {len(seen.keys() & stock.keys())} in accepted catalog')
    print('Observed pinned providers:', ', '.join(observed))
    print('Primary: NOT RUN')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    for argument in ('archive', 'prior', 'payload', 'staging'):
        parser.add_argument(argument, type=Path)
    try:
        review(parser.parse_args())
    except (ValueError, KeyError, OSError, tarfile.TarError) as error:
        parser.exit(1, f'FAIL receipt review: {error}\n')
