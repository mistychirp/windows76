# PowerShell automatic Matches collision in the DISM mount parser

2026-12-11. [Verified native run-001 and correction](../../reports/2026-12-11-m6-runner-correction.md).

PowerShell variable names are case-insensitive. Scalar -match/-notmatch use the
automatic $Matches hashtable; a local Regex MatchCollection named $matches is
therefore unsafe when the function also uses regex operators. Original runner's
empty-inventory -match replaced its collection; StrictMode then rejected Groups
on the hashtable. Both native DISM inventories actually succeeded/exit0 and said
No mounted images found. The wrapper failed before count assignment, leaving
response count null. Preserve that null receipt; independent raw output is a
separate zero-mount observation, not grounds to rewrite it.

Use separate descriptive collection names ($mountMatches, $cabMatches), and
Regex.IsMatch for a boolean test not requiring captures. Keep empty/single/many
return types explicit: return ,$paths returns one array object even when empty;
without it pipeline enumeration can collapse zero/one results. Restrict field
whitespace to space/tab, not \s across newlines; reject malformed mount labels,
conflicting empty/nonempty output, blank/invalid paths and duplicate aliases.
Only assign observed count after validation. Unknown data cannot mean clean0.

Executable tests must exercise the actual function AST, not reimplement it in
Python or merely assert a variable spelling. The data-only PowerShell test loads
only Require/Read-MountInventory definitions, demonstrates the old automatic
variable collision under StrictMode, covers empty/single/multiple/malformed
inventories and actual array/count types, and audits automatic-variable writes
outside the C# here-string. Host PowerShell unavailable:17 executable cases NOT
RUN here; corrected media includes them for native execution before run-002.
Original native parse/C# compilation does not validate changed source semantics.

VirtualBox7.2.22 live transient export is a distinct console operation; the add
command supports --transient, while modify attempts a machine-write lock and
failed on the running Worker. Do not infer restriction success from an attempted
modify. Verify actual read-only live profiles and host mapping log before copy:
sole fresh export root, writable/transient, forbidden symlink policy,
automount=false, empty point and create_symlinks=false; no servicing active.
Unknown restriction means export BLOCKED, not broader integration or a live-lock
workaround. A final poweroff profile without mappings proves restoration, not
what a failed modification did earlier. M6.2-A remains accepted; no new collector
campaign is needed to correct this owned runner/handoff defect.
