# M6.0 — Image Builder architecture/readiness checkpoint

2026-12-11. Created `m6/image-builder` directly from reviewed `b22bf62ef68ef406401890e4438867bf34312113`; no main merge. **Focused preparation PASS; implementation/Windows image generation/servicing/VM acceptance NOT RUN.**

[Architecture/build stages](../docs/image-builder.md) · [Input/component matrix and actual paths](../research/installation/image-builder-readiness.md) · [Draft contracts/profile](../docs/image-builder-contracts.md) · [Acceptance/backlog/M6.1](../docs/image-builder-acceptance.md)

## Observations and reusable inputs

**PASS read-only source identity:** exact original ISO3320903680 bytes / SHA256 `36f4fa2416d0982697ab106e3a72d2e120dbcdb6cc54fd3906d06120d0653808`, agrees with accepted M0. Independently hashed before and after this inspection; final digest identical. Source inode/size/mtime also unchanged during metadata inspection. No chmod/mount/source-tree edit; normal read access-time behavior is not an integrity claim.

**PASS streamed WIM metadata/identity:** boot.wim168645371 bytes / `4a658b18881575b36bdc5876ff61693c9fff19ffc386860cb5a32918c9d5881c`; PE1/Setup2, boot index2. install.wim2954401643 bytes / `6439b89b59bf07dda1c3a345fc76a97f207fabf698a5946271eb676de053d62f`; indexes1 HomeBasic,2 HomePremium,3 Professional,4 Ultimate. All AMD64/en-US6.1.7601.17514/SP1. Selected **source4 Ultimate**, intentional future single-edition **output1**, no other edition substituted. Header counts agree with XML. These are read-only hashes/header/XML observations, **not full WIM-integrity/CBS/ACL validation**.

**PASS read-only boot inventory:** UDF volume GSP1RMCULXFRER_EN_DVD, original BIOS+UEFI catalog entries, exact boot files/ei.cfg hashes in readiness matrix. xorriso sees only an ISO9660 stub tree and issues hidden-boot-image/rough-size warnings; complete source filenames/WIMs accessible through7z UDF view. This is a concrete reason not to replay/modify the source with the existing data-ISO recipe. BIOS/UEFI asset availability is not new boot/UEFI acceptance.

**PASS reusable payload identity:** all seven selected M2.9 MSUs at the actual transfer root match committed hashes, plus all three retained authenticity receipts match accepted hash/size. Exact accepted DP0 manifest and **all87 payload hashes** verified; both Python3.11.9 archives, both app-local providers, source-built control editor, engine0.1.1 binary and optional w76dpi package/both payloads verified. No apps/providers rebuilt. Reuse existing M2/M3/DP0/DP1 evidence, recipes/fixtures and source/notices, not arbitrary global providers. M4 installation/dual-boot/signature findings reused, no new OEM/API investigation.

Private local audit outputs: `build/m6/readiness-a/source-media.json`, `boot-wim.xml`, `install-wim.xml`, `boot-inputs.json`, `iso-udf-list.txt`, `boot-catalog.txt`, `asset-inventory.json`, `linux-tools.txt`, `source-after.sha256`. Only small metadata written; **no extracted/new WIM, generated Windows ISO, disk image or captured profile**. Original media/packages/kits/retained VM disks and failed-uninstall child preserved. Actual inventory paths and missing-tool locations are explicitly reported in the readiness matrix; no claim the same files exist on ThinkPad/Windows worker.

## Linux toolchain identity

Unchanged flake.lock/nixpkgs `2786a2a72088ecf32aea5b3ec52099e6a7cff78f`, NixOS/Linux AMD64 host. The pinned default shell resolves:

| Tool / exact resolved path | Observed version / binary SHA256 |
|---|---|
| `/nix/store/bya4ansy58az5133kryqp2cvrxbnz8qy-python3-3.14.10/bin/python3` |3.14.10 / `037ce5c074b5a35070f2b8ab0174d933c8e23b9642ee2804c7ed3d972238d7bc` |
| `/nix/store/k07dnzmmn78daaqyhhmg67vcl98p35kf-p7zip-17.06/bin/7z` |banner17.05 (store package17.06) / `03f526dce4311136ccf2e365410d1b82a7841460f37db838f44bb648dcb8e587` |
| `/nix/store/dsnbk6p6h4nxz0pyvpnich0180064i0j-libisoburn-1.5.8.pl02/bin/xorriso` |1.5.8.pl02 / `9848f87a622918c83cbc15f09dcf3318cd9ae6154a8975adcca2281f27d9a4c2` |
| `/nix/store/9ip8kp9szyl3anx280wwh43z8zjjczh5-qemu-11.1.2/bin/qemu-img` |11.1.2 / `977a192f64a6b0bbb2c24f8b85a30024efd43a125dc936361425507ea2fdd69b` |

No qemu-img operation on any disk in this session; only version/binary identity queried. No wimlib tool available in current PATH/inspected store candidates, not in current flake. Existing Linux toolchain can inspect/copy data, validate plans/manifests and audit media; it is **not a CBS engine**.

## Decisions / genuine missing inputs

1. **Hybrid pipeline:** Linux inspect/lock/plan/UDF extraction/audit; **supported Windows10 AMD64 worker with Windows10-generation DISM and licensed deployment tools/oscdimg** for export/servicing/native ACL seeding/commit/reconstruction. Microsoft host/target matrix supports this family; exact host/build/tools/dependency hashes/use rights/environment receipt missing. Current matrix does not support simply reusing the prior Windows11 REFERENCE host for Win7 target. No DISM/oscdimg/ImageX binaries found in inspected checkout/transfer locations. No auto-download or new builder VM.
2. **Offline-first candidate, not unproven success:** new source copy, export Ultimate4→1, apply seven exact accepted primary CABs/order under supported DISM. Earlier online WUSA/reboots do not prove this works offline; first worker rehearsal/finalization and actual runtime state112 are execution gates. Reject unsupported package/pending/supersedence mismatches, no CBS hacks or guard weakening. If necessary design declared deployment-time supported servicing rather than pretending file edits installed packages.
3. **Initial composition:** original desktop/native OS; exact M2.9; complete untouched DP0 bundle; accepted engine0.1.1; optional DPI package available/inactive. No OEM driver, VxKex, system-provider/kernel substitution, broad profile import or copied UpdateEngine state. A sole output edition avoids unserviced alternative editions being accidentally installed.
4. **Provisioning:** offline machine seed/ACL/common shortcut and explicit current-user standard-token completion. No SetupComplete reboots/SYSTEM LocalAppData or once-only elevated FirstLogonCommands dependency. Reuse exact legacy DP0 installer with a new small supervisor requiring actual target verification/native adoption success (historical catch exit0 cannot certify success); preserve immutable DP0 pin. New users may explicitly enroll; no user/account/profile copied. Script policy honored, explicit reviewed process-only RemoteSigned option only; native UI is nonblocking future improvement.
5. **Shared ownership:** existing W76PKG1/W76STATE1/dependencies/hash pins/rollback intact. Builder envelopes describe initial deployment and separately owned OS/machine artifacts; engine is not privileged CBS/driver/backend installer. No new arbitrary-script hook or production engine modification.
6. **Reconstruction:** fresh complete UDF tree and pinned oscdimg, original boot-image bytes/catalog types, preserve boot.wim. First VM acceptance BIOS/IDE; EFI catalog preservation not T460p/Class3 acceptance. Determinism where feasible; exact output hashes always and explicit equivalent-content/ACL/CBS/boot comparisons when servicing timestamps differ. No derived artifact made in M6.0.

No missing selected OS/app payload found. First-ISO blockers: supported pinned Windows worker/toolchain, offline servicing/finalization proof, implemented completion/seed integration and new clean-install acceptance. **Not blockers for M6.1:** Linux-only build stack, extra editions, GUI/repository, VxKex licensing/forking, speculative APIs, broad physical/driver research. Public distribution/license, independent staging, full regression/Aero/native interruption recovery and physical gates remain explicit claim/approval limits.

## Reproducible read-only commands/method

From this checkout, use actual paths in the readiness matrix; scripts/interpreters run in trusted repo, never from extracted input directories:

```bash
git switch -c m6/image-builder b22bf62ef68ef406401890e4438867bf34312113
# ISO = actual original-source path from readiness matrix
sha256sum "$ISO"
nix develop --offline --no-write-lock-file .#default --command 7z l -slt "$ISO"
nix develop --offline --no-write-lock-file .#default --command xorriso -indev "$ISO" -report_el_torito plain
# File content reads only, not extraction of an install tree:
nix develop --offline --no-write-lock-file .#default --command 7z x -so "$ISO" sources/ei.cfg
sha256sum "$ISO"  # final same digest, no source edits
```

The one-off Python `-I` inspector launches `7z x -so ISO sources/{boot,install}.wim` via argument array. Read208-byte MSWIM header, validate signature; XML resource triple at byte72 is size+flags/offset/original-size, uncompressed bounded XML length<1MiB. Stream all WIM bytes into SHA256 while selecting only XML byte range; require extractor exit0, range length/header image-count agreement and parse IMAGE identity/version/language. Private XML offsets/sizes: boot168641635/3736, install2954387497/8494; header boot index at120 agrees2/0. No full WIM file written, mounted or altered. Original source stat snapshot and final SHA256 establish read-only preservation at this scope; no whole protected-disk hashes.

MSU/evidence identity loop uses existing `updated-baseline-inputs.json` + selected seven-order list and actual `T` root, streams SHA256 and compares known bytes/sizes from accepted receipts. Kit check verifies manifest pin then each87 listed file hashes; engine/package/source/boot files use recorded pins. `asset-inventory.json` records resolved absolute local paths/sizes/hashes. Existing verifier's old `build/m2` paths are absent here; **did not** run its prepare/servicing/parent scripts or modify defaults to conceal this. KB2999226/KB4539601 not selected/rehashed unnecessarily. No Windows image/disk/physical target acquisition or mutation.

Three targeted official documentation reads support decisions: [DISM platform matrix](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/dism-supported-platforms), [SetupComplete](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/add-a-custom-script-to-windows-setup), [FirstLogonCommands](https://learn.microsoft.com/en-us/windows-hardware/customize/desktop/unattend/microsoft-windows-shell-setup-firstlogoncommands). Modern docs are not proof of every Win7-specific switch/context; selected worker and new-image behavior still need validation. No private project/user details transmitted in these requests.

## Verification and exact next task

**PASS** read-only identities/metadata, accepted inputs/payloads/receipts and Linux tool identities. **PASS** draft JSON parsing/semantic consistency (seven-order/catalog/engine pin/index/component/off/default/no backend/worker-null/plan-only), documentation links and Git whitespace. Formal production schema validator **not implemented/tested**; example is a proposal, not execution authorization. No M0–M5 guest experiments, cross-builds, system servicing or hardware research repeated. No generated image/ISO/install-tree/worker execution/VM/native enrollment acceptance: all **NOT RUN**.

**M6.1 exact task:** implement read-only `inspect|plan` CLI + strict lock/profile validation and synthetic tests; emit only fresh metadata lock/readiness/ordered-stage plan against these real inputs. Report missing worker as execution BLOCKED without preventing valid read-only plan. No mount/servicing/ISO build command in that first slice. Then pin worker and validate the single scratch offline-servicing path, integrate small standard-user completion, reconstruct first private UDF ISO and perform one independent clean install/detached-media/app/adoption test. [Dependency-ordered backlog](../docs/image-builder-acceptance.md).

T460p remains first intended physical platform, not sole architecture. Preserve NixOS/layout/shared EFI/recovery approvals from existing M4 design; generic VM acceptance does not authorize target partition, ESP, NVRAM, driver or physical operations. Retained experimental backend child/frozen parents untouched and excluded as inputs. No large new acquisition, source/user profile capture, security bypass, binary redistribution, main merge or Image Builder production implementation. Topic documentation/draft configuration publication authorized; local inspection artifacts stay ignored/private. Next handoff resumes from repository documents, not chat.
