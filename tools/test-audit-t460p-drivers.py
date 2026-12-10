#!/usr/bin/env python3
"""Synthetic tests; no driver payload or host inventory required."""
import importlib.util
from pathlib import Path
import tempfile
import unittest

spec = importlib.util.spec_from_file_location("audit", Path(__file__).with_name("audit-t460p-drivers.py"))
audit = importlib.util.module_from_spec(spec)
spec.loader.exec_module(audit)


class AuditTests(unittest.TestCase):
    def test_encodings_and_section_context(self):
        for encoding in ("utf-16", "cp1252"):
            with self.subTest(encoding=encoding), tempfile.TemporaryDirectory() as tmp:
                path = Path(tmp) / "test.inf"
                path.write_bytes(('[Version]\nDriverVer=01/01/2020,1.2.3.4\n'
                                  '[Manufacturer]\n%M%=Models,NTamd64.6.1\n'
                                  '[Models.NTamd64.6.1]\n%Device%=Install, PCI\\VEN_8086&DEV_A12F&REV_31\n'
                                  '[Install.Services]\nAddService=example,2,Service\n').encode(encoding))
                report = audit.inspect(path, 'PCI\\VEN_8086&DEV_A12F&REV_31')
                matches = [r for r in report['observations'] if 'DEV_A12F' in r['text']]
                self.assertEqual(matches[0]['section'], 'Models.NTamd64.6.1')
                self.assertEqual(matches[0]['line'], 6)
                self.assertEqual(len(report['sha256']), 64)
                self.assertNotIn('PASS', report['scope'])


if __name__ == '__main__':
    unittest.main()
