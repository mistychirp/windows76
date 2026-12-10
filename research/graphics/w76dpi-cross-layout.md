# M3.3-D cross-DPI layout contract

The held-out Aero measurements supply independent Win7 targets at 96, 120, 144 and 192 DPI. This slice uses the values as test oracles. The DLL derives results from live settings. M3.3-C remains the control. [Held-out Win7 targets](../../reports/2026-12-10-m3-w76dpi-layout-heldout.md) · [M3.3-C runtime](../../reports/2026-12-10-m3-w76dpi-layout-runtime.md) · [M3.3-C contract](w76dpi-layout.md)

## Source units and arithmetic

The off-context NCM path requires one monitor, positive equal desktop logical DPI axes, an observed source/target pair drawn from 96/120/144/192 and enabled DWM composition. The source DPI is the caller's GDI view for the verified caller-responsive fields. A default-unaware caller needs an explicit GDI reading of 96. A second source read after `SPI_GETNONCLIENTMETRICS` checks that the context did not change. NCM height and width are pixel settings. Their meanings and units vary by component, including in the observed unaware process. [NONCLIENTMETRICSW](https://learn.microsoft.com/windows/win32/api/winuser/ns-winuser-nonclientmetricsw) · [Legacy system metrics](https://learn.microsoft.com/windows/win32/api/winuser/nf-winuser-getsystemmetrics)

| Cross-context component | Live validation and target reconstruction |
|---|---|
| Horizontal and vertical sizing frame | Validate legacy frame as fixed-frame pixel count plus NCM border. Preserve the fixed term and normalize only the border term. |
| Padded border | Validate NCM padding against the legacy metric and normalize it independently. |
| Normal caption and single-row menu height | Validate the legacy height as NCM height plus one pixel. Normalize the field and add the one-pixel term at target. |
| Normal caption button height | Validate equality with the NCM normal caption height and normalize that field. |
| Scrollbar metrics | Match vertical width and horizontal height to the corresponding NCM fields. Admit both arrow aliases only with square NCM dimensions and individual legacy agreement. Normalize once. |
| Small-caption height | Require an aware process with measured session DPI. Validate NCM small-caption height plus one pixel against the legacy metric. Normalize the height and preserve the one-pixel term. Default-unaware GDI 96 cannot establish the small-caption source session. |

A live component must reconstruct to a **unique integer at 96 DPI** with an exact source round trip under positive half-up rounding. Scale this anchor once to the target. For example, 26 scrollbar pixels at 144 DPI reconstruct to 17 at 96. Target 120 and 192 produce 21 and 34, respectively, in the Win7 corpus. Direct conversion from the already rounded 26 produced 22 and 35. A source value of 35 at 192 has no integer anchor. It is refused even if the NCM and legacy values agree. This is a bounded model of the observed settings, with no inference about their underlying storage units. A custom setting can satisfy the gate and still have a different unrounded source. Read-only snapshots also cannot detect every transient change during a query.

## Geometry and preserved behavior

For off-context captioned rectangles, the existing component decomposition must first reproduce live legacy `AdjustWindowRectEx` at caller DPI on the canonical test rectangle. The target reuses the supported style tuple, with separate horizontal and vertical sizing frame, normalized padding, a normal or small caption, one menu row and the unchanged legacy client-edge pixels where present. No Windows 11 theme values enter this calculation. Checked 64-bit intermediates preserve failure atomicity. A failed gate returns zero or FALSE with error 50. Argument and overflow behavior remains error 87 and 534 respectively. Successful calls preserve LastError.

Same-context queries follow the prior User32 path. Caller-virtualized screen geometry, invariant passthrough, bare and border-only rectangles and the previous icon approximation retain their prior policy. Off-context caption width, small-button dimensions, cursor size and minima remain unsupported. The known caption-width samples cannot all be recovered by nearest rounding of a single anchor. Unaware tool windows continue to refuse when small-caption source DPI cannot be established. Other style tuples, multiline menus, non-Aero off-context extrapolation and additional target DPIs remain outside this slice. Both old DPI query implementations, the four export names and ordinals, and process awareness are preserved.

## Focused validation

The literal corpus stores both NCM components and separately observed realized metrics and rectangle coordinates. The host fixtures run the actual M3.3-C and M3.3-D export implementations against stubbed User32/GDI/DWM using four aware source profiles and the observed unaware views at 144 and 192 DPI. Both versions use the same 504 queries. The guest fixture checks the same four targets, recorded 320 × 180 geometry, and live same-context controls from one chosen session. The aware executable declares awareness through its manifest. The default executable reports actual awareness. Neither changes awareness at runtime. Start with the accepted 144-DPI profile. A focused repeat at 192 DPI is sufficient to check a different normalization direction. [Build and manual instructions](../../reports/2026-12-10-m3-w76dpi-cross-layout.md)
