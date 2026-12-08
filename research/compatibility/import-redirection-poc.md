# Fixture-only import redirection

The M2 fixture is a CRT-free Windows console executable built independently of
Windows76's DLLs. Its only import descriptor names KERNEL32.dll, with named
imports for ExitProcess, GetCurrentProcess and IsWow64Process2. The x86 import
library binds the stdcall symbols with their argument byte counts while
emitting undecorated PE import names. The same source builds for AMD64 and
i386. The fixture checks the process and native machine values obtained for
its own process.

The offline tool accepts the two exact original.exe inputs in
`tools/import-fixtures.sha256`. It reads PE headers and section-backed
directory RVAs, rejects alternate fixture layouts and verifies the entire
import list against the same-architecture proxy's name and forwarder table.
It verifies the same-architecture w76base.dll exports the destination name.
The original file is opened for reading. The only output is a new
redirected.exe, created exclusively after validation. The rewrite replaces
the equally sized descriptor name string in place in the output bytes.
The descriptor, lookup table, IAT, string terminator and other file bytes
retain their original values. This deliberately leaves the original optional
header checksum in the copy.

The app-local proxy forwards ExitProcess and GetCurrentProcess to KERNEL32
and IsWow64Process2 to w76base. The stock control retains its KERNEL32
descriptor and runs from the same directory as the redirected copy.
The launcher distinguishes a loader entry-point failure from the fixture's
exit codes for API failure (10), wrong process machine (11) and wrong native
machine (12). A successful x64 call must produce 0x0000 and 0x8664. A
successful WOW64 x86 call must produce 0x014c and 0x8664.

The two hashes define the supported executable set. Signed, bound, ordinal,
delay-load, managed and other layout variants are outside the experiment.
Rollback consists of launching the original and setting the disposable
overlay and read-only transfer media aside. Reverting the experiment
requires no guest installation or system-file edits.

[Build and execution report](../../reports/2026-12-08-m2-import-redirection.md)
