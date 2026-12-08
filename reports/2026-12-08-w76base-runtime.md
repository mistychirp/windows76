# w76base prototype — first Windows 7 runtime test

Date: 2026-12-08. Host: maintainer's ThinkPad running NixOS, using the migrated M0 guest baseline. Evidence: serial transcript supplied by the maintainer in project chat. Build artifact identity and PE review are recorded in [the build report](2026-12-08-w76base-build.md). Exact local run commits and full VM exit metadata still need confirmation; log and post-run baseline hashes are recorded below.

## Results: T1 LAB

The explicit-load fixture ran both architectures on the Windows 7 x64 guest. Each architecture emitted nine PASS records, zero failures, and exit 0. The suite ended with `W76BASE-SUITE-END aggregate=0`.

| Test | x64 | x86 |
|---|---|---|
| stock_export_absent_before | PASS | PASS |
| self | PASS | PASS |
| optional_native | PASS | PASS |
| invalid_handle | PASS | PASS |
| opposite_bitness | PASS | PASS |
| limited_query_handle | PASS | PASS |
| child_cleanup | PASS | PASS |
| dll_unload | PASS | PASS |
| stock_export_absent_after | PASS | PASS |

| Caller | Target | ProcessMachine | NativeMachine |
|---|---|---|---|
| x64 | x64 self | 0x0000 | 0x8664 |
| x64 | x86 child | 0x014c | 0x8664 |
| x86 | x86 self | 0x014c | 0x8664 |
| x86 | x64 child | 0x0000 | 0x8664 |

The optional native-machine output was omitted successfully, and its unused sentinel remained 0xffff. The limited-query handles returned the expected opposite-bitness machine values. A NULL process handle returned FALSE and error 6 (ERROR_INVALID_HANDLE), matching the legacy API comparison on both architectures. On successful calls the preseeded last-error value 4660 (0x1234) was observed unchanged; this is not a guaranteed success-side contract. Child cleanup and DLL unloading passed. The stock Kernel32 export remained absent before and after the explicit-load test.

## Independent staging repeat

The maintainer ran `diff -u build/m1/w76base/lab/serial.log build/m1/w76base/staging/serial.log`; there was no output. Both serial logs had SHA-256 `ab6faf0d2c3dab3f7ba1937f6a65eb579918d59d0c322c360516d47d5f698cda`. The migrated frozen baseline had SHA-256 `180e6901b8e1026b93afa1dab616d85d6c22c0126745f332649d5ce29ad743ae`, matching M0. T1 STAGING selected cases PASS (18/18) based on identical transcripts. Raw run metadata remains local.

## Scope and next action

T1 prototype LAB selected cases: PASS (18/18). This establishes the tested behavior of the independently authored DLL on AMD64/WOW64, not full native Windows 10 equivalence, arbitrary pointer behavior, or transparent application compatibility. Baseline image integrity and STAGING repeat PASS based on the reported hashes and diff. Raw launch/exit metadata has not been supplied. Full symbol/relocation review remains pending. No third-party compatibility package was used by the fixture.

Preserve both run directories. Record local host CPU identity and run metadata when available. Next integration experiment: use an owned static-import fixture and an offline, reversible import-descriptor redirect to an app-local forwarding DLL, not a system DLL replacement. Validate the original fixture fails on stock Windows 7 before main, then validate the redirected copy succeeds without changes to system files. This is not a general-purpose loader. M1 external-layer rights/build gates remain unresolved.
