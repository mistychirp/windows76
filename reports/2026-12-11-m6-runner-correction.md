# M6.2-B.1 — actual run-001 failure and narrow native-runner correction

2026-12-11, `m6/image-builder`, starting
`b3c038b4085074f890f258c0db81d031d08736b7`.
**M6.2-A remains accepted** for the same bounded offline legacy-research use;
no new identity collection, reinstall, Worker recreation or security-clearance
claim. Corrected run-002 guest execution/WIM servicing/runtime acceptance are
**NOT RUN**. [Exact current rerun/export handoff](../docs/image-worker-scratch-run.md).

## Supplied native evidence — verified, originals preserved

| Private file under build/m6/scratch-export-a | Bytes | SHA256 |
|---|---:|---|
| SCRATCH-A.ZIP |20489|`a623c4d2e4d1e741c78053754011a640f627233dbb433c2fc5d926d1324bca7c`|
| VBox.log |238660|`8dc096720ccda4e1da4f1e1a3a88cfddf29e0bb29741b1a9b99a350d31e8b2a0`|
| worker.txt |3379|`a2c5eda704bdbb4efe6dab1a690cd98314365924fb6d1184b6d74c43d953db09`|

Existing bounded servicing ZIP extractor PASS; extracted only to fresh private
`build/m6/scratch-evidence-a`. Existing independent response validator PASS as a
**FAIL** receipt at `build/m6/scratch-response-validation-a`; no result rewritten.
All17 referenced artifacts' bytes/hashes verified. Copied environment, request,
operations and original template match the original approved metadata. Preflight
identity records the approved runner/manifest hashes. Native PowerShell5.1 parse
PASS and the initial harmless `$rrunner` typo are maintainer observations; the
typo did not execute the runner and is not a servicing failure. Actual corrected
invocation's native captures/error files corroborate the executed failure.

## Exact operation sequence and completed checks

| Ordered executed row | Native exit / runner row | Actual evidence |
|---|---|---|
| preflight |0 / FAIL | Native DISM19041.3636 Get-MountedWimInfo succeeded; raw No mounted images found; parser then throws Groups-property error |
| mount-inventory (failure diagnostic) |0 / FAIL | Same read-only native inventory succeeds and reports no mounts; same parser error repeats |
| hash-source-after (failure diagnostic) |0 / PASS | D:\\inputs\\install.wim2954401643 bytes/SHA256 matches accepted original WIM |

**Every other operation is NOT RUN**, including hash-source-before (that named
row), source-index, independent source copy, export, export inventory, mount,
all CAB selections/before/add/after/primary operations, commit/reopen/close and
candidate hashing. All seven package states NOT RUN, output hash null,
finalization/runtime NOT RUN. Thus **no source/candidate WIM mutation, export,
mount or Add-Package occurred** in this execution. Fresh guest workspace
creation/ACLs, compilation scratch and evidence files did occur; do not relabel
that as no filesystem writes. Preserve all of guest run-001; do not delete/reuse.

Pinned code flow plus exported preflight.identity/native captures corroborate:
manifest/all media-member hashes and fixed canonical contracts; exact approved
OS/build/UBR/edition/native AMD64 PowerShell; worker reboot/process checks; fresh
fixed NTFS workspace with private Administrators/SYSTEM ACL, lock and
83499167744 bytes free; tool/dependency inventory/signatures/hashes; current
native expand.exe trust/stability check. Native expand was **not executed**.
Its observed SHA256 `210a43646b58a60035cedc30281f3414dd6a551a62255aac7ef828c5d7ea46ce`
is a new recorded observation, not a changed environment or invented historical
collector pin. The **C# helper compiled/loaded successfully**, corroborated by
two complete native process captures through it (no timeout/output-limit/
incomplete flags). This is exported guest evidence, not agent compilation here
or independent Linux Authenticode execution.

The no-mount **parser/guard did not complete**: original response correctly
retains mounted_images_remaining=null. Do not rewrite it to0. Independently,
both successful raw native inventories explicitly report zero mounts; no later
WIM-mutating operation ran. Rerun preflight still must check current mount state.
The source-after WIM hash is
`6439b89b59bf07dda1c3a345fc76a97f207fabf698a5946271eb676de053d62f`.
Manifest validation also hashed original inputs before preflight; null named
source-before row is not fabricated into an executed operation.

## Confirmed root cause and bounded audit

Original `tools/run-image-worker.ps1:608–614` assigns Regex MatchCollection to
local `$matches`. On empty inventory, a successful scalar `-match` replaces the
case-insensitive automatic `$Matches` with a hashtable. The following pipeline
then accesses `.Groups` on that hashtable under StrictMode. This exactly explains
both error artifacts and null count after native exit0. It is not a DISM failure,
unsupported WIM command, bad media pin or failed C# compilation.

Correction renames that collection **$mountMatches**, uses Regex.IsMatch for the
empty marker, preserves return-as-one-object array semantics, and counts only
validated paths. Related fail-closed checks reject blank/missing-colon records,
newline-consumed fields, conflicting empty/nonempty markers, invalid or duplicate
paths; malformed data cannot become a clean0 result. The CAB-selection collection
is also renamed **$cabMatches** so its -notmatch guard cannot collide with the
same automatic variable. Audit of remaining executable PowerShell assignments,
regex sites and collection-return consumers found no other automatic-variable
collision requiring a change. A PowerShell AST audit is included in executable
tests, excluding the C# here-string. No unrelated servicing/state/authorization,
identity/signature, isolation, timeout, cleanup or pending guard was weakened.

## Executable regression coverage and actual test limits

`tools/test-image-worker-mount-inventory.ps1` parses the owned runner and loads
**only Require and Read-MountInventory function ASTs**, never the runner body or
C# helper. It runs17 data-only cases: original $Matches collision positive control
under StrictMode; recognized empty CRLF/LF; single/multiple/tab-delimited mounts;
exact returned object[]/string element types and integer response counts;
unrecognized/malformed/contradictory/duplicate input failing closed without a
count; and executable PowerShell automatic-assignment AST audit. The old Groups
failure must actually reproduce in its positive control. It is on corrected media
and must pass natively **before** run-002 mutation is authorized by invocation.

No suitable host powershell/pwsh is installed; no package/runtime was acquired.
**These17 executable cases are NOT RUN here**. Python test wrapper skips them
rather than claiming source assertions are runtime execution. Original runner's
native parse PASS does not prove corrected runner/test parsing or execution.

Final host suites: worker25PASS; collector20PASS/1 parser SKIPPED; M6.1 builder
19PASS; runner29PASS/2 SKIPPED (parser + executable functions); preparation/export
9PASS. **102PASS/3SKIPPED**, source/synthetic scope only. Corrected native parser,
executable regressions, C# recompilation and servicing remain NOT RUN. Test logs
under private `build/m6/scratch-correction-b1/`. Whitespace/local-link checks PASS.

## Lifecycle, isolation and safe rerun disposition

Host log opens19:03:33.463317UTC. At elapsed19:18.414846 it records
`VMMDev: Guest requests the VM to be turned off`, followed by direct
RUNNING→POWERING_OFF→OFF. Full transitions reviewed; no pause/GUI force-off,
save-state or VM reset. AHCI port reset earlier is a controller event, not VM
reset. Final VMState=poweroff at19:22:50.328UTC; all8NICs none, clipboard/file
transfer/drag-drop disabled, no SharedFolder mappings, USB/EHCI/XHCI/VRDE/UART/LPT
off. New read-only current profile is byte-identical to supplied worker.txt.
**Normal shutdown and restored isolation PASS observed**; no exact UI action is
invented. No guest disk full audit/snapshot/repair performed. Raw no-mount evidence
and absence of mutating steps make preparation of a fresh run-002 safe at this
scope; current native preflight remains mandatory. M6.2-A is not reopened.

## Export defect — actual failure retained, no write-lock workaround

Maintainer reports add --transient succeeded, both live showvminfo forms confirmed
the writable transient mapping, but modify failed VBOX_E_INVALID_OBJECT_STATE /
LockMachine(LockType_Write). No supplied live-profile files independently establish
the enum policy from that time. Host log **does** independently record the one
export mapping with writable, automount=false, empty automount point,
create_symlinks=false, missing=false. Final/current profiles prove absence after
shutdown. The failed modification is **not** claimed successful or necessary for
that actual log observation.

Exact installed VBoxManage7.2.22r175245 help confirms add --transient is the live
creation mechanism, writable by default, automount only when explicitly requested;
remove supports --transient. Modify has no transient option and the actual running
VM attempt fails its machine-write lock. Installed binary exposes transient
Name/Path fields and human `symlink-policy` reporting. This targeted review uses
actual installed help/binary and run log, not an assumed newer-version interface.
An attempted official7.2.22 source URL redirected to current main; not used as
version evidence. No infrastructure/VM changes or acquisitions.

Corrected handoff uses add --transient **without modify**, captures both live
read-only profiles and mapping log outside the fresh empty shared directory, and
requires exact sole transient name/path, writable, symlink-policy forbidden,
automount=false/empty point/create_symlinks=false, and unchanged isolation before
copy. If a restriction is absent/unconfirmed, export BLOCKED: remove only that
transient mapping and preserve guest evidence, no symlink enablement or broader
access. Verify no mappings after normal shutdown; transient is not a waiver.

## Fresh corrected media — actual full readback PASS

Private `build/m6/scratch-preparation-b`, leaving preparation-a untouched:

| Artifact | Bytes | SHA256 |
|---|---:|---|
| scratch-inputs.iso |3893364736|`3a3b3675c9b0a2728f2eeba47d387c0d55bcef098155482801659041ba5961a7`|
| media/input-manifest.json |2287|`580a8b8adadef304b14f09ec128d7ec0ccd939c5e40c08ab2521069738caca91`|
| run-image-worker.ps1 |63283|`b662254b26d3bce8aa378c5d589d1ba677c17d386c2a61713634e8c383eb558c`|
| test-image-worker-mount-inventory.ps1 |5852|`24d76c2b70aaeb4ffd3d7c8fa4a98ea770b19473aa8ab2ff05e59e4c178aec7e`|

All19 files streamed from completed disc and checked by exact bytes/hash. Xorriso
boot audit reports No El Torito information was loaded. Original source ISO
3320903680 bytes/hash `36f4fa2416d0982697ab106e3a72d2e120dbcdb6cc54fd3906d06120d0653808`
before/after PASS; seven original MSUs/authenticity receipts unchanged. All original
manifest members except corrected runner match preparation-a; only new parser
test added. Original preparation-a disc independently rehashed unchanged:
`7eebeb52d10ae81a9d8959b4ee3f3d0cce902ba6be3c68f1ef2e1c5eb5e7236c`.
Accepted M6.1 lock/environment/request remain unchanged. All artifacts/raw data
stay ignored/private, no proprietary binaries committed.

## Reproducible commands and next action

Actually run, from the topic checkout:

```bash
sha256sum build/m6/scratch-export-a/{SCRATCH-A.ZIP,VBox.log,worker.txt}
python3 -I tools/image-worker-transfer.py unpack-servicing --archive build/m6/scratch-export-a/SCRATCH-A.ZIP --output build/m6/scratch-evidence-a
python3 -I tools/image-worker-request.py validate-response --input-lock build/m6/m61-inspect-e/input-lock.json --request build/m6/scratch-preparation-a/media/request.json --response build/m6/scratch-evidence-a/response.json --evidence build/m6/scratch-evidence-a --worker-environment-sha256 5af01345503dd149bbc5e91eeb65178b495b7279461bb9c50ecf1ae909da472a --output build/m6/scratch-response-validation-a
VBoxManage showvminfo Windows76-WORKER --machinereadable
VBoxManage sharedfolder add --help
VBoxManage sharedfolder modify --help
VBoxManage sharedfolder remove --help
nix develop --offline --no-write-lock-file .#default --command python3 -I tools/test-image-worker-runner.py
nix develop --offline --no-write-lock-file .#default --command python3 -I tools/test-image-worker-scratch-preparation.py
# Existing worker/collector/builder suites also run under the same pinned Nix shell.
nix develop --offline --no-write-lock-file .#default --command python3 -I tools/prepare-image-worker-scratch.py --input-lock build/m6/m61-inspect-e/input-lock.json --path-map build/m6/m61-inputs/paths.json --environment build/m6/worker-recovery-review-c/identity-c/environment.json --output build/m6/scratch-preparation-b
nix develop --offline --no-write-lock-file .#default --command xorriso -indev build/m6/scratch-preparation-b/scratch-inputs.iso -report_el_torito plain
```

Next: maintainer follows the hash-pinned handoff, executes the17 parser/audit cases
inside native PowerShell5.1, and only after PASS explicitly invokes corrected
runner against **C:\W76Scratch\run-002**. No automatic VM start/guest execution,
application/driver/kernel integration, installation ISO or main merge. Preserve
run-001, old receipt/media and every negative result. No rollback/cleanup is
needed for WIM mutation in run-001 because none occurred; owned scratch deletion
is not authorized. Future failure cleanup remains separately reviewed exact-owned
mount discard only, never global cleanup or forced finalization.
