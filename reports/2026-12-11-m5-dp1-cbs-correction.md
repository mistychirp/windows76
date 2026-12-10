# M5.2-B.1 — native CBS recognition failure and correction

2026-12-11. Continue from `0d878ec5f80c3c4362253bb88c78b176a1f236cf` on `m5/developer-preview-1`. [Corrected retry commands](../docs/developer-preview-1.md) · [Engine model](../docs/update-engine.md) · [Original build](2026-12-10-m5-dp1-update-engine.md)

## Supplied runtime evidence

Archive `/run/media/misty/Ventoy/guest-receipts(4).tar.gz`: **PASS** SHA256 `b386c7522f85f7c867b4c29882e1d3b76ed15648740e900b6779feabe253b07c`, 7125 bytes, 10 regular entries. Inspected as data using Python `-I`/tarfile, without extraction or script execution. BOM-aware UTF-16/UTF-8 decoding required; one supplementary UTF-8-only analysis failed decoding, then the corrected BOM-aware analysis passed. Raw archive retained unchanged; no private raw receipts committed.

- **PASS native engine loading / before:** receipt identifies engine=0.1.0, dp0=unadopted, current=none, previous=none, RESULT PASS; independent before.exit.txt records 0.
- **FAIL adopt and inspect:** each prints `M2.9 required CBS package state not Installed` and independently records exit1. failures.log preserves both failures. These are baseline-check failures, not package or app execution results.
- **PASS diagnostic query:** cbs-exit.txt records Exit=0. Parsed 1280 exact key/CurrentState records; all values equal 0x70/112. QFE lists all seven KBs, but QFE is corroboration only, not the replacement acceptance guard.
- No install receipt appears; maintainer reports no update installation attempted. No new guest, snapshot, engine/OS/provider hash, NIC or host-chain receipt supplied. Do not infer a fresh provenance audit from the engine status. Win7/M2.9/DP0 context is retained from prior accepted evidence and maintainer report.

## Diagnosis and exact accepted primary identities

Old code enumerated CBS keys and marked a KB installed when **any key containing that KB substring** had state112. It necessarily rejects the observed platform update (zero KB2670838 substrings), and could wrongly accept arbitrary subpackages in place of a primary. The primary rollup also is not named for its KB. Both mappings were already recorded in the accepted [M2.9 servicing report](2026-12-09-m2-updated-baseline.md#updated-lab-guest-results) and [authenticity review](2026-12-09-updated-baseline-authenticity-review.md). Names, AMD64 identity fields and versions agree with the newly supplied registry records.

All identities below have `CurrentState=112` in the archive:

| KB | Exact required primary CBS identity | Old substring matches |
|---|---|---:|
| KB3020369 | `Package_for_KB3020369~31bf3856ad364e35~amd64~~6.1.1.1` | 3 |
| KB3125574 | `Package_for_KB3125574~31bf3856ad364e35~amd64~~6.1.4.4` | 383 |
| KB2670838 | `Microsoft-Windows-PlatformUpdate-Win7-SRV08R2-Package-TopLevel~31bf3856ad364e35~amd64~~7.1.7601.16492` | 0 |
| KB4490628 | `Package_for_KB4490628~31bf3856ad364e35~amd64~~6.1.1.2` | 3 |
| KB4474419 | `Package_for_KB4474419~31bf3856ad364e35~amd64~~6.1.3.2` | 49 |
| KB4536952 | `Package_for_KB4536952~31bf3856ad364e35~amd64~~6.1.1.3` | 3 |
| KB4534310 | `Package_for_RollupFix~31bf3856ad364e35~amd64~~7601.24544.1.9` | 219 |

## Scoped correction

Engine **0.1.1** uses the table in `src/update-engine/baseline.h`; production and host tests share its decision/diagnostic function. Win32 I/O opens each exact full key under HKLM CBS Packages using only `KEY_QUERY_VALUE | KEY_WOW64_64KEY`, queries CurrentState, closes handles, and requires successful open/query, REG_DWORD, four bytes and state112. OS/build/native-AMD64 guard remains. No enumeration, QFE substitution, alternate package version, arbitrary installed subpackage or superseded-state acceptance.

Every call diagnoses all seven rows even if one fails: KB, exact expected identity, numeric open/query errors, value type/size, observed decimal state (or unavailable), PASS/FAIL and reason. Open error2 identifies a missing primary, error5 denied access; a failed open reports query_error=NOT_RUN. The native command returns1 if any row fails. Per-step redirected stdout/stderr retains these rows; failures.log retains the aggregate failure. No registry writes, additional update, elevation or policy change.

`lab/dp1-step.cmd` selects **new** Tools/UpdateEngine-0.1.1 and `C:\W76-DP1-02`; refuses either existing text or exit receipt. Existing 0.1.0 executable, `C:\W76-DP1-01`, DP0 files, engine history/logs and original transfer remain in place. Engine state format and w76dpi package are unchanged. No application/provider rebuild.

## Host/static verification

**PASS:** 136 exact-CBS fixture scenarios in `tools/test-update-baseline.cpp`, including independently transcribed observed identities, each missing primary, near-match/prefix/subpackage, other version/architecture, QFE-only (no registry evidence), registry open/query errors2/5, ERROR_MORE_DATA234, wrong type/size, non-installed states0/64/80/96/128, and complete seven-row diagnostics after a failure. These inject registry I/O; they do **not** exercise native Win32 registry calls.

**PASS:** existing16 portable-core engine tests. **PASS:** final native cross-build and byte-identical repeat. Same pinned GCC16.2.0/MinGW14/binutils2.46 shell, static compiler runtime, OS/subsystem6.1 and existing asInvoker manifest. **PASS static scan:** 2 PE copies, 388 import edges, 386 export_found, 2 inherited API-set ambiguities (Kernel32!GetLogicalProcessorInformationEx, one per binary), zero input issues. Removed enumeration import accounts for two fewer edges than 0.1.0; loader behavior is not inferred.

Exact commands from topic checkout (build/scan/staging outputs require fresh paths on repeats):

```bash
mkdir -p build/m5/dp1-cbs-fix-evidence
g++ -std=c++17 -O2 -Wall -Wextra -Werror -Wpedantic tools/test-update-baseline.cpp -o build/m5/dp1-cbs-fix-evidence/test-baseline
build/m5/dp1-cbs-fix-evidence/test-baseline
g++ -std=c++17 -O2 -Wall -Wextra -Werror -Wpedantic -DW76_HOST_TEST src/update-engine/main.cpp -o build/m5/dp1-cbs-fix-evidence/w76update-host
python3 -I tools/test-update-engine.py build/m5/dp1-cbs-fix-evidence/w76update-host
bash tools/build-update-engine.sh build/m5/dp1-engine-cbs-fix-a
nix develop --offline --no-write-lock-file .#default --command python3 -B tools/pe-dependencies.py scan /home/misty/windows76/build/m3/dpi-app-inventory-worktree/build/m3/dpi-app-inventory/catalogs/stock-x64.json build/m5/dp1-engine-cbs-fix-a build/m5/dp1-engine-cbs-fix-scan --label 'Update Engine 0.1.1 CBS correction AMD64'
python3 -I tools/prepare-dp1-transfer.py build/m5/dp1-engine-cbs-fix-a/w76update.exe 'build/m5/dp1-packages/w76dpi-0.1.0-amd64.w76pkg/app/notepad++.exe' build/m5/dp1-packages/w76dpi-0.1.0-amd64.w76pkg/app/w76dpi.dll build/m5/dp0-kit-preruntime-fix-a/SOURCE/notepad-plus-plus-v8.8.8.tar.gz build/m5/dp1-transfer-cbs-fix-a --engine-sha256 feb58817ce43d2a709f5a2f6d961b8e7325a3e025f8b5aa1f50a5e605d0819d5
```

Accepted x64 catalog pin reused: `d3c09f211be28ab51bb1339a8a0158f4054089e004521a8678aee8c8261c3beb`. Archive-review JSON retained privately at `build/m5/dp1-cbs-fix-evidence/archive-review.json`. **PASS** all41 corrected transfer hashes, all38 original transfer-b hashes plus original manifest pin, original engine pin, and full byte comparison of original/corrected w76dpi package trees. Source staging includes new header/tests and exact retry README. Original transfer-a/b and original builds preserved; no artifact deletion.

| Private artifact | SHA256 |
|---|---|
| `build/m5/dp1-engine-cbs-fix-a/w76update.exe` | `feb58817ce43d2a709f5a2f6d961b8e7325a3e025f8b5aa1f50a5e605d0819d5` |
| `build/m5/dp1-transfer-cbs-fix-a/SHA256SUMS` | `7715a3bf607b71cb362b4e0475dc8646b95622f941482aba97fd157561880a40` |
| unchanged `.w76pkg/manifest.txt` | `a7079e5ad813015eceb9875db86e92b7de475cb288748372efb7136c0e3f94c7` |

Transfer absolute path: `/home/misty/windows76/build/m4/presentation-isolation-worktree/build/m5/dp1-transfer-cbs-fix-a`.

## Retry and limits

Follow [the exact corrected handoff](../docs/developer-preview-1.md): verify engine/package pins, copy to a new per-user0.1.1 tools directory, run before/adopt/inspect separately with fresh02 receipts, require seven PASS rows and zero exits, then install/after/explicit opt-in. Stop on any unexpected result. Continue existing bounded fallback/control/rollback/reinstall sequence only after baseline checks pass. Collector uses explicit `-Output C:\W76-DP1-02`; retain01 alongside02 and use existing cold extraction after normal shutdown. No new OS installation or servicing required. Returning to the original executable is possible because it remains intact, but reintroduces its known CBS rejection; do not delete state/journals to revert an installed component.

**NOT RUN:** corrected native CBS API/permissions behavior, 0.1.1 native loading, adoption, inspection, subsequent update installation, app workload, rollback/recovery, Win7 CMD wrapper/collector. Maintainer execution is the next gate. Original native loading PASS does not establish corrected-build execution. No agent guest launch, elevation, registry mutation, update installation, application rebuild, new research campaign, host/disk/firmware change or main merge. No VM image accessed; structural disk checks and full-image hashes **NOT RUN**, not needed for this source/build-only correction. Existing DP0 editor-byte, independent staging, snapshot rollback, Aero and licensing gates remain open. Topic publication authorized; merge/physical deployment remain separately approval-gated.
