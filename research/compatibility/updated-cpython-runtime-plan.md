# M2.10 — CPython runtime on the January 2020 profile

Input checkpoint: 22e8c64 on m2/updated-baseline. Review the [M2.9 report](../../reports/2026-12-09-m2-updated-baseline.md), [M2.8 failure](../../reports/2026-12-08-m2-cpython311-runtime.md), and [loader review](cpython311-loader-review.md). M2.9 is accepted for its documented scope. Both updated guests installed seven verified updates, passed legacy and secure-loader controls, and reproduced all static reports. The successful 0x1100 owned loads support the loader hypothesis, but do not yet establish the cause or resolution of the original ctypes failure. CPython execution remains NOT RUN on this profile.

## Authorization and preservation

Obtain explicit maintainer authorization for CPython execution on new disposable children. Use a new topic branch from this checkpoint's lineage. Do not boot or write either accepted UPDATED parent. After confirming shutdown, qcow2 integrity and exact backing chains, compute and record both UPDATED parent SHA-256 values before making children. Preserve existing M0, UCRT-only and failed M2.8 evidence. Verify all five protected disk hashes before/after experiments. Each child must have its corresponding UPDATED parent as immediate backing and M0 as final backing. No merge to main.

Host headroom ended at about 26 GiB. Measure current space, budget for small children and media; stop if insufficient. Do not repeat cold extraction or create whole-disk copies. Do not remove accepted evidence or change parent images; no new servicing, including KB4539601.

## Runtime checks

Reuse exact archive and parity DLL pins, unchanged package manifests and legacy controls from M2.7/M2.8. Build new media/output names, with isolated application directories and controlled PATH. Verify every original file byte-for-byte, before and after. Guest network absent.

1. Reproduce the M2.9 secure loader probe and legacy controls on both architectures.
2. Run unchanged CPython 3.8.10 in each architecture, original smoke plus standalone _ctypes, ctypes and another available native extension (such as _decimal). Record module origins, actual exits and tracebacks. Include a small ctypes functional assertion (e.g. sizeof(c_void_p) and a documented Kernel32 call with correct ABI).
3. Run 3.11.9 negative control without PathCch provider; record actual loader status rather than assume it. Run positive with exact-name pinned parity v1 DLL only. Check version, independent _ctypes/ctypes extension tests, and all original M2.8 workload assertions including actual path resolution, Unicode file roundtrip and subprocess. Separate module enumeration from the Python workload: an owned native AMD64 supervisor inspects the ready live child via Toolhelp snapshot including WOW64 modules, with bounded retries, no injection or artificial provider load. Verify actual provider and python311.dll paths. Preserve ctypes-based diagnostic as a functional check if desired, but its failure must not block independent diagnostics.
4. Use bounded independent processes and clearly distinguish failed checks from NOT RUN. Collect diagnostics within the approved matrix; stop before any workaround or new API implementation if a mandatory check fails. Verify post-run legacy controls and clean shutdown, media manifest, qcow2 and parent integrity. Review LAB before independent STAGING repeat.

Acceptance: all mandatory checks on both architectures and both independent children. Record T2 only for the exact package/version/profile/workload tested; do not claim universal Python support or causal isolation solely from the multi-update comparison. Preserve the earlier M2.8 failure. No PE rewriting, security flag removal, package changes, global hooks, network, pip, new Windows updates or physical tests. Update STATUS and technical report; stop for review before M3.
