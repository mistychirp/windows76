# M4.2-A — received physical hardware inventories

2026-12-10. Collector commit dfdcf25ff65b3d2d297a599f66550f01ff12a531. Maintainer supplied two JSONs and separate checksum receipts after running the collector. Reviewer computed SHA-256 over received files and parsed JSON; no direct host access, host inventory execution or Windows execution by reviewer. Raw inventory stays outside Git.

| Label | Collection UTC | Received bytes | SHA-256 | Receipt |
|---|---|---:|---|---|
| t460p | 2026-12-10T08:22:13.712899+00:00 | 17330 | 935b1d1815589599bb6f6bce2cf5238f44694b4a262156fd59349cddca5d79bf | PASS |
| desktop | 2026-12-10T08:22:20.130464+00:00 | 31355 | dd244aef22de2a7379470e614dfce93fe751ea6119c6163587e3b6da423819be | PASS |

Both x86_64, booted UEFI. All five external lspci/lsusb command attempts per host BLOCKED (unavailable); sysfs records populated. No need to install utilities or repeat for the current core-device assessment. Counts: T460p 18 PCI, 5 USB (including root hubs), 1 storage; desktop 41 PCI, 10 USB (including root hubs), 4 storage. Exact complete device inventory and unused-port routing not established. Hashes prove agreement with supplied receipts, not source authenticity.

## T460p — primary candidate

Lenovo T460p machine type 20FX, BIOS R07ET97W 2.37 (2022-11-25), i7-6700HQ, approx 24 GiB installed RAM class, NixOS 26.11 kernel 7.3.5. Connected eDP modes 1920x1080. One internal ATA Intel SSD, 500118192 sectors at 512 bytes (256060514304 bytes). No external 128 GB target present in this capture. Current AHCI binding; firmware setup state/CSM/Secure Boot remain unverified.

Selected PCI IDs (vendor:device, subsystem device+vendor in Windows SUBSYS order, revision). These are Linux observations; Windows ID spelling below is a translation, not Windows enumeration or verified INF matches.

| Function | PCI ID | SUBSYS | REV |
|---|---|---|---|
| Intel display (boot VGA) | 8086:191B | 505017AA | 06 |
| NVIDIA display (3D controller) | 10DE:134D | 505017AA | A2 |
| xHCI | 8086:A12F | 505017AA | 31 |
| SATA AHCI | 8086:A103 | 505017AA | 31 |
| Ethernet | 8086:15B7 | 505017AA | 31 |
| WLAN | 8086:24F3 | 01308086 | 3A |
| HD audio controller | 8086:A170 | 505017AA | 31 |
| Card reader | 10EC:522A | 505017AA | 01 |
| MEI | 8086:A13A | 505017AA | 31 |
| Thermal | 8086:A131 | 505017AA | 31 |
| SMBus | 8086:A123 | 505017AA | 31 |
| LPC | 8086:A14D | 505017AA | 31 |
| PMC | 8086:A121 | 505017AA | 31 |

Audio codec 10EC0293 subsystem17AA5050 rev100003; Intel HDMI 80862809 subsystem80860101. USB 8087:0A2B Bluetooth, 138A:0090 fingerprint, 04F2:B541 camera. ACPI LEN0068, LEN0071, LEN2018 observed, battery PNP0C0A status15, TPM MSFT0101. Do not equate Linux driver binding or connected Intel eDP with proven Windows Optimus support. Prior OEM driver leads need exact INF validation.

## Desktop — secondary candidate

ASRock B450M Steel Legend, BIOS P10.70P (2026-08-21), Ryzen 5 3600, approx 32 GiB installed RAM class, NixOS 27.05 kernel7.3.7. Connected DP modes include 3840x2160. NVMe FORESEE XP1000F512G, SATA AHCI present, two ATA HDDs and external ADATA HDD. No disk target selected.

| Function | PCI ID | SUBSYS | REV |
|---|---|---|---|
| Radeon display | 1002:731F | 05771043 | C1 |
| Radeon HDMI audio | 1002:AB38 | AB381002 | 00 |
| NVMe controller | 1D97:5216 | 52161D97 | 01 |
| xHCI chipset | 1022:43D5 | 11421B21 | 01 |
| xHCI CPU-side | 1022:149C | FFFF1849 | 00 |
| AHCI | 1022:43C8 | 10621B21 | 01 |
| Ethernet | 10EC:8168 | 81681849 | 15 |
| WLAN | 10EC:8812 | 820310EC | 01 |
| HD audio controller | 1022:1487 | 78931849 | 00 |
| SMBus | 1022:790B | FFFF1849 | 61 |

Realtek ALC892 codec 10EC0892 subsystem18497893, Radeon HDMI codec1002AA01. Desktop requires separate CPU/chipset/xHCI/NVMe admission; RX 5700 XT family driver alone is not enough. Keep desktop read-only research secondary.

## Maintainer deployment preference and unresolved gates

Maintainer explicitly wants dual boot on T460p, retaining NixOS. Available portable M.2 SSD 128 GB, interface/enclosure/physical fit, intended role and erase approval unknown. Existing internal SSD layout, filesystem shrink feasibility, unallocated space, bootloader, ESP capacity, current CSM/Secure Boot state, backup and recovery media availability remain unknown/not verified. Maintainer declined backup/recovery answers because NixOS is to be retained; retention is not a verified backup or recovery plan. Do not infer consent to repartition, resize, erase, modify ESP/NVRAM, change firmware, or boot external Windows. A conventional Windows 7 Setup does not support a USB-connected installation target; do not make a USB portable deployment a requirement for the first native baseline. Determine intended disk topology. If internal shared disk is requested, prior separate-spare-disk isolation plan must be revised and approved; existing policy does not authorize shared-disk changes. Keep actual NixOS partitions and boot path intact; verified backup and recovery gates apply even to dual boot. No changes made.

## Next M4.2-B

Read-only exact-device driver admission, T460p first. Use translated PCI SUBSYS and REV, HDAUDIO codec IDs, USB and ACPI IDs above; research official OEM Win7 x64 packages first (Intel+NVIDIA pairing), xHCI and SATA/boot dependencies highest priority, then networking/audio/peripherals/power. Pin actual official URL, version, byte hash, catalog/signature and licensing evidence; inspect extracted INF NTamd64/NT6.1 model/install/service sections in fresh local directories, without executing untrusted installers. Report exact/generic/no match and whether OS decoration applies; do not assume Windows enumeration. Preserve independent documented/INF/provenance/runtime states, mark unavailable or ambiguous BLOCKED. Driver downloads/extraction for research only, no installation or redistribution. If signature verification requires Windows reference execution, prepare procedure and stop for approval. Collect only missing read-only disk/boot information from maintainer as necessary to compare dual-boot options; do not operate on a live disk. No deployment, VM launch, firmware change, partitioning, OS install or merge. Relevant T0–T3, full audits and recovery gate before T4 remain open.
