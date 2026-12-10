# M5.0 — Developer Preview 0 candidate preparation

2026-12-10, branch `m5/developer-preview-0` from `c36e30d63fb1c7f708c26f1ed56c2f300cc8724a`. [Readiness matrix](../research/integration/developer-preview-0.md) · [Architecture](../docs/architecture.md) · [Maintainer VM handoff](../docs/developer-preview-0.md) · [M4 closure](2026-12-10-m4-signature-closure.md)

## What changed

Shifted primary objective to useful integrated guest checkpoints. README/ROADMAP/STATUS and architecture separate core installation compatibility, user-managed legacy OEM drivers and long-term modern kernel drivers. Audit covered reachable branch tips, component source histories, reports and helpers; no merge/cherry-pick. Selected exact M2.9 + app-local Python3.11.9/PathCch + source-control editor; excluded unvalidated/global components. DP0 is not production-ready or a released image.

Added scoped host kit assembler, Win7 PS2-style manifest verification/per-user installation, data-preserving deactivation, both-bitness Python smoke and manual desktop/editor checklist. The kit deliberately has no registry/PATH/services/system-file changes. Uninstall renames the active tree, retains user data and does not delete retired copies. Full source archive and applicable build/owned-provider source accompany local kit; public distribution remains legally unreviewed. No bootable/combined Windows ISO was constructed.

## Actual local inputs / output

Retained parity providers at `/home/misty/Windows76-transfer/parity-v1/{x86,x64}/w76path.dll` match accepted pins. Source-control Npp EXE and source tarball from the existing `npp-source-build-worktree/build/m3/npp-source-build/media-final-a/media/{APP,SOURCE}` match accepted pins. No rebuild. Retrieved the two exact official Python.org3.11.9 embed ZIPs into separate new directories, verified recorded SHA256/publisher-table MD5 and ZIP CRC through existing extractor. They were analyzed as data, never run on the host. No Windows proprietary binaries or driver downloads added for M5.

From trusted checkout:

```bash
python3 -I tools/test-developer-preview.py
python3 -I tools/review-t460p-primary-receipts.py /home/misty/Windows76-transfer/guest-receipts.tar.gz
# Exact assembly command and source pins: docs/developer-preview-0.md.
# Run builder into two fresh output directories, then:
diff -qr build/m5/dp0-kit-release-a build/m5/dp0-kit-release-b
(cd build/m5/dp0-kit-release-a && sha256sum --check SHA256SUMS)
sha256sum build/m5/dp0-kit-release-{a,b}/SHA256SUMS
```

Both release kit trees are byte-identical: **87 manifest payload entries, 88 total files**, approximately65MiB on disk. Output directory:

`/home/misty/windows76/build/m4/presentation-isolation-worktree/build/m5/dp0-kit-release-a`

`SHA256SUMS` hash: **`e17483a9de904cf4f1b37f58c9584f890c1487b34054acbe42b597109ec75256`**. Same for release-b. Record this pin independently of transfer. Kit manifest does not cover itself, so the separate pin is required.

Existing host PowerShell7.4.13 was used for parser, synthetic lifecycle and actual-kit **verify only**, not Windows app execution. Reproduction with invocation-local existing store libraries (no host profile/config change):

```bash
export LD_LIBRARY_PATH=/nix/store/4xqn7w1bzyqq6sbdwsa2kq6718vj9f6g-gcc-16.2.0-lib/lib:/nix/store/38bdxwxqyqi6csjwch7gf1qxl72rf9lg-icu4c-78.3/lib:/nix/store/riyapa7ii5bv910nr7gcdb5qz37371zw-openssl-3.5.9/lib
export DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1
pwsh="$PWD/build/m4/signature-test-tools/powershell/pwsh"
python3 -I tools/test-developer-preview-lifecycle.py "$pwsh"
LOCALAPPDATA=/tmp/w76-dp0-verify-only "$pwsh" -NoProfile -NonInteractive \
  -File build/m5/dp0-kit-release-a/developer-preview.ps1 -Action verify \
  -ExpectedManifest e17483a9de904cf4f1b37f58c9584f890c1487b34054acbe42b597109ec75256
```

`LOCALAPPDATA` simulation is used for host verification only; verify creates no profile/installation directory. Lifecycle test uses disposable synthetic temporary profile, never real user installation. No execution inside downloaded/extracted input directories.

## Results / preserved negative findings

| Check | Status |
|---|---|
| Python host assembler synthetic suite | PASS5/5: deterministic manifest, symlink rejection, bad input before output, existing-output refusal, synthetic assembly |
| Host PowerShell lifecycle | PASS: wrong pin, verify, install, no-overwrite, retirement with user-file retention, reinstall, tamper rejection; synthetic `notepad++.exe` filename regression included |
| Actual kit repeat / hashes / host verifier | PASS: two equal trees,87/87 entries, `KIT VERIFY PASS` |
| Script syntax | PASS Python AST and PowerShell7 parser; not proof of PS2 runtime |
| Primary signature review | PASS bounded counts/semantics/provenance; original aggregate remains FAIL_OR_BLOCKED20/24, not overwritten |
| Actual Win7 PS2 installer/deactivation | NOT RUN |
| Actual DP0 Python/editor/shell/Aero guest | NOT RUN |
| M2.10-B independent STAGING and full PE review | Pending, NOT RUN here |
| Snapshot rollback / independent DP0 repeat | NOT RUN |
| Physical/firmware/disk operations / combined OS ISO | NOT RUN |

Initial host parser could not load GCC/SSL dependencies; first GCC candidate was wrong ELF class. Correct existing host libraries resolved this without installation/config changes. First actual-kit verify (older `dp0-kit-final-a/b`) rejected `notepad++.exe` because the manifest grammar omitted `+`. Fixed source grammar and added name regression; fresh release-a/b regenerated and verified. Earlier `dp0-kit-a` and `dp0-kit-final-*` artifacts remain local and are **superseded, not the handoff kit**. First verify without simulated LOCALAPPDATA also failed on absent host Windows variable; host tests now supply that input. No failing intermediate result is represented as a Windows pass.

## Acceptance / next concrete experiment

Use a fresh disposable offline child of accepted M2.9 with protected parent/base, read-only verified kit transfer and native standard-user PS2; commands in handoff. Capture verify/install, both Python exits and app-local module paths, stock shell/apps and GUI UTF-8/Find/save/reopen, retirement/data preservation/reinstall, shutdown and backing-chain/image checks. A standard-VGA QEMU run is useful for app/lifecycle validation but not Aero; graphics lineage/provenance must be reviewed separately for that gate. No new VirtualBox repair or OEM driver collection.

The exact first guest needs no new missing-API research, system DLL replacement or global injector. Smallest unresolved integration gate is the new installer/smoke on actual Win7 and independent repeat, plus retained M2.10-B staging. Legal redistribution and physical recovery remain separate gates. Maintainer operates VM; agent has not launched one. No baseline modified, no host configuration/trust-store changes, no experimental main merge. Generated kits/proprietary inputs/raw receipts remain ignored/local. Publish source checkpoint and stop for guest evidence.
