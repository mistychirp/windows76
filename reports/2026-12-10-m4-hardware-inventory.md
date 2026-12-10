# M4.2-A — physical hardware inventory preparation

Date: 2026-12-10. Topic: `m4/hardware-inventory`, starting commit `ab6bbeafb1d904ebf3f19777f615f125f88b9e20`. Target: preliminary ThinkPad T460p (i7-6700HQ, HD 530/940MX) and desktop (Ryzen 5 3600, B450M Steel Legend, RX 5700 XT, 32 GB). Specifications supplied by the maintainer, not independently collected. [Procedure, official-source matrix and recovery plan](../research/graphics/hardware-inventory.md)

## Changes and evidence

- Added allowlisted Python 3 Linux inventory with no root, network access or device changes. Output is a fresh private directory, JSON plus SHA-256 receipt. PCI/USB IDs/subsystems/revisions, Linux drivers, storage model/capacity, CPU/RAM, ACPI IDs, audio codec IDs, DRM modes and firmware version/current boot mode are included. Serial numbers, UUIDs, MAC/IP, filesystem data and raw EDID are not collected.
- Added synthetic fixtures testing identifier collection, omission of serial/EDID canaries, unknown/unavailable fields, missing-command status, and refusal of an existing output directory before collection. The tests do not inventory this host.
- Prepared official-source candidate matrix separating documented OS/product support from INF matching, package provenance/signatures and runtime compatibility. All acquired-package/INF/signature/runtime checks are NOT RUN. Vendor-page retrieval limits are explicit: AMD/ASRock full-page requests timed out and Lenovo returned HTTP 403; candidate facts come from official-site search results, not acquired packages.
- Recommended T460p only as the stronger provisional inventory candidate based on Lenovo's historical Win7 x64 offering, subject to exact IDs/OEM Optimus pairing. Desktop RX 5700 XT Win7 driver availability does not establish Ryzen 3600/B450 platform compatibility. Unknown storage/USB/firmware devices block a complete assessment.
- Wrote separate Setup/WinPE and installed-OS gates, T0–T3/recovery/approval prerequisites, dedicated spare-disk isolation and rollback proposal; reuse M0 smoke and M4 owned fixtures. No modified ISO or deployment commands prepared.

## Local verification

From the topic checkout:

```bash
python3 -I tools/test-hardware-inventory.py
python3 -I tools/hardware-inventory.py --help
python3 -I - <<'PY'
import ast
from pathlib import Path
for name in ('tools/hardware-inventory.py', 'tools/test-hardware-inventory.py'):
    ast.parse(Path(name).read_text())
    print(name + ': syntax PASS')
PY
git diff --check
```

| Check | Outcome |
|---|---|
| Synthetic tests | PASS, 4/4; includes existing-directory no-overwrite and privacy canaries |
| CLI help / AST syntax | PASS |
| Documentation paths and whitespace | PASS |
| Actual inventory on either prospective machine | NOT RUN; awaiting maintainer |
| Exact hardware-ID driver matrix | BLOCKED on inventory |
| Candidate downloads, package hashes, INF matching, EULA/signature verification | NOT RUN |
| New T1–T3 Windows execution / T4 physical execution | NOT RUN |
| Disk structural checks / full disk hashing | NOT RUN; no VM or protected disk accessed |

Test PASS applies to synthetic data only, not complete coverage of both machines or proof that every sysfs attribute/tool exists. No claim of physical Windows 7 support. Linux collection can identify devices but cannot validate Windows firmware/boot/driver behavior.

## Handoff / stop point

Maintainer: run the documented collector once per corresponding machine, review JSON privately, and supply only sanitized output/checksums plus firmware/recovery/spare-disk facts. No host inventory was collected by the agent. The repository flake/toolchain is unchanged. No driver or Windows payload downloaded, no VM launched, no host configuration/firmware/disk changes, no installation and no experimental merge. Required next: exact-ID research and package admission after inventory, then separate explicit approval for any physical work. M4.1 remains closed at bounded scope; prior M1–M3 gates remain unchanged. Generated inventories and proprietary packages must stay out of Git.
