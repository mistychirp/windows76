"""Check the local M2.9 MSUs and the three original REFERENCE artifacts."""
import argparse
import hashlib
import json
from pathlib import Path
import sys

ROOT = Path("build/m2/updated-baseline")
MANIFEST = Path("research/installation/updated-baseline-inputs.json")
MANIFEST_HASH = "2ae25ff7bba41f1c61e1bb6ded0cf726e2ca2b1306ab656efd0aedb45c631557"
EVIDENCE = {
    "verification.json": (12072021, "bd372c3fdb507ff39956546be1276c9616c9e89fbd6b60baaf23343b4821a481"),
    "verification.log": (514156, "7c56d812e7f50712c4eface3ecdc25ca29768b463f85835447f71dad96ecac36"),
    "top-level-verification.log": (68072, "da31165d6c485fb5da029745e0aac40e8a1eca92c6f81636edc38d0b019ff67a"),
}
# The order and exact top-level AMD64 identities reviewed from the receipt.
ORDER = {
    "KB3020369": ("Package_for_KB3020369", "6.1.1.1"),
    "KB3125574": ("Package_for_KB3125574", "6.1.4.4"),
    "KB2670838": ("Microsoft-Windows-PlatformUpdate-Win7-SRV08R2-Package-TopLevel", "7.1.7601.16492"),
    "KB4490628": ("Package_for_KB4490628", "6.1.1.2"),
    "KB4474419": ("Package_for_KB4474419", "6.1.3.2"),
    "KB4536952": ("Package_for_KB4536952", "6.1.1.3"),
    "KB4534310": ("Package_for_RollupFix", "7601.24544.1.9"),
    "KB2999226": ("Package_for_KB2999226", "6.1.1.7"),
}


def check(path, expected, size=None):
    if not path.is_file():
        print(f"BLOCKED {path}: missing", file=sys.stderr)
        return False
    with path.open("rb") as stream:
        actual = hashlib.file_digest(stream, "sha256").hexdigest()
    valid = actual == expected and (size is None or path.stat().st_size == size)
    print(f"{'PASS' if valid else 'FAIL'} {actual}  {path}", file=sys.stderr)
    return valid


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--stage-list", action="store_true", help="emit CSV only if all inputs match")
    args = parser.parse_args()
    if not check(MANIFEST, MANIFEST_HASH):
        return 1
    packages = {item["kb"]: item for item in json.loads(MANIFEST.read_bytes())["packages"]}
    package_checks = [
        check(ROOT / "packages" / item["filename"], item["sha256"])
        for item in packages.values()
    ]
    evidence_checks = [
        check(ROOT / "verification" / filename, digest, size)
        for filename, (size, digest) in EVIDENCE.items()
    ]
    if not all(package_checks + evidence_checks):
        return 1
    if args.stage_list:
        print("KB,Identity,SHA256")
        for kb, (name, version) in ORDER.items():
            print(f"{kb},{name}~31bf3856ad364e35~amd64~~{version},{packages[kb]['sha256']}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
