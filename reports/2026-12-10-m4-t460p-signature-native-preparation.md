# M4.2-B.3 — offline native Windows 7 preparation

The original bootstrap below failed on Windows PowerShell 2.0 and CLR 2.0 before SignTool. Use the [B.3.1 controls launcher and replacement tools ISO](2026-12-10-m4-t460p-signature-legacy-correction.md) for a new attempt.

Prepared from `781c95be9d916b8b4aaa78b2aaf8cadc47157a3d`. The officially sourced and pinned 19041.1 SDK executable is available privately. Windows 7 compatibility of that exact standalone layout and all runtime gates are **BLOCKED pending the native loader, control and provenance receipts**. No guest or vendor executable was launched during preparation. [Candidate analysis and trust-policy limits](../research/graphics/t460p-native-signature-verification.md)

## Prepared inputs and verification

Use the existing B.2 directory `build/m4/driver-signature-verification-b2/` read-only. Its manifest SHA-256 remains `17233c60c348728e0751c6e6e0277bfacf1aef31753d551b64d9be3366527c1d`. No driver download, extraction or new payload copy was needed.

| File | SHA-256 |
| --- | --- |
| B.3 `SHA256SUMS` | `3885bfd795565a94031abef8b025c3f86dff5508dfc1a6283abcbfc3b7d6ab9a` |
| `signature-module-observer.exe` | `f6099ca5d75c888b1849e81c4519ba5147f31d1b652e1b2a96ed8e03e3769eae` |
| `run-t460p-signature-native.ps1` | `85f4367838d27fbd3b1081779a5956bc407e86b3f7f53620bd29a510967ed60e` |
| 19041.1 standalone AMD64 `signtool.exe` | `2ac86024b1fe60edc32f43ac6c21fc94999a023f8a1076e43c0806ac55ec7e1e` |

Owned tools and manifest are staged at `build/m4/driver-signature-native-b3-handoff/media/`. The SignTool EXE stays separately in `build/m4/signature-test-tools/10.0.19041.1/signtool.exe`, from the retained official `Microsoft.Windows.SDK.BuildTools.10.0.19041.1` NuGet archive, entry `bin/10.0.19041.0/x64/signtool.exe`. No SDK setup or private assemblies are required for the proposed loader test.

Host verification PASS. Two identical AMD64 observer builds using GCC 16.2.0 and GNU binutils 2.46, console subsystem 6.1 and zero PE timestamp. The 70 imports across kernel32, MSVCRT and PSAPI resolve against the accepted AMD64 export catalog `d3c09f211be28ab51bb1339a8a0158f4054089e004521a8678aee8c8261c3beb`. A standalone compiler invocation initially failed to find static mcfgthread. The successful direct Nix-store invocation supplied the retained x64 mcfgthread 2.5.1 library directory with `W76_MCFGTHREAD_LIBDIR`. The PowerShell 7.4.13 host test parsed the runner and passed six synthetic module-provenance checks and all 24 native argument vectors. Windows 7 PowerShell, observer and trust test execution remain NOT RUN.

```bash
nix develop --offline --no-write-lock-file .#win64 --command \
  bash tools/build-t460p-signature-native.sh build/m4/driver-signature-native-b3-rebuild
media=build/m4/driver-signature-native-b3-handoff/media
(cd "$media" && sha256sum --check SHA256SUMS)
pwsh -NoLogo -NoProfile -File tools/test-t460p-native-plan.ps1 \
  -Payload "$PWD/build/m4/driver-signature-verification-b2"
```

## Handoff on a disposable offline child

Use the accepted January 2020 AMD64 M2.9 STAGING parent with SHA-256 pin `d425cf4a1b52469830bf0d90e7123736f7a6c9faddc5440b42f380a91187d10f`. Its accepted profile is SP1 with KB3020369, KB3125574-v4, KB2670838, KB4490628, KB4474419-v3, KB4536952 and KB4534310. Its M0 backing pin is in the lab script. Compare CBS and QFE receipts to the accepted package identities; QFE alone can omit CBS packages. The expected parent paths were absent in this checkout, so no parent/disk inspection or full-image hash was run. Use the actual protected location on the lab host. [M2.9 baseline evidence](2026-12-09-m2-updated-baseline.md) · [Existing KVM lab procedure and pins](../tools/run-dpi-baseline-fast.sh)

For a maintainer using QEMU, perform the lab fast structural checks, verify the recorded parent identity and free space, and create a fresh child in dedicated lab storage. For example, from a lab shell with QEMU and jq available:

```bash
parent=$(realpath -e lab/local/win7-m2-updated-baseline-staging.qcow2) || exit 1
base=$(realpath -e lab/local/win7-baseline.qcow2) || exit 1
child="$PWD/lab/local/win7-t460p-signature-b3.qcow2"
test ! -w "$base" && test ! -w "$parent" && test ! -e "$child" || exit 1
qemu-img info --output=json --backing-chain "$parent" |
  jq -e --arg b "$base" 'length == 2 and all(.[]; .format == "qcow2") and .[1].filename == $b and .[0]["virtual-size"] == .[1]["virtual-size"]' || exit 1
test "$(df -Pk -- "$(dirname "$child")" | awk 'END {print $4}')" -ge 8388608 || exit 1
qemu-img create -f qcow2 -F qcow2 -b "$parent" "$child"
qemu-img info --output=json --backing-chain "$child"
```

Only boot the child using the accepted lab hardware profile with NIC absent. Attach the unchanged B.2 payload and the small B.3 tool transfer read-only using the established lab transfer method. The tool transfer should contain the B.3 media files at its root and the hash-verified standalone SignTool at `candidate\signtool.exe`. Keep the tool transfer private under the SDK terms. If an established read-only transfer path or the protected baseline cannot be located, stop at BLOCKED. After shutdown, capture QEMU exit, run `qemu-img check "$child"`, capture its backing chain again and preserve the private receipts. Rollback is detachment and retirement of the disposable child after receipt review; the parent remains protected.

### Guest commands — controls first

Set the two read-only drive letters to the ones actually observed. Run from native x64 Windows PowerShell. These commands use .NET SHA-256 so the runner can be pinned before execution on the stock PowerShell 2 profile. Use the session's existing script policy and stop if it blocks the command.

```powershell
$payload = 'D:\'
$toolMedia = 'E:\'
$work = (New-Item -ItemType Directory -Path 'C:\W76-B3' -ErrorAction Stop).FullName
$privateTool = (New-Item -ItemType Directory -Path (Join-Path $work 'standalone')).FullName
$runner = Join-Path $work 'run-t460p-signature-native.ps1'
$observer = Join-Path $work 'signature-module-observer.exe'
$tool = Join-Path $privateTool 'signtool.exe'
Copy-Item -LiteralPath (Join-Path $toolMedia 'run-t460p-signature-native.ps1') -Destination $runner
Copy-Item -LiteralPath (Join-Path $toolMedia 'signature-module-observer.exe') -Destination $observer
Copy-Item -LiteralPath (Join-Path $toolMedia 'candidate\signtool.exe') -Destination $tool
$sha = [Security.Cryptography.SHA256]::Create()
try { $runnerHash = [BitConverter]::ToString($sha.ComputeHash([IO.File]::ReadAllBytes($runner))).Replace('-', '').ToLowerInvariant() }
finally { $sha.Dispose() }
if ($runnerHash -ne '85f4367838d27fbd3b1081779a5956bc407e86b3f7f53620bd29a510967ed60e') { throw 'Runner hash mismatch' }
$observerPin = 'f6099ca5d75c888b1849e81c4519ba5147f31d1b652e1b2a96ed8e03e3769eae'
$note = Read-Host 'Enter child and parent IDs, snapshot ID or fresh child path, and verified NIC state'
powershell.exe -NoProfile -File $runner -Payload $payload -Observer $observer -ObserverSha256 $observerPin -SignTool $tool -EnvironmentNote $note -Output (Join-Path $work 'controls')
"controls_outer_exit=$LASTEXITCODE"
```

Return the complete private controls output and host chain receipt before the primary run. The signed stock control is embedded-signed baseline `ci.dll` (`79885916c1a7fe598114e05ac14aa72dd8a7e1fe14b1cf6ff264006b3c120f21`), with the unsigned owned observer as its negative. Use the B.2 xHCI CAT and real INF/SYS as positive controls, the USB hub catalog with xHCI INF as incorrect pairing, and a copy of the xHCI INF with its first `[` byte (offset 1772) changed to `!` as the tamper control. Its deterministic SHA-256 is `b8a0051eb146f80996ee1cd681895e43b86873ad2ef1a10ffcb8772e6074919f`. Positive controls require signer, policy and exact membership in the outputs. Negative exits must explicitly indicate unsigned or invalid membership/digest rather than a parser, loader, missing-file or unrelated chain error. An offline trust failure, unexpected module path or immutable baseline mismatch is retained as BLOCKED for progression. The default controls run reports exit assertions pending semantic review.

Only after review of the complete controls and provenance, reuse the pinned inputs and same disposable child and invoke the explicit full arm in a fresh directory:

```powershell
powershell.exe -NoProfile -File $runner -Payload $payload -Observer $observer -ObserverSha256 $observerPin -SignTool $tool -EnvironmentNote $note -Output (Join-Path $work 'primary') -RunPrimary
"primary_outer_exit=$LASTEXITCODE"
```

The runner repeats the native controls and captures each of the 24 primary results independently, with original stdout/stderr, numeric exit, argv, DLL paths/hashes/versions and provenance. Retain the whole receipt, including failures and warning exits. Do not retry by changing system trust, signature enforcement or network policy. Actual driver loading and physical compatibility remain outside this experiment.
