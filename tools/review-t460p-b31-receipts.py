"""Verify the pinned B.3.1 archive and the corrected provider pins without extraction."""
import argparse
import csv
import gzip
import hashlib
import io
import json
from pathlib import Path, PurePosixPath, PureWindowsPath
import re
import tarfile

ROOT = Path(__file__).resolve().parents[1]
ARCHIVE_PIN = "348d4f2b99c739aab1e577a5207f829e98ded9ed47b5a8f23bbae721beea36df"
CATALOG_PIN = "d3c09f211be28ab51bb1339a8a0158f4054089e004521a8678aee8c8261c3beb"
B31_PINS = {
    "runner_sha256": "13fa2497f787c3390d25e8f5d6d28d62e479ab3807bb7321b71cb593c98928b9",
    "observer_sha256": "f6099ca5d75c888b1849e81c4519ba5147f31d1b652e1b2a96ed8e03e3769eae",
    "signtool_sha256": "2ac86024b1fe60edc32f43ac6c21fc94999a023f8a1076e43c0806ac55ec7e1e",
    "payload_manifest_sha256": "17233c60c348728e0751c6e6e0277bfacf1aef31753d551b64d9be3366527c1d",
}


def require(condition, reason):
    if not condition:
        raise ValueError(reason)


def digest(data):
    return hashlib.sha256(data).hexdigest()


def read_archive(path):
    raw = path.read_bytes()
    require(len(raw) == 14677 and digest(raw) == ARCHIVE_PIN, "archive identity mismatch")
    receipts = {}
    with tarfile.open(fileobj=io.BytesIO(gzip.decompress(raw))) as archive:
        for record in archive:
            parts = PurePosixPath(record.name).parts
            require(record.isfile() and record.name not in receipts and len(parts) in (3, 4)
                    and parts[0] == "W76-B3-1" and parts[1].startswith("run-")
                    and all(re.fullmatch(r"[a-zA-Z0-9_][a-zA-Z0-9_.-]*", part) for part in parts),
                    f"unsafe receipt record: {record.name}")
            receipts[record.name] = archive.extractfile(record).read()
    require(len(receipts) == 17, "receipt count mismatch")
    return receipts


def values(text):
    return dict(line.split("=", 1) for line in text.splitlines() if "=" in line)


def review(archive, catalog):
    receipts = read_archive(archive)
    bootstraps = [(path, values(content.decode("utf-8-sig"))) for path, content in receipts.items()
                  if path.endswith("/bootstrap.txt")]
    require(len(bootstraps) == 2, "expected two bootstrap receipts")
    successful_capture = []
    for path, bootstrap in bootstraps:
        require(all(bootstrap.get(key) == pin for key, pin in B31_PINS.items()), "bootstrap pin mismatch")
        require(bootstrap["powershell"] == "2.0" and bootstrap["clr"] == "2.0.50727.8669"
                and bootstrap["pointer_bytes"] == "8", "legacy host identity mismatch")
        if bootstrap.get("runner_exit") == "2":
            successful_capture.append(path.removesuffix("bootstrap.txt") + "controls/")
    require(len(successful_capture) == 1, "expected one blocked runner capture with exit 2")
    prefix = successful_capture[0]

    def read(name):
        return receipts[prefix + name].decode("utf-8-sig")

    original_manifest = receipts[prefix + "SHA256SUMS"]
    require(digest(original_manifest) == B31_PINS["payload_manifest_sha256"], "archived manifest mismatch")
    operations_pin, = [line.split()[0] for line in original_manifest.decode().splitlines()
                       if line.split()[1] == "operations.tsv"]
    require(digest(receipts[prefix + "operations.tsv"]) == operations_pin, "archived operations mismatch")

    env = values(read("environment.txt"))
    require(env["tool_product_version"] == "10.0.19041.1" and env["powershell"] == "2.0"
            and env["clr"] == "2.0.50727.8669" and env["process_pointer_bytes"] == "8"
            and env["tool_sha256"] == B31_PINS["signtool_sha256"]
            and env["observer_sha256"] == B31_PINS["observer_sha256"]
            and env["manifest_sha256"] == B31_PINS["payload_manifest_sha256"], "runner environment mismatch")
    require(read("verify-help.arguments.txt").splitlines() == ["verify", "/?"], "unexpected help command")
    require(read("verify-help.exit.txt").strip() == "0", "observer exit mismatch")
    require(values(read("verify-help.provenance.txt")) == {
        "child_exit": "0", "outer_exit": "0", "provenance_complete": "False"}, "unexpected provenance receipt")
    require(re.search(r"/kp\b", read("verify-help.stdout.txt") + read("verify-help.stderr.txt"), re.I),
            "missing kernel-policy help")
    require(read("summary.txt").strip() == "status=BLOCKED"
            and "Standalone SignTool help or module capture failed" in read("run-error.txt")
            and not any(name.endswith(("/controls.tsv", "/results.tsv")) for name in receipts),
            "unexpected trust control state")

    rows = list(csv.reader(read("verify-help.modules.tsv").splitlines(), delimiter="\t"))
    images = [path for event, path in rows if event == "image"]
    modules = [path for event, path in rows if event == "load"]
    require(images == [env["tool"]] and len(modules) == 29 and len(set(modules)) == 29
            and len(rows) == 31 and rows[-1] == ["child_exit", "0"], "unexpected loader records")
    require(all(PureWindowsPath(path).parent == PureWindowsPath(r"C:\Windows\System32")
                and PureWindowsPath(path).suffix.lower() == ".dll" for path in modules), "non-System32 DLL")
    hashes = {row["module_path"]: row["sha256"] for row in
              csv.DictReader(read("verify-help.module-hashes.tsv").splitlines(), delimiter="\t")}
    require(set(hashes) == set(images + modules) and hashes[images[0]] == B31_PINS["signtool_sha256"]
            and all(re.fullmatch(r"[0-9a-f]{64}", pin) for pin in hashes.values()), "module hash records mismatch")

    catalog_bytes = catalog.read_bytes()
    require(digest(catalog_bytes) == CATALOG_PIN, "accepted M2.9 AMD64 catalog mismatch")
    baseline = {entry["module"].lower(): entry["sha256"] for entry in json.loads(catalog_bytes)["modules"]}
    runner = (ROOT / "tools/run-t460p-signature-native.ps1").read_text()
    pins = dict(re.findall(r"^    '([^']+\.dll)' = '([^']+)'$", runner, re.M))
    require(len(pins) == 7, "unexpected provider pin count")
    stock_pin, = re.findall(r"^\$stockPin = '([^']+)'$", runner, re.M)
    for name, pin in sorted(pins.items() | {"ci.dll": stock_pin}.items()):
        require(pin == baseline[name], f"runner pin mismatch against independent catalog: {name}")
        print(f"BASELINE {name} {pin}")
    observed = {PureWindowsPath(path).name.lower(): hashes[path] for path in modules}
    for name in ("wintrust.dll", "crypt32.dll", "mssign32.dll"):
        require(observed[name] == baseline[name], f"guest module differs from baseline: {name}")
        print(f"OBSERVED {name} {observed[name]}")
    print("PASS archive SHA-256, 14677 bytes, 17 receipts, both bootstrap pins and one complete loader trace")
    print("PASS SignTool 19041.1 help, /kp present, both exits 0, 29 stock-path DLL records")
    print("BLOCKED B.3.1 provenance, runner exit 2. NOT RUN seven trust controls and primary")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path)
    parser.add_argument("catalog", type=Path)
    args = parser.parse_args()
    try:
        review(args.archive, args.catalog)
    except (OSError, ValueError, KeyError, tarfile.TarError) as error:
        parser.exit(1, f"Receipt review failed: {error}\n")
