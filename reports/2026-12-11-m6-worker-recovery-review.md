# M6.2-A identity-c recovery review

**Historical checkpoint — superseded by [recovery-d acceptance](2026-12-11-m6-worker-final-acceptance.md). Prior failures remain preserved.**

2026-12-11. Topic `m6/image-builder`, starting
`2ac7e94c99f76e4ea03ef735fd45f8a87970c444`. **Overall acceptance BLOCKED**.
[Smallest next actions and explicit security/use decision](../docs/image-worker-recovery-c-review.md).
No original evidence changed; identity-a/b and failed prior lifecycle preserved.

## Acceptance matrix

| Mandatory gate | Result | Scope/evidence |
|---|---|---|
| Fresh archive/receipt/collector provenance | **PASS** | Bounded extractor + current independent Linux verifier, exact corrected collector |
| OS/tool/signature/dependency observations | **PASS** | Hash-verified guest receipt observations; no independent Linux Authenticode execution |
| All five command observations | **PASS** | Four DISM exits0, recognizable oscdimg usage1; no incomplete/timeout/output-limit flags |
| Native/ADK mounted-image inventory | **PASS** | Both raw outputs explicitly No mounted images found |
| NTFS workspace capacity | **PASS observed** |83487494144 bytes (~77.8GiB), not a reservation/future preflight substitute |
| Collection/lifecycle time consistency | **PASS** | c17:44:45–17:44:53UTC within supplied17:03:55–17:45:06 VM session |
| Normal guest-initiated shutdown | **FAIL** | Repeated paused GUI close-action poweroff, not ambiguous normal shutdown |
| Network/no shares/passthrough | **PASS observed** | All8NICs none, no shared-folder mappings, USB/VRDE/UART/LPT off in supplied profile |
| Clipboard/drag-drop restored | **FAIL** | Both bidirectional in supplied and current read-only profiles |
| Full current security remediation | **NOT ESTABLISHED** | Installed versions do not establish ESU/current OS/ADK patch coverage |
| Explicit bounded legacy-research use decision | **BLOCKED/pending** | Proposed precise conditions supplied; not inferred from general preparation request |
| M6.2-A overall | **BLOCKED** | Multiple mandatory gates unresolved |
| M6.2-B conditional preparation | **NOT RUN/BLOCKED** | No WIM extraction, transfer media, new runner or actual guest servicing |

## Exact fresh evidence

- `build/m6/worker-recovery-export-c/IDENTITY-C.ZIP`:15988 bytes,
  SHA256 `0c9688a70788dad372ae1be8b4bbbd2fba3e78e67296f210d2db9c141cedd2ea`.
- Extracted `receipt.json` SHA256
  `1ad8735051036eafbb5d00aced44debc0393ca9cc6fea6a851ab861df4adec91`.
- Collector provenance SHA256
  `2446ac3a64373428a7437f1f1103d7077682bbd3c863fee8d3ad8c05b1b6965a`.
- `environment.json`:105214 bytes, verified SHA256
  `5af01345503dd149bbc5e91eeb65178b495b7279461bb9c50ecf1ae909da472a`.
  **Byte-identical to identity-b**, not merely a required guessed/equality condition;
  no OS/tools/dependency/environment differences. Run timestamps/free-space and
  receipt bytes differ normally, outside environment identity.
- Supplied `build/m6/worker-recovery-isolation-c/VBox.log`:238032 bytes,
  SHA256 `cce9f660803674c36efeadb7621c8dc4a2083ca1919a47459713756b851bf674`.
- Supplied `worker.txt`:3383 bytes, SHA256
  `9f179d990f6ee8a386d631e45f00b01aa1bce85445b45d96d8f72f8a49be8f76`.

Private derived review `build/m6/worker-recovery-review-c`: archive-pin,
identity-c extraction, verified/verification.json, current-worker.txt,
acceptance.json and test logs. Original archives/log/profile unmodified.
Bounded existing extractor handles Windows .NET backslashes with traversal/alias
checks; no further extractor/verifier/collector change was needed.

## Actual installed identity and commands

Windows10 Pro Professional AMD64 client **10.0.19045.6456**, native Desktop
PowerShell, NTFS workspace/output. Signatures Valid, executionEligible true,
inventoryStatus PASS for all tools and46 recorded dependencies (native28, ADK18).
Lengths/hashes match the independently verified environment bytes; binaries were
not provided or Authenticode re-run on Linux. This scoped dependency inventory
is not a guarantee of exhaustive runtime loader closure.

| Tool | File version / SHA256 | Runtime observation |
|---|---|---|
| Native `C:\Windows\system32\dism.exe` |10.0.19041.1 / `6a2bc5111b7ea9c4c6fdca0db462187b8b9b1ef009bd2d28a2a0124e3d31b95d` |10.0.19041.3636 |
| ADK2004 AMD64 DISM |10.0.19041.5856 / `08d46131027599b9956aefed0ef653ee41f127ace77b48002b29e5721b58d121` |10.0.19041.5856 |
| ADK oscdimg |2.56 / `1779ff09753a3327e66617e8eef680c7e35a428c0b0509173be356d270eb2ba4` |2.56 usage |

Native-help0, native-mounted0, adk-help0, adk-mounted0, oscdimg-help1 with recognizable
usage/NONZERO_HELP_OBSERVED. All five PASS; raw stderr empty, no incomplete/time/
output flags. DISM help is **ScratchDir-specific**, not a complete servicing
capability catalog or proof of successful Win7 export/Add-Package. Both raw
mounted inventories are explicitly empty and completed successfully. Identity-c
collector starts17:44:45.0709356UTC and completes17:44:53.4600465UTC.

## Lifecycle: positively failed, not merely missing attestation

Log opens17:03:55.669601UTC. Near the end it records:

```text
00:40:26.339524 Shared Clipboard: Mode: Bidirectional
00:40:31.113479 Drag and drop mode: Bidirectional
00:41:10.744528 Changing the VM state from 'RUNNING' to 'SUSPENDING'
00:41:11.247512 Changing the VM state from 'SUSPENDING' to 'SUSPENDED'
00:41:12.014839 GUI: Request for close-action to power VM off.
00:41:12.014947 GUI: Powering VM off..
00:41:12.017448 Changing the VM state from 'SUSPENDED' to 'POWERING_OFF'
```

Supplied VMState=poweroff at17:45:06.369UTC agrees with the log session. Agent's
new read-only `VBoxManage showvminfo Windows76-WORKER --machinereadable` shows same
state and bidirectional settings. No NICs, shares or other listed passthrough;
partial isolation good, **full isolation not restored**. No attestation can make
this sequence normal Windows shutdown. If Windows was shutting down but hung,
that is a distinct observation to report, not a PASS. No agent VM setting changes,
boot, guest command, repair, snapshot, mount or accepted lab VM access. Full disk
hashing/structural checks NOT RUN/not applicable to this read-only receipt review.

Temporary acquisition NAT, process-scoped RemoteSigned and host-to-guest text
clipboard use remain recorded historical maintainer observations; NAT not restored
or repeated by agent. This new log independently confirms bidirectional clipboard/
drag-drop activation, not necessarily the content transferred. Raw paths/clipboard
contents not published. Policy scope expires with process; no persistent policy
or signing/security suppression recommended.

## Narrow security/use disposition

Official documents rechecked, with no private project/user details sent:

- [Microsoft Windows10 release information](https://learn.microsoft.com/en-us/windows/release-health/release-information)
  maps19045.6456 to **2025-10-14 KB5066791**, regular-support-final22H2 update;
  [official KB link](https://support.microsoft.com/help/5066791). This is not proof
  of ESU enrollment or currentDecember2026 coverage. Initial guessed descriptive
  KB URL returned404; corrected using the actual official release-information link,
  not treated as evidence. No update acquired or installed.
- [ADK downloads/notices](https://learn.microsoft.com/en-us/windows-hardware/get-started/adk-install):
  May2025 republished2004 fixes KitBuilder, not a promise of later WSIM/DISM fixes.
  Current WSIM CVE-2026-25166 notice recommends current ADK/patches. WSIM unused.
- [ADK servicing notices](https://learn.microsoft.com/en-us/windows-hardware/get-started/adk-servicing):
  fixes DISM CVE-2026-50435/50409/54987 in listed26100/28000 patch families;
  no explicit19041 patch target/coverage for actual3636/5856 established.

Exact vulnerability applicability/full remediation for each installed binary
remains **NOT ESTABLISHED**; do not claim known vulnerable in every case, or
immune, solely by version/hash/signature. No mismatched update, reinstall or
Windows11 fallback. Security clearance not granted by identity verification.

User explicitly requires a decision if full remediation cannot be established.
[Proposed conditions](../docs/image-worker-recovery-c-review.md) limit use to
one disposable offline Worker, all integration channels disabled during servicing,
known pinned lawful Win7/seven-package inputs, no secrets/browsing/arbitrary images,
reviewed native DISM only, fresh owned NTFS scratch, preserved security checks and
error evidence, normal shutdown, narrow temporary export only outside servicing.
Residual host-integration/hypervisor and legacy parser risks are not eliminated.
Maintainer must explicitly accept those bounded risks for preparation or keep the
use gate blocked pending applicable-remediation review. General conditional task
request is not fabricated approval of that risk decision.

## Verification and handoff

Commands actually run:

```bash
python3 -I tools/verify-image-worker.py --receipts "$PWD/build/m6/worker-recovery-review-c/identity-c" --collector-sha256 2446ac3a64373428a7437f1f1103d7077682bbd3c863fee8d3ad8c05b1b6965a --output "$PWD/build/m6/worker-recovery-review-c/verified"
VBoxManage showvminfo Windows76-WORKER --machinereadable
nix develop --offline --no-write-lock-file .#default --command python3 -I tools/test-image-worker.py
nix develop --offline --no-write-lock-file .#default --command python3 -I tools/test-image-worker-collector.py
nix develop --offline --no-write-lock-file .#default --command python3 -I tools/test-image-builder.py
```

**PASS:**25 worker synthetic tests,20 collector source-contract tests,19 M6.1 tests;
**64PASS/1SKIPPED**, optional local PowerShell parser unavailable. No source changes
or new targeted code test necessary: existing archive/verification logic handled
actual c evidence correctly. Tests do not override native lifecycle failure.
Whitespace/document link checks before commit. Native identity-c execution is
corroborated by exported receipts, not agent execution or successful WIM servicing.

**Smallest next actions:** maintainer disables clipboard/drag/drop **without
re-enabling to paste commands**, one normal boot then guest Stop-Computer/Start→Shut
down and waits for automatic VM termination, captures fresh raw log/profile and
truthful observation. No collector repeat required merely for those settings;
recollect only if tool/OS state changes and revalidate at actual servicing preflight.
Explicit residual-risk/use decision also required. Keep c and previous failures.
No guest execution, source WIM extraction, transfer media/runner preparation,
servicing/application integration/installation ISO/physical actions or main merge.
Original Windows7 media untouched. Conditional M6.2-B did not pass its gate.

Repository handoff updates README/STATUS/ROADMAP, focused procedure/findings and
this sanitized report only; all source tooling unchanged and raw/private evidence
ignored. No binaries/secrets/personal paths published. Topic commit/push authorized;
rollback only reviewed docs revert if necessary, never delete failed evidence or
alter guest state to hide results.
