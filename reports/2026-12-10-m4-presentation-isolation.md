# M4.1-B presentation isolation fixture

Started from `3d28ddbd401e6f2cd004511f5762ebe728b98267` on `m4/presentation-isolation`. The previous APP-LAB run reproduced the blank hardware paths, with DXGI device removal at Present despite successful draw and readback. The follow-up isolates a plain D3D11 clear followed by Present, with each hardware/WARP and legacy/modern case paired with and without staging readback. The ninth case uses D3D9 HAL clear and Present. [Prior runtime evidence](2026-12-10-m4-graphics-rendering-runtime.md) · [Test design and interpretation](../research/graphics/presentation-isolation.md)

## Exit receipt correction

The M4.1-A recorder emitted the exit digit flush with `>>`. A trailing digit there can become the redirection stream selector, consistent with the missing zeros and blank exit values in the old receipt. The source runner now prefixes the append redirection and clears any inherited `ERRORLEVEL` variable. The new runner uses the same prefix syntax and recorder for the graphics runs and for a non-graphics `selftest`. That mode runs the pinned fixture five times with known exit values 0–4, then checks the exact output bytes with `fc /b`. The static structure was inspected. The actual Windows batch self-test is NOT RUN. The original M4.1-A guest receipts retain their original scope. [CMD stream redirection](https://learn.microsoft.com/en-us/troubleshoot/cpp/redirecting-error-command-prompt)

## Build reproduction and outputs

Used the existing `win32` and `win64` MSVCRT shells at nixpkgs `2786a2a72088ecf32aea5b3ec52099e6a7cff78f`. GCC 16.2.0 with MCF threads, MinGW-w64 14.0.0, GNU Binutils 2.46 and xorriso 1.5.8.pl02. ISO file timestamps use fixed UTC and xorriso receives `SOURCE_DATE_EPOCH=1767225600` inside the media shell. PE scans use pefile 2024.8.26. From the repository root, set `catalog_dir` to the retained January 2020 catalogs.

```bash
out=build/m4/presentation-isolation-media
tools/build-presentation-isolation.sh "$out"
for arch in x86 x64; do
    nix develop --offline --no-write-lock-file .#default --command \
        python3 -B tools/pe-dependencies.py scan "$catalog_dir/stock-$arch.json" \
        "$out/media/$arch" "$out/scan-$arch" --label "M4.1-B $arch"
done
7z x -y -tIso "-o$out/iso-readback" "$out/media.iso"
diff -qr "$out/media" "$out/iso-readback"
( cd "$out/iso-readback" && sha256sum --check SHA256SUMS )
sha256sum --check "$out/SHA256SUMS"
```

Compiler and linker commands are in the [build helper](../tools/build-presentation-isolation.sh). Both architecture pairs and both ISOs matched byte for byte. ISO readback with p7zip 17.05 matched the staged media and all four content hashes.

| Artifact | SHA-256 |
|---|---|
| x86 `present.exe` | `55fbcca08f43f086be659750b3409d8d378dff0aaf8b79da49379f73d71381c5` |
| AMD64 `present.exe` | `e86e0c5164933cecb6bd4c008a433b229549aa1e458af6f1236601fd14ebd0d1` |
| `media.iso` and `repeat.iso` | `a7a847454e5bee679d4c971ea1b31d10ebed8a08d43c8569db23551a287ed473` |
| x86 PE report | `b5b03079857aaa48c6c3247a3144a1024d7989f0f89d63d924855f3c67c5eb84` |
| AMD64 PE report | `db98bb796051f659bf35046891ae69146e03ebe1895e2a02a8df48674d726fba` |

Both executables have the matching x86 PE32 or AMD64 PE32+ header, PE OS/subsystem 6.1, console subsystem, a zero timestamp, ASLR/NX and the system-DPI-aware Windows 7 manifest. Static imports are limited to GDI32, Kernel32, MSVCRT, NTDLL and User32. There is no delay table or app-local CRT dependency. D3D9, D3D11 and the DWM composition query use dynamic system-path loading and DXGI calls use the device's interfaces. Static inspection found no Direct2D or DirectWrite DLL references in either fixture.

The x86 and AMD64 January 2020 catalog hashes were `ac3488b36b53760c0ccca39fe85df4a68fcc299bf15d230c7d50b1ffa10e6ace` and `d3c09f211be28ab51bb1339a8a0158f4054089e004521a8678aee8c8261c3beb`. All 137 x86 and 143 AMD64 import edges reached export candidates. Both scans retained the inherited API-set provider ambiguity for `Kernel32!GetLogicalProcessorInformationEx`; the previous inspection found the named export in both the physical stub and the KernelBase route. Actual loader selection is pending. [Catalog evidence](2026-12-10-m4-graphics-rendering-baseline.md)

## Takeover verification (2026-12-10)

Resumed the existing staged implementation at `3d28ddbd401e6f2cd004511f5762ebe728b98267`; did not rebuild or replace the retained media. **PASS** all entries in the build `SHA256SUMS`, media/repeat tree comparison, byte-identical ISO comparison, retained ISO extraction comparison and its four payload checksums. Both PE report hashes match the table above; regenerating `objdump -f -p` with `LC_ALL=C TZ=UTC` matches both reports exactly. Compiler logs confirm GCC 16.2.0 and the expected architecture targets. Dependency JSON records match the executable and catalog pins and the reported 137/143 import counts. Source-to-media checks confirm exact CRLF conversion for `run.cmd` and `README.txt`, and both executables contain the source manifest. **PASS** `bash -n` and staged whitespace checks. These checks support the retained build evidence, not a newly executed build or Windows test.

```bash
out=build/m4/presentation-isolation-media
sha256sum --check "$out/SHA256SUMS"
diff -qr "$out/media" "$out/repeat"
cmp "$out/media.iso" "$out/repeat.iso"
diff -qr "$out/media" "$out/iso-readback"
( cd "$out/iso-readback" && sha256sum --check SHA256SUMS )
for arch in x86 x64; do
    LC_ALL=C TZ=UTC objdump -f -p "$out/media/$arch/present.exe" |
        diff -u "$out/pe-$arch.txt" -
done
bash -n tools/build-presentation-isolation.sh
git diff --cached --check
```

Full builds and dependency scans were not rerun; retained results were inspected. Windows CMD self-test, all graphics execution and hardware tests remain **NOT RUN**. No VM or protected disk was accessed; full disk hashing was deliberately skipped. Experimental merge remains subject to maintainer approval.

## Maintainer run on the existing profile

Attach `W76_PRESENT` as read-only media on APP-LAB. Use a fresh writable scratch directory, run `D:\run.cmd x64 selftest`, then `D:\run.cmd x64`. Keep the per-case exit receipts and logs, label blue-frame observations or screenshots, and collect the matching VBox.log and guest dxdiag without changing graphics settings. The [manual commands](../lab/presentation-isolation.txt) include the optional WOW64 repeat and read-only host and guest diagnostics.

**PASS** cross-builds, executable and ISO repeat, PE and catalog inspection, runner static inspection, ISO extraction and checksums. **NOT RUN** the Windows CMD self-test, graphics cases, host and guest diagnostic collection, and full disk hashing. The report makes no new runtime or causal attribution. No VM, driver or host configuration was changed.
