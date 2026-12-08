# M2.9 — updated baseline, acquisition and authenticity gate

The maintainer downloaded nine AMD64 MSUs and reported their filenames and SHA-256 values on 2026-12-08. The pinned inputs are in [updated-baseline-inputs.json](updated-baseline-inputs.json). Except for previously reviewed KB2999226, these are observed identity pins, not authenticated package hashes. Package acquisition pages are in the manifest.

This independent topic branch starts at 41080a6, preserving M2.8 failure and diagnostic plan. No additional Windows servicing is authorized by the download or verification step.

## Reference verification

Use the existing Windows 11 REFERENCE VM and previously pinned x64 SignTool. Copy the nine MSUs to a local scratch directory via the dedicated RDP drive. Run the new verifier with the manifest and a fresh output directory. It checks each MSU's exact SHA-256 and trusted Microsoft Authenticode signature, extracts the outer CAB containers and only CAT/MUM metadata from servicing CABs, checks every extracted CAT signature and each extracted MUM's same-stem signed catalog membership, and records the top-level AMD64 servicing identity and hashes. The outer WSUSSCAN CAB is not separately examined. The procedure does not verify each individual payload member separately; MSU signature covers the package. Unexpected package layout or verification failure is a review gate, not permission to skip checks. Keep transcript and receipt; never install a failed or unreviewed set.

```powershell
$tool = "${env:ProgramFiles(x86)}\Windows Kits\10\bin\10.0.26100.0\x64\signtool.exe"
.\verify-update-set.ps1 -Packages .\updates -Manifest .\updated-baseline-inputs.json -SignTool $tool -Output .\verification
```

Script authored remotely, Windows execution NOT RUN. The extracted CABs and metadata remain in the output tree for review; do not commit them. No full guest RAW/NTFS scratch is needed.

## Proposed servicing profile (not authorized yet)

Start independent disposable overlays from frozen M0, not from either failed CPython child. Preserve existing UCRT parents. Candidate ordering: KB3020369, KB3125574-v4, KB2670838 (subject to applicability/supersedence review), KB4490628, KB4474419-v3, reboot, KB4536952, KB4534310. KB2999226 is retained as a known input; assess whether necessary after rollups, verify actual UCRT exports and package state. KB4539601 is an optional post-cutoff preview profile, not a required second rollup. Final sequence and applicability need review before installation. Use one update at a time, record actual WUSA/DISM state and reboot boundaries; do not treat not-applicable as success without explanation. Verify secure loader flags and stock regressions, rerun inventories and CPython controls after separate authorization. No network-enabled Windows 7, no ESU bypass, no main merge.

Official references: [Convenience Rollup](https://support.microsoft.com/en-us/topic/convenience-rollup-update-for-windows-7-sp1-and-windows-server-2008-r2-sp1-da9b2435-2a1c-e7fa-43f5-6bfb34767d65), [January rollup](https://support.microsoft.com/en-gb/servicing/os/windows-7/2020/01/january-14-2020-kb4534310-monthly-rollup), [January 31 preview](https://support.microsoft.com/en-us/servicing/os/windows-7/2020/01/january-31-2020-kb4539601-preview-of-monthly-rollup), [SignTool](https://learn.microsoft.com/en-us/windows/win32/seccrypto/using-signtool-to-verify-a-file-signature).

The selected packages are a pragmatic research profile, not a comprehensive or security-supported Windows 7 installation. Keep the pristine historical baseline immutable.
