# M5.3-A — practical browser media and external backend preparation

2026-12-11, branch `m5/developer-preview-1`, starting checkpoint `62731a8c797e9784e27a45cd12bba10bc4a4e011`. [Independent DP1 scoped PASS](2026-12-11-m5-dp1-runtime.md) · [Standard-user browser handoff](../docs/m53-browser-handoff.md) · [Proposed backend servicing/recovery](../docs/m53-backend-evaluation.md).

## Strategic scope

VxKex remains a primary external compatibility-backend candidate. Technical evaluation/source inspection and independently authored integration design proceed independently of unresolved redistribution decisions; no new broad licensing survey. Exact source remains `i486/VxKex` `c8cc15d1ca1c4bbe64b67395a56f383ddda59b5d`. NEXT/Extended/FULL-Kernel remain comparisons only, no merged fork. Technical evaluation, source modification/maintenance, public source publication, binary redistribution and bundling require distinct evidence/decisions. No upstream source/payload committed. No production Update Engine change, speculative API or privileged installer hook.

## DP1 evidence closure

Maintainer supplied actual archive path during this session. **PASS** independent hash/size/51-entry review and native operation/state/trace/Python assertions. Prior access blocker closed. See linked closure report for exact pins, counts, chain, negative controls and evidence limitations. No completed guest experiment repeated. Raw archive private/unmodified; private review JSON `build/m5/m53-a-reference/runtime-review.json` records all51 entry hashes and assertions.

## Browser ISO — PASS preparation, runtime NOT RUN

Reused retained Firefox128.0 ESR AMD64 en-US publisher installer, pinned SHA256 `5bf1a62e5626984a9042e1204bac2e57ac4f0c2fe494a41b4364cb7afecbb62e`, build20240703235920/source4cff37e891cdf778f142fd8005c71b1dd88898b2. Rechecked pinned firefox.exe `43053ab5e6c21320412364cf88e67534bd3460b394f9f038e1d95f52e84a9b8b`, xul.dll `3720d5223b63a2f9763dc37e53eb6b7a35a21b825d0bcaf07311f69b8fa5f3cb` and owned workload `371c03df8cfbe5bebfc1748c47273f49053b6795fe67361907898f0a12c60979`. No new browser acquisition/rebuild or extraction executed as a program. Existing publisher-checksum authentication scope retained from M3; no new Authenticode or Firefox source-rebuild claim.

`tools/make-m53-browser-iso.sh` checks pinned inputs, validates72 archived relative paths before fresh extraction, rejects links/special entries, stages full core directory under M53/firefox plus workload, standard-user CMD wrapper and handoff README. It hashes all64 staged files, normalizes timestamps, builds twice, compares bytes, extracts ISO readback with xorriso and compares all files/hashes. Both generated ISOs are read-only mode0444. No backend/installer/activation payload on browser media. Bundled maintenance-service installer is inert browser package content, not executed/installed by wrapper.

| Private artifact | SHA256 |
|---|---|
| `build/m5/m53-browser-a/browser.iso` | `518022668cb4881b848ac72fe5cdecf2505060f5dfc870245d5a893d82c5e2a4` |
| `build/m5/m53-browser-a/repeat.iso` | same |
| `build/m5/m53-browser-a/media/SHA256SUMS` | `6368c9722e89f38bf2abfd5dd844538e1e80b4cd7239b1f49bed46abd0245bf6` |

ISO absolute path: `/home/misty/windows76/build/m4/presentation-isolation-worktree/build/m5/m53-browser-a/browser.iso`,252727296 bytes. Exact guest layout `D:\M53\firefox\` and `D:\M53\m53-browser-workload.html` when mounted as D:. Wrapper `D:\M53\run-unlayered.cmd` creates only fresh `%LOCALAPPDATA%\Windows76\M53\fx128-dp1-01` and `C:\W76-M53-DP1-01`, records hashes/OS/invocation/output/immediate exit, refuses existing dirs/inherited __COMPAT_LAYER; no success inference from exit0. Standard user only, stop on permissions failure without elevation. Native CMD/browser behavior NOT RUN. Browser sandbox and normal security unchanged, guest offline.

Reproduction from topic checkout (fresh output required):

```bash
nix develop --offline --no-write-lock-file .#default --command bash tools/make-m53-browser-iso.sh '/home/misty/windows76/build/m3/dpi-app-inventory-worktree/build/m3/dpi-app-inventory/mozilla/128.0esr-Firefox%20Setup%20128.0esr.exe' build/m5/m53-browser-a
node tools/test-m53-browser-workload.cjs
bash -n tools/make-m53-browser-iso.sh
```

Pinned default shell: xorriso1.5.8.pl02/p7zip17.05; SOURCE_DATE_EPOCH1767225600/UTC. **PASS** owned workload host DOM-stand-in checks and shell syntax, **PASS** repeat/readback/all64 files; no actual browser rendering/Find/save/native launch inferred.

## Reference release artifact — reviewed, not executed

Downloaded metadata via HTTPS GitHub API (no user/project data sent), release `Version1.2.3.2383`, published2026-12-06. Its body distinguishes author-provided recommended installer from CI installers. Chose **CI Release** for source/run association rather than assuming author/CI assets are interchangeable.

- URL: `https://github.com/i486/VxKex/releases/download/Version1.2.3.2383/KexSetup-Release-CI-1.2.3.2383.exe`
- Local: `build/m5/m53-a-reference/KexSetup-Release-CI-1.2.3.2383.exe`
- Size13144711, SHA256 **`500b26634c9fbfb022511b275d5fcbc5c462ac50bfd19e94ae733fceeace3faf`**, equals GitHub release asset digest.
- Linked CI run47533511781 is completed/success, head_sha **c8cc15d1ca1c4bbe64b67395a56f383ddda59b5d**. This is a source/run association, **not reproducible source-to-binary identity** or an independently attested artifact chain. No independent build.
- Available authentication: HTTPS/API origin and asset digest. Static PE certificate-table size0 for outer SFX, inner setup, both KexDll architectures and native KexCfg. Authenticode trust verification NOT RUN; no detached signature/attestation independently verified. Hash is integrity/identity, not trust/safety/rights.
- Static archive inventory:75 safe paths,65 regular files; no extracted payload executed. Includes Core32/Core64/Kex32/Kex64 and data/font/certificates. All hashes/architectures recorded privately in payload-inventory.json; source relationship for bundled/prebuilt binaries remains unresolved, as documented earlier. Exact applicable evaluation/use terms require maintainer acceptance separately from redistribution; no claim that download grants rights to ship it.

Key payload pins (not evidence of install):

| File | SHA256 |
|---|---|
| Core64/KexDll.dll | `57c11bfcfa3649a7f174d4765eb39394a3c4da3ea8641f5e0416b0cd11137364` |
| Core32/KexDll.dll | `2ec9b3b234468a3b8dd247b4f4eb7d3017b9cfd85ead29538bb9655e2432726b` |
| KexSetup.exe | `e79673e0669aed5a084c57b8bcc688ba697725da2804e3bf06ab3269766d2914` |
| Core64/KexCfg.exe | `10b5c70b41c3f79cabe8932f5207d8d91956ef8fd32c4c664caf23e76f8ceefd` |

Read-only acquisition/listing reproduction (use fresh private metadata/artifact dirs):

```bash
curl -fLsS https://api.github.com/repos/i486/VxKex/releases/tags/Version1.2.3.2383 -o NEW-PRIVATE-DIR/release.json
curl -fLsS https://api.github.com/repos/i486/VxKex/actions/runs/47533511781 -o NEW-PRIVATE-DIR/run.json
curl -fLsS https://github.com/i486/VxKex/releases/download/Version1.2.3.2383/KexSetup-Release-CI-1.2.3.2383.exe -o NEW-PRIVATE-DIR/KexSetup-Release-CI-1.2.3.2383.exe
sha256sum NEW-PRIVATE-DIR/KexSetup-Release-CI-1.2.3.2383.exe
nix develop --offline --no-write-lock-file .#default --command 7z l -slt NEW-PRIVATE-DIR/KexSetup-Release-CI-1.2.3.2383.exe
```

Metadata/archive inventories/private extraction remain under `build/m5/m53-a-reference`. For PE certificate presence, Python `-I` imports the existing pinned pefile wheel explicitly from `/nix/store/7hzc7dfb11pmvyp583j6w6hdq5saypz5-pefile-2024.8.26-py3-none-any.whl` then reads DATA_DIRECTORY[4]. Initial attempt under `-I` lacked pefile (shell PYTHONPATH deliberately ignored); explicit trusted-wheel path resolved it. No package install/host config change. GitHub CLI unavailable; curl metadata used instead.

## Protected child and servicing scope — concrete blockers

**Actual child preparation BLOCKED:** current accepted DP1 parent path/format/protection/host lifecycle receipts absent. Local VM link points at `/run/media/misty/ADATA EXT4/Windows76/lab/local`, containing old M0/M1 images only. No image contents opened, QEMU launched, chain repaired, accepted image hashed/copied or overlay created. Do not substitute an older parent. [Host preparation proposal](../docs/m53-backend-evaluation.md) requires powered-off exact DP1 identity, locked chain, protection/space/format verification and fresh child before an approved maintainer-only boot.

**Narrow stock-installer servicing BLOCKED:** source perform.c enables MSI compatibility, Explorer integration and, on a fresh install, can live-patch running Explorer after commit. Also writes system-directory KexDll, machine/per-image config, shell registrations and a SYSTEM configuration task. Setup's documented parameters lack install-time exclusions. Supported configuration UI has later disable controls, but those do not prevent initial unrelated changes. No unsupported workaround, preseed, manual injection, patching or global activation proposed/executed. This is a concrete scope blocker, not a general licensing veto. Supported selective deployment or explicitly reviewed alternative scope is required before servicing approval; merely installing then disabling violates current exclusion.

Exact proposed files/registry/task/shell scope, before/after preservation, target policy, deactivation/uninstall and whole-child recovery criteria are in the linked approval proposal. No execution authorization is implied. Existing engine/Python/editor/w76dpi remain untouched. Browser sandbox/security remain enabled in every arm. Stock/current-DP1/layered-child/deactivated/regression arms planned; layered arm remains BLOCKED, all new guest arms NOT RUN.

## Handoff and remaining gates

Shortest practical next experiment: maintainer attaches read-only browser ISO via existing approved offline DP1 harness, independently verifies ISO/input pins, runs `D:\M53\run-unlayered.cmd`, records actual startup/error or full page workload and normal closure, then cold-extracts fresh text receipts after normal shutdown. Do not change the app to make this control pass. No need to wait for another licensing investigation or speculative API work. Actual stock failure, current-DP1 behavior and useful VxKex improvement remain unproven until respective arms execute.

Pending inputs/approvals: exact protected current-DP1 parent/lifecycle evidence; supported narrow install excluding unrelated activation; exact external-artifact/use acceptance; separate explicit machine-servicing approval. Future source modification/publication/redistribution/bundling rights are separate, not assumed. No public fork/W76Kex creation. No production engine changes, physical/main merge/security weakening or agent guest run. Full-image hashing and disk structural checks NOT RUN because no current parent/image was accessed. DP1 native interruption recovery, staging, snapshot rollback, editor bytes, Aero, host provenance and physical gates remain open. Topic source/docs publication authorized; generated ISO/artifact/raw receipts stay private/ignored.
