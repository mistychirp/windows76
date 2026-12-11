# Identity-c: repeatable identity, unresolved lifecycle and use gates

**Historical checkpoint — superseded by [recovery-d acceptance](../../reports/2026-12-11-m6-worker-final-acceptance.md). Prior failures remain preserved; M6.2-A now accepted for bounded offline research only.**

2026-12-11. [Evidence](../../reports/2026-12-11-m6-worker-recovery-review.md) ·
[Smallest next actions](../../docs/image-worker-recovery-c-review.md)

Identity-c's verified environment is byte-identical to identity-b:
`5af01345503dd149bbc5e91eeb65178b495b7279461bb9c50ecf1ae909da472a`.
All five collector observations PASS; both mount inventories empty; actual free
NTFS83487494144 bytes. No need to change collector/verifier or repeat installation.

But lifecycle failure repeats: the recovery log explicitly records enabling
bidirectional clipboard/drag-drop, pausing and GUI close-action poweroff. Current
and supplied profiles retain those integration settings. Good identity plus
poweroff/no-NIC/no-share status does not imply normal shutdown or full isolation.
No ambiguous lifecycle attestation can override positive forced-poweroff evidence.
Correct configuration without enabling clipboard to paste commands; type guest
Stop-Computer or use Windows shutdown UI and wait. No new collection needed only
to disable integration and demonstrate normal shutdown, unless identities change.

Actual Windows10 build19045.6456 is Microsoft's final regular-support October2025
update, not proof of current ESU coverage. Current ADK notices do not establish
full remediation for actual native3636/ADK5856. Identity/security/use/servicing
readiness are separate gates. A narrowly documented, explicit maintainer legacy
research risk decision may govern bounded offline use, but is not remediation or
permission to waive lifecycle/isolation/security checks. Until technical and use
gates resolve, conditional M6.2-B preparation stays blocked, not silently expanded.
