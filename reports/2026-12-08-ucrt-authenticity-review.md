# KB2999226 authenticity — reference evidence review

Date: 2026-12-08. Maintainer ran the tracked verifier from checkpoint 642feca on Windows 11 Pro x64, build 26300 (previous inventory 26300.9974). Reviewed the supplied complete console output, not an independently executed signature check. Original verification.log and verification.json remain local and must be transferred to Codex for receipt validation before media creation.

- SignTool product version 10.0.26100.9457; SHA-256 0d0189af3356554a462c2a60d0d59f6006b68d743f5c0cc93c530b083706f075.
- MSU SHA-256 43234d2986ca9b0de75d5183977964d161a8395c3396279ddfc9b20698e5bc34 matched the acquisition pin.
- Get-AuthenticodeSignature returned Valid, Signature verified, Microsoft Corporation signer, thumbprint 3BDA323E552DB1FDE5F4FBEE75D6D5B2B187EEDC.
- Outer extraction returned four files; inner extraction returned 122 files. The verifier reached the final success marker after its inner CAB hash and package identity checks.
- All eight expected catalog signatures and all eight same-stem MUM membership checks succeeded. All sixteen SignTool result blocks report one success, zero warnings and zero errors. The reported Microsoft Windows chains and verified timestamps date to 2015-08-18.
- Final marker: AUTHENTICITY_PASS sha256=43234d2986ca9b0de75d5183977964d161a8395c3396279ddfc9b20698e5bc34 catalogs=8.
- SHA-256 of the supplied pasted console text (not the original transcript file): 83274102660ffbb1a0a75e2f6d2bbe3945bb1999cf8e131c9c06a2b931565c38.

Accept authenticity PASS at the recorded MSU signature and eight CAT/MUM verification scope. This is not a separate verification of each payload member or a Windows 7 applicability test. Preserve normal guest signature/servicing validation. The maintainer's earlier conditional authorization covers this exact KB2999226 AMD64 MSU only. Phase C may proceed after receipt of the actual unmodified verification.log and verification.json and local pin/manifest validation. Do not synthesize the receipt from the pasted console output. Installation, reboot, post-install probes and rescans remain NOT RUN. No extra updates, CPython execution, system binding or merge authorized.

In parallel, transfer the accepted M2.5 binaries (verify hashes against its report) to REFERENCE and run the native/owned differential procedure. Keep that evidence separate from the UCRT receipt and record actual reference build and provider identity.
