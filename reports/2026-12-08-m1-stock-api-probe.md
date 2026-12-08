# M1 stock API probe — first lab run

Date: 2026-12-08. Evidence: maintainer-supplied terminal output in the project chat; transcribed here. Source checkpoint: branch m1/api-probe, reported build inputs match the recorded flake hashes. The lab build preceded the fast-forward from ac66dc7 to 95a5be2, and the staging run followed it. The maintainer supplied both PE reports and the staging terminal output. The build-input hashes were checked by the staging helper.

## Build

Command: `bash tools/build-m1-probes.sh`. Both repeated builds matched, the script completed successfully, and xorriso produced a 267-sector transfer ISO. Reported hashes:

| Artifact | SHA-256 |
|---|---|
| lab/m1-api-probe.c | 14bacee055b52ae6f87533b0804dcb2bdd3fe905a9ad02827418682b17fac4a1 |
| lab/m1-api-stock.cmd | 296406f773dffccf96038f1fe84ad5dc33e1a05f53be5b2241c76ed49a33e2a4 |
| tools/build-m1-probes.sh | abdae021409d8eff6d698ea84109061ba7f1323e190e2298f9bb776809917bf6 |
| api-x64.exe and rebuild-x64.exe | 7e679131715008c23a3bcf2f1597ffac861b488b819a43fd2750fd0cbe950c2d |
| api-x86.exe and rebuild-x86.exe | 8601c085ebe11ec61434d3b2b577b482ad299aa16873eaa316d67ca4ccec3db1 |
| run.cmd | 3d3158c9bc3a07064af95dafcd4bff318a5ac10548d15a1a7d69f1dddfe27876 |
| probes.iso | 183e8dc7fe0baa782e9abe939b0d00c73c637bb32718e100d0a98cd1cac4b366 |

T0 build, repeat comparison and PE report review PASS. Both executables have OS/subsystem 6.1, console subsystem, ASLR and NX compatibility; PE32 I386 and PE32+ AMD64 respectively. Both import only GDI32, KERNEL32, USER32 and MSVCRT, with no delay import directory or static IsWow64Process2/GetDpiForWindow import. ISO determinism was not tested.

## Runtime

Evidence: complete `build/m1/api/lab/serial.log` supplied by maintainer. Both architectures emitted begin/end JSON events, all eight case exit codes matched the stock runner's expectations, and the final marker was `M1-STOCK-END aggregate=0`.

| Case | Expected exit | x64 | x86 | Observation |
|---|---:|---:|---:|---|
| native | 0 | 0 | 0 | Direct and dynamic GetNativeSystemInfo both reported architecture 9 (AMD64). |
| missing | 0 | 0 | 0 | Nonexistent export unresolved, error 127. |
| wow64 | 3 | 3 | 3 | IsWow64Process2 unresolved, error 127. |
| dpi | 3 | 3 | 3 | GetDpiForWindow unresolved, error 127. |

Native x64 requested modules were in C:\Windows\system32; WOW64 x86 modules were in C:\Windows\syswow64. The resolved GetNativeSystemInfo address owner was kernel32.dll in the corresponding directory. Missing exports reported null address owners.

T1 stock lab dynamic lookup cases PASS (8/8). Modern API invocation and behavioral compatibility are NOT RUN because the exports are absent. No VxKex behavior has been tested. The independent staging repeat passed all eight cases. `diff -u build/m1/api/lab/serial.log build/m1/api/staging/serial.log` produced no output; the staging log SHA-256 was `d61202707b4024001e2311ed678a81c12274c9173b9b14edb1d174cff32515fa`. The staging helper verified base, BIOS and probe hashes before execution and base hash afterward. A separate `sha256sum --check ../../build/m0/baseline/base.sha256` also returned OK. The helper reached serial output after qemu-img check; full raw QEMU exit and image-check logs were not supplied. T1 stock repeat PASS.

## Next action

Preserve raw local logs. The next independent engineering experiment is a small explicit-load Windows76 DLL implementing a documented missing API for the AMD64/WOW64 target. M1 external-layer rights/build gates remain unresolved; the prototype is parallel work, not completion of M1 or M2. No changes to the frozen base or external compatibility-layer installation are authorized by this report.
