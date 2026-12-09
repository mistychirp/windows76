# M3.3-A — native DPI layout reference, 144-DPI session

2026-12-10. Source checkpoint ee62a3633318d674b3185669b209c9af6ab5d39e. Maintainer built media and executed run.cmd native 144 on the migrated VirtualBox REFERENCE (7.2.22r175245 host). Reviewer parsed supplied files, did not execute the VM or inspect actual PE binaries.

## Evidence and environment

Supplied files (SHA-256 of exact received bytes):
- w76-layout-native-144-14068.txt: 89612 bytes, eabfc82658236d4b07b1041d45b2c60ece09df9ec0fd5507dbd1b0e0e3da21f5
- dpi-layout-SHA256SUMS.txt: 1115 bytes, 33ea317903593f1c4e76050bd4395cf7e02436b717682479c0337e4209d63626
- reference-inventory.txt: 344 bytes, af812f71567203f1e455d8805f06dd64eca65028b8b25a1930151008f4f29446

Inventory reports ProductName Windows 10 Pro (registry label), DisplayVersion 26H2, CurrentBuild 26300, UBR 9974, BuildLabEx 26100.1.amd64fre.ge_release.240331-1435, matching previous REFERENCE build. One monitor, physical 1884x1898 in all four processes. Aware GDI 144x144, default actual unaware GDI 96x96. User reported migration and successful boot of both VirtualBox guests on ADATA ext4, original QEMU reference retained on HDD. No independent disk conversion verification or full disk hashing performed by reviewer. No changes to guest DPI settings except requested session setup.

Manifest records:
- x86 EXE ba1297126e88d37ecfd47a1482d991fb5cc452ba51647f57aaec37ed552402d5
- AMD64 EXE 3a59c080c6fc0e0271a5a0a91328345d05a6b42ed771d126abd8878193e7d099
- media.iso b699f08f100e079c85148afe3ae4ee3a5cb40bbdf5f050a2e95b8bea7a2a33ec
- source C 7a631775d97991fb2a2543eb6ff448d56f3d815a941fc02a5781bdc33f068b8b
- source CMD 1d29d3e0077d6c1e8e9d6c95e88e34df16fe0d336c980040abcfdc3a4b4c4561
- builder 3f5dc9841c77632d82aaa9233d9c5d9c9e05633cc8a5964e872dc4d2fc5b39a3
Manifest supplied, actual guest file hash checks and independent PE review NOT RUN; build repeat stdout not supplied.

## Collection result

PASS at observation-collection scope: 4/4 process exits 0, both exports found in all four, awareness unchanged, aggregate=0, 330 rows per process, 1320 total (840 metrics, 480 rectangles; 264 legacy and 1056 explicit-DPI). Exact ordered METRIC/RECT rows identical across x86 and AMD64 within each awareness mode (660/660 cross-architecture pairs). All 480 rectangle calls returned TRUE and preserved sentinel. Forty invalid-index observations return zero/error 87. 1264/1320 observations preserve sentinel 0x1234abcd; 16 SM_CXSIZE rows clear LastError to zero. This is native evidence, not pass/fail conformance of an implementation.

Explicit-DPI numerical results across awareness agree except four screen-dimension metrics at all four requested DPIs (16 differences per architecture). Two additional explicit-DPI rows per architecture differ only in LastError (SM_CXSIZE at 96 and 144). All other 246/264 explicit rows per architecture equal exactly. Within each caller all 66 legacy numeric results equal explicit values at caller's effective DPI, with one LastError difference (SM_CXSIZE clears for legacy but preserves for matching explicit DPI). At off-context DPI SM_CXSIZE clears LastError. Preserve this observed distinction in the reference; do not infer general error guarantees from a single session.

## Metric values

Rows below are explicit DPI 96 / 120 / 144 / 192. For paired axes values identical unless specified. 18 of 40 valid metric indices invariant under explicit DPI in this sample, 12 fit round-half-up scaling from the 96 value, 10 do not. Invariance/fit is empirical, not a general contract.

| Metric(s) | 96 | 120 | 144 | 192 |
|---|---:|---:|---:|---:|
| CXSCREEN/CXVIRTUALSCREEN aware |1884|1884|1884|1884|
| CYSCREEN/CYVIRTUALSCREEN aware |1898|1898|1898|1898|
| CXSCREEN/CXVIRTUALSCREEN unaware |1256|1256|1256|1256|
| CYSCREEN/CYVIRTUALSCREEN unaware |1265|1265|1265|1265|
| XVIRTUALSCREEN/YVIRTUALSCREEN |0|0|0|0|
| CMONITORS/MOUSEPRESENT |1|1|1|1|
| SWAPBUTTON/CLEANBOOT |0|0|0|0|
| CXFRAME/CYFRAME |4|4|5|5|
| CXPADDEDBORDER |4|5|6|8|
| CXBORDER/CYBORDER |1|1|1|1|
| CXEDGE/CYEDGE |2|2|2|2|
| CXFIXEDFRAME/CYFIXEDFRAME |3|3|3|3|
| CYCAPTION/CYSMCAPTION |23|29|34|45|
| CYMENU |20|25|30|39|
| CXSIZE |36|46|54|72|
| CYSIZE/CXSMSIZE/CYSMSIZE |22|28|33|44|
| CXVSCROLL/CYHSCROLL/CXHSCROLL/CYVSCROLL |17|21|26|34|
| CXICON/CYICON |32|40|48|64|
| CXSMICON/CYSMICON |16|20|24|32|
| CXCURSOR/CYCURSOR |32|32|48|64|
| CXMIN |136|166|198|258|
| CYMIN |39|47|56|71|
| CXDOUBLECLK/CYDOUBLECLK |4|4|4|4|
| invalid -1 and 32767 |0|0|0|0|

All names above have SM_ prefix except invalid. Caption height fits round(22*dpi/96)+1; menu fits round(19*dpi/96)+1 for four points. These are sample fits, not proof of internal mechanism or general theme behavior. Cursor is quantized in this corpus. Fixed pixel borders must not be blindly scaled. Screen dimensions retain caller virtualization independent of explicit target DPI. Reference: https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-getsystemmetricsfordpi .

## Rectangle observations

All explicit rectangle outputs identical across caller modes and architectures. Both input rectangles preserve translation and client extent (only margins change). Observed nonclient expansion for each style, expressed as positive left/top/right/bottom margins; define F=SM_CXFRAME+SM_CXPADDEDBORDER (8/9/11/13), C=SM_CYCAPTION (23/29/34/45), M=SM_CYMENU (20/25/30/39), E=SM_CXEDGE (2/2/2/2). Horizontal and vertical frame/edge axes happened to agree. All 96 distinct explicit style/input/DPI cases per caller match:
- bare/popup: (0,0,0,0).
- border/static-edge/child: (1,1,1,1).
- caption/dialog/overlapped/tool/scrollbars: (F,F+C,F,F).
- overlapped-menu: (F,F+C+M,F,F).
- client-edge: (F+E,F+C+E,F+E,F+E).

For example overlapped input (0,0,320,180) at 144 -> (-11,-45,331,191), 342x236 outer. At 192 -> (-13,-58,333,193), 346x251 outer. Scrollbar style bits did not change results in tested combination. Tool caption matches normal caption in this theme. Bare style=0 observed, although docs exclude WS_OVERLAPPED; not a broad supported-input claim. See https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-adjustwindowrectexfordpi . No actual CreateWindowEx geometry validation, multiline menu, alternate themes, unusual DPI, invalid pointers, zero DPI or overflow tests yet.

## Next

Same media, GRAPHICS-LAB at 144 DPI: D:\run.cmd legacy 144, expect 264 observation rows if all four callers pass setup. Attach read-only media.iso from the desktop build, use fresh serial log and copy the unique TEMP log to COM1. Record actual resolution and awareness; no need to force exact matching resolution for nonclient comparisons. Retain Win7 Aero metrics rather than importing modern theme constants. First implementation may use separable component arithmetic if legacy evidence supports it. Codex M3.3-B can use this report for static research; do not merge or modify existing w76dpi until legacy reference and research reviewed. No additional Windows 11 session needed at this point. Full disk hashing NOT RUN; guest EXE hashes and PE review pending.