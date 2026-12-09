# M3.2-B — Windows 7 foreign-window DPI awareness

Starting checkpoint `45003e0` on `m3/dpi-query-reference`. Target profile
is updated Windows 7 SP1 AMD64 with WOW64 and the single-monitor Aero
configuration already characterized by the maintainer. The static files
below come from the earlier January 2020 UPDATED-LAB cold collection.
The previous GRAPHICS-LAB measurements are separate guest evidence.
[M3.1 graphics observations](../../reports/2026-12-09-m3-graphics-dpi-baseline.md) ·
[M3.2-A native reference plan](dpi-query-reference-plan.md)

**Finding.** The two Windows 7 point converters use state associated
with the target HWND in the window manager. They are promising
observation tools for foreign windows. The inspected interfaces do
not establish a direct, supported foreign HWND awareness query.
Identity, failure, and missing evidence must remain distinguishable.
M3.2-B Windows runtime evidence is **NOT RUN**.

## Documented contracts

| Interface | Contract and consequence |
|---|---|
| `BOOL WINAPI IsProcessDPIAware(void)` | Reports the current process. The result is a Boolean, with no target process or window argument. `SetProcessDPIAware` is suitable for the owned system-aware control before GUI creation. [IsProcessDPIAware](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-isprocessdpiaware) · [SetProcessDPIAware](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-setprocessdpiaware) |
| `BOOL WINAPI LogicalToPhysicalPoint(HWND, LPPOINT)` and the inverse | Use the transform associated with the supplied HWND. Use appropriate screen-space coordinates in the client area, and use points inside parent/child overlap for children. Hidden or zero-sized windows can fail. The two Learn pages show a BOOL declaration and success conditions in the remarks. Record the actual BOOL, point, and LastError independently. [LogicalToPhysicalPoint](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-logicaltophysicalpoint) · [PhysicalToLogicalPoint](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-physicaltologicalpoint) |
| `DWORD WINAPI GetWindowThreadProcessId(HWND, LPDWORD)` | Supplies owner identity, not awareness. PID continuity checks catch ordinary stale-window races. A PID match cannot prove that the window was never destroyed and reused. [GetWindowThreadProcessId](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-getwindowthreadprocessid) |
| `GetWindowRect` and `DwmGetWindowAttribute` | `GetWindowRect` is DPI-virtualized and can include invisible resize borders. `DWMWA_EXTENDED_FRAME_BOUNDS` is in screen space without DPI adjustment and describes the visible frame. Their raw width ratio is an unreliable awareness flag. [GetWindowRect](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-getwindowrect) · [DwmGetWindowAttribute](https://learn.microsoft.com/en-us/windows/win32/api/dwmapi/nf-dwmapi-dwmgetwindowattribute) |
| `HRESULT WINAPI GetProcessDpiAwareness(HANDLE, PROCESS_DPI_AWARENESS *)` | Shcore process query starts at Windows 8.1. It can fail for insufficient rights. It is distinct from later per-window or per-thread state. [GetProcessDpiAwareness](https://learn.microsoft.com/en-us/windows/win32/api/shellscalingapi/nf-shellscalingapi-getprocessdpiawareness) |
| `UINT WINAPI GetDpiForSystem(void)` and `UINT WINAPI GetDpiForWindow(HWND)` | Modern `GetDpiForSystem` uses caller context. Modern `GetDpiForWindow` uses the HWND's awareness and returns zero for invalid HWND. For unaware windows it returns 96, for system-aware windows system DPI, and for per-monitor-aware windows monitor DPI. First characterize native LastError separately in M3.2-A. [GetDpiForSystem](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-getdpiforsystem) · [GetDpiForWindow](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-getdpiforwindow) |

## Windows 7 static findings

Inspected the existing M2.9 LAB module files and catalogs under
`build/m2/updated-baseline/lab/`. There is no Shcore catalog module.
Both User32 architectures export the point converters, the process
Boolean, and the window owner lookup. The queried newer names
`GetProcessDpiAwarenessInternal`, `GetProcessUIContextInformation`,
`GetDpiAwarenessContextForProcess`, `GetWindowDpiAwarenessContext`,
`GetDpiForWindow`, and `GetDpiForSystem` are absent from both User32
export tables. `GetWindowCompositionAttribute` is present and
documented as a DWM attribute read on Windows 7. No documented
awareness attribute was identified. The separate `GetWindowCompositionInfo`
entry is also present. The inspected native worker reads data from a
top-level window's compositor property, without establishing an
awareness-query contract. [M2.9 catalog provenance](../../reports/2026-12-09-m2-updated-baseline.md) ·
[GetWindowCompositionAttribute](https://learn.microsoft.com/en-us/windows/win32/dwm/getwindowcompositionattribute)

- In native User32 the two point exports are Win32k service stubs.
  The WOW64 exports take the two stack arguments and dispatch through
  the WOW64 transition. No DPI arithmetic was found in the four export
  bodies. In both architectures `IsProcessDPIAware` is a read of
  User32-local state. The AMD64 public symbols name it `gfDPIAware`.
  The native setter's Win32k service also sets a flag on the current
  Win32 process. These are implementation observations for the
  collected binaries.
- The AMD64 Win32k point entry points validate the HWND and copy an
  eight-byte point locally. They call the corresponding worker and
  write the result back on the success path. The workers inspect
  state reached through the target window, examine rectangle bounds
  and follow parent links where applicable. The transformed path
  uses `BuildVertexList`. The inverse worker also calls
  `DCEInverseTransform` and `DCEHitTestWindow`. Paths can return an
  unchanged point or fail. This explains why a single point or a
  fixed system-DPI multiplier is an inadequate model. The observed
  branching establishes target state and transform use. It does
  not establish a portable layout or a guaranteed classification
  rule for all windows.
- The inspected `NtUserQueryWindow` dispatch validates an HWND and
  contains selectors for owner and other window state. No direct DPI
  selector was identified in that binary. It is a private service.
  Use the documented User32 owner lookup for this experiment.
- `NtQueryInformationProcess` is exported by both Ntdlls.
  `ProcessBasicInformation` supplies process identity and other
  basic data. It has no awareness member. Modern phnt identifies
  `ProcessWindowInformation` as a variable-length flags/title
  structure. Its name alone gives no basis for treating it as a DPI
  query. WOW64-specific query helpers likewise expose no verified
  awareness contract in this investigation. The diagnostic only
  queries the SDK-defined basic structure. It does not follow the
  returned PEB pointer or attempt undocumented information classes.
  [Microsoft NtQueryInformationProcess](https://learn.microsoft.com/en-us/windows/win32/api/winternl/nf-winternl-ntqueryinformationprocess) ·
  [Pinned phnt definitions](https://github.com/winsiderss/systeminformer/blob/35c940a80a5cefa829c0b5d26d547a3d43ef741c/phnt/include/ntpsapi.h#L1101)

### Static provenance and reproducibility

| File from the existing January 2020 collection | SHA-256 |
|---|---|
| System32 User32 | `fb623ec2dc2aa5dce89105af6a1754528be8632cd13e9332e914de4ddb2e780e` |
| SysWOW64 User32 | `317549ed4da39d58a232b4ce1fa884c0f0f5e8c697b769ec9f45d50d10213905` |
| System32 Ntdll | `f98726e200a163d4016355b1b2372cc8081f8a73eea0361f47b39884514b6910` |
| SysWOW64 Ntdll | `cd4f6584ce1946c8462e2a2714dcf3f086febee72cf0db63c6fb1e2a60471c1e` |
| System32 Win32k | `328ed60a1f9760bfd526248f6d86d4529ce37932b66bbc5f6c716ae71cb2ac4c` |

Used the Microsoft public symbols retrieved by each AMD64 binary's
RSDS key. Confirmed GUID and DBI age 2 and applied OMAP-from-source to
the public symbol addresses. The PDB information-stream ages are
different (User32 3, Win32k 4). User32 symbol addresses for
`LogicalToPhysicalPoint`, `PhysicalToLogicalPoint` and
`IsProcessDPIAware` independently align with their PE exports.
Win32k's two service bodies call the mapped workers. The PDB SHA-256
values are `a4a751af8c1d4f215888fab473bec842b278a2848f9025769115357c78e14595`
(User32) and `38155a1ddc244c2ce728c610627ef32e6e255b438d547fe975adf387025be680`
(Win32k). Local disassembly and public-symbol output are ignored under
`build/m3/win7-dpi-static/`. No proprietary binary, disassembly, or
upstream source is included in Git.
[User32 public symbols](https://msdl.microsoft.com/download/symbols/user32.pdb/864BE05EE2ED481188D39516639D83872/user32.pdb) ·
[Win32k public symbols](https://msdl.microsoft.com/download/symbols/win32k.pdb/EDC3ED4CBCC443FE87870CA659312CC72/win32k.pdb)

To inspect the same local images, use the hashes above,
`objdump -p` for the PE directories and `objdump -d` with addresses
computed as image base plus RVA. For the inspected AMD64 Win32k, the
image base is `fffff97fff000000`. The entry RVAs are `ed0b0` and
`ed170`, the worker RVAs `13d42c` and `13d5e0`, and the native HWND
query RVA `861bc`. The corresponding User32 point export RVAs are
`28ae0` and `28af0` on AMD64 and `30d60` and `310d8` on WOW64.
These are analysis addresses for these files only.

## Independent source comparisons

- **VxKex i486.** Its fallback `GetDpiForWindow` validates the HWND
  and returns a system query. Its context and process fallbacks
  classify foreign targets as unaware. **NEXT** first tries native
  `GetDpiForWindow`, then Shcore monitor DPI, then its system query.
  Its fallback process-awareness path also defaults foreign
  processes to unaware. These choices do not measure foreign
  Windows 7 awareness. The repository's rights and provenance
  concerns still apply. [Pinned i486 scaling source](https://github.com/i486/VxKex/blob/c8cc15d1ca1c4bbe64b67395a56f383ddda59b5d/01-Extended%20DLLs/KxUser/scaling.c) ·
  [Pinned NEXT scaling source](https://github.com/YuZhouRen86/VxKex-NEXT/blob/406b0f87b8533b76015f8c93037571307c5185ef/01-Extended%20DLLs/KxUser/scaling.c) ·
  [License and provenance inventory](../compatibility/README.md)
- **Wine 10.0.** The legacy point converter bodies return success
  unchanged. Wine's separate modern window queries obtain foreign
  DPI context from Wine's own server. The process-context
  implementation at this revision only supports its current-process
  case. These LGPL-2.1-or-later files demonstrate the benefit of an
  authoritative provider and the risk of assuming a successful
  identity transform carries awareness information.
  [Window queries](https://github.com/wine-mirror/wine/blob/b073859675060c9211fcbccfd90e4e87520dc2c2/dlls/win32u/window.c#L858) ·
  [Legacy converters](https://github.com/wine-mirror/wine/blob/b073859675060c9211fcbccfd90e4e87520dc2c2/dlls/user32/sysparams.c#L1043) ·
  [Process query](https://github.com/wine-mirror/wine/blob/b073859675060c9211fcbccfd90e4e87520dc2c2/dlls/win32u/sysparams.c#L6870)
- **ReactOS.** The pinned `dpi.c` labels its process query and
  redirectable DPI APIs as stubs. Its legacy forward converter
  returns success without moving the point. Separate Wine-derived
  wrappers reference ReactOS-specific NtUser entries for the modern
  queries. Neither supplies a Windows 7 ABI. The files are
  LGPL-2.1-or-later references. [DPI stubs](https://github.com/reactos/reactos/blob/e1774fe3d56d1bc0cfdf80c734ec841fac366c3b/win32ss/user/user32_vista/dpi.c) ·
  [Wine-derived wrappers](https://github.com/reactos/reactos/blob/e1774fe3d56d1bc0cfdf80c734ec841fac366c3b/win32ss/user/user32_vista/wine/win.c#L628)
- **System Informer.** Its separate process query dynamically resolves
  modern User32 at this pin, with `GetProcessDpiAwarenessInternal` as
  a fallback. It can report failure when neither path resolves. The
  separate UI context query is gated to Windows 8 and later.
  [Pinned source](https://github.com/winsiderss/systeminformer/blob/35c940a80a5cefa829c0b5d26d547a3d43ef741c/phlib/guisup.c#L5860)

## Candidate evaluation and implementation boundary

| Case | Expected useful evidence | Limitation |
|---|---|---|
| Own process, top-level and child | Compare declared mode, actual `IsProcessDPIAware`, GDI DPI and measured transforms. | Supported scope is two process-wide modes on one desktop. Matching child inputs must be in the overlap region. |
| Foreign same architecture and cross-architecture | A non-identity slope on two interior samples, with consistent inverse points, demonstrates the active transform for that window. Compare to the owner's known mode and repeat under both caller modes. | Owner-supplied sample points are a fixture control. An arbitrary caller cannot assume it knows the target's logical space. Identity can result from unity DPI, inactive transformation, geometry or compositor state. |
| Invalid, null, destroyed, and out-of-client | Record failure, still-current LastError and output separately. Retain the former HWND only for the immediate owned destruction case. | A reused HWND is a new object. A failed conversion is not evidence that the window is system-aware. |
| Access denied | Compare restricted process-handle NTSTATUS and independent HWND calls. An elevated owned peer can exercise naturally denied opens under a standard observer. | Process rights and USER desktop/window visibility are distinct. Denied process opens do not determine the DPI result. [Process security and access rights](https://learn.microsoft.com/en-us/windows/win32/procthread/process-security-and-access-rights) |

A later implementation should first use process-local awareness and
verified system DPI for the documented single-desktop own-process
cases. At a known 96 DPI, both supported modes have the same numeric
window result even when awareness is unknown. For foreign windows at
higher DPI, require verified evidence within a narrow profile, and
allow an internal unknown result. Do not equate any failure, identity
mapping, or missing handle right with an awareness mode. Leave
arbitrary foreign windows outside the first compatibility claim if the
manual matrix cannot establish a dependable discriminator. A
symbol-pinned read of foreign User32 data would require process memory
access, verified module mapping, and WOW64-specific handling, and still
would not be a public HWND query. Reading kernel state, probing private
service selectors, and changing DPI awareness as a side effect of a
query are outside this design.

Use undecorated exports and normal `WINAPI` for any later public DLL.
Return unsigned 32-bit DPI values. Keep `HWND` and pointers native-width
and `POINT` as two signed 32-bit `LONG` values. The probe exchanges the
low 32 bits of HWNDs and sign-extends at the native call boundary.
`NtQueryInformationProcess` uses `NTAPI`, signed 32-bit `NTSTATUS`,
`ULONG` lengths, and the caller's pointer-width basic structure. It has
no documented Win32 LastError substitute. DWM returns HRESULT.
[Cross-architecture HWND representation](https://learn.microsoft.com/en-us/windows/win32/winprog64/interprocess-communication)

## Owned manual probe

```bash
nix develop --offline .#default --command bash tools/build-win7-dpi-internals.sh
sha256sum --check build/m3/win7-dpi-internals/SHA256SUMS
```

MinGW GCC 16.2.0 built both architectures twice. Repeat comparison and
PE validation **PASS**. The executables target subsystem 6.1 and have
no manifest or delay imports. All 90 x86 and 88 AMD64 direct named
imports are present in the corresponding January catalog. Dependencies
are Dwmapi, Gdi32, Kernel32, Msvcrt, and User32. The probe resolves the
one Ntdll function by name. No newer DPI export is a static dependency.

| Transfer file under `build/m3/win7-dpi-internals/media/` | SHA-256 |
|---|---|
| `x86/dpi-internals.exe` | `c8f2ea8d84cd80a495e40cea2a2ea307cebb387aa3bbaaa34be2c4bcc7732de2` |
| `x64/dpi-internals.exe` | `94b4d82d0e24ec149b22d8d098c0a903ecd1efce3927d9c0bfffc8ffd4800f9c` |

Maintainer procedure for a subsequent local Windows 7 console session.
Use owned executables, a stable resolution, one monitor and Aero on.
Keep console windows clear of the test window and record OS profile,
DPI, architecture, process integrity and media hashes. At 96 DPI
(100%) run the commands below, then repeat at 144 DPI (150%) using the
normal supported Display setting and requested sign-out/in. Use no
AppCompat override. If an `ENV` line disagrees with the intended mode,
record the setup failure and retain its output.

```bat
cd /d C:\Windows76\dpi-internals
ver
certutil -hashfile x86\dpi-internals.exe SHA256
certutil -hashfile x64\dpi-internals.exe SHA256
set "SCALE=96"
for %A in (x64 x86) do @for %M in (unaware aware) do @%A\dpi-internals.exe self %M > "%TEMP%\w76-dpi-%SCALE%-self-%A-%M.txt" 2>&1
```

Use a second console for each target, with `TA=x64` or `x86` and
`TM=unaware` or `aware`. Keep the target stationary and live. Its
window closes after five minutes or on ordinary close. An observer
running within the same desktop can wait for the two `READY` rows.
Use the target variables matching the owner console in the observer.

```bat
cd /d C:\Windows76\dpi-internals
set "SCALE=96"
set "TA=x64"
set "TM=unaware"
%TA%\dpi-internals.exe owner %TM% > "%TEMP%\w76-dpi-%SCALE%-owner-%TA%-%TM%.txt" 2>&1
```

```bat
cd /d C:\Windows76\dpi-internals
set "SCALE=96"
set "TA=x64"
set "TM=unaware"
findstr /b /c:"READY " "%TEMP%\w76-dpi-%SCALE%-owner-%TA%-%TM%.txt"
for /f "tokens=1,2,*" %J in ('findstr /b /c:"READY " "%TEMP%\w76-dpi-%SCALE%-owner-%TA%-%TM%.txt"') do @for %A in (x64 x86) do @for %M in (unaware aware) do @%A\dpi-internals.exe inspect %M %L > "%TEMP%\w76-dpi-%SCALE%-%TA%-%TM%-%K-%A-%M.txt" 2>&1
```

In that interactive CMD command, `%J` receives `READY`, `%K` its
top/child tag and `%L` the HWND, PID and four point pairs. Use
`%%` loop variables if saving the command in a batch file. Run all four
target combinations at each scale. Use `set "SCALE=144"` in each
console for the 150% repeat. For a single retry, paste the text
after `READY top` or `READY child` as the arguments to
`x64\dpi-internals.exe inspect aware` (or the chosen observer), then
run `echo %errorlevel%`. If a child lacks a `READY` row, preserve the
calibration failure and do not invent points. Status 1 denotes invalid
setup or mismatched ownership, with same-process calibration failure
also returned as 1. Mismatching APIs are logged as observations, so
observer exit 0 only proves that the owner checks agreed, not that a
classification passed.

For the access test, repeat one owned target and both observers with a
normal UAC-elevated owner on the same desktop and a standard observer.
Use distinct log filenames so the regular matrix is preserved. If
`OpenProcess` succeeds across integrity levels, record that actual
result. The probe separately opens a handle with only `SYNCHRONIZE`
and logs its attempt at the basic process query. Keep both the Win32
open result and NTSTATUS. Null/destroyed same-process cases are already
included in `self`.

Compare the deltas of the two L2P points on both axes against the
100% control and compare P2L against the corresponding owner samples.
At 144 DPI the working hypothesis is that a visible, virtualized
unaware HWND gives approximately 3:2 deltas, while an aware HWND
can yield identity. Rounding tolerances, fixed points, failure codes,
child support, integrity boundaries, and caller dependence are
observations to retain. The two calibrating positions differ by
96 horizontal and 64 vertical logical units. Record successful
identity, successful non-identity, and failure as distinct results.

**Status.** Static analysis, repeat builds and import presence **PASS**.
All newly proposed Windows 7 foreign-HWND tests and the access-denied
matrix **NOT RUN**. The earlier M3.1 same-process observations remain
accepted at their original scope. M3.2-A Windows 11 evidence is
maintainer-operated and separate. No VM actions or full disk hash
audit were performed for M3.2-B.
