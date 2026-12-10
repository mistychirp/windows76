"""Archive allowlisted text receipts from explicitly selected guest directories."""
import argparse
import gzip
import hashlib
import io
from pathlib import Path
import re
import stat
import tarfile

COMPONENT = re.compile(r"[A-Za-z0-9_][A-Za-z0-9_.-]*", re.ASCII)
SUFFIXES = {".txt", ".tsv", ".csv", ".log", ".json"}
MAX_FILE = 16 * 1024**2
MAX_TOTAL = 64 * 1024**2
MAX_FILES = 4096


def collect(volume, directories):
    selected = {}
    total = 0
    for name in directories:
        parts = name.split("/")
        if (not parts[0].startswith(("W76-", "Windows76-")) or
                any(not COMPONENT.fullmatch(part) for part in parts)):
            raise ValueError(f"unsafe guest receipt directory: {name}")
        root = volume
        for part in parts:
            root /= part
            if not stat.S_ISDIR(root.lstat().st_mode):
                raise ValueError(f"expected a real guest directory: {root}")
        before = len(selected)
        for file in sorted(root.rglob("*")):
            relative = file.relative_to(volume)
            if any(not COMPONENT.fullmatch(part) for part in relative.parts):
                continue
            if not stat.S_ISREG(file.lstat().st_mode):
                continue
            if file.suffix.lower() not in SUFFIXES and file.name != "SHA256SUMS":
                continue
            key = relative.as_posix()
            if key in selected:
                raise ValueError(f"duplicate receipt selection: {key}")
            size = file.stat().st_size
            total += size
            if size > MAX_FILE or total > MAX_TOTAL or len(selected) >= MAX_FILES:
                raise ValueError(f"receipt size or count limit exceeded: {key}")
            selected[key] = file
        if len(selected) == before:
            raise ValueError(f"no allowed receipt files in {name}")
    return selected


def archive(volume, output, directories):
    items = collect(volume, directories)
    if not items:
        raise ValueError("empty receipt archive")
    path = output / "guest-receipts.tar.gz"
    inventory = []
    with path.open("xb") as raw, gzip.GzipFile(fileobj=raw, filename="", mtime=0) as compressed:
        with tarfile.open(fileobj=compressed, mode="w") as tar:
            for name, file in sorted(items.items()):
                with file.open("rb") as stream:
                    contents = stream.read(MAX_FILE + 1)
                size = len(contents)
                if size > MAX_FILE or size != file.stat().st_size:
                    raise ValueError(f"receipt changed or exceeded size limit: {name}")
                digest = hashlib.sha256(contents).hexdigest()
                info = tarfile.TarInfo(name)
                info.size = size
                info.mode = 0o600
                tar.addfile(info, io.BytesIO(contents))
                inventory.append(f"{name}\t{size}\t{digest}\n")
    with (output / "inventory.tsv").open("x", encoding="ascii") as index:
        index.write("path\tbytes\tsha256\n")
        index.writelines(inventory)
    with path.open("rb") as raw, (output / "SHA256SUMS").open("x", encoding="ascii") as checks:
        checks.write(f"{hashlib.file_digest(raw, 'sha256').hexdigest()}  {path.name}\n")
    print(f"Archived {len(items)} receipt files in {path}")


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("volume", type=Path)
    cli.add_argument("output", type=Path)
    cli.add_argument("directories", nargs="+")
    args = cli.parse_args()
    try:
        archive(args.volume, args.output, args.directories)
    except (OSError, ValueError, tarfile.TarError) as error:
        cli.exit(1, f"Receipt archive failed: {error}\n")
