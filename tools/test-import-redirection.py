"""Regression and rejection checks using the owned CRT-linked build artifacts."""
import importlib.util
from pathlib import Path
import shutil
import struct
import sys
import tempfile
import unittest

spec = importlib.util.spec_from_file_location(
    "import_redirection", Path(__file__).with_name("import-redirection.py"))
editor = importlib.util.module_from_spec(spec)
spec.loader.exec_module(editor)


def patched(data, fmt, offset, value):
    copy = bytearray(data)
    struct.pack_into(fmt, copy, offset, value)
    return bytes(copy)


class FixtureTests(unittest.TestCase):
    def cases(self):
        for arch in editor.MACHINES:
            source = MEDIA / arch
            yield arch, source, (source / "original.exe").read_bytes()

    def test_redirected_and_legacy_imports(self):
        for arch, source, data in self.cases():
            with self.subTest(arch=arch):
                pe = editor.PE(data, arch)
                imports, target, _ = editor.fixture_imports(pe, multi=True)
                name_rva, _, names = imports[target]
                offset, _ = pe.locate(name_rva, len(editor.STOCK) + 1)
                result = (source / "redirected.exe").read_bytes()
                self.assertEqual(result, data[:offset] + editor.PROXY + data[offset + len(editor.STOCK):])
                expected = imports[:target] + ((name_rva, "w76proxy.dll", names),) + imports[target + 1:]
                self.assertEqual(tuple(editor.PE(result, arch).imports()), expected)
                legacy = tuple(editor.PE((source / "legacy.exe").read_bytes(), arch).imports())
                self.assertEqual({dll.lower() for _, dll, _ in legacy},
                                 {"kernel32.dll", "msvcrt.dll", "user32.dll"})
                self.assertFalse(any("IsWow64Process2" in names for _, _, names in legacy))

    def test_malformed_headers_and_sections(self):
        for arch, _, data in self.cases():
            pe, = struct.unpack_from("<I", data, 0x3c)
            opt_size, = struct.unpack_from("<H", data, pe + 20)
            raw_offset_field = pe + 24 + opt_size + 20
            for label, blob, reason in (
                ("truncated", data[:64], "file offset"),
                ("invalid e_lfanew", patched(data, "<I", 0x3c, 0xffffffff), "file offset"),
                ("out of file section", patched(data, "<I", raw_offset_field, 0xffffffff), "section file bounds"),
            ):
                with self.subTest(arch=arch, case=label), self.assertRaisesRegex(ValueError, reason):
                    editor.PE(blob, arch)
            other = "x64" if arch == "x86" else "x86"
            with self.subTest(arch=arch), self.assertRaisesRegex(ValueError, "machine"):
                editor.PE(data, other)

    def test_invalid_rva_ordinal_and_delay_imports(self):
        for arch, _, data in self.cases():
            pe = editor.PE(data, arch)
            directory, _ = pe.dirs[1]
            desc, _ = pe.locate(directory, 20)
            lookup, _, _, _, iat = pe.unpack("<IIIII", desc)
            width = struct.calcsize(pe.thunk)
            lookup_offset, _ = pe.locate(lookup, width)
            iat_offset, _ = pe.locate(iat, width)
            ordinal = 1 << (width * 8 - 1) | 1
            invalid_rva = patched(data, "<I", desc + 12, 0xffffffff)
            ordinal_input = patched(patched(data, pe.thunk, lookup_offset, ordinal),
                                    pe.thunk, iat_offset, ordinal)
            for blob, reason in ((invalid_rva, "unmapped RVA"), (ordinal_input, "ordinal import")):
                with self.subTest(arch=arch, reason=reason), self.assertRaisesRegex(ValueError, reason):
                    tuple(editor.PE(blob, arch).imports())
            opt = pe.unpack("<I", 0x3c)[0] + 24
            delay_offset = opt + (112 if arch == "x64" else 96) + 13 * 8
            delayed = patched(patched(data, "<I", delay_offset, directory), "<I", delay_offset + 4, 20)
            with self.subTest(arch=arch), self.assertRaisesRegex(ValueError, "unsupported fixture directories"):
                editor.fixture_imports(editor.PE(delayed, arch), multi=True)

    def test_rewrite_rejects_altered_fixture_and_proxy(self):
        for arch, source, data in self.cases():
            with self.subTest(arch=arch), tempfile.TemporaryDirectory() as work:
                directory = Path(work)
                original = directory / "original.exe"
                proxy = directory / "w76proxy.dll"
                output = directory / "redirected.exe"
                original.write_bytes(data + b"\0")
                with self.assertRaisesRegex(ValueError, "not a pinned owned fixture"):
                    editor.redirect(directory, arch, multi=True)
                self.assertFalse(output.exists())
                original.write_bytes(data)
                with self.assertRaisesRegex(ValueError, "not a pinned owned fixture"):
                    editor.redirect(directory, arch)
                proxy_bytes = (source / proxy.name).read_bytes()
                proxy.write_bytes(proxy_bytes.replace(b"KERNEL32.Sleep\0", b"KERNEL32.Sleex\0"))
                with self.assertRaisesRegex(ValueError, "unexpected proxy"):
                    editor.redirect(directory, arch, multi=True)
                self.assertFalse(output.exists())
                other = "x64" if arch == "x86" else "x86"
                shutil.copyfile(MEDIA / other / proxy.name, proxy)
                with self.assertRaisesRegex(ValueError, "machine"):
                    editor.redirect(directory, arch, multi=True)
                self.assertFalse(output.exists())
                self.assertEqual(original.read_bytes(), data)

    def test_existing_output_cannot_change_original(self):
        for arch, source, data in self.cases():
            with self.subTest(arch=arch), tempfile.TemporaryDirectory() as work:
                directory = Path(work)
                for name in ("original.exe", "w76proxy.dll", "w76base.dll"):
                    shutil.copyfile(source / name, directory / name)
                original = directory / "original.exe"
                (directory / "redirected.exe").hardlink_to(original)
                with self.assertRaises(FileExistsError):
                    editor.redirect(directory, arch, multi=True)
                self.assertEqual(original.read_bytes(), data)


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit("Usage: python3 -B tools/test-import-redirection.py PATH/TO/media")
    MEDIA = Path(sys.argv[1])
    unittest.main(argv=[sys.argv[0]], verbosity=2)
