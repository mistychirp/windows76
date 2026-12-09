# M3.2-D — completed diagnostic matrix

2026-12-09. Follow-up to [partial matrix](2026-12-09-m3-w76dpi-effective-runtime.md), diagnostic implementation 1447dd5ce203cad5730be389c743f326dee450cf. Maintainer supplied the three 192-DPI suite blocks as pasted text, 58446 bytes, SHA-256 a537c5a305e554cdcd06587cb77e4b35a22bf6a4327aa38d994a219acf3bc9ac (hash of supplied text, not the original COM1 log). Parsed all three complete suites. Guest artifact hashes and local build manifest remain missing; reviewer did not execute either VM.

## 192 DPI

| Physical mode | Virtualized dimensions | Bounded assertions | Visible unaware target returns 96 | Visible unaware target UNKNOWN | Aware target UNKNOWN |
|---|---|---|---|---|---|
| 1024x768 | 512x384 | 28/28 PASS | 4 | 4 | 8 |
| 1366x768 | 683x384 | 28/28 PASS | 8 | 0 | 8 |
| 1920x1080 | 960x540 | 28/28 PASS | 8 | 0 | 8 |

All three suite aggregates zero; 18/18 top-level process exits zero, 48 peer READY events, 66 ENV observations (30 unaware, 36 aware), 264 ratio rows (120 CANDIDATE, 144 UNITY-UNKNOWN). All candidate ranges [192,192] with witness-in-range=1. The unaware GDI DPI remains 96, aware witnesses read 192. Two independent *types* of physical/virtual size readings agree, but four comparisons per ENV are correlated, not independent proofs. All recorded point transforms for visible unaware peers double both coordinates; the aware peers have identity transforms.

At 1024x768, all four unaware-caller / unaware-target queries returned 0/error 50; all four aware-caller / unaware-target queries returned 96/sentinel. Source inspection of src/w76dpi/dpi.c at 1447dd5 reveals a sufficient explanation for the former: geometry() compares the target's GetWindowRect frame (100,100,520,380) against the unaware caller's SM_CXSCREEN=512 and SM_CYSCREEN=384. The right edge violates the existing conservative extent gate. DWM reports the actual physical frame (200,200,1040,760), which also extends beyond the physical screen width by 16 pixels. Thus the original test really is partially off-screen, and the gate is conservative; do not claim a demonstrated error in coordinate conversion. A future regression should compare a fully visible fixture at this scale and a separately intentionally clipped fixture; use matching coordinate spaces for bounds. Do not remove the guard without testing. This is a source-derived explanation, not instrumented branch tracing.

## Final matrix accounting

All 12 planned cells attempted. Excluding repeats and wrong-scale runs: 282/336 planned bounded OBS executed and PASS, 54 blocked by 120-DPI awareness setup. 96: 84/84 numerical-only PASS, 120: 30/84 executed PASS, 144: 84/84 bounded PASS, 192: 84/84 bounded PASS. Six high-DPI cells yield 240/240 singleton ratio comparisons matching the aware witness, 44/48 visible unaware target queries return 96 and 4/48 return UNKNOWN. All 48 visible aware target queries at 144/192 return UNKNOWN. No claim of complete native parity.

Maintainer confirms the XP-style DPI scaling option was always unchecked. This supersedes the earlier hypothesis that the enabled checkbox caused the default-awareness discrepancy. The scale-dependent observations remain consistent with a virtualization-policy boundary, but the exact mechanism behind IsProcessDPIAware is not isolated. Do not change settings to force the test to pass.

## Disposition

Close the M3.2-D diagnostic campaign at its documented scope. Preserve the accepted M3.2-C DLL and regression media. Ratio detection is still diagnostic; arbitrary foreign awareness, ambiguous/unity geometry, multi-monitor cases, and 120-DPI unaware coverage remain unresolved. Do not treat identity as aware or introduce guessed DPI results. No repeat of the 12-cell campaign is required for unrelated exports. Move to a new bounded app-local DPI API slice: native reference and independently authored implementations for GetSystemMetricsForDpi and AdjustWindowRectExForDpi, first investigate which metrics scale, rounding and non-client behavior; defer implementation until differential evidence supports it. Keep prior exports and their regression controls. No system DLL patch, injection, experimental merge, VM changes or full disk hashing. Milestone-wide independent graphics repeat and provenance gates remain outstanding.
