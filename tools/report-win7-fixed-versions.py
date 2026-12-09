"""Report numeric PE file versions from the two cold-collected system directories."""
import argparse
from pathlib import Path

import pefile


def fixed_version(path):
    pe = pefile.PE(str(path), fast_load=True)
    pe.parse_data_directories(directories=[pefile.DIRECTORY_ENTRY["IMAGE_DIRECTORY_ENTRY_RESOURCE"]])
    fixed, = pe.VS_FIXEDFILEINFO
    first = divmod(fixed.FileVersionMS, 1 << 16)
    last = divmod(fixed.FileVersionLS, 1 << 16)
    return ".".join(map(str, first + last))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("windows", type=Path, help="cold-collected Windows directory")
    args = parser.parse_args()
    names = ("ntdll.dll", "kernel32.dll", "kernelbase.dll", "apisetschema.dll",
             "ucrtbase.dll", "d3d11.dll", "dxgi.dll")
    for folder in ("System32", "SysWOW64"):
        paths = {path.name.lower(): path for path in (args.windows / folder).iterdir()}
        for name in names:
            print(f"{folder}/{name} {fixed_version(paths[name])}")
        if folder == "System32":
            print(f"{folder}/ntoskrnl.exe {fixed_version(paths['ntoskrnl.exe'])}")


if __name__ == "__main__":
    main()
