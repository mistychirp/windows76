# Image Builder read-only CLI (M6.1)

`tools/image-builder.py` owns only **`inspect` and `plan`** for the fixed
`dp1-ultimate-amd64-lab-v1` profile. Both fully inspect the retained inputs and
emit the same deterministic lock, readiness and ordered plan. The operation
name and times differ only in the receipt. Neither operation executes the plan.
[Architecture](image-builder.md) · [Contracts](image-builder-contracts.md) ·
[Acceptance](image-builder-acceptance.md)

## Run

Use this checkout and its existing pinned, offline Nix development shell:

```bash
nix develop --offline --no-write-lock-file .#default --command \
  python3 -I tools/test-image-builder.py

nix develop --offline --no-write-lock-file .#default --command \
  python3 -I tools/image-builder.py inspect \
  --profile docs/image-builder-profile.example.json \
  --paths "$PRIVATE_PATH_MAP" --output "$FRESH_METADATA_DIRECTORY"
# Substitute `plan` for a fully validated planning receipt.
```

The output parent must already exist; the output directory **must not exist**.
Use a new name after a failure, never erase evidence to make the same name pass.
Outputs under ignored `build/` remain private. The selected tool hashes are in
`tools/image-builder-policy.json`; use the pinned shell, not an arbitrary Python
or replacement archive reader. No downloads are performed. Python isolated mode
is required. Tools run from the trusted checkout, never an input directory.

## Private path map

UTF-8 JSON with exactly this shape; each entry maps one logical ID to an actual
absolute local file/directory path. The following is a shape illustration, **not
a usable incomplete map**:

```json
{
  "schema": "w76-image-path-map/1",
  "inputs": [{"id": "source-iso", "path": "/absolute/private/original.iso"}]
}
```

All 15 IDs are required, exactly once:

- `source-iso`: original lawful Windows 7 SP1 AMD64/en-US media. The profile's
  fixed source selection `win7-sp1-retail-amd64-en-us` binds to this ID.
- `catalog`: unchanged `research/installation/updated-baseline-inputs.json`.
- `msu-kb3020369`, `msu-kb3125574`, `msu-kb2670838`, `msu-kb4490628`,
  `msu-kb4474419`, `msu-kb4536952`, `msu-kb4534310`: exact selected MSUs.
- `auth-json`, `auth-log`, `auth-top`: retained verification.json,
  verification.log and top-level-verification.log.
- `engine`: accepted `w76update.exe` 0.1.1.
- `dp0-kit`: complete immutable DP0 directory, including SHA256SUMS/all87 files.
- `dpi-package`: inactive w76dpi directory package, manifest/both payloads.

Resolve any pre-existing external-media link **when preparing the private map**;
the CLI itself rejects symlinks at every mapped path/ancestor. Never map adjacent
VM disks or add unselected packages. The actual retained paths are already in the
[readiness matrix](../research/installation/image-builder-readiness.md); old
verifier default paths are not populated, linked or silently substituted.

Unknown keys, duplicate JSON keys/IDs, nonintegral numbers, wrong profile values,
links/hardlinks, traversal, case aliases, overlapping roots, extra package-tree
entries, changed pins and missing files fail closed. Original-media inventory
allows internal spaces (the stock `.clg` filenames); owned-package relative
paths retain the narrower alphabet and Windows-reserved-name checks. No input
scripts, plugins or hooks execute. Editable configuration cannot authorize work.

## Metadata outputs and identities

The fresh directory is created mode0700 and contains only:

| File | Meaning |
|---|---|
| `input-lock.json` | Canonical UTF-8/sorted-key/compact JSON. Identifies raw/canonical profile, actual input bytes, full package inventories, source/WIM/boot metadata, CBS order/identities, evidence, source/tool/test recipe hashes and Nix tools. |
| `readiness.json` | Input validation/planning PASS; execution **BLOCKED**, named blockers. |
| `plan.json` | Ordered nine-stage metadata plan, linked to lock hash; first two read-only stages PASS, all future stages NOT RUN; every execute flag false. |
| `private-paths.json` | Actual paths, deliberately separate from content identity. Keep private. |
| `receipt.json` | Operation, run timestamps, path-map raw hash, output hashes, source-before/after identity. Run-specific, not reproducible byte identity. |

The draft lock's `inputs` is concretized as an object keyed by logical ID, not an
array with redundant IDs. WIMs/boot assets have derived input IDs; they remain
inside the original ISO, never written out. Directory `bytes` is the sum of all
retained files; `sha256` is SHA256 of the canonical relative-name→file-pin
inventory (`identity_kind: canonical-file-inventory`), **not** a raw directory
byte hash. The original immutable manifest pin remains separately recorded.
Nested `files` cover the exact manifest and every payload. Missing Windows
worker pins remain actual nulls, not fabricated tool identities.

Tool identities are resolved Nix-store paths and binary hashes. `builder_commit`
is the checkout HEAD at inspection; recipe hashes identify the actual worktree
code/policy/tests, including uncommitted implementation bytes. A later docs/code
commit changes HEAD and therefore the lock identity on a new run; it does not
invalidate the preserved earlier receipt. Byte-identical locks/plans are
expected for unchanged checkout identity, configuration, toolchain and inputs.
Raw profile whitespace changes its raw digest, while its canonical digest stays
stable. Private path-map bytes/times/operation belong to run receipts, not the
canonical lock. Do not compare timestamps as content reproducibility evidence.

CLI success exits0 and explicitly says execution BLOCKED. Invalid data exits1;
unknown operations/options exit2. Failures after output creation retain a
`failure.json` (and any already-written metadata); preflight failures such as an
existing output, bad profile or unsafe map leave no new directory. Diagnostics
are local/private and may contain OS-provided paths. Never overwrite a failed
output or interpret partial metadata as a successful receipt.

## Scope and limitations

The ISO is fully hashed before and after; original WIM bytes stream through
7-Zip into hashing and bounded header/XML inspection. Only selected small boot
assets enter memory. No full WIM/install tree, mount, servicing command, new
ISO/disk, guest, VM, backend, driver or deployment is produced or invoked.
`qemu-img` is binary-identified only; no disk operation is run.

This is bounded metadata/content verification, not full WIM integrity, a new
signature campaign, publisher authentication or license clearance. Normal read
access-time effects are not prevented. Per-read stat checks and repeated
hashes detect ordinary changes, not adversarial same-user TOCTOU races. Inputs
should remain quiescent; no filesystem sandbox is claimed.

Execution remains gated on a lawfully supplied supported Windows10 AMD64 worker
and pinned DISM10/oscdimg/dependencies/environment, offline servicing proof,
seed/enrollment implementation and independent clean-install acceptance. No
Windows11 fallback, automatic acquisition, source capture, security weakening,
Update Engine format change or main merge is authorized by this tool.
