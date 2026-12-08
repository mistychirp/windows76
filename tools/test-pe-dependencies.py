"""Focused read-only scanner tests for failure classes and forwarder chains."""
import importlib.util
from pathlib import Path
import tempfile
import unittest

spec = importlib.util.spec_from_file_location(
    "pe_dependencies", Path(__file__).with_name("pe-dependencies.py"))
scanner = importlib.util.module_from_spec(spec)
spec.loader.exec_module(scanner)


def image(name, exports=(), arch="x64"):
    return {"module": name, "arch": arch,
            "exports": [{"name": name, "ordinal": ordinal, "forwarder": forwarder}
                        for name, ordinal, forwarder in exports]}


class DependencyTests(unittest.TestCase):
    def setUp(self):
        stock = {"modules": [
            image("kernel32.dll", [("GetCurrentProcess", 1, None)]),
            image("wrong.dll", [("Fn", 1, None)], arch="x86"),
            image("unreadable.dll") | {"error": "parse error"},
            image("API-MS-PHYSICAL.DLL", [("Fn", 1, "target.#42")]),
            image("api-ms-wrong.dll", [("Fn", 1, None)], arch="x86"),
            image("api-ms-both.dll", [("Fn", 1, "target.#42")]),
            image("api-ms-duplicate.dll", [("Fn", 1, None)]),
        ], "api_set": {"contracts": {
            "api-ms-example.dll": {"hosts": [
                {"importer": "", "host": "kernel32.dll"},
                {"importer": "some.exe", "host": "missing.dll"},
            ]},
            "api-ms-both.dll": {"hosts": [{"importer": "", "host": "kernel32.dll"}]},
        }}}
        local = [
            image("api-ms-duplicate.dll", [("Fn", 1, None)]),
            image("ext-ms-missing-target.dll", [("Fn", 1, "absent.Fn")]),
            image("cycle-a.dll", [("Fn", 1, "cycle-b.Fn")]),
            image("cycle-b.dll", [("Fn", 1, "cycle-a.Fn")]),
            image("target.dll", [(None, 42, None)]),
            image("proxy.dll", [("Ordinal", 1, "target.#42"),
                                ("Missing", 2, "absent.Fn"),
                                ("Contract", 3, "api-ms-absent.Fn"),
                                ("Broken", 4, "bad"),
                                ("MissingExport", 5, "target.#43"),
                                ("Physical", 6, "api-ms-physical.Fn")]),
        ]
        self.resolver = scanner.Resolver(stock, local, "x64")

    def check(self, module, symbol, status, leaf, importer="client.exe"):
        result = self.resolver.resolve(module, symbol, importer)
        self.assertEqual((result["status"], result["leaf"]), (status, leaf))
        return result

    def test_direct_and_ordinal_gaps(self):
        for module, symbol, status, leaf in [
            ("absent.dll", "Fn", "missing_dll", "missing_dll"),
            ("KERNEL32.dll", "getcurrentprocess", "missing_function", "missing_function"),
            ("kernel32.dll", 100, "missing_ordinal", "missing_ordinal"),
            ("wrong.dll", "Fn", "architecture_mismatch", "architecture_mismatch"),
            ("unreadable.dll", "Fn", "unreadable_module", "unreadable_module"),
            ("kernel32.dll", "GetCurrentProcess", "export_found", "found"),
            ("target", 42, "export_found", "found"),
        ]:
            with self.subTest(module=module, symbol=symbol):
                self.check(module, symbol, status, leaf)
        result = self.check("kernel32.dll", "IsWow64Process2", "provided_by_windows76", "missing_function")
        self.assertEqual(result["windows76"], "w76base.dll!IsWow64Process2")

    def test_forwarders(self):
        result = self.check("cycle-a", "Fn", "unresolved_forwarder", "forwarder_cycle")
        self.assertEqual([hop["module"] for hop in result["chain"]],
                         ["cycle-a.dll", "cycle-b.dll", "cycle-a.dll"])
        result = self.check("proxy", "Ordinal", "export_found", "found")
        self.assertEqual(result["chain"][-1]["symbol"], 42)
        self.check("proxy", "Missing", "unresolved_forwarder", "missing_dll")
        self.check("proxy", "Broken", "unresolved_forwarder", "invalid_forwarder")
        self.check("proxy", "MissingExport", "unresolved_forwarder", "missing_ordinal")
        self.check("proxy", "Contract", "unresolved_api_set", "unresolved_api_set")

    def test_schema_alias_precedence(self):
        self.check("api-ms-example", "GetCurrentProcess", "api_set_candidate", "found")
        self.check("api-ms-example", "GetCurrentProcess", "unresolved_api_set", "missing_dll",
                   importer="some.exe")
        self.check("api-ms-absent", "Fn", "unresolved_api_set", "unresolved_api_set")

    def test_physical_api_set_forwarders(self):
        result = self.check("api-ms-physical", "Fn", "physical_api_set_candidate", "found")
        self.assertEqual(result["chain"][0]["api_set_source"], "physical")
        self.assertEqual(result["chain"][0]["origin"], "stock")
        self.assertEqual(result["chain"][-1]["symbol"], 42)
        indirect = self.check("proxy", "Physical", "physical_api_set_candidate", "found")
        self.assertEqual(indirect["chain"][1]["api_set_source"], "physical")
        self.check("api-ms-physical", "NoSuchExport", "unresolved_api_set", "missing_function")
        self.check("api-ms-wrong", "Fn", "unresolved_api_set", "architecture_mismatch")
        self.check("api-ms-duplicate", "Fn", "unresolved_api_set", "ambiguous_module")
        self.check("ext-ms-missing-target", "Fn", "unresolved_api_set", "missing_dll")
        result = self.check("api-ms-both", "Fn", "ambiguous_api_set", "found")
        self.assertEqual(result["chain"][0]["schema_hosts"][0]["host"], "kernel32.dll")
        self.assertEqual(result["chain"][0]["api_set_source"], "physical")

    def test_malformed_pe_and_schema(self):
        with tempfile.TemporaryDirectory() as work:
            input_path = Path(work) / "malformed.exe"
            for data in (b"MZ", b"not a PE", b"MZ" + b"\xff" * 62):
                with self.subTest(data=data[:4]):
                    input_path.write_bytes(data)
                    result = scanner.read_module(input_path, imports=True)
                    self.assertIn("error", result)
                    self.assertEqual(input_path.read_bytes(), data)
        with self.assertRaisesRegex(ValueError, "exceeds section bounds"):
            scanner.api_schema(b"\x02\0\0\0\x01\0\0\0")
        self.assertEqual(scanner.api_schema(b"\x06\0\0\0")["state"], "unsupported_schema_version")


if __name__ == "__main__":
    unittest.main(verbosity=2)
