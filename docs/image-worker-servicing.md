# First Windows7 scratch-servicing procedure — prepared, NOT RUN

M6.2-A,2026-12-11. **This is a future separately authorized experiment**, not an
execution mode of M6.1 or the preparation tools. No WIM is modified in this
milestone. [Worker setup/identity/export](image-worker-setup.md) ·
[Accepted M6.1 evidence](../reports/2026-12-11-m6-image-builder-readonly.md)

## M6.2-B preparation follow-up

M6.2-A now [accepted for bounded offline legacy research](../reports/2026-12-11-m6-worker-final-acceptance.md).
The separate [scratch execution handoff](image-worker-scratch-run.md) prepares
real pinned data media and an owned fixed-operation native runner; no automatic
guest execution and no M6.1 execution API. Below preserves the original fixed
request/state contract. Original preparation-specific "no executor" / "not staged"
statements describe M6.2-A, not the later separately prepared runner/media.
Servicing and runtime acceptance still NOT RUN. Pending/3010 stops mutation;
committing pending state requires separate review, not an automatic runner path.

## Fixed metadata contract

`tools/image-worker-request.py` implements **prepare** and **validate-response**
only. No servicing executor, command evaluation, arbitrary hook or privilege
broker. It imports existing read-only helpers without changing M6.1. The exact
accepted private input-lock SHA256 is
`a3714b60291615cc5db3cb9ec15af9115db6e581d69cc415b121f2b42274e16f`.
Use the retained `build/m6/m61-inspect-e/input-lock.json` (or a byte-identical copy),
not a fabricated replacement lock. A later inspect at a new HEAD has a different
lock; moving this contract to another lock needs an explicit reviewed update.

```bash
nix develop --offline --no-write-lock-file .#default --command \
  python3 -I tools/image-worker-request.py prepare \
  --input-lock build/m6/m61-inspect-e/input-lock.json \
  --output build/m6/my-servicing-request-a
```

Outputs are fresh metadata: request.json, operations.json, response-template.json,
receipt.json. The actual M6.2-A preparation is at
`build/m6/worker-prep-a/request-final`, with null worker pin, all operations
NOT RUN/execute=false, execution BLOCKED. No seed/app/ISO stages appear.

After independent collector verification **and** review of host/tools/security,
prepare a new request directory with
`--worker-environment-sha256 ACTUAL_REVIEWED_ENVIRONMENT_HASH`.
No default or invented hash is used. This pin identifies actual collected bytes,
not publisher trust or execution permission. Request contains fixed source
metadata, source4→output1/LZX policy, ordered MSU/CAB/primary identities from the
accepted policy, minimum32GiB actual NTFS free space and execution_authorized=false.
Unknown keys, reordered packages, altered pins, LZMS/solid output and editable
true authorization fail. The worker path map is private and separately reviewed;
request data cannot select commands, physical disks or arbitrary scripts.

`operations.json` contains fixed tool/argument arrays with symbolic paths
(`{inputs}`, `{workspace}`, `{mount}`, `{verify_mount}`, `{scratch}`, `{cabs}`,
`{logs}`). **Do not run it through an arbitrary JSON command interpreter.** It is
a checklist/receipt contract for reviewed operations. The native absolute DISM
from the approved environment is used, not whichever `dism` happens to be on PATH.
`argv` is explanatory metadata, not an executable authorization envelope.

## Preconditions and source staging (future authorization)

1. Receive/review exact OS edition/build/UBR, native/ADK DISM, oscdimg and dependency
   hashes/signatures, actual help/exits and mounted-image inventory. Confirm
   Windows10 AMD64, native DISM19041–19045 family, selected ADK2004/19041 family,
   not Windows11/ARM/Server. Resolve security/use decisions in setup document.
2. Confirm no pre-existing mounted images, pending worker reboot, concurrent
   administrator or tool writer. Save inventory before doing anything. No global
   mount cleanup. Verify at least32GiB real free NTFS; source/original inputs
   outside owned scratch; no shares/reparse/hardlinks/compressed or ReFS scratch.
3. Maintain read-only original Windows7 ISO pin
   `36f4fa2416d0982697ab106e3a72d2e120dbcdb6cc54fd3906d06120d0653808`.
   Under **new authorization**, stream only `sources/install.wim` into a fresh
   private transfer/workspace, never overwrite the ISO or extract its full tree.
   WIM must be2954401643 bytes / SHA256
   `6439b89b59bf07dda1c3a345fc76a97f207fabf698a5946271eb676de053d62f`.
   These bytes are not staged/extracted during M6.2-A. Do not capture any lab disk.
4. Transfer exactly the seven selected MSUs and reviewed authenticity receipts,
   with expected pins from the accepted lock/policy. In new separate directories
   per MSU, use supported native `expand.exe` to extract the MSU container.
   Hash candidates and select **exactly one CAB matching the reviewed servicing
   CAB hash**, not WSUSSCAN or an arbitrary nested CAB. Retain original names and
   selection receipt; copy matching original bytes as `cabs\KB...\servicing.cab`.
   No CAB repacking, unsigned replacement, new signature campaign or extra KB.
   Missing/ambiguous CAB matches stop the run.
5. Create a new owned NTFS root such as `C:\W76Scratch\run-001`, with separate
   empty source, mount, verify-mount, scratch, cabs and logs subdirectories.
   Refuse existing root, reparse paths and existing candidate.wim. Hash original
   input, make an independent source copy (not hardlink), hash both and record
   actual versions, paths, request hash and worker environment identity.

## Supported operation sequence

The prepared operation definitions record exact seven-package order, original
CAB digests and full accepted primary identities; refer to the existing
`tools/image-builder-policy.json`, not KB-substring matching or QFE. Order is:

1. KB3020369
2. KB3125574
3. KB2670838 (primary name does **not** contain its KB number)
4. KB4490628
5. KB4474419
6. KB4536952
7. KB4534310

Before authorizing mutation, review the actual native DISM help for these
Windows7-target switches. Command templates below assume approved absolute paths
and fresh owned directories. Supply `/English`, an explicit fresh per-operation
`/LogPath`, and `/ScratchDir` for **every** DISM call. Also retain raw stdout,
stderr and actual `$LASTEXITCODE` immediately; piping to a logger must not hide
native exit. Do not use `/Quiet` to hide diagnostics or normalize nonzero exits.

```text
NATIVE-DISM /Get-WimInfo /WimFile:INPUT-install.wim /Index:4
# Verify Ultimate / AMD64 / en-US / SP1 from actual output before copy/export.
NATIVE-DISM /Export-Image /SourceImageFile:OWNED-source-install.wim /SourceIndex:4
    /DestinationImageFile:OWNED-candidate.wim /Compress:max /CheckIntegrity
NATIVE-DISM /Get-WimInfo /WimFile:OWNED-candidate.wim
# Exactly one image, Ultimate now index1; non-solid LZX (not recovery/LZMS/ESD).
NATIVE-DISM /Mount-Image /ImageFile:OWNED-candidate.wim /Index:1
    /MountDir:OWNED-mount /CheckIntegrity

# Repeat in the exact seven order; each CAB is independently hash-checked:
NATIVE-DISM /Image:OWNED-mount /Get-Packages /Format:List
NATIVE-DISM /Image:OWNED-mount /Add-Package /PackagePath:OWNED-selected-servicing.cab /NoRestart
NATIVE-DISM /Image:OWNED-mount /Get-Packages /Format:List
NATIVE-DISM /Image:OWNED-mount /Get-PackageInfo /PackageName:EXACT-PRIMARY-IDENTITY

# Only after state/delta review and any separately approved pending-state decision:
NATIVE-DISM /Unmount-Image /MountDir:OWNED-mount /Commit /CheckIntegrity
NATIVE-DISM /Get-WimInfo /WimFile:OWNED-candidate.wim
NATIVE-DISM /Mount-Image /ImageFile:OWNED-candidate.wim /Index:1
    /MountDir:OWNED-verify-mount /ReadOnly /CheckIntegrity
NATIVE-DISM /Image:OWNED-verify-mount /Get-Packages /Format:List
NATIVE-DISM /Image:OWNED-verify-mount /Get-PackageInfo /PackageName:EACH-EXACT-PRIMARY
NATIVE-DISM /Unmount-Image /MountDir:OWNED-verify-mount /Discard
NATIVE-DISM /Get-MountedWimInfo
```

Each package's **before, Add-Package, after and exact primary** results are
separate operation rows/logs. A failed add still permits read-only post-failure
inventory/source-hash capture, not the next add/export/commit. Compare package
identities, states and supersedence before/after each step; stop on unexpected
state or unsupported operation. Retain full CBS/DISM operation logs from owned
scratch, including failure/reboot indicators. Do not copy a cumulative update
and claim its files imply the CBS baseline.

## Exit/pending/supersedence rules

- Exit0 means command completion only. Read actual package state/pending output.
  `Installed`, `Install Pending`, `Superseded`, absent and unknown are distinct.
- Exit3010 is **BLOCKED/reboot-required**, never rewritten as0/PASS. Preserve
  raw output, after inventory if possible and the owned mount state; stop further
  mutation for review. Any other unexpected/nonzero exit FAIL/BLOCKED; no blind
  retry, forced `/IgnoreCheck`, `/PreventPending` workaround or package removal.
- If all calls exit0 but committed primaries remain pending, a complete receipt
  can be `FINALIZATION REQUIRED`, not `CANDIDATE` or baseline PASS. A response
  `CANDIDATE` requires all prepared operations PASS/exit0, zero remaining mounts,
  unchanged original WIM hash, real output hash and **all seven exact primaries
  Installed**. Even that is not booted state112/runtime acceptance.
- Exact required primary becoming Superseded cannot satisfy the existing native
  state112 contract. Record the result, stop claiming equivalence and review the
  supported servicing/finalization design. Do not weaken the engine guard or
  substitute a subpackage identity. Accepted online WUSA+reboot evidence does not
  prove these offline calls work.
- Never load/write CBS registry hives to force112, remove pending.xml, reset
  pending/reboot flags, hack manifests/signatures or manually finalize transactions.

## Failure recovery and smallest finalization test

Failure leaves source and all evidence untouched. Record the exact owned mount,
WIM, request/environment pin, operation index, exit and pending inventory. Before
any cleanup, query `/Get-MountedWimInfo`; inspect paths against the owned run.
A maintainer may separately approve `/Unmount-Image /MountDir:EXACT-OWNED-mount
/Discard` to abandon **only that scratch mount**. No global `/Cleanup-Wim`, no
`/Cleanup-Mountpoints`, no `/ResetBase`, no repair of original/frozen images.
If unmount fails, preserve the run and native logs for investigation, do not delete
mounted directories or start over with a supposedly clean copy of partial state.
Record recovery separately (`none`, `owned-discard`, `manual-review`); it does not
turn failed servicing operations into PASS.

If boot-time finalization is necessary, define one new separately approved test:
commit a retained pending scratch candidate only after explicit review, apply it
with supported Windows deployment operations to a **new blank independent
virtual disk**, configure that new disk's boot through supported tools, and boot
in an offline disposable Windows7 BIOS/IDE VM. No new installation ISO is needed
for that minimal apply/boot test; disk/boot commands require explicit identity
and authorization, so none are provided for execution here. Record firstboot
CBS/Setup logs, normal shutdown/reboot sequence, exact seven primary identities
and native `CurrentState` DWORD112 checks. One additional normal reboot only if
actual pending evidence requires it. No copied DP0/user state, backend or drivers.
If remaining packages cannot be added until a prior reboot, preserve this as a
negative result and propose only the smallest supported sequence on that new
child; do not repeat the entire M0–M5 campaign. Runtime acceptance stays NOT RUN
until actual receipts are reviewed. No seed integration or ISO reconstruction yet.

## Receipt validation / handoff

The response template is deliberately allNOT RUN with null observed hashes; it
is **not a success receipt**. For an actual future response, use real operation
logs/artifact sizes/hashes and exact IDs/order, observed source/output/mount/state
values and matching independently pinned worker hash. Unknown keys/operations,
case-colliding/traversing/linked artifacts, missing logs, nonzero PASS, continuation
of mutating operations after stop, fake runtime PASS and unbound worker results
are rejected. Read-only after-inventory/source-hash diagnostics may follow failure.
Metadata consistency is not authentication of a self-reported command result.

```bash
python3 -I tools/image-worker-request.py validate-response \
  --input-lock build/m6/m61-inspect-e/input-lock.json \
  --request "$REQUEST" --response "$RESPONSE" --evidence "$OWNED_RECEIPT_ROOT" \
  --worker-environment-sha256 "$ACTUAL_REVIEWED_ENVIRONMENT_HASH" \
  --output "$FRESH_VALIDATION_OUTPUT"
```

Source WIM before/after pins must agree; Linux independently rehashes the original
ISO after the future experiment. Candidate WIM hash is recorded even if content
differs between repeats; no metadata rewriting to make it deterministic. Keep
private logs/binaries out of Git. Next gate is **real worker setup and identity
review first**, then explicit scratch-servicing authorization; this procedure
alone grants neither.
