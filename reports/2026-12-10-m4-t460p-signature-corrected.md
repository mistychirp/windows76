# M4.2-B.2 — corrected T460p signature verification

Started at `ba1e5a7b46efd0f939443961501215f95ce51ace` on `m4/hardware-inventory`. The [REFERENCE CLI diagnostic](2026-12-10-m4-t460p-signature-cli.md) passed 5/5 checks on one xHCI catalog and its two members, with zero warnings and errors. The combined flags in the [first run](2026-12-10-m4-t460p-signature-reference.md) caused parser failures before catalog or member trust evaluation. That run's FAIL 4/24, its runner, manifest and payload remain intact. The original private receipt archive was verified against its published hash and copied byte-for-byte to ignored `build/m4/driver-signature-reference-b1/`.

## Corrected groups

| Group | Operations | Arguments after SignTool |
| --- | ---: | --- |
| Primary wrapper | 4 | `verify /pa /v FILE` |
| Primary catalog | 6 | `verify /kp /v CAT` |
| Primary INF/SYS membership | 6 + 8 | `verify /kp /v /c CAT FILE` |
| Explicit Windows 7 target-version membership | 6 + 8 | `verify /v /o 2:6.1.7601 /c CAT FILE` |

The runner writes separate `primary/` and `target-win7/` receipts and summaries. Membership IDs 11–24 refer to the same files and catalogs in both groups. Each group PASS requires every exit to be zero. The top-level summary reports both group results. Outer exit 0 means both passed, 1 means either group had a failure or blocked operation, and 2 means preflight or a runner error. A separate `verify /?` receipt captures the pinned tool's CLI help outside the 38 required operations. Every process receipt preserves the command line, complete stdout and stderr streams, and the numeric exit or a launch error.

The explicit target group evaluates the membership using the Windows 11 REFERENCE trust engine with an NT 6.1.7601 target selector. Native offline Windows 7 kernel-policy verification is a separate future session on a disposable child. A successful result here leaves the Win7 loader, native trust, dependency closure and installation gates open.

## Stage and verify on the host

```bash
media=build/m4/driver-signature-verification-b2
python3 -B tools/prepare-t460p-signature-payload.py --corrected \
  build/m4/driver-admission "$media"
(cd "$media" && sha256sum --check SHA256SUMS)
python3 -B tools/test-t460p-signature-payload.py "$media"
```

Staging requires a fresh output directory and copies only the 24 previously pinned driver and wrapper files. The 24 payload hashes match B.1 exactly, including both expanded NVIDIA and both AHCI kernel files. The corrected payload adds one target plan, with no additional driver bytes. The earlier stager mode still reproduces the B.1 format.

| Artifact | SHA-256 |
| --- | --- |
| `SHA256SUMS` | `17233c60c348728e0751c6e6e0277bfacf1aef31753d551b64d9be3366527c1d` |
| `operations.tsv` | `801a766d2c7d312d17869aaf46aeeab813ee4612bdd31be90a966c110c08e06a` |
| `target-win7.tsv` | `e67c4d0c10d42c1c3320be38b040377847c3bb3f1ec89713e7efd957779b6d10` |
| `verify-t460p-signatures-b2.ps1` | `56e7c91f7c07ac818906ce91763a5536745167560560600545b9f4ef0551ad75` |
| M2.9 SignTool 10.0.26100.9457 AMD64 | `0d0189af3356554a462c2a60d0d59f6006b68d743f5c0cc93c530b083706f075` |

Host PASS on NixOS with the retained [portable PowerShell 7.4.13 setup](2026-12-10-m4-t460p-signature-verification.md#host-preparation-and-checks). Verified 27/27 entries on both independent staging runs with identical manifest hashes. Checked all 38 generated argument lists against the plans, including paths with spaces and exact catalog and member order. Synthetic checks passed 7/7, including exits 0, 1, 2 and 37, separate stdout/stderr, a missing executable, independent group PASS/FAIL, and the outer both-PASS result. A repeated output path was rejected. An incorrect manifest pin and modified `iaStorF.sys` both blocked before child execution. Previous B.1 payload still verifies 26/26, and its receipt archive still matches the published hash.

## Maintainer commands on offline Windows 11 REFERENCE

Expose the corrected directory alone as a read-only share named `W76DriverSigB2`. Run from x64 Windows PowerShell using the same installed M2.9 tool. Use a fresh `C:\W76\sig-b2` path. Copy the script locally because the original run found that execution policy blocked scripts launched directly from the UNC share. The following `RemoteSigned` setting applies only to the two child PowerShell processes.

```powershell
$media = '\\VBOXSVR\W76DriverSigB2'
$work = (New-Item -ItemType Directory -Path 'C:\W76\sig-b2' -ErrorAction Stop).FullName
$runner = Join-Path $work 'verify-t460p-signatures-b2.ps1'
Copy-Item -LiteralPath (Join-Path $media 'verify-t460p-signatures-b2.ps1') -Destination $runner
$runnerHash = '56e7c91f7c07ac818906ce91763a5536745167560560600545b9f4ef0551ad75'
$manifestHash = '17233c60c348728e0751c6e6e0277bfacf1aef31753d551b64d9be3366527c1d'
if ((Get-FileHash -LiteralPath $runner).Hash -ne $runnerHash) { throw 'Runner hash mismatch' }

powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File $runner -SelfTest -Output (Join-Path $work 'selftest')
if ($LASTEXITCODE -ne 0) { throw "Synthetic check exit $LASTEXITCODE" }

$tool = Join-Path ${env:ProgramFiles(x86)} 'Windows Kits\10\bin\10.0.26100.0\x64\signtool.exe'
$note = Read-Host 'Enter actual REFERENCE snapshot, network state, and SDK layout'
$out = Join-Path $work 'verification'
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File $runner -Payload $media `
  -ManifestSha256 $manifestHash -SignTool $tool -EnvironmentNote $note -Output $out
"verification_runner_exit=$LASTEXITCODE"
Get-Content -LiteralPath (Join-Path $out 'summary.txt')
```

Return both complete receipt directories privately and the outer exit. Keep the 24 and 14 outcome tables separate. Detach the share after collecting the receipts. Corrected Windows execution and native Windows 7 trust checks are **NOT RUN**. No guest launch, driver or catalog installation, trust-store changes, disk or firmware work, installation-media construction or full-image hashing occurred during preparation.
