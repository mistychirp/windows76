# M5.2-A — DP1 native offline update candidate

2026-12-10. Branch `m5/developer-preview-1` from reviewed DP0 `3b58895ab0ecea7a44edaf36e7fb2c577aabb0c1`. [DP0 closure](2026-12-10-m5-dp0-runtime.md) · [Engine architecture/package format](../docs/update-engine.md) · [Exact runtime handoff](../docs/developer-preview-1.md)

## Deliverable

Original native C++17 Win32 AMD64 `w76update.exe`0.1.0, static compiler runtime, OS/subsystem6.1, existing system-aware/asInvoker manifest. No new runtime deployment, services, elevation, network, global injection or system/boot/trust writes. Read-only CBS guard checks selected M2.9 package state. Exact reviewed DP0 manifest adoption preserves installed files and user config. Strict directory `.w76pkg` validation, independently pinned manifest and two exact M3 payloads, new staging, retained revisions, atomic current/previous state, persistent pending journal/logs, fail-closed recovery and explicit rollback. Optional app workspace is isolated from original DP0 editor/Python. Install never auto-launches DPI.

The native engine intentionally implements only component w76dpi0.1.0 / archAMD64 / dependencyDP0.0.0.0, not an extensible arbitrary-package service. Hash pins do not authenticate a publisher; signed repository, keys and anti-rollback are specified as future requirements, not implemented security. GUI/Repository infrastructure/Image Builder are not implemented. All automatic writes are per-user managed directories; invoked editor remains a normal app, not a filesystem sandbox. Same-user malicious races and physical power-loss durability are not guaranteed.

## Inputs and private artifacts

Reused M3 adapter EXE `e91b387a372572d6ad2b904066471e63dbaee2be880808730346014710f47de9` and AMD64 provider `9cb26144ea2a48a0491113ffc071884c04641f8d7a14fce69e702597611c1973` from retained Npp integration ISO readback, not rebuilt. Exact sources: adapter `833a009c23832698b998c2719334fd819d375ccf`, provider cross-layout `e83ec67522cdcb8a51c8c1241c18d4c5347ed3d4`, upstream8.8.8 `9d87ac96d14d10224d6f8f0c1b3033b1b61cb969`. Prior bounded evidence preserved; no new DPI campaign. Expected improvement is numerical metric double-scaling correction in the tested144-DPI context, not proven visual/full-per-monitor support.

| Private artifact relative to topic checkout | SHA256 |
|---|---|
| `build/m5/dp1-engine-release-final/w76update.exe` | `df4373f93f14dd50ec4ad1855c117948cad91f5a9045b45225915b0fdc2983ce` |
| `build/m5/dp1-packages/w76dpi-0.1.0-amd64.w76pkg/manifest.txt` | `a7079e5ad813015eceb9875db86e92b7de475cb288748372efb7136c0e3f94c7` |
| `build/m5/dp1-transfer-b/SHA256SUMS` | `b62a3a35281beda842d7cbe204e0f5f4dc16435e1973b52131689fc43d4fc409` |

Transfer directory absolute: `/home/misty/windows76/build/m4/presentation-isolation-worktree/build/m5/dp1-transfer-b`. Contains native engine, strict package directory, CMD receipt wrapper, corrected smoke helper, text collector and private source/recipes. All 38 transfer manifest entries verified. Final source staging includes resource/manifest files and provider lab inputs used by the recipes; earlier transfer-a is preserved but superseded. A supplementary verification initially assumed a nonexistent layout-host.c; the retained lab/layout-host directory actually contains windows.h and dwmapi.h, both verified in the final transfer. No generated artifacts committed. Original DP0 kits, component artifacts, raw receipts and disks preserved unchanged. No input downloads in this slice.

## Verification

```bash
# Host compiler uses same portable core; test build has synthetic root/pins and failpoints.
g++ -std=c++17 -O2 -Wall -Wextra -Werror -Wpedantic -DW76_HOST_TEST src/update-engine/main.cpp -o build/m5/dp1-engine/w76update-host
python3 -I tools/test-update-engine.py build/m5/dp1-engine/w76update-host
bash tools/build-update-engine.sh build/m5/dp1-engine-release-final
# Existing accepted catalog, no guest execution:
nix develop --offline --no-write-lock-file .#default --command python3 -B tools/pe-dependencies.py scan /home/misty/windows76/build/m3/dpi-app-inventory-worktree/build/m3/dpi-app-inventory/catalogs/stock-x64.json build/m5/dp1-engine-release-final build/m5/dp1-engine-final-scan --label 'Update Engine 0.1 AMD64'
```

PASS16 host tests: adoption/immutable DP0 guard, inspect/install/status/rollback/reinstall/data preservation, invalid commands/unadopted use, metadata/architecture/dependency/baseline/version, traversal/absolute/ADS/DOS/case duplicates, wrong pin, extra/tampered/missing files, symlinks/hardlinks, corrupt state, interrupted stage/journal/commit, invalid committed revision recovery, damaged active rollback/re-activation rejection, explicit launch requirement, isolated workspace/original config, absent-provider workspace and linked config rejection. SHA256 tested against hashlib over empty and1/55/56/63/64/65/1000/65536/1000000-byte inputs. Tests are portable-core evidence, not Win32 filesystem/loader evidence.

PASS native repeat build: GCC16.2.0 / MinGW14 / binutils2.46 through unchanged pinned win64 shell. First cross-build failed Werror misleading indentation in CBS query; source corrected, successful release builds retained separately. `w76update.exe`/repeat bytes identical. PE scan of two identical copies:390 import edges,388 export_found,2 inherited API-set provider ambiguities for Kernel32!GetLogicalProcessorInformationEx (one per binary), no input issues. Catalog SHA256 `d3c09f211be28ab51bb1339a8a0158f4054089e004521a8678aee8c8261c3beb`. Imports ADVAPI32/KERNEL32/msvcrt/ntdll/SHELL32 only, no app-local compiler CRT requirement. Static candidate presence does not prove loader/runtime compatibility.

PASS host PowerShell lifecycle regression with direct stderr then exit1 catch reporting, including failing missing-marker retirement and existing-output smoke. PASS collector syntax parsing under existing PowerShell7.4.13. Windows PS2/CMD wrapper/collector execution NOT RUN. Exact Windows exit/locking/MoveFileEx/CBS/child-process behavior remains a runtime gate, not inferred from host tests. No Wine or guest run.

Reproduce private staging from the topic checkout (use a fresh output path on repeats):

```bash
python3 -I tools/prepare-dp1-transfer.py \
  build/m5/dp1-engine-release-final/w76update.exe \
  'build/m5/dp1-packages/w76dpi-0.1.0-amd64.w76pkg/app/notepad++.exe' \
  build/m5/dp1-packages/w76dpi-0.1.0-amd64.w76pkg/app/w76dpi.dll \
  build/m5/dp0-kit-preruntime-fix-a/SOURCE/notepad-plus-plus-v8.8.8.tar.gz \
  build/m5/dp1-transfer-b \
  --engine-sha256 df4373f93f14dd50ec4ad1855c117948cad91f5a9045b45225915b0fdc2983ce
```

No VM/disk was opened or changed; full protected-image hashing was **NOT RUN** (no disk evidence gate exercised). Previously accepted catalog pin was reused and checked, not regenerated. No cleanup/deletion of prior artifacts.

## Runtime handoff and boundaries

Existing DP0 or protected clone: record initial state; verify engine/package pins; bootstrap engine by standard-user copy under managed Tools; adopt; inspect/install; explicit optional editor; absent-provider fallback; original Python/editor; rollback to none; original controls; reinstall. Each native step produces human-readable output and immediate independent exit receipt under `C:\W76-DP1-01`. Text-only collector stages allowlisted journals/logs/adapter traces into that receipt directory for existing cold read-only NBD extraction. No live extraction, new RAW disk or guest launch by agent.

Controls do not require OS reinstallation. Component rollback retains original DP0 and user data; it is not snapshot rollback. Need a recorded144-DPI comparable context to demonstrate numerical correction;96 routing-only is not benefit proof. Native app traces must prove actual adapter/provider selection and unsupported fallback. Prior full-M3 limitations (independent staging, fourth rectangle API not exercised, controlled visual benefit, full PMv2) remain.

## Remaining gates

DP1 native loading/baseline checks, adoption, update/rollback/recovery and actual app trace workload **NOT RUN**. DP0 independent fresh-child repeat, snapshot rollback, Aero, deferred editor bytes and native-extension STAGING remain open. Licensing/public release not cleared. VxKex licensing/build provenance remains follow-up only; no new investigation. No main merge, physical deployment, kernel/driver install or trust weakening. This is a working locally built candidate, not accepted incremental Windows runtime evidence. Next step is the bounded maintainer-operated DP0→DP1 test, preserving failure receipts rather than expanding research.
