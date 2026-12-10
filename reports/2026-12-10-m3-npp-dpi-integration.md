# M3.4-D Notepad++ app-local DPI adapter

Started at `004847960ab95884686208def1603905c38a5812` on `m3/npp-dpi-integration`. The unmodified GCC editor is accepted for launch, visible UTF-8, edit/save and exact saved bytes on Windows 7. A complete Find, reopen and clean-exit trace remains part of the manual control. Default DirectWrite remains an independent M4 issue. No VM was launched or changed in this slice. [Source-build guest evidence](2026-12-10-m3-npp-source-runtime.md)

## Inputs

| Input | Identity |
|---|---|
| Notepad++ 8.8.8 source | Upstream `9d87ac96d14d10224d6f8f0c1b3033b1b61cb969`, official tag archive SHA-256 `e465d81140f97bfd34a9659f944ca6625af96f0fb51e454fcc2af3774accb590` |
| Unmodified AMD64 portable control | Accepted M3.4-C `notepad++.exe` SHA-256 `e59b949cd3b364261e5fd0802782e6539dc7f810191f64f481af1cabbd94f72e` |
| AMD64 provider | Reused M3.3-D DLL SHA-256 `9cb26144ea2a48a0491113ffc071884c04641f8d7a14fce69e702597611c1973` |
| UTF-8 fixture | Exact M3.4-C input `bfedc05d2bab8555c689ee77c24746d738f05abb4eba46d71f8621ee68182c60`, expected output `3b8dad5aa345c90d77e19cd396072ef82cede55d0f2e89d99da96137d1cd58cb` |
| Win7 comparison | Accepted January 2020 AMD64 catalog `d3c09f211be28ab51bb1339a8a0158f4054089e004521a8678aee8c8261c3beb`, Common Controls v6 `6.0.7601.24483` file `31626b41f196a331cf67bf959c3a1424934bf4b8b0ae197e7edc833e4353ed0d` |
| Nix toolchain | nixpkgs `2786a2a72088ecf32aea5b3ec52099e6a7cff78f`, existing `win64` MSVCRT shell and native `default` media shell |

[Accepted provider hashes](2026-12-10-m3-w76dpi-cross-layout-runtime.md) · [Control build and exact source provenance](2026-12-10-m3-npp-source-control.md) · [Call-site inventory](../research/compatibility/dpi-app-inventory.md)

## Adapter and trace

The build wrapper applies an exact-text, opt-in source overlay to the pinned extraction. The only modified Notepad++ translation unit is `dpiManagerV2.cpp`. Its native function initialization and awareness APIs retain their original code, and Scintilla and the Find dialog source are untouched. The manifest uses the same vendor-equivalent build step as M3.4-C. The private adapter owns four separate pointers and leaves the upstream pointers available as fallbacks.

| Call | Provider eligibility and fallback |
|---|---|
| `GetDpiForSystem` | Ready provider and positive result with preserved LastError. The upstream native or GDI fallback remains available. |
| `GetDpiForWindow` | `GetWindowThreadProcessId` must identify an own-process HWND. A positive result with preserved LastError may be used. Other cases follow the upstream window query and system fallback cascade. |
| `GetSystemMetricsForDpi` | Allowlisted edge, frame, padding, caption/menu height and scrollbar metrics at 96/120/144/192. A zero result is valid only when the provider preserves the sentinel. Minimum-track size, cursor and other unreviewed selectors follow the upstream path. |
| `AdjustWindowRectExForDpi` | Exact tested ordinary captioned and single-menu tuples only, with valid rectangle and sampled target DPI. The provider receives a copy. Copy back only on TRUE with preserved LastError. Otherwise use the original upstream call with the original rectangle. |

Find can send a live `WS_EX_WINDOWEDGE` tuple that is outside the allowlist. Its `WM_GETDPISCALEDSIZE` handler may never run on Windows 7. The Progress window also uses an unsupported tool/popup combination. Retain the caller's existing fallback for both. The APP-LAB plan accepts a valid observation of an unsupported or unexercised rectangle case and does not infer a production rectangle success. No synthetic provider calls are injected into the editor workload. [Provider bounds](../research/graphics/w76dpi-cross-layout.md)

`W76_NPP_DPI=1` opts into loading and logging. `0` logs the disabled arm. With the variable unset the adapter follows upstream without opening a trace or probing the DLL. In trace modes, a private `w76dpi-trace-PID.log` must be created before any provider load. A trace file error leaves upstream routing. The logger keeps process-lifetime handles and appends complete records. It preserves LastError around observation and restores the selected API's outcome. A PID collision with a pre-existing log also leaves upstream routing. Use fresh private arm directories.

The provider path is formed from the running executable's absolute drive-letter directory. The loader rejects reparse files, checks the final DOS pathname using the opened handle, requires the pinned size and computes SHA-256 through Windows CryptoAPI before loading. The file remains open without write or delete sharing. A preloaded module of the same basename is refused. `LoadLibraryExW` uses `LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR | LOAD_LIBRARY_SEARCH_SYSTEM32` with no insecure retry. The mapped module path and owner of each returned address must match before publishing any function pointers. The loader assumes the private APP-LAB directory is controlled by the maintainer, including its registry and activation context. It is an app-local experiment within that trust boundary. The secure-search flags require the relevant Windows 7 loader update present in the January 2020 profile. [Loader flags](https://learn.microsoft.com/en-us/windows/win32/api/libloaderapi/nf-libloaderapi-loadlibraryexw) · [Address ownership](https://learn.microsoft.com/en-us/windows/win32/api/libloaderapi/nf-libloaderapi-getmodulehandleexw) · [Final DOS paths](https://learn.microsoft.com/en-us/windows/win32/api/fileapi/nf-fileapi-getfinalpathnamebyhandlew)

`LOADER` records show the request and outcome, expected or verified hash, and actual address and module owner per export. `APP` records originate from the real DPI manager wrappers and carry arguments, chosen route, raw provider result/error, fallback result/error if selected, and final result/error. Provider placeholders on `attempted=no` rows are unused. The caller's incoming LastError is replaced with a private sentinel only for the provider call. The original value is preserved on provider success and restored before upstream fallback. `DIAG` rows record actual process awareness, desktop GDI logical axes, monitor count and owned-window outer/client geometry observed at query time. They contain no provider invocation and are excluded from routing counts. Geometry is in the caller's observed Win32 coordinate space.

## Reproduce

From the repository root, set `archive` to the verified tag archive and `control` to the verified M3.4-C media directory containing `APP`, `FIXTURE`, `SOURCE`, and `SHA256SUMS`. Set `provider` to the verified accepted AMD64 DLL. Use fresh output locations.

```bash
root=build/m3/npp-dpi-integration
mkdir -p "$root"
g++ -std=c++20 -Wall -Wextra -Werror -pedantic -fsanitize=undefined \
    -fno-sanitize-recover=all -Isrc/npp-dpi lab/npp-dpi-policy-test.cpp -o "$root/policy-test"
"$root/policy-test"
for run in a b; do
    nix develop --offline --no-write-lock-file .#win64 --command \
        tools/build-npp-source-control.sh "$archive" "$root/$run" --dpi-adapter
    nix develop --offline --no-write-lock-file .#default --command \
        tools/make-npp-dpi-iso.sh "$root/$run" "$control" "$provider" "$root/media-$run"
done
cmp "$root/a/source/bin.x86_64/notepad++.exe" "$root/b/source/bin.x86_64/notepad++.exe"
diff -qr "$root/media-a/media" "$root/media-b/media"
cmp "$root/media-a/media.iso" "$root/media-b/media.iso"
nix develop --offline --no-write-lock-file .#default --command \
    python3 -B tools/check-npp-source-control.py "$root/a/source/bin.x86_64/notepad++.exe" \
    "$vendor_pe" "$catalog" "$comctl6" > "$root/pe-comparison.json"
nix develop --offline --no-write-lock-file .#default --command \
    objdump -f -p "$root/a/source/bin.x86_64/notepad++.exe" > "$root/pe-editor.txt"
nix develop --offline --no-write-lock-file .#default --command \
    objdump -f -p "$provider" > "$root/pe-provider.txt"
```

Compiler and linker pins follow M3.4-C. The pinned Windows compiler is GCC 16.2.0, GNU Binutils 2.46 and MinGW-w64 14.0.0 with MCF Gthread 2.5.1. GNU Make 4.4.1, Python 3.14.10, pefile 2024.8.26 and xorriso 1.5.8.pl02 are used for builds, reports and media. The host routing fixture exercises the actual dispatch template with injected outcomes. It covers disabled/absent, input gate, positive and valid zero results, provider refusals, upstream error preservation and failure-atomic rectangle scratch behavior. It does not execute Win32 APIs.

## Verification results

Two independent clean pinned builds exited 0. The instrumented executables, both static archives, portable directories, PE comparison JSON and ISOs matched byte for byte. Scintilla source and archives also match the accepted unmodified build. Joliet enumeration found all 440 files and extraction reproduced the media directory. All 439 content hashes passed verification from the ISO readback. A modified copy of the provider failed the packaging hash gate before any media output was created.

The instrumented editor is AMD64 PE32+, Windows GUI, version 8.8.8.0, with timestamp zero, the same embedded manifest as the vendor and M3.4-C control, and ASLR, high-entropy VA and NX flags. Its 739 normal edges comprise 738 export matches and one inherited API-set ambiguity that reaches an export in the Common Controls v6 model. There were zero delay edges. The five added import names against M3.4-C are Kernel32's `CompareStringOrdinal`, `GetEnvironmentVariableW`, `ReadFile` and User32's `GetWindowThreadProcessId`, `IsProcessDPIAware`. No original import was removed and no imported module was added. Neither the provider nor its four functions are statically imported. The embedded hash bytes match the accepted DLL digest and the unchanged AMD64 provider has all four expected ordinals.

| Artifact | SHA-256 |
|---|---|
| Instrumented portable editor | `e91b387a372572d6ad2b904066471e63dbaee2be880808730346014710f47de9` |
| Scintilla static archive | `7f9664edd984402ee73f3916448bb02dcf44dd17bea831a79c9675a1784c2f0b` |
| Lexilla static archive | `b022330cb6fd540e8911321759262f1025a243baec15e64fb3dec0c15f2b27f9` |
| `media-a/media.iso` and `media-b/media.iso` | `8b4e763acdef59cf414ddaa55cf5b5e9d0cf1bb4755defc307a628575bc637cc` |

**PASS** host policy tests under UBSan, adapter compile with strict format warnings, clean build repeat, PE/cross-catalog inspection, provider pin and export check, and ISO readback/repeat. **NOT RUN** Win7 loader execution, production DPI routing, captured guest awareness or geometry, GDI application workload, rollback, and full disk hashing. Local output is under ignored `build/m3/npp-dpi-integration/`. No settings changes, system-file changes, OS version changes or hooks were made.

## Manual APP-LAB comparison

Follow the [staging, launch and verification commands](../lab/npp-dpi-integration.txt). The ISO contains the instrumented build, the exact upstream rollback build, the original inputs and pinned DLL, and a staging script for disabled, absent, present and rollback arms. The disabled arm has the DLL on disk and must leave it unloaded. The absent arm must log file open failure and continue. The present arm must log the verified owner for each export, actual provider-routed applications of the query and metric paths, and an upstream fallback. Independently collect actual module paths while the app is running. Keep the vendor workload and unmodified source control results separate. Record GDI mode, editor/Find behavior, exact saved bytes, clean exits and reopen in each arm. No evidence of visible improvement or successful guest routing is claimed here.
