#!/usr/bin/env python3
"""Observe T460p candidate INFs and hash artifacts; does not admit/install drivers."""
import argparse
import hashlib
import json
from pathlib import Path


CANDIDATES = {
    "usb-xhc": ("r07iu06w-extracted/code$GetExtractPath$/Drivers/Win7/x64/iusb3xhc.inf",
                "PCI\\VEN_8086&DEV_A12F&REV_31"),
    "usb-hub": ("r07iu06w-extracted/code$GetExtractPath$/Drivers/Win7/x64/iusb3hub.inf",
                "IUSB3\\ROOT_HUB30"),
    "ahci": ("r07ir04w-extracted/code$GetExtractPath$/x64/iaAHCIC.inf",
             "PCI\\VEN_8086&DEV_A103&CC_0106"),
    "intel-standalone": ("r07i624w-extracted/app/Graphics/igdlh64.inf",
                         "PCI\\VEN_8086&DEV_191B&SUBSYS_505017AA"),
    "intel-optimus": ("r02d940w-extracted/code$GetExtractPath$/Intel/Graphics/igdlh64.inf",
                      "PCI\\VEN_8086&DEV_191B&SUBSYS_505017AA"),
    "nvidia": ("r02d940w-extracted/code$GetExtractPath$/nVidia/Display.Driver/nvlt.inf",
               "PCI\\VEN_10DE&DEV_134D&SUBSYS_505017AA"),
}


def inspect(path, hardware_id):
    raw = path.read_bytes()
    source = raw.decode("utf-16") if raw.startswith((b"\xff\xfe", b"\xfe\xff")) else raw.decode("cp1252")
    section = ""
    observations = []
    for number, line in enumerate(source.splitlines(), 1):
        stripped = line.strip()
        if stripped.startswith("[") and stripped.endswith("]"):
            section = stripped[1:-1]
        if (hardware_id.casefold() in line.casefold() or section.casefold() == "manufacturer"
                or stripped.casefold().startswith(("driverver", "catalogfile", "addservice",
                    "servicebinary", "starttype", "loadordergroup", "dependencies", "include", "needs"))):
            observations.append({"line": number, "section": section, "text": line})
    return {"sha256": hashlib.sha256(raw).hexdigest(), "hardware_id_query": hardware_id,
            "observations": observations,
            "scope": "Text observations only; no automatic INF applicability or signature verdict."}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path, help="retained admission directory, outside source/tools")
    parser.add_argument("output", type=Path, help="new JSON file; refuses overwrite")
    args = parser.parse_args()
    results = {}
    for name, (relative, hardware_id) in CANDIDATES.items():
        results[name] = {"path": relative, **inspect(args.root / relative, hardware_id)}
    hashes = {}
    for path in sorted(args.root.rglob("*")):
        if path.is_file() and path.suffix.casefold() in (".exe", ".inf", ".cat", ".sys"):
            hashes[str(path.relative_to(args.root))] = hashlib.sha256(path.read_bytes()).hexdigest()
    with args.output.open("x") as stream:
        json.dump({"schema": 1, "infs": results, "artifact_sha256": hashes}, stream, indent=2)
        stream.write("\n")


if __name__ == "__main__":
    main()
