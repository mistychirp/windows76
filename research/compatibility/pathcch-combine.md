# PathCchCombineEx prototype scope

The third w76path export implements lexical combination on NUL-terminated
UTF-16 inputs. The output capacity is in code units, including the NUL.
The implementation takes the root from the first input for a rooted
second input and takes the second input as the new base when it is fully
qualified. It processes `.` and `..` without removing the root, and
returns a single backslash if the combined text becomes empty. With a
bare drive root it adds the separator. It strips terminal periods and
retains one period after a trailing wildcard. A bounded private buffer
keeps input/output aliasing valid and limits writes to the declared
destination. [Microsoft CombineEx contract](https://learn.microsoft.com/en-us/windows/win32/api/pathcch/nf-pathcch-pathcchcombineex)
· [Microsoft CanonicalizeEx contract](https://learn.microsoft.com/en-us/windows/win32/api/pathcch/nf-pathcch-pathcchcanonicalizeex)

Supported flag values are zero and `PATHCCH_ALLOW_LONG_PATHS`. When the
flag is effective and the normalized absolute DOS or UNC result is too
long for the traditional limit, the prototype emits the appropriate
extended prefix. It preserves supported explicit extended prefixes and
enforces `PATHCCH_MAX_CCH` for both input scans and completed output,
including the NUL. The long-path flag has no effect at capacities of
`MAX_PATH` or less. Unqualified paths that require an extended prefix,
device namespaces and all other flag bits are outside scope. In
particular, the newer force-long-path, suppress-normalization and
ensure-extended-length flags return `E_INVALIDARG`.

The fixture locks down prototype choices where Microsoft leaves details
open. These include same-drive/different-drive relative fragments,
excess parent components, short explicit extended prefixes, preserved
forward slashes and spaces, over-limit conditions, and failure output
state. On a failure with a valid destination and capacity the prototype
clears the first code unit. A NULL destination or invalid capacity is
rejected without writing. Path strings are handled lexically and may
not correspond to valid or accessible filesystem objects. This work
does not establish native parity for ambiguous inputs, actual extended
path access on Windows 7, or CPython binding.

The existing query implementations remain the M2.4 versions. All three
exports are loaded explicitly by owned fixtures. See the [build,
execution and reference procedure](../../reports/2026-12-08-m2-pathcch-combine.md).
