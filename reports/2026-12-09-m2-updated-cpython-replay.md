# M2.10-A — original M2.8 runtime replay, UPDATED-LAB and UPDATED-STAGING

Maintainer manually executed tools/replay-cpython311-updated.sh from branch checkpoint ebb6db8f716916c29921fd481417381822fdf02f. The remote reviewer inspected the pasted preparation and verify command output and the tracked original smoke source, not the live VM or raw local files.

Preparation: bash syntax PASS; original M2.8 ISO SHA-256 pin 82f62670bd675575968b59b6e871737359ad00f0b52ffbaac1b598e95ad22ee5 and pinned BIOS PASS; both M2.9 aggregate markers and qcow2 checks PASS. 26 GiB available. Both accepted UPDATED parent images pinned:

| Disk | SHA-256 |
|---|---|
| win7-m2-updated-baseline-lab.qcow2 | e9ed562a9a43fe31db00aae92dedaccd59ae0c5595e744e557485370f94f25d9 |
| win7-m2-updated-baseline-staging.qcow2 | d425cf4a1b52469830bf0d90e7123736f7a6c9faddc5440b42f380a91187d10f |

The verify lab output establishes QEMU exit 0 via the script gate, child qcow2 check PASS (953 allocated clusters, image end offset 64225280), all five protected disk hashes and original read-only ISO PASS. Serial SHA-256 reported d32e2311e639df363a7798584140f12fbd82bfcea4aab13ac5db45f6b92580dd. Evidence remains local at build/m2/updated-cpython-runtime/replay-lab.

Both x86 and AMD64: pre/post legacy PASS; original CPython 3.11.9 without provider exits 0xc0000135, with provider prints Python 3.11.9 and exits 0. Both original workload processes exit 0. The original smoke imports ctypes and calls GetModuleHandleW and GetModuleFileNameW with explicit types, confirms the already-loaded exact-name provider under D:\x64\positive or D:\x86\positive, verifies interpreter version/pointer width/executable path, codecs, arithmetic, JSON, actual path resolution, Unicode file roundtrip and subprocess result 42. Suite aggregate 0. The provider check is in-process; external Toolhelp enumeration NOT RUN. The unchanged ISO is sufficient to replay the prior failing workload without rebuilding or modifying Python. The earlier M2.8 failure remains recorded. The result supports the secure-loader hypothesis, but does not isolate a particular update or prove every PathCch function was exercised.

## Independent STAGING repeat — PASS

Maintainer supplied the complete verify staging output and subsequent diff -u command output. The verify gate requires QEMU exit 0. Child qcow2 check PASS (932 allocated clusters, image end offset 63045632); all five protected disk hashes and original ISO PASS. Both architectures reproduced the expected negative status 0xc0000135, positive version and original workload exit 0, exact in-process provider paths, and pre/post legacy PASS. Final suite aggregate 0. Both serial logs have the reported SHA-256 d32e2311e639df363a7798584140f12fbd82bfcea4aab13ac5db45f6b92580dd; diff -u produced no output. Evidence remains local in build/m2/updated-cpython-runtime/replay-{lab,staging}. This is a reproducible T2 application integration result for the exact official 3.11.9 embedded archives, January 2020 profile and pinned parity v1 DLL, not a claim of universal compatibility. M2.10-A accepted for its recorded scope. Full M2.10 expanded controls (explicit CPython 3.8.10 native extension checks, fresh secure loader checks and independent module enumeration) remain NOT RUN. No new servicing, cold extraction or merge to main.
