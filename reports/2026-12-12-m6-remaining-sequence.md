# M6.2-B.5 — rollup staging verified; SHA-2 boundary limits remaining sequence

2026-12-12; branch `m6/image-builder`, starting `be57c37`.
[ONE copy-paste block](../docs/image-worker-remaining-five.md), for explicit
maintainer approval only. Agent did not execute guest commands or query/change
VMs. No wrapper development, WIM/ISO export/rebuild, migration or historical test
campaign. Automated runner remains blocked; run-002 untouched/run-003 mounted.

## Actual rollup receipt

Private `build/m6/rollup-export/ROLLUP-PROBE.ZIP`:1120472 bytes, SHA256
`46f03bbd7b767694bea85bf9f0f6ec2e334bb5bc3400013f1c81219994700553`.
Bounded extraction to fresh `build/m6/remaining-five-review/receipt` after
normalized-relative-name/case-alias/link/type/encryption checks,512 entries,
128MiB/file and512MiB expanded limits. Original untouched. Complete raw outputs,
DISM logs/exits/transcript inspected; all captured native stderr files empty.

Nine exact recorded native exits are **0**: mounts-before, before, ssu-before,
expand, add-KB3125574, after, ssu-after, rollup-after, mounts-after. Both exact
primaries report Applicable Yes and **Install Pending**:
- `Package_for_KB3020369~31bf3856ad364e35~amd64~~6.1.1.1`
- `Package_for_KB3125574~31bf3856ad364e35~amd64~~6.1.4.4`

Independent full inventory comparison:16→17 packages,11→12 pending. **Only delta**
is addition of the exact KB3125574 primary Install Pending; all prior identities/
states unchanged, including the original10 pending. Both run-002/run-003 index1
mounts read/write Status Ok. No further servicing/commit/unmount/reboot shown;
continued state beyond exported evidence is maintainer observation, not fresh
agent live access.

Console records KB3125574 MSU SHA256
`7bb1796827448df30356b57ac5731bccbc1336789dc884630e8d356df2e1685b` and CAB
`613d93b612a9920f4bf447505bc6952fb83540eb3b74a195bfb827b043d482a1`
both before/after, matching accepted lock/policy. This is hash observation in
exported native transcript; no fresh binary rehash by agent or source-WIM hash
claim beyond prior accepted original identity. Full post-inventory file SHA256
`1599d8817f2e67fa06cc95172425f0268942d149d9412c9f9ebdd561bb586123`
is pinned in next block and compared against all current identity/state pairs.

**Actual Add-Package duration:** log session start/command14:20:56 to session end
15:10:17 on2026-12-11 guest local clock = **49 minutes21 seconds**; final log close
15:10:18 =49:22. Transcript total14:20:28–15:11:28 =51 minutes and includes
queries/extraction/approval. Not all51 minutes are Add-Package time. CBS log
contains per-component reboot-required messages while DISM ends exit0/reboot
required=no; actual primary state remains pending. Guest clock is not host UTC.

Decision: **PASS offline staging only**, not completed installation/Installed112,
commit/reopen/finalization or runtime acceptance. No missing reboot is fabricated.

## Remaining package plan and mandatory boundary

Accepted lock unchanged:
`a3714b60291615cc5db3cb9ec15af9115db6e581d69cc415b121f2b42274e16f`.
Block embeds exact five MSU bytes/hashes, CAB digests and primary identities from
that lock/current unchanged policy, order:
1. KB2670838 (SP1 platform update; native applicability must accept).
2. KB4490628 (March2019 SSU; SP1, native applicability must accept).
3. KB4474419-v3 (SHA-2; SP1 and documented paired SSU; native applicability).
4. **KB4536952 — NOT ATTEMPTED** before required SHA-2 restart/finalization.
5. **KB4534310 — NOT ATTEMPTED**, same boundary and later SSU dependency unresolved.

Microsoft's [2019 SHA-2 requirement article](https://support.microsoft.com/en-gb/servicing/os/windows/2020/09/2019-sha-2-code-signing-support-requirement-for-windows-and-wsus)
was successfully retrieved this checkpoint. It requires KB4490628+KB4474419,
in either order, **restart before installing later updates** (August13,2019 or
later). Its image-deployment FAQ also includes actual Windows boot/restart;
o offline-only exception permitting all later updates without finalization was
established. An attempted separate localized KB4536952 URL returned404, not used
as evidence. The successful SHA-2 article suffices for a conservative stop before
both2020 packages. Prior [M2 prerequisite review](2026-12-09-m2-updated-baseline.md)
and [DISM pending-action limitations](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/dism-operating-system-package-servicing-command-line-options)
remain relevant. Generic offline staging is not production dependency approval.

The block therefore covers all five in fixed metadata/order but permits at most
**three** Add-Package calls, each once, then unconditionally stops before #4.
If any earlier native applicability/prerequisite/state guard fails, it stops
sooner; no attempt to force image completion. Expected pending observations are
limited to reviewed17-package baseline plus exact new primaries in this approved
experiment. Existing states must remain unchanged and exactly one expected
primary added each time. Any additional delta (even plausible supersedence) stops
for review, not a broad whitelist. Exit3010 is not0; diagnostics then stop.

One explicit `STAGE-TO-SHA2` approval precedes mutation. Direct DISM only;
package/position/elapsed display; complete per-package before/add/after/primary/
applicability/native logs/stdout/stderr/exits/delta; all five MSUs checked first,
CABs independently hash-selected immediately before each permitted Add. Complete
final inventory/mount inventory attempted even on failures. Success at the
boundary still grants **no commit/unmount/reboot or subsequent modification**.
Separate supported finalization/new blank disk plan and authorization are needed
before later package attempts; restarting the Worker does not finalize offline
Windows7. No new deployment/capture commands supplied in this checkpoint.

## Storage observation (not causal proof)

Maintainer reports Worker storage on external Seagate ST1000LM035 USB HDD.
Observed host iostat samples: HDD read latency15.76ms, write74.41ms, average queue
depth18.59; NVMe read0.16ms/write1.00ms. Raw iostat samples/device mapping were not
provided in this archive or independently measured by agent. These are a
**possible performance bottleneck**, not proof of the full49:21 duration's cause
or a controlled throughput benchmark. Future builds should prefer a separate
NTFS scratch VDI backed by host NVMe. Do not migrate active mounts, modify current
storage, repeat completed servicing or rebuild anything for benchmarking.

## Verification / next action

Actual host checks: archive SHA256 and bounded extraction; all exits/logs/primary
and17-package inventory delta reviewed; input pins matched accepted lock/policy;
DISM timestamp arithmetic; ready-to-paste block single Add site/loop hard stop,
local link/whitespace review. **New native PowerShell block NOT PARSED/NOT RUN**
here (host runtime unavailable); no historical matrix rerun. If actual CBS/package
layout differs from expected primary/applicability output, fail closed and return
logs, no bypass. Dedicated evidence/output directory must be fresh.

Next: maintainer reviews and explicitly approves the linked block, executes only
against run-003, returns all `remaining-five` logs/exits/transcript and final
inventory. Stop after SHA-2 prerequisites or any earlier error. Revised B.4 text
clipboard policy remains: bidirectional text allowed, network/file clipboard/
drag-drop disabled, narrow transfer directories only outside servicing. Preserve
all prior mounts/media/archives. No main merge.
