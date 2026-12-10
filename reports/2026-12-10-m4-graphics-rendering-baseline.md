# M4.1-A graphics fixture preparation

Started at `f87d8a93b4fcedd365a6b5ac1430393bb6092f16` from `m3/npp-dpi-integration`. The Notepad++ observations remain GDI and DirectWrite-to-GDI-DC visible, and DirectWrite default, retain and DirectX 11 blank. This report records a static source review and cross-build. Guest execution, feature-level outcomes, recorded screenshots and root cause are pending. [Renderer observations](2026-12-10-m3-npp-stock-rendering.md) · [Scintilla review, Windows 7 bounds and diagnostic interpretation](../research/graphics/rendering-baseline.md)

## Build and static verification

Nixpkgs revision `2786a2a72088ecf32aea5b3ec52099e6a7cff78f` supplies the existing `win32` and `win64` MSVCRT shells. Compiler output reports GCC 16.2.0 and MCF threading for both architectures, with MinGW-w64 14.0.0 headers and GNU Binutils 2.46. Native media used xorriso 1.5.8.pl02 and ISO readback used p7zip 17.05. The pinned PE scanner uses pefile 2024.8.26. Reproduction commands from the topic root:

```bash
out=build/m4/graphics-rendering-final
tools/build-graphics-rendering.sh "$out"
# Point catalog_dir at the retained M2.9 catalog directory.
for arch in x86 x64; do
    nix develop --offline --no-write-lock-file .#default --command \
        python3 -B tools/pe-dependencies.py scan "$catalog_dir/stock-$arch.json" \
        "$out/media/$arch" "$out/scan-$arch" --label "M4.1-A $arch"
done
7z x -y -tIso "-o$out/iso-readback" "$out/media.iso"
diff -qr "$out/media" "$out/iso-readback"
( cd "$out/iso-readback" && sha256sum --check SHA256SUMS )
sha256sum --check "$out/SHA256SUMS"
```

The build helper records the exact cross command and tools, builds the two media trees independently, checks each EXE and creates fixed-time Joliet/Rock Ridge images. Both media trees and ISOs were byte-identical. ISO extraction matched all files in the staged directory and all four content hashes.

| Artifact | SHA-256 |
|---|---|
| x86 fixture | `37d6270021114af1ae4f750bab092cee3db1fa726cbb013c6fa15d2e7e217c32` |
| AMD64 fixture | `b31fa62437d690bdffb9f332f7ac57813e0bce33f43b8689cf0eda38397741d8` |
| `media.iso` and `repeat.iso` | `2f0fd63123071d5b8a73566be5541969beecc56602ab78c4b8cc0448d7c63f85` |
| x86 PE report | `57a447474aad2b6db77585023eb440d948c44b36549172bcc7ea483f30979d6d` |
| AMD64 PE report | `e8344fbe8751815a28c8723b0f99eaaaa3cdde54a3228bdc6f4dde2ea005096b` |

PE checks confirmed x86 PE32 and AMD64 PE32+, console subsystem and OS/subsystem headers 6.1, zero timestamps, ASLR/NX and an as-invoker, system-DPI-aware manifest declaring Windows 7 compatibility. Both import GDI32, Kernel32, MSVCRT, NTDLL and User32 only, with no delay-import table or app-local runtime DLLs. D2D, DirectWrite, D3D11, DXGI and DWM are looked up dynamically from system paths. The loader uses system-only search flags when supported and a fully qualified system DLL path with altered search order on older baselines. Graphics DLL absence can be logged separately from process startup.

The catalog comparison used x86 `ac3488b36b53760c0ccca39fe85df4a68fcc299bf15d230c7d50b1ffa10e6ace` and AMD64 `d3c09f211be28ab51bb1339a8a0158f4054089e004521a8678aee8c8261c3beb`. There were 152 x86 and 158 AMD64 import edges with matching export candidates. Each includes one API-set provider ambiguity for `Kernel32!GetLogicalProcessorInformationEx`. Both the recorded physical API-set DLL and its KernelBase schema host export the symbol in both architectures. Actual loader routing remains a runtime observation. [Catalog identity](2026-12-09-m2-updated-baseline.md)

## APP-LAB run

Use the existing offline APP-LAB profile. Record guest and snapshot IDs, display and acceleration settings, OS, KB evidence, and graphics driver identity. The ISO includes [manual commands and observation keys](../lab/graphics-rendering.txt). In an empty writable guest directory run `D:\run.cmd x64` with the ISO attached read-only. Substitute its drive letter when needed. Use `D:\run.cmd x86` for the optional same-profile WOW64 pass. Each runner invocation writes a fresh profile and case transcript directory, including display-controller WMI details and per-case exit codes.

The inventory case records OS, GDI DPI, DWM, enumerated adapters and individual D3D11 hardware/WARP feature-level attempts. The rendering cases report actual selected D3D adapter, target setup, drawing and presentation API results where applicable. Keep the viewport uncovered and save labeled screenshots of the blue marker and text. A visual key records the operator's observation independently of API and readback results. To reproduce a single case, pass e.g. `D:\run.cmd x64 hwnd-software` from a new scratch directory.

**PASS** pinned cross-builds, deterministic executables and ISO, PE checks, static catalog scan, and ISO readback. **NOT RUN** Windows rendering, loaded provider verification, device/driver capability assumptions, visual checks, and full disk hashing. No VM, driver, system or host settings were changed.
