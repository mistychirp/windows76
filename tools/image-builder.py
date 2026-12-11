#!/usr/bin/env -S python3 -I
"""Windows76 Image Builder 0.1: bounded read-only inspect/plan, never build/execute."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import platform
import re
import shutil
import signal
import stat
import struct
import subprocess
import sys
import threading
import time
import xml.etree.ElementTree as ET

REPO = Path(__file__).resolve().parent.parent
POLICY_FILE = Path(__file__).with_name('image-builder-policy.json')
MAX_TEXT = 1024 * 1024


def require(ok, reason):
    if not ok:
        raise ValueError(reason)


def canonical(obj):
    return json.dumps(obj, sort_keys=True, separators=(',', ':'), ensure_ascii=False,
                      allow_nan=False).encode('utf-8')


def sha(data):
    return hashlib.sha256(data).hexdigest()


def no_duplicates(pairs):
    result = {}
    for key, value in pairs:
        require(key not in result, 'duplicate JSON key: ' + key)
        result[key] = value
    return result


def bad_number(value):
    raise ValueError('non-integral/non-finite JSON number forbidden: ' + value)


def decode_json(raw):
    require(len(raw) <= MAX_TEXT, 'JSON size limit')
    return json.loads(raw.decode('utf-8'), object_pairs_hook=no_duplicates,
                      parse_float=bad_number, parse_constant=bad_number)


def safe_path(path):
    """Reject links at every lexical ancestor; never silently resolve an input link."""
    p = Path(path)
    require(p.is_absolute() and p.anchor == '/' and '..' not in p.parts and not any(c in str(p) for c in '\n\r\0'),
            'absolute non-traversing path required')
    for ancestor in [p, *p.parents]:
        require(not ancestor.is_symlink(), 'symlink path forbidden')
    return p


def regular(path):
    safe_path(path)
    st = path.stat()
    require(stat.S_ISREG(st.st_mode) and st.st_nlink == 1, 'regular unlinked input required')
    return st


def file_hash(path, expected=None):
    before = regular(path)
    if expected:
        require(before.st_size == expected['bytes'], 'input size mismatch')
    with path.open('rb') as f:
        result = hashlib.file_digest(f, 'sha256').hexdigest()
    after = regular(path)
    require((before.st_dev, before.st_ino, before.st_size, before.st_mtime_ns) ==
            (after.st_dev, after.st_ino, after.st_size, after.st_mtime_ns), 'input changed during read')
    if expected:
        require(result == expected['sha256'], 'input SHA256 mismatch')
    return {'bytes': before.st_size, 'sha256': result}


def read_text(path, limit=MAX_TEXT):
    require(regular(path).st_size <= limit, 'text size limit')
    return path.read_bytes()


def relative(name, allow_spaces=False):
    require(isinstance(name, str) and 0 < len(name) < 240 and '\\' not in name, 'unsafe relative path')
    for part in name.split('/'):
        require(part not in ('', '.', '..') and not part.endswith(('.', ' ')) and
                re.fullmatch(r'[A-Za-z0-9_.+ -]+' if allow_spaces else r'[A-Za-z0-9_.+-]+', part), 'unsafe path component')
        stem = part.split('.')[0].upper()
        require(stem not in ('CON', 'PRN', 'AUX', 'NUL') and
                not re.fullmatch(r'(COM|LPT)[0-9]', stem), 'reserved Windows name')


def tree(root):
    safe_path(root)
    require(root.is_dir(), 'input directory required')
    files, entries, seen = {}, set(), set()
    pending = [root]
    while pending:
        directory = pending.pop()
        for p in sorted(directory.iterdir()):
            name = p.relative_to(root).as_posix()
            relative(name)
            require(name.casefold() not in seen, 'case-colliding entry')
            seen.add(name.casefold())
            entries.add(name)
            require(len(entries) <= 512, 'directory entry limit')
            require(not p.is_symlink(), 'symlink entry forbidden')
            if p.is_dir():
                pending.append(p)
            else:
                require(regular(p).st_size <= 128 * 1024**2, 'payload size limit')
                files[name] = p
    return files, entries


def exact_tree(root, pins):
    files, entries = tree(root)
    expected = set(pins)
    for name in pins:
        expected.update(str(p) for p in Path(name).parents if str(p) != '.')
    require(entries == expected, 'unexpected/missing directory or payload entry')
    return {name: file_hash(files[name], meta) for name, meta in sorted(pins.items())}


def read_process(argv, consume, limit, timeout=180):
    """Whitelist callers only; bounded stdout/stderr, no shell, no extracted cwd/files."""
    proc = subprocess.Popen([str(a) for a in argv], cwd=REPO, stdout=subprocess.PIPE,
                            stderr=subprocess.PIPE, start_new_session=True)
    errors = bytearray()
    expired = threading.Event()

    def kill():
        try:
            os.killpg(proc.pid, signal.SIGKILL)
        except ProcessLookupError:
            pass

    def on_timeout():
        expired.set()
        kill()

    def drain():
        while True:
            b = proc.stderr.read(4096)
            if not b:
                break
            if len(errors) + len(b) > 65536:
                expired.set()
                kill()
                break
            errors.extend(b)

    timer = threading.Timer(timeout, on_timeout)
    thread = threading.Thread(target=drain, daemon=True)
    timer.start()
    thread.start()
    total = 0
    try:
        while True:
            b = proc.stdout.read(min(1024 * 1024, limit + 1 - total))
            if not b:
                break
            total += len(b)
            require(total <= limit, 'data reader output limit')
            consume(b)
        code = proc.wait()
        thread.join()
        require(not expired.is_set(), 'data reader timeout/stderr limit')
        require(code == 0, 'data reader exited nonzero: ' + str(code))
        return bytes(errors)
    finally:
        timer.cancel()
        if proc.poll() is None:
            kill()
        proc.wait()
        proc.stdout.close()
        thread.join(timeout=5)
        proc.stderr.close()


def capture(argv, limit=MAX_TEXT):
    output = bytearray()
    errors = read_process(argv, output.extend, limit)
    return bytes(output), errors


def tools(policy):
    require(platform.system() == 'Linux' and platform.machine() == 'x86_64', 'pinned Linux AMD64 host required')
    result, paths = {}, {}
    versions = {'python3': '3.14.10', '7z': '17.05-banner/17.06-store', 'xorriso': '1.5.8.pl02',
                'qemu-img': '11.1.2', 'git': 'binary-identified'}
    for name, pin in policy['tool_pins'].items():
        found = sys.executable if name == 'python3' else shutil.which(name)
        require(found, 'missing pinned tool: ' + name)
        p = Path(found).resolve()  # trusted tool symlinks resolved BEFORE pin check/execution
        require(str(p).startswith('/nix/store/'), 'Nix store tool required: ' + name)
        identity = file_hash(p)
        require(identity['sha256'] == pin, 'tool SHA256 mismatch: ' + name)
        paths[name] = p
        result[name] = dict(identity, version=versions[name], store_identity=str(p))
    return result, paths


def parse_wim(header, xml):
    require(len(header) == 208 and header[:8] == b'MSWIM\0\0\0', 'invalid WIM header')
    require(struct.unpack_from('<I', header, 8)[0] == 208, 'unexpected WIM header size')
    require(b'<!DOCTYPE' not in xml.upper() and b'<!ENTITY' not in xml.upper(), 'XML entities forbidden')
    # Decode first so UTF16 entity declarations cannot bypass the check.
    decoded = xml.decode('utf-16') if xml.startswith((b'\xff\xfe', b'\xfe\xff')) else xml.decode('utf-8')
    require('\0' not in decoded and '<!DOCTYPE' not in decoded.upper() and '<!ENTITY' not in decoded.upper(),
            'XML entities/ambiguous encoding forbidden')
    doc = ET.fromstring(decoded)
    require(doc.tag == 'WIM', 'unexpected WIM XML root')
    images = []
    for im in doc.findall('IMAGE'):
        images.append({'index': im.get('INDEX'), 'name': im.findtext('NAME'),
                       'description': im.findtext('DESCRIPTION'), 'arch': im.findtext('WINDOWS/ARCH'),
                       'edition': im.findtext('WINDOWS/EDITIONID'),
                       'installation_type': im.findtext('WINDOWS/INSTALLATIONTYPE'),
                       'version': {x.tag: x.text for x in im.findall('WINDOWS/VERSION/*')},
                       'languages': [x.text for x in im.findall('WINDOWS/LANGUAGES/LANGUAGE')]})
    count = struct.unpack_from('<I', header, 44)[0]
    require(count == len(images) and len({i['index'] for i in images}) == count, 'WIM index count/duplicate mismatch')
    return {'images': images, 'image_count': count, 'boot_index': struct.unpack_from('<I', header, 120)[0]}


def stream_wim(iso, name, expected, sevenzip):
    header, xml = bytearray(), bytearray()
    h = hashlib.sha256()
    position, offset, length = 0, None, None

    def consume(b):
        nonlocal position, offset, length
        h.update(b)
        if len(header) < 208:
            header.extend(b[:208-len(header)])
            if len(header) == 208:
                require(header[:8] == b'MSWIM\0\0\0', 'invalid WIM signature')
                flags_size, offset, original = struct.unpack_from('<QQQ', header, 72)
                length = flags_size & ((1 << 56) - 1)
                require(flags_size >> 56 in (0, 2) and 0 < length < MAX_TEXT and length == original and
                        208 <= offset <= expected['bytes'] - length, 'invalid/unbounded XML resource')
        if offset is not None:
            lo, hi = max(position, offset), min(position+len(b), offset+length)
            if lo < hi:
                xml.extend(b[lo-position:hi-position])
        position += len(b)

    read_process([sevenzip, 'x', '-so', iso, 'sources/'+name+'.wim'], consume, expected['bytes'])
    require(position == expected['bytes'] and h.hexdigest() == expected['sha256'], 'WIM byte/hash mismatch')
    require(length is not None and len(xml) == length, 'incomplete WIM XML')
    meta = parse_wim(bytes(header), bytes(xml))
    require(meta['images'] == expected['images'] and meta['image_count'] == expected['image_count'] and
            meta['boot_index'] == expected['boot_index'], 'WIM edition/index/architecture/language/version mismatch')
    return dict(meta, bytes=position, sha256=h.hexdigest(), xml_sha256=sha(xml))


def media(iso, policy, paths):
    raw, _ = capture([paths['7z'], 'l', '-slt', iso])
    listing = raw.decode('utf-8')
    head, sep, entries = listing.partition('----------\n')
    require(sep and 'Type = Udf' in head and 'Comment = '+policy['volume']+'\n' in head, 'source UDF/volume mismatch')
    names = set()
    for name in re.findall(r'^Path = (.+)$', entries, flags=re.M):
        relative(name, allow_spaces=True)  # original Windows catalog filenames contain spaces
        require(name.casefold() not in names, 'ISO duplicate/case-collision')
        names.add(name.casefold())
    require(len(names) <= 4096 and 'Symbolic Link = ' not in entries and 'Hard Link = ' not in entries,
            'invalid source inventory')
    require({'sources/boot.wim', 'sources/install.wim', *policy['boot_assets']} <= names, 'missing source media member')
    result = {'iso_filesystem': 'UDF', 'volume_id': policy['volume'], 'assets': {}}
    for name, expected in policy['boot_assets'].items():
        content, _ = capture([paths['7z'], 'x', '-so', iso, name], expected['bytes'])
        require(len(content) == expected['bytes'] and sha(content) == expected['sha256'], 'boot asset/edition selection mismatch')
        result['assets'][name] = {'bytes': len(content), 'sha256': sha(content)}
    for name, expected in policy['wims'].items():
        result[name+'_wim'] = stream_wim(iso, name, expected, paths['7z'])
    out, err = capture([paths['xorriso'], '-indev', iso, '-report_el_torito', 'plain'])
    catalog = (out+err).decode('utf-8')
    entries = re.findall(r'^El Torito boot img\s*:\s*(\d+)\s+(BIOS|UEFI)\s+y\s+none\s+0x0000\s+0x00\s+(\d+)\s+\d+', catalog, re.M)
    require(entries == [('1', 'BIOS', '8'), ('2', 'UEFI', '1')], 'unexpected El Torito catalog')
    result['boot_catalog'] = [{'number': int(n), 'platform': p, 'load_sectors': int(s)} for n,p,s in entries]
    return result


def dp0(root, policy):
    manifest = read_text(root/'SHA256SUMS')
    require(sha(manifest) == policy['profile']['components']['dp0']['manifest_sha256'], 'DP0 manifest pin mismatch')
    pins, seen = {}, set()
    for row in manifest.decode('ascii').splitlines():
        match = re.fullmatch(r'([0-9a-f]{64})  (.+)', row)
        require(match, 'invalid DP0 record')
        digest, name = match.groups()
        relative(name)
        require(name.casefold() not in seen and name != 'SHA256SUMS', 'duplicate DP0 path')
        seen.add(name.casefold())
        p = root/name
        pins[name] = {'bytes': regular(p).st_size, 'sha256': digest}
    require(len(pins) == policy['dp0_count'] and {'DP0.json','Apps/Editor/notepad++.exe'} <= pins.keys(), 'incomplete DP0 identity/count')
    pins['SHA256SUMS'] = {'bytes': len(manifest), 'sha256': sha(manifest)}
    return exact_tree(root, pins)


def dpi(root, policy):
    manifest = read_text(root/'manifest.txt')
    require(sha(manifest) == policy['profile']['components']['w76dpi']['manifest_sha256'], 'w76dpi manifest pin mismatch')
    lines = manifest.decode('ascii').splitlines()
    require(lines[:6] == ['W76PKG 1','component w76dpi','version 0.1.0','arch amd64',
                         'baseline win7-sp1-amd64-m2.9','requires dp0 0.0.0'] and len(lines) == 8, 'invalid package metadata/dependency')
    pins = {'manifest.txt': {'bytes': len(manifest), 'sha256': sha(manifest)}}
    for line in lines[6:]:
        match = re.fullmatch(r'file ([0-9a-f]{64}) ([0-9]+) (app/(?:notepad\+\+\.exe|w76dpi\.dll))', line)
        require(match, 'invalid package payload')
        digest, size, name = match.groups()
        require(name not in pins, 'duplicate package payload')
        pins[name] = {'bytes': int(size), 'sha256': digest}
    require(set(pins) == {'manifest.txt','app/notepad++.exe','app/w76dpi.dll'}, 'incomplete package')
    return exact_tree(root, pins)


def path_map(raw, policy):
    obj = decode_json(raw)
    require(isinstance(obj, dict) and set(obj) == {'schema','inputs'} and obj['schema'] == 'w76-image-path-map/1', 'invalid path-map schema/keys')
    require(isinstance(obj['inputs'], list), 'path-map inputs array required')
    paths, seen = {}, set()
    expected = set(policy['assets']) | {'source-iso','dp0-kit','dpi-package'}
    for item in obj['inputs']:
        require(isinstance(item, dict) and set(item) == {'id','path'}, 'invalid path-map entry/unknown keys')
        id = item['id']
        require(isinstance(id, str) and id in expected and id not in paths, 'unknown/duplicate logical ID')
        require(isinstance(item['path'], str), 'path string required')
        p = safe_path(Path(item['path']))
        require(str(p).casefold() not in seen, 'duplicate/case-colliding mapped path')
        seen.add(str(p).casefold())
        paths[id] = p
    require(set(paths) == expected, 'missing logical input IDs')
    for id, p in paths.items():
        for other, q in paths.items():
            require(id == other or p not in q.parents, 'overlapping input roots')
    return paths


def validate(profile_raw, map_raw, policy, output):
    config = decode_json(profile_raw)
    require(canonical(config) == canonical(policy['profile']), 'unsupported profile keys/values, selections or worker pins')
    paths = path_map(map_raw, policy)
    for id, p in paths.items():
        require(output != p and p not in output.parents, 'output overlaps an input')
    return config, paths


def inspect(config, paths, policy):
    identities, executables = tools(policy)
    repo_evidence = {}
    for name, pin in policy['repo_pins'].items():
        p = REPO/name
        result = file_hash(p)
        require(result['sha256'] == pin, 'repository authority drift: '+name)
        repo_evidence[name] = result
    cbs = dict(re.findall(r'\{"(KB\d+)", "([^"]+)"\}', (REPO/'src/update-engine/baseline.h').read_text()))
    require(list(cbs) == [s['kb'] for s in policy['servicing']], 'CBS policy ordering drift')
    for s in policy['servicing']:
        require(cbs[s['kb']] == s['primary_identity'], 'CBS identity drift')
    inputs = {}
    for id, expected in policy['assets'].items():
        inputs[id] = dict(file_hash(paths[id], expected), kind='msu' if id.startswith('msu-') else 'evidence-or-component')
    catalog = decode_json(read_text(paths['catalog']))
    require(set(catalog) == {'profile','provenance','packages'} and isinstance(catalog['packages'], list), 'invalid catalog keys')
    packages = {}
    for item in catalog['packages']:
        require(isinstance(item, dict) and set(item) == {'kb','filename','sha256','catalog_url'}, 'invalid catalog entry')
        require(item['kb'] not in packages, 'duplicate catalog KB')
        relative(item['filename'])
        packages[item['kb']] = item
    require(len(packages) == 9 and set(packages) == set(cbs) | {'KB2999226','KB4539601'}, 'unexpected catalog package')
    for kb in cbs:
        require(packages[kb]['sha256'] == inputs['msu-'+kb.lower()]['sha256'], 'selected catalog pin mismatch')
    before = file_hash(paths['source-iso'], policy['source_iso'])
    inputs['source-iso'] = dict(before, kind='original-windows-media')
    source_media = media(paths['source-iso'], policy, executables)
    dp0_files = dp0(paths['dp0-kit'], policy)
    dpi_files = dpi(paths['dpi-package'], policy)
    after = file_hash(paths['source-iso'], policy['source_iso'])
    require(before == after, 'source ISO changed')
    # Recheck all selected inputs after reader operations; directory payloads are
    # rehashed too. Same-user adversarial TOCTOU races are not a security guarantee.
    for id, expected in policy['assets'].items():
        require(file_hash(paths[id], expected)['sha256'] == inputs[id]['sha256'], 'input changed after inspection')
    require(dp0(paths['dp0-kit'], policy) == dp0_files and dpi(paths['dpi-package'], policy) == dpi_files, 'directory inputs changed')
    for id, files in [('dp0-kit',dp0_files),('dpi-package',dpi_files)]:
        inputs[id] = {'kind': 'immutable-directory-manifest', 'files': files,
                      'bytes': sum(meta['bytes'] for meta in files.values()),
                      'sha256': sha(canonical(files)), 'identity_kind': 'canonical-file-inventory',
                      'manifest_sha256': config['components']['dp0' if id=='dp0-kit' else 'w76dpi']['manifest_sha256']}
    for id, meta in inputs.items():
        os_input = id == 'source-iso' or id.startswith('msu-')
        meta.update(declared_owner='Microsoft' if os_input else 'Windows76 reference/third-party bundle as declared',
                    target_architecture='amd64+WOW64' if id=='dp0-kit' else 'amd64',
                    source_reference='M0 original media' if id=='source-iso' else 'accepted M2.9/DP0/DP1 inputs',
                    license_or_use_status='user-supplied lawful use required; redistribution not granted' if os_input else 'private evaluation; notices/source and publication gates retained',
                    provenance_evidence_refs=['reports/2026-12-08-m0-offline-baseline.md'] if id=='source-iso' else
                        ['auth-json','auth-log','auth-top'] if id.startswith('msu-') else
                        ['reports/2026-12-09-updated-baseline-authenticity-review.md','reports/2026-12-11-m5-dp1-runtime.md'])
    for name in ('boot', 'install'):
        data = source_media[name+'_wim']
        inputs['source-'+name+'-wim'] = {'bytes':data['bytes'],'sha256':data['sha256'],
            'kind':'derived-original-WIM','declared_owner':'Microsoft','target_architecture':'amd64',
            'source_reference':'source-iso:sources/'+name+'.wim',
            'license_or_use_status':'same user-supplied Windows media terms',
            'provenance_evidence_refs':['source-iso']}
    for name, data in source_media['assets'].items():
        inputs['source:'+name] = dict(data,kind='original-boot-or-edition-asset',declared_owner='Microsoft',
            target_architecture='amd64',source_reference='source-iso:'+name,
            license_or_use_status='same user-supplied Windows media terms',provenance_evidence_refs=['source-iso'])
    head, _ = capture([executables['git'], '-C', REPO, 'rev-parse', 'HEAD'], 128)
    commit = head.decode('ascii').strip()
    require(re.fullmatch('[0-9a-f]{40}', commit), 'invalid builder commit')
    recipes = {name: file_hash(REPO/name) for name in ['tools/image-builder.py','tools/image-builder-policy.json',
                                                     'tools/test-image-builder.py']}
    return {
        'schema': 'w76-image-input-lock/1-draft', 'builder_commit': commit,
        'builder_source_status': 'working-tree-bytes-identified-by-recipe-hashes', 'recipes': recipes,
        'config_raw_sha256': None, 'config_canonical_sha256': sha(canonical(config)),
        'inputs': inputs, 'source_media': dict(source_media, iso_input_id='source-iso',
            boot_wim_input_id='source-boot-wim', install_wim_input_id='source-install-wim',
            boot_asset_input_ids=['source:'+n for n in policy['boot_assets'] if n != 'sources/ei.cfg'],
            ei_cfg_input_id='source:sources/ei.cfg', os_version='6.1.7601.17514/SP1',
            selected_source_index=4, output_index=1, image_index_map={'4':1}, edition='Ultimate',
            architecture='amd64', language='en-US'),
        'source_verification': {'before':before, 'after':after, 'unchanged':True},
        'servicing': [dict(s, order=i+1, msu_input_id='msu-'+s['kb'].lower(), required_installed_state=112,
                           evidence_refs=['auth-json','auth-log','auth-top'], offline_execution='NOT RUN')
                      for i,s in enumerate(policy['servicing'])],
        'components': [
            {'id':'dp0','version':'0.0.0','scope':'per-user','owner':'DP0 legacy bundle',
             'inputs':['dp0-kit'],'dependencies':['win7-sp1-amd64-m2.9'],
             'provenance_refs':['reports/2026-12-10-m5-dp0-runtime.md'], 'notices':'retained DP0/SOURCE and application license files'},
            {'id':'update-engine','version':'0.1.1','scope':'per-user','owner':'Windows76',
             'inputs':['engine'],'dependencies':['dp0:0.0.0'],
             'provenance_refs':['reports/2026-12-11-m5-dp1-runtime.md']},
            {'id':'w76dpi','version':'0.1.0','scope':'per-user-optional-inactive','owner':'Windows76 adapter/provider; upstream Npp rights retained',
             'inputs':['dpi-package'],'dependencies':['dp0:0.0.0'], 'active':False,
             'provenance_refs':['reports/2026-12-10-m3-w76dpi-cross-layout-runtime.md','reports/2026-12-11-m5-dp1-runtime.md']}],
        'provenance': {'repository_evidence':repo_evidence, 'identity_is_not_publisher_authentication':True,
                       'source_media_use':'user-supplied; lawful use required',
                       'msu_authenticity':'retained reviewed receipts, not new signature execution',
                       'distribution':'Windows/third-party/owned-code rights remain separately gated'},
        'toolchain': {'nixpkgs_revision':'2786a2a72088ecf32aea5b3ec52099e6a7cff78f',
                      'nix_flake_lock_sha256':repo_evidence['flake.lock']['sha256'],
                      'host_os_arch':'Linux-amd64','linux_tools':identities,'windows_worker':config['worker']},
        'execution_authorized':False,
    }


BLOCKERS = [
    {'id':'windows-worker-unpinned','reason':'Windows10 AMD64/DISM10 + licensed oscdimg host/build/binaries/dependencies/environment pins absent'},
    {'id':'offline-servicing-unverified','reason':'exact seven-package offline sequence/finalization and runtime primary state112 not established'},
    {'id':'enrollment-not-implemented','reason':'owned seed ACL/common entry/current-user completion supervisor not implemented/tested'},
    {'id':'clean-install-not-run','reason':'new independent install/detached-media/app/adoption/rollback acceptance NOT RUN'},
    {'id':'execution-not-implemented-or-authorized','reason':'this tool has no build/mount/apply/servicing/VM operation; configuration never authorizes execution'},
]
STAGES = [
    ('input-validation','Linux','validate pinned inputs/config/toolchain and lock metadata'),
    ('source-inventory','Linux','read-only UDF/WIM/boot metadata; no extracted full tree in M6.1'),
    ('worker-import-export','Windows-worker','future fresh NTFS workspace; Ultimate4 to single LZX WIM1'),
    ('os-servicing','Windows-worker','future supported CBS seven-package sequence; never file-copy CBS'),
    ('machine-seed','Windows-worker','future exact DP0/engine/inactive DPI seed, ACL/common shortcut'),
    ('commit-verify','Windows-worker','future WIM commit/reopen/integrity and exact pending/state checks'),
    ('udf-reconstruction','Windows-worker','future pinned oscdimg; preserve boot.wim/BIOS+EFI assets'),
    ('media-audit','Linux','future complete readback/media and source-after hashes'),
    ('independent-acceptance','maintainer','future new-disk install/detached boot/user enrollment/workloads/rollback'),
]


def write_json(path, obj):
    with path.open('xb') as f:
        f.write(canonical(obj))


def argument_path(value):
    require('..' not in Path(value).parts, 'argument traversal forbidden')
    return safe_path(Path(os.path.abspath(value)))


def run(args):
    output = argument_path(args.output)
    require(not output.exists(), 'output already exists; preserve it')
    require(output.parent.is_dir(), 'output parent must exist')
    profile_path, map_path = argument_path(args.profile), argument_path(args.paths)
    profile_raw, map_raw = read_text(profile_path), read_text(map_path)
    policy = decode_json(read_text(POLICY_FILE))
    config, paths = validate(profile_raw, map_raw, policy, output)
    output.mkdir(mode=0o700)
    start = time.time()
    try:
        lock = inspect(config, paths, policy)
        lock['config_raw_sha256'] = sha(profile_raw)
        readiness = {'schema':'w76-image-readiness/1','input_validation':'PASS','planning':'PASS',
                     'execution':'BLOCKED','execution_authorized':False,'blockers':BLOCKERS}
        lock_pin = sha(canonical(lock))
        plan = {'schema':'w76-image-plan/1','profile':config['profile'],'input_lock_sha256':lock_pin,
                'execution_authorized':False,'execution':'BLOCKED','blockers':BLOCKERS,
                'stages':[{'order':i,'id':id,'executor':executor,'description':description,
                           'status':'PASS' if i<=2 else 'NOT RUN', 'evidence_scope':'read-only metadata' if i<=2 else 'future operation',
                           'execute':False}
                          for i,(id,executor,description) in enumerate(STAGES, 1)]}
        for name,obj in [('input-lock.json',lock),('readiness.json',readiness),('plan.json',plan)]:
            write_json(output/name,obj)
        # Actual paths are deliberately isolated from canonical/public metadata.
        write_json(output/'private-paths.json', {'schema':'w76-image-resolved-paths/1','inputs':{id:str(p) for id,p in paths.items()}})
        receipt = {'schema':'w76-image-inspection-receipt/1','operation':args.operation,
                   'started_unix':start,'finished_unix':time.time(),'result':'PASS',
                   'path_map_raw_sha256':sha(map_raw),'source_verification':lock['source_verification'],
                   'files':{name:sha((output/name).read_bytes()) for name in ['input-lock.json','readiness.json','plan.json']}}
        write_json(output/'receipt.json',receipt)
        print('RESULT PASS: '+args.operation+'; execution BLOCKED; no build operation available')
        print('lock_sha256='+lock_pin+'\nplan_sha256='+receipt['files']['plan.json'])
        return 0
    except Exception as error:
        write_json(output/'failure.json', {'result':'FAIL','operation':args.operation,
                   'reason':str(error),'execution_authorized':False})
        raise


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('operation', choices=['inspect','plan'])
    parser.add_argument('--profile', required=True)
    parser.add_argument('--paths', required=True, help='private w76-image-path-map/1 JSON, absolute input paths')
    parser.add_argument('--output', required=True, help='fresh metadata-only directory, existing parent')
    args = parser.parse_args(argv)
    try:
        require(sys.flags.isolated, 'run with python3 -I (or the executable isolated shebang)')
        return run(args)
    except (ValueError, OSError, ET.ParseError, UnicodeError, struct.error) as error:
        print('RESULT FAIL: '+str(error), file=sys.stderr)
        return 1


if __name__ == '__main__':
    sys.exit(main())
