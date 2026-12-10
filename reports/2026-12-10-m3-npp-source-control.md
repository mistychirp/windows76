# M3.4-C Notepad++ AMD64 source-build control

Started from Windows76 `c8e949fab9a3fa48889343e52565c5ab2d7b1a21` on `m3/npp-source-build`. The maintainer reported completing the vendor workload in GDI mode. The captured APP-LAB evidence established the pinned vendor launch and WinSxS module path, and the final fixed-content transcript remains pending. Default DirectWrite rendering remains an M4 issue. This session provides a native Windows PE build and static validation. APP-LAB execution and full disk hashing are NOT RUN. [Vendor observations](2026-12-10-m3-npp-stock-rendering.md)

## Inputs

| Input | Exact identity and verification |
|---|---|
| Notepad++ upstream | `v8.8.8` resolves to `9d87ac96d14d10224d6f8f0c1b3033b1b61cb969`. The GitHub tag archive from the previous inventory hashed to `e465d81140f97bfd34a9659f944ca6625af96f0fb51e454fcc2af3774accb590` and was verified before each extraction. |
| Vendor comparison PE | Official AMD64 portable ZIP SHA-256 `b8bc370b76653c194caf32450056030be580b9fa97348fb31b2e2e61ee8d2393`. Extracted EXE `2eb210e12403b121eb5bd02aaf10e5bcd816d82abad13e785e23c7be245843a6`. |
| January 2020 reference | AMD64 JSON catalog `d3c09f211be28ab51bb1339a8a0158f4054089e004521a8678aee8c8261c3beb`. AMD64 WinSxS Common Controls v6 `6.0.7601.24483` file SHA-256 `31626b41f196a331cf67bf959c3a1424934bf4b8b0ae197e7edc833e4353ed0d`. Reused the exact saved M3.4-A files. |
| Flake | nixpkgs `2786a2a72088ecf32aea5b3ec52099e6a7cff78f`, NAR hash `sha256-f/VVvxf5RsQgWVhUtefoca5ktVg0DA2bnkMOcmSnozo=`. `win64` is the existing `mingw-msvcrt-x86_64` shell. |

[Artifact inventory and catalog acquisition](2026-12-10-m3-dpi-app-inventory.md) · [Upstream source tag](https://github.com/notepad-plus-plus/notepad-plus-plus/tree/9d87ac96d14d10224d6f8f0c1b3033b1b61cb969) · [Upstream BUILD.md](https://github.com/notepad-plus-plus/notepad-plus-plus/blob/9d87ac96d14d10224d6f8f0c1b3033b1b61cb969/BUILD.md)

## Linux build adaptation

The pinned `BUILD.md` documents both MSVC v143 and a GCC build exercised by upstream under Windows MSYS2. The upstream `PowerEditor/gcc/makefile` supplies the Windows 7 `_WIN32_WINNT` and `NTDDI_VERSION` defines, GUI/Unicode linker flags, static linkage, portable data and nested Scintilla and Lexilla recipes. It uses C++20 for the editor and C++17 for the two static libraries. The bundled Boost.Regex sources are included through upstream's Scintilla settings. No host Boost substitution was made.

- The Linux wrapper drives the upstream root-relative make invocation and explicitly propagates target `g++`, `ar`, `ranlib`, and `windres` to nested builds. It replaces the `cmd //C` prebuild in the Unix branch with the exact quoted version values from upstream source. The generated header reports Scintilla 5.5.7, Lexilla 5.4.5 and Boost.Regex 1_85.
- Upstream GCC's `manifest.rc` embeds the base manifest, which requests Common Controls v6, Windows 7 support and `asInvoker`. Upstream's MSVC properties also add `dpiAware.manifest`. The Linux wrapper combines those two original XML inputs in its extracted build tree, preserving the vendor's declared system awareness, legacy awareness flag and GDI-scaling setting. It groups the three settings in one XML container, matching the vendor manifest. An intermediate build that copied the fragment as-is produced three separate containers and was set aside. This is a build resource adaptation for vendor parity. The application and DPI-query translation units remain upstream bytes.
- The link keeps upstream release and static flags and adds `--no-insert-timestamp` for deterministic PE metadata. The wrapper only writes in a fresh output directory. The GUI subsystem, architecture and final imported symbols are checked independently after compilation.

[Upstream GCC makefile](https://github.com/notepad-plus-plus/notepad-plus-plus/blob/9d87ac96d14d10224d6f8f0c1b3033b1b61cb969/PowerEditor/gcc/makefile) · [Upstream MSVC props](https://github.com/notepad-plus-plus/notepad-plus-plus/blob/9d87ac96d14d10224d6f8f0c1b3033b1b61cb969/PowerEditor/visual.net/notepadPlus.Cpp.props)

Attempts are retained locally. A bare Nix-store compiler-wrapper invocation stopped at missing `mcfgthread/gthr.h`. Adding the include path got through compilation, but `LIBRARY_PATH` alone did not expose `-lmcfgthread` to the cross linker. The exact pinned `nix develop --offline --no-write-lock-file .#win64` shell supplies the thread package's include and link paths and built the initial GCC-manifest-only executable. It remained a diagnostic build. The sandbox required scoped access to the existing Nix daemon. No host configuration change or Visual Studio install was needed. GCC emitted a preprocessor warning from MCF Gthread when the upstream symbolic Windows 7 constant appeared before its SDK definition. The source define and the resulting link were reviewed through the actual imports.

## Reproduction commands

Fetch only the publisher archive if the verified local copy is unavailable. Reuse the versioned PE inventory's vendor EXE, catalog and exact v6 assembly. Use fresh output paths.

```bash
root=build/m3/npp-source-build
mkdir -p "$root"
archive="$root/npp-v8.8.8.tar.gz"
curl -fLsS https://codeload.github.com/notepad-plus-plus/notepad-plus-plus/tar.gz/refs/tags/v8.8.8 -o "$archive"
for run in final-a final-b; do
  nix develop --offline --no-write-lock-file .#win64 --command \
      tools/build-npp-source-control.sh "$archive" "$root/$run"
  nix develop --offline --no-write-lock-file .#default --command \
      tools/make-npp-source-control-iso.sh "$root/$run" "$archive" "$root/media-$run"
done
cmp "$root/final-a/source/bin.x86_64/notepad++.exe" "$root/final-b/source/bin.x86_64/notepad++.exe"
diff -qr "$root/media-final-a/media" "$root/media-final-b/media"
cmp "$root/media-final-a/media.iso" "$root/media-final-b/media.iso"
nix develop --offline --no-write-lock-file .#default --command \
    xorriso -read_fs norock -indev "$root/media-final-a/media.iso" -find / -type f -exec echo --
nix develop --offline --no-write-lock-file .#default --command \
    7z x -y -tIso "-o$root/iso-readback" "$root/media-final-a/media.iso"
diff -qr "$root/iso-readback" "$root/media-final-a/media"
pe="$root/final-a/source/bin.x86_64/notepad++.exe"
nix develop --offline --no-write-lock-file .#default --command \
    python3 -B tools/check-npp-source-control.py "$pe" "$vendor_pe" "$catalog" "$comctl6" \
    > "$root/pe-comparison.json"
nix develop --offline --no-write-lock-file .#win64 --command \
    x86_64-w64-mingw32-objdump -f -p "$pe" > "$root/pe-source-objdump.txt"
nix develop --offline --no-write-lock-file .#default --command \
    objdump -f -p "$vendor_pe" > "$root/pe-vendor-objdump.txt"
```

Build tools used Nix 2.35.6, MinGW-w64 14.0.0, GCC 16.2.0 with MCF threads 2.5.1, GNU Binutils 2.46, GNU Make 4.4.1, Python 3.14.10, pefile 2024.8.26, and xorriso 1.5.8.pl02. Raw tool and compiler logs, PE artifacts and media remain in ignored `build/m3/npp-source-build/`.

## PE and Windows 7 dependency comparison

Both builds report AMD64 PE32+, Windows GUI, and file version `8.8.8.0`. The GCC executable has PE OS header 4.0 and subsystem 5.2 from the upstream GNU link. The vendor header uses 6.0 for both. The Windows 7 SDK defines and actual import resolution are independent checks of the intended target. Both executables declare ASLR, high-entropy VA and NX. The local PE has timestamp zero, no Authenticode certificate, and GNU linker 2.46. The signed vendor PE reports linker 14.44 and the terminal-server-aware flag.

| Scope | Normal / delay | Catalog result |
|---|---:|---|
| Source build, flat directories | 734 / 0 | 731 matches, two missing named Common Controls functions, one API-set provider ambiguity whose physical path reaches an export |
| Vendor, flat directories | 590 / 0 | 589 matches and one missing Common Controls ordinal |
| Source build, with pinned WinSxS Common Controls v6 | 734 / 0 | All 734 reach export candidates, including the named `GetWindowSubclass` and `LoadIconWithScaleDown` |
| Vendor, with pinned WinSxS Common Controls v6 | 590 / 0 | All 590 reach export candidates, including ordinal 381 |

The remaining source ambiguity is `Kernel32!GetLogicalProcessorInformationEx` forwarded through `api-ms-win-core-sysinfo-l1-1-0`. The physical AMD64 DLL exports it and the same catalog identifies `KernelBase` as the schema host, which exports it too. Runtime loader selection is pending. The source-build portable package includes no separate GCC or C++ runtime DLL. The source build imports `msvcrt.dll` (153 edges) and `ntdll.dll` (11 edges), the only two added module names. No `libstdc++-6.dll`, `libgcc_s_seh-1.dll`, `libmcfgthread-2.dll`, `libwinpthread-1.dll`, UCRT, or VC runtime DLL was seen in the import table. The static link consumes the pinned GNU and MCF runtime libraries. The EXE contains all four DPI lookup names as strings, with no normal or delay import for any of the four. The complete JSON records 207 source-only and 64 vendor-only distinct import keys, including named Common Controls imports where the vendor uses ordinals. These are static observations and do not predict every dynamic load.

## Reproducibility results

Two clean builds in `final-a` and `final-b` both exited zero. The EXEs, Scintilla and Lexilla archives, portable directory trees and normalized PE reports compared byte for byte. The embedded manifest matched the official PE's normalized XML tree. Comparing both extracted source trees to the pinned inputs found only the combined main manifest and the generated version header outside the build output directories.

Both standalone ISOs were identical, with volume ID `W76NPP_CTRL`, fixed UTC timestamps, and a 220-file content manifest. All manifest entries verified at staging. Joliet-only enumeration exposed all 221 on-disc files including the manifest. A 7-Zip readback compared byte for byte against the staged tree.

| Output | SHA-256 |
|---|---|
| `notepad++.exe` | `e59b949cd3b364261e5fd0802782e6539dc7f810191f64f481af1cabbd94f72e` |
| `libscintilla.a` | `7f9664edd984402ee73f3916448bb02dcf44dd17bea831a79c9675a1784c2f0b` |
| `liblexilla.a` | `b022330cb6fd540e8911321759262f1025a243baec15e64fb3dec0c15f2b27f9` |
| Generated `NppLibsVersion.h` | `84f583e37890d317378205f1a00b18bacef196a9f99a674aa18981c9f2ec39e1` |
| Combined manifest input | `fd7c1d356cedfb152a54ab74407f9a98390f1762712dff08fca54ca910932e48` |
| `FIXTURE/input.txt` | `bfedc05d2bab8555c689ee77c24746d738f05abb4eba46d71f8621ee68182c60` |
| `FIXTURE/expected.txt` | `3b8dad5aa345c90d77e19cd396072ef82cede55d0f2e89d99da96137d1cd58cb` |
| `media-final-a/media.iso` | `fcff67f8e6ca932c3eddc4005f001927ec6fc9c93915f76790618d28f0ea0f9c` |

**PASS** pinned source build, source comparison, manifest match, PE and catalog review, executable/archive/ISO repeat and media readback. **NOT RUN** Windows 7 startup, actual module selection, GUI workload, rollback, and full disk SHA-256.

## Manual APP-LAB run

Use the attached ISO's [manual GDI workload](../lab/npp-source-control.txt) with a disposable offline APP-LAB snapshot. Use a fresh source-build directory and compare the same fixed fixture with the original vendor build. Run `certutil` on the copied EXE and fixture, record actual loaded CRT and Common Controls module paths, record the Find dialog and rendering result, check the exact saved bytes with `fc /b`, and reopen and close cleanly. Save the machine and snapshot identity and the two run logs. Discard the scratch portable state or revert the snapshot and detach the ISO for rollback.

The ISO includes the upstream portable data, GPL text and library notices, the complete pinned upstream source archive and the local build tooling. The media is local research output. No vendor executable, proprietary DLL or generated ISO is tracked. A separate public distribution would need review of the distribution terms for the linked MinGW/MSVCRT toolchain components and their license and source obligations.
