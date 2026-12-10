# M3.3-C — held-out session DPI observations and M3.3-D handoff

2026-12-10. Implementation unchanged at 9628824515059bea881e8fe7b90088c9a3751427. Maintainer supplied dpi-layout-implementation(1).log, 495320 bytes, 4708 split lines, SHA-256 b13beb6c1d3e5df91625810e834b88c3ee846f49e1ebcda4e70c17d523a72edf. First 257520 bytes exactly match previously accepted log SHA c3701df6f19475efaa86e31a8cd9ba1ced4f967aea4427289e0e0830d39976f3. Reviewer parsed bytes; did not execute guests. Same intended ISO and profile, 1680x1050 one monitor throughout. Guest hashes, independent PE review and full disk hashing NOT RUN.

## Deduplicated observations

- Lines 2447–3012: 120 session, two aware exits 0 (550/550 assertions), both default callers actually aware at GDI 120, setup fails, aggregate 1. 550 planned assertions NOT RUN. Rows 3021–3586 are identical, not independent evidence.
- Lines 3013–3020: attempted 192 session but GDI 144; both aware witnesses fail setup, default callers not launched, aggregate 1. Rows 3587–3594 identical. Exclude from successful 192-session counts; preserve negative setup evidence.
- Lines 3595–4708: actual 192 session, aware GDI 192 and default actually unaware GDI 96; four exits 0, 1100/1100 assertions, aggregate 0.
- Three new completed cross-architecture pairs have identical 274 logged METRIC/RECT/EXPORT rows each (822 pairs). All 1620 new executed API rows PASS: 1032 success, 510 unsupported 50, 72 invalid 87, 6 overflow 534. Plus 30 assertions for export/awareness. Combined with previous 96/144, 3850/4400 planned assertions executed PASS, 550 blocked at 120; 14/16 final session caller exits 0. Of 3780 executed API calls, 2414 success, 1184 unsupported, 168 invalid and 14 overflow. Previous query regression evidence unchanged.

## Same-context live Win7 corpus

Values extracted from successful aware rows with explicit target equal to session DPI and the corresponding read-only settings. No new implementation tested.

| Field |96|120|144|192|
|---|---:|---:|---:|---:|
| NCM border |1|1|2|2|
| NCM pad |4|5|6|8|
| NCM scroll W,H |17|21|26|34|
| NCM caption W |35|43|53|69|
| NCM caption H |21|26|32|42|
| NCM small W,H |17|21|26|34|
| NCM menu W,H |19|24|29|38|
| NCM font heights |-12|-15|-18|-24|
| ICONMETRICS spacing |75|94|113|150|
| SM_CXFRAME/CYFRAME |4|4|5|5|
| SM_CXFIXEDFRAME/CYFIXEDFRAME |3|3|3|3|
| SM_CXPADDEDBORDER |4|5|6|8|
| SM_CYCAPTION |22|27|33|43|
| SM_CYSMCAPTION |18|22|27|35|
| SM_CYMENU |20|25|30|39|
| SM_CXSIZE |35|43|53|69|
| SM_CYSIZE |21|26|32|42|
| SM_CXSMSIZE/CYSMSIZE |17|21|26|34|
| SM_CXCURSOR/CYCURSOR |32|32|48|64|
| SM_CXMIN |132|158|194|250|
| SM_CYMIN |38|45|55|69|

192 unaware settings: border1 pad4 scroll17,17 caption35,21 small34,34 menu38,19 fonts -12 spacing75,75. Confirms mixed caller/session units at 144 and 192. 120 unaware not measured; 96 default actually aware.

Observed frame = fixed frame + NCM border; realized caption, small caption and menu height = corresponding NCM height + 1; caption/small buttons = NCM W,H at same aware context. These relationships hold all four aware session samples. CYMIN equals normal caption + 2*(frame+pad) in all four, but do not assume general minimum-size formula or resolve CXMIN. Cursor size quantization matches native sample but does not establish a general policy or fix image quality. Default 96 anchors with positive half-up rounding reproduce border, pad, scroll, caption H, small W/H, menu H at all four points. Caption W is a counterexample: 35*1.25 rounds to44, measured43; 35*2=70, measured69. No single unrounded constant with simple nearest rounding fits all four widths (144 requires >=35; 192 requires <34.75). Do not manufacture a formula or use a fixed lookup as general settings behavior.

Current off-context scrollbar rows across target 96/120/144/192:
- source 96: 17/21/26/34
- source 120: 17/21/25/34 (144 under by one)
- source 144: 17/22/26/35 (120 and 192 over by one)
- source 192: 17/21/26/34
A unique integer 96 anchor is a bounded candidate, not proof of actual stored units; custom settings/fractional raw units require validation. Prefer verified read-only source units, or checked normalization with exact source round-trip and documented approximation; reject ambiguity rather than inventing support.

## Same-context rectangle targets, 320x180 client input

| Style |96|120|144|192|
|---|---|---|---|---|
| overlapped | -8,-30,328,188 | -9,-36,329,189 | -11,-44,331,191 | -13,-56,333,193 |
| overlapped-menu | -8,-50,328,188 | -9,-61,329,189 | -11,-74,331,191 | -13,-95,333,193 |
| tool | -8,-26,328,188 | -9,-31,329,189 | -11,-38,331,191 | -13,-48,333,193 |

All same-context supported calls pass legacy controls. Normal outer dimensions 336x218 / 338x225 / 342x235 / 346x249. Retain Win7 values rather than Win11 theme constants.

## M3.3-D acceptance plan

Separate topic branch from this report/status checkpoint. Expand normal frame, caption height, menu height and scrollbar cross-DPI behavior first, based on read-only settings and guarded component scaling. Keep matching-context legacy values and existing ABI. Verify source component relationships against live legacy metrics and AdjustWindowRectEx at source context, not against the target DPI. Keep fixed-pixel components separate. Preserve caller coordinate virtualization and LastError/failure atomicity. Small-caption/session-derived support requires independently established source session DPI, not unaware GDI 96; cursor, caption width and minima may stay unsupported off-context unless separately justified. No registry writes, process awareness mutations, injected helper, system patches or broad PMv2 claims.

Use this four-session same-context corpus as independent expected target values for cross-context fixtures under matching measured profile. Host tests for rounding, ambiguity, inconsistent settings and overflow; compare prior and new refusal/success counts by category; test both architectures, same-context legacy and prior query regressions. Do not adjust expected results to mirror implementation arithmetic. Preserve raw evidence, deterministic builds, PE checks, exact ordinals. If a valid profile cannot establish an unambiguous scaling source, retain documented refusal. Avoid another broad exploratory matrix; only targeted validation of new behavior. No VM launch/host changes/full disk hashing or merge by Codex. Guest runtime of M3.3-D NOT RUN.
