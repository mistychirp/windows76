# M4.2-B.1 — T460p signature verification preparation

Started from `80ea65b61e8254ea08ba393f11bdf51ac03b8cff` on `m4/hardware-inventory`. Driver bytes came from the retained M4.2-B directory. The 16 wrapper, catalog and INF file pins agree with the reviewed report. Eight whole-file SYS SHA-256 values were recorded from the retained bytes, separately from the prior Authenticode member digest evidence. No driver package was downloaded or re-extracted.

## Host preparation and checks

Run from the topic checkout with Python 3.11 or later. The second argument must be a fresh directory under an existing parent.

```bash
python3 -B tools/prepare-t460p-signature-payload.py \
  build/m4/driver-admission build/m4/driver-signature-verification
(cd build/m4/driver-signature-verification && sha256sum --check SHA256SUMS)
```

The staged folder is approximately 953 MiB. It contains 24 retained files, the plan, the runner and the manifest. The member set includes expanded NVIDIA `nvlddmkm.sys` and `nvpciflt.sys`, plus AHCI `iaStorA.sys` and `iaStorF.sys`. Bind only this folder as the read-only REFERENCE share `W76DriverSig`, for example with VirtualBox shared folders. Tool binaries, retained extraction trees and test logs are outside it.

| Artifact | SHA-256 |
| --- | --- |
| `SHA256SUMS` | `89f993dd86c39d87e5dee95e81882835b36075c2488e6489478dae12fdb0bfd3` |
| `operations.tsv` | `801a766d2c7d312d17869aaf46aeeab813ee4612bdd31be90a966c110c08e06a` |
| `verify-t460p-signatures.ps1` | `25b470c93830b575f6125e50973f4c16428dc3521b2165ba5716df7defef7520` |

- PASS, 26/26 staged hashes verified with GNU sha256sum and PowerShell `-CheckPayload`. Independent staging produced byte-identical plan and manifest and the same 26 entry hashes.
- PASS, Linux PowerShell 7.4.13 synthetic self-test checked 0, 1, 2 and 37, distinct stdout and stderr markers, a missing executable, and a deliberately failing mixed aggregate. The synthetic harness itself passed 6/6 assertions. The Windows CMD arm remains NOT RUN.
- PASS, wrong manifest digest and a modified copy of `payload/rst-ahci/iaStorF.sys` each yielded BLOCKED, process exit 2, and no SignTool invocation. Reusing the existing output path returned nonzero and preserved its prior summary.
- The initial portable PowerShell hash check aborted because NixOS OpenSSL was outside its loader path. The successful repeat used the existing Nix OpenSSL library via a process-local setting.

Host test commands with portable `pwsh` available, using distinct writable output paths:

```bash
media="$PWD/build/m4/driver-signature-verification"
manifest=$(sha256sum "$media/SHA256SUMS" | cut -d' ' -f1)
pwsh -NoLogo -NoProfile -File tools/verify-t460p-signatures.ps1 \
  -SelfTest -Output build/m4/synthetic-output
pwsh -NoLogo -NoProfile -File tools/verify-t460p-signatures.ps1 \
  -CheckPayload -Payload "$media" -ManifestSha256 "$manifest" \
  -Output build/m4/transfer-check
```

Host PowerShell archive SHA-256 `59e5df675dacbfe45374c32c1bf2480168a33243423c9b19252d0476fd1b748c`, verified against the publisher's `hashes.sha256`. On this NixOS host the private copy of `pwsh` used the existing glibc interpreter, and the invocation library path included the store GCC runtime and OpenSSL 3.5.9. Tool-only downloads and receipts are private under `build/m4/signature-test-tools/`. [PowerShell v7.4.13 release](https://github.com/PowerShell/PowerShell/releases/tag/v7.4.13)

## Maintainer commands on Windows 11 REFERENCE

Use the existing x64 Windows PowerShell and the M2.9 SDK tool. Use an offline REFERENCE session and put the actual snapshot and network state in the environment note. The examples below use the prepared shared folder and two fresh subdirectories on the guest's writable drive. Keep REFERENCE diagnostics private, including certificate thumbprints. Use the existing lab PowerShell policy.

```powershell
$media = '\\VBOXSVR\W76DriverSig'
$runner = Join-Path $media 'verify-t460p-signatures.ps1'
$runnerHash = '25b470c93830b575f6125e50973f4c16428dc3521b2165ba5716df7defef7520'
$manifestHash = '89f993dd86c39d87e5dee95e81882835b36075c2488e6489478dae12fdb0bfd3'
if ((Get-FileHash -LiteralPath $runner -Algorithm SHA256).Hash -ne $runnerHash) {
    throw 'Runner hash mismatch'
}
if ((Get-FileHash -LiteralPath (Join-Path $media 'SHA256SUMS') -Algorithm SHA256).Hash -ne $manifestHash) {
    throw 'Manifest hash mismatch'
}
$null = New-Item -ItemType Directory -Force 'C:\W76'
powershell.exe -NoProfile -File $runner -SelfTest -Output 'C:\W76\sig-selftest-01'
$selftestExit = $LASTEXITCODE
if ($selftestExit -ne 0) { throw "Synthetic check exit $selftestExit" }

$tool = Join-Path ${env:ProgramFiles(x86)} 'Windows Kits\10\bin\10.0.26100.0\x64\signtool.exe'
$note = Read-Host 'Enter actual REFERENCE snapshot, network state, and SDK layout'
$out = 'C:\W76\sig-reference-01'
powershell.exe -NoProfile -File $runner -Payload $media -ManifestSha256 $manifestHash `
  -SignTool $tool -EnvironmentNote $note -Output $out
$verificationExit = $LASTEXITCODE
"verification_runner_exit=$verificationExit"
Get-Content -LiteralPath (Join-Path $out 'summary.txt')
```

Return both entire receipt directories, including synthetic and signature stdout/stderr, and the outer numeric exit. The verification exit is 0 for 24 zero SignTool exits, 1 for any failed or blocked operation, and 2 for a preflight or runner error reported in `run-error.txt`. A pre-existing output directory is rejected before creating any receipts. Inspect the 24 rows in `results.tsv`, the invocation receipts, and `environment.txt` and `trust-context.txt`. Keep any policy, chain, timestamp or revocation failures intact. Detach the share after copying the logs to the private evidence location.

## SDK comparison evidence

The exact REFERENCE tool hash and product version match the [M2.9 servicing authenticity receipt](2026-12-09-updated-baseline-authenticity-review.md). Official Microsoft.Windows.SDK.BuildTools packages were inspected as archives only.

| Package | Package SHA-256 | SignTool archive path |
| --- | --- | --- |
| `10.0.26100.9457` | `4c2e0d85f3490e7f7c065c35b4c47fe913b1bc9627e9711ae349b2cdc7edc791` | `bin/10.0.26100.0/x64/signtool.exe` |
| `10.0.19041.1` | `f799793d63ad51034565f0be16ce52fa4ed7cb30bf25564384b7e06d72b42ee7` | `bin/10.0.19041.0/x64/signtool.exe` |

The NuGet flat-container URL is `https://api.nuget.org/v3-flatcontainer/microsoft.windows.sdk.buildtools/<version>/microsoft.windows.sdk.buildtools.<version>.nupkg`. With pefile in the Python environment, the comparison used `python3 -B tools/pe-dependencies.py scan --label "SDK AMD64 $version signing set" "$catalog" "$sdk_layout" "$new_report_dir"`. The January 2020 AMD64 catalog SHA-256 was `d3c09f211be28ab51bb1339a8a0158f4054089e004521a8678aee8c8261c3beb`. The exe-only scans were repeated with the SDK's `mssign32.dll`, `wintrust.dll` and `appxsip.dll` alongside the executable. Both external `signtool.exe.manifest` files hash to `c1a768e47b3d054eee0d8ab9027eba122a52bf6a058ae1c02e4ddcb96cf4b09f`. [Static compatibility observations and policy boundaries](../research/graphics/t460p-signature-verification.md)

REFERENCE Windows execution, offline Win7 loader and trust checks, and driver admission remain NOT RUN. No guest or installer was launched during preparation.
