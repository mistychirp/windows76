# M3.4-A pinned GUI application inventory

Started at `ace0672bdfb694721ec48b6079ab9d11f7126c07` on topic `m3/dpi-app-inventory`. This is T0 static evidence. No Windows program ran. Installer, desktop process and optional modules were inspected as separate surfaces. M3.3-D guest results carry forward only at their measured fixture scope. [Accepted runtime](2026-12-10-m3-w76dpi-cross-layout-runtime.md) · [Call sites and integration plan](../research/compatibility/dpi-app-inventory.md)

## Artifacts and provenance

All packages below were downloaded from the listed publisher endpoint. Values are SHA-256 of the acquired bytes. Package and raw scan files remain under ignored `build/m3/dpi-app-inventory/`.

| ID and package | Architecture and identity | SHA-256 and verification |
|---|---|---|
| A03 [Firefox Setup 115.15.0esr.exe](https://archive.mozilla.org/pub/firefox/releases/115.15.0esr/win64/en-US/Firefox%20Setup%20115.15.0esr.exe), en-US | i386 SFX, AMD64 browser, build `20240826114832` | `9ac354aa066f08d42bbc56c998fd4b00de69f3b4c9e85fee71f0f2f3d159c53b`. Signed SHA-512 manifest matched. |
| A03 [Firefox Setup 115.15.0esr.exe](https://archive.mozilla.org/pub/firefox/releases/115.15.0esr/win32/en-US/Firefox%20Setup%20115.15.0esr.exe), en-US | i386 SFX and browser, same build ID | `fed13ad2485e5988f61fd6b6e39ac0ad216b520464bac4e454de37b3a8b0e123`. Signed SHA-512 manifest matched. |
| A04 [Firefox Setup 128.0esr.exe](https://archive.mozilla.org/pub/firefox/releases/128.0esr/win64/en-US/Firefox%20Setup%20128.0esr.exe), en-US | i386 SFX, AMD64 browser, build `20240703235920` | `5bf1a62e5626984a9042e1204bac2e57ac4f0c2fe494a41b4364cb7afecbb62e`. Signed SHA-512 manifest matched. |
| A05 [gimp-3.2.4-setup.exe](https://download.gimp.org/gimp/v3.2/windows/gimp-3.2.4-setup.exe) | i386 installer stub. GIMP advertises AMD64 and ARM64 payloads. | `ec31d757dd82831d201ffcf47ffeac4175df739e0c02d5122e89aeeadfb988cc`. [Publisher SHA-256](https://download.gimp.org/gimp/v3.2/windows/SHA256SUMS) matched. |
| A06 [npp.8.8.8.portable.x64.zip](https://github.com/notepad-plus-plus/notepad-plus-plus/releases/download/v8.8.8/npp.8.8.8.portable.x64.zip) | AMD64 portable editor and bundled package helpers | `b8bc370b76653c194caf32450056030be580b9fa97348fb31b2e2e61ee8d2393`. [Publisher release API digest](https://api.github.com/repos/notepad-plus-plus/notepad-plus-plus/releases/tags/v8.8.8) matched. |

Mozilla's manifest signatures were verified over the exact checksum files. Current-time GnuPG reported `EXPKEYSIG` and `VALIDSIG`. Historical verification at 2024-09-01 UTC succeeded with `GOODSIG` and `VALIDSIG` for both. The signing subkey was `ADD7079479700DCADFDD5337E36D3B13F3D93274`, under primary `14F26682D0916CDD81E37B6D61B7B526D98F0353`, matching Mozilla's announcement. Authenticode validation was NOT RUN. [Mozilla key provenance](https://blog.mozilla.org/security/2023/05/11/updated-gpg-key-for-signing-firefox-releases/) · [115 manifests](https://archive.mozilla.org/pub/firefox/releases/115.15.0esr/) · [128 manifests](https://archive.mozilla.org/pub/firefox/releases/128.0esr/)

The ESR 115 and 128 payloads' `application.ini` source stamps match their release tags at `d4a50496fcaa7beb50ed8f63b28fa4d2be4fc779` and `4cff37e891cdf778f142fd8005c71b1dd88898b2`, respectively. Notepad++ release tag `v8.8.8` resolves to `9d87ac96d14d10224d6f8f0c1b3033b1b61cb969`. The tag tarball SHA-256 is `e465d81140f97bfd34a9659f944ca6625af96f0fb51e454fcc2af3774accb590`. The publisher-matched [GIMP source tarball](https://download.gimp.org/gimp/v3.2/gimp-3.2.4.tar.xz) SHA-256 is `7312bc53e9c6d2d0056ca7b93f1c6b98707946dd934f714c21b8746ecb601588`. A bit-identical rebuild from these upstream sources was NOT RUN.

| Extracted payload | SHA-256 |
|---|---|
| Firefox 115 AMD64 `firefox.exe` | `07551d1c130f13e508df4a1e024e65e9a953fbf137ef41ded8d6291f0112969c` |
| Firefox 115 AMD64 `xul.dll` | `43cd159298d47c4735d5b9fa9453c6282b722948f5085fb28d1997e09980d17e` |
| Firefox 115 x86 `firefox.exe` | `f2137d40a063f45a3a25590525c148cff528018211315702a8e7b6fe5aa74eec` |
| Firefox 115 x86 `xul.dll` | `cc04a2d87d73fd2782c3b32e470693f32144e96bddf9b75139c0acf80d5d9850` |
| Firefox 128 AMD64 `firefox.exe` | `43053ab5e6c21320412364cf88e67534bd3460b394f9f038e1d95f52e84a9b8b` |
| Firefox 128 AMD64 `xul.dll` | `3720d5223b63a2f9763dc37e53eb6b7a35a21b825d0bcaf07311f69b8fa5f3cb` |
| Notepad++ 8.8.8 `notepad++.exe` | `2eb210e12403b121eb5bd02aaf10e5bcd816d82abad13e785e23c7be245843a6` |

## Reproduce the read-only scan

Tools used were curl 8.23.0, GNU GnuPG 2.4.9, p7zip 17.05, Python 3.14.10, pefile 2024.8.26 (wheel SHA-256 `76f8b485dcd3b1bb8166f1128d395fa3d87af26360c2358fb75b80019b957c6f`), and QEMU image utility 11.1.2. The existing pinned default flake shell exposes pefile. The run used an already-present Nix-store wheel unpacked into local scratch. No package install was needed.

Stage the inputs with the original archive names as follows. Compare SHA-256 with the pins above before extracting. Use an empty research output tree.

```bash
set -euo pipefail
root=build/m3/dpi-app-inventory
mkdir -p "$root"/{mozilla,download,gimp,source}
moz=https://archive.mozilla.org/pub/firefox/releases
for v in 115.15.0esr 128.0esr; do
  for f in SHA512SUMS SHA512SUMS.asc; do
    curl -fLsS "$moz/$v/$f" -o "$root/mozilla/$v-$f"
  done
  curl -fLsS "$moz/$v/win64/en-US/Firefox%20Setup%20$v.exe" \
      -o "$root/mozilla/$v-Firefox%20Setup%20$v.exe"
done
v=115.15.0esr
curl -fLsS "$moz/$v/KEY" -o "$root/source/$v.KEY"
curl -fLsS "$moz/$v/win32/en-US/Firefox%20Setup%20$v.exe" -o "$root/mozilla/$v-win32.exe"
curl -fLsS https://github.com/notepad-plus-plus/notepad-plus-plus/releases/download/v8.8.8/npp.8.8.8.portable.x64.zip \
    -o "$root/download/npp.8.8.8.portable.x64.zip"
curl -fLsS https://download.gimp.org/gimp/v3.2/windows/gimp-3.2.4-setup.exe \
    -o "$root/gimp/gimp-3.2.4-setup.exe"
curl -fLsS https://download.gimp.org/gimp/v3.2/windows/SHA256SUMS -o "$root/gimp/SHA256SUMS"
mkdir -m 700 "$root/gnupg"
gpg --no-autostart --batch --homedir "$PWD/$root/gnupg" --import "$root/source/$v.KEY"
for release in 115.15.0esr 128.0esr; do
  gpg --no-autostart --batch --homedir "$PWD/$root/gnupg" --faked-system-time 1725148800 \
      --status-fd 1 --verify "$root/mozilla/$release-SHA512SUMS.asc" "$root/mozilla/$release-SHA512SUMS"
  expected=$(grep -F "win64/en-US/Firefox Setup $release.exe" "$root/mozilla/$release-SHA512SUMS" | cut -d' ' -f1)
  file="$root/mozilla/$release-Firefox%20Setup%20$release.exe"
  printf '%s  %s\n' "$expected" "$file" | sha512sum -c
  7z x -y "-o$root/mozilla/$release" "$file"
done
expected=$(grep -F "win32/en-US/Firefox Setup $v.exe" "$root/mozilla/$v-SHA512SUMS" | cut -d' ' -f1)
printf '%s  %s\n' "$expected" "$root/mozilla/$v-win32.exe" | sha512sum -c
7z x -y "-o$root/mozilla/$v-win32" "$root/mozilla/$v-win32.exe"
7z x -y "-o$root/download/npp" "$root/download/npp.8.8.8.portable.x64.zip"
7z l "$root/gimp/gimp-3.2.4-setup.exe"
```

The GIMP archive listing exposed only the PE sections and installer overlay, containing the marker `Inno Setup Setup Data (6.7.0)`. The available p7zip did not extract application files. The reviewed innoextract pull-request snapshot `f1fe6f8da13e0e60aa0010afc2428c549c26aca0` advertises support through 6.5.4 and was not built or run. The verified GIMP source and setup PE were still inspected. [Extractor change](https://github.com/dscharrer/innoextract/pull/202)

Reuse the January 2020 `stock-x86.json` and `stock-x64.json` under `$root/catalogs/` from the [M2.9 report](2026-12-09-m2-updated-baseline.md). In this run the original JSON outputs were unavailable locally. They were regenerated to exact pins using a cold copy of `win7-m2-updated-baseline-lab.qcow2` and its sibling `win7-baseline.qcow2` under the original graphics migration source directory. Use an offline copy and set `image` to its absolute path. The QEMU image operations below read the originals. The scratch NTFS file can be sparse and large. Both source images stayed closed to VM execution.

```bash
out="$root/catalogs"
mkdir "$out"
qemu-img info --output=json --backing-chain "$image" > "$out/chain.json"
qemu-img dd -f qcow2 if="$image" of="$out/mbr.bin" bs=512 count=1
read -r offset size < <(python3 -B tools/win7-mbr-ntfs.py "$out/mbr.bin" "$(jq -er '.[0]["virtual-size"]' "$out/chain.json")")
opts=$(jq -nc --arg file "$image" --argjson offset "$offset" --argjson size "$size" \
    '{driver:"raw",offset:$offset,size:$size,file:{driver:"qcow2",file:{driver:"file",filename:$file}}}')
(
  trap 'rm -f -- "$out/windows.ntfs"' EXIT
  qemu-img convert -O raw "json:$opts" "$out/windows.ntfs"
  for pair in 'x64 System32' 'x86 SysWOW64'; do
    read -r arch folder <<< "$pair"
    LC_ALL=C 7z x -y -ssc- -tNTFS "-o$out/files" "$out/windows.ntfs" \
        "Windows/$folder/*.dll" "Windows/$folder/*.exe" "Windows/$folder/*.drv" \
        "Windows/$folder/*.cpl" "Windows/$folder/*.ocx" "Windows/$folder/*.sys"
    LC_ALL=C python3 -B tools/pe-dependencies.py catalog "$arch" \
        "$out/files/Windows/$folder" "$out/stock-$arch.json"
  done
)
python3 -B tools/test-pe-dependencies.py
tools/scan-dpi-app-inventory.sh "$root" "$root/scan"
tools/scan-dpi-app-inventory.sh "$root" "$root/repeat"
diff -qr "$root/scan" "$root/repeat"
```

Use the package architecture for payloads and x86 for the setup stubs. The scanner compares normal and delay imports and follows forwarders, separating decoded API-set candidates from physical stub matches. It scopes each provider directory separately. Main payload directories contain the core executables and DLLs; Firefox uninstaller and ClearKey subdirectories, Notepad++ updater and supplied plugin directories are separate scans. Each import is a dependency edge for that module. The scanner regression suite passed 5/5. Delay loading, optional module use, actual loader precedence, activation context, registry state and operating-system bootstrapping remain runtime questions. Exact NUL-terminated ASCII API-name matches are corroborating strings; they establish neither a call nor runtime module selection. Gecko and Notepad++ findings use the corresponding source. No import table rewrite, Win7 startup, registry or system-file modification, VM operation, or full disk hashing was performed.

## Results against January 2020 Windows 7

The native catalog matched `d3c09f211be28ab51bb1339a8a0158f4054089e004521a8678aee8c8261c3beb`. WOW64 matched `ac3488b36b53760c0ccca39fe85df4a68fcc299bf15d230c7d50b1ffa10e6ace`. All four Windows76 DPI names are absent from both cataloged User32 exports. Shcore is absent in both catalogs. No import edge in any decoded normal or delay table named one of the four exports. The dynamic source findings below apply to the pinned source and have matching PE strings.

| Scan scope | Normal / delay edges | Static results |
|---|---:|---|
| Firefox 115 AMD64 core | 5,836 / 664 | 5,066 export hits, 123 ambiguous API-set edges, one ambiguous module edge, 1,310 unresolved API-set edges before testing provider alternatives. Core includes an i386 service installer scanned separately. |
| Firefox 115 x86 core | 5,981 / 663 | 5,219 export hits, 119 ambiguous API-set edges, one ambiguous module edge, 1,305 unresolved API-set edges before testing provider alternatives. |
| Firefox 128 AMD64 core | 5,765 / 663 | 5,154 export hits, 1,210 physical API-set candidates, 12 ambiguous API-set edges, 13 missing named exports and 39 unresolved API-set edges. Core includes an i386 service installer scanned separately. |
| Notepad++ AMD64 main | 590 / 0 | 589 hits and ordinal 381 unresolved in the flat System32 model. The embedded manifest requests Common Controls v6. See the side-by-side check below. |
| Notepad++ AMD64 updater and bundled plugin directories | 725 / 0 | All 725 matched in their scanned scopes. These utilities and plugins are outside the first editor workload. |
| GIMP i386 setup PE | 150 / 3 | All 153 matched. Delay imports are `GetLogicalProcessorInformation`, `GetNativeSystemInfo`, and `MessageBoxA`. Payload contents and dependencies BLOCKED. |

Firefox's extracted `setup.exe`, uninstall helper and separate i386 service installers showed 165 normal edges each, all matched. In a separate normal-table-only pefile read, the outer i386 SFX executables resolve all four available normal edges for each 115 build and all five for 128. Full SFX import scans are BLOCKED by delay-directory RVAs with no bytes available through the parser (`0x34df8` on 115 and `0x1f130` on 128, reported size `0x80`). This does not establish a malformed publisher executable. Separate ClearKey scans reported the absent sibling directory provider `mozglue.dll`. Reusing the core module list as additional provider metadata resolves all of those edges. The 115 ClearKey scopes still have 19 stock/package UCRT overlaps each. The 128 ClearKey subdirectory's 103 normal edges all reach export candidates with the core directory visible.

### Firefox 115 provider collisions

The Firefox package bundles API-set DLLs and `ucrtbase.dll`; the January 2020 system also carries them. The raw `unresolved_api_set` count includes collisions. It does not represent that many missing APIs. There is also a stock and package `d3dcompiler_47.dll!D3DCompile` delay-import collision. For the raw ambiguous and unresolved rows, reran the resolver in two static models, keeping only the stock or only the package record for each filename shared by the two lists. In both models 1,427 AMD64 and 1,418 x86 rows reach an export. Seven per architecture still fail, all delayed in `xul.dll`:

- `api-ms-win-core-winrt-l1-1-0.dll`: `RoActivateInstance`, `RoGetActivationFactory`.
- `api-ms-win-core-winrt-string-l1-1-0.dll`: `WindowsCompareStringOrdinal`, `WindowsCreateString`, `WindowsCreateStringReference`, `WindowsDeleteString`, `WindowsGetStringRawBuffer`.

The two models expose possible providers and make no runtime loader preference claim. Core `firefox.exe` and `xul.dll` carry PE OS and subsystem versions of 6.1. The original 115 package remains the browser control under Mozilla's documented OS support boundary. [Mozilla support](https://support.mozilla.org/en-US/kb/firefox-users-windows-7-8-and-81-moving-extended-support)

### Firefox 128 independent blockers

The package's `firefox.exe` and `xul.dll` have 10.0 PE OS and subsystem versions. `xul.dll` already has hard edges to absent exports, including `bcryptprimitives.dll!ProcessPrng`, `kernel32.dll!GetSystemTimePreciseAsFileTime`, `GetCurrentApplicationUserModelId`, `GetCurrentPackageFullName`, and `ntdll.dll!RtlAddGrowableFunctionTable`. Across core DLLs there are ten missing normal and three missing delay entries. The delayed names are `ole32.dll!RoGetAgileReference` and User32's `CreateSyntheticPointerDevice` and `InjectSyntheticPointerInput`.

The 39 unresolved API-set edges include 21 normal synchronization imports across seven modules (`WaitOnAddress`, `WakeByAddressAll`, `WakeByAddressSingle`), 17 WinRT-related normal/delay edges, and one normal `xul.dll` edge `api-ms-win-shcore-scaling-l1-1-1.dll!GetDpiForMonitor`. The latter is a separate API from the four Windows76 exports even though the same API name also appears in Mozilla's dynamic Shcore lookup. These findings make a four-export-only launch experiment unsuitable for this version.

### Notepad++ side-by-side check

The AMD64 portable PE declares Common Controls assembly 6.0.0.0 and legacy `dpiAware=true`. The root `comctl32.dll` does not export ordinal 381. The source calls `LoadIconWithScaleDown` in the DPI manager, which is an ordinary Common Controls dependency. Microsoft documents that v6 is selected by an application manifest and documents the API on Vista and later. [Common Controls versions](https://learn.microsoft.com/en-us/windows/win32/controls/common-control-versions) · [LoadIconWithScaleDown](https://learn.microsoft.com/en-us/windows/win32/api/commctrl/nf-commctrl-loadiconwithscaledown)

A second read-only pass over the same cold copy extracted just the common-controls candidates using the same partition source and `LC_ALL=C 7z x -y -ssc- -tNTFS "-o$out/actctx" "$out/actctx.ntfs" 'Windows/WinSxS/*common-controls*/comctl32.dll'`. The sparse scratch partition was removed. Parsing the export tables found all 23 editor Common Controls imports in each AMD64 v6 candidate, versions `6.0.7601.17514`, `6.0.7601.23403` and `6.0.7601.24483`. Ordinal 381 is a direct named `LoadIconWithScaleDown` export in all three. The `6.0.7601.24483` AMD64 file hashes to `31626b41f196a331cf67bf959c3a1424934bf4b8b0ae197e7edc833e4353ed0d`. As negative control AMD64 v5.82 has 22/23 and no ordinal 381. The manifest and cold binaries provide a side-by-side match for the flat scan's sole unresolved editor import. Actual module selection stays a required stock control.

## Verification status

- **PASS** — Five publisher-matched artifact pins, both accepted catalog hashes, 5/5 scanner regression cases, and two byte-identical repeat scans of the same inputs across 24 scopes and 72 report files.
- **BLOCKED** — GIMP application payload and full Firefox outer SFX delay decode. The GIMP setup PE and the decodable Firefox normal outer imports were assessed separately.
- **NOT RUN** — Any application install, launch, provider routing, GUI workload, rollback, Authenticode validation, or full disk SHA-256. No VM was launched or modified.

### Reproduce the Firefox 115 collision check

Use the local JSON generated above. This changes the in-memory provider list for each query only.

```bash
PYTHONPATH="tools:${PYTHONPATH:-}" python3 -B - "$root" <<'PY'
from collections import Counter
import importlib
import json
from pathlib import Path
import sys

resolver = importlib.import_module("pe-dependencies").Resolver
root = Path(sys.argv[1])
for path in sorted((root / "scan").glob("fx-115*-core/dependencies.json")):
    scan = json.loads(path.read_bytes())
    arch = scan["arch"]
    stock = json.loads((root / "catalogs" / f"stock-{arch}.json").read_bytes())
    local = [m for m in scan["modules"] if m.get("arch") == arch and "error" not in m]
    overlap = {m["module"].lower() for m in local} & {
        m["module"].lower() for m in stock["modules"]
    }
    for prefer in ("stock", "local"):
        system_records = [m for m in stock["modules"]
                          if prefer == "stock" or m["module"].lower() not in overlap]
        package_records = [m for m in local
                           if prefer == "local" or m["module"].lower() not in overlap]
        model = resolver(stock | {"modules": system_records}, package_records, arch)
        counts = Counter(
            model.resolve(r["requested"], r["symbol"], r["importer"])["leaf"]
            for r in scan["dependencies"]
            if r["status"] in {"unresolved_api_set", "ambiguous_api_set", "ambiguous_module"}
        )
        print(path.parent.name, prefer, dict(counts))
PY
```
