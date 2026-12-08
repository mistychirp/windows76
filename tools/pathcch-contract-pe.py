"""Inspect the owned PathCch binding fixtures and providers."""
import argparse
from pathlib import Path

import pefile

CONTRACT = b"api-ms-win-core-path-l1-1-0.dll"
NAMES = {b"PathCchCombineEx", b"PathCchFindExtension", b"PathCchSkipRoot"}
MACHINES = {"x86": (0x14C, 0x10B), "x64": (0x8664, 0x20B)}


def require(condition, reason):
    if not condition:
        raise ValueError(reason)


def parse(data, arch, *, dll):
    pe = pefile.PE(data=data, fast_load=True)
    require((pe.FILE_HEADER.Machine, pe.OPTIONAL_HEADER.Magic) == MACHINES[arch],
            "Unexpected machine or optional header")
    require(bool(pe.FILE_HEADER.Characteristics & 0x2000) == dll, "Unexpected image type")
    pe.parse_data_directories(directories=[0, 1, 4, 11, 12, 13])
    return pe


def inspect_fixture(data, arch, name=CONTRACT):
    pe = parse(data, arch, dll=False)
    require(not pe.get_warnings(), "Malformed or unsupported fixture table")
    for slot in (4, 11, 13, 14):
        directory = pe.OPTIONAL_HEADER.DATA_DIRECTORY[slot]
        require(not (directory.VirtualAddress or directory.Size),
                "Unsupported security, bound, delay or managed directory")
    descriptors = pe.DIRECTORY_ENTRY_IMPORT
    require(sorted(entry.dll.lower() for entry in descriptors) == sorted(
        [name, b"kernel32.dll", b"msvcrt.dll"]), "Unexpected import descriptor set")
    target = next(entry for entry in descriptors if entry.dll == name)
    require(not (target.struct.TimeDateStamp or target.struct.ForwarderChain),
            "Unsupported bound import descriptor")
    require(len(target.imports) == len(NAMES) and
            {symbol.name for symbol in target.imports if not symbol.import_by_ordinal} == NAMES,
            "Unexpected contract symbols")
    return pe, target


def inspect_provider(data, arch):
    pe = parse(data, arch, dll=True)
    exports = pe.DIRECTORY_ENTRY_EXPORT.symbols
    require(len(exports) == len(NAMES) and
            {entry.name for entry in exports if entry.forwarder is None} == NAMES,
            "Unexpected provider exports")


def inspect(media):
    for arch in MACHINES:
        directory = media / arch
        original = (directory / "stock/fixture.exe").read_bytes()
        inspect_fixture(original, arch)
        require(not (directory / "stock" / CONTRACT.decode()).exists(), "Stock provider present")
        require((directory / "direct/fixture.exe").read_bytes() == original, "Direct fixture differs")
        inspect_provider((directory / "direct" / CONTRACT.decode()).read_bytes(), arch)
        print(f"{arch} exact PathCch imports and provider exports PASS")


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("action", choices=("inspect",))
    cli.add_argument("media", type=Path)
    args = cli.parse_args()
    try:
        inspect(args.media)
    except (OSError, ValueError, pefile.PEFormatError) as error:
        cli.exit(1, f"FAIL {error}\n")
