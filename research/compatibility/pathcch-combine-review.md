# M2.5 remote review and prerequisite checkpoint

Reviewed published checkpoint a2601ed, including CombineEx implementation, provider-neutral fixture, scope and report. Accept the reported bounded prototype result: 95 cases per architecture per overlay, 380 checks total, deterministic builds/logs and baseline integrity. This is a remote source/report review, not an independent local run.

The implementation uses bounded UTF-16 scans and a private heap buffer before copying output. It supports flag zero and PATHCCH_ALLOW_LONG_PATHS; all other flag bits are rejected. Only GetProcessHeap, HeapAlloc and HeapFree are imported from Kernel32 by the DLL according to the PE report. Query source is unchanged. The native runner isolates individual reference cases in child processes. Native behavior on edge inputs, flags, canonicalization and failure HRESULT/output state remains unverified. Keep native runs on an authorized disposable reference system; review intentionally invalid capacities and guard cases as negative tests, not valid caller inputs.

For target relevance, public CPython v3.11.9 source was inspected: Modules/getpath.c uses PathCchFindExtension with the actual string length plus NUL and compares the returned extension; Python/fileutils.c uses PathCchSkipRoot and calls PathCchCombineEx with PATHCCH_ALLOW_LONG_PATHS; Modules/posixmodule.c uses PathCchSkipRoot for path splitting. This establishes that the implemented flag is relevant, not that every call site or path is compatible. Source anchors:
- https://github.com/python/cpython/blob/v3.11.9/Modules/getpath.c
- https://github.com/python/cpython/blob/v3.11.9/Python/fileutils.c
- https://github.com/python/cpython/blob/v3.11.9/Modules/posixmodule.c

## Next checkpoint

Freeze new API expansion temporarily. Follow the existing [UCRT prerequisite plan](ucrt-prerequisite-plan.md) on separately named LAB/STAGING overlays, only after explicit maintainer approval and successful required package signature/membership verification. Official Microsoft download ID 49093 specifies Windows6.1-KB2999226-x64.msu for Windows 7 SP1. Keep the approved update scope exact; do not disable signature validation or add unrelated prerequisites without approval. Record package identity, before/after catalogs, native/WOW64 dynamic physical contract probes, ambiguous forwarders (including SetWaitableTimerEx), stock regression and frozen-base integrity. If trusted verification is unavailable, preserve acquisition/planning evidence and report BLOCKED rather than servicing.

A supported Windows reference can serve both PathCch differential tests and package verification. Reference provisioning and execution are not authorized by this review. CPython execution, API-set app-local binding, third-party changes and merges remain separate decisions. After a successful prerequisite result, propose the A01 unmodified CPython 3.8.10 workload first; then test a new owned PathCch static-import fixture using the exact missing contract name before proposing A02 integration. No new API is justified until runtime or differential evidence identifies a gap.
