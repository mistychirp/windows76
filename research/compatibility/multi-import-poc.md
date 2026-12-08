# CRT-linked fixture import redirection

The M2.2 proof of concept uses the pinned MinGW CRT startup and ordinary
`main` on x86 and x64. The fixture statically imports IsWow64Process2
with the stock MinGW Kernel32 import library. It calls
GetCurrentProcessId from Kernel32, GetSystemMetrics from User32 and
printf and fflush through msvcrt. The same source builds an untouched
legacy control that exercises the three system DLLs without importing
IsWow64Process2.

The separate `tools/multi-import-fixtures.sha256` file admits exactly
the two CRT-linked originals. The existing `tools/import-fixtures.sha256`
continues to admit the frozen CRT-free pair under the original tool mode.
The multi-import mode selects the unique KERNEL32.dll descriptor and
checks the other descriptors are msvcrt.dll and USER32.dll. The build
generates each architecture's proxy definition from its own allowlisted
original. The two definitions happen to be identical. Their 12 legacy
exports forward to like-named exports in KERNEL32 and their
IsWow64Process2 export forwards to the unchanged w76base implementation.

The rewrite changes the DLL name field in a separate output file. A
static comparison checks all remaining bytes, including the unrelated
descriptors, their names and all lookup and address tables. The importer
also re-enumerates the complete descriptor and symbol lists after the
rewrite. The original PE checksum remains in the output as in M2.1.
This is a fixed-layout experiment for unsigned owned fixtures. Other
layouts, arbitrary DLL search policy, signed files, ordinal and delay
imports, bound imports, and general application compatibility remain
outside the demonstrated scope.

[Build and execution report](../../reports/2026-12-08-m2-multi-import.md)
