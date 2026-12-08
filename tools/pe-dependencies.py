"""Inventory PE dependencies using read-only file and catalog access."""
import argparse
from collections import Counter, defaultdict
import csv
import hashlib
import json
from pathlib import Path
import struct
import sys

import pefile

ARCH = {0x014C: ("x86", 0x10B), 0x8664: ("x64", 0x20B)}
SUFFIXES = {".exe", ".dll", ".pyd", ".sys", ".cpl", ".drv", ".ocx"}
WINDOWS76 = {("kernel32.dll", "IsWow64Process2"): "w76base.dll!IsWow64Process2"}
MODE = "static only; runtime loading, dynamic imports and API behavior are untested"


def dump(path, data):
    with path.open("x", encoding="utf-8", newline="\n") as dest:
        json.dump(data, dest, sort_keys=True, indent=2, ensure_ascii=True)
        dest.write("\n")


def text(value):
    return value.decode("ascii") if value is not None else None


def api_schema(data):
    """Decode bounded Windows 7 schema v2 entries from the .apiset section."""
    def words(fmt, offset):
        if not 0 <= offset <= len(data) - struct.calcsize(fmt):
            raise ValueError("API-set table offset out of range")
        return struct.unpack_from(fmt, data, offset)

    def string(offset, size):
        if not size:
            return ""
        if size % 2 or offset + size > len(data):
            raise ValueError("invalid API-set string")
        return data[offset:offset + size].decode("utf-16le")

    version, = words("<I", 0)
    metadata = {"version": version, "section_sha256": hashlib.sha256(data).hexdigest(),
                "state": "unsupported_schema_version", "contracts": {}}
    if version != 2:
        return metadata
    count, = words("<I", 4)
    if count > (len(data) - 8) // 12:
        raise ValueError("API-set namespace exceeds section bounds")
    contracts = {}
    for index in range(count):
        name, length, values = words("<III", 8 + 12 * index)
        stored_name = string(name, length)
        contract = stored_name.lower()
        if not contract.startswith(("api-", "ext-")):
            contract = "api-" + contract
        contract = contract.removesuffix(".dll") + ".dll"
        hosts, = words("<I", values)
        if hosts > (len(data) - values - 4) // 16 or contract in contracts:
            raise ValueError("invalid API-set host array or duplicate contract")
        entries = []
        for n in range(hosts):
            alias, alias_length, host, host_length = words("<IIII", values + 4 + 16 * n)
            entries.append({"importer": string(alias, alias_length),
                            "host": string(host, host_length)})
        contracts[contract] = {"schema_name": stored_name, "hosts": entries}
    metadata.update(state="decoded_v2", contracts=contracts)
    return metadata


def read_module(path, imports=False):
    data = path.read_bytes()
    record = {"module": path.name, "sha256": hashlib.sha256(data).hexdigest()}
    try:
        pe = pefile.PE(data=data, fast_load=True)
        machine = pe.FILE_HEADER.Machine
        record["machine"] = f"0x{machine:04x}"
        architecture, magic = ARCH.get(machine, (None, None))
        record["arch"] = architecture
        if not architecture:
            return record | {"error": "unsupported PE machine"}
        h = pe.OPTIONAL_HEADER
        if h.Magic != magic:
            raise ValueError("PE optional header and machine disagree")
        record["os_version"] = [h.MajorOperatingSystemVersion, h.MinorOperatingSystemVersion]
        record["subsystem_version"] = [h.MajorSubsystemVersion, h.MinorSubsystemVersion]
        record["subsystem"] = h.Subsystem
        directories = {"EXPORT": "exports"}
        if imports:
            directories |= {"IMPORT": "normal", "DELAY_IMPORT": "delay"}
        ids = {key: pefile.DIRECTORY_ENTRY["IMAGE_DIRECTORY_ENTRY_" + key] for key in directories}
        pe.parse_data_directories(directories=list(ids.values()))
        available = h.DATA_DIRECTORY
        for key, index in ids.items():
            present = index < len(available) and available[index].VirtualAddress != 0
            if present and not hasattr(pe, "DIRECTORY_ENTRY_" + key):
                # GNU ld can emit an import table with only a null descriptor.
                width = {"IMPORT": 20, "DELAY_IMPORT": 32}.get(key)
                entry = available[index]
                if not (width and entry.Size >= width
                        and pe.get_data(entry.VirtualAddress, width) == bytes(width)):
                    raise ValueError(f"PE has an undecodable {key.lower()} directory")
        symbols = getattr(getattr(pe, "DIRECTORY_ENTRY_EXPORT", None), "symbols", [])
        record["exports"] = [
            {"name": text(entry.name), "ordinal": entry.ordinal, "forwarder": text(entry.forwarder)}
            for entry in symbols
        ]
        if imports:
            record["imports"] = []
            for key in ("IMPORT", "DELAY_IMPORT"):
                for descriptor in getattr(pe, "DIRECTORY_ENTRY_" + key, []):
                    requested = text(descriptor.dll)
                    if not requested:
                        raise ValueError("empty imported module name")
                    for entry in descriptor.imports:
                        symbol = entry.ordinal if entry.import_by_ordinal else text(entry.name)
                        if symbol is None or symbol == "":
                            raise ValueError("empty imported symbol")
                        record["imports"].append({"kind": directories[key], "requested": requested.lower(),
                                                  "symbol": symbol})
        if path.name.lower() == "apisetschema.dll":
            section = next((s for s in pe.sections if s.Name.rstrip(b"\0") == b".apiset"), None)
            if section is not None:
                record["api_set"] = api_schema(section.get_data()[:section.Misc_VirtualSize])
        warnings = pe.get_warnings()
        if warnings:
            record["warnings"] = sorted(set(warnings))
    except (pefile.PEFormatError, ValueError, struct.error) as error:
        record["error"] = str(error)
    return record


def modules(directory, imports=False):
    if not directory.is_dir():
        raise ValueError(f"module directory not found: {directory}")
    return [
        read_module(path, imports)
        for path in sorted(directory.iterdir(), key=lambda p: (p.name.lower(), p.name))
        if path.suffix.lower() in SUFFIXES and path.is_file() and not path.is_symlink()
    ]


def catalog(directory, arch, output):
    records = modules(directory)
    schemas = [m["api_set"] for m in records
               if m.get("arch") == arch and "api_set" in m and "error" not in m]
    if not records or len(schemas) > 1:
        raise ValueError("stock catalog must be nonempty and have at most one matching API-set schema")
    dump(output, {"schema": 1, "arch": arch, "pefile": pefile.__version__,
                  "api_set": schemas[0] if schemas else {"state": "unavailable", "contracts": {}},
                  "modules": records})


def module_key(value):
    value = value.lower()
    return value if "." in value else value + ".dll"


def symbol_text(value):
    return f"#{value}" if isinstance(value, int) else value


class Resolver:
    def __init__(self, stock, local, arch):
        self.arch = arch
        self.contracts = stock["api_set"]["contracts"]
        self.providers = defaultdict(list)
        self.exports = {}
        for origin, records in (("stock", stock["modules"]), ("local", local)):
            for record in records:
                self.providers[record["module"].lower()].append((origin, record))

    def resolve(self, requested, symbol, importer):
        chain = []
        visited = set()
        forwarded = False
        via_contract = False
        via_physical_contract = False
        competing_sources = False
        module = requested
        for _ in range(64):
            module = module_key(module)
            node = {"module": module, "symbol": symbol}
            chain.append(node)
            if (module, symbol) in visited:
                leaf = "forwarder_cycle"
                break
            visited.add((module, symbol))
            candidates = self.providers.get(module, [])
            if module.startswith(("api-", "ext-")):
                via_contract = True
                entries = self.contracts.get(module, {}).get("hosts", [])
                node["schema_hosts"] = entries
                aliases = [item["host"] for item in entries if item["importer"]
                           and module_key(item["importer"]) == module_key(importer)]
                hosts = aliases or [item["host"] for item in entries if not item["importer"]]
                if candidates:
                    # Inspect the actual file's exports. Keep any competing schema
                    # mapping visible without asserting either route wins at runtime.
                    via_physical_contract = True
                    node["api_set_source"] = "physical"
                    competing_sources |= any(hosts)
                else:
                    if len(hosts) != 1 or not hosts[0]:
                        leaf = "unresolved_api_set"
                        break
                    module = hosts[0]
                    continue
            if not candidates:
                leaf = "missing_dll"
                break
            # Keep collisions explicit because this model does not emulate
            # KnownDLLs, side-by-side manifests or system search paths.
            if len(candidates) != 1:
                node["origins"] = [origin for origin, _ in candidates]
                leaf = "ambiguous_module"
                break
            origin, provider = candidates[0]
            node["origin"] = origin
            if provider.get("arch") and provider["arch"] != self.arch:
                leaf = "architecture_mismatch"
                break
            if "error" in provider:
                leaf = "unreadable_module"
                break
            if module not in self.exports:
                index = {}
                for entry in provider["exports"]:
                    index[entry["ordinal"]] = entry
                    if entry["name"] is not None:
                        index[entry["name"]] = entry
                self.exports[module] = index
            entry = self.exports[module].get(symbol)
            if entry is None:
                leaf = "missing_ordinal" if isinstance(symbol, int) else "missing_function"
                break
            forwarder = entry["forwarder"]
            if forwarder is None:
                leaf = "found"
                break
            forwarded = True
            node["forwarder"] = forwarder
            target, separator, name = forwarder.rpartition(".")
            if not separator or not target or not name:
                leaf = "invalid_forwarder"
                break
            if name.startswith("#"):
                if not name[1:].isdecimal() or len(name) > 6 or int(name[1:]) > 65535:
                    leaf = "invalid_forwarder"
                    break
                name = int(name[1:])
            importer, module, symbol = module, target, name
        else:
            leaf = "forwarder_depth_limit"
        coverage = None
        if leaf == "missing_function" and chain[-1].get("origin") == "stock":
            coverage = WINDOWS76.get((module, symbol))
        if competing_sources:
            status = "ambiguous_api_set"
        elif via_contract and leaf != "found":
            status = "unresolved_api_set"
        elif via_physical_contract:
            status = "physical_api_set_candidate"
        elif via_contract:
            status = "api_set_candidate"
        elif leaf == "found":
            status = "export_found"
        elif forwarded:
            status = "unresolved_forwarder"
        elif coverage:
            status = "provided_by_windows76"
        else:
            status = leaf
        return {"status": status, "leaf": leaf, "windows76": coverage, "chain": chain}


def scan(catalog_path, directory, output, label):
    catalog_bytes = catalog_path.read_bytes()
    stock = json.loads(catalog_bytes)
    arch = stock["arch"]
    local = modules(directory, imports=True)
    if not local:
        raise ValueError("no PE candidates found in the application directory")
    resolver = Resolver(stock, local, arch)
    rows = []
    issues = []
    for module in local:
        if "error" in module or module["arch"] != arch:
            issues.append({"module": module["module"], "arch": module.get("arch"),
                           "status": "malformed_or_unsupported" if "error" in module else "architecture_mismatch",
                           "detail": module.get("error", f"expected {arch}")})
            continue
        for edge in module["imports"]:
            resolution = resolver.resolve(edge["requested"], edge["symbol"], module["module"])
            rows.append({"importer": module["module"], **edge, **resolution})
    rows.sort(key=lambda row: (row["importer"].lower(), row["importer"], row["kind"],
                               row["requested"], symbol_text(row["symbol"])))
    counts = dict(sorted(Counter(row["status"] for row in rows).items()))
    output.mkdir()
    dump(output / "dependencies.json", {"schema": 1, "analysis": MODE, "arch": arch, "label": label,
         "catalog_sha256": hashlib.sha256(catalog_bytes).hexdigest(), "pefile": pefile.__version__,
         "counts": counts, "modules": local, "issues": issues, "dependencies": rows})
    columns = ["importer", "kind", "requested", "symbol", "status", "leaf", "windows76", "chain"]
    with (output / "dependencies.csv").open("x", encoding="utf-8", newline="") as dest:
        writer = csv.DictWriter(dest, fieldnames=columns, lineterminator="\n")
        writer.writeheader()
        for row in rows:
            writer.writerow(row | {"symbol": symbol_text(row["symbol"]),
                                   "chain": json.dumps(row["chain"], sort_keys=True)})
    grouped = defaultdict(set)
    for row in rows:
        if row["status"] not in {"export_found", "api_set_candidate", "physical_api_set_candidate"}:
            identity = (row["status"], row["kind"], row["requested"], symbol_text(row["symbol"]))
            grouped[identity].add(row["importer"])
    order = {"missing_function": 0, "missing_ordinal": 1, "missing_dll": 2,
             "provided_by_windows76": 3, "unresolved_forwarder": 4, "unresolved_api_set": 5}
    with (output / "summary.txt").open("x", encoding="utf-8", newline="\n") as dest:
        print(f"{label} [{arch}] — {MODE}", file=dest)
        print(f"PE candidates: {len(local)}, input issues: {len(issues)}, import rows: {len(rows)}", file=dest)
        print(json.dumps(counts, sort_keys=True), file=dest)
        for issue in issues:
            print(f"{issue['status']} {issue['module']} ({issue['detail']})", file=dest)
        def priority(item):
            (status, kind, requested, symbol), importers = item
            return order.get(status, 6), kind != "normal", -len(importers), requested, symbol, status
        for (status, kind, requested, symbol), importers in sorted(grouped.items(), key=priority):
            print(f"{status} [{kind}] {requested}!{symbol} — {', '.join(sorted(importers))}", file=dest)


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    commands = cli.add_subparsers(dest="command", required=True)
    make = commands.add_parser("catalog", help="inventory exports from one stock system directory")
    make.add_argument("arch", choices=("x86", "x64"))
    make.add_argument("directory", type=Path)
    make.add_argument("output", type=Path)
    inspect = commands.add_parser("scan", help="compare a flat application directory to one stock catalog")
    inspect.add_argument("catalog", type=Path)
    inspect.add_argument("directory", type=Path)
    inspect.add_argument("output", type=Path)
    inspect.add_argument("--label", required=True)
    args = cli.parse_args()
    try:
        if args.command == "catalog":
            catalog(args.directory, args.arch, args.output)
        else:
            scan(args.catalog, args.directory, args.output, args.label)
    except (OSError, ValueError, KeyError) as error:
        sys.exit(f"FAIL {error}")
