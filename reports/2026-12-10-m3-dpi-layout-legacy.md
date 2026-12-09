# M3.3-A — Windows 7 legacy layout reference

2026-12-10. Follow-up to native report at 9582701a0a6cbfc30e1292cf0fdff60cabf340d5. Maintainer supplied complete legacy 144 suite pasted transcript, 19440 bytes, SHA-256 7e0f3f163434745bfe4d22a5df53475dafc1bb736e6d99208649ea6abbe8219f (received text, not original serial bytes). Reviewer parsed actual uploaded bytes and rechecked the three native input hashes; those match native report. Same fixture/media intended, actual guest EXE hashes and media attachment receipt not supplied. No direct VM execution or full disk hashing.

## Collection PASS

One monitor, physical 1600x1200, four fresh callers: x64 and x86 aware GDI 144x144, default actually unaware GDI 96x96. 264/264 observations collected, 168 metrics, 96 rectangles. Four exits zero, four awareness-unchanged=1, suite aggregate=0. Both modern exports absent in all callers. Ordered x86/AMD64 observation rows exactly match within each awareness mode (132/132 pairs). All 96 rectangles return TRUE, 256/264 rows preserve sentinel; eight invalid-index rows return 0/error 87.

## Legacy metrics by caller context (single 144 session)

| Metric(s), SM_ prefix | Unaware | Aware |
|---|---:|---:|
| CXSCREEN/CXVIRTUALSCREEN |1067|1600|
| CYSCREEN/CYVIRTUALSCREEN |800|1200|
| XVIRTUALSCREEN/YVIRTUALSCREEN |0|0|
| CMONITORS/MOUSEPRESENT |1|1|
| SWAPBUTTON/CLEANBOOT |0|0|
| CXFRAME/CYFRAME |4|5|
| CXPADDEDBORDER |4|6|
| CXBORDER/CYBORDER |1|1|
| CXEDGE/CYEDGE |2|2|
| CXFIXEDFRAME/CYFIXEDFRAME |3|3|
| CYCAPTION |22|33|
| CYSMCAPTION |27|27|
| CYMENU |20|30|
| CXSIZE |35|53|
| CYSIZE |21|32|
| CXSMSIZE/CYSMSIZE |26|26|
| CXVSCROLL/CYHSCROLL/CXHSCROLL/CYVSCROLL |17|26|
| CXICON/CYICON |32|48|
| CXSMICON/CYSMICON |16|24|
| CXCURSOR/CYCURSOR |48|48|
| CXMIN |194|194|
| CYMIN |55|55|
| CXDOUBLECLK/CYDOUBLECLK |4|4|

19 of 42 metric indices differ by caller awareness (including four screen dimension indices); 23 equal. In particular CYSMCAPTION, CXSMSIZE, CYSMSIZE, CXCURSOR, CYCURSOR, CXMIN and CYMIN return identical values to both callers despite different GDI DPI. This does NOT establish those metrics invariant under system scaling; they may be based on session DPI. Never treat unaware legacy result as a universal 96-DPI baseline.

At same effective DPI compared with native explicit reference, 40/66 complete observation rows exactly match for each aware architecture; 38/66 for each unaware architecture. The four screen dimension rows differ due to resolution, other differences include caption/small caption/buttons/minimum dimensions, plus cursor in unaware case. Differences are expected across OS/settings and do not imply defects. At aware 144 Windows 7 CXSIZE=53 preserves sentinel; native explicit 144=54 preserves sentinel. Do not copy native theme constants.

## Geometry

Using only each caller's legacy metrics, predicted all 96/96 observed rectangle outputs with the following model restricted to the tested style combinations. Let Fx=CXFRAME+CXPADDEDBORDER and Fy=CYFRAME+CXPADDEDBORDER; normal C=CYCAPTION, small S=CYSMCAPTION, M=CYMENU, Ex=CXEDGE, Ey=CYEDGE. Positive expansion (left,top,right,bottom):
- bare/popup: (0,0,0,0)
- border/static-edge/child: (1,1,1,1)
- caption/dialog/overlapped/scrollbars: (Fx,Fy+C,Fx,Fy)
- tool: (Fx,Fy+S,Fx,Fy)
- overlapped-menu: (Fx,Fy+C+M,Fx,Fy)
- client-edge: (Fx+Ex,Fy+C+Ey,Fx+Ex,Fy+Ey)

Normal 320x180 client input: aware (-11,-44,331,191) outer 342x235; unaware (-8,-30,328,188) outer 336x218. Tool: aware (-11,-38,331,191) outer 342x229; unaware (-8,-35,328,188) outer 336x223. Native Win11 tool caption happened to equal normal caption, while Win7 uses the distinct small caption metric in both modes. Model preserves translation for both inputs. This confirms component decomposition for observed styles and contexts, not all style combinations, not actual rendering or arbitrary requested DPI.

## Implementation handoff

Native and legacy collection complete for planned first session. Codex research branch m3/win7-dpi-layout-research not found on GitHub at review time; do not assume completion. Next implement bounded app-local exports only after static research, on separate topic branch based on this evidence. Preserve existing DPI exports, no mutation of awareness/settings, no system patch. Distinguish invariant passthrough, caller-virtualized dimensions, scalable and session-derived metrics; matching effective-DPI shortcuts only when justified per metric, not blanket assumption. Establish source DPI/units for small captions, cursor and minima from documented mechanisms or bounded evidence. Prefer read-only NONCLIENTMETRICS/settings and per-component geometry; explicit unsupported behavior for unresolved cases, no fake native parity. Check both architectures and same-DPI legacy controls, 96/120/144/192 requested values, invalid input and overflow, preserve prior DLL regressions. Use targeted additional diagnostics only if needed (e.g. SPI/LOGFONT plus aware witness or 96 session for nonvirtualized metrics). No full matrix replay or disk hashing for routine work. User reports both VBox VMs boot from ADATA; exact storage provenance and stable mount policy remain separate housekeeping.
