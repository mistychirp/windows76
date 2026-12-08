# M2.3 Windows 7 dependency inventory

Date: 2026-12-08. Branch: `m2/dependency-inventory`. Base:
`a776a9c88893d4c3c146fe492eed9d8d678e6944`. Source matrix:
[A01 and A02](../research/compatibility/test-plan.md). The fixture-only
rewriter and pins have no changes in this experiment.

## Tools and stock acquisition

The host was the NixOS ThinkPad used for M2.2. The pin remains nixpkgs
`2786a2a72088ecf32aea5b3ec52099e6a7cff78f`. The final default shell
contains Python 3.14.10, QEMU 11.1.2 and p7zip
(package 17.06 identifying itself as 17.05). The wheel for
`pefile==2024.8.26` is pinned by URL and SHA-256 in `flake.nix`.
The first nixpkgs Python package realization failed on unavailable
GNU bootstrap sources. The hash-pinned pure Python wheel then realized
successfully and loaded in the offline shell. [Publisher wheel metadata](https://pypi.org/project/pefile/2024.8.26/#files)

The frozen disk is Windows 7 Ultimate SP1 x64 6.1.7601 with the M0
media's KB2534111 and KB976902. It was never booted during this
experiment. The acquisition helper makes a disposable qcow2 overlay,
checks the base hash, converts the cold view to a sparse raw file and
extracts data from the largest NTFS MBR partition without mounting a
filesystem. The selected partition begins at byte 105906176 and is
85792391168 bytes long. The extractor reads immediate PE candidates
from the actual System32 and SysWOW64 directory entries. The raw disk,
NTFS image and Windows binaries remain in the ignored build directory.
[Baseline provenance](2026-12-08-m0-offline-baseline.md)

```bash
nix develop --offline .#default --command bash tools/collect-win7-exports.sh
```

The initial wildcard extraction was case-sensitive and missed uppercase
extensions, including `IPHLPAPI.DLL` on both architectures. That produced
false missing-DLL results for `_socket.pyd`. The corrected case-insensitive
extraction reused the same NTFS image and included those files. Both the
pre/post base hash checks and the disposable overlay image check passed.
The base SHA-256 is
`180e6901b8e1026b93afa1dab616d85d6c22c0126745f332649d5ce29ad743ae`.
The `stock/` subdirectory of the local run retains extraction logs, the
overlay backing chain and recorded partition geometry. Any future run can
set the entire run directory aside before creating a fresh overlay.

## CPython package provenance

Downloaded from Python.org on the host over HTTPS without redirects.
Each archive matched the MD5 published in the corresponding release
table and the locally calculated SHA-256 tracked in the extractor.
ZIP CRC checks passed for all extracted entries. Detached publisher
signature verification was NOT RUN. The extraction helper accepts only
the four pinned ZIPs and checks flat paths, name collisions, file types
and size limits before copying bytes into new directories. It does
not unpack in-archive standard-library ZIPs or execute any file.
[CPython 3.8.10 release](https://www.python.org/downloads/release/python-3810/)
· [CPython 3.11.9 release](https://www.python.org/downloads/release/python-3119/)

| Matrix ID | Official archive | Publisher MD5 | Observed SHA-256 |
|---|---|---|---|
| A01 x86 | [3.8.10 win32](https://www.python.org/ftp/python/3.8.10/python-3.8.10-embed-win32.zip) | `659adf421e90fba0f56a9631f79e70fb` | `760dc79bcb434ee80b1001a30bb6f798287881851bac6d8137867894d40ef1fc` |
| A01 AMD64 | [3.8.10 amd64](https://www.python.org/ftp/python/3.8.10/python-3.8.10-embed-amd64.zip) | `3acb1d7d9bde5a79f840167b166bb633` | `abbe314e9b41603dde0a823b76f5bbbe17b3de3e5ac4ef06b759da5466711271` |
| A02 x86 | [3.11.9 win32](https://www.python.org/ftp/python/3.11.9/python-3.11.9-embed-win32.zip) | `31e7648158376e92a4463aa6f22a78e1` | `daf24de7fb3b173e94e56a201d3f38dfedebbdc7ed1925f7aeb8ed588e2b4189` |
| A02 AMD64 | [3.11.9 amd64](https://www.python.org/ftp/python/3.11.9/python-3.11.9-embed-amd64.zip) | `6d9aa08531d48fcc261ba667e2df17c4` | `009d6bf7e3b2ddca3d784fa09f90fe54336d5b60f0e0f305c37f400bf83cfd3b` |

```bash
out=build/m2/dependency-inventory
mkdir -p "$out/downloads"
for ver in 3.8.10 3.11.9; do
    for arch in win32 amd64; do
        zip="python-$ver-embed-$arch.zip"
        curl --fail --silent --show-error --proto '=https' --max-time 60 \
            --output "$out/downloads/$zip" "https://www.python.org/ftp/python/$ver/$zip" || exit
    done
done
nix develop --offline .#default --command python3 -B tools/extract-cpython-inventory.py \
    "$out/downloads" "$out/packages"
```

## Reproduction and validation

The owned originals, redirected copies, proxies and untouched controls
are the retained M2.2 media. If absent, rebuild with
`bash tools/build-multi-import.sh`. For the delay-import check, build
an owned, static-only control from the existing legacy fixture in the
pinned AMD64 toolchain:

```bash
nix develop --offline .#win64 --command bash -euc '
out=build/m2/dependency-inventory/owned-delay-x64
mkdir "$out"
printf "%s\n" "LIBRARY USER32.dll" EXPORTS "    GetSystemMetrics" > "$out/user32.def"
x86_64-w64-mingw32-dlltool -d "$out/user32.def" --output-delaylib "$out/user32-delay.a"
x86_64-w64-mingw32-gcc -std=c17 -O2 -Wall -Wextra -Werror -static -DLEGACY_CONTROL \
    -D__USE_MINGW_ANSI_STDIO=0 -DWINVER=0x0601 -D_WIN32_WINNT=0x0601 \
    -Wl,--subsystem,console:6.1,--no-insert-timestamp lab/multi-import-fixture.c \
    "$out/user32-delay.a" -ldelayimp -o "$out/delay.exe"
'
nix develop --offline .#default --command python3 -B tools/test-pe-dependencies.py
nix develop --offline .#default --command bash tools/run-dependency-inventory.sh results
nix develop --offline .#default --command bash tools/run-dependency-inventory.sh repeat
diff -qr build/m2/dependency-inventory/{results,repeat}
```

Both stock catalogs and all seven JSON, CSV and text report sets matched
their repeats byte for byte. The stock catalogs hash every candidate and
record both named and ordinal exports, including forwarder destinations.
The four cross-architecture System32 entries and six SysWOW64 NE files
are retained as such. Export counts in the table cover all parseable
entries, including cross-architecture entries. Neither CPython nor the
owned fixture scans selected one of those entries.

| Stock source | Candidates | Matching PE machine | Export rows | Ordinal-only rows | Forwarders | API-set contracts |
|---|---:|---:|---:|---:|---:|---:|
| System32 (native x64) | 2,291 | 2,287 | 71,519 | 15,976 | 1,881 | 35 |
| SysWOW64 (x86) | 1,895 | 1,889 | 86,269 | 26,907 | 2,945 | 35 |

The v2 API-set sections are byte-identical across the two
`apisetschema.dll` modules and hash to
`89ca7c9192c37404458aae00735e52fdf2bdf3af2db1b3e589c9307b3ede3b2e`.
Catalog SHA-256 values are
`efbc1f941ce22d322d42e0862cbdc683df70cc341a1bb207fbc78aa75bbe0823`
(x64) and
`b38e0d7a1dc96333ec56c4feeb88223b81a883f620b4cfdb5590aa3ccdce7cb6`
(x86).

The owned originals each had one stock gap, `KERNEL32!IsWow64Process2`,
reported with the Windows76 coverage marker. The redirected copies'
13 proxy exports resolved through their forwarder chains, including the
owned w76base destination. Stock controls resolved all their imports.
Initial fixture scanning flagged an import directory with just a null
descriptor in `w76proxy.dll`. The scanner now recognizes that empty
layout, while still rejecting an undecodable nonempty directory. The
owned `delay.exe` SHA-256 is
`25ba6549209515b153bfecbccacb25d9fa433f8ce3e8250f779647c1e3eec49c`.
Its 43 ordinary imports and delay import
`USER32!GetSystemMetrics` all had catalog matches. Four automated test
methods passed, covering malformed PE and schema data, missing DLLs,
names and ordinals, exact symbol casing, wrong architecture, a
Windows76-covered gap, unresolved forwarders, a forwarder cycle and
API-set alias selection.

## Observed static results

Counts are import rows, including repeated uses by different modules.
The ordinal column is a subset of the found column. A candidate is a
schema-based API-set host/export match. No final package scan reported
a direct missing DLL, direct missing named or ordinal export, architecture
mismatch or unreadable local module.

| CPython package | Local PEs | Import rows | Found | Of those, ordinal | API-set candidates | Unresolved API-set rows |
|---|---:|---:|---:|---:|---:|---:|
| 3.8.10 x86 | 27 | 3,649 | 2,975 | 105 | 3 | 671 |
| 3.8.10 AMD64 | 28 | 3,770 | 3,096 | 105 | 3 | 671 |
| 3.11.9 x86 | 29 | 3,823 | 3,200 | 113 | 4 | 619 |
| 3.11.9 AMD64 | 30 | 3,961 | 3,341 | 113 | 4 | 616 |

The four archives have no delay imports. The scanner identified local
providers on 2,137 and 2,152 import rows for 3.8.10 x86 and AMD64, and
2,367 and 2,396 rows for 3.11.9. The generated JSON and CSV keep per-row
provider and forwarder evidence, and each text report lists the importing
modules for the prioritized unresolved symbols. GNU objdump independently
confirmed all three PathCch imports in both python311.dll images.

### Priority for subsequent API work

1. **Validate the Universal CRT prerequisite separately.** Thirteen
   `api-ms-win-crt-*` contracts account for all A01 unresolved rows
   and 616 x86 and 613 AMD64 rows in A02. The imports include
   `_cexit`, `_initialize_onexit_table`, `_initterm` and
   `_initterm_e` under `api-ms-win-crt-runtime-l1-1-0.dll`, used
   across the Python DLLs, executables and extension modules. Use the
   documented Windows 7 SP1 UCRT package in a separately approved
   prerequisite overlay and repeat the static inventory before deciding
   which compatibility work remains. [Microsoft Universal CRT update](https://support.microsoft.com/en-gb/servicing/os/windows/2020/04/update-for-universal-c-runtime-in-windows)
2. **Implement and test a small PathCch subset in owned fixtures.** On
   both architectures, `python311.dll` alone imports
   `PathCchFindExtension`, `PathCchSkipRoot` and `PathCchCombineEx` via
   `api-ms-win-core-path-l1-1-0.dll`. The frozen image has neither that
   v2 schema contract nor `pathcch.dll`. Start with the two
   pointer-returning queries and verify output offsets and HRESULTs on
   drive, UNC and extended-length paths. Add `PathCchCombineEx` with
   explicit buffer length, flag and normalization coverage. Compare
   against a supported reference OS before considering any
   app-local binding. [Microsoft PathCch declarations](https://learn.microsoft.com/en-us/windows/win32/api/pathcch/)

These findings cover the cold stock System32 and SysWOW64 catalogs and
the extracted flat directories only. API-set candidates remain
unconfirmed, and the analysis does not measure dynamic imports,
actual loader selection, extension workload reachability, API behavior
or interpreter startup. The A01 control was scanned against the bare
M0 package set, so its UCRT findings do not establish incompatibility
on a properly provisioned Windows 7 installation.

**PASS** for stock acquisition and base integrity, package verification
at the stated level, deterministic static output, and owned-fixture
and negative checks. Initial Nix realization, case-sensitive inventory
and null-table recognition attempts were **FAIL**, with corrections
verified above. Publisher signature verification and all CPython
runtime compatibility tests are **NOT RUN**.
