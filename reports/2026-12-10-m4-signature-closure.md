# M4 signature research closure — primary native receipts

2026-12-10. Input SHA-256 `2a60b15da81edd5096343602764fb06e6e0a15545b6bec0c010f910d44cb7557`; supplied as `/home/misty/Windows76-transfer/guest-receipts.tar.gz` (attachment originally named `guest-receipts.tar(1).gz`). Reviewed as untrusted data in memory, no archive extraction or embedded code execution. 358 unique regular entries, bounded names/sizes, gzip/tar readable. Reviewer did not run Windows, change trust stores or install drivers.

Reproduce from trusted checkout:

```bash
sha256sum /home/misty/Windows76-transfer/guest-receipts.tar.gz
python3 -I tools/review-t460p-primary-receipts.py /home/misty/Windows76-transfer/guest-receipts.tar.gz
```

## Independently checked results

| Evidence | Outcome |
|---|---|
| Archive pin and entries | PASS, 358/358 |
| Earlier receipts unchanged | PASS, 91/91. Deterministic reconstruction reproduces accepted 33,581-byte archive SHA-256 `740d94cd0633239366fe53a74763387ba566d11bec30c7add1fb091d28e89e0e` exactly. No need to trust a second newly supplied sidecar. |
| Repeated native trust controls | PASS, 7/7, exact expected positive/negative exits and semantic output reviewed |
| Primary plan, arguments and results | **20/24**, four wrapper failures preserved |
| CAT/INF/SYS kernel-policy scope | **PASS 20/20**: six catalogs, six INF members, eight SYS members, exact catalog pairing, zero reported warnings/errors in each positive result |
| Vendor wrapper Authenticode | **FAIL 0/4** in the observed native trust context; no attempt to repair roots/timestamp trust |
| Module provenance | PASS 32/32 (help + seven controls + 24 primary operations), child/outer exit agreement, complete receipts, no rejections |
| System32 DLL union | PASS 40/40 match the preceding accepted run; same SignTool image pin |
| Payload manifest / plan / CBS / QFE | Byte-identical to preceding accepted run |
| Original aggregate | **`FAIL_OR_BLOCKED`, passed=20, required=24**, bootstrap runner exit 1 retained |

Primary run `run-20261210T215505Z-74c93386edc54266b85dc95d93a87e31`. Expected 24-operation plan matches prior run. Reviewer checked exact `/pa` for wrappers, `/kp` for catalogs/membership, no rejected `/kp + /o` combination. All INF/SYS successes name their intended catalog. Negative unsigned/wrong-catalog/tampered controls retain specific rejection messages. DLL event/hash correspondence is checked, with all module paths scoped to previously accepted native System32 identities and the pinned standalone SignTool. Earlier run’s accepted M2.9 DLL/catalog binding remains the historical foundation, not a new full binary audit.

The first wrapper's stderr reports a timestamp verification error `0x80096005`; other wrapper failures are preserved without a broad certificate investigation. The four failed wrappers are **not** evidence that the twenty extracted driver/catalog members failed. Conversely, those twenty passes do **not** make the wrapper aggregate pass, admit every file in a bundle, demonstrate driver loading, or validate physical hardware.

## Host evidence and limitations

Available preceding accepted host-chain/protected-parent/cold-extraction evidence is recorded in [native controls report](2026-12-10-m4-t460p-signature-native-controls.md). The newly supplied path contains the archive, not fresh `source.txt`, `inventory.tsv`, QEMU exit/argv or normally locked post-primary backing-chain/check receipts. Searched local retained evidence and transfer directory; no matching primary host-session receipt set available for independent review. **Fresh primary host lifecycle/structural evidence BLOCKED**, full parent hashes NOT RUN. Do not infer fresh post-primary shutdown/chain PASS from guest logs or reuse a pre-write check as a new check. No new disk access/VM operation was performed.

This archive’s matching pin, deterministic earlier-archive equality and internally consistent process/semantics establish bounded receipt agreement, not authenticity of an independently acquired VM disk. The guest-reported environment and unchanged servicing lists are not a fresh host authenticity claim.

## Disposition

**CLOSED at bounded native signature research scope.** Preserve scoped driver verification PASS and original aggregate failure simultaneously. Do not continue wrapper trust investigation, general OEM admission or device-by-device package research without a concrete runtime problem. No final physical-driver/installation compatibility claim. M4.1 diagnostics likewise remain bounded and closed.

Maintainer architecture decision supersedes hardware-specific integration planning: core boot/storage/input installation compatibility is a Windows76 track; legacy OEM device drivers normally remain user-installed; modern kernel/driver compatibility is long-term feasibility research. Neither wrapper certificates nor a full T460p driver bundle block the DP0 app-local guest experiment. [Architecture](../docs/architecture.md) · [Integration readiness](../research/integration/developer-preview-0.md)
