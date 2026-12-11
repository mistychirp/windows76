#!/usr/bin/env -S python3 -I
"""Synthetic M6.1 fixtures; no Windows binaries, media, servicing or VM use."""
import argparse
import contextlib
import copy
import importlib.util
import io
import json
from pathlib import Path
import struct
import sys
import tempfile
import unittest
from unittest.mock import patch
import xml.etree.ElementTree as ET

sys.dont_write_bytecode = True
ROOT = Path(__file__).resolve().parent.parent
spec = importlib.util.spec_from_file_location('image_builder', ROOT/'tools/image-builder.py')
b = importlib.util.module_from_spec(spec)
spec.loader.exec_module(b)
REAL_TOOLS = b.tools


def pin(data):
    return {'bytes': len(data), 'sha256': b.sha(data)}


def wim(expected):
    doc = ET.Element('WIM')
    for image in expected['images']:
        im = ET.SubElement(doc, 'IMAGE', INDEX=image['index'])
        for key in ('name', 'description'):
            ET.SubElement(im, key.upper()).text = image[key]
        win = ET.SubElement(im, 'WINDOWS')
        for key, tag in [('arch','ARCH'),('edition','EDITIONID'),('installation_type','INSTALLATIONTYPE')]:
            ET.SubElement(win, tag).text = image[key]
        version = ET.SubElement(win, 'VERSION')
        for key, value in image['version'].items():
            ET.SubElement(version, key).text = value
        languages = ET.SubElement(win, 'LANGUAGES')
        for value in image['languages']:
            ET.SubElement(languages, 'LANGUAGE').text = value
    xml = ET.tostring(doc, encoding='utf-16')
    header = bytearray(208)
    header[:8] = b'MSWIM\0\0\0'
    struct.pack_into('<I', header, 8, 208)
    struct.pack_into('<I', header, 44, expected['image_count'])
    struct.pack_into('<QQQ', header, 72, len(xml), 208, len(xml))
    struct.pack_into('<I', header, 120, expected['boot_index'])
    return bytes(header)+xml


class BuilderTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix='w76-m61-')
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.policy = json.loads(b.POLICY_FILE.read_bytes())
        self.paths = {}
        self.data = {'sources/install_Windows 7 ULTIMATE.clg': b'synthetic catalog'}
        for id in self.policy['assets']:
            p = self.root/id
            data = (id+' synthetic data\n').encode()
            p.write_bytes(data)
            self.paths[id] = p
            self.policy['assets'][id] = pin(data)
        catalog = json.loads((ROOT/'research/installation/updated-baseline-inputs.json').read_bytes())
        for item in catalog['packages']:
            id = 'msu-'+item['kb'].lower()
            if id in self.paths:
                item['sha256'] = self.policy['assets'][id]['sha256']
        raw = b.canonical(catalog)
        self.paths['catalog'].write_bytes(raw)
        self.policy['assets']['catalog'] = pin(raw)
        self.policy['profile']['baseline']['package_catalog_sha256'] = b.sha(raw)
        self.paths['source-iso'] = self.root/'source.iso'
        self.paths['source-iso'].write_bytes(b'synthetic ISO, not bootable')
        self.policy['source_iso'] = pin(self.paths['source-iso'].read_bytes())
        for name in self.policy['boot_assets']:
            self.data[name] = name.encode()
            self.policy['boot_assets'][name] = pin(self.data[name])
        for name, meta in self.policy['wims'].items():
            raw = wim(meta)
            self.data['sources/'+name+'.wim'] = raw
            meta.update(pin(raw))
        kit = self.root/'dp0'
        kit.mkdir()
        self.paths['dp0-kit'] = kit
        names = ['DP0.json', 'Apps/Editor/notepad++.exe']+[f'SOURCE/file{i}.txt' for i in range(85)]
        rows = []
        for name in names:
            p = kit/name
            p.parent.mkdir(parents=True, exist_ok=True)
            raw = name.encode()
            p.write_bytes(raw)
            rows.append(b.sha(raw)+'  '+name+'\n')
        raw = ''.join(rows).encode()
        (kit/'SHA256SUMS').write_bytes(raw)
        self.policy['profile']['components']['dp0']['manifest_sha256'] = b.sha(raw)
        pkg = self.root/'dpi'
        (pkg/'app').mkdir(parents=True)
        self.paths['dpi-package'] = pkg
        text = 'W76PKG 1\ncomponent w76dpi\nversion 0.1.0\narch amd64\nbaseline win7-sp1-amd64-m2.9\nrequires dp0 0.0.0\n'
        for name in ['app/notepad++.exe','app/w76dpi.dll']:
            raw = name.encode()
            (pkg/name).write_bytes(raw)
            text += f'file {b.sha(raw)} {len(raw)} {name}\n'
        (pkg/'manifest.txt').write_text(text)
        self.policy['profile']['components']['w76dpi']['manifest_sha256'] = b.sha(text.encode())
        self.profile = self.root/'profile.json'
        self.profile.write_bytes(b.canonical(self.policy['profile']))
        self.map = self.root/'paths.json'
        self.map.write_bytes(self.map_raw())
        self.policy_path = self.root/'policy.json'
        self.policy_path.write_bytes(b.canonical(self.policy))
        self.output = self.root/'out'
        self.patchers = [patch.object(b, 'POLICY_FILE', self.policy_path),
                         patch.object(b, 'tools', return_value=({'fixture': {'sha256':'synthetic-only'}},
                             {n:Path('/trusted/'+n) for n in ('7z','xorriso','git')})),
                         patch.object(b, 'read_process', side_effect=self.reader)]
        for p in self.patchers:
            p.start()
            self.addCleanup(p.stop)

    def map_raw(self):
        return b.canonical({'schema':'w76-image-path-map/1',
                            'inputs':[{'id':id,'path':str(p)} for id,p in self.paths.items()]})

    def reader(self, argv, consume, limit, timeout=180):
        argv = [str(x) for x in argv]
        if argv[0] == '/trusted/git':
            raw = b'0'*40+b'\n'
        elif argv[0] == '/trusted/xorriso':
            raw = b'El Torito boot img : 1 BIOS y none 0x0000 0x00 8 123\nEl Torito boot img : 2 UEFI y none 0x0000 0x00 1 124\n'
        elif argv[1:3] == ['l','-slt']:
            raw = ('Type = Udf\nComment = '+self.policy['volume']+'\n----------\n'+
                   ''.join('Path = '+n+'\n' for n in self.data)).encode()
        else:
            self.assertEqual(argv[0:3], ['/trusted/7z','x','-so'])
            raw = self.data[argv[-1]]
        b.require(len(raw) <= limit, 'synthetic output limit')
        # Deliberately split across WIM header/XML boundaries.
        for i in range(0,len(raw),71):
            consume(raw[i:i+71])
        return b''

    def run_builder(self, operation='plan', output=None):
        args = argparse.Namespace(operation=operation, profile=str(self.profile),
                                  paths=str(self.map), output=str(output or self.output))
        with contextlib.redirect_stdout(io.StringIO()):
            return b.run(args)

    def invalid(self):
        with self.assertRaises((ValueError, OSError, ET.ParseError, UnicodeError, struct.error)):
            self.run_builder()

    def test_valid_plan_and_inspect_repeat_and_source_preservation(self):
        before = {str(p.relative_to(self.root)):p.read_bytes() for p in self.root.rglob('*') if p.is_file()}
        self.assertEqual(self.run_builder(), 0)
        other = self.root/'out2'
        self.assertEqual(self.run_builder('inspect', other), 0)
        for name in ['input-lock.json','plan.json','readiness.json','private-paths.json']:
            self.assertEqual((self.output/name).read_bytes(), (other/name).read_bytes())
        self.assertNotEqual((self.output/'receipt.json').read_bytes(), (other/'receipt.json').read_bytes())
        for name, raw in before.items():
            self.assertEqual((self.root/name).read_bytes(), raw)
        self.assertEqual(set(p.name for p in self.output.iterdir()),
                         {'input-lock.json','readiness.json','plan.json','private-paths.json','receipt.json'})
        self.assertEqual(self.output.stat().st_mode & 0o777, 0o700)
        ready = json.loads((self.output/'readiness.json').read_bytes())
        self.assertEqual(ready['execution'], 'BLOCKED')
        self.assertFalse(ready['execution_authorized'])
        lock = json.loads((self.output/'input-lock.json').read_bytes())
        self.assertEqual(lock['source_media']['image_index_map'], {'4':1})
        self.assertTrue(lock['source_verification']['unchanged'])
        self.assertNotIn(str(self.root).encode(), (self.output/'input-lock.json').read_bytes())
        self.assertEqual(len(lock['inputs']['dp0-kit']['files']), 88)
        for p in self.root.rglob('*'):
            if p.is_file() and str(p.relative_to(self.root)) not in before:
                self.assertIn(p.parent, [self.output,other])

    def test_profile_rejections(self):
        changes = [('source','edition','Professional'),('source','architecture','x86'),
                   ('source','language','ru-RU'),('source','source_install_index',1),
                   ('source','output_install_index',4),('source','boot_index',1),
                   ('worker','family','windows11'),('worker','dism_sha256','0'*64),
                   ('components','unexpected',{}),('baseline','installed_primary_state',111)]
        for section, key, value in changes:
            with self.subTest(section=section,key=key):
                obj = copy.deepcopy(self.policy['profile'])
                obj[section][key] = value
                with self.assertRaises(ValueError):
                    b.validate(b.canonical(obj),self.map_raw(),self.policy,self.output)
        for key,value in [('drivers',['driver']),('external_backends',['backend']),
                          ('execution_authorized',True),('hook','echo unsafe'),('mode','build'),
                          ('schema','future'),('profile','other')]:
            with self.subTest(key=key):
                obj = dict(self.policy['profile'], **{key:value})
                with self.assertRaises(ValueError):
                    b.validate(b.canonical(obj),self.map_raw(),self.policy,self.output)

    def test_strict_json(self):
        for raw in [b'{"x":1,"x":2}',b'{"x":1.0}',b'{"x":NaN}',b'{"x":Infinity}',b'\xff',b' '* (b.MAX_TEXT+1)]:
            with self.subTest(raw=raw[:30]), self.assertRaises((ValueError, UnicodeError)):
                b.decode_json(raw)

    def test_map_rejections(self):
        base = json.loads(self.map_raw())
        variants = []
        obj = copy.deepcopy(base); obj['inputs'].append(obj['inputs'][0]); variants.append(obj)
        obj = copy.deepcopy(base); obj['inputs'][0]['id']='unknown'; variants.append(obj)
        obj = copy.deepcopy(base); obj['inputs'].pop(); variants.append(obj)
        obj = copy.deepcopy(base); obj['hook']='execute'; variants.append(obj)
        obj = copy.deepcopy(base); obj['inputs'][0]['extra']='x'; variants.append(obj)
        for path in ['relative/file',str(self.root/'x/../escape'),'//'+str(self.paths['engine']).lstrip('/'),
                     str(self.paths['engine']).upper(),str(self.paths['engine'])]:
            obj = copy.deepcopy(base); obj['inputs'][1]['path']=path; variants.append(obj)
        obj = copy.deepcopy(base); obj['inputs'][0]['path']=str(self.root); variants.append(obj)
        for obj in variants:
            with self.subTest(obj=obj), self.assertRaises(ValueError):
                b.path_map(b.canonical(obj), self.policy)

    def test_symlink_and_hardlink(self):
        p = self.root/'link'; p.symlink_to(self.paths['engine'])
        with self.assertRaises(ValueError): b.file_hash(p)
        d = self.root/'dirlink'; d.symlink_to(self.root,target_is_directory=True)
        with self.assertRaises(ValueError): b.safe_path(d/'engine')
        import os
        os.link(self.paths['engine'], self.root/'hardlink')
        with self.assertRaises(ValueError): b.file_hash(self.paths['engine'])

    def test_tampered_or_missing_inputs(self):
        targets = [self.paths[id] for id in ['source-iso','engine','msu-kb2670838','auth-json','catalog']]
        targets += [self.paths['dp0-kit']/'SHA256SUMS',self.paths['dp0-kit']/'SOURCE/file0.txt',
                    self.paths['dpi-package']/'manifest.txt',self.paths['dpi-package']/'app/w76dpi.dll']
        for p in targets:
            raw = p.read_bytes()
            for action in ['tamper','missing']:
                with self.subTest(path=p,action=action):
                    if action=='tamper': p.write_bytes(b'X'+raw[1:])
                    else: p.unlink()
                    try:
                        with self.assertRaises((ValueError,OSError)):
                            b.inspect(self.policy['profile'],self.paths,self.policy)
                    finally: p.write_bytes(raw)

    def test_directory_rejections(self):
        root = self.paths['dp0-kit']
        for name in ['SOURCE/FILE0.txt','unexpected.txt','empty-directory','link.txt']:
            p = root/name
            if name=='link.txt': p.symlink_to(root/'DP0.json')
            elif name=='empty-directory': p.mkdir()
            else: p.write_bytes(b'extra')
            try:
                with self.assertRaises(ValueError): b.dp0(root,self.policy)
            finally:
                if p.is_dir(): p.rmdir()
                else: p.unlink()

    def test_unsafe_relative_paths(self):
        for name in ['../x','/x','x//y','x/./y','x\\y','NUL.txt','COM1','x.','x ','x:y','x\ny']:
            with self.subTest(name=name),self.assertRaises(ValueError): b.relative(name)

    def test_media_metadata_rejections(self):
        original = self.data['sources/install.wim']
        variants = [('edition','Professional'),('index','1'),('arch','0'),('languages',['ru-RU'])]
        for key,value in variants:
            with self.subTest(key=key):
                expected = copy.deepcopy(self.policy['wims']['install'])
                expected['images'][-1][key] = value
                raw = wim(expected)
                self.data['sources/install.wim'] = raw
                policy = copy.deepcopy(self.policy)
                policy['wims']['install'].update(pin(raw))
                with self.assertRaises(ValueError): b.media(self.paths['source-iso'],policy,{'7z':Path('/trusted/7z'),'xorriso':Path('/trusted/xorriso')})
        self.data['sources/install.wim'] = original

    def test_xml_entities_and_header(self):
        raw = self.data['sources/boot.wim']
        for xml in [b'<!DOCTYPE WIM [<!ENTITY x "x">]><WIM/>',
                    '<!DOCTYPE WIM [<!ENTITY x "x">]><WIM/>'.encode('utf-16'),
                    '<!DOCTYPE WIM [<!ENTITY x "x">]><WIM/>'.encode('utf-16-le')]:
            with self.assertRaises(ValueError): b.parse_wim(raw[:208],xml)
        with self.assertRaises(ValueError): b.parse_wim(b'bad',b'<WIM/>')
        broken = bytearray(raw); struct.pack_into('<Q',broken,80,2**63)
        self.data['sources/boot.wim'] = bytes(broken)
        with self.assertRaises(ValueError):
            b.stream_wim(self.paths['source-iso'],'boot',pin(bytes(broken)),Path('/trusted/7z'))

    def test_catalog_and_cbs_drift(self):
        p = self.paths['catalog']; raw = p.read_bytes()
        for mutate in [lambda c:c['packages'].append(c['packages'][0]),
                       lambda c:c['packages'][0].update(kb='KB9999999'),
                       lambda c:c['packages'][0].update(sha256='0'*64),
                       lambda c:c.update(hook='execute')]:
            c = json.loads(raw); mutate(c); data = b.canonical(c); p.write_bytes(data)
            policy = copy.deepcopy(self.policy); policy['assets']['catalog']=pin(data)
            with self.assertRaises(ValueError): b.inspect(policy['profile'],self.paths,policy)
        p.write_bytes(raw)
        policy = copy.deepcopy(self.policy); policy['servicing'][0]['primary_identity']='wrong'
        with self.assertRaises(ValueError): b.inspect(policy['profile'],self.paths,policy)
        policy = copy.deepcopy(self.policy); policy['servicing'].reverse()
        with self.assertRaises(ValueError): b.inspect(policy['profile'],self.paths,policy)
        policy = copy.deepcopy(self.policy); policy['repo_pins']['flake.lock']='0'*64
        with self.assertRaises(ValueError): b.inspect(policy['profile'],self.paths,policy)

    def test_existing_output_preserved(self):
        self.output.mkdir(); (self.output/'keep').write_bytes(b'keep')
        self.invalid()
        self.assertEqual(list(self.output.iterdir()),[self.output/'keep'])
        self.assertEqual((self.output/'keep').read_bytes(),b'keep')

    def test_output_overlap_and_traversal(self):
        for out in [self.paths['dp0-kit']/'out',self.root/'x/../out']:
            with self.subTest(out=out),self.assertRaises(ValueError): self.run_builder(output=out)
        self.assertFalse(self.output.exists())

    def test_failure_receipt(self):
        self.paths['engine'].write_bytes(b'wrong')
        self.invalid()
        self.assertEqual([p.name for p in self.output.iterdir()],['failure.json'])
        self.assertEqual(json.loads((self.output/'failure.json').read_bytes())['result'],'FAIL')

    def test_source_mutation_detected(self):
        original_reader = self.reader
        def mutate(argv,consume,limit,timeout=180):
            result = original_reader(argv,consume,limit,timeout)
            if str(argv[0])=='/trusted/xorriso': self.paths['source-iso'].write_bytes(b'changed')
            return result
        with patch.object(b,'read_process',side_effect=mutate): self.invalid()
        self.assertTrue((self.output/'failure.json').exists())

    def test_unknown_operations_rejected(self):
        for operation in ['build','apply','mount','service','deploy','serve','guest','vm']:
            with self.subTest(operation=operation),contextlib.redirect_stderr(io.StringIO()):
                with self.assertRaises(SystemExit) as e: b.main([operation])
                self.assertEqual(e.exception.code,2)
        self.assertFalse(self.output.exists())

    def test_tool_identity_rejections(self):
        with patch.object(b.sys, 'executable', '/untrusted/python'):
            with self.assertRaisesRegex(ValueError, 'Nix store tool required'):
                REAL_TOOLS(self.policy)
        with patch.object(b, 'file_hash', return_value={'bytes':1,'sha256':'0'*64}):
            with self.assertRaisesRegex(ValueError, 'tool SHA256 mismatch'):
                REAL_TOOLS(self.policy)
        with patch.object(b.shutil, 'which', return_value=None):
            with self.assertRaisesRegex(ValueError, 'missing pinned tool'):
                REAL_TOOLS({'tool_pins':{'7z':'0'*64}})

    def test_cli_invalid_input_nonzero(self):
        self.paths['engine'].write_bytes(b'wrong')
        with contextlib.redirect_stderr(io.StringIO()):
            self.assertEqual(b.main(['plan','--profile',str(self.profile),'--paths',str(self.map),
                                     '--output',str(self.output)]),1)
        self.assertEqual(json.loads((self.output/'failure.json').read_bytes())['result'],'FAIL')

    def test_process_bounds_and_nonzero(self):
        # Restore only the bounded reader: trusted isolated Python, never input code.
        reader = self.patchers[-1]
        reader.stop()
        for code,limit,timeout in [('raise SystemExit(3)',20,5),('print("x"*100)',4,5),
                                   ('import time;time.sleep(10)',20,0.05),
                                   ('import sys;sys.stderr.write("x"*70000)',20,5)]:
            with self.subTest(code=code),self.assertRaises(ValueError):
                b.read_process([sys.executable,'-I','-c',code],lambda _:None,limit,timeout)
        got = bytearray()
        self.assertEqual(b.read_process([sys.executable,'-I','-c','print("ok")'],got.extend,20),b'')
        self.assertEqual(got,b'ok\n')


if __name__ == '__main__':
    unittest.main(verbosity=2)
