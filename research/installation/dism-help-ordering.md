# DISM help ordering — M6.2-A.1

2026-12-11. [Evidence/limits](../../reports/2026-12-11-m6-collector-help-fix.md) ·
[Corrected identity-b handoff](../../docs/image-worker-collector-rerun.md)

Maintainer-reported Windows10/ADK2004 native runs show DISM help requires `/?`
as the **last** argument. `/?` followed by owned LogPath/ScratchDir returns87,
although the same tools return full help/exit0 with/? alone. Both native and ADK
help arms failed; mounted inventory and oscdimg help worked. This is a fixed
command-contract ordering defect, not a reason to weaken tool trust or exits.

Collector and independent verifier now require
`/English /LogPath:commands\ID.dism.log /ScratchDir:scratch /?` for both help arms.
Tests enforce final position and reject error87 marked PASS. No signature,
dependency, timeout/output policy or servicing changes. File version and runtime
reported version remain separate observations (native19041.1 vs19041.3636 reported).
Keep identity-a failed evidence unchanged; collect identity-b with new script pin.
Corrected native execution remains NOT RUN; exported receipts not independently
verified in this checkpoint.

Actual current Worker host profile has NICs disabled but clipboard/dragdrop
bidirectional and broad transfer share still enabled. Restore full isolation and
check after temporary acquisition NAT/export; a disabled NIC alone is insufficient.
Process-scoped RemoteSigned is a reported setup action, not persistent policy
permission or a substitute for signature/security review. Collector rerun needs
no Windows/ADK reinstall, VM recreation or new design.
