"""Owned workload for CPython 3.11.9 on the KB2999226 baseline."""
import ctypes
from ctypes import wintypes
import os
import struct
import sys

bits = struct.calcsize("P") * 8
scratch, expected_exe = sys.argv[2:]
assert sys.version_info[:3] == (3, 11, 9), sys.version
assert bits == int(sys.argv[1]), bits
contract = "api-ms-win-core-path-l1-1-0.dll"
expected_provider = os.path.join(os.path.dirname(expected_exe), contract)
kernel = ctypes.windll.kernel32
kernel.GetModuleHandleW.argtypes = [wintypes.LPCWSTR]
kernel.GetModuleHandleW.restype = wintypes.HMODULE
kernel.GetModuleFileNameW.argtypes = [wintypes.HMODULE, wintypes.LPWSTR, wintypes.DWORD]
kernel.GetModuleFileNameW.restype = wintypes.DWORD
handle = kernel.GetModuleHandleW(contract)
assert handle, "PathCch provider was absent from the process module list"
buffer = ctypes.create_unicode_buffer(32768)
length = kernel.GetModuleFileNameW(handle, buffer, len(buffer))
assert 0 < length < len(buffer), length
provider = buffer.value
print("provider=" + provider, flush=True)
assert os.path.normcase(provider) == os.path.normcase(expected_provider), provider

import codecs
import encodings
import json
import math
from pathlib import Path
import subprocess
import tempfile

assert codecs.lookup("utf-8").name == "utf-8"
assert encodings.__name__ == "encodings"
value = sum(i * i for i in range(10))
assert value == 285 and math.isqrt(81) == 9
assert os.path.normpath(r"C:\base\one\..\leaf") == r"C:\base\leaf"
assert str(Path(r"C:\base") / "leaf") == r"C:\base\leaf"
assert os.path.normcase(sys.executable) == os.path.normcase(expected_exe), sys.executable
assert Path(sys.executable).resolve(strict=True).samefile(expected_exe)
assert os.path.normcase(os.path.abspath("python.exe")) == os.path.normcase(expected_exe)
print("executable=" + sys.executable, flush=True)
payload = {"message": "caf\u00e9 \u03a9", "sum_of_squares": value}
encoded = json.dumps(payload, sort_keys=True, ensure_ascii=False)
assert json.loads(encoded) == payload
with tempfile.TemporaryDirectory(dir=scratch) as temp:
    directory = Path(temp) / "donn\u00e9es"
    directory.mkdir()
    target = directory / "r\u00e9sultat.json"
    target.write_text(encoded, encoding="utf-8")
    assert target.resolve(strict=True).samefile(target)
    assert target.read_bytes() == encoded.encode("utf-8")
    assert json.loads(target.read_text(encoding="utf-8")) == payload
    child = subprocess.run([sys.executable, "-E", "-B", "-c", "print(6 * 7)"],
                           cwd=directory, capture_output=True, text=True, timeout=15, check=True)
    assert child.stdout == "42\n" and not child.stderr
assert not Path(temp).exists()
print(json.dumps({"bits": bits, "version": list(sys.version_info[:3]), "payload": payload,
                  "imports": "PASS", "paths": "PASS", "file_roundtrip": "PASS",
                  "child": int(child.stdout)}, sort_keys=True))
