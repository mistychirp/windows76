# DP0 pre-runtime correction

This checkpoint starts at `665d201e783de25695b54ad17498754b03b2e2c1` on `m5/developer-preview-0`. The installer now closes its hash and file resources through CLR 2.0-compatible methods and derives manifest-relative paths correctly at drive roots. The handoff documents a maintainer-selected, process-scoped `RemoteSigned` option without changing persistent policy. [Maintainer handoff](../docs/developer-preview-0.md)

The existing host verification passed the cleanup source guard, six relative-path cases, sibling-path rejection, the lifecycle regression and the corrected-kit verifier. For publication, the retained kit's manifest pin and all 87 entries were independently checked without rebuilding or rerunning the earlier tests.

```bash
cd build/m5/dp0-kit-preruntime-fix-a
printf '%s  %s\n' 2751cedc1b811a79749b38d32d7358526e5c4006cfff5d38e71b762aa12982a4 SHA256SUMS |
  sha256sum --check
sha256sum --check --strict SHA256SUMS
```

The corrected kit has 88 files including the manifest. The installer and README match their source with the intentional CRLF conversion. The other 85 payload hashes match the original kit's manifest, including the applications, providers and source payloads. The original kit remains preserved.

Windows 7 runtime, optical-drive execution and execution-policy behavior for DP0 remain **NOT RUN**. The next maintainer action is the first integrated DP0 runtime test on a fresh offline M2.9 child using the corrected private kit. [Guest workload](../docs/developer-preview-0.md#3-actual-guest-workload)
