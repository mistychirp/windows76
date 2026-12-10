# M4.2-B.1 — first REFERENCE signature execution

2026-12-10, prepared checkpoint e11a0a3e579455c69f84e8507b1474894c4eb7ae. Maintainer ran the hash-pinned runner in Windows 11 REFERENCE and supplied the complete two receipt directories in a private tar.gz. Reviewer inspected all 24 operation receipts and the synthetic receipts, not the original guest or driver bytes.

Received archive: w76-signature-results.tar.gz, 8386 bytes, SHA-256 569742f9dfae39328a4666663f1186e142f517fc220889ccb9fdaf3ffe55fc56; 125 regular files. Keep the archive and trust-store details private. Receipt manifest SHA-256 89f993dd86c39d87e5dee95e81882835b36075c2488e6489478dae12fdb0bfd3 and operations.tsv SHA-256 801a766d2c7d312d17869aaf46aeeab813ee4612bdd31be90a966c110c08e06a independently recomputed from archive, matching preparation. Runner preflight passed sufficiently to execute all 24. Guest OS 10.0.26300.9974 x64, Windows PowerShell 5.1.26100.9818, SignTool product 10.0.26100.9457 SHA-256 0d0189af3356554a462c2a60d0d59f6006b68d743f5c0cc93c530b083706f075 (receipt, matches pin); started UTC 2026-12-10T10:18:43.5310330Z. Environment note says network isolated, snapshot not recorded; network not independently verified. SDK companion and root-store receipts retained privately.

Initial UNC script execution blocked by execution policy; maintainer copied runner locally, verified hash, then used process-scoped RemoteSigned. Initial main invocation lacked EnvironmentNote and did not execute. Corrected invocation produced the supplied receipts. No permanent policy change, driver or catalog installation reported.

Synthetic Windows CMD control PASS 6/6, deliberate mixed aggregate FAIL 1/5; numeric exits 0,1,2,37 with separate expected stdout/stderr markers, missing executable BLOCKED. Outer selftest exit 0. Main outer exit 1 and raw summary FAIL 4/24. All 24 individual exit files agree with results.tsv.

| Operations | Count | Actual | Interpretation |
|---|---:|---|---|
| 01–04 wrapper /pa /v | 4 | exit 0, Lenovo signer, timestamp verified, zero warnings/errors each | PASS at observed REFERENCE Authenticode scope |
| 05–10 CAT /kp /v /o 2:6.1.7601 | 6 | exit 1, empty stdout, option /o requires /a /ad /ag /as /c | BLOCKED before signature verification |
| 11–16 INF and 17–24 SYS /kp /v /o 2:6.1.7601 /c CAT FILE | 14 | exit 1, empty stdout, option /o incompatible with /pa (despite invocation explicitly using /kp) | BLOCKED before membership/trust verification |

Retain raw FAIL, do not relabel tool results as success. No catalog/member trust rejection established in this run. Four wrapper checks resolve the prior Linux wrapper-trust failures for this REFERENCE context only; offline revocation availability and native Win7 trust not established.

## Next bounded diagnostic

Use same pinned SignTool and immutable payload, fresh receipts. Capture verify /? and test catalog signature /pa /v CAT, catalog kernel-policy /kp /v CAT, explicit INF/SYS /kp /v /c CAT FILE, and explicit target /v /o 2:6.1.7601 /c CAT FILE as separate arms (do not assume target arm is equivalent to /kp). Start with USB xHCI catalog and INF/SYS, then choose supported documented command forms for a corrected runner; preserve both policy distinctions and all failures. Microsoft documentation: https://learn.microsoft.com/en-us/windows-hardware/drivers/devtest/signtool and https://learn.microsoft.com/en-us/windows-hardware/drivers/install/verifying-the-signature-of-a-catalog-file-signed-by-a-commercial-relea . No catalog import, signature bypass, new roots, driver install or network change to make a check pass. Native Win7 trust and dependency closure remain open. No physical deployment or merge. Recovery receipts still pending.
