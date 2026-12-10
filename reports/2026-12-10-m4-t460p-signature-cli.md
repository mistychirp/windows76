# M4.2-B.1 — REFERENCE SignTool CLI diagnostic

2026-12-10, follow-up to [first execution](2026-12-10-m4-t460p-signature-reference.md), checkpoint 31b82df9377975ab5020951e6ab5d93f0831a504. Maintainer supplied a PowerShell console transcript from the continuing REFERENCE session. Reviewer read the received text and computed its byte SHA-256: 51fb5431f17129dc7b1a7768a857b63666db9281c18ce4d595e3307a8565e28a (11905 bytes). This is a pin of the received transcript, not the original guest files. No reviewer guest access.

The existing $tool and $media variables were reused. The intended tool is the previously accepted M2.9 SignTool 10.0.26100.9457, and media is the read-only W76DriverSig share. No fresh tool or payload hash receipt, help output, snapshot or network observation appears in this focused transcript. Prior pins remain context, not independently remeasured in this diagnostic.

Paths:
- $usb = Join-Path $media 'payload\usb-xhci'
- $cat = Join-Path $usb 'iusb3xhc.cat'
- $inf = Join-Path $usb 'iusb3xhc.inf'
- $sys = Join-Path $usb 'iusb3xhc.sys'

| Command (after & $tool verify) | Label | Exit | Result |
|---|---|---:|---|
| /pa /v $cat | CAT_AUTHENTICODE | 0 | PASS |
| /kp /v $cat | CAT_KERNEL | 0 | PASS |
| /kp /v /c $cat $inf | INF_KERNEL | 0 | PASS |
| /kp /v /c $cat $sys | SYS_KERNEL | 0 | PASS |
| /v /o 2:6.1.7601 /c $cat $sys | SYS_TARGET_WIN7 | 0 | PASS |

All five report one successful verification, zero warnings and zero errors. All three member operations explicitly report membership in iusb3xhc.cat. Microsoft Windows Hardware Compatibility Publisher chain and timestamp (2017-05-29, as displayed in guest local time) verified. Kernel-policy arms additionally display cross certificate chain. Displayed SHA1 file digests: CAT 9da45d532df828ec9372c28265ef0148f439f09b; INF b4fd8f5cd3425cddd2630fde3b614fbbc283cd80; SYS 0032fb64147cd65d036f259716df50265341a4d5 (SignTool digests, not transfer-manifest SHA-256 values). Separate explicit target-version arm is not a kernel-policy or native Win7 test.

## Disposition and next step

PASS 5/5 for one USB xHCI catalog and its two members, at observed REFERENCE scope. Accepted syntax now demonstrated, resolving the earlier option-parser blocker for these forms. Preserve original aggregate FAIL 4/24 and original artifact pins. The other catalogs and members have not yet been verified using corrected commands.

Prepare a new revision of the runner/payload: retain four wrapper /pa checks and twenty /kp catalog/member checks without /o (24 required operations); separately record 14 explicit target-version member checks (/v /o 2:6.1.7601 /c CAT FILE), with distinct policy labels and aggregate, not a substitute for kernel policy. The latter is observed only on one SYS so far; INF and other files remain to be tested. Preserve immutable prior media, reuse retained bytes, pin new runner/plan/manifest, test argument generation/exit recording and preflight, capture verify /? if possible in next session, and return exact maintainer commands. Avoid repeating downloads or changing host/guest policy. Native Windows 7 trust, SDK loader/dependencies, complete package dependency closure, other device admission and recovery verification remain open. No driver installation or physical deployment. No merge.
