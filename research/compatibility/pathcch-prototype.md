# PathCch query prototype scope

`w76path.dll` exposes the Microsoft names `PathCchFindExtension` and
`PathCchSkipRoot` with WINAPI calling conventions on both architectures.
The fixture loads the owned DLL explicitly. A successful result either
points into the input UTF-16 buffer or points to its terminating NUL.
The implementation is lexical. It neither looks up filesystem objects nor
normalizes the path or converts its encoding. [Microsoft FindExtension contract](https://learn.microsoft.com/en-us/windows/win32/api/pathcch/nf-pathcch-pathcchfindextension)
· [Microsoft SkipRoot contract](https://learn.microsoft.com/en-us/windows/win32/api/pathcch/nf-pathcch-pathcchskiproot)

FindExtension takes a character count including the NUL, searches the
last component for its last period and returns the NUL when there is no
period. SkipRoot accepts a valid NUL-terminated string with no numeric
buffer size. It recognizes drive prefixes, a single leading backslash,
UNC server/share roots, extended drive and UNC paths, and standard
volume-GUID syntax. It includes a root's trailing separator in the skipped
prefix. Both helpers use the SDK's `PATHCCH_MAX_CCH` bound of 32,768
UTF-16 code units. [Microsoft Windows path naming](https://learn.microsoft.com/en-us/windows/win32/fileio/naming-a-file)
· [Microsoft volume GUID syntax](https://learn.microsoft.com/en-us/windows/win32/fileio/naming-a-volume)

Microsoft's individual API pages specify success outputs and an error
HRESULT for failure. The exact HRESULT and output state for each invalid
input are not described exhaustively. The prototype returns
`E_INVALIDARG` and clears any supplied output on its validation failures.
The suite checks this chosen behavior. Native parity is unverified for
NULL and malformed inputs, bare/drive-relative roots, incomplete UNC
paths, volume-GUID edge cases, the exact length limits, slash handling,
space and trailing-period rules, stream suffixes and device namespaces.
The fixture's extreme-length paths test a string parser bound and do not
assert that the constructed component names can be created on disk.

[Build and execution evidence](../../reports/2026-12-08-m2-pathcch.md)
