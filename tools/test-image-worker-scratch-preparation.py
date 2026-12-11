#!/usr/bin/env -S python3 -I
"""Focused preparation safety tests; no guest or real large inputs used."""
import importlib.util
from pathlib import Path
import tempfile
import unittest
from unittest import mock
import zipfile

transfer_spec = importlib.util.spec_from_file_location('transfer', Path(__file__).with_name('image-worker-transfer.py'))
transfer = importlib.util.module_from_spec(transfer_spec)
transfer_spec.loader.exec_module(transfer)

spec = importlib.util.spec_from_file_location('scratch', Path(__file__).with_name('prepare-image-worker-scratch.py'))
s = importlib.util.module_from_spec(spec)
spec.loader.exec_module(s)


class PreparationTests(unittest.TestCase):
    def test_copy_checks_both_ends(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            src, dst = root / 'source', root / 'dest'
            src.write_bytes(b'original input')
            pin = s.b.file_hash(src)
            s.copy_checked(src, dst, pin)
            self.assertEqual(s.b.file_hash(dst), pin)
            self.assertNotEqual(src.stat().st_ino, dst.stat().st_ino)

    def test_wrong_hash_leaves_no_destination(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            src, dst = root / 'source', root / 'dest'
            src.write_bytes(b'original input')
            with self.assertRaises(ValueError):
                s.copy_checked(src, dst, {'bytes': 14, 'sha256': '0' * 64})
            self.assertFalse(dst.exists())

    def test_existing_destination_preserved(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            src, dst = root / 'source', root / 'dest'
            src.write_bytes(b'source')
            dst.write_bytes(b'preserve')
            with self.assertRaises(FileExistsError):
                s.copy_checked(src, dst, s.b.file_hash(src))
            self.assertEqual(dst.read_bytes(), b'preserve')

    def test_link_source_rejected(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            src = root / 'source'
            src.write_bytes(b'source')
            link = root / 'link'
            link.symlink_to(src)
            with self.assertRaises(ValueError):
                s.copy_checked(link, root / 'dest', s.b.file_hash(src))

    def test_source_changed_during_copy_never_claims_success(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            src, dst = root / 'source', root / 'dest'
            src.write_bytes(b'original')
            pin = s.b.file_hash(src)
            original_copy = s.shutil.copyfileobj
            def copy_then_change(reader, writer, length):
                original_copy(reader, writer, length)
                src.write_bytes(b'modified')
            with mock.patch.object(s.shutil, 'copyfileobj', side_effect=copy_then_change):
                with self.assertRaises(ValueError):
                    s.copy_checked(src, dst, pin)
            self.assertEqual(dst.read_bytes(), b'original')

    def test_servicing_archive_and_collector_contract_stay_separate(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            archive = root / 'receipts.zip'
            with zipfile.ZipFile(archive, 'w') as z:
                z.writestr('response.json', '{}')
                z.writestr('logs\\raw.stdout.bin', b'actual output')
            transfer.unpack(archive, root / 'servicing', servicing=True)
            self.assertEqual((root / 'servicing/logs/raw.stdout.bin').read_bytes(), b'actual output')
            with self.assertRaises(ValueError):
                transfer.unpack(archive, root / 'collector')
            self.assertFalse((root / 'collector').exists())

    def test_servicing_log_bound_does_not_relax_collector_bound(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            archive = root / 'receipts.zip'
            with zipfile.ZipFile(archive, 'w', compression=zipfile.ZIP_DEFLATED) as z:
                z.writestr('response.json', '{}')
                z.writestr('receipt.json', '{}')
                z.writestr('environment.json', '{}')
                z.writestr('source-script.sha256', '0' * 64)
                z.writestr('logs/large.stdout.bin', b'x' * (9 * 1024**2))
            transfer.unpack(archive, root / 'servicing', servicing=True)
            self.assertEqual((root / 'servicing/logs/large.stdout.bin').stat().st_size, 9 * 1024**2)
            with self.assertRaises(ValueError):
                transfer.unpack(archive, root / 'collector')
            self.assertFalse((root / 'collector').exists())

    def test_servicing_traversal_and_alias_rejected_before_creation(self):
        for bad in ['..\\escape', 'C:\\escape', '\\\\server\\share', 'logs/raw.bin']:
            with self.subTest(bad=bad), tempfile.TemporaryDirectory() as tmp:
                root = Path(tmp)
                archive = root / 'receipts.zip'
                with zipfile.ZipFile(archive, 'w') as z:
                    z.writestr('response.json', '{}')
                    z.writestr('logs\\raw.bin', b'one')
                    z.writestr(bad, b'two')
                with self.assertRaises(ValueError):
                    transfer.unpack(archive, root / 'output', servicing=True)
                self.assertFalse((root / 'output').exists())

    def test_authority_and_no_guest_execution(self):
        source = Path(s.__file__).read_text()
        self.assertIn('r.load_lock', source)
        self.assertIn('b.path_map', source)
        self.assertIn('b.tools(policy)', source)
        self.assertIn("'guest_servicing': 'NOT RUN'", source)
        self.assertNotIn('VBoxManage', source)
        self.assertNotIn('powershell.exe', source)
        self.assertIn("'readback': 'PASS'", source)


if __name__ == '__main__':
    unittest.main()
