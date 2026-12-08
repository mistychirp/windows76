"""Owned offline workload for the exact CPython 3.8.10 embed packages."""
import codecs
import encodings
import json
import math
import os
from pathlib import Path
import struct
import subprocess
import sys
import tempfile

bits = struct.calcsize("P") * 8
assert sys.version_info[:3] == (3, 8, 10)
assert bits == int(sys.argv[1])
assert codecs.lookup("utf-8").name == "utf-8"
assert encodings.__name__ == "encodings"
value = sum(i * i for i in range(10))
assert value == 285 and math.isqrt(81) == 9
assert os.path.normpath(r"C:\base\one\..\leaf") == r"C:\base\leaf"
assert str(Path(r"C:\base") / "leaf") == r"C:\base\leaf"
payload = {"message": "caf\u00e9 \u03a9", "sum_of_squares": value}
encoded = json.dumps(payload, sort_keys=True, ensure_ascii=False)
assert json.loads(encoded) == payload
with tempfile.TemporaryDirectory(dir=os.getcwd()) as temp:
    directory = Path(temp) / "donn\u00e9es"
    directory.mkdir()
    target = directory / "r\u00e9sultat.json"
    target.write_text(encoded, encoding="utf-8")
    assert target.read_bytes() == encoded.encode("utf-8")
    assert json.loads(target.read_text(encoding="utf-8")) == payload
assert not Path(temp).exists()
child = subprocess.run([sys.executable, "-B", "-c", "print(6 * 7)"],
                       capture_output=True, text=True, timeout=15, check=True)
assert child.stdout == "42\n" and not child.stderr
print(json.dumps({"bits": bits, "version": list(sys.version_info[:3]), "payload": payload,
                  "imports": "PASS", "paths": "PASS", "file_roundtrip": "PASS",
                  "child": int(child.stdout)}, sort_keys=True))
