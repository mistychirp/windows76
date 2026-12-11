# Separating Worker identity, lifecycle, use disposition and servicing

2026-12-11. [Final recovery-d evidence](../../reports/2026-12-11-m6-worker-final-acceptance.md).

Verified identity-c environment bytes remain
`5af01345503dd149bbc5e91eeb65178b495b7279461bb9c50ecf1ae909da472a`.
They establish the recorded OS/tools/dependency observation, not future clean
mounts/free space or current patch coverage. Repeated forced-poweroff evidence
in b/c remained a failure even though collector hashes and all command receipts
were correct. Recovery-d finally records an explicit guest-originated poweroff
request and direct RUNNING→POWERING_OFF→OFF, with all host integration disabled
and no intermediate pause/save/reset. A final poweroff profile alone would not
have sufficed; current profile also exactly matches supplied final bytes.

No agent saw Windows shutdown UI; no exact maintainer click/command is invented.
Host log clocks establish this session; differing initial guest wall-clock text
does not override the direct host-side state sequence. This is not a disk/CBS
structural audit or proof of every guest action.

Explicit maintainer residual-risk acceptance now permits only bounded disposable
offline legacy research, retaining all prior isolation, lawful pinned inputs,
security checks and stop/preserve conditions. It does not establish remediation
or ESU/current OS/ADK support, and grants no automatic servicing, broader access,
accepted lab VM changes, unrelated integration or main merge. No collector rerun
is needed merely to disable clipboard/drag/drop and demonstrate normal shutdown;
actual servicing still needs current preflight identity/signature/no-mount/capacity
checks and an explicit maintainer run action.

For transfer, a nonbootable private data disc may contain only source install.wim,
seven original MSUs, reviewed authenticity receipts and owned metadata/scripts.
This is not reconstruction of the final installation ISO. Stream all files back
from the completed disc and compare bytes/hashes; keep original ISO before/after
hashes and prohibit overwrite. Export is a distinct post-servicing phase: no
shared folder active while servicing. Do not commit proprietary artifacts.

Native expand.exe was not in the historical collector inventory. Its fixed
System32 path/current Microsoft Authenticode/observed hash and stability checks
must be recorded separately rather than inventing an approved historical pin.
Host/static tests, including source-contract checks, are not Windows PowerShell
execution or successful native Windows7 WIM servicing.
