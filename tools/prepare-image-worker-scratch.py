#!/usr/bin/env -S python3 -I
"""Prepare private real-input M6.2-B data media; never execute Windows servicing."""
import argparse
import importlib.util
from pathlib import Path
import shutil
import sys

sys.dont_write_bytecode = True
ROOT = Path(__file__).resolve().parent.parent
spec = importlib.util.spec_from_file_location('worker_request', ROOT / 'tools/image-worker-request.py')
r = importlib.util.module_from_spec(spec)
spec.loader.exec_module(r)
b = r.b
ENVIRONMENT = '5af01345503dd149bbc5e91eeb65178b495b7279461bb9c50ecf1ae909da472a'


def copy_checked(source, destination, expected):
    b.file_hash(source, expected)
    with source.open('rb') as src, destination.open('xb') as dst:
        shutil.copyfileobj(src, dst, 1024 * 1024)
    b.file_hash(destination, expected)
    b.file_hash(source, expected)


def prepare(lock_path, map_path, environment, output):
    lock = r.load_lock(str(lock_path))
    policy = r.policy()
    paths = b.path_map(b.read_text(map_path), policy)
    identities, tools = b.tools(policy)
    b.file_hash(environment, {'sha256': ENVIRONMENT, 'bytes': 105214})
    b.require(not output.exists() and output.parent.is_dir(), 'fresh private output required')
    for source in paths.values():
        b.require(output != source and source not in output.parents and output not in source.parents,
                  'output overlaps mapped input')
    b.regular(ROOT / 'tools/run-image-worker.ps1')
    iso = paths['source-iso']
    # The accepted input lock, not the current HEAD, is the authority for inputs.
    source_pin = {k: lock['inputs']['source-iso'][k] for k in ('bytes', 'sha256')}
    b.file_hash(iso, source_pin)
    request = r.request_for(lock, ENVIRONMENT)
    b.require(b.sha(b.canonical(request)) == 'de1f6e7388d2e5db1aa0e0accdebc1f602a4472ddf6716eb87480749fded79ef',
              'fixed reviewed request drift')
    output.mkdir(mode=0o700)
    media = output / 'media'
    media.mkdir(mode=0o700)
    (media / 'inputs').mkdir()
    (media / 'authenticity').mkdir()
    for name, obj in [('request.json', request), ('operations.json', r.operations(request)),
                      ('response-template.json', r.template(request))]:
        b.write_json(media / name, obj)
    copy_checked(environment, media / 'environment.json', {'sha256': ENVIRONMENT, 'bytes': 105214})
    for name in ['auth-json', 'auth-log', 'auth-top']:
        pin = {k: lock['inputs'][name][k] for k in ('bytes', 'sha256')}
        copy_checked(paths[name], media / 'authenticity' / (name + ('.json' if name == 'auth-json' else '.txt')), pin)
    for pkg in request['packages']:
        name = 'msu-' + pkg['kb'].lower()
        pin = {k: lock['inputs'][name][k] for k in ('bytes', 'sha256')}
        copy_checked(paths[name], media / 'inputs' / (pkg['kb'] + '.msu'), pin)
    wim = media / 'inputs/install.wim'
    with wim.open('xb') as target:
        errors = b.read_process([tools['7z'], 'x', '-so', iso, 'sources/install.wim'], target.write, request['source']['bytes'])
    (output / 'source-extraction.stderr').write_bytes(errors)
    b.file_hash(wim, {k: request['source'][k] for k in ('bytes', 'sha256')})
    copy_checked(ROOT / 'tools/run-image-worker.ps1', media / 'run-image-worker.ps1',
                 b.file_hash(ROOT / 'tools/run-image-worker.ps1'))
    copy_checked(ROOT / 'tools/collect-image-worker.ps1', media / 'collect-image-worker.ps1',
                 b.file_hash(ROOT / 'tools/collect-image-worker.ps1'))
    copy_checked(ROOT / 'tools/test-image-worker-mount-inventory.ps1', media / 'test-image-worker-mount-inventory.ps1',
                 b.file_hash(ROOT / 'tools/test-image-worker-mount-inventory.ps1'))
    files = [{'path': p.relative_to(media).as_posix(), **b.file_hash(p)}
             for p in sorted(media.rglob('*')) if p.is_file()]
    b.write_json(media / 'input-manifest.json', {'schema': 'w76-scratch-inputs/1', 'files': files})
    # Nonbootable ISO9660/Rock Ridge/Joliet data disc, not an installation ISO.
    disc = output / 'scratch-inputs.iso'
    out, err = b.capture([tools['xorriso'], '-as', 'mkisofs', '-iso-level', '3', '-J', '-R',
                          '-V', 'W76SCRATCH', '-o', disc, media], 4 * 1024 * 1024)
    (output / 'media-build.stdout').write_bytes(out)
    (output / 'media-build.stderr').write_bytes(err)
    # Stream every staged file back out of the completed disc; no host mount.
    for row in [*files, {'path': 'input-manifest.json', **b.file_hash(media / 'input-manifest.json')}]:
        import hashlib
        digest = hashlib.sha256()
        size = [0]
        def consume(data):
            digest.update(data)
            size[0] += len(data)
        b.read_process([tools['7z'], 'x', '-so', disc, row['path']], consume, row['bytes'])
        b.require(size[0] == row['bytes'] and digest.hexdigest() == row['sha256'], 'disc readback mismatch: ' + row['path'])
    b.file_hash(iso, source_pin)
    b.write_json(output / 'preparation.json', {
        'schema': 'w76-scratch-preparation/1', 'status': 'PASS', 'guest_servicing': 'NOT RUN',
        'input_lock_sha256': r.ACCEPTED_LOCK, 'environment_sha256': ENVIRONMENT,
        'manifest': b.file_hash(media / 'input-manifest.json'), 'disc': b.file_hash(disc),
        'readback': 'PASS', 'file_count': len(files) + 1, 'source_before_after': source_pin,
        'tools': identities, 'execution_authorized': False})
    print('PASS private data media and full readback; guest servicing NOT RUN')


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--input-lock', required=True)
    p.add_argument('--path-map', required=True)
    p.add_argument('--environment', required=True)
    p.add_argument('--output', required=True)
    args = p.parse_args()
    try:
        b.require(sys.flags.isolated, 'isolated Python required')
        prepare(*(b.argument_path(getattr(args, key)) for key in ['input_lock', 'path_map', 'environment', 'output']))
        return 0
    except (ValueError, OSError, KeyError, TypeError) as exc:
        print('RESULT FAIL: ' + str(exc), file=sys.stderr)
        return 1


if __name__ == '__main__':
    sys.exit(main())
