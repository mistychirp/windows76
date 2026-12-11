# M6.2-B.3 — V2 incomplete capture; direct native experiment proposed

2026-12-12; starting `def6e0e`, branch `m6/image-builder`.
Maintainer reports corrected script pins matched; first lifetime-success test
failed. Separate synthetic capture: ExitCode0, TimedOut=False,
OutputLimitExceeded=False, CaptureIncomplete=True,
SuccessfulDescendantsPreserved=False. Child PID file present, captured streams
empty. **No DISM query executed through V2.** No new raw archive supplied/reviewed;
these are maintainer observations. Inherited pipe handles remain an unproven
hypothesis; wrapper runtime correctness remains BLOCKED, not declared fixed.

Decision: decouple direct Windows7 servicing feasibility from wrapper development.
[Single-KB execution handoff](../docs/image-worker-kb3020369-only.md) is for
**separate approval only**, using direct native DISM, leaving restored run-002
untouched and creating independent run-003 from original source. Exact CAB pins,
one Add-Package, baseline/post inventories, exact primary and immediate exits/
complete DISM logs; no next KB/commit/reboot/CBS edit or pending whitelist.

No wrapper code changed, test matrix repeated, ISO rebuilt, guest/VM command
executed or fresh servicing result claimed. M6.2-A unchanged. All prior guest
workspaces, ISOs and archives preserved. Verification here: focused command/pin
review, local-link and whitespace checks only. Native execution **NOT RUN**.
Next: maintainer approval, then the direct experiment; return negative results
as-is. No wrapper regression must pass as a prerequisite to this experiment.
