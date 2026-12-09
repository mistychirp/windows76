# M2.9 — REFERENCE update-set verification review

Reviewed maintainer-supplied original verification.json and verification.log on 2026-12-09; verifier checkpoint 4636ae94a282a8ff50d36e89077d10679d81cd4d. No independent execution or package-byte access by the remote reviewer.

| Evidence | Bytes | SHA-256 |
|---|---:|---|
| verification.json | 12072021 | bd372c3fdb507ff39956546be1276c9616c9e89fbd6b60baaf23343b4821a481 |
| verification.log | 514156 | 7c56d812e7f50712c4eface3ecdc25ca29768b463f85835447f71dad96ecac36 |

REFERENCE Windows 11 Pro x64 build 26300, PowerShell 5.1.26100.9818, SignTool 10.0.26100.9457. Tool SHA-256 0d0189af3356554a462c2a60d0d59f6006b68d743f5c0cc93c530b083706f075 matches earlier UCRT verification. Input manifest SHA-256 2ae25ff7bba41f1c61e1bb6ded0cf726e2ca2b1306ab656efd0aedb45c631557 matches the repository manifest. Transcript start 2026-12-08 23:28:29, end 2026-12-09 01:36:58 local guest clock, duration 2:08:29.

All nine expected names/MSU SHA-256 values match the acquisition pins; each MSU Authenticode status is Valid, with Microsoft signer as required by the verifier. Receipt reports PASS for all nine, each with a single servicing CAB and a one-to-one set of catalog/manifest names, exact AMD64 top-level identities, valid SHA-256 strings. Transcript includes nine BEGIN and nine PACKAGE_PASS markers and final UPDATE_VERIFICATION status=PASS packages=9 failed=0.

| KB | CAT/MUM pairs | Top-level identity name | Version | CAB SHA-256 |
|---|---:|---|---|---|
| KB2670838 | 391 | Microsoft-Windows-PlatformUpdate-Win7-SRV08R2-Package-TopLevel | 7.1.7601.16492 | 470b9ab769a46bbd1acc5e352156e2173a57cbbff03ff6f950d0989d9a150fbc |
| KB2999226 | 8 | Package_for_KB2999226 | 6.1.1.7 | 374c2ef24e52c280fbdc3a0671e967a185f617e4b03761e864f5f532ba57e7d2 |
| KB3020369 | 5 | Package_for_KB3020369 | 6.1.1.1 | 8055aee7505334933304c52a7e59dfb475c2745aaed1a8dc2cf55b6428cad4ae |
| KB3125574 | 4734 | Package_for_KB3125574 | 6.1.4.4 | 613d93b612a9920f4bf447505bc6952fb83540eb3b74a195bfb827b043d482a1 |
| KB4474419 | 354 | Package_for_KB4474419 | 6.1.3.2 | 806c8e31d55fa5861b772a42bec7a1880513b5239b516f9914422e3fd512e78f |
| KB4490628 | 6 | Package_for_KB4490628 | 6.1.1.2 | 448866dcd989242459cba6a047eb4b28f24aea341c009b763fa8615941c83bcc |
| KB4534310 | 2190 | Package_for_RollupFix | 7601.24544.1.9 | 082bed52d9b0fea902e8bcaef0896a4f7214255e7d8a2334f191e0f60ff05670 |
| KB4536952 | 6 | Package_for_KB4536952 | 6.1.1.3 | efbba4e47fbca9f356959ddbfd457e9782b993754d9cc3169037b70a5c08194c |
| KB4539601 | 2190 | Package_for_RollupFix | 7601.24546.1.2 | f6dbdf0292c6cbdc223f1f42c164423d75ec08dc157b6c6666d62e269043ce25 |

Totals 9884 CAT and 9884 MUM entries. The script's success path requires 19768 SignTool exit-zero operations, but the transcript contains only 153 detailed successful verification blocks, all within KB2670838; much of the remaining native output is absent/blank. No SignTool errors/warnings observed in captured blocks. Do not equate reported PASS with independent line-by-line evidence for every operation. This is a logging limitation of the original verifier, not evidence that the packages failed signature validation. The reviewed receipt is coherent and MSU signature evidence is present for every input. Accept the script-reported result at that scope; supplemental explicit captured top-level catalog signatures and membership for all nine is pending before servicing gate review. No need to rerun all 19768 operations solely for this supplementary check. Future verifier should capture native output and exit status per command, with resumable results and bounded waits. No individual payload-member verification or separate WSUSSCAN validation was performed.

Keep the original receipts and packages local, unmodified. No servicing approved or performed. Final sequence/applicability and explicit maintainer approval remain gates; KB4539601 is optional separate post-cutoff profile.

## Supplemental top-level review — PASS

Maintainer supplied top-level-verification.log (68072 bytes, SHA-256 da31165d6c485fb5da029745e0aac40e8a1eca92c6f81636edc38d0b019ff67a). All nine expected KB markers passed; 18 successful SignTool verification blocks, 18 zero-warning and 18 zero-error summaries, nine catalog membership records. Both update.cat signature and update.mum membership were explicitly captured per package. This closes the supplemental evidence gate, not the original transcript coverage limitation. Accept authenticity at documented scope. No servicing yet; verify exact local input hashes and receipts before any approved installation.