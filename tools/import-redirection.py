"""Inspect and redirect pinned Windows76 static-import fixtures."""
import argparse
import hashlib
from pathlib import Path
import re
import struct

MACHINES = {"x86": 0x014C, "x64": 0x8664}
FORWARDERS = {
    "ExitProcess": "KERNEL32.ExitProcess",
    "GetCurrentProcess": "KERNEL32.GetCurrentProcess",
    "IsWow64Process2": "w76base.IsWow64Process2",
}
STOCK = b"KERNEL32.dll"
PROXY = b"w76proxy.dll"


def require(condition, message):
    if not condition:
        raise ValueError(message)


class PE:
    def __init__(self, data, arch):
        self.data = data
        require(data[:2] == b"MZ", "missing DOS header")
        pe, = self.unpack("<I", 0x3C)
        require(pe >= 64 and self.read(pe, 4) == b"PE\0\0", "missing PE signature")
        machine, count, _, _, _, opt_size, self.flags = self.unpack("<HHIIIHH", pe + 4)
        require(machine == MACHINES[arch] and 0 < count <= 96, "machine or section count")
        opt = pe + 24
        wide = arch == "x64"
        directory = 112 if wide else 96
        require(opt_size == directory + 16 * 8, "optional header size")
        magic, = self.unpack("<H", opt)
        require(magic == (0x20B if wide else 0x10B), "PE32/PE32+ mismatch")
        self.thunk = "<Q" if wide else "<I"
        image_size, headers = self.unpack("<II", opt + 56)
        require(self.unpack("<I", opt + directory - 4) == (16,), "directory count")
        self.dirs = [self.unpack("<II", opt + directory + n * 8) for n in range(16)]
        table = opt + opt_size
        require(table + count * 40 <= headers <= len(data), "section table bounds")
        self.sections = []
        raw_ranges = [(0, headers)]
        virtual_ranges = [(0, headers)]
        for n in range(count):
            size, rva, raw_size, raw = self.unpack("<IIII", table + n * 40 + 8)
            extent = max(size, raw_size)
            require(headers <= rva <= rva + extent <= image_size, "section RVA bounds")
            require(all(rva >= end or rva + extent <= start
                        for start, end in virtual_ranges), "overlapping virtual sections")
            virtual_ranges.append((rva, rva + extent))
            if raw_size:
                require(headers <= raw <= raw + raw_size <= len(data), "section file bounds")
                require(all(raw >= end or raw + raw_size <= start
                            for start, end in raw_ranges), "overlapping raw sections")
                raw_ranges.append((raw, raw + raw_size))
                self.sections.append((rva, min(size, raw_size), raw))

    def read(self, offset, size):
        require(0 <= offset <= offset + size <= len(self.data), "file offset out of bounds")
        return self.data[offset:offset + size]

    def unpack(self, fmt, offset):
        return struct.unpack(fmt, self.read(offset, struct.calcsize(fmt)))

    def locate(self, rva, size):
        for start, length, raw in self.sections:
            if start <= rva < start + length and rva + size <= start + length:
                delta = rva - start
                return raw + delta, length - delta
        raise ValueError(f"unmapped RVA range {rva:#x}+{size:#x}")

    def at(self, fmt, rva):
        offset, _ = self.locate(rva, struct.calcsize(fmt))
        return self.unpack(fmt, offset)

    def string(self, rva, limit=256):
        offset, available = self.locate(rva, 1)
        end = self.data.find(b"\0", offset, offset + min(available, limit))
        require(end > offset, "empty or unterminated PE string")
        return self.data[offset:end].decode("ascii")

    def thunk_names(self, lookup, iat):
        width = struct.calcsize(self.thunk)
        for n in range(64):
            value, = self.at(self.thunk, lookup + n * width)
            require(self.at(self.thunk, iat + n * width) == (value,), "bound or mismatched IAT")
            if not value:
                return
            require(value <= 0xFFFFFFFF and value < 1 << (width * 8 - 1), "ordinal import")
            self.locate(value, 3)
            yield self.string(value + 2)
        raise ValueError("unterminated or oversized thunk table")

    def imports(self):
        rva, size = self.dirs[1]
        if (rva, size) == (0, 0):
            return
        require(size >= 20, "invalid import directory")
        self.locate(rva, size)
        for offset in range(0, size - 19, 20):
            lookup, stamp, chain, name, iat = self.at("<IIIII", rva + offset)
            if not any((lookup, stamp, chain, name, iat)):
                return
            require(lookup and iat and not stamp and not chain, "unsupported import descriptor")
            yield name, self.string(name), tuple(self.thunk_names(lookup, iat))
        raise ValueError("missing import descriptor terminator")

    def exports(self):
        rva, size = self.dirs[0]
        require(self.flags & 0x2000 and size >= 40, "missing DLL export directory")
        self.locate(rva, size)
        dll_name, _, count, names, eat, npt, ords = self.at("<7I", rva + 12)
        require(0 < count == names <= 64, "unnamed or oversized export table")
        exports = {}
        indexes = set()
        for n in range(names):
            name = self.string(self.at("<I", npt + n * 4)[0])
            index, = self.at("<H", ords + n * 2)
            require(index < count and index not in indexes and name not in exports,
                    "invalid export name or ordinal")
            indexes.add(index)
            target, = self.at("<I", eat + index * 4)
            self.locate(target, 1)
            exports[name] = self.string(target, rva + size - target) if rva <= target < rva + size else None
        return self.string(dll_name), exports


def fixture_imports(pe, multi):
    require(not pe.flags & 0x2000 and not any(pe.dirs[n] != (0, 0)
            for n in (0, 4, 11, 13, 14)), "unsupported fixture directories")
    imports = tuple(pe.imports())
    (target,) = (index for index, (_, dll, _) in enumerate(imports) if dll.encode() == STOCK)
    rva, _, names = imports[target]
    require(sum(name_rva == rva for name_rva, _, _ in imports) == 1, "shared DLL name RVA")
    require(len(names) == len(set(names)), "duplicate target import")
    if multi:
        unrelated = sorted(dll.lower() for index, (_, dll, _) in enumerate(imports) if index != target)
        require(unrelated == ["msvcrt.dll", "user32.dll"], "unexpected non-target descriptors")
        require("IsWow64Process2" in names and len(names) > 1, "unexpected Kernel32 import set")
        require(all(re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*", name) for name in names),
                "unsupported export name")
        forwarders = {name: FORWARDERS.get(name, f"KERNEL32.{name}") for name in sorted(names)}
    else:
        require(len(imports) == 1 and set(names) == FORWARDERS.keys(), "unexpected fixture imports")
        forwarders = FORWARDERS
    return imports, target, forwarders


def validate_proxy(directory, arch, forwarders):
    proxy = PE((directory / "w76proxy.dll").read_bytes(), arch)
    require(not tuple(proxy.imports()) and proxy.dirs[13] == (0, 0)
            and proxy.exports() == (PROXY.decode(), forwarders), "unexpected proxy exports or dependencies")
    base = PE((directory / "w76base.dll").read_bytes(), arch)
    require(base.exports() == ("w76base.dll", {"IsWow64Process2": None}), "unexpected w76base export")


def redirect(directory, arch, multi=False, emit_def=False):
    data = (directory / "original.exe").read_bytes()
    digest = hashlib.sha256(data).hexdigest()
    pin_file = "multi-import-fixtures.sha256" if multi else "import-fixtures.sha256"
    pin = Path(__file__).with_name(pin_file).read_text().splitlines()
    require(f"{digest}  {arch}/original.exe" in pin, "input is not a pinned owned fixture")
    pe = PE(data, arch)
    imports, target, forwarders = fixture_imports(pe, multi)
    if emit_def:
        print("LIBRARY w76proxy.dll\nEXPORTS")
        for name, forwarder in forwarders.items():
            print(f"    {name}={forwarder}")
        return
    validate_proxy(directory, arch, forwarders)
    require(len(STOCK) == len(PROXY), "replacement length")
    name_rva, _, names = imports[target]
    offset, _ = pe.locate(name_rva, len(STOCK) + 1)
    output = data[:offset] + PROXY + data[offset + len(STOCK):]
    expected = imports[:target] + ((name_rva, PROXY.decode(), names),) + imports[target + 1:]
    require(tuple(PE(output, arch).imports()) == expected, "redirected import table mismatch")
    with (directory / "redirected.exe").open("xb") as dest:
        dest.write(output)
    print(f"{arch} PASS imports={','.join(names)} name_offset={offset:#x} sha256={digest}")


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--multi", action="store_true", help="select the CRT-linked fixture pins")
    cli.add_argument("--emit-def", action="store_true", help="print the selected fixture's proxy definition")
    cli.add_argument("arch", choices=MACHINES)
    cli.add_argument("directory", type=Path)
    args = cli.parse_args()
    try:
        redirect(args.directory, args.arch, args.multi, args.emit_def)
    except (OSError, ValueError) as error:
        cli.exit(1, f"FAIL {error}\n")
