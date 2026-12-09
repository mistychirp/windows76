# M3.2-C w76dpi prototype contract

The app-local DLL has two undecorated exports, `UINT WINAPI GetDpiForSystem(void)` and `UINT WINAPI GetDpiForWindow(HWND)`. The source is Windows76-owned. The fixtures adapt the native reference corpus at `1cbbf91` without modifying or merging its branch. The supported Windows 7 model has process-wide unaware and system-aware modes. The foreign-window experiment targets the one-monitor GRAPHICS-LAB profile. [Windows 7 transform evidence](../../reports/2026-12-09-m3-win7-dpi-runtime.md) · [Native reference report at 1cbbf91](https://github.com/mistychirp/windows76/blob/1cbbf91/reports/2026-12-09-m3-dpi-query-reference.md)

| Query or situation | Prototype contract |
|---|---|
| System, unaware caller | Return 96. |
| System, aware caller | Read both desktop GDI logical DPI axes. Return a positive matching value. An unavailable or inconsistent sample returns 0/error 50. |
| Owned HWND | Use the caller's process-wide mode and the corresponding system-query value. Hidden, minimized and child HWNDs in this category do not require geometry. |
| Verified invalid HWND | Return 0/error 87 for NULL or when the public owner and validity checks establish invalidity. A recycled HWND can already refer to a new live window. |
| Foreign HWND, one monitor, independently known effective 96 DPI | Return 96 because both supported target modes yield the same number. The current implementation establishes this case from an aware caller's live GDI sample. |
| Foreign HWND, visible top-level, coherent non-unity transform | Return 96 as a provisional inference of active bitmap scaling. The fixture requires a positive result on the visible unaware peer at 144 DPI. |
| Foreign HWND, identity, failed transform, ambiguous geometry or profile | Return 0/error 50 (`ERROR_NOT_SUPPORTED`). Identity alone gives no awareness evidence. This includes aware foreign peers at 144, hidden/minimized/child/narrow/off-screen peers above 96, and unity observations from an unaware caller whose effective session DPI is unknown. |

All successes restore incoming LastError. The query checks owner thread and PID again before returning; the foreign transform also verifies stable rectangles before and after the samples. These checks reduce ordinary races. They cannot detect all handle reuse or movement that is reversed between observations.

## Session DPI evidence

M3.2-B measured 144 in aware processes and 96 in unaware processes at the same effective 144-DPI session. An aware fixture using live GDI is the reference measurement for either caller mode, with an independent process in the same session and stable display setup. Windows 7 has no established public awareness-independent in-process DPI read in this scope. The DLL never changes process awareness and never starts a helper. It uses no registry DPI values.

The fixture prints both GDI DPI axes, GDI display width and height, primary screen metrics and physical mode dimensions from `EnumDisplaySettingsA`. Compare the two per-axis estimates `96 * physical_mode_axis / caller_screen_axis` against the aware process's GDI DPI and compare GDI resolution with both inputs. A coherent non-unity ratio is a candidate observation of virtualized screen dimensions. Unity can also occur if the caller sees physical dimensions at higher DPI. Mode, remote displays, rounding and virtualization can affect the inputs. The DLL does not promote this ratio to a session DPI source. The 96-DPI M3.2-B awareness mismatch remains a setup failure if it recurs. [GetDeviceCaps](https://learn.microsoft.com/windows/win32/api/wingdi/nf-wingdi-getdevicecaps) · [GetSystemMetrics](https://learn.microsoft.com/windows/win32/api/winuser/nf-winuser-getsystemmetrics)

## Geometry candidate

Gate on one monitor and DWM composition for non-unity inference. Use a visible, non-iconic top-level HWND wholly inside the caller's primary-screen metrics. Start with `GetClientRect` and map its ends to screen coordinates with `ClientToScreen`. Select three interior samples with horizontal and vertical legs. Try each starting coordinate interpretation with the public legacy point converters. Require success in both directions, a round trip within one pixel per axis for every point, and at least 32 logical pixels along each leg. Require positive expansion on both legs with no meaningful shear, agreement within two physical pixels for the same nominal 110–480 DPI slope, and agreement with the observed effective DPI when available. Translations and identity have no expanding slope. Never use a DWM-frame/client width ratio, foreign calibration coordinates, private window state or process memory. [Point conversion contract](https://learn.microsoft.com/windows/win32/api/winuser/nf-winuser-logicaltophysicalpoint)

The slope is evidence of a transform, not a direct mode query. Clipped, occluded, unusual, moved or inaccessible windows can yield insufficient evidence. A valid foreign child can require parent/child overlap handling and is excluded from scaling inference. DPI awareness contexts, per-monitor DPI, and general foreign-HWND parity remain outside this prototype.
