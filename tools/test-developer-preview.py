#!/usr/bin/env python3
"""Synthetic assembler and manifest tests; never executes bundled apps."""
import argparse
import importlib.util
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

spec = importlib.util.spec_from_file_location('preview', Path(__file__).with_name('prepare-developer-preview.py'))
preview = importlib.util.module_from_spec(spec)
spec.loader.exec_module(preview)


class PreviewTests(unittest.TestCase):
    def test_manifest_deterministic(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root/'a.txt').write_bytes(b'hello')
            first = preview.manifest(root)
            (root/'SHA256SUMS').write_text(first)
            self.assertEqual(preview.manifest(root), first)
            (root/'a.txt').write_bytes(b'changed')
            self.assertNotEqual(preview.manifest(root), first)

    def test_manifest_rejects_symlink(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root/'link').symlink_to('/etc/passwd')
            with self.assertRaises(ValueError):
                preview.manifest(root)

    def test_input_failure_creates_no_output(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            args = argparse.Namespace(downloads=root, providers=root, editor=root/'editor', source=root/'source', output=root/'new')
            with self.assertRaises(OSError):
                preview.prepare(args)
            self.assertFalse(args.output.exists())

    def test_existing_output_refused(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            args = argparse.Namespace(downloads=root, providers=root, editor=root/'editor', source=root/'source', output=root)
            with patch.object(preview, 'pinned'):
                with self.assertRaises(FileExistsError):
                    preview.prepare(args)
            self.assertEqual(list(root.iterdir()), [])

    def test_synthetic_assembly(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            providers = root/'providers'
            for arch in ('x86','x64'):
                (providers/arch).mkdir(parents=True)
                (providers/arch/'w76path.dll').write_bytes(b'synthetic not executable')
            (root/'editor').write_bytes(b'synthetic not executable')
            (root/'source').write_bytes(b'synthetic source')
            args = argparse.Namespace(downloads=root, providers=providers, editor=root/'editor', source=root/'source', output=root/'new')
            def extract(archive, output):
                output.mkdir()
                (output/'python.exe').write_bytes(b'synthetic not executable')
            with patch.object(preview,'pinned'), patch.object(preview.extractor,'extract',side_effect=extract):
                preview.prepare(args)
            self.assertEqual((args.output/'SHA256SUMS').read_text(), preview.manifest(args.output))
            self.assertFalse(list(args.output.rglob('w76dpi.dll')))
            self.assertTrue((args.output/'Apps/Python-x64/api-ms-win-core-path-l1-1-0.dll').exists())


if __name__ == '__main__':
    unittest.main()
