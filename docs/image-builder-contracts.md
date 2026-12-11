# Image Builder draft contracts (M6.0)

**M6.0 design schemas remain draft; M6.1 now implements their fixed read-only profile/lock subset.** [Example profile](image-builder-profile.example.json) · [Architecture/stages](image-builder.md). Schema names are draft and must not be accepted by Update Engine as W76PKG1. No executable hooks or user credentials in any manifest. See [implemented CLI/precise output shapes](image-builder-cli.md): lock inputs are keyed by ID, directory hashes identify canonical file inventories, and private paths/run-specific receipts are separate. Worker/build contracts below remain proposals, not executable operations.

## 1. Selected configuration: `w76-image-profile/1-draft`

Use the example as the exact first-profile shape. Reject unknown keys/IDs, duplicate JSON keys, ambiguous integer/string versions, duplicate/case-colliding paths and unsupported schema versions. UTF8 JSON; hashes lowercase64-hex; versions strings, indexes positive integers, booleans actual booleans. Canonical semantic digest: UTF8, sorted keys, compact separators, no NaN/float values or duplicate keys. Also retain the raw file digest. Paths in public config are **logical input IDs or repo-relative recipe refs**, never machine-dependent discovery defaults.

| Required field | Contract |
|---|---|
| schema/profile/mode | Exact draft schema, stable profile ID, plan-only initially; no execution permission inferred from parsed configuration |
| source | Fixed Ultimate/AMD64/en-US identity; source index4, output index1 intentional export; boot1/2 boot-index2 preserved bytes. Inspector must confirm metadata, not only filename. |
| baseline | ID exactly the engine's `win7-sp1-amd64-m2.9`; existing catalog path+pin, seven exact KBs in accepted order, required runtime primary state112. Catalog includes9 inputs but only7 selected. Resolve primary identities against `src/update-engine/baseline.h`/accepted M2.9 report, fail on drift. |
| components | Exact DP0 legacy bundle/version/pin, engine version/binary pin, optional w76dpi version/manifest pin. No reinterpretation of Python/app versions as new engine identities. |
| drivers/external_backends | Empty lists for first profile; unknown/privileged selections fail closed, not silently ignored |
| hardware_profile | Single accepted BIOS/IDE/offline profile; firmware/devices/boot acceptance pinned in separate environment lock |
| reproducibility | Fixed source epoch, preserve-source/fix-owned timestamp policy, exact-or-explicitly-reviewed content-equivalence comparison; never rewrite CBS metadata for determinism |
| worker | Capability family selected, exact host/DISM/media-tool versions/hash/environment lock currently **null**; null is valid **only for readiness/plan mode** and must report execution BLOCKED |
| execution_authorized | false in example; an editable true value alone never authorizes worker/system/VM/physical actions. Separate reviewed per-run authorization required. |

Example is deliberately **not build-ready**: no fake worker hashes, empty paths or substituted Windows version. First implementation may validate this fixed profile rather than a generic resolver. No profile command line, PowerShell snippets, installer paths-to-execute, arbitrary registry edits or disk-partition recipes.

## 2. Input lock: `w76-image-input-lock/1-draft`

A private per-run JSON with these required fields (field specification; no fabricated complete lock):

```text
schema, builder_commit, config_raw_sha256, config_canonical_sha256
inputs[]:
  id, kind, bytes, sha256, source_reference, license_or_use_status,
  provenance_evidence_refs[], target_architecture, declared_owner
  [private resolved path is in a separate local paths map, keyed by id]
source_media:
  iso_input_id, volume_id, iso_filesystem,
  boot_wim_input_id, install_wim_input_id, selected_source_index,
  edition, architecture, language, os_version,
  image_index_map, boot_index, boot_asset_input_ids[], ei_cfg_input_id
servicing[]:
  order, kb, msu_input_id, servicing_cab_sha256, exact_primary_identity,
  accepted_signature_receipt_refs[], allowed_exit_and_state_policy
components[]:
  id, version, scope, legacy_manifest_input_id_or_binary_input_id,
  dependencies[], immutable_payload_refs[], notices_and_source_refs[]
toolchain:
  nix_flake_lock_sha256, nixpkgs_revision, host_os_arch,
  linux_tools[{name,version,sha256,resolved_store_identity}],
  windows_worker{host_build,architecture,tools[],environment_lock_sha256}
```

All selected assets must resolve to regular pinned local inputs. Do not follow package-controlled links/traversal or auto-download a similarly named replacement. Path mappings outside Git allow actual local source/package roots without publishing personal paths. A content identity is not publisher trust; require evidence/use-status separately. Missing source/license/provenance evidence is explicit BLOCKED or a named pending-publication gate, never an invented license grant. Source CAB digests come from the existing authenticity review/verification receipts; do not accept any nested CAB merely because it lives inside an MSU.

The source ISO, each original WIM and boot asset, accepted DP0 manifest/all87 entries, engine binary, optional package manifest/both payloads, selected MSUs, toolchain and recipe files must all be covered. For external directory manifests retain the **original exact bytes and independently recorded pin**, not an auto-regenerated manifest that legitimizes altered files. Local availability paths/sizes/pins are in the [readiness matrix](../research/installation/image-builder-readiness.md).

## 3. Worker request/response (fixed operations, no remote command executor)

M6.2-A concretizes the first OS-only scratch subset in separate `w76-servicing-request/1` and `w76-servicing-response/1` namespaces: [fixed metadata implementation and validation](image-worker-servicing.md). The broader worker/build envelopes below remain future design; they are not implemented execution capabilities.

`w76-image-worker-request/1-draft`: request ID, config+input-lock hashes, authorized stage range, expected source hashes/index mapping, target baseline/CAB inputs, seed refs/ownership delta, worker environment hash, **fresh workspace ID**, expected outputs. Stage IDs select reviewed implementation operations; no arbitrary command/script hooks in data. Transfer hashed inputs read-only; Windows worker needs admin rights only in its own fresh mount/scratch environment, never on Linux/accepted lab disks. Machine servicing execution is a separate future authorization.

`w76-image-worker-response/1-draft`: request/lock/worker identity hashes, each operation's exact command/tool/version/exit/status/log hashes, before/after package/WIM/index inventories, output hashes, live-mount count (must0), allowed file/ACL/hardlink/reparse deltas, pending-state findings, source-after hashes, failure/rollback classification. Stages3–6 cannot be asserted PASS from a supplied filename alone. Linux audit verifies outputs independently before accepting a completed stage.

## 4. Generated-media receipt: `w76-image-build-receipt/1-draft`

Required: run/profile/builder+config+lock+worker-response identities; ordered stage statuses PASS/FAIL/BLOCKED/NOT RUN with evidence hashes; input source before/after SHA256; generated WIM/index map/CBS inventory; ISO SHA256/bytes/boot-catalog+boot-image identities; complete media path/size/SHA256 inventory; seed manifest+ACL ownership; all tool recipes/versions; independent readback comparison. No self-referential hash: file manifest excludes itself, its pin recorded in receipt; receipt digest recorded separately.

Acceptance is a **separate** receipt namespace keyed by media hash, new VM/disk/snapshot/profile, actual commands/results and collected logs. Build PASS does not set runtime acceptance PASS. Per-user enroll receipts must correlate OS baseline, seed/DP0/engine pins, user token/context without publishing SID/profile paths, actual engine-created state, failures and preserved user data. Builder-created machine seed is not an adopted component.

## Compatibility/recovery invariants

- Keep accepted W76PKG1 and W76STATE1 bytes/semantics. No new DP0 pin, component ID, engine root override or state migration for first image.
- User enrollment refuses an existing managed installation; never merge a partially copied profile, overwrite documents/config or synthesize journal history. Resume only a recognized incomplete operation with revalidated inputs; otherwise stop and preserve evidence.
- Component rollback affects only active/previous revision; DP0 retirement preserves user data. OS packages/drivers/machine seed need separately governed deployment recovery, not per-user pointer rollback.
- Never execute a failed/partial worker response or reuse a scratch tree as clean input. Preserve failed mounts/receipts; authorized recovery targets only owned scratch. Hash original media after build, retain immutable inputs and both reproducibility outputs.
