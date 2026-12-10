# M4.2-B.2 — corrected REFERENCE runtime receipt

The maintainer ran the procedure from `781c95be9d916b8b4aaa78b2aaf8cadc47157a3d`. The local archive `m4-t460p-signature-b2-receipts.zip` was 73,814 bytes with 207 ZIP entries. SHA-256 `c40cb652e158c568d34d273c3a217f83208bee73bae0f5d35c9221ad9bb66c7a` and every ZIP CRC matched. The unchanged archive is privately retained under ignored `build/m4/driver-signature-reference-b2/`; the source transfer archive was left intact. The B.1 [FAIL 4/24 evidence](2026-12-10-m4-t460p-signature-reference.md) remains separate.

```bash
python3 -B tools/review-t460p-b2-receipts.py \
  build/m4/driver-signature-reference-b2/m4-t460p-signature-b2-receipts.zip
```

| Evidence | Result |
| --- | --- |
| Transfer manifest and both plan hashes | PASS, all match the [published B.2 pins](2026-12-10-m4-t460p-signature-corrected.md#stage-and-verify-on-the-host) |
| Synthetic control | PASS 7/7, including the intended primary mixed FAIL and target PASS |
| Primary | PASS 24/24 (4 wrappers, 6 catalogs, 6 INF and 8 SYS members) |
| Explicit NT 6.1.7601 membership | PASS 14/14 (6 INF and 8 SYS) |
| Invocation and process receipts | 38/38 expected argument lists, exits zero, one successful verification, zero warnings/errors and empty operation stderr |
| Catalog pairing and member digest | 14/14 exact catalog paths and matching SignTool digests across groups |
| SignTool help | Exit 0, usage in stderr (separate from the 38 operations) |
| Outer verification exit | 0 as reported by the maintainer; the archived top-level summary independently shows both group exits zero |

The receipt reports Windows 11 Pro AMD64 26300.9974, PowerShell 5.1.26100.9818, and SignTool product version 10.0.26100.9457 with M2.9 SHA-256 `0d0189af3356554a462c2a60d0d59f6006b68d743f5c0cc93c530b083706f075`. The start time was `2026-12-10T10:58:04.9788068Z`. The SDK companion and certificate-store thumbprint receipts were present. The maintainer reports disconnected networking. The archived environment note is incomplete and does not identify a snapshot. Network isolation was not independently verified. These limitations apply to the unaltered original archive.

B.2 passes at the documented Windows 11 REFERENCE scope. The native Windows 7 kernel-policy, driver loading, physical compatibility and final driver-admission gates remain open. [B.3 preparation and controls](2026-12-10-m4-t460p-signature-native-preparation.md)
