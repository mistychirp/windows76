# M6.2-B.4 — direct KB3020369 staging evidence; next single rollup probe

2026-12-12; branch `m6/image-builder`, starting `2367d74`.
[One copy-paste KB3125574 block](../docs/image-worker-kb3125574-only.md), separate
explicit maintainer approval only. No guest commands executed by agent.

## Actual evidence review

`build/m6/scratch-export-c/SCRATCH-C.ZIP`:41508 bytes, SHA256
`e2997ff5129ab88347536ef29f7f1fe02f42a7500be6f04572427cb3a50c8de7`.
Safely extracted to fresh private `build/m6/direct-rollup-review/run-003` after
validating all30 entries: strict normalized relative names, case-alias/link/type/
encryption rejection,128MiB/file,512MiB total bounds; original preserved.

exits.txt contains exactly nine0 exits: initial-mounts, export, image-info, mount,
before, add-KB3020369, after, primary, final-mounts. Raw native output and full
DISM logs corroborate successful direct execution/staging. All stderr captures
empty. Exact primary `Package_for_KB3020369~31bf3856ad364e35~amd64~~6.1.1.1`
reports Applicable Yes, **Install Pending** (Restart Required Possible), not
Installed112. Full inventories independently compared:15→16 entries,10→11 pending;
**only delta** is that exact new primary Install Pending. Original ten pending
entries retained without state changes. Final mount inventory shows run-002 and
run-003 index1/read-write/Status Ok. No commit/reboot/retry/other package is present
in executed command evidence; absence beyond that remains maintainer observation.

Console-add transcript reports original WIM/CAB unchanged=True; raw original bytes
not rehashed by agent this checkpoint. Prior original media/CAB pins retained;
do not characterize transcript assertions as a fresh independent binary audit.
Approved full post-inventory file SHA256
`e3a16c8a6e7eda18011052ca3298e7e423acab5faf8f215da34dc63d7ff715b0`
is bound in next block, so current run-003 must match **all16 identities/states**.
This is scoped experimental staging PASS, **not completed installation or runtime
acceptance**. Automated runner remains BLOCKED after V2 incomplete capture.

## Next experiment boundary

Accepted M6.1 lock remains
`a3714b60291615cc5db3cb9ec15af9115db6e581d69cc415b121f2b42274e16f`.
Next block uses original KB3125574 MSU500046015 bytes/SHA256
`7bb1796827448df30356b57ac5731bccbc1336789dc884630e8d356df2e1685b`, servicing CAB
`613d93b612a9920f4bf447505bc6952fb83540eb3b74a195bfb827b043d482a1`, exact primary
`Package_for_KB3125574~31bf3856ad364e35~amd64~~6.1.4.4`.
Pins checked against actual retained lock and policy; no fabricated new input.

Retained [M2 prerequisite review](2026-12-09-m2-updated-baseline.md) records SP1,
KB3020369 and4GiB free. KB3020369 now staged pending does **not** establish an
installed servicing-stack prerequisite. No freshly retrieved KB-specific support
text proves this offline combination production-supported: retained official KB
URLs/help links returned404; a targeted Microsoft search surfaced only a
secondary Microsoft-hosted Q&A restatement, not stronger authority. No guessed
article or failed fetch treated as authoritative evidence. Existing documented
DISM pending-online-action limitations remain relevant. One default-applicability
Add-Package is a bounded **CBS acceptance/refusal experiment**, not a claim of
prerequisite satisfaction or permission for a seven-package production sequence.

If CBS refuses due pending SSU, stop with logs: smallest proposed supported path
is separate approval for fresh source-derived candidate plus reproduction of
KB3020369 staging, commit of that separate candidate only, new blank disposable
disk application/normal Windows7 boot and finalization,
verify exact SSU Installed112, supported generalized capture with new provenance/
lock review. No automatic commit/boot/capture here; original mounted run-003 and
run-002 preserved. Success also stops before any other KB.

## Policy and verification

Explicit maintainer policy effective now: bidirectional **text** clipboard allowed;
clipboard file transfers/drag-drop disabled, networking disabled, narrow dedicated
file-transfer directories allowed. Pinned-input integrity, evidence preservation,
no broad host access and no active transfer share during servicing remain.
This deliberate research-use revision does not alter historical acceptance facts,
waive signatures/applicability or establish security remediation.

Verification here: bounded archive extraction, exit/raw log/primary review, full
package-state delta, exact retained lock/policy pins, local-link/whitespace and
single Add-Package command review. No new native parsing/tests or guest command;
**KB3125574 attempt NOT RUN**. No ISO/WIM export, wrapper repair, historical test
campaign or architecture rewrite. Next action is explicit maintainer approval,
then paste the linked block in elevated native PowerShell5.1; return full probe
logs/exits/transcript and both exact primary states, retaining both mounts.

Sources: [retained Microsoft KB3125574 reference](https://support.microsoft.com/de-de/topic/convenience-rollupupdate-f%C3%BCr-windows-7-sp1-und-windows-server-2008-r2-sp1-da9b2435-2a1c-e7fa-43f5-6bfb34767d65)
(currently404); [Microsoft DISM package-servicing limitations](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/dism-operating-system-package-servicing-command-line-options)
(previous focused review; pending is not completed installation).
