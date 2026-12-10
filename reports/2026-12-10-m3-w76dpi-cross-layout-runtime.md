# M3.3-D — cross-layout guest acceptance

2026-12-10. Implementation e83ec67522cdcb8a51c8c1241c18d4c5347ed3d4. Maintainer supplied complete pasted transcript (83510 received bytes, 1414 split lines, SHA-256 dc264f026e0848f415bf29126063602818b3aaccc3863b3d7d264893efaae296) and 30-entry host SHA256SUMS text. Reviewer parsed received transcript and compared guest hashes with manifest and build report. No direct guest execution, independent rebuild or full disk hashing.

## Artifact identity

Host manifest's eight media artifact values match the build report, including ISO a5a2c469583aba7a0855a1f5a506169cbaf3d9165a6cb476ae9b5ed2d21d12e1 and run.cmd. Guest CertUtil reports success for all six binaries and exact matching SHA-256:
- x86 DLL d56c0facafb59c06d7687754d3bd6ffddd63e54e69ad48c5d5c588f5a9e5f38b
- x86 aware e4efc614aba9c452be2d4da3b12130bbb57ade3b37745b196e16a791d142ccbe
- x86 default 5531fd22fb597a8c1a53159d774071ba91f1e1bf6dbaa293eb4768f741f45d7d
- AMD64 DLL 9cb26144ea2a48a0491113ffc071884c04641f8d7a14fce69e702597611c1973
- AMD64 aware bf99f3f81ecbee12d25bcee7e911ee2409129452df9244e5079c8af44dbf14fc
- AMD64 default 83134228ca3ee10cbf1f7726df8c198cb7ea35afcea93f911e5905d839b780c3

Host manifest values received, not a new sha256sum --check receipt. PE checks and repeat builds from Codex report. Guest runs intended on offline Aero GRAPHICS-LAB, January 2020 profile. Exact resolution, snapshot and fresh OS/update inventory not emitted in this transcript; do not infer them from prior runs. One-monitor and matching GDI axes are fixture gates. Commands: run.cmd 144 and run.cmd 192 in separately selected sessions.

## Results

| Check | 144 | 192 |
|---|---:|---:|
| Corpus calls passing |336/336|336/336|
| Successful API returns |224|224|
| Expected ERROR_NOT_SUPPORTED |112|112|
| Wrong successful values |0|0|
| Completing callers |4/4|4/4|
| Aggregate |0|0|

All eight callers match requested actual awareness, aware GDI matches session 144/192 and unaware GDI 96. Cross-architecture pairs match on all 336 ordered corpus queries including observed/expected status, error and output. All 448 successes preserve sentinel 0x1234abcd and match independently recorded Win7 targets; all 224 refusals report 50. 80/96 rectangle queries succeed, all 64 ordinary/menu rectangle queries and 16 aware tool queries; 16 unaware tool refusals leave RECT unchanged. All 128 scrollbar queries succeed and equal measured target values (17/21/26/34 across requested DPI), independent of caller and source session. Normal caption height 22/27/33/43 and ordinary outer geometry 336x218 / 338x225 / 342x235 / 346x249. Prior system/owned/invalid query controls 24/24; negative overflow/NULL/zero-DPI 24/24. Source fixture gates four export name/ordinal pairs per caller and unchanged awareness; all exits zero imply those gates passed. Same-context legacy controls emit no mismatches. NCM aware 144 border2 pad6 scroll26 caption32 small26 menu29; 192 border2 pad8 scroll34 caption42 small34 menu38; unaware both border1 pad4 scroll17 caption21 menu19, small26 or34. Settings match previous observed profile.

PASS for M3.3-D bounded runtime in two sessions. Host comparison 350/504 vs 200/504 remains separate from guest 448/672. No claim of full native parity, general custom settings, foreign-window DPI coverage, arbitrary styles, PMv2, or actual per-monitor rendering. Caption width, small-button sizes, cursor and minima remain limited; unaware tool windows refuse. Full foreign-window regression was not rerun by this focused fixture. Guest 96/120 M3.3-D NOT RUN; earlier awareness setup issues remain recorded. Full PE independent review and graphics driver provenance pending.

## Next: M3.4 application inventory and integration

Preserve M3.3-D as the candidate checkpoint; do not merge to main or deploy globally. Choose one authentic pinned third-party GUI application with a demonstrable dependency on at least one of the four exports. Begin with a read-only dependency inventory of official portable artifacts from the existing M1 application matrix (Firefox 115/128 ESR, GIMP 3.2.4) or a documented alternative if these do not exercise the APIs. Verify release provenance and hashes, exact architectures, normal/delay imports and dynamically resolved APIs where source evidence exists. Use existing updated-baseline export catalogs and PE inventory tools, distinguish supported/missing dependencies and unresolved dynamic loads. Prefer a small app that can actually launch on the January 2020 profile with minimal additional changes; no assumption that these candidates work. Assess application call-site use of DPI parameters, styles and unsupported cases before integration.

Prepare a reversible app-local integration design based on the existing import-redirection experiments: preserve stock provider calls, handle only verified import paths, no system DLL replacement, no global hooks or injection, no unreviewed changes to third-party binaries. Record unchanged original artifact hash, negative and positive controls and actual DLL provider proof, local/offline UI workload at 100/150/200 as feasible, legacy regressions and rollback. Inventory first, implementation/test only after review. No VM launch or host modification by Codex. No further broad synthetic DPI matrix required for selecting the first application.
