# M6.2-A worker preparation findings

2026-12-11. [Setup/commands](../../docs/image-worker-setup.md) ·
[Scratch-servicing contract](../../docs/image-worker-servicing.md) ·
[Evidence](../../reports/2026-12-11-m6-worker-preparation.md)

## Observations

- Local Windows10 candidate exists and is fully identified: ISO6140975104 bytes,
  SHA256 `a237a67e19fc7885d33dab4f073339d3f3d17f4ba3ca12c5df1090b3ec46e743`,
  UDF `CCCOMA_X64FRE_EN-US_DV9`; streamed install.wim metadata includes AMD64/en-US
  Pro at index6. WIM shared servicing-base metadata10.0.19041.2965 is not the
  installed runtime build. No full WIM was materialized or booted.
- Windows10 media need not be downloaded again merely for this experiment.
  Lawful rights/acquisition-record comparison remain explicit. No ADK, oscdimg
  or installed native Windows10 worker/tool identity was found in the scoped
  retained input search. Missing installed hashes remain null, not inferred from
  a media filename or expected kit family.
- Host resource inventory supports4CPU/8192MiB. About117GiB filesystem free is
  insufficient for100GiB maximum growth plus20GiB reserve/2GiB overhead. An80GiB
  independent sparse QCOW2 with those reserves is the bounded first configuration;
 32GiB real free NTFS scratch is a separate guest gate. Creation/boot rechecks
  host headroom; thin provisioning is not an exclusive storage reservation.
- A deep topic-worktree run path can exceed Unix-domain socket path limits.
  Launcher uses a short private temporary QMP endpoint and retains raw events
  in the owned run. Normal shutdown needs guest-shutdown event plus exit0 and
  maintainer observation, not exit0 alone. Verification/export is tied to the
  latest append-only launch record, never a stale earlier clean-shutdown receipt.
- Offline collector export can use a fixed owned64MiB MBR/FAT16 image with pinned
  mkfs/mtools, without NIC, host shares, host mounts or raw worker NTFS access.
  This is prepared and synthetic-tested, **native guest recognition/export NOT RUN**.

## Compatibility is not security support

The official DISM matrix supports Windows10 host/Windows7 target and rejects
Windows11 host/Windows7 target. Select native Windows10 DISM and separately
record ADK2004 deployment tooling, not a PATH-dependent modern replacement.
Windows10 general support ended2025-10-14; current ESU eligibility/updates and
lawful use must be reviewed for the actual worker.

Official ADK table offers Windows10 version2004 republishedMay2025 to fix the
KitBuilder vulnerability. Current notices also describe2026 WSIM and DISM issues;
published servicing patches inspected are for26100/28000, not an established
19041 remedy. No claim that republishing2004 fixed all later issues, no install
of a newer mismatched patch, no forced security-policy change. Acquire/review
applicable fixes or record the separately reviewed isolated legacy-tool risk
before use. A signed executable's hash is content identity, not security clearance.

## Prepared next experiment, not observed servicing success

Fixed request binds the accepted M6.1 lock, original install.wim, source4→sole
output1/non-solid LZX, exact seven MSU/CAB/primary identities and NTFS freshness.
It includes no DP0/engine seed, user profile, driver/backend or ISO stage. Actual
worker hash stays null until verified/reviewed. Operation definitions cannot
execute; future mutating work requires separate authorization.

Package state and actual exit are independent evidence: exit3010 or pending
never becomes PASS/Installed; Superseded does not meet the exact primary112
runtime contract. Preserve source/failure/logs, stop later mutation, allow only
read-only failure inventories. Owned-discard recovery is separately approved,
never global mount cleanup or pending/CBS registry edits. If needed, the smallest
new test is boot-time finalization on a fresh independent virtual disk, with
actual CBS/firstboot receipts; not captured lab state or a full campaign repeat.

Native collector parsing, C# interop, Windows tool behavior, VM setup/shutdown,
ADK installation, disk creation/export, WIM mutation/servicing and finalization
are NOT RUN. Static/synthetic preparation does not certify them. Next action is
maintainer worker setup, collector/export/identity/security review, then a new
bounded servicing authorization, in that order.
