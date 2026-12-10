"""Compare the source-built editor with the pinned vendor PE and Win7 catalogs."""
import argparse
import hashlib
from importlib import import_module
import json
from pathlib import Path
import xml.etree.ElementTree as ET

import pefile

scanner = import_module("pe-dependencies")
VENDOR_PIN = "2eb210e12403b121eb5bd02aaf10e5bcd816d82abad13e785e23c7be245843a6"
STOCK_PIN = "d3c09f211be28ab51bb1339a8a0158f4054089e004521a8678aee8c8261c3beb"
COMCTL_PIN = "31626b41f196a331cf67bf959c3a1424934bf4b8b0ae197e7edc833e4353ed0d"
DPI_NAMES = ("GetDpiForSystem", "GetDpiForWindow", "GetSystemMetricsForDpi",
             "AdjustWindowRectExForDpi")


def check_pin(data, pin, label):
    if hashlib.sha256(data).hexdigest() != pin:
        raise SystemExit(f"{label} SHA-256 differs from the accepted input")


def element(node):
    return [node.tag, sorted(node.attrib.items()), (node.text or "").strip(),
            sorted(map(element, node), key=repr)]


def inspect(path):
    record = scanner.read_module(path, imports=True)
    if record.get("arch") != "x64" or "error" in record:
        raise SystemExit(f"Cannot inspect AMD64 PE {path}: {record}")
    data = path.read_bytes()
    pe = pefile.PE(data=data, fast_load=True)
    pe.parse_data_directories(directories=[2])
    if not hasattr(pe, "DIRECTORY_ENTRY_RESOURCE"):
        raise SystemExit(f"Cannot find manifest resources in {path}")
    manifests = [
        pe.get_data(lang.data.struct.OffsetToData, lang.data.struct.Size)
        for group in pe.DIRECTORY_ENTRY_RESOURCE.entries if group.id == 24
        for name in group.directory.entries if name.id == 1
        for lang in name.directory.entries
    ]
    if len(manifests) != 1:
        raise SystemExit(f"Expected one executable manifest in {path}")
    header = pe.OPTIONAL_HEADER
    version = pe.VS_FIXEDFILEINFO[0]
    record.update(timestamp=pe.FILE_HEADER.TimeDateStamp, dll_characteristics=header.DllCharacteristics,
                  optional_magic=header.Magic, bytes=len(data),
                  file_version=[version.FileVersionMS >> 16, version.FileVersionMS & 0xFFFF,
                                version.FileVersionLS >> 16, version.FileVersionLS & 0xFFFF],
                  linker_version=[header.MajorLinkerVersion, header.MinorLinkerVersion],
                  authenticode_directory_size=header.DATA_DIRECTORY[4].Size,
                  manifest=element(ET.fromstring(manifests[0].rstrip(b"\0"))),
                  dpi_name_strings=[name for name in DPI_NAMES if name.encode() + b"\0" in data])
    return record


def outcome(record, resolver):
    return [
        row | resolver.resolve(row["requested"], row["symbol"], record["module"])
        for row in record["imports"]
    ]


def imports(record):
    return {(r["kind"], r["requested"], scanner.symbol_text(r["symbol"]))
            for r in record["imports"]}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("source_pe", "vendor_pe", "stock_catalog", "stock_comctl_v6"):
        parser.add_argument(name, type=Path)
    args = parser.parse_args()
    stock_bytes = args.stock_catalog.read_bytes()
    check_pin(stock_bytes, STOCK_PIN, "January 2020 AMD64 catalog")
    check_pin(args.vendor_pe.read_bytes(), VENDOR_PIN, "vendor Notepad++")
    check_pin(args.stock_comctl_v6.read_bytes(), COMCTL_PIN, "AMD64 WinSxS Common Controls v6")
    stock = json.loads(stock_bytes)
    activated = stock | {
        "modules": [m for m in stock["modules"] if m["module"].lower() != "comctl32.dll"]
        + [scanner.read_module(args.stock_comctl_v6)]
    }
    flat = scanner.Resolver(stock, [], "x64")
    side_by_side = scanner.Resolver(activated, [], "x64")
    source, vendor = inspect(args.source_pe), inspect(args.vendor_pe)
    print(json.dumps({
        "source": source, "vendor": vendor,
        "source_flat": outcome(source, flat), "vendor_flat": outcome(vendor, flat),
        "source_v6": outcome(source, side_by_side), "vendor_v6": outcome(vendor, side_by_side),
        "manifest_matches_vendor": source["manifest"] == vendor["manifest"],
        "source_only_imports": sorted(imports(source) - imports(vendor)),
        "vendor_only_imports": sorted(imports(vendor) - imports(source)),
    }, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
