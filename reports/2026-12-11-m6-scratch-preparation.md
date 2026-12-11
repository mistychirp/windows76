# M6.2-B real-input scratch-servicing preparation

**Historical preparation-a checkpoint:** [actual run-001 failure and corrected media-b](2026-12-11-m6-runner-correction.md) now supersede readiness/NOT RUN observations below. Original media/evidence remain preserved.

2026-12-11, topic `m6/image-builder`, starting `744e893`.
Conditional preparation became authorized after [recovery-d technical acceptance
and explicit bounded-use disposition](2026-12-11-m6-worker-final-acceptance.md).
**Guest servicing, firstboot finalization and runtime acceptance NOT RUN.**
No accepted lab VM/host configuration changed, no automatic guest execution,
application integration, installation ISO reconstruction or main merge.

## Scope and owned artifacts

- `tools/prepare-image-worker-scratch.py`: host-only retained-input verification,
  private source-WIM extraction, exact seven MSUs and authenticity receipt staging,
  fixed request generation, nonbootable data-disc creation and complete readback.
- `tools/run-image-worker.ps1`: separately reviewed maintainer-invoked fixed native
  Windows servicing runner; no M6.1 execution command or arbitrary JSON executor.
- `tools/image-worker-transfer.py unpack-servicing`: reuses bounded ZIP extraction
  safeguards with separate servicing-log bounds; original collector limits kept.
- [Exact run/export/shutdown commands](../docs/image-worker-scratch-run.md).
- [Durable gate distinctions](../research/installation/image-worker-final-acceptance.md).

Source ISO and all seven MSUs plus retained authenticity evidence were independently
read and checked against exact accepted byte counts/SHA256 on this host: **PASS**.
Private receipt `build/m6/worker-normal-shutdown-d/real-inputs-reviewed.json`.
Retained authenticity receipts remain prior guest observations, not Linux
Authenticode verification. No new acquisition or publisher-trust claim.

Accepted lock `a3714b60291615cc5db3cb9ec15af9115db6e581d69cc415b121f2b42274e16f`;
actual collector environment
`5af01345503dd149bbc5e91eeb65178b495b7279461bb9c50ecf1ae909da472a`.
Fresh pinned request `build/m6/scratch-request-a` and unchanged NOT RUN template
were actually prepared and independently metadata-validated at
`build/m6/scratch-template-validation-a`: **PASS**, not execution.

| Canonical metadata | SHA256 |
|---|---|
| request.json |`de1f6e7388d2e5db1aa0e0accdebc1f602a4472ddf6716eb87480749fded79ef`|
| operations.json |`81cc45eca1c559742bed954287c5c88433f86845b3d3f04f7951bd60ed7a5080`|
| response-template.json |`dc1ac0b20c53a5ed00a943b7a5de2555272c2fb18df96dc8894a7fd54ee8ecb7`|

## Actual completed preparation: PASS at host/static scope

Private `build/m6/scratch-preparation-a/preparation.json` records successful
original ISO before/after identity, pinned tools, full data-disc readback and
execution_authorized=false. All18 files (17 payload/metadata/script files plus
manifest) were streamed out of the completed disc and compared by bytes/SHA256.
The staged original install.wim exactly matches2954401643 bytes and
`6439b89b59bf07dda1c3a345fc76a97f207fabf698a5946271eb676de053d62f`.
Seven original MSU and authenticity receipt pins agree with the accepted lock.

| Actual artifact | Bytes | SHA256 |
|---|---:|---|
| scratch-inputs.iso |3893358592|`7eebeb52d10ae81a9d8959b4ee3f3d0cce902ba6be3c68f1ef2e1c5eb5e7236c`|
| media/input-manifest.json |2149|`0e6dba9e03ae4b4e4fa09925d49913894e5165f2ce70b378bee5ed8649677e37`|
| tools/run-image-worker.ps1 |62529|`48740aba7f27f851a6a8b23dd01a93142970b7316725df1796c7b829ff19347f`|
| tools/test-image-worker-runner.py |18474 (source only)|`1ccbab055b69c882ccb786793ce943ae37e055751781d45830887926fd2ede66`|

No intermediate preparation failure occurred. The disc is a fresh nonbootable
ISO9660/Rock Ridge/Joliet data transport, not a Windows installation ISO. Original
ISO3320903680 bytes/hash remains unchanged. Raw extraction stderr and xorriso
stdout/stderr retained privately beside the disc; final host invocation output
at `build/m6/worker-normal-shutdown-d/media-preparation-a.txt`.

**Preparation complete; native execution still NOT RUN.** Exact guest parse,
runner/manifest pin checks and explicit invocation are in the linked handoff.
The host created no guest snapshot, boot, mount, export, servicing or finalization
result. No candidate WIM or real servicing response is claimed.

## Runner acceptance boundary

Fixed reviewed native DISM absolute path/environment pins; elevated native AMD64
Windows10 PowerShell5.1; current signatures/dependency hashes, NTFS fresh owned
workspace/private ACL/capacity/no mounted images; independent immutable optical
inputs and exact manifest; source4→new sole1 LZX; exact seven MSU/CAB selections;
before/add/after/primary/delta evidence; commit/reopen only after accepted states.
Exit3010/pending/unexpected primary state stops mutation and preserves owned
mount/state. Required primary Superseded is not Installed or state112 acceptance.
No pending-state commit, boot/finalization, broad cleanup, registry/pending hacks,
security bypass or unrelated-image operation. Full OS/ADK remediation remains
NOT ESTABLISHED despite the maintainer's explicit limited risk acceptance.

Native expand.exe was absent from prior collector pins. Its fixed native path,
current valid Microsoft signature and recorded/rechecked hash/version are a
separate current observation, not invented historical pinning. Native execution
must validate actual behavior; static checks alone cannot establish it.

Failure recovery is separately reviewed exact-owned-mount discard only; never
automatic deletion or global cleanup. Preserve candidate/source/CABs/mount in
guest, ZIP only evidence after all servicing processes stop, remove/verify export
channel, normal guest shutdown/raw host log/profile. No VM disk full audit was
needed/performed during host-only preparation; no snapshot created by agent.

## Verification actually run

| Scope | Result |
|---|---|
| Real original ISO/seven MSUs/authenticity evidence | PASS exact accepted hashes/bytes |
| Private original install.wim extraction | PASS exact2954401643 bytes/SHA256 |
| Actual completed data-disc full readback | PASS all18 files; manifest bound to actual runner/source/inputs |
| Actual disc boot audit | PASS nonbootable: xorriso reports No El Torito information was loaded |
| Actual media request/NOT RUN template | PASS independent existing response validator; no results fabricated |
| Existing worker suite |25PASS |
| Collector source-contract suite |20PASS,1 optional parser SKIPPED |
| M6.1 suite |19PASS |
| New runner source-contract/synthetic-receipt suite |28PASS,1 optional parser SKIPPED |
| New preparation/export safety suite |9PASS |
| Total |**101PASS/2SKIPPED** |
| Native Windows PowerShell parser / C# helper compilation |**NOT RUN**; no local PowerShell available |
| Native Win10 scratch servicing / Windows7 runtime / hardware |**NOT RUN** |

Runner tests are source-contract and synthetic response-validator tests, **not**
Windows execution, a DISM simulation or proof that native switches work. Review
caught/fixed empty dependency member access under StrictMode and unsupported
primary states leaking into the response enum; raw states remain preserved,
unsupported states map to Unknown and stop. Current signatures/hash observations
remain distinct from security support. No pending result or nonzero exit accepted
as successful baseline. Source WIM/XML checks include exact source SPBUILD17514.

Commands actually run from the topic checkout (raw final test logs under
`build/m6/scratch-verification-a/`):

```bash
nix develop --offline --no-write-lock-file .#default --command python3 -I tools/test-image-worker.py
nix develop --offline --no-write-lock-file .#default --command python3 -I tools/test-image-worker-collector.py
nix develop --offline --no-write-lock-file .#default --command python3 -I tools/test-image-builder.py
nix develop --offline --no-write-lock-file .#default --command python3 -I tools/test-image-worker-runner.py
nix develop --offline --no-write-lock-file .#default --command python3 -I tools/test-image-worker-scratch-preparation.py
nix develop --offline --no-write-lock-file .#default --command python3 -I tools/prepare-image-worker-scratch.py --input-lock build/m6/m61-inspect-e/input-lock.json --path-map build/m6/m61-inputs/paths.json --environment build/m6/worker-recovery-review-c/identity-c/environment.json --output build/m6/scratch-preparation-a
nix develop --offline --no-write-lock-file .#default --command xorriso -indev build/m6/scratch-preparation-a/scratch-inputs.iso -report_el_torito plain
nix develop --offline --no-write-lock-file .#default --command python3 -I tools/image-worker-request.py validate-response --input-lock build/m6/m61-inspect-e/input-lock.json --request build/m6/scratch-preparation-a/media/request.json --response build/m6/scratch-preparation-a/media/response-template.json --evidence build/m6/scratch-preparation-a/media --worker-environment-sha256 5af01345503dd149bbc5e91eeb65178b495b7279461bb9c50ecf1ae909da472a --output build/m6/scratch-verification-a/template-validation
```

Xorriso boot-audit stdout/stderr are retained privately beside the completed disc.
Focused local Markdown link and whitespace checks PASS. No source/private media
or guest disks were deleted or modified. Rebuilds must use new output directories;
disc timestamps/manifest identity are not a promise of byte-reproducible ISOs.

## Reproducible commands and next step

See the linked run handoff for exact fresh-output commands and checks. Raw
profiles/logs/authenticity data, source bytes, MSUs, transfer disc and generated
outputs stay ignored/private. The source ISO is never overwritten. Original
a/b/c failures remain preserved.

Next: maintainer reviews the hash-pinned handoff, runs native parse-only check,
then deliberately invokes the scratch runner only under the accepted bounded-use
conditions. No automatic guest run has occurred and execution remains a separate
maintainer action.
A negative pending/supersedence result is useful evidence and must be retained,
not normalized into success or followed by automatic retry/finalization.
