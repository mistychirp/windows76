# M2.6 UCRT prerequisite execution

Date: 2026-12-08. Topic branch `m2/ucrt-prerequisite`, continued from
`8939e680f49c1f215966961f2b477a6484134c2c`. Both runs recorded that HEAD
with the servicing runner and media preparation changes later committed
as `487b15e`. [Preparation and package
identity](2026-12-08-m2-ucrt-prerequisite.md) · [Authenticity review](2026-12-08-ucrt-authenticity-review.md)

## Original evidence and media gate

The original Windows 11 Pro x64 transcript and JSON receipt were present
under `build/m2/ucrt-prerequisite/verification/`. Their SHA-256 values
were `a011ee9b8ce83a0ca54ffe0e690d771257be51b81002fab926ecde64c8597888`
and `f273b0ded88efaee4db90dca285801f09051fdc9c28d8591ecce21fd4ff57cf7`,
respectively. The transcript recorded build 26300, SignTool
10.0.26100.9457 and the pinned SignTool hash. It showed a Valid MSU
signature with the expected Microsoft signer and all 16 successful
signature and membership results, with zero warnings and errors.
Windows 11 build revision 26300.9974 is from the maintainer's inventory.

The local MSU was 1,034,556 bytes with SHA-256
`43234d2986ca9b0de75d5183977964d161a8395c3396279ddfc9b20698e5bc34`.
The extracted CAB was 857,963 bytes with SHA-256
`374c2ef24e52c280fbdc3a0671e967a185f617e4b03761e864f5f532ba57e7d2`.
Both match the original receipt and acquisition pins. All eight local
catalog SHA-256 values matched the acquisition report. All eight MUM
SHA-1 values matched the corresponding membership blocks in the original
transcript. An initial local check incorrectly compared the subject digest
shown for a signed catalog with its whole-file SHA-1. Correcting that
check to use the recorded whole-file catalog pins left the original
receipt, inputs and transcript intact. The authenticity gate passed
before any servicing media was constructed.

The previous offline development environment realization failed after
pinned tools were absent from the local Nix store. The host can restore
the pinned QEMU/xorriso closure from cache using `nix develop .#default`.
The guest configuration remains offline.

```bash
nix develop --offline .#default --command bash tools/prepare-ucrt-media.sh \
    build/m2/ucrt-prerequisite/verification
nix develop --offline .#default --command bash tools/run-import-redirection.sh lab --ucrt
nix develop --offline .#default --command bash tools/run-import-redirection.sh staging --ucrt
```

The media combines the pinned official MSU, the T1 stock/installed
probes, and the unchanged x86/x64 legacy CRT/Kernel32/User32 controls
from M2.2. The guest batch runs both legacy controls before and after
servicing, and emits both the collector and launcher success markers.
Use the normal guest UAC path to open a native administrator Command
Prompt, and run `D:\run.cmd` from the read-only CD. After the batch
records success from WUSA, it requests a normal restart. Open a new
elevated prompt after the restart and run the same command to verify
the state and exercise the probes.

## Offline runtime results

Host: ThinkPad, NixOS x86_64, Intel Core i7-6700HQ. Pinned QEMU
11.1.2 with KVM and four vCPUs, 8192 MiB RAM, i440FX 11.1, the
pinned SeaBIOS, standard VGA and IDE. Guest: Windows 7 Ultimate SP1
x64 6.1.7601 using the stock M0 package set. QMP confirmed KVM enabled,
the same ISO attached read-only and an empty network backend list.
The BIOS hash matched the laboratory pin. Media SHA-256:
`2f0e373dfd6e9e37616d6c432f430ec0aa607403c4db828faa18799e60a9a58a`.

| Runtime check | LAB | STAGING |
|---|---|---|
| Before install, transferred MSU hash and stock controls | PASS | PASS |
| WUSA `/quiet /norestart` exit status | 0 | 0 |
| Normal reboot confirmed by QMP and a distinct guest boot ID | PASS | PASS |
| DISM package `Package_for_KB2999226~31bf3856ad364e35~amd64~~6.1.1.7` | Installed | Installed |
| Post-reboot CBS pending check | Clear | Clear |
| Native x64 and WOW64 x86 resolution probes | PASS | PASS |
| Unmodified M2.2 legacy controls in both architectures | PASS | PASS |

The 165 WUSA status, probe and legacy result lines matched exactly.
The full logs differ in boot timestamps and raw servicing timing.
Their SHA-256 values were
`a70de1fa43d85f3979698fdf1e7cfaa7adbcf7557f2d37bbff115784df8052ff`
(LAB) and
`441d5216e040667307017fa79d164641c7ed322fca075b9f0f47a4fba05af0c2`
(STAGING). Each guest reported zero probe failures in both phases
and ended in `W76UCRT-SUITE-END aggregate=0`.

The tested UCRT entries were absent before servicing and resolved
afterward to ucrtbase in both process architectures, by both loader
name and system path. The probe printed a System32 path string even
for the x86 UCRT observations. The physical architecture comes from
the cold PE export catalogs, since WOW64 redirects ordinary System32
access and the reported module name can retain the original path format.
[Microsoft WOW64 file-system redirector](https://learn.microsoft.com/en-us/windows/win32/winprog64/file-system-redirector)
· [GetModuleFileNameW path format](https://learn.microsoft.com/en-us/windows/win32/api/libloaderapi/nf-libloaderapi-getmodulefilenamew)

The earlier ambiguous KernelBase routes
were unchanged. `SetWaitableTimerEx` and the three process-thread
attribute functions still resolved through the corresponding API-set
names to KernelBase, while explicit path loading of those physical
contract files returned 1114. The tests collected loader and
`GetProcAddress` evidence; they did not invoke those APIs.

## Cold export and dependency comparison

After QMP reported guest shutdown and QEMU exited 0, the launcher
verified the base, optical artifacts and overlay image checks. Use
the following commands in the pinned shell to collect and rescan.
Each role reads its own cold overlay and writes a separate result tree.

```bash
nix develop --offline .#default --command bash tools/collect-win7-exports.sh --ucrt lab
nix develop --offline .#default --command bash tools/collect-win7-exports.sh --ucrt staging
nix develop --offline .#default --command bash tools/scan-ucrt.sh lab
nix develop --offline .#default --command bash tools/scan-ucrt.sh staging
```

The raw inventories include the servicing state before and after the
reboot and the guest CBS log. For rollback, keep the tested disks for
evidence and return to a new disposable overlay from the frozen M0
base. The stock and updated catalogs remain separate.

Both package inventories changed from 15 to 16 recorded packages.
The only added package was KB2999226, and every pre-existing package
retained its state. Both overlay disk checks passed and the frozen M0
disk matched SHA-256
`180e6901b8e1026b93afa1dab616d85d6c22c0126745f332649d5ce29ad743ae`
before and after boot and cold collection. All optical artifacts,
including the original copies of the receipt and transcript, matched
their post-run manifest. The cold collect and scan commands exited 0
for both roles.

The two complete LAB and STAGING result trees are byte-identical
(`diff -qr build/m2/ucrt/{lab,staging}/results`). Each catalog has
24 more module records than stock. Sixteen per architecture form the
UCRT cohort, comprising ucrtbase and 15 CRT contract DLLs. The
ucrtbase and CRT runtime contract binaries report version
10.0.10240.16390 in both directories. Their PE machines are 0x8664
for System32 and 0x014c for SysWOW64. The ucrtbase SHA-256 values
are `4918f2e631ef1ae34c7863fa4f3bd7663b2fdf0fa160c0de507ed343484ac806`
(AMD64) and `ab2bbec93fa2af707d9c55b3db442dde6561d1799e53e74c7f6345252989798c`
(x86).

| Cold catalog | Modules | Catalog SHA-256 |
|---|---:|---|
| System32 AMD64 | 2,315 | `3a2f080dc2175bce86525d6049801d05efa07c8d752ec947611e9410c3390eb6` |
| SysWOW64 x86 | 1,919 | `0ed431ee7d5669a938f3748e1574fa9abeec0955448a9a5a6a3910a8250024e2` |

The separate UCRT system dependency scan found 18 physical API-set
candidate rows per architecture and 126 AMD64 or 124 x86 rows where
schema and physical evidence coexist. There were no unresolved rows
in the UCRT system cohort under the static model.

All four post-install reports match their LAB/STAGING counterparts.
Each report's module metadata and every import row identity match
the corresponding frozen-image scan in
`build/m2/dependency-inventory/pathcch-review/`. The sole import
classification changes were from unresolved API sets to matching
physical API-set chains.

| CPython package | Unresolved before | Newly matching physical UCRT rows | Unresolved after | Ambiguous rows retained |
|---|---:|---:|---:|---:|
| 3.8.10 x86 | 671 | 671 | 0 | 3 |
| 3.8.10 AMD64 | 671 | 671 | 0 | 3 |
| 3.11.9 x86 | 619 | 616 | 3 | 4 |
| 3.11.9 AMD64 | 616 | 613 | 3 | 4 |

The remaining unresolved imports are in `python311.dll`, through
`api-ms-win-core-path-l1-1-0.dll`, on both architectures:
`PathCchCombineEx`, `PathCchFindExtension` and `PathCchSkipRoot`.
The ambiguous rows remain separate in the static model even where
the owned dynamic probes resolved the names. The scanner's physical
matches establish export-chain evidence. Only the representative
contracts tested by the owned probes have runtime loader evidence.

Evidence is retained separately under `build/m2/ucrt/{lab,staging}/`.
**PASS** for receipt and pin validation, servicing, reboot and exact
package state, owned probes and stock regression controls, catalogs,
static rescans and baseline integrity. Initial offline environment
realization and the whole-file/catalog subject-digest assumption
were **FAIL**, then corrected before media creation. CPython execution
and modification, PathCch binding, and further updates were **NOT RUN**.
