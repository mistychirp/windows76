# M5.3 — external compatibility backend feasibility closure

2026-12-11. Branch `m5/developer-preview-1`, review starts at `1b87d0267415987b44e9280d043049d79d55b2bf`. **CLOSED: successful scoped feasibility investigation with deviations and unresolved servicing limitations. The original full acceptance checklist is NOT PASS.** No new VM execution, guest changes or uninstall retries in this review.

[Original unlayered failure/preparation](2026-12-11-m5-m53-b-preparation.md) · [DP1 foundation](2026-12-11-m5-dp1-runtime.md) · [Durable backend interpretation](../research/compatibility/m53-backend-feasibility.md)

## 1. Inputs and independent review boundary

| Private input | Verified bytes | SHA256 | Contents |
|---|---:|---|---|
| Guest archive, requested name `guest-receipts.tar(7).gz`, transferred locally as `guest-receipts(6).tar.gz` | 69914 | `e13c042e0a32704a0f87d5da92d80522d5941088e21d016590ba300c88b361b2` | 341 unique regular files |
| `m53-host-receipts.tar.gz` | 2893 | `fb9102b98631228131a413720bda9729b71ad1ce618090b908c7ad902e0e3e88` | 21 regular files and 2 directory entries |

Identity determined by exact size/hash, **not the mismatching local guest filename**. Both pins checked before processing. Read as data with Python `-I`/tarfile, BOM-aware UTF16/UTF8 decoding, unique safe relative names, bounded regular-file sizes, no link extraction or script execution. Host directory entries are inert; an initial file-only check rejected them and was corrected to allow safe directories while reading only regular files. Originals retained private and unchanged. No raw registry exports, personal paths, process dumps, upstream binaries or disks committed.

Private audit outputs under ignored `build/m5/m53-b-review/`: `guest-inventory.json` (341 file hashes), `host-inventory.json` (21 file hashes), `verified-summary.json` (chain, state and module assertions). This report is sanitized; paths below are public fixture paths, standard Windows locations, or disk/receipt basenames rather than personal host/user locations.

**Evidence classes:** artifact-backed = independently read supplied receipt bytes; maintainer-observed = supplied human observation, not promoted to instrumented proof; source-backed = exact reviewed source/artifact inspection; hypothesis = unproven explanation. Reading a receipt is not this agent re-executing a VM, rehashing a remote disk or independently observing its UI.

## 2. Host lifecycle — recorded controls PASS at supplied scope

Host JSON snapshots independently match the exact expected QCOW2 chain:

```text
win7-dp1-vxkex-lab-01.qcow2          [experimental child]
  -> win7-dp1-lab-01.qcow2          [frozen DP1 parent]
  -> win7-dp0-lab-01.qcow2
  -> win7-m2-updated-baseline-staging.qcow2
  -> win7-baseline.qcow2
```

`before-chain.json` has the four parents; prepared/launch/after snapshots have all five in order, QCOW2 throughout, virtual size85899345920 bytes (80GiB), dirty flags false. Child-create receipt names the expected fresh child/backing format. No merge/rebase receipt or action performed by this review.

Recorded launch argv: QEMU11.1.2; pc-i440fx-11.1/KVM/host CPU/4vCPU/8192MiB, SeaBIOS, standard VGA/GTK, experimental IDE0 disk, browser/backend CD-ROMs on IDE2/3 **readonly=on**, **NIC none**, QMP and serial file logging. Only the experimental child is attached as the writable disk. Both launch/media attachments are confirmed by argv, not live QMP inspection. Browser ISO was transferred under a different host directory but retains its expected role; the archive does not contain independent per-ISO runtime hash logs. The checked launcher source enforces the pinned browser/explicit backend hash and BIOS pin before starting; no separate runtime BIOS digest receipt is supplied. Previous local media identity/readback evidence remains in the preparation report, not relabeled as a new remote audit.

Recorded frozen DP1 SHA256:

`2d4baa6b4d9994cae1645dd84e21ead2cf368464b1316bfb1762d7171cd2c196`

The pin agrees between `dp1-parent.sha256` and `prepared.json`. `verified.txt` reports parent hash/protection/chain/check PASS; the reviewed helper's verify path compares the full DP1 hash and read-only backing modes. Parent-check and child-check receipts both state **No errors were found on the image**; QEMU exit receipt is **0**, with empty QEMU/serial logs. These are supplied host-software receipts, not this agent's direct disk access or a full audit of every ancestor byte. Freeze/full-DP1 hash and final verification are recorded; unrelated full-parent hashes were not repeated in this review.

Shutdown JSON explicitly contains **maintainer clean-shutdown attestations**; each stored note hash matches its accompanying text. QEMU exit0, clean QCOW2 checks and false dirty flags corroborate lifecycle consistency but **do not independently prove a normal Windows UI shutdown** or authenticated host attestation. No fresh guest/image operation by agent. Retain the frozen parent and experimental child; do not delete, boot the frozen parent writable, commit/rebase or retry uninstall.

## 3. Backend identity, version and installed-file correlation

Reference remains the **same** reviewed `KexSetup-Release-CI-1.2.3.2383.exe`, SHA256 `500b26634c9fbfb022511b275d5fcbc5c462ac50bfd19e94ae733fceeace3faf`, source `c8cc15d1ca1c4bbe64b67395a56f383ddda59b5d`, linked successful CI run47533511781. No alternate release substituted. Source/run association, API asset digest and static payload identity are available; independently reproduced build, verified artifact signature/attestation and redistribution rights remain unresolved. This closure does not convert a hash into publisher authentication.

**Version discrepancy explained by source and artifact, not a guessed update:** the pinned `00-Common Headers/vautogen.h` defines internal version1.2.3.2384 and InstalledVersion0x80000950; its generation configuration also records BuildNumber2384. KexVer.h documents generated version metadata/autoincrement. KexSetup/main.c uses that version; perform.c writes DisplayVersion from it. The exact retained inner setup, AMD64 KexDll and KexCfg PE version resources independently read **1.2.3.2384**. The CI workflow derives asset labels from the tag. Thus the2383 tag/filename and2384 internal/installed display version are a source/artifact label mismatch already present in this reference, consistent with guest DisplayVersion1.2.3.2384 and InstalledVersion0x80000950. It is not evidence of an independently substituted2384 release or reproducible build. Do not blame uninstall on this mismatch without direct failure evidence.

After-install inventory contains **59 hash rows: two system loaders plus57 installation-directory files**. Both loader pins match:

- Native System32/KexDll.dll: `57c11bfcfa3649a7f174d4765eb39394a3c4da3ea8641f5e0416b0cd11137364`.
- WOW64 SysWOW64/KexDll.dll: `2ec9b3b234468a3b8dd247b4f4eb7d3017b9cfd85ead29538bb9655e2432726b`.

All59 map by path/content to the existing65-file private payload inventory. Native core files map to Core64, providers to Kex32/Kex64, common data to Core. One nontrivial mapping is installed KexShl32.dll to **Core32/KexShlEx.dll**, hash `16f36ced459efc961b6ef9a54ac699377f6da7c00004aaee6dec67f6e8236a59`; source perform.c explicitly makes that rename on AMD64. All six post-install stage inventories contain the same59 path/hash rows. This establishes collected installed-file identity, not all possible system writes, in-memory page identity, or validation of every included upstream component's rights.

## 4. Stage comparison — both registry views inspected

Receipt roots `01` and `02` are capture labels, not evidence of two different VMs. OS/boot receipts and supplied chronology support successive stages; compare boot identities rather than lexicographic root order. Full IFEO query text is identical between32/64 views at each capture; this does not imply two independent physical registry stores or WOW64 application execution.

| Capture | File hash rows | Firefox target active | Explorer CPIW target active | MSI targets active | Elevation task / propagation key |
|---|---:|---|---|---|---|
| 01/before | 0; expected install paths absent | No | No | No | Not found / absent |
| 01/after-install | 59 | No | Yes | Both native/WOW64 | Present / present |
| 01/disabled, after reboot | 59 | No | No | No | Present / present |
| 01/layered, initial failed arm | 59 | Yes | No | No | Present / present |
| 02/layered, successful capture | 59 | Yes | Yes | No | Present / present |
| 02/deactivated | 59 | No | Yes | No | Present / present |
| 01/uninstalled, after later reboot | 59 | No | No | No | **Still present / present** |

IFEO/uninstall/VXsoft query errors were inspected, not interpreted from empty text. HKLM native VXsoft/uninstall registration exists after install; corresponding32-bit-view queries report not-found. HKCU configuration is visible in both queried views. Shell .vxl and associated queried registration remains after uninstall attempt. Task query exits0 at all postinstall stages; exported XML is unchanged across them, enabled/SYSTEM/highest/on-demand KexCfg action. Before-stage task queries exit1 with not-found output. Presence of this task is a system-servicing effect, not browser compatibility proof or authorization for further privileged use.

Logging is recorded disabled (EnableLogging0) in the initial disabled/failed-layered snapshots, enabled (1) in the successful/deactivated/final snapshots. Enabling logging is not evidence of successful API calls: no parsed VxKex call log or API trace is supplied. Boot identities change after initial disable, before the successful capture and before the final uninstall-stage capture, supporting recorded reboot boundaries but not independently proving every human action/order.

**Exact Firefox policy in both initial and successful active stages:** FilterFullPath is the fixture `D:\M53\firefox\firefox.exe`; KEX_DisableForChild=1, KEX_WinVerSpoof=0, KEX_StrongVersionSpoof=0, GlobalFlag0x100, VerifierFlags0x80000000, VerifierDlls=kexdll.dll. It is a full-path-filtered target, not global Firefox-name activation. TLS force flags and custom rewrite entries are zero/empty in the captured target configuration. The Firefox filtered configuration is absent in deactivated/final captures; Explorer remains active during the changed negative control, then absent in final capture. Configuration does not by itself verify browser profile, child process roles, sandbox strength or effective propagation semantics.

## 5. Browser outcomes: failed initial scope and successful deviation

### Artifact-backed initial failure

`01/browser-layered` records the explicit fresh-profile invocation, CMD output **Access is denied.**, exit **5**. Initial-layered registry has Firefox active while Explorer/MSI are off. No Firefox module listing appears in that failed capture. The original **not a valid Win32 application** dialog is maintainer-observed, not an independently measured CreateProcess193. This arm remains **FAIL**, not retroactively rescued by the later Explorer result.

### Maintainer-observed successful application use

After enabling logging and Explorer CPIW (MSI still disabled), maintainer reports CMD still failed; Win+R with explicit profile/workload arguments also failed; **direct Explorer double-click of the exact executable succeeded**. The local workload opened and Run Workload succeeded; filtering, Unicode display, Ctrl+F, new tabs, scrolling, responsiveness, touchpad gestures and Explorer-to-Firefox drag/drop worked. Maintainer reports saving/opening Troubleshooting_Information.xhtml.

These are **PASS at maintainer-observed functional scope**, corroborated by the independently reviewed loaded-browser/backend capture below. No saved XHTML/workload bytes or hashes are in the archive, no successful launch argv/profile receipt, no screenshots or automated page-result receipt. Successful double-click used **no explicit profile arguments**: isolated profile verification is **NOT ESTABLISHED**. No independent attribution of browser roles, sandbox state or GPU acceleration follows. No explicit spoof/sandbox-disabling configuration was reported; captured spoof flags are zero, but this is not a browser-sandbox security audit.

**Deviation:** Explorer CPIW and Explorer-mediated launch are part of the successful combination. This is not the original Firefox-only/CPIW-off arm passing. Broader shell integration, altered launch method and logging state prevent attributing the difference solely to one flag. The observed outcome supports a useful external-backend feasibility finding, not automatic inclusion in accepted DP1 or a narrow servicing contract.

### Artifact-backed module occurrence counts

`02/layered` contains **11 Firefox process module listings**, all readable (no BLOCKED marker), all naming the expected browser executable and **native System32 KexDll**. Counts below are number of the11 listings containing each case-normalized module path, counted once per process, **not API calls**:

| Loaded file | Processes | Installed-file SHA256 |
|---|---:|---|
| System32/KexDll.dll | 11 | `57c11bfcfa3649a7f174d4765eb39394a3c4da3ea8641f5e0416b0cd11137364` |
| Kex64/Kx.dll | 11 | `5f79d4be3f9e57efabd897a28c7cb0b4189db7ce44e38d3edb6b450c78b3681e` |
| Kex64/KxAdvapi.dll | 11 | `482240fd3e2fa2bd297403ae73d522065bb0f775ae9ca8f62297b6607ff73e0c` |
| Kex64/KxBase.dll | 11 | `23ca7752ee8e6f527bd418748b5bc874a6fa7e11f3fbd107aff6b563080256eb` |
| Kex64/KxCrt.dll | 11 | `95d8d7ae705110cec97f5bf330c026448d279c587714591707c94c5db056c18f` |
| Kex64/KxCryp.dll | 11 | `a127ad9b1394027fc241dbcadf4ea2ce6ea178ee632284a30cf3df2674fbdb64` |
| Kex64/KxNet.dll | 11 | `8f552a4145b79442c40ff460e12c5950710ee56f93657430d48912bfefcfe22c` |
| Kex64/KxNt.dll | 11 | `b030c8d3449fd8294905e0c9e401f6bb9b48dabecf2d926d47bfb8d1ec6e4a95` |
| Kex64/KxUser.dll | 11 | `890a9cd301aacf23f350d4e31371cab511d139d10fb26a7c5009be40e137409c` |
| Kex64/ucrtbase.dll | 11 | `de8d08d01291df93821314176381f3d1ae863e6c5584a7f8ea42f0b94b15ef65` |
| Kex64/KxCom.dll | 10 | `f63536a49bdcde8121445d72a376a941e907d1ca1674df0ec27560143c4ec150` |
| Kex64/dwrw10.dll | 8 | `fdc1973c4bd46d73c6f4ebaa46b1f494187bac85519982e7beb73bfb62b534b9` |
| Kex64/KxDx.dll | 3 | `3e1fb73cde9ec196e781d3fbaf03b728b753517f7a465aeb1817f7af26fa0c5b` |

Every listed path correlates with that stage's installed-file inventory and the original payload hash. This is **path-to-disk identity correlation**, not hashing loaded memory, resolving individual export owners or measuring invocation/ABI/side effects. Eleven process listings do not identify parent/content/GPU/sandbox roles. System graphics DLLs and KxDx presence do **not** prove hardware acceleration. An Explorer listing in this successful capture also contains KexDll; initial disabled/final Explorer listings have no recorded layer modules.

### Changed negative control

Maintainer reports disabling Firefox-specific activation while retaining CPIW and the same Explorer double-click yielded missing `api-ms-win-shcore-scaling-l1-1-1.dll`, then **Can't load XPCOM**. Registry/module evidence confirms the Firefox configuration is absent while Explorer remains active at deactivation capture; no Firefox modules listed. The dialog sequence itself is **maintainer-observed**, not a captured error/exit transcript. It is a changed failure from initial Win32 rejection, not proof of returning to the exact original control state. Together with the activated capture it supports a dependency on target compatibility activation in the Explorer-mediated context, not a universal loader diagnosis.

**Hypothesis, not established mechanism:** shell CPIW changes the executable-admission path while per-image backend loading addresses later dependencies. Logging and launch-method changes are additional variables. No new reverse-engineering/guest probe performed, and no need to repeat completed experiments merely to close this feasibility milestone.

## 6. Regression and attempted uninstall

**Python PASS at supplied workload scope:** both x86/x64 exit0, Python3.11.9 with correct32/64-bit results, child42, imports/paths/file_roundtrip PASS; architecture-matched original app-local PathCch provider paths. These are application self-observations, not independent provider memory/hash verification or mixed-bitness backend compatibility acceptance. There is one Python receipt set here, not paired before/after hashes as in M5.2-B.

Maintainer reports CPIW disabled/reboot before Python, original DP0 Notepad++ and DP1 engine commands. Final capture supports Explorer target absent and a new boot. **No standalone regression-stage directory or engine output receipts** are in the341 files. Editor/engine command execution is maintainer-reported; editor workload and engine regression **NOT independently verified PASS**. Existing M5.2-B evidence stays accepted at its prior scope; it cannot stand in for missing new layer-regression receipts.

**Clean uninstall: FAIL / not achieved.** Supported uninstall attempt and reboot are maintainer-reported. Final `01/uninstalled` capture has **all59 installed file path/hash rows unchanged**, both system loaders, native VXsoft/InstalledVersion/uninstall registration, queried shell registrations, enabled SYSTEM elevation task and propagation virtual key remaining. Task XML is byte-identical to other postinstall captures. Firefox/Explorer target settings and active layer module listings are absent, but **deactivation is not uninstall**. No installer/uninstaller exit/dialog log identifies exact cause; do not diagnose upstream removal bug, version mismatch or user error from directory naming alone. No retries/cleanup performed. Whole-child retention and unchanged frozen-parent verification are the recovery boundary; actual clean uninstall and a subsequent booted recovery control remain unproven.

## 7. Acceptance disposition

| Item | Result and evidence boundary |
|---|---|
| Protected experimental lifecycle | PASS for supplied chain/hash/protection/argv/exit/check receipts; normal shutdown maintainer-attested |
| External backend identity/loading | PASS for59 disk-file/payload matches and11 loaded Firefox/backend lists; binary reproduction/signature not established |
| Initial Firefox-only, CPIW-off explicit-profile arm | **FAIL**, CMD5, original dialog observed, workload not reached |
| Explorer-CPIW + target activation, direct double-click | **Scoped functional feasibility PASS**, human workload observations plus backend module evidence; explicit deviation and no isolated-profile proof |
| Deactivation control | Target configuration removed; changed missing-contract/XPCOM failure maintainer-observed; not exact baseline restoration |
| Python controls | PASS both architectures at recorded workload/provider-path scope |
| Editor / engine / full regression | Incomplete, command execution reported; no independent new output/workload PASS |
| Clean uninstall | **FAIL / not achieved**, persistent files/config/task/key |
| Original full servicing/application acceptance checklist | **NOT PASS** |

No hardware-acceleration, verified sandbox security, general website/network/TLS compatibility, saved-workload byte verification, stock-M2.9 browser control, production servicing, physical or global compatibility claim. Independent staging, snapshot rollback/booted recovery, native updater interruption recovery, editor bytes, Aero, complete machine diff/ACL audit and public distribution/licensing gates remain open. No inherited-source fork, binary redistribution, driver/security change, main merge or accepted-DP1 modification by agent.

## 8. Reproducible archive-only review and next step

Commands run: `sha256sum`/size checks on the two supplied archives; Python `-I` with tarfile member validation/BOM decode; chain JSON, argv and shutdown-note-hash assertions; all59 installed rows mapped to private payload inventory (including shell rename); normalized IFEO blocks from both views; once-per-process module-path Counters and stage disk-hash correlation; Python JSON/exit assertions. Review outputs are private JSON under `build/m5/m53-b-review/`, not raw evidence in Git. On re-review supply local archives through `$GUEST`/`$HOST`, source mirror through `$MIRROR`, retained artifact root through `$PAYLOAD`; don't execute archive content.

Source-version and payload-resource reproduction (read-only, use trusted existing pefile environment):

```bash
rev=c8cc15d1ca1c4bbe64b67395a56f383ddda59b5d
git --git-dir="$MIRROR" show "$rev:00-Common Headers/vautogen.h"
git --git-dir="$MIRROR" show "$rev:01-Development Utilities/vautogen/vautogen.ini"
git --git-dir="$MIRROR" show "$rev:00-Common Headers/KexVer.h"
git --git-dir="$MIRROR" show "$rev:KexSetup/perform.c"
git --git-dir="$MIRROR" show "$rev:.github/workflows/build.yml"
```

The generated header is UTF16LE: decode before comparing constants. Read PE FileVersion from inner KexSetup.exe, Core64/KexDll.dll, Core64/KexCfg.exe; compare installed rows against private payload-inventory.json, not downloaded replacement assets. Existing reference artifact hash/run metadata reused unchanged. No new download, build, VM execution, image hash/check, uninstall retry or broad source investigation. Repository checks: owned host9 synthetic tests, browser DOM-stand-in test, Python/shell syntax, local documentation links and Git whitespace/source-only staging. They are repository checks, not another guest experiment.

**Recommendation: next milestone is Windows76 Image Builder preparation**, based on accepted DP1/M2.9/component evidence, with external backend optional and separately governed. Scope next work to lawful input/provenance manifest, component ownership/recipe model, original desktop preservation, independent clean deployment/rollback acceptance and explicit exclusion of experimental backend state. Do not turn this experimental child or failed-uninstall state into a golden image. Do not begin Image Builder implementation in this checkpoint. Retain child and frozen parent, original private archives and all failures. Further servicing, distribution and physical work remain separate approvals.
