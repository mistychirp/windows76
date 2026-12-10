# DP0 → DP1: corrected CBS retry / M5.2-B.1

M5.2-B.1 / engine 0.1.1 candidate, 2026-12-11. The original 0.1.0 engine loaded but adoption/inspection failed its incorrect CBS substring guard. Preserve `C:\W76-DP1-01`, the old `Tools\UpdateEngine-0.1.0` executable, the installed DP0 and the existing guest. Do not delete engine state/logs or repeat Windows setup. The corrected native check and subsequent installation are **NOT RUN**. Do **not** reinstall Windows or retire DP0. Use the existing verified DP0 installation or a separately protected clone. No guest was launched by the agent. [Engine/package design](update-engine.md) · [DP0 runtime](../reports/2026-12-10-m5-dp0-runtime.md)

## Inputs and prerequisites

- Accepted M2.9 Win7 SP1 native AMD64, DP0 manifest `2751cedc1b811a79749b38d32d7358526e5c4006cfff5d38e71b762aa12982a4`. Existing user config/documents retained; immutable inputs must match. If changed, stop rather than reinstall/overwrite silently.
- Record clone/snapshot, offline NIC state, build/KBs, resolution, GDI DPI, DWM/Aero and graphics identity. Independent fresh-child repeat, snapshot rollback, Aero and M2.10-B extension STAGING remain open. No new physical approval implied.
- Transfer the existing private **directory** `build/m5/dp1-transfer-cbs-fix-a` read-only using the established private workflow. No network repository or modified Windows media needed. Example guest drive `D:`. Do not run any vendor installer. Keep transfer private; reviewed upstream source/recipes are in SOURCE.
- Independently trusted engine SHA256: `feb58817ce43d2a709f5a2f6d961b8e7325a3e025f8b5aa1f50a5e605d0819d5`.
- Independently trusted package **manifest** SHA256: `a7079e5ad813015eceb9875db86e92b7de475cb288748372efb7136c0e3f94c7`.
- Read package metadata/source before use. Same-media SHA256SUMS alone is not publisher authentication; compare pins to this separately trusted record.

## 1. Bootstrap native engine, preserve DP0

Standard-user CMD. Close DP0/optional editor instances before version transitions. Commands are exact for the first run; if tool directory/receipt paths exist, inspect and retain them, do not overwrite. No elevation or policy bypass for native engine.

```bat
certutil -hashfile D:\w76update.exe SHA256
certutil -hashfile D:\w76dpi-0.1.0-amd64.w76pkg\manifest.txt SHA256
```

Require the exact pins above. Then create a **new** managed tools directory (stop if it exists):

```bat
if exist "%LOCALAPPDATA%\Windows76\Tools\UpdateEngine-0.1.1" echo STOP: existing tool directory must be reviewed
mkdir "%LOCALAPPDATA%\Windows76\Tools\UpdateEngine-0.1.1"
copy /b D:\w76update.exe "%LOCALAPPDATA%\Windows76\Tools\UpdateEngine-0.1.1\w76update.exe"
certutil -hashfile "%LOCALAPPDATA%\Windows76\Tools\UpdateEngine-0.1.1\w76update.exe" SHA256
```

Do not paste the copy after a STOP; require successful creation and matching destination hash. Native bootstrap is a per-user EXE copy only. `dp1-step.cmd` makes fresh text receipts under `C:\W76-DP1-02`, refuses overwriting a step receipt and returns the exact native exit. Stop on unexpected nonzero; keep failure receipts. No repeated completed DP0 experiments are required before starting this incremental slice.

## 2. Inspect, adopt, install and exercise

```bat
D:\dp1-step.cmd before
D:\dp1-step.cmd adopt
D:\dp1-step.cmd inspect
```

Run each command separately and stop on any unexpected nonzero. `before` must identify engine=0.1.1, dp0=unadopted, current=none and previous=none for this reported guest; stop and review if different. `adopt` and `inspect` must each print seven exact primary identity rows, each with open_error=0, query_error=0, value_type=4, value_bytes=4, observed_state=112, result=PASS; final RESULT PASS and exit0. A missing key (open_error=2), denied access (5), query error, malformed value or non-112 state must block progress. Do not install updates, elevate, edit the registry or weaken this check to make it pass. Inspect must also print VALID for the unchanged w76dpi0.1.0 package.

Only after both checks pass, proceed one step at a time:

```bat
D:\dp1-step.cmd install
D:\dp1-step.cmd after
D:\dp1-step.cmd opt-in
```

The last command waits for the optional editor to close. It creates an isolated portable workspace under `Windows76\UpdateEngine\UserData`, copies existing DP0 config once, enables `W76_NPP_DPI=1` only for that process, and loads the exact M3 provider. Original DP0 files/config are unchanged. `status` must report w76dpi0.1.0 and the inspected package hash. `install` alone does not launch/enable DPI in any app.

In the optional editor, record renderer/config/DPI; use GDI if needed as an app-local setting. Create UTF8 text in managed workspace scratch, Find/save/close/reopen. Obtain actual bytes during this run to close the deferred editor-byte gate if practical. At144 DPI compare APP metric traces with the existing M3 expectations: provider scroll26 versus fallback39, edge2 versus3 in the recorded context. Exact local metrics may differ; record current values, not universal constants. Inspect `LOADER verified`/owner rows, APP provider routes and explicit unsupported/fallback rows. At96 DPI do not claim visible or numerical scaling improvement merely from loaded DLLs.

Then test safe unavailable-provider fallback in a **different workspace**, without deleting/renaming files in the active one:

```bat
D:\dp1-step.cmd fallback
```

This arm requests routing but intentionally omits the DLL, matching the prior M3 absent-provider test. Require `open-failed` / `fallback-unavailable`, normal editor operation and no fabricated provider success. It is not global DPI injection and not an exact substitute for the uninstrumented DP0 control.

## 3. Existing functions and rollback

Run the separately transferred corrected smoke helper (does not overwrite installed DP0 helper). Explicit maintainer-controlled **process-only RemoteSigned** is an option after independent script/hash review for stock Restricted policy; no persistent policy changes, Bypass, root import or automatic file unblocking. Record effective policy/stop if Group Policy or remote signing rules block it.

```bat
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File D:\developer-preview-smoke.ps1 -Output C:\W76-DP1-Python-03
```

Require x86/x64 exits0 and app-local original PathCch paths. Launch the original editor separately and confirm its config/data still work:

```bat
start "" /wait "%LOCALAPPDATA%\Windows76\DeveloperPreview0\Apps\Editor\notepad++.exe" -multiInst -nosession -noPlugin
```

Close editors, then:

```bat
D:\dp1-step.cmd rollback
D:\dp1-step.cmd rolled-back
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File D:\developer-preview-smoke.ps1 -Output C:\W76-DP1-Python-04
```

First rollback must show current=none and previous=<package pin>. DP0 original editor/Python remain available. Reconfirm original editor and documents. This is component rollback, **not snapshot rollback** and not reinstalling Windows. Retained optional workspaces/config are preserved, not migrated into DP0 or deleted. Reinstall:

```bat
D:\dp1-step.cmd reinstall
D:\dp1-step.cmd reinstalled
```

On unexpected errors, capture diagnostics and use the fresh `recover` step before inspecting status. A failure after pointer commit can return nonzero even when the new pointer is present; never infer unchanged state from exit alone. `recover` validates the journal/payload and retains or restores an eligible state; conflict stops for manual review. Do not edit/delete transaction files, weaken baseline checks or rerun an existing receipt key.

## 4. Text receipt collection / cold extraction

After apps close:

```bat
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File D:\collect-dp1-receipts.ps1 -Output C:\W76-DP1-02
```

Collector copies only state/journal/human-readable logs and DPI trace names, not binaries, documents or private config. Review for personal paths before sharing. It refuses an existing `engine-evidence` directory. Native step `.exit.txt` files keep failure codes separately from printed errors. Preserve all failures including any baseline/permission/launch error.

Normal guest shutdown, then use the **existing reviewed cold read-only NBD workflow**, not a new RAW copy or live mount. Select `W76-DP1-02`, `W76-DP1-Python-03`, `W76-DP1-Python-04` in `tools/archive-guest-receipts.py` via `tools/extract-guest-receipts.sh`, with the actual approved child, NTFS UUID and fresh output path as required by that helper's usage. Preserve host shutdown/chain/check/source/hash receipts. No extractor/root operations performed by this agent. Independent staging and snapshot rollback are separate future gates, not implied by component rollback.
