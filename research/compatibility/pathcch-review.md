# M2.4 remote review and M2.5 proposal

Reviewed checkpoint 5e76df5 on 2026-12-08: w76path source, owned fixture, scope, execution report, scanner tests and UCRT plan. Accept the reported scoped prototype behavior: 43 cases per architecture per overlay, 172 checks in total, repeat build/log equality and frozen-base integrity. No independent local rerun or raw evidence inspection was performed. The two exports remain explicitly loaded, not integrated into a system API-set contract.

## Remaining PathCch issues

The implementation bounds FindExtension reads by the supplied UTF-16 count and clears the output on its selected validation failures. SkipRoot accepts a valid NUL-terminated input and recognizes drive/UNC/extended/volume forms. Guard page tests cover selected read bounds. The table-driven assertions are largely prototype expectations rather than observed Microsoft outcomes. In particular test space and trailing-period handling, forward slashes, streams, drive-relative and incomplete UNC roots, volume GUID edge cases, and exact failure HRESULT/output state on a supported native reference. Do not equate 172 successful checks with full native parity.

Create a provider-neutral differential runner that explicitly selects the owned DLL or the real system PathCch provider, records observations independently from the expected table, and isolates cases that can fault. Do not modify the existing accepted artifacts. Reference execution remains BLOCKED until an authorized Windows reference is available. Reference results should record actual Windows build, architecture, provider path/hash and test manifest. Use public API contracts only; no copying proprietary implementation.

## Next owned slice

Implement PathCchCombineEx in w76path as a separately documented, narrowly scoped prototype. Read the official CombineEx and CanonicalizeEx contracts. Establish a test matrix for relative and fully qualified second paths, rooted and drive-relative paths, UNC and extended roots, dot/dot-dot segments, null inputs, flags, exact capacity including NUL, insufficient buffers, long paths, aliasing and guard-page boundaries. Start with documented flag-zero behavior and any long-path flag needed by the recorded CPython target; explicitly document or reject unsupported flags rather than silently ignoring them. Native ambiguous semantics stay unverified. Ensure checked length arithmetic and no writes outside the declared capacity. Reuse root helpers only where their semantics are established; do not silently conflate a root query with canonicalization. Test all three exports for regression on x64/WOW64 LAB and STAGING, deterministic builds, and post-run baseline integrity.

## Prerequisite and dependency notes

The updated scanner's physical API-set candidate distinction addresses the previous review. Its report additionally records ambiguous physical/schema resolution for python311.dll's Kernel32!SetWaitableTimerEx forwarder. This is not a confirmed missing API; plan an owned dynamic resolution probe in the prerequisite experiment, including the other ambiguous process/thread attribute cases.

The UCRT plan selects the official KB2999226 AMD64 MSU and separate offline overlays, with package signature and applicability gates. Accept the plan as a proposal; installation is NOT RUN and requires explicit maintainer approval. The absence of a supported Windows signature/reference environment may block its verification step. Do not disable trust checks or silently broaden the update set. The next prerequisite experiment should record before/after catalogs, physical contract resolution and the ambiguous forwarder probes before any separately authorized Python runtime test.

References: [PathCchCombineEx](https://learn.microsoft.com/en-us/windows/win32/api/pathcch/nf-pathcch-pathcchcombineex), [PathCchCanonicalizeEx](https://learn.microsoft.com/en-us/windows/win32/api/pathcch/nf-pathcch-pathcchcanonicalizeex), [KB2999226 AMD64](https://www.microsoft.com/en-us/download/details.aspx?id=49093).

No third-party execution, modification, installation, global integration or merge authorized by this review. M1 external-layer rights/build gates remain unresolved.
