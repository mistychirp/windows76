"""Materialize paired 3.11.9 application directories from pinned inputs."""
import hashlib
import importlib.util
from pathlib import Path
import shutil
import sys

import pefile

spec = importlib.util.spec_from_file_location("extractor", Path(__file__).with_name("extract-cpython-inventory.py"))
extractor = importlib.util.module_from_spec(spec)
spec.loader.exec_module(extractor)

CONTRACT = b"api-ms-win-core-path-l1-1-0.dll"
NAMES = {b"PathCchCombineEx", b"PathCchFindExtension", b"PathCchSkipRoot"}
PROVIDERS = {
    "x86": ("win32", 0x14C, 0x10B, "e07931aaaef83b02f591c2bfe42d218cfbd1ffdac0bebef7b5faab85c427a6a9"),
    "x64": ("amd64", 0x8664, 0x20B, "c0596bdffefd3f6dbc953fc3e3a4784ac74be0bf1c3a8daf573f07d10ee62cc5"),
}


def require(condition, reason):
    if not condition:
        raise ValueError(reason)


def verify_pe(data, machine, magic):
    pe = pefile.PE(data=data, fast_load=True)
    require((pe.FILE_HEADER.Machine, pe.OPTIONAL_HEADER.Magic) == (machine, magic), "wrong PE machine")
    pe.parse_data_directories(directories=[0, 1, 13])
    require(not getattr(pe, "DIRECTORY_ENTRY_DELAY_IMPORT", ()), "unexpected delay imports")
    return pe


def prepare(downloads, media):
    for arch, (tag, machine, magic, pin) in PROVIDERS.items():
        negative, positive = (media / arch / variant for variant in ("negative", "positive"))
        extractor.extract(downloads / f"python-3.11.9-embed-{tag}.zip", negative)
        name = CONTRACT.decode()
        require(not (negative / name).exists(), "unexpected provider in archive")
        verify_pe((negative / "python.exe").read_bytes(), machine, magic)
        python = verify_pe((negative / "python311.dll").read_bytes(), machine, magic)
        contract, = (entry for entry in python.DIRECTORY_ENTRY_IMPORT if entry.dll.lower() == CONTRACT)
        require(len(contract.imports) == 3 and {item.name for item in contract.imports} == NAMES,
                "unexpected CPython PathCch imports")
        provider = (Path("build/m2/pathcch-parity/media") / arch / "w76path.dll").read_bytes()
        require(hashlib.sha256(provider).hexdigest() == pin, "PathCch parity pin mismatch")
        pe = verify_pe(provider, machine, magic)
        require(pe.FILE_HEADER.Characteristics & 0x2000, "provider is not a DLL")
        exports = pe.DIRECTORY_ENTRY_EXPORT.symbols
        require(len(exports) == 3 and {entry.name for entry in exports if not entry.forwarder} == NAMES,
                "unexpected provider exports")
        imports = {entry.dll.lower(): {item.name for item in entry.imports}
                   for entry in pe.DIRECTORY_ENTRY_IMPORT}
        require(imports == {b"kernel32.dll": {b"GetProcessHeap", b"HeapAlloc", b"HeapFree"}},
                "unexpected provider dependencies")
        shutil.copytree(negative, positive)
        with (positive / name).open("xb") as file:
            file.write(provider)
        members = sorted(negative.iterdir())
        require(all(file.read_bytes() == (positive / file.name).read_bytes() for file in members),
                "application directory mismatch")
        require({file.name for file in positive.iterdir()} == {file.name for file in members} | {name},
                "unexpected positive directory entries")
        print(f"{arch} {len(members)} original files identical; exact parity provider verified")


if __name__ == "__main__":
    prepare(*map(Path, sys.argv[1:]))
