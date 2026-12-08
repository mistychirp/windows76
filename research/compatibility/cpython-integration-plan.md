# M2.7 — CPython integration plan

## Inputs and approval gate

Base: UCRT servicing checkpoint 8865f557659ba9643609335dad3bffcd72896809.
Independent PathCch candidate: 26be689b24690b247b5eaf9d9cc677b4ebc17f41 on m2/pathcch-native-parity. Its REFERENCE corpus passed 190/190 owned assertions and 88/95 native matches per architecture. The original implementation's Windows 7 tests do not establish parity v1 Windows 7 runtime behavior.

The new topic branch is based on the UCRT checkpoint; it has not merged the PathCch branch. Before merging even on this topic branch, executing third-party applications, or binding their imports, obtain explicit maintainer approval. Do not merge to main. Resolve STATUS.md deliberately, retaining both branches' evidence and all unmodified artifacts.

## Phase A: disk lifecycle and owned regression

The maintainer removed six obsolete RAW/NTFS scratch files after the completed scans (43.3 GiB approximate allocated sizes from du -h). Source overlays, frozen baseline, original media, extracted PE inputs, catalog/report outputs and authenticity evidence must remain intact.

Collector candidate uses a 20 GiB minimum headroom check (not a guarantee of peak space), removes only the two exact scratch files it creates in a fresh output directory after successful extraction, overlay check and post-run baseline hash validation; W76_KEEP_RAW=1 retains them. Failed collections retain scratch data for explicit review. Validate syntax and test success/failure/retention/headroom paths with mocks or a disposable fixture, not a full disk conversion just to test cleanup. No broad deletion or host configuration change. Record what was actually tested.

After authorized branch integration, build parity v1 reproducibly in a fresh output tree/worktree; do not overwrite old M2.5 evidence. Compare all four binary SHA-256 values with the REFERENCE report. Run the existing 95-case assertion suite on both architectures in fresh independent offline stock-based LAB/STAGING overlays, and verify base integrity, logs, exact imports/exports and rollback. Preserve serviced UCRT overlays as read-only experimental inputs for subsequent runs. Do not re-service them.

## Phase B: owned static contract

Use an owned, separately named test executable per architecture importing precisely the three observed names from api-ms-win-core-path-l1-1-0.dll. Build the import library from an owned definition; do not use or distribute proprietary DLLs. Verify exact PE metadata. First establish stock loader failure, then test an app-local provider under the exact contract name in a private fixture directory, measuring actual provider and results. If the loader does not support this, implement a narrowly allowlisted, equal-length descriptor redirection to an owned app-local name, with unchanged original, exact arch/import set/hash validation and negative tests. Do not loosen existing Kernel32 fixture allowlists. No System32 writes, global loader hooks or signature bypasses.

Exercise CPython-relevant PathCch flag-1 combinations (bare drive, ordinary drive/UNC, short extended paths, long boundaries, output aliasing); distinguish known safety/scope deviations from regressions. Use REFERENCE for focused native observations if needed. Record limitations. This is not a claim of full parity.

## Phase C: authorized application control

Use independent disposable children of each cleanly shut down, hashed serviced LAB/STAGING overlay; verify the entire backing chain and immutable parent hashes before/after. Never run on the frozen baseline or alter accepted parent overlays. Use only locally pinned official CPython embeddable archives, verifying SHA-256 before extraction and execution. Keep guest networking disabled. Run unchanged CPython 3.8.10 x86/x64 in private folders first: version/startup, deterministic standard-library arithmetic/JSON/path tests and local file roundtrip under a private scratch path. Capture actual exit statuses, stdout/stderr, loader error if any, and legacy controls. No pip, network or unapproved third-party downloads. Report ambiguous API-set rows separately from runtime results.

Stop for review after Phase C. Do not modify or execute CPython 3.11.9 until results of the owned static binding and unchanged CPython control are accepted. Then plan an isolated A02 integration with original-versus-app-local control, exact allowlisted transformations only if necessary, untouched source archive, and full manifest/rollback.

No work on main, no system DLL replacement, no kernel changes, no hardware experiments, no further updates. Track actual PASS/FAIL/BLOCKED/NOT RUN in STATUS and reports.
