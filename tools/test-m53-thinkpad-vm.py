#!/usr/bin/env python3
"""Host-only synthetic-file/mocked-QEMU tests; no real QCOW2 or VM execution."""
import argparse
import copy
import importlib.util
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

spec = importlib.util.spec_from_file_location('host', Path(__file__).with_name('m53-thinkpad-vm.py'))
host = importlib.util.module_from_spec(spec)
spec.loader.exec_module(host)


class HostTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.repo = Path(self.tmp.name)
        self.directory = self.repo / 'lab/local'
        self.directory.mkdir(parents=True)
        self.evidence = self.repo / 'evidence'
        self.evidence.mkdir()
        self.shutdown = self.repo / 'shutdown.txt'
        self.shutdown.write_text('Synthetic maintainer clean shutdown observation, not real guest evidence\n')
        self.rows = []
        for index, name in enumerate(host.NAMES):
            p = self.directory / name
            p.write_bytes(b'SYNTHETIC-NOT-A-QCOW2-' + name.encode())
            if index: p.chmod(0o444)
            self.rows.append({'filename':str(p), 'format':'qcow2', 'virtual-size':1024})
        self.args = argparse.Namespace(action='prepare', evidence=self.evidence, confirm_clean_shutdown=True,
                                       approve_freeze_dp1=True, shutdown_receipt=self.shutdown)

    def test_valid_chain(self):
        host.validate_chain(self.rows, self.directory)

    def test_bad_chains(self):
        for field, value in [('format','raw'), ('filename','wrong'), ('virtual-size',2048), ('snapshots',[{}]), ('encrypted',True)]:
            with self.subTest(field=field):
                rows=copy.deepcopy(self.rows); rows[1][field]=value
                with self.assertRaises(ValueError): host.validate_chain(rows,self.directory)
        with self.assertRaises(ValueError): host.validate_chain(self.rows[:-1],self.directory)
        with self.assertRaises(ValueError): host.validate_chain(list(reversed(self.rows)),self.directory)

    def prepare(self):
        commands=[]
        def fake_command(args, dest):
            commands.append([str(a) for a in args])
            result='{}'
            if args[1]=='info':
                rows=self.rows
                if Path(args[-1]).name==host.CHILD:
                    rows=[{'filename':str(self.directory/host.CHILD),'format':'qcow2','virtual-size':1024}]+rows
                result=json.dumps(rows)
            elif args[1]=='create':
                child=Path(args[-1]);self.assertEqual(child.read_bytes(),b'')
                child.write_bytes(b'SYNTHETIC-CHILD-NOT-QCOW2')
            host.write(dest,result)
            return result
        with patch.object(host,'command',side_effect=fake_command), patch.object(host,'offline'), patch.object(host.os,'geteuid',return_value=1000):
            host.main(self.args, self.repo)
        return commands

    def test_prepare_freeze_hash_and_chain(self):
        original=(self.directory/host.NAMES[0]).read_bytes()
        commands=self.prepare()
        self.assertEqual((self.directory/host.NAMES[0]).read_bytes(),original)
        self.assertEqual((self.directory/host.NAMES[0]).stat().st_mode & 0o222,0)
        self.assertTrue((self.evidence/'prepared.json').is_file())
        self.assertTrue((self.directory/host.CHILD).is_file())
        self.assertFalse(any('qemu-system' in str(cmd) for cmd in commands))
        self.assertTrue(any(cmd[1]=='create' and '-b' in cmd for cmd in commands))

    def test_existing_child_never_touched(self):
        child=self.directory/host.CHILD;child.write_bytes(b'KEEP')
        with self.assertRaises(ValueError): self.prepare()
        self.assertEqual(child.read_bytes(),b'KEEP')

    def test_missing_confirmations(self):
        for field in ('confirm_clean_shutdown','approve_freeze_dp1'):
            with self.subTest(field=field):
                setattr(self.args,field,False)
                with self.assertRaises(ValueError): self.prepare()
                setattr(self.args,field,True)

    def test_writable_ancestor_stops_before_freeze(self):
        (self.directory/host.NAMES[1]).chmod(0o644)
        with self.assertRaises(ValueError): self.prepare()
        self.assertNotEqual((self.directory/host.NAMES[0]).stat().st_mode & 0o222,0)
        self.assertFalse((self.directory/host.CHILD).exists())

    def test_missing_shutdown_receipt(self):
        self.args.shutdown_receipt=self.repo/'missing'
        with self.assertRaises(ValueError): self.prepare()

    def test_live_qemu_rejected(self):
        with patch.object(host.subprocess,'check_output',return_value='bash\nqemu-system-x86\n'):
            with self.assertRaises(ValueError): host.offline()

    def test_unsafe_qemu_paths(self):
        for p in ('a,b','a\nb','a\rb'):
            with self.assertRaises(ValueError): host.safe_path(Path(p))


if __name__=='__main__':
    unittest.main()
