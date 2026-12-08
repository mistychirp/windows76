"""Verify and extract the four pinned CPython embeddable archives as data."""
import argparse
import hashlib
from pathlib import Path
import re
import shutil
import stat
import zipfile

# Python.org release-table MD5 values for provenance, SHA-256 for identity.
ARCHIVES = {
    "python-3.8.10-embed-win32.zip": ("659adf421e90fba0f56a9631f79e70fb",
                                    "760dc79bcb434ee80b1001a30bb6f798287881851bac6d8137867894d40ef1fc"),
    "python-3.8.10-embed-amd64.zip": ("3acb1d7d9bde5a79f840167b166bb633",
                                    "abbe314e9b41603dde0a823b76f5bbbe17b3de3e5ac4ef06b759da5466711271"),
    "python-3.11.9-embed-win32.zip": ("31e7648158376e92a4463aa6f22a78e1",
                                    "daf24de7fb3b173e94e56a201d3f38dfedebbdc7ed1925f7aeb8ed588e2b4189"),
    "python-3.11.9-embed-amd64.zip": ("6d9aa08531d48fcc261ba667e2df17c4",
                                    "009d6bf7e3b2ddca3d784fa09f90fe54336d5b60f0e0f305c37f400bf83cfd3b"),
}


def extract(archive, output):
    md5, sha256 = ARCHIVES[archive.name]
    with archive.open("rb") as source:
        if hashlib.file_digest(source, "sha256").hexdigest() != sha256:
            raise ValueError(f"{archive.name}: SHA-256 mismatch")
        source.seek(0)
        if hashlib.file_digest(source, lambda: hashlib.md5(usedforsecurity=False)).hexdigest() != md5:
            raise ValueError(f"{archive.name}: publisher MD5 mismatch")
        source.seek(0)
        with zipfile.ZipFile(source) as bundle:
            members = bundle.infolist()
            if len(members) > 128 or sum(item.file_size for item in members) > 128 * 1024**2:
                raise ValueError("archive exceeds extraction limits")
            seen = set()
            for item in members:
                name = item.orig_filename
                mode = stat.S_IFMT(item.external_attr >> 16)
                if (not re.fullmatch(r"[A-Za-z0-9_][A-Za-z0-9_.-]*", name)
                        or name.endswith(".") or mode not in (0, stat.S_IFREG)
                        or name.lower() in seen or item.flag_bits & 1):
                    raise ValueError(f"unsupported archive entry {name!r}")
                seen.add(name.lower())
            output.mkdir()
            for item in members:
                with bundle.open(item) as src, (output / item.filename).open("xb") as dest:
                    shutil.copyfileobj(src, dest)
    print(f"{archive.name}: publisher MD5, pinned SHA-256 and ZIP CRC checks PASS")


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("downloads", type=Path)
    cli.add_argument("output", type=Path)
    args = cli.parse_args()
    args.output.mkdir()
    for name in sorted(ARCHIVES):
        extract(args.downloads / name, args.output / Path(name).stem)
