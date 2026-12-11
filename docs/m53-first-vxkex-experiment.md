# M5.3-B — first native backend experiment (maintainer only)

**Preparation is authorized; VM execution and installer execution by the agent are prohibited. Machine servicing is NOT approved yet.** The expanded stock-installer effects below need a separate explicit maintainer approval applying only to the new disposable child. Never install into accepted DP1. Reuse browser ISO unchanged. [Preparation/failure evidence](../reports/2026-12-11-m5-m53-b-preparation.md).

## Closure notice — historical procedure, do not repeat

M5.3 is now [closed at scoped feasibility](../reports/2026-12-11-m5-m53-feasibility-closure.md). Initial target-only arm failed; later success required Explorer CPIW/direct-double-click; clean uninstall was not achieved. Retain frozen parent and experimental child, no new VM or uninstall retry. The preparation/approval steps below preserve history and are **not fresh execution instructions**. Next recommendation is Image Builder preparation only, external backend optional/separately governed; no implementation yet.

## 1. ThinkPad: protect actual DP1 and create fresh child

Expected chain, top to bottom under `/home/misty/windows76/lab/local`:

```text
win7-dp1-lab-01.qcow2
win7-dp0-lab-01.qcow2
win7-m2-updated-baseline-staging.qcow2
win7-baseline.qcow2
```

New child: `win7-dp1-vxkex-lab-01.qcow2`. Scripts must run on **ThinkPad**, not Desktop. Do not recreate missing parents or use the Desktop M0/M1 images. Sync the published source and private ISO inputs by the established private transfer procedure; generated upstream media is not in Git. No forced branch/reset or overwritten images.

Normally shut down DP1 from its guest UI. Confirm QEMU exited, preserve existing lifecycle receipts and prohibit all concurrent VM/image-management operations for the whole freeze/hash/create maintenance window. No auto shutdown/kill. Record actual QEMU launch profile, disk/snapshot identity, clean-shutdown observation/time and last exit/chain receipts in a new text file, e.g. `build/m5/m53-b-thinkpad-01/dp1-shutdown.txt`. A QEMU exit0 alone does not prove clean guest shutdown. The helper cannot independently observe the prior guest UI shutdown: explicit maintainer attestation and receipt are required.

All three ancestors must **already** be protected read-only; helper will not silently chmod them. If this precondition fails, stop for a separately reviewed protection action, not a force-share/repair command. DP1 freeze is the authorized metadata-only removal of write bits; content remains unchanged. Returning DP1 to writable state would be a separate reviewed action only after dependent-child policy is resolved. Do not run this workflow as root.

From the ThinkPad checkout, create a new evidence directory and the actual shutdown note (do not fabricate a template PASS):

```bash
mkdir build/m5/m53-b-thinkpad-01
# Write the observed shutdown/profile details into dp1-shutdown.txt before continuing.
nix develop --offline --no-write-lock-file .#default --command python3 -I tools/m53-thinkpad-vm.py prepare \
  --evidence build/m5/m53-b-thinkpad-01 \
  --shutdown-receipt build/m5/m53-b-thinkpad-01/dp1-shutdown.txt \
  --confirm-clean-shutdown --approve-freeze-dp1
```

The script rejects visible QEMU-system processes, wrong/missing/extra chain members, non-QCOW2 formats, internal snapshots, virtual-size mismatch, writable ancestors, existing child and insufficient space. Uses normal qemu-img lock behavior (no force-share), read-only `qemu-img check` (no repair), captures full chain/version details, freezes DP1 and records its **new full SHA256**, then exclusively reserves/creates the fresh overlay. DP1 hash is not known until maintainer runs this. A failure retains any partial child/evidence and DP1 protection; never delete/retry over it. The cooperative script lock and process check cannot prevent an unrelated launcher race: maintainer-exclusive maintenance window is required. Permissions are not immutable protection against the owner/root.

## 2. Launch child with two read-only ISOs — no installer approval implied

Existing accepted harness profile in repository: QEMU11.1.2, pc-i440fx-11.1/KVM/host CPU/4vCPU/8192MiB, SeaBIOS SHA256 `ae6f6aa973aaccc143f57aa960fb035fd9de4daee4ad0cd713322f8c259e7650`, standard VGA/GTK, IDE disk, **NIC none**. Compare this to the actual ThinkPad DP1 launch receipt. If different, STOP and sync that actual profile for a focused launcher adjustment; don't guess new firmware/display/CPU settings. Script requires an exact explicit profile confirmation and BIOS pin. It does not install drivers or change host configuration.

Independent browser pin: `518022668cb4881b848ac72fe5cdecf2505060f5dfc870245d5a893d82c5e2a4`.
Backend ISO pin: use the independently recorded value from the M5.3-B report (substitute `BACKEND_ISO_SHA256` below). Both ISO files must be read-only and match pins. Example paths assume private media transferred to the matching topic build paths:

```bash
nix develop --offline --no-write-lock-file .#default --command python3 -I tools/m53-thinkpad-vm.py launch \
  --evidence build/m5/m53-b-thinkpad-01 \
  --browser-iso build/m5/m53-browser-a/browser.iso \
  --backend-iso build/m5/m53-backend-b/backend.iso \
  --backend-sha256 BACKEND_ISO_SHA256 \
  --confirm-profile pc-i440fx-11.1-kvm-host-4cpu-8192-SeaBIOS-std-gtk-nic-none \
  --confirm-experimental-boot
```

Only child attached writable; backing chain read-only, media readonly IDE2/3, QMP/serial/argv/version/exit logs fresh. Expect browser D: and backend E:, verify volume/paths before using commands. Do not change D: target path between activation and comparison. If drive letters differ, stop and use consistent reviewed substitutions everywhere. No script autostarts installer.

## 3. Before-state and **final servicing approval gate**

As standard user in the child, verify backend installer pin independently:

```bat
certutil -hashfile E:\KexSetup-Release-CI-1.2.3.2383.exe SHA256
```

Require `500b26634c9fbfb022511b275d5fcbc5c462ac50bfd19e94ae733fceeace3faf`. Source reference `c8cc15d1ca1c4bbe64b67395a56f383ddda59b5d`; linked CI metadata not reproducible-build or signature proof. Outer/selected core PEs have no certificate table; no independent artifact signature/attestation verified. No trusting an unsigned asset by changing guest security. Exact artifact/use acceptance remains a maintainer decision; no redistribution grant assumed.

Read/review the helpers and ISO manifest. Existing optional **process-only RemoteSigned** procedure can run the owned PS2 text collector; no Bypass, persistent policy change, root import or automatic unblocking. Respect Group Policy; stop if blocked. Example:

```bat
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File E:\m53-backend-receipts.ps1 -Stage before
```

Helper writes only fresh `C:\W76-M53-VxKex-01\before`; OS/boot, exact task XML/status, both registry views, full IFEO, shell/uninstall/config queries, existing system KexDll hashes, install-directory files and relevant process module paths. Native query errors have separate exit receipts; missing/access-denied keys are not silently classified as absent. Compare permission errors before proceeding. Output contains private paths/config; retain privately and sanitize sharing. Helper is not a complete registry/ACL/trust-store audit. Record applicable ACLs, before-state of any other values changed by actual setup, and all user-visible installer choices. Stop if prior VxKex/system-loader files or unrelated verifier/application configuration makes scope ambiguous.

**Request/record explicit approval of this entire scope BEFORE launching setup:**

- Only disposable `win7-dp1-vxkex-lab-01.qcow2`; accepted DP1 frozen, unchanged and recoverable.
- Addition of AMD64 System32/KexDll.dll and x86 SysWOW64/KexDll.dll; default reviewed KexDir/provider/data/font/certificate **files**, machine/user VXsoft keys/logs, uninstall registration.
- Per-image Application Verifier configuration and propagation virtual key; existing unrelated configuration preserved. No kernel/driver installation or security/trust-store changes.
- Shell COM/property handlers, .vxl associations/context integration and **SYSTEM/highest VxKex Configuration Elevation Task**. These are explicitly machine effects, not per-user Update Engine actions.
- **Initial stock defaults enabling Explorer/MSI compatibility, potentially live-patching running Explorer.** These are now a proposed temporary expanded installation scope, not silently approved. They must be disabled via supported UI, followed by normal reboot and absence verification **before browser workload**.
- No manual injection, patched installer, undocumented switches, global ongoing activation, sandbox weakening or optional unrelated app enablement. No root-store import approved merely because archive carries certificates. If setup requires unexpected security changes, stop/recover.
- Supported uninstall assessment and complete child-abandonment recovery; no commit/rebase into parent.

Without a recorded explicit approval, **STOP here**. The maintainer's request to prepare this procedure is not that final approval.

## 4. Only after approval: stock install, inventory, disable defaults

Manually launch the **unmodified outer installer** using normal upstream interactive installation and ordinary UAC consent only for the approved child servicing. No unattended options, no guessed selective switch, no extracted-helper execution. Keep chosen KexDir recorded; default examples assume `C:\Program Files\VxKex` (use the actual path in all commands/helper `-KexDir` if different). Record dialogs and install completion/exit as available; don't infer success from process exit alone. Do not launch the browser yet.

```bat
E:\KexSetup-Release-CI-1.2.3.2383.exe
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File E:\m53-backend-receipts.ps1 -Stage after-install
```

Review installed file hashes against E:\payload-inventory.json, notably System32/KexDll.dll SHA256 `57c11bfcfa3649a7f174d4765eb39394a3c4da3ea8641f5e0416b0cd11137364`, SysWOW64/KexDll.dll `2ec9b3b234468a3b8dd247b4f4eb7d3017b9cfd85ead29538bb9655e2432726b`. Actual installed files, registry and task differences define observations; source inventory predicts, not proves, all writes. Data filtering can legitimately mean archived files not installed. Any unexpected system-file/security modification is a STOP/retain-evidence condition.

Open installed **KexCfg** through its normal supported GUI. Disable the global system-integration options corresponding to **Explorer version-check/CPIW behavior** and **MSI support**, Apply; optionally disable context-menu entries through UI. Record screenshots/settings and inspect both32/64-bit MSI paths/config. No raw registry editing. The upstream GUI has supported controls; exact UI behavior is NOT RUN. Do not disable/delete the elevation task via an undocumented workaround; its presence remains in approved expanded servicing scope and will be inventoried.

Normally reboot the experimental child to eliminate any already-patched Explorer process. Keep offline, then record:

```bat
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File E:\m53-backend-receipts.ps1 -Stage disabled
```

Require new boot ID/time, GUI options persist off, no enabled layer configuration for Explorer or either MSI path, no layer modules in fresh Explorer/unrelated Python/Npp, unrelated pre-existing settings unchanged. Lack of a module listing due to permission is **BLOCKED**, not absence. If supported controls cannot establish this state, STOP before browser workload. Do not turn temporary default activation into persistent workload authorization.

## 5. Firefox-only activation, workload and deactivation

Close all Firefox/browser children and verify exact D:\M53\firefox.exe layout is actually `D:\M53\firefox\firefox.exe`. Use supported installed configuration mechanism for the **full path**, isolated profile. Source-verified CLI example, only on this new target without pre-existing config:

```bat
"C:\Program Files\VxKex\KexCfg.exe" /EXE:"D:\M53\firefox\firefox.exe" /ENABLE:TRUE /DISABLEFORCHILD:TRUE /WINVERSPOOF:NONE /STRONGSPOOF:0
```

Record CLI result and actual GUI/IFEO state. No unrestricted child propagation. Firefox same-image child instances may independently match the exact configured path; inspect their loaded modules. If another executable needs compatibility, retain the failure rather than enabling global propagation or unrelated executables in this first arm. No w76dpi/PathCch copies, import rewrites or browser security flags. Explicitly no OS spoof in the initial arm; a version-header or sandbox failure remains a result, not permission to change policy silently.

```bat
E:\m53-browser-step.cmd layered
```

Record real dialog/output/exit or full owned page workload from D:\M53\m53-browser-workload.html. Successful startup alone is insufficient: Run workload→PASS/sum500500/sorted rows, filter delta, Unicode edit/M53-SAVED, Ctrl+F marker, Save Page As and reopen/rerun with independent saved-byte hash. Capture exact loaded backend paths/provider hashes and browser child state while alive, then normal closure. Collector after closure may miss modules; capture stage layered **while the browser is alive using a second standard-user shell**:

```bat
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File E:\m53-backend-receipts.ps1 -Stage layered
```

For actual runtime rejections preserve both native messages and maintainer-observed dialogs. No fabricated error193, loader root cause or successful rescue from imports. Sandbox must remain enabled; no security/environment workaround. If initial configuration still fails, record exact blocker and stop the compatibility investigation at that case.

Deactivate through supported target configuration after all browser processes close:

```bat
"C:\Program Files\VxKex\KexCfg.exe" /EXE:"D:\M53\firefox\firefox.exe" /ENABLE:FALSE
E:\m53-browser-step.cmd deactivated
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File E:\m53-backend-receipts.ps1 -Stage deactivated
```

Require configuration disabled and a new process/profile; record observed return to original failure or any changed behavior, no layer loaded. Deactivation is not uninstall. Preserve unrelated verifier/configuration values and each new receipt/profile.

## 6. Regression, uninstall and host recovery

Run separately transferred **unchanged** smoke helper, output `C:\W76-M53-Python-01`; require both architectures/exits/provider paths. Original DP0 editor remains uninstrumented and untouched. Use existing trusted0.1.1 engine (do not install/reinstall w76dpi) to launch installed component opt-in/fallback as already reviewed, recording current state/logs, provider traces and normal closure. Compare archived DP1 controls, preserve evidence; do not replace installed scripts/configs. No need to repeat the completed update/rollback cycle.

```bat
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File E:\developer-preview-smoke.ps1 -Output C:\W76-M53-Python-01
start "" /wait "%LOCALAPPDATA%\Windows76\DeveloperPreview0\Apps\Editor\notepad++.exe" -multiInst -nosession -noPlugin
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File E:\m53-backend-receipts.ps1 -Stage regression
```

Use supported upstream uninstallation via Add/Remove Programs or the **installed same-version** `KexSetup.exe /UNINSTALL`; record preserve-settings choice (prefer remove only layer-owned config in this fresh child), UI outcome, reboot if requested, then `-Stage uninstalled`. No manual cleanup of shared keys/files, no assumption every transaction rolls back tasks/process patches. Compare system KexDll absence/original hashes, install directory, task/shell/registry state and prior unrelated configuration to before. Uninstall FAIL/BLOCKED is valid evidence; full recovery does not depend on it.

Normally shut down child. Write actual shutdown observation into a **new** `child-shutdown.txt`. On ThinkPad:

```bash
nix develop --offline --no-write-lock-file .#default --command python3 -I tools/m53-thinkpad-vm.py verify \
  --evidence build/m5/m53-b-thinkpad-01 \
  --shutdown-receipt build/m5/m53-b-thinkpad-01/child-shutdown.txt \
  --confirm-clean-shutdown
```

Requires recorded QEMU exit0, no live QEMU, protected ancestors, unchanged full DP1 hash, exact post-chain and child QCOW2 check (no repair). Retain child/logs even on failure. Existing cold read-only extraction selects `W76-M53-VxKex-01` and `W76-M53-Python-01`; no live mount, new RAW copy or parent boot. Full recovery is abandon experimental child and return to accepted frozen DP1 through an existing approved fresh-child workflow—**never boot frozen DP1 writable while dependent experimental child exists**, never merge/rebase experimental changes. Parent-byte hash is an independent recovery control, not proof of successful guest uninstallation.

Stock M2.9 browser control remains NOT RUN. No physical work, main merge, inherited-source fork/publication or binary redistribution. All proposed native servicing/VM/helper execution remains NOT RUN until maintainer acts with explicit approval.
