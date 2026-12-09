# M3.3-C — bounded layout runtime

2026-12-10. Implementation 9628824515059bea881e8fe7b90088c9a3751427. Maintainer supplied complete dpi-layout-implementation.log (257520 bytes, 2446 split lines, SHA-256 c3701df6f19475efaa86e31a8cd9ba1ced4f967aea4427289e0e0830d39976f3). Reviewer parsed received bytes, not VM execution. Maintainer's sha256sum --check build/m3/w76dpi-layout/SHA256SUMS transcript shows 28/28 OK including sources, six PE outputs, ISO and PE reports. Actual manifest values, guest certutil hashes, attachment and snapshot inventory not supplied in this turn; expected ISO pin in build report is 4f74a176b16ff0c64ff5c3f61829c9a6af20d8d38cd2d66f7d6a82d957e12ac3. Full disk hashing NOT RUN. Both sessions one monitor physical 1680x1050 (different from previous 1600x1200). At 144 aware GDI 144, unaware GDI 96 and virtual 1120x700. At 96 all processes actually aware, including default callers; numerical-only default evidence. Aero and updated baseline are intended existing GRAPHICS-LAB profile, not independently re-inventoried.

## Results

| Suite | 144 session | 96 session |
|---|---:|---:|
| Layout assertions | 1100/1100 PASS | 1100/1100 PASS |
| Layout process exits 0 | 4/4 | 4/4 |
| Metric API rows |676|676|
| Rectangle API rows |404|404|
| Success, sentinel preserved |682|700|
| ERROR_NOT_SUPPORTED (50) |346|328|
| ERROR_INVALID_PARAMETER (87) |48|48|
| ERROR_ARITHMETIC_OVERFLOW (534) |4|4|
| Previous query OBS |120/120 PASS|36/36 executed PASS; 84 NOT RUN|
| Previous query aggregate |0|1 (setup)|

Layout 2160 calls: 1382 successful, 674 expected unsupported, 96 invalid and 8 overflow. Additional 32 export name/ordinal checks and eight awareness assertions (from per-process totals). 1096/1096 ordered logged metric/rect/export cross-architecture pairs identical (274 per requested mode per session); all four 96 caller rows identical. No unexpected failures. Both layout aggregates zero. This is a bounded implementation test, not native conformance; fixture deliberately expects refusals and uses live legacy/MulDiv as reference.

Previous-query 144: 4/4 exits zero, 24 successful DPI returns, eight invalid 87, 88 unknown 50, 32/120 numerical matches to fixture native-model value. At 96 strict previous query fixture again fails unaware setup, both aware callers complete 18 observations each but exit 1 due peer setup; all four caller exits 1, 32 valid and four invalid observations match expected; no new observed regression, incomplete coverage remains. Do not count as complete pass.

## Read-only settings and realized metrics

Eight successful NCM and ICONMETRICS snapshots, identical by architecture. Values below are measured from this log. 96 aware includes default-to-aware numerical-only runs. At 144 unaware some realized metrics deliberately return unsupported in new DLL; previous legacy report supplies those values.

| Field | 96 aware | 144 unaware | 144 aware |
|---|---:|---:|---:|
| NCM border |1|1|2|
| NCM padded border |4|4|6|
| NCM scroll W,H |17,17|17,17|26,26|
| NCM caption W,H |35,21|35,21|53,32|
| NCM small caption W,H |17,17|26,26|26,26|
| NCM menu W,H |19,19|29,19|29,29|
| NCM caption/small/menu font lfHeight |-12|-12|-18|
| Icon spacing |75,75|75,75|113,113|
| Icon font lfHeight |-12|-12|-18|
| SM_CXFRAME/CYFRAME |4|4|5|
| SM_CYCAPTION |22|22|33|
| SM_CYSMCAPTION |18|27 (prior legacy)|27|
| SM_CYMENU |20|20|30|
| SM_CXSIZE/CYSIZE |35,21|35,21|53,32|
| SM_CXSMSIZE/CYSMSIZE |17,17|26,26 (prior legacy)|26,26|
| SM_CXMIN/CYMIN |132,38|194,55 (prior legacy)|194,55|
| SM_CXCURSOR/CYCURSOR |32,32|48,48 (prior legacy)|48,48|

Hypotheses for next slice, not established general formulas: in this profile frame = fixed-frame + NCM border; realized caption, small caption and menu height = corresponding NCM height + one pixel; buttons equal NCM width/height. Small-caption settings and menu width follow session rather than caller scaling in 144 sample, while fonts follow caller. This is strong evidence for component-specific units, not a proof of source DPI for arbitrary settings. Aware source scrollbar 26 at 144 -> 22 at120, 35 at192; unaware source 17 ->21/34, as does 96 aware. Eight ordinary scrollbar rows per architecture differ across caller at 120/192. A bounded integer 96-anchor reconstruction may reduce double rounding but loses information for non-default/custom settings; do not silently assume it. Minima and cursor quantization remain unresolved.

## Next

Accept M3.3-C for its explicit supported scope. Use the existing immutable layout ISO to collect held-out 120 and 192 system-session settings/legacy same-context values at single monitor, run.cmd 120 and run.cmd 192 only (query.cmd supports 96/144 and need not repeat). No full resolution matrix. Actual awareness/setup failures must remain visible; user manually selects DPI and logs off/on, no settings mutation by code. These observations test the candidate component relationships before M3.3-D expands off-context geometry. Keep old DLL/source branch and original logs; use separate topic for new changes. Do not extrapolate unsupported metrics or copy Win11 theme values. Prioritize ordinary framed windows and scrollbar rounding; small-caption session DPI and minima/cursor remain separate unless supported. Test legacy geometry and existing query regressions before adoption. Guest binary hashes, independent PE review and provenance still pending; no full disk audit or merge. Cursor image quality issue noted by maintainer at 200%; independent resource/rendering investigation, not solved by numeric cursor metrics.
