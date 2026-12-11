# M6.0 input and component readiness

2026-12-11, read-only inventory on Desktop. Paths are **actual local artifacts**, not a claim they exist on ThinkPad/Windows worker. No source ISO/VM was mounted writable and no image was built. [Architecture](../../docs/image-builder.md) · [Evidence/commands](../../reports/2026-12-11-m6-image-builder-readiness.md).

## Location keys (exact paths)

- `C` = `/home/misty/windows76/build/m4/presentation-isolation-worktree` (current checkout, now `m6/image-builder`).
- `T` = `/home/misty/Windows76-transfer` (private user-supplied package/evidence storage).
- `ISO` = `/home/misty/windows76/lab/local/en_windows_7_ultimate_with_sp1_x64_dvd_u_677332.iso`; `lab/local` resolves through the existing external-media link. Only ISO bytes read, **not adjacent frozen disks**.
- `K` = `C/build/m5/dp0-kit-preruntime-fix-a`.
- `E` = `C/build/m5/dp1-engine-cbs-fix-a/w76update.exe`.
- `D` = `C/build/m5/dp1-packages/w76dpi-0.1.0-amd64.w76pkg`.
- Private inspection outputs = `C/build/m6/readiness-a` (XML/JSON, UDF/catalog/tool reports only; no Windows image extraction/build).

## Original media / WIMs — identity and metadata PASS, servicing NOT RUN

| Available input | Bytes / SHA256 | Selected interpretation |
|---|---|---|
| ISO | 3320903680 / `36f4fa2416d0982697ab106e3a72d2e120dbcdb6cc54fd3906d06120d0653808` | Exact M0 pin; UDF volume GSP1RMCULXFRER_EN_DVD, source Ultimate/Retail/en-US. User lawful-media/license responsibility retained, not established by filename/hash. |
| `sources/install.wim` inside ISO | 2954401643 / `6439b89b59bf07dda1c3a345fc76a97f207fabf698a5946271eb676de053d62f` | Four AMD64 Client/en-US images:1 HomeBasic,2 HomePremium,3 Professional, **4 Ultimate**.6.1.7601.17514/SP1. Select4, intentionally export to sole output1; no other edition substitute. |
| `sources/boot.wim` | 168645371 / `4a658b18881575b36bdc5876ff61693c9fff19ffc386860cb5a32918c9d5881c` | AMD64/en-US PE1/Setup2, boot index2,6.1.7601.17514/SP1. Preserve both bytes/indexes for generic initial image. |
| `boot/etfsboot.com` | 4096 / `f425e135aac26b55e2bac655e62e2ce0b16255226c583d9ab43b2e93e8a6d932` | BIOS boot asset; source catalog load8 sectors. |
| `efi/microsoft/boot/efisys.bin` | 1474560 / `6283b20f30a9e7269e49bd4041999ae17b8d093b204cf06068beebd804936be4` | EFI boot asset available; catalog presence not actual UEFI acceptance. |
| `sources/ei.cfg` | 51 / `fa0c4dfd9e07e65e63499eba40fb759d870d96af059b20bd28e8d35bf589bf13` | Ultimate, Retail, VL0; preserve declared selection after index remap. |

Full WIM bytes streamed through 7-Zip's UDF reader for hashing/header/XML inspection, **not materialized as a new WIM**. XML/header index counts agree. No mounted-image, ACL or CBS integrity test implied. xorriso sees an ISO9660 stub and hidden BIOS/EFI entries with warnings/rough size estimates: do not reconstruct from that partial tree or preserve guessed LBA extents. Complete UDF inventory and exact boot asset bytes are available. Source hash/stat checks described in evidence report.

## Exact selected OS servicing inputs — all7 pins PASS

All exist at `T/updates/<filename>`. The committed [M2.9 catalog](updated-baseline-inputs.json), SHA256 `2ae25ff7bba41f1c61e1bb6ded0cf726e2ca2b1306ab656efd0aedb45c631557`, retains exact filenames/hashes; its original provenance text predates completed authenticity/runtime reviews, so use those reports for current disposition. No catalog rewrite needed.

| Order / file | SHA256 |
|---|---|
|1 `windows6.1-kb3020369-x64_5393066469758e619f21731fc31ff2d109595445.msu` | `e9fbb6b43c6fb9c1dcc8864bb7a35f29e4002830f3acbb93e0e717ae653fe76a` |
|2 `windows6.1-kb3125574-v4-x64_2dafb1d203c8964239af3048b5dd4b1264cd93b9.msu` | `7bb1796827448df30356b57ac5731bccbc1336789dc884630e8d356df2e1685b` |
|3 `windows6.1-kb2670838-x64_9f667ff60e80b64cbed2774681302baeaf0fc6a6.msu` | `9fe71e7dcd2280ce323880b075ade6e56c49b68fc702a9b4c0a635f0f1fb9db8` |
|4 `windows6.1-kb4490628-x64_d3de52d6987f7c8bdc2c015dca69eac96047c76e.msu` | `8075f6d889bcb27be6f52ed47081675e5bb8a5390f2f5bfe4ec27a2bb70cbf5e` |
|5 `windows6.1-kb4474419-v3-x64_b5614c6cea5cb4e198717789633dca16308ef79c.msu` | `99312df792b376f02e25607d2eb3355725c47d124d8da253193195515fe90213` |
|6 `windows6.1-kb4536952-x64_87f81056110003107fa0e0ec35a3b600ef300a14.msu` | `ce902e3ca99d912e6ceb2f20f6051094b9ebe555440959a52ffd201607ed8084` |
|7 `windows6.1-kb4534310-x64_4dc78a6eeb14e2eac1ede7381f4a93658c8e2cdc.msu` | `6f6b4712fc2c58d4accdb5125574944121e85914630c6e0a043a3d34123c13b1` |

Use **exact primary CBS identities** in `src/update-engine/baseline.h`, not KB substrings/QFE alone. [M2.9 accepted result](../../reports/2026-12-09-m2-updated-baseline.md), [authenticity review/CAB pins](../../reports/2026-12-09-updated-baseline-authenticity-review.md) and [CBS correction](../../reports/2026-12-11-m5-dp1-cbs-correction.md) are authoritative. Current MSU hashes identify previously reviewed bytes; no repeat SignTool campaign. Existing online WUSA+seven reboot acceptance is **not** offline DISM equivalence.

Also present in `T/updates`: KB2999226 and KB4539601 inputs; **excluded** from first profile. Their presence is not selection/permission. They were not rehashed merely for this inventory.

Retained authenticity files at `T` all rechecked:

| File | Bytes / SHA256 |
|---|---|
| verification.json |12072021 / `bd372c3fdb507ff39956546be1276c9616c9e89fbd6b60baaf23343b4821a481` |
| verification.log |514156 / `7c56d812e7f50712c4eface3ecdc25ca29768b463f85835447f71dad96ecac36` |
| top-level-verification.log |68072 / `da31165d6c485fb5da029745e0aac40e8a1eca92c6f81636edc38d0b019ff67a` |

Old `tools/verify-updated-baseline-inputs.py` assumes `build/m2/updated-baseline/packages`/verification paths, which are absent **in this checkout**. Do not recreate/symlink/populate them or rerun its preparation/VM script just to fit those defaults. M6.1 resolves the actual private paths read-only. Reuse ORDER/catalog/evidence semantics, not hardcoded output or parent-audit side effects.

## Components/tooling readiness

| Asset / available location | Exact identity / current status | M6 reuse |
|---|---|---|
| DP0 at K | manifest `2751cedc1b811a79749b38d32d7358526e5c4006cfff5d38e71b762aa12982a4`, all87 payload hashes PASS | Keep entire immutable kit/notices/source unchanged; DP0 identity0.0.0; new-image enrollment/adoption integration needs acceptance |
| Python embeds at `C/build/m5/inputs/python-archives` |3.11.9 win32 ZIP `daf24de7fb3b173e94e56a201d3f38dfedebbdc7ed1925f7aeb8ed588e2b4189`; AMD64 ZIP `009d6bf7e3b2ddca3d784fa09f90fe54336d5b60f0e0f305c37f400bf83cfd3b`; both rechecked | Prefer exact kit, avoid needless reassembly; license files retained, broad native-extension ecosystem not promised |
| PathCch inside K/Apps/Python-x86 and Python-x64 |x86 `e07931aaaef83b02f591c2bfe42d218cfbd1ffdac0bebef7b5faab85c427a6a9`; AMD64 `c0596bdffefd3f6dbc953fc3e3a4784ac74be0bf1c3a8daf573f07d10ee62cc5` | Accepted M2 app-local behavior, source `src/w76path`, existing build/tests; don't install into System32 |
| Original editor K/Apps/Editor |Npp8.8.8 source-built EXE `e59b949cd3b364261e5fd0802782e6539dc7f810191f64f481af1cabbd94f72e`; source archive at K/SOURCE pinned `e465d81140f97bfd34a9659f944ca6625af96f0fb51e454fcc2af3774accb590` and recipes all included in87 checks | Original renderer/portable config, no user session/config copied; GPL/public distribution obligations separate |
| Native engine E |0.1.1,1283584 bytes, `feb58817ce43d2a709f5a2f6d961b8e7325a3e025f8b5aa1f50a5e605d0819d5`, rechecked; repeat build/compiler/PE receipts alongside | Reuse binary/source/package/state semantics; not a general OS installer or machine provisioning service |
| Optional package D |w76dpi0.1.0 manifest `a7079e5ad813015eceb9875db86e92b7de475cb288748372efb7136c0e3f94c7`; adapter EXE `e91b387a372572d6ad2b904066471e63dbaee2be880808730346014710f47de9`, DLL `9cb26144ea2a48a0491113ffc071884c04641f8d7a14fce69e702597611c1973`; all rechecked | Seed inactive directory package, no system DPI/global injection; M3/DP1 bounds unchanged |
| Other M2 owned work |`src/w76base`, `src/import-redirection` and fixtures available | Reference code/tests only, **not** extra default machine layers/components |
| Lab/build shell |flake.lock / nixpkgs `2786a2a72088ecf32aea5b3ec52099e6a7cff78f`; Python3.14.10,7z banner17.05 (store package17.06),xorriso1.5.8.pl02,QEMU11.1.2; exact tool hashes in evidence | Linux readonly inspect/lock/plan/audit; cross compilers existing for owned binaries, no rebuild needed now |
| wimlib tools |Not found in current PATH/inspected store candidates, not in flake packages | Optional future Linux file-level tool, not required for first Windows-worker pipeline and never a CBS substitute |
| Windows worker/DISM/oscdimg |No matching binaries in inspected checkout/transfer locations; no running/accessible supported worker established | **Execution blocker**. Select Windows10 AMD64/DISM10 family; pin actual host/tool/dependencies/rights/environment before execution. Win11 REFERENCE isn't auto-selected. |
| T460p |M4 dual-boot/installation design, closed bounded signature evidence, local private driver-admission artifacts under C/build/m4/driver-admission | Reuse known IDs/native signatures; no new driver survey. Not selected for generic image; physical recovery/ESP/NVRAM/boot/input/storage gates separate. |
| Frozen DP1 / external child |Existing host/guest receipts accepted M5.2/M5.3 | Evidence only, **no image capture/source input**, no current disk access |

Candidate `/run/media/misty/Ventoy/Win10_22H2_English_x64v1.iso` exists (6140975104 bytes observed), but its content identity/edition/license/toolchain were **not** validated in this slice; it is not substituted for either source Windows7 media or a pinned worker. User supplies a supported worker lawfully; do not auto-acquire multi-GB kits.

## Blockers vs future improvements

**Blocks first built/accepted ISO, not M6.1 planning:** supported pinned Windows worker/tools, exact offline package servicing/finalization proof on fresh scratch, implemented standard-user completion supervisor/seed ACLs and first independent clean-install/enrollment acceptance. No missing selected OS/app payload identified locally.

**Does not block first generic candidate construction:** Linux-only servicing/repacking, native no-PowerShell enrollment UI, GUI Update Center/repository signing, arbitrary multi-component updater, extra editions/languages, browser/VxKex, physical/modern UEFI/USB/NVMe drivers, resolving every historical research gate. Public distribution/licensing, Aero, independent staging and physical deployment still limit the claims/release each can receive; do not silently mark them PASS.
