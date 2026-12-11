# Image Builder acceptance and dependency-ordered backlog

M6.0 preparation,2026-12-11. **All generated-image acceptance below NOT RUN.** [Architecture](image-builder.md) · [Readiness](../research/installation/image-builder-readiness.md). No new VM, installation, source extraction tree, mounted WIM, servicing or deployment in this checkpoint.

## M6.2 worker checkpoint

[M6.2-A recovery-d](../reports/2026-12-11-m6-worker-final-acceptance.md) passes
identity/lifecycle/isolation and explicit bounded offline legacy-use disposition;
full security remediation remains NOT ESTABLISHED. M6.2-B real-input media and
fixed native runner preparation is authorized; [maintainer-only scratch run](image-worker-scratch-run.md).
Servicing, firstboot finalization, generated installation ISO and all clean-install
acceptance remain NOT RUN. M6.1 stays read-only; no execution command added.

## Minimal independent clean-install acceptance

Use first **generic BIOS/IDE/offline** profile, existing pinned QEMU/SeaBIOS device set, fresh exclusive disposable disk/run directory, normal Setup/local OOBE. Do not use frozen M0/DP1/experimental child as target, source or backing for the installation disk. No physical disk identifiers/partition commands baked into profile; future unattended disk automation limited to an explicitly new disposable test disk and separate approval. Preserve original media/input pins and output ISO/manifest/worker receipts.

| Step | Expected result / required evidence |
|---|---|
|1 Media audit | Independently trusted ISO hash, full readback/manifests, BIOS+EFI boot assets/catalog, original boot.wim hash/indexes and generated Ultimate1 mapping verified. This is static preparation, not boot PASS. |
|2 Boot Setup | Generated ISO read-only, new disk only writable, no NIC. Setup boots with display/keyboard/media/disk visible; log actual profile and boot errors. UEFI not inferred from BIOS. |
|3 Clean install | Select declared Ultimate/en-US on new disk, ordinary lawful activation/OOBE policy, no copied account/profile/secrets or security changes. Record image/edition/architecture and Setup results. No activation keys in logs/Git. |
|4 Detached-media cold boot | Normally shut down, detach installation ISO, boot installed OS independently. Record backing/device inventory, exit/lifecycle receipts, no disk-parent writes. |
|5 Actual OS baseline | DISM/CBS seven exact primary identities/versions Installed112, no unexpected pending/reboot/signature failure; native+WOW64 UCRT/secure-loader behavior consistent with accepted M2.9. No QFE-only pass, hidden package substitutions or reset of guard. If offline path fails, preserve and revisit declared servicing design. |
|6 Native desktop | Explorer, Start, taskbar, Control Panel, stock Notepad/Calculator, text save/reopen, native legacy x86/AMD64 controls; record observed errors. Standard VGA cannot prove Aero. Aero/visual gate BLOCKED/NOT RUN until separately validated graphics lineage, never unknown driver injection. |
|7 User enrollment | Start common completion entry under ordinary user context, seed hashes verified, correct current-user LocalAppData, exact DP0 pin/full payload, existing data never overwritten. Independent errors/nonzero and no COMPLETE on failure. No SYSTEM-profile or maintainer-profile install. Refuse duplicate/conflicting/partial install as designed; retain partial data/receipts. |
|8 Practical apps | Corrected external smoke: Python3.11.9 x86/x64 pointer size/import/path/Unicode I/O/subprocess42 and architecture-matched app-local provider paths, exits0. Original Npp text/Find/UTF8 save/reopen plus saved bytes/hash, renderer/context noted. No DPI/backend module silently enabled. |
|9 Engine state | Exact0.1.1 EXE, native `adopt`/status receipts, dp0=0.0.0 current=none previous=none initially, no prefilled state/history. All baseline/immutable checks actually run. Native interruption recovery remains separate unless deliberately tested. |
|10 Applicable component rollback | Explicitly install optional pinned w76dpi package **only as a test**, no auto-launch. Verify status, opt-in/fallback separately if selected; rollback current=none and original controls/data preserved; retained revision/workspace behavior intact. OS rollback not claimed. First image policy remains off by default. |
|11 Preservation/recovery | Normal shutdown/QEMU exit/child check, original source/media digest unchanged, fresh output/logs retained. Independent repeat from a new empty disk required for reproducible deployment claim; snapshot/OS rollback separate evidence, not implied by package rollback. |

Record PASS/FAIL/BLOCKED/NOT RUN separately for static, build, VM and hardware. A successful build or existing DP1 runtime does not certify the newly composed image. Reuse accepted fixture binaries and semantics; do **not** rerun entire M0–M5 campaigns, backend investigation or OEM inventory. New-image acceptance is the smallest new experiment, not repetition of old component implementation research.

## Short backlog ordered by dependencies

| Order | Task | Done when / dependency |
|---|---|---|
| **M6.1** | **Read-only input-lock validator + inspect/plan command**, fixed first profile | Below; independent of missing worker, no image writes |
|2 | Pin supported Windows10 AMD64 worker and lawful DISM10/oscdimg/tool dependencies | Exact host/build/arch/binary hashes, rights and clean NTFS scratch; existing Windows11 REFERENCE not blindly reused. Separate execution authorization, no large auto-downloads. |
|3 | Minimal worker request/receipt and single-edition offline servicing feasibility | Fresh source copy only; supported export4→1, accepted seven CAB/order/state checks, commit/reopen and actual firstboot finalization constraints documented. Stop on unsupported/pending/supersedence mismatch; no capture of retained lab user disk. |
|4 | Machine seed + standard-user completion supervisor | Exact unmodified DP0/engine/optional inactive package, owned paths/ACL/shortcut and policy-respecting user action; strict postcopy/adopt/error receipts, no synthetic state, no overwrite. Small owned recipe, not updater redesign/native API work. |
|5 | First UDF install ISO + audit | Pinned oscdimg/boot assets, full readback/source preservation; record non-byte-identical metadata if any. No need for Linux-only repacker first. |
|6 | First independent clean install and detached-media controls | Checklist above; correct failed/blocked stage only, no broad new investigation. A genuine installable candidate with explicit enrollment, not just another transfer ISO. |
|7 | Repeat/equivalence, accepted graphics/Aero and optional hardware profiles | Independent new disk; preserve initial failures. Physical T460p remains separately approved/recovery-gated. Backend stays excluded. |

Public release/license clearance, signed Update Repository/GUI, generic component resolver, extra editions, modern boot profiles and VxKex continuation are **not prerequisites to implementing M6.1**, but none gains permission or acceptance from private image construction.

## M6.1 acceptance contract — implemented read-only slice

Implement **one owned read-only CLI**, provisionally `tools/image-builder.py inspect|plan`, and focused synthetic tests. No build/apply/mount/serve/guest/servicing execution subcommand in that slice.

Inputs: draft profile, private logical-ID→local-path map, immutable shared package catalog, current evidence refs. Outputs: fresh lock/readiness JSON and ordered stage plan only (metadata/logs, **no Windows image, extracted image tree or ISO**). Use existing pinned Python/7-Zip for UDF/WIM metadata as bounded data readers; no downloaded plugin or interpreter execution from input directories. Validate edition/index/architecture/language from actual source XML/header, all selected asset size/hash/manifests, exact package/order/baseline agreement, engine/DP0 identity rules and source-file preservation. Record worker nulls as execution blockers, not fake hashes or a fallback Win11 environment.

Tests: valid fixed profile; wrong ISO/edition/index/machine/language; duplicate JSON/IDs/paths; traversal/symlink/case collision; tampered/missing DP0/payload/engine/MSU pin; catalog drift; unexpected KB/driver/backend activation; pre-existing output; unknown command/hook; worker absent correctly BLOCKED for execution while plan succeeds; all writes confined to fresh metadata output, source hashes unchanged. Verify proposed source4/output1 mapping without exporting any image.

M6.1 acceptance: locked plan agrees with M6.0 inspected assets, reproducible canonical metadata on identical inputs, useful missing-input/worker diagnostics/nonzero invalid-input behavior, no source-image mutation or speculative servicing. Then request the supported worker inputs/authorization for task2–3. M6.0 preparation did not implement this slice. **M6.1 now meets the read-only scope:** [usage](image-builder-cli.md), [19-test/four-run evidence](../reports/2026-12-11-m6-image-builder-readonly.md). All generated-image acceptance above remains NOT RUN.

## ThinkPad path, not sole architecture

Reuse [T460p dual-boot design](../research/installation/t460p-dual-boot.md) and [M4 bounded signature closure](../reports/2026-12-10-m4-signature-closure.md). Generic BIOS VM installability does not prove T460p UEFI/legacy-video/ACPI/xHCI/AHCI/NVMe/graphics or correct ESP/NVRAM writes. Installation source/input/storage and installed-OS binding both need gates. Driver inclusion must be exact/necessary/signed with distinct boot.wim/install.wim coverage; default generic profile has none.

Existing internal target partition only after identity/backup/restore verification and explicit write approval; preserve NixOS, recovery/MSR, all partition boundaries and shared ESP/systemd-boot files/boot order. No repartition/format/ESP/firmware/NVRAM operation, physical test or recovery execution authorized now. T460p is first intended platform, not an image format hardcoded to one machine.
