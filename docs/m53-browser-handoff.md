# M5.3-A — unlayered Firefox128 / DP1 browser media

This ISO is browser/workload input only. It contains **no VxKex installer or activation**, no system changes and no patched application. Native browser execution is **NOT RUN** by the preparing agent. Keep guest networking off; no sensitive profile/accounts. Use a standard-user CMD. No elevation, sandbox-disable flags, servicing or updates. Do not reinstall DP0 or repeat its completed update experiment.

## Verify before launching

Example CD drive `D:`; substitute only the actual read-only media drive. Independently compare the host ISO SHA256 with the separately trusted M5.3-A report. Same-media SHA256SUMS identifies files, not a publisher. Browser package is the retained Mozilla128.0 ESR AMD64 en-US build20240703235920 (source4cff37e891cdf778f142fd8005c71b1dd88898b2). Publisher checksum-signature history is recorded in the M3 inventory, not re-established by this wrapper.

```bat
certutil -hashfile D:\M53\firefox\firefox.exe SHA256
certutil -hashfile D:\M53\firefox\xul.dll SHA256
certutil -hashfile D:\M53\m53-browser-workload.html SHA256
```

Require respectively:

```text
43053ab5e6c21320412364cf88e67534bd3460b394f9f038e1d95f52e84a9b8b
3720d5223b63a2f9763dc37e53eb6b7a35a21b825d0bcaf07311f69b8fa5f3cb
371c03df8cfbe5bebfc1748c47273f49053b6795fe67361907898f0a12c60979
```

Record actual guest/disk/snapshot identity, OS/build, offline NIC, display/DPI/DWM and existing DP1 state using trusted existing tools. No new VxKex configuration should be active. Close all Firefox processes. Stop if profile or receipt root exists; preserve it rather than overwrite:

- profile `%LOCALAPPDATA%\Windows76\M53\fx128-dp1-01`
- receipts `C:\W76-M53-DP1-01`

## One short launch/workload

```bat
D:\M53\run-unlayered.cmd
```

The wrapper records hashes, OS string, invocation, stdout/stderr and immediate exit. It creates only fresh profile/receipt directories, refuses an inherited __COMPAT_LAYER override and scopes W76_NPP_DPI clearing to its own process. It does not verify that a machine-level backend is absent: maintainer must establish that precondition. A startup stub can exit before child processes; exit0 **is not workload PASS**. If CMD cannot create receipts/profile, STOP without elevation.

If Firefox fails, record exact error/dialog and whether any browser/child survived; close the dialog, retain launch.txt/launch.exit.txt and stop. Do not patch PE headers, add DLLs, spoof an OS, weaken sandbox/security or install anything to rescue this arm. A Win7 version/loader rejection is a useful result.

If Firefox opens the page:

1. Click Run workload: require PASS, sum500500, sorted alpha,bravo,charlie,delta.
2. Filter delta: one row. Clear filter: four rows.
3. Append M53-SAVED to Unicode text: Edit result PASS. Ctrl+F M53-FIND-128.
4. Save Page As complete HTML under reviewed scratch, close/reopen saved page and rerun. Normal HTML save is not assumed to persist textarea edits; record actual behavior separately.
5. Record actual saved bytes/hash (or missing-file error), rendered/workload result and normal process closure in a fresh `observations.txt` receipt. Keep documents/profile private; share only reviewed text receipts/screenshots without personal paths when possible.

Use the existing approved cold read-only receipt extraction after normal guest shutdown, selecting `W76-M53-DP1-01`. No new RAW disk copy, live mount or agent-operated VM.

Stock-M2.9 and VxKex/deactivation arms are separately managed, **not** modes of this wrapper. Do not run this wrapper under an activated layer and label it unlayered. The VxKex arm needs an independent protected child and explicit machine-servicing approval. Existing DP0 Python/editor and optional w76dpi must remain unchanged.
