# M6.1 — read-only Image Builder verification

2026-12-11, Linux AMD64 Desktop, topic `m6/image-builder`, starting HEAD
`903be20`. **PASS: owned inspect/plan CLI, synthetic tests and repeated retained-input
inspection/planning. Execution BLOCKED.** No Windows image generated or tested.

[CLI usage/actual schema](../docs/image-builder-cli.md) ·
[Implementation](../tools/image-builder.py) · [Fixed policy](../tools/image-builder-policy.json) ·
[Tests](../tools/test-image-builder.py) ·
[M6.0 inputs](../research/installation/image-builder-readiness.md) ·
[Durable findings](../research/installation/image-builder-readonly.md)

## Implementation and scope

Only `inspect` and `plan` exist. Both validate the exact first profile and emit
fresh metadata; no stage is executable. Duplicate JSON/IDs/paths, unknown
configuration/hooks, unsafe paths/links, missing/changed inputs, catalog/CBS
identity drift and existing outputs fail closed. Private mapped paths are
separate from content identity. Original DP0/W76PKG1/W76STATE1 formats and
Update Engine are unchanged. No automatic acquisition, guessed worker identity,
Windows11 fallback or configuration-derived execution authority.

The retained source ISO, streamed original WIMs, small boot/edition assets, seven
MSUs, three retained signature evidence files, catalog, DP0 manifest/all87
payloads, engine0.1.1 and optional w76dpi manifest/both payloads validate.
The lock has 15 mapped inputs plus five original-media-derived IDs, complete
nested directory inventories (88 DP0 files including manifest; three w76dpi
files), exact seven primary CBS identities/CAB pins and source4→output1 mapping.
No output WIM/export exists. Original boot.wim PE1/Setup2/boot-index2 preserved
as an input identity, not a new boot test.

## Commands, environment and local evidence

Run from the trusted checkout, with the existing unchanged flake.lock/nixpkgs
`2786a2a72088ecf32aea5b3ec52099e6a7cff78f`:

```bash
nix develop --offline --no-write-lock-file .#default --command \
  python3 -I tools/test-image-builder.py

# Private map created under ignored build/m6/m61-inputs/paths.json,
# using the actual retained locations from the M6.0 readiness matrix.
for item in inspect-e plan-c inspect-f plan-d; do
  op=${item%-*}
  nix develop --offline --no-write-lock-file .#default --command \
    python3 -I tools/image-builder.py "$op" \
    --profile docs/image-builder-profile.example.json \
    --paths build/m6/m61-inputs/paths.json \
    --output "build/m6/m61-$item" || exit
done
git diff --check
```

The actual map explicitly resolves the existing external-media link to its
real source path; the CLI does not follow links or scan adjacent VM files.
No old build/m2 defaults were populated to accommodate another verifier.
Tool hashes match M6.0 exactly: Python3.14.10, 7z17.05 banner/17.06 store,
xorriso1.5.8.pl02, qemu-img11.1.2. Git additionally resolves to store package
2.56.1, binary SHA256
`61a52ed04ed6f1bd2b7e774b289f62b1b3e10056769103b1c5a14541f0a43a93`.
Full tool paths/digests are recorded in the private locks and fixed policy;
qemu-img is hashed only, never invoked on a disk. Git only reads HEAD.

Private evidence directories contain five JSON files each, no WIM/tree/ISO:
`build/m6/m61-inspect-e`, `m61-plan-c`, `m61-inspect-f`, `m61-plan-d`.
`build/m6/m61-repeat-check-final.json` records the four-way byte comparisons and
receipt digests. `build/m6/m61-synthetic-final.txt` retains final synthetic output.
No guest/snapshot is applicable. Full protected-VM-disk hashing and VM structural
verification **NOT RUN/not applicable**: no disk opened or guest launched;
accepted parent pins/chain remain in prior reports. No host changes.

## Results and exact identities

**PASS synthetic:** 19 unittest methods plus parameterized cases, exit0.
Small generated fixtures substitute for media/MSUs/payloads and mock only
external data readers/tool discovery; they do not create Windows images.
The real bounded subprocess reader is separately tested for successful output,
nonzero exit, stdout/stderr bounds and timeout. Coverage includes fixed-profile
selection/activation/worker rejection, duplicate/nonintegral JSON, map aliases,
traversal/reserved names, symlink/hardlink/extra-tree rejection, original-media
spaces, wrong actual XML edition/index/arch/language, entity/encoding/header
bounds, selected-input tampering/removal, catalog/CBS/repository/tool drift,
existing-output preservation, controlled failure receipts/nonzero, source-change
detection, deterministic outputs and fresh-output-only writes.

**PASS real:** inspect twice and plan twice, each exit0; all report execution
BLOCKED. The four canonical outputs are byte-identical:

| Output | SHA256 |
|---|---|
| input-lock.json | `a3714b60291615cc5db3cb9ec15af9115db6e581d69cc415b121f2b42274e16f` |
| readiness.json | `1e6835927b1263f6a30140b307db05bf1cac0a90b430133405eae5410ed17792` |
| plan.json | `25657bf459772b3de0444331eefc450aaae9c4a54dfd34e7e25b1d356cc569a9` |

Profile raw SHA256
`5db2d73e13403d66ecf512c8c6c54d7a1b49e8efa8615aecae8d44cb5c3b57dc`;
canonical SHA256
`e642de19b50135a5c83e866596fb88499caf00b8a4b7edec2eeddf8eb5d45bfc`.
Builder HEAD during these runs is `903be20`; the locks also identify exact
uncommitted implementation bytes, not a claim they were already in that commit:

| Recipe | SHA256 |
|---|---|
| tools/image-builder.py | `f802b8a3d9ef41f39e6cdc871b59cfad06418fae1a6ff787cbc89d74754aff18` |
| tools/image-builder-policy.json | `d57e23a880857a64a3b9812fc01da67e3d0c1df7308a0df4fbe541b71db5ea90` |
| tools/test-image-builder.py | `6325ae9d33378ed8004fde4c6e61f36015d9479b60f98dad0e33b0d1c863d83d` |

Run receipts differ by operation/timestamps; they are not canonical content:

| Run | receipt.json SHA256 |
|---|---|
| inspect-e | `4b76b8dcb3b67a274657fee626a64fcf4fed15231ec726239cc81b40645788b8` |
| plan-c | `cf3209869c110fbcc3a9bcbbf14fc92b9f99076d83cdaabfe761a87d64b7ea78` |
| inspect-f | `cae9016b1ffd3c67aa6512d89fbe7c9d2609282dd5cbadbda2a3fafc5199f992` |
| plan-d | `bd2d60019db227dd8c140d55467735a0b181a2fb73a660e2b67c203c80a52330` |

Each run fully hashes the 3320903680-byte source ISO before and after:
`36f4fa2416d0982697ab106e3a72d2e120dbcdb6cc54fd3906d06120d0653808`,
identical. WIM/boot/MSU/component digests agree with M6.0 pins. Per-read stat
checks also guard changes while hashing; normal access-time behavior is not
prevented. This is content preservation at the stated scope, not a filesystem
sandbox or adversarial same-user race guarantee. New commits change HEAD and
therefore future lock hashes; use recorded recipe identities to reproduce this
pre-commit comparison, not the expected hash of a later checkout.

## Negative result retained

First actual run `build/m6/m61-inspect-a` **FAIL**, exit1, retained failure.json:
`unsafe path component`. Four original `.clg` filenames contain internal spaces;
the owned-package path alphabet had incorrectly been applied to UDF inventory.
No input was repaired/renamed. Fixed media-only space acceptance, kept package
rules strict and added a stock-name regression fixture. Intermediate
`m61-inspect-b` PASS is retained but predates the final test/encoding refinements;
the earlier four-run comparison also remains retained. Final lexical path review additionally rejected Linux double-root (`//`) aliases, with a regression case, to keep overlap checks unambiguous. The four runs above identify the final code/tests. No failed directory was overwritten.

## Limits, rollback and next step

Read-only metadata validation/planning **PASS**; build/apply/mount/servicing,
new WIM/ISO/install-tree, guest/VM/physical execution, enrollment, clean-install
and new runtime/Aero acceptance **NOT RUN**. No signature campaign repeated;
reviewed signature receipts and content hashes are reused, not publisher trust
inferred from a filename. No upstream binaries or private path-map/output files
are committed. No source/VM/backing/frozen-image modification, backend inclusion,
security weakening, installer execution or main merge.

No source rollback needed: inputs unchanged, outputs isolated and preserved.
The code is reversible by a reviewed topic-branch revert; do not delete evidence
or alter retained lab state as cleanup. Publication/third-party rights remain
separate, not cleared by a private inspection pass.

Execution blockers: unpinned supported Windows10 AMD64/DISM10/licensed oscdimg
worker/dependencies/environment; unproven offline servicing/finalization;
unimplemented machine-seed ACL/current-user completion; independent clean-install
acceptance; no execution implementation/authorization. **Next:** maintainer
supplies the lawful supported worker identities/environment and separately
authorizes its preparation/scratch servicing experiment. Do not auto-select
Windows11 or implement execution from editable configuration.

Handoff: commit/push only owned CLI/policy/tests, concise documentation/findings,
this sanitized report and STATUS/ROADMAP to `m6/image-builder`. Private `build/m6`
artifacts stay ignored. Main merge and all future worker/VM/physical operations
remain unapproved. No unrelated tracked work changed.
