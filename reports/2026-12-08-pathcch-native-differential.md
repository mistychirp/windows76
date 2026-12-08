# M2.5-D — native PathCch differential

Date: 2026-12-08. Maintainer executed the four pinned M2.5 binaries on REFERENCE Windows 11 Pro 26H2, previously inventoried as build 26300.9974. All four transferred binaries matched M2.5 hashes. Reported provider is C:\WINDOWS\System32\KERNELBASE.dll on both architectures; WOW64 file-system redirection means that the printed path alone does not identify the physical x86 file. Provider file hashes and a fresh OS revision observation are pending.

## Evidence

SHA-256 of the supplied text files (local raw evidence, not committed):

| Architecture | Mode | Bytes | SHA-256 |
|---|---|---:|---|
| x86 | owned | 7612 | 0d31ed58d52d4b9a924e3e0c1bc7d4d18ab7e6a2091c194acc5b724e54777af0 |
| x86 | native | 11313 | e7099bbe7d0d59db6ee677b5fb1437200dd5b1a60ce702e342fa9acb192782ab |
| x64 | owned | 7612 | 70c7255eeb8792d183799ac0ea9168d63fd78df8e18fd479552d2044b230ec9f |
| x64 | native | 11313 | a2bb6606e167885b1da2a8a8ae7e9c869d70afe72f4eb2b028368ee9da8cfb04 |

Parsed OBS lines keyed by (API, case) match across architectures for each mode. Native produces 94 OBS records plus one NATIVE_CASE_ERROR per architecture; native parent reports observations=0 because children emit observations independently. Owned emits 95 records and zero failures in observe mode (not an assertion-mode pass).

| API | Exact matches per architecture | Different OBS | Native access violation |
|---|---:|---:|---:|
| FindExtension | 17/18 | 0 | 1 |
| SkipRoot | 19/25 | 6 | 0 |
| CombineEx | 40/52 | 12 | 0 |
| Total | 76/95 | 18 | 1 |

All CombineEx bounds fields equal 1 on both implementations and architectures. This is limited to observed fixture bounds.

## Candidate corrections, not yet built or executed

Source commits 0088d09 and ac6d09f; fixture expectations 6bdc2f7. Twelve observed differences addressed:
- SkipRoot partial UNC roots unc_no_share, unc_empty_share, unc_empty_server: success offsets 8, 9, 8.
- SkipRoot empty/null_path: E_INVALIDARG with unchanged output sentinel.
- CombineEx rooted_relative_base and null_both: E_INVALIDARG with empty output.
- CombineEx drive_relative_same: second drive-qualified path replaces base, preserves case.
- CombineEx drive_relative_base: insert separator after bare drive when appending relative component.
- CombineEx extended_drive and extended_unc: remove extended prefix on observed short flag-zero DOS/UNC forms, preserve volume and long forms.
- CombineEx unc_missing_share: accept partial lexical UNC root.

Seven other differences remain intentionally unmodified pending further scope review:
- FindExtension null_output: native child exits 0xc0000005; preserve E_INVALIDARG, do not emulate a crash.
- SkipRoot above_limit: native returns offset 3; retain bounded scanning until root-only parser can be specified and tested.
- CombineEx parent_at_unc: native strips share component; preserve current root boundary pending semantics/security review.
- CombineEx device_rejected and extended_drive_relative: native accepts and rewrites forms; defer namespace semantics.
- CombineEx unsupported_flag (0x10) and unknown_flag (0x80000000): defer until supported flag interactions are defined. CPython's observed required flag remains PATHCCH_ALLOW_LONG_PATHS.

Target on unchanged corpus is 88/95 matching cases per architecture, NOT an achieved result. The revised fixture still asserts the owned safety/scope behavior in deferred cases. New cross-product cases are needed to validate changes beyond the original corpus (partial/extended UNC, bare vs relative drive bases, flag/prefix combinations and length boundaries). Repeat deterministic build and static PE checks, assertion-mode and observation-mode testing, compare all observations, verify original frozen Windows 7 baseline, repeat LAB/STAGING before any integration. No system DLL replacement or CPython execution. Keep this branch independent of the UCRT servicing branch until reviewed. No Windows 7 or 11 execution of the revised code has been performed by the remote reviewer.
