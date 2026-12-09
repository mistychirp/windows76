# M3.2-C w76dpi build and manual handoff

Starting commit `9fcf1a5` on `m3/win7-dpi-runtime`. Native reference input is the report and corpus at `1cbbf91` on `m3/dpi-query-reference`. See the [implementation contract](../research/graphics/w76dpi-prototype.md) for the effective system DPI investigation, geometry gates and deviations. Build target is Windows 7 SP1 AMD64 and WOW64 in the existing one-monitor, Aero GRAPHICS-LAB profile.

## Verification

| Check | Status |
|---|---|
| Host slope arithmetic with UBSan, including identity, translation, inconsistent axes, shear, narrow samples and known-DPI disagreement | PASS |
| MinGW GCC 16.2.0 x86 and AMD64 DLL and fixture repeat comparison | PASS |
| PE static review and manifest verification | PASS |
| ISO repeat comparison using xorriso 1.5.8.pl02 and normalized timestamps | PASS |
| Prototype fixture on GRAPHICS-LAB, native replay on REFERENCE and full disk hashing | NOT RUN |

Build in a fresh output directory from the topic checkout.

```bash
bash tools/build-w76dpi.sh
sha256sum --check build/m3/w76dpi/SHA256SUMS
gcc -std=c17 -Wall -Wextra -Werror -fsanitize=undefined \
    lab/w76dpi-geometry-test.c -o build/m3/w76dpi-geometry-test
build/m3/w76dpi-geometry-test
```

The output contains the media tree, ISO, byte-comparison copies, compiler version logs, four `objdump -f -p` PE reports and a SHA-256 manifest. The ISO and binaries stay in Git-ignored build output. Both DLLs export exactly GetDpiForSystem and GetDpiForWindow, with Win32 stdcall on I386 and the platform ABI on AMD64. Both use Windows GUI subsystem 6.1 and link User32, Gdi32, Dwmapi, Kernel32 and MSVCRT. The fixture uses console subsystem 6.1 and explicit path loading of its own architecture's app-local DLL. Static checks do not establish Windows 7 runtime behavior.

The binary-header check verified machine, PE32/PE32+ magic, zero timestamp, both version pairs, subsystem, ASLR and NX. The I386 COFF symbols are `_GetDpiForSystem@0` and `_GetDpiForWindow@4`. Import library groups and dynamic resolution of the two owned exports were checked statically. A per-symbol comparison against the live January Windows 7 export catalogs was NOT RUN because the local catalogs are absent. The ISO catalog contains five files: `run.cmd` and the two DLL/executable pairs.

## Artifact hashes

| Local artifact under `build/m3/w76dpi/` | SHA-256 |
|---|---|
| `media/x86/w76dpi-test.exe` | `5521eb8e1cf4a1b93e6c3a7761ee3dfa1841937232baceb6d3ab6da763690855` |
| `media/x86/w76dpi.dll` | `39ae763bfc9234e38d849bea7c3949d7a98ae707daf34a055f27c718f74f6638` |
| `media/x64/w76dpi-test.exe` | `0855dea393c1ea962d33cdb05ff4dede285e119c74c24861fd8a2cf5845b73a6` |
| `media/x64/w76dpi.dll` | `0f47c8f596526de8221324cfec070c8fe312311331da1a06d82cafd7434b75af` |
| `media/run.cmd` | `cef6ef2becb8c65fc8b39266cb3d31c965c987041de20d2c34f7b803e9a24c81` |
| `media.iso` | `859c68e2e7c77d52ec3587be9581e32ff1db1ebabb60cba0aa8e2ce2f5dfa5fb` |
| `pe-x64-w76dpi-test.exe.txt` | `9aca11cd805d16f613a87335c14af55cc2c040f692875209faa8189642d56211` |
| `pe-x64-w76dpi.dll.txt` | `30e57b1dc901c6e03831c5962eb0627b0b290f5aade7cafcb59d057790dbd2fe` |
| `pe-x86-w76dpi-test.exe.txt` | `9df31c22b9d2567ec8d9d3adc2ce29e9570444d0fe3d3654b88acca4af57520b` |
| `pe-x86-w76dpi.dll.txt` | `f8585b9089e3e1c572f4abf185bc8dfa1d9a12ddc3def7c6e2f0dd3831aea9da` |

## Manual GRAPHICS-LAB execution

Attach only the verified data ISO to the offline GRAPHICS-LAB. Use a stable one-monitor resolution and Aero. Verify the ISO on the host and the four guest-visible files against the hashes below. Replace `D:` with the actual CD drive letter. Use normal Display settings and sign out and back in when changing scale. Keep foreign test windows clear of other applications.

```bat
cd /d D:\
for %A in (x86 x64) do @for %F in (w76dpi.dll w76dpi-test.exe) do @certutil -hashfile %A\%F SHA256
run.cmd 96
rem Set the session to 150 percent, sign out and back in, then run:
run.cmd 144
```

Save the output at `%TEMP%\w76dpi-prototype-96.txt` and `%TEMP%\w76dpi-prototype-144.txt`. A full suite runs four caller processes per scale, two architectures by two modes. Each success path must preserve `0x1234abcd`, each verified invalid HWND must return 0/error 87, and each deliberately indeterminate foreign case must return 0/error 50. Each caller has 10 cases carried forward from the native corpus including the four hidden-foreign peer rows, plus 20 additional observations across visible, minimized, child, narrow and off-screen foreign windows. The native DPI column is a reference requirement for the original cases and a modeled comparison for added shapes. The DLL must leave caller awareness unchanged. A missing peer, an awareness or DPI setup mismatch, or an unexpected UNKNOWN for visible unaware 144-DPI targets fails the suite. Preserve these logs as evidence of the bounded candidate failing or being unmeasurable.

After the run, detach the ISO and preserve the transcripts and execution environment. A rerun needs only the lab workflow's routine structural checks. This session did not start either VM or change the frozen disk.
