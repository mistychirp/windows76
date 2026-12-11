# M6.2-A final recovery-d acceptance

2026-12-11; topic `m6/image-builder`, starting `744e893`.
This supersedes the **current gate decision**, not the historical a/b/c failures.
Raw evidence remains private and unchanged.

## Decision

**M6.2-A PASS for bounded offline legacy research only.** Identity-c's verified
collector/environment remains the accepted identity observation. Recovery-d now
passes the independently reviewed lifecycle and restored-isolation gates. The
maintainer explicitly accepts the documented residual risk and all bounded-use
conditions in [the prior review](../docs/image-worker-recovery-c-review.md), and
authorizes M6.2-B preparation after those gates pass. Full OS/ADK remediation,
ESU entitlement and current security coverage remain **NOT ESTABLISHED**.
Risk acceptance is neither remediation nor security clearance.

| Gate | Result / evidence |
|---|---|
| Collector/tool/OS identity | PASS at previously verified identity-c receipt scope; no changed OS/tool reported; no unnecessary collector rerun |
| Normal guest-initiated shutdown | PASS: supplied log explicitly records guest power-off request, RUNNING → POWERING_OFF → OFF |
| No forced GUI poweroff/pause/reset/save-state termination | PASS: complete state-transition sequence reviewed; none found |
| Before/after isolation | PASS observed: all8 NICs none, clipboard disabled, file transfer off, drag/drop disabled, no shared mappings, USB/EHCI/XHCI/VRDE/UART/LPT off |
| Current read-only Worker profile | PASS: byte-identical to supplied final worker.txt |
| Explicit bounded-use decision | PASS: maintainer decision quoted below, all prior bounded offline-use conditions accepted |
| Current full security remediation | NOT ESTABLISHED, not waived or claimed |
| Guest scratch servicing / runtime acceptance | NOT RUN; preparation is not execution authorization |

## Exact evidence

All supplied files are under private `build/m6/worker-normal-shutdown-d/`:

| File | Bytes | SHA256 |
|---|---:|---|
| before.txt |3373|`c39d4ed2594dbb918930a5bfe708485b70679a61ae45b7aba2572beaa3c0a8ca`|
| VBox.log |234647|`b21c247c98f728d87dd1f4fede1f4ac28ec8a74ff13b2ce61afa07292d799692`|
| worker.txt |3373|`67867dfdf89406d7a83a386903a8c7c1006072ef275eedf740a531d9a27dc659`|

Read-only `VBoxManage showvminfo Windows76-WORKER --machinereadable` saved to
`current-reviewed.txt` has exactly the final worker.txt hash above. No VM setting,
disk, snapshot, guest, host configuration or accepted lab VM changed by agent.

Log opens18:02:49.392265UTC and records at lines1348–1349:

```text
00:05:43.684684 VMMDev: Guest requests the VM to be turned off
00:05:43.684717 Changing the VM state from 'RUNNING' to 'POWERING_OFF'
```

Line1814 records POWERING_OFF→OFF; line3096 records PoweredOff. Final profile
VMStateChangeTime18:08:31.827UTC is consistent with that session. Full transitions
are CREATING→CREATED→POWERING_ON→RUNNING→POWERING_OFF→OFF→DESTROYING→TERMINATED.
The shutdown-time `GIM: HyperV: Resetting MMIO2 regions and MSRs` is teardown,
not a VM reset or intervening boot. Clipboard/drag/drop start Off and no activation
is logged. Guest clock logs include an initial different wall-clock observation;
acceptance uses the host session clock/state transitions, not inferred guest time.

This independently verifies what the **supplied log** records; it is not an agent
observation of Windows UI shutdown and not proof of disk/CBS structural integrity.
No separate maintainer account of the exact clicked/typed shutdown action was
supplied, and none is invented. The unambiguous guest-originated request is
sufficient for this lifecycle gate; it cannot authenticate every guest activity.
Existing identity/free-space/no-mount observations must be rechecked at servicing
preflight, not assumed fresh forever.

## Explicit maintainer decision

> I accept the documented residual risk and unestablished Windows 10/ADK patch
> coverage for the disposable Windows76-WORKER legacy-research environment only.
>
> I accept all bounded offline-use conditions specified in
> `docs/image-worker-recovery-c-review.md`.
>
> I authorize M6.2-B preparation after the normal-shutdown and restored-isolation
> gates pass.

This grants preparation only: no automatic guest execution, broader host access,
networking, weakened security checks, unreviewed inputs, accepted VM changes or
main merge. Known pinned lawful source/seven packages only; no secrets/browsing;
all integration channels disabled during servicing; fresh owned NTFS scratch;
reviewed absolute native DISM; stop/preserve errors/pending; separately reviewed
owned-mount cleanup only; normal shutdown and new evidence after each run.
Previous forced-poweroff logs and identity-a failure remain retained as failures.

## Verification commands and rollback

```bash
sha256sum build/m6/worker-normal-shutdown-d/{before.txt,VBox.log,worker.txt}
VBoxManage showvminfo Windows76-WORKER --machinereadable
# Review complete lifecycle transitions and integration settings, not final poweroff alone.
grep 'Changing the VM state\|close-action\|Guest requests' build/m6/worker-normal-shutdown-d/VBox.log
```

No guest operation to roll back. Documentation can be reverted by reviewed commit;
never delete failed/private evidence or alter a receipt. Conditional M6.2-B now
proceeds to host preparation under the existing accepted lock, **not** a claim of
successful servicing. See [scratch execution handoff](../docs/image-worker-scratch-run.md).
