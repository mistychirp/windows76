"""Stage the pinned SignTool inputs from retained M4.2-B files."""
import argparse
import hashlib
import json
from pathlib import Path
import shutil

REPO = Path(__file__).resolve().parents[1]
PINS = REPO / "research/graphics/t460p-signature-pins.json"


def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def write_plan(path, operations):
    path.write_text("id\tkind\ttarget\tcatalog\n" + "".join(
        f"{i:02d}\t{kind}\tpayload/{target}\t{'payload/' + cat if cat != '-' else cat}\n"
        for i, (kind, target, cat) in operations
    ), encoding="ascii", newline="\n")


def prepare(retained, output, corrected=False):
    pins = json.loads(PINS.read_text())
    inputs = pins["inputs"]
    groups = pins["groups"]
    operations = [("wrapper", path, "-") for path in pins["wrappers"]]
    operations += [("catalog", group["catalog"], "-") for group in groups.values()]
    operations += [("inf", group["inf"], group["catalog"]) for group in groups.values()]
    operations += [("sys", path, group["catalog"]) for group in groups.values() for path in group["sys"]]
    expected_paths = {path for _, target, cat in operations for path in (target, cat) if path != "-"}
    if len(operations) != 24 or len(inputs) != 24 or expected_paths != inputs.keys():
        raise ValueError("Unexpected M4.2-B operation or input set")

    # Verify everything before creating destination files.
    for entry in inputs.values():
        path = retained / entry["source"]
        if not path.is_file() or path.is_symlink() or digest(path) != entry["sha256"]:
            raise ValueError(f"Retained input missing or pin mismatch: {path}")

    output.mkdir()
    for dest, entry in inputs.items():
        path = output / "payload" / dest
        path.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(retained / entry["source"], path)
        if digest(path) != entry["sha256"]:
            raise ValueError(f"Staged input pin mismatch: {path}")
    runner = "verify-t460p-signatures-b2.ps1" if corrected else "verify-t460p-signatures.ps1"
    shutil.copyfile(REPO / "tools" / runner, output / runner)
    plans = ["operations.tsv"]
    write_plan(output / plans[0], enumerate(operations, 1))
    if corrected:
        plans.append("target-win7.tsv")
        # Retain the primary operation IDs to correlate the two receipts.
        write_plan(output / plans[1], enumerate(operations[10:], 11))
    recorded = {f"payload/{dest}": entry["sha256"] for dest, entry in inputs.items()}
    for name in (*plans, runner):
        recorded[name] = digest(output / name)
    manifest = output / "SHA256SUMS"
    manifest.write_text("".join(f"{sha}  {name}\n" for name, sha in sorted(recorded.items())),
                        encoding="ascii", newline="\n")
    print(f"Manifest SHA-256: {digest(manifest)}")
    print(f"Staged {len(inputs)} retained payload files, {len(operations)} primary operations")
    if corrected:
        print("Staged 14 separate explicit Windows 7 target-version operations")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("retained", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--corrected", action="store_true", help="stage the M4.2-B.2 runner and two plans")
    args = parser.parse_args()
    prepare(args.retained, args.output, args.corrected)
