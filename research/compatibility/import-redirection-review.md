# Review of the M2 import redirection proof of concept

Review date: 2026-12-08. Reviewed published checkpoint `f7c60bc` on `m2/import-redirection-poc`, including the Python rewriter, fixture, runner, export definitions, build/VM helpers, scope document and execution report. This is a remote source and report review, not an independent build or guest rerun.

## Acceptance

Accept the reported fixture-only result. The original fixture has a single KERNEL32 import descriptor and three named imports. The matching proxy contains only the required forwarders, two to KERNEL32 and one to w76base. The rewriter checks the original against a tracked SHA-256 pin, validates PE architecture and import/export tables, and writes a new file exclusively rather than replacing the original. The same-length substitution preserves other bytes. The runner distinguishes the expected loader failure from fixture exit codes and has a bounded child wait. The report records both architectures and independent overlays, matching serial hashes, clean QEMU exit and post-run input/base integrity. No blocking issue was identified for the deliberately restricted fixture scope.

## Findings before expansion

- Retain the successful frozen fixture and its hash pins. Do not remove the allowlist to turn this tool into a general executable editor. The current rewrite is a whole-descriptor substitution; every symbol in that descriptor must have a valid matching forwarder. The exact length of KERNEL32.dll and w76proxy.dll is an experiment-specific convenience.
- The report lists negative checks, but no dedicated checked-in automated negative-test suite appears in the changed files. Make these repeatable before expanding parser acceptance. In particular test malformed headers, section/RVA bounds, wrong architecture, ordinal/delay imports, changed inputs and existing output. Keep fixture and proxy validation separate.
- Python 3 is invoked from the host, outside the pinned default shell. Pin Python in the Nix environment and record the actual version; do not silently change the original fixture pins if a future toolchain changes output.
- The redirected fixture deliberately retains the original optional-header checksum. Document that as a fixture-only limitation; do not extend the experiment to signed or checksum-sensitive inputs. No signed-file editing.
- The accepted run uses a Unix QMP socket. Factor out repeated lab infrastructure when convenient; preserve manual graphical operation as an optional path. The current report's QMP sendkey helper is documented, but not a tracked reusable script.
- The supplied report supports the stated runtime result; the raw PE and QMP/serial files are not accessible to the remote reviewer. No general app compatibility, API-set handling, delay-load support or transparent loader behavior is established.

## Recommended next checkpoint

M2.2: a second owned, ordinary CRT-linked x86/x64 fixture with multiple import descriptors and a missing API, using a distinct allowlist and explicit per-descriptor mapping. Preserve all non-target descriptors and validate the entire target import set against the proxy. Use the existing IsWow64Process2 implementation unchanged. Generate the proxy for only the verified target symbol set (stock forwarders plus the owned API). Add tracked negative tests and repeat LAB/STAGING with original, redirected and untouched legacy controls. No runtime injection, system DLL replacement, external app modification or generalized support claim.

In parallel or subsequently, add a read-only dependency inventory for exact application packages to select the next API implementations based on actual imports. No external binaries need to be executed in this checkpoint. The M1 VxKex rights/build gate remains open. Experimental merge requires maintainer approval.
