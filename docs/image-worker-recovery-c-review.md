# Identity-c review — unresolved gates before servicing

**Historical checkpoint — superseded by [recovery-d acceptance](../reports/2026-12-11-m6-worker-final-acceptance.md). Prior failures remain preserved; M6.2-A now accepted for bounded offline research only.**

2026-12-11. [Exact receipt/lifecycle/security review](../reports/2026-12-11-m6-worker-recovery-review.md).
**M6.2-A BLOCKED; do not prepare or run M6.2-B yet.** Identity-c itself passes;
normal shutdown and full isolation do not. Preserve identity-a/b/c and both
failed lifecycle logs; never rewrite a receipt or replace old evidence.

## What happened

Identity-c ZIP and files verify, environment unchanged from identity-b. However,
the recovery VBox.log again records **GUI close-action poweroff from SUSPENDED**.
It also records bidirectional clipboard/drag-drop being enabled shortly before
that poweroff. Both supplied and read-only current Worker profiles retain those
settings. This is not ambiguous lifecycle evidence that an attestation alone
can override. Network NIC1..8=none and absent shared folders are only partial
isolation success.

## Smallest technical correction — maintainer only

No reinstall/recreation and no new collector version/architecture needed. Do not
repeat collection merely to fix configuration. While **only Windows76-WORKER**
is powered off:

```bash
VBoxManage modifyvm Windows76-WORKER \
  --clipboard-mode disabled --clipboard-file-transfers disabled --drag-and-drop disabled
mkdir -m 700 build/m6/worker-normal-shutdown-d
VBoxManage showvminfo Windows76-WORKER --machinereadable \
  > build/m6/worker-normal-shutdown-d/before.txt
# Check all8NICs none, no shares, clipboard/drag/drop disabled, USB/VRDE off.
VBoxManage startvm Windows76-WORKER --type gui
```

**Do not re-enable clipboard/drag-drop to paste commands.** Type `Stop-Computer`
in elevated Windows PowerShell, or use the guest's Windows Start→Power→Shut down.
Wait for Windows to finish and the VM to stop by itself. Do not click the VM
window close button, select Power Off/Save State, pause or reset. If shutdown
hangs, leave the VM/evidence intact and report what is visible; forced poweroff
cannot be relabeled normal shutdown. A truthful screenshot/observation may help
explain a hang, but does not replace the log.

After guest-initiated shutdown finishes:

```bash
VBoxManage showvminfo Windows76-WORKER --log 0 \
  > build/m6/worker-normal-shutdown-d/VBox.log
VBoxManage showvminfo Windows76-WORKER --machinereadable \
  > build/m6/worker-normal-shutdown-d/worker.txt
# Record the exact guest shutdown action and what was actually observed separately.
```

Return those three small host files (before/current profile and log), with the
truthful observation. No new archive/export share is needed just to establish
normal shutdown; identity-c already verifies. If tools/OS change or a new mount
appears, recollect to a fresh identity-d using the unchanged collector; otherwise
do not repeat downloads/installation/collection merely to generate more artifacts.
Revalidate identities/empty mounts/free space at the eventual servicing preflight.

## Required security/use decision — not implicit consent

Current evidence establishes identity, **not full remediation/current security
support**. Windows10 Pro19045.6456 is October2025 regular-support-final baseline;
ESU/current patch entitlement and remediation are not established. Official ADK
pages describe2026 DISM/WSIM fixes, but reviewed patch targets26100/28000 do not
establish coverage for native runtime19041.3636/ADK19041.5856. Valid signatures and
expected files do not prove those tools immune. No mismatched patch or Win11
fallback is selected.

The maintainer must choose **one** before M6.2-B preparation:

1. **Authorize bounded isolated legacy research despite unresolved patch coverage**,
   with all conditions below; no full security-clearance claim; or
2. **Keep blocked pending a specific applicable-remediation/use review.** No
   automatic reinstall, update, acquisition or new worker is authorized.

Suggested explicit decision text (a proposal to approve/reject, **not approval
already received**):

> I accept the documented unestablished Windows10/ADK patch coverage for this
> disposable Windows76-WORKER legacy-research environment only. I authorize
> M6.2-B preparation after normal-shutdown and restored-isolation gates pass,
> under the conditions below. This does not authorize agent guest execution,
> broaden host access or claim the environment currently secure.

Conditions for that decision:

- Windows76-WORKER only, no accepted laboratory VM/disk attachment or modification;
  no sensitive accounts, secrets, production data or ordinary browsing.
- All8NICs none, clipboard/file transfers/drag-drop disabled, no shared folders,
  passthrough or remote display during servicing. Guest Additions presence is not
  security clearance; use no unnecessary host-integration channel.
- Only exact reviewed lawful original Win7 input and seven hash-pinned packages;
  no arbitrary/downloaded images, third-party plugins or unreviewed XML/answer files.
  WSIM unused, no WinPE add-on or speculative tools needed.
- Native Windows10 DISM by approved absolute path, fixed reviewed operations,
  fresh owned NTFS copy/mount/scratch only. No system/CBS/pending metadata hacking,
  signature bypass or persistent execution-policy weakening.
- Minimum required elevation inside the disposable worker only; temporary export
  access if needed restricted to a new empty directory, removed and checked before
  next servicing. Keep normal process-scoped RemoteSigned only for reviewed owned
  scripts, subject to existing Group Policy; no Bypass/Unrestricted.
- Stop and preserve actual errors/pending/supersedence; no forced restarts or cleanup
  of unrelated mounts. Normal guest shutdown and new lifecycle evidence after use.
- Conditional preparation only now; actual servicing remains maintainer-controlled
  under an explicit run action. No application integration or installation ISO yet.

Risk acceptance is not remediation or proof that isolation eliminates every
hypervisor/host-integration risk. A maintainer decision cannot turn the failed
shutdown/current clipboard settings into PASS: technical gates must also pass.

## Conditional next step

Once technical recovery evidence and explicit security/use disposition are
received, update acceptance and directly prepare the one controlled native-DISM
scratch experiment under the existing M6.1 lock/seven-package contract. No new
infrastructure survey. In this checkpoint **no WIM was extracted, transfer media
built, servicing runner prepared or guest executed**, because mandatory gates
remain unresolved.
