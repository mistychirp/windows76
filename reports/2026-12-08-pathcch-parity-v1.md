# M2.5-D parity v1 — reference execution

Date: 2026-12-08. Maintainer built source checkpoint 8965ee0 on the desktop with the pinned flake, using tools/build-pathcch.sh. Both repeated builds matched and both SHA256SUMS verification runs reported all 20 entries OK. The four binaries matched their host hashes after RDP drive transfer.

| Artifact | SHA-256 |
|---|---|
| x86 runner.exe | bca1b912e67a563b28a627dfbc70bdd84e89843088de77531bf56d47327cda5f |
| x86 w76path.dll | e07931aaaef83b02f591c2bfe42d218cfbd1ffdac0bebef7b5faab85c427a6a9 |
| x64 runner.exe | aa38401473eaf47857418588a43b2b07738f552dccfadb91fc0c83c834b82059 |
| x64 w76path.dll | c0596bdffefd3f6dbc953fc3e3a4784ac74be0bf1c3a8daf573f07d10ee62cc5 |

REFERENCE previously inventoried as Windows 11 Pro 26H2 build 26300.9974. Maintainer reported these SHA-256 values from 64-bit PowerShell:
- System32/KernelBase.dll: 9eb6768c3020992f8f616f7edfead6254dd6d4c6042d1468d790ec3004cb4bbc
- SysWOW64/KernelBase.dll: 06a189243165da33d22b67f0a1b22e48bb65b969848af145db3cbbf9c088240c

Both native provider lines report System32/KERNELBASE.dll; the x86 physical module path is subject to WOW64 redirection. A fresh OS revision observation is still pending.

## Uploaded log review

| Arch | Mode | Bytes | SHA-256 |
|---|---|---:|---|
| x86 | owned and regression (each) | 7578 | ba18de12d908c3ac24f48fc69d44d96b01b19c3be4605373092578acc2ff35ab |
| x86 | native | 11313 | e7099bbe7d0d59db6ee677b5fb1437200dd5b1a60ce702e342fa9acb192782ab |
| x64 | owned and regression (each) | 7578 | f2c6a8c043ec72788a990241e70b710288f6523e4716875898ec432eeed3e5fa |
| x64 | native | 11313 | a2bb6606e167885b1da2a8a8ae7e9c869d70afe72f4eb2b028368ee9da8cfb04 |

Parsed records by API/case: all OBS dictionaries match between architectures for each mode. Native logs match the hashes of the original reference run. Both owned assertion logs report 95 observations, zero failures, and are byte-identical to their respective observe logs. All 52 CombineEx cases report bounds=1 in each mode. Native still has one isolated access violation, case 36, and 94 child OBS records.

| API | Original exact matches | Parity v1 exact matches (each architecture) |
|---|---:|---:|
| FindExtension | 17/18 | 17/18 |
| SkipRoot | 19/25 | 24/25 |
| CombineEx | 40/52 | 47/52 |
| Total | 76/95 | 88/95 |

All twelve intended corrections now match the reference on the original corpus. Six remaining observed differences: root above_limit, combine parent_at_unc, device_rejected, extended_drive_relative, unsupported_flag, unknown_flag. The seventh nonmatch is the intentionally unreplicated FindExtension null-output access violation. The 92.6% metric applies only to these 95 cases, not general API compatibility.

PASS for reported repeat build, transfer hashes, REFERENCE assertion corpus (190/190) and the bounded differential target. Revised Windows 7 LAB/STAGING tests, expanded CPython-focused corpus, application integration and fresh reference revision capture remain NOT RUN. Preserve this checkpoint; prefer a narrow app-local static-import fixture and the CPython-required flag-1 cross-product tests before application integration. Do not chase complete parity on unsupported inputs at the expense of the current application milestone. Keep the servicing branch independent. No merge or system replacement authorized. Remote reviewer parsed uploaded logs, not independently executed Windows binaries.
