# M4.2-A — read-only physical hardware inventory

Follow-up: [M4.2-B actual T460p package/INF/signature evidence](../../reports/2026-12-10-m4-t460p-driver-admission.md) supersedes the preliminary package ambiguities below. [Current internal-partition dual-boot design](../installation/t460p-dual-boot.md) supersedes the spare-disk proposal for the T460p only. Earlier NOT RUN statements remain the historical M4.2-A scope, not the latest admission state.

Started 2026-12-10 from `ab6bbeafb1d904ebf3f19777f615f125f88b9e20`, branch `m4/hardware-inventory`. M4.1 is complete at its bounded diagnostic scope; this work does not reopen VirtualBox diagnosis. [Reference disposition](../../reports/2026-12-10-m4-presentation-reference.md) · [Installation research](../installation/README.md) · [Lab policy](../../docs/lab-workflow.md)

## Scope and privacy

Preliminary, maintainer-supplied platforms (not measured):

- ThinkPad T460p: Core i7-6700HQ, Intel HD Graphics 530, NVIDIA GeForce 940MX.
- Desktop: Ryzen 5 3600, ASRock B450M Steel Legend, Radeon RX 5700 XT, 32 GB RAM.

Do not turn these names into assumed PCI IDs. Replacement WLAN, SSDs, board revisions and USB devices can change the result. No physical compatibility PASS is recorded yet.

The [collector](../../tools/hardware-inventory.py) reads allowlisted sysfs/proc attributes and existing `lspci -Dnnk`, `lsusb`, `lsusb -t` commands. It records PCI vendor/device/subsystem/revision/class, current Linux drivers, USB vendor/product/revision/class/topology, ACPI HIDs, firmware version, current boot mode, CPU/RAM, block-device models/capacity and DRM connector modes. Audio codec IDs are allowlisted from `/proc/asound/card*/codec#*`. It does not read disk contents, mount filesystems, probe SMART, change devices or use network access/root.

Excluded: hostname/user names, system/board/disk/USB serials and UUIDs, IP/MAC addresses, filesystem labels/UUIDs, partition layouts, raw EDID, full DMI/ACPI tables, kernel command line and broad system logs. Missing/null fields mean unknown or unreadable, not absence. Output still contains hardware fingerprinting information: review privately before sharing. Do not attach unrelated personal USB devices to obtain this inventory. Do not disconnect devices required by an active workload merely for this task.

## Maintainer procedure on each NixOS machine

Use the committed checkout, not a downloaded archive, and an existing Python 3. No package installation or host configuration change is requested. The script only creates a new output directory; its parent must already exist. Do not use sudo. From the checkout root:

```bash
# Pick one label on the corresponding machine; choose a new output path.
python3 -I tools/hardware-inventory.py t460p /tmp/w76-t460p-inventory
# On the desktop instead:
python3 -I tools/hardware-inventory.py desktop /tmp/w76-desktop-inventory
# Locally inspect inventory.json before sharing. In the chosen output directory:
(cd /tmp/w76-t460p-inventory && sha256sum --check SHA256SUMS)
```

Do not run both labels on one machine. Labels identify the intended platform, not verified identity. Keep output outside Git; use a fresh directory rather than overwriting an earlier result. If `python3`, `lspci` or `lsusb` is unavailable, record BLOCKED/missing; do not install tools automatically. PCI/USB sysfs records remain useful without display-name tools. `lspci`/`lsusb` versions and command status are retained. The Nix flake is unchanged; this collector needs no new development environment.

Privately review with an editor or `less`; send only the reviewed JSON and its checksum to the reviewer. If redacted, retain the original privately and create a new checksum for the shared copy. Do not publish raw host output automatically. The script must refuse an existing output directory.

### Additional manual facts (no changes)

Record the following as observations or UNKNOWN. Do not enter firmware setup or reboot just to answer them in this step.

- Physical model/revision matching the DMI, installed firmware revision/date, and whether current Linux boot is UEFI. Current boot mode does **not** prove CSM availability, configured storage mode, Secure Boot state, or a viable Windows 7 boot path.
- From existing firmware records/manuals: CSM/legacy boot availability, UEFI class/GOP/legacy video assumptions, current Secure Boot state, AHCI/RAID mode, boot menu/recovery access. Do not change Secure Boot, CSM or storage mode; an incompatible required state blocks that proposed profile pending a separate decision.
- Storage model/interface and intended dedicated spare disk capacity, with no serial number. Do not identify a destructive target from a transient Linux device name alone. A private, maintainer-controlled disk identity check is required at a later approved deployment gate.
- Keyboard/mouse and installer-media ports, built-in input, PS/2 availability, and which USB controller owns each usable port. `lsusb -t` gives the currently observed topology, not all unused port wiring.
- Internal/external display connections, intended boot display, mux/Optimus arrangement (UNKNOWN until documented), optional docks, network, Bluetooth, audio, camera, card reader, fingerprint reader and other peripherals. Linux codec access or drivers may be unavailable.
- Existing backup/recovery media and dedicated spare disk availability: yes/no/unknown, without personal paths or disk serials.

## Evidence levels and driver admission

Each **exact** device row must eventually contain Linux PCI/USB ID and subsystem/revision (or ACPI/audio ID), Windows hardware/compatible ID, function/class and platform. PCI modalias is not a literal Windows hardware ID; translate explicitly and later confirm Windows enumeration.

Use separate columns/checks, never one undifferentiated "supported":

1. **Documented**: official vendor states product, architecture and Windows version; preserve source/release date and caveats.
2. **INF match**: downloaded, hash-pinned package contains exact ID in the correct `NTamd64` and NT 6.1-applicable model/manufacturer decorations, with selected install section, service, dependencies, catalog and `DriverVer`. A generic family name or matching ID in an incompatible section is insufficient.
3. **Provenance/signature**: official URL/redirect chain, acquisition UTC, publisher checksum where available, local SHA-256, package license, CAT/SYS hashes and verified signer/chain/timestamp/target Code Integrity compatibility. A WHQL label is not local signature verification. Do not execute self-extracting installers just to inspect them. Put each download/extraction into a distinct new empty directory and keep analysis scripts elsewhere; use `python3 -I` for untrusted inputs.
4. **Runtime**: actual binding, Windows loaded provider/version/signer, resources and focused functionality on the recorded OS/update/firmware profile, then reboot/rollback/staging. Matching INF and valid signature do not prove runtime support. Linux success does not prove Windows compatibility.

All package bytes, INF matching, verified signatures and runtime in the current matrix are **NOT RUN**. Candidate versions are research leads, not approved deployment pins. No driver package or redistribution right has been acquired. Keep proprietary packages local; publish recipes and hashes only after reviewing applicable licenses. Do not disable driver signing or other security mechanisms.

## Preliminary official-source matrix

Research date: 2026-12-10. The rows below use official-site search results; full AMD/ASRock fetches timed out and Lenovo returned HTTP 403. This limits evidence to indexed official page descriptions, not complete current package contents. Revalidate pages/readmes after exact IDs arrive. Versions/dates below are advertised, not observed installed versions. "Unknown" is not a claim that no driver exists.

| Platform / function | Official documentation lead / advertised version / OS | Signing and dependencies | Current disposition |
|---|---|---|---|
| T460p platform | Lenovo [PSREF](https://psref.lenovo.com/syspool/Sys/PDF/ThinkPad/ThinkPad_T460p/ThinkPad_T460p_Spec.PDF) lists HD 530, optional 940MX; [historical PSREF](https://psref.lenovo.com/syspool/Sys/i_pdf/psref502.pdf) includes Windows 7 Pro x64 downgrade configurations. | Platform offering, not package signature evidence. Firmware, servicing and exact devices unknown. | Stronger provisional candidate; actual unit IDs BLOCKED pending inventory. |
| T460p Intel display | Intel [15.45 branch](https://www.intel.com/content/www/us/en/download/18799/intel-graphics-driver-for-windows-15-45.html), `15.45.34.5174`, 2021-02-05; Windows 7 x64 and sixth-generation processors. Windows driver version `21.20.16.5174` per [version mapping](https://www.intel.com/content/www/us/en/support/articles/000005654/graphics.html). | Signer NOT VERIFIED. Prefer verified OEM pairing for switchable graphics; exact BIOS/Optimus prerequisites unknown. Intel warns 15.40/15.45 have known security issues and ended updates 2024-06-15. | Generic candidate only; no exact ID/INF match. |
| T460p NVIDIA display | NVIDIA [472.12 WHQL](https://www.nvidia.com/Download/driverResults.aspx/180554/en-us/), 2021-09-20; Win7/8/8.1 x64, GeForce 940MX in supported notebook list. | WHQL advertised, local signature NOT VERIFIED. NVIDIA recommends OEM notebook drivers; Intel display/Optimus pairing and internal-panel routing must be checked. | Generic candidate; not a proven T460p package. |
| T460p OEM graphics leads | Lenovo [DS105822](https://support.lenovo.com/us/en/downloads/ds105822), `21.20.16.5127`, `r02d229w.exe`, 2020-04-23, Win8.1/7 x64: title includes T460p but indexed graphics list says HD 520. [DS112551](https://support.lenovo.com/us/en/downloads/DS112551) lists Win8.1/7 x64 Optimus for T460/E470/E570 in results; T460p listing unresolved. [LEN-51735](https://support.lenovo.com/us/en/product_security/LEN-51735) is an OEM cross-reference lead. | Signature, full readme and supported machine/type/ID sections unverified. Do not substitute known Win7 **32-bit** DS111915/DS112502 packages. | Ambiguous, BLOCKED for package selection; no OEM support conclusion from title alone. |
| T460p xHCI | Lenovo [DS111904](https://support.lenovo.com/us/en/downloads/ds111904), Intel USB 3.0 `5.0.4.43`, `r07iu06w.exe`, Win7 x86/x64, L460/T460p. Release date not verified. | Signature NOT VERIFIED; applicable controller ID and separate Setup/installed-image servicing requirements pending. | Candidate; exact IDs/INF needed. |
| T460p storage | Lenovo [DS111901](https://support.lenovo.com/us/en/downloads/ds111901), RST `14.5.2.1088`, `r07ir04w.exe`, Win8.1 x64/Win7 x86/x64. Date not verified. | Signature NOT VERIFIED; AHCI/RAID configuration and controller/NVMe identities unknown. Do not assume RST required or sufficient. | Candidate, not boot-driver approval. |
| T460p wireless | Lenovo [DS112216](https://support.lenovo.com/us/en/downloads/ds112216), Intel 8260 WLAN `21.40.5`, `r07il13w.exe`, Win8.1 x64/Win7 x86/x64. Date not verified. | Signature/dependencies NOT VERIFIED; optional Broadcom/replacement hardware possible. Networking remains offline during tests. | Only relevant if inventoried card matches. Ethernet, Bluetooth and remaining peripherals unresolved. |
| T460p chipset metadata | Lenovo [DS111917](https://support.lenovo.com/us/en/downloads/ds111917), Intel chipset device software `10.1.1.45`, `r07ic03w.exe`. Full OS/date readme pending. | INF metadata is not an implementation of missing USB/ACPI/storage drivers. Signature NOT VERIFIED. | Lead only. |
| Desktop board / CPU | ASRock [B450M Steel Legend](https://www.asrock.com/MB/AMD/B450M%20Steel%20Legend/index.us.asp) currently lists Win10/11 x64, not Win7. AMD [B450 downloads](https://www.amd.com/en/support/downloads/drivers.html/chipsets/am4/b450.html) lists Win7 x64 chipset `2.17.25.506`, 2021-06-02; [2.04.04.111 support table](https://www.amd.com/en/resources/support-articles/release-notes/amd-ryzen--chipset-driver-release-notes--2-04-04-111-.html) distinguishes B450 support from third-generation Ryzen desktop (Win10, not Win7). | Chipset bundle signature/components/dependencies NOT VERIFIED. An older chipset bundle does not establish Ryzen 3600 support. | Official Win7 platform support not established; desktop is higher-risk research, not an approved target. |
| Desktop Radeon | AMD [RX 5700 XT downloads](https://www.amd.com/en/support/downloads/drivers.html/graphics/radeon-rx/radeon-rx-5000-series/amd-radeon-rx-5700-xt.html) / [22.6.1 Win7 release notes](https://www.amd.com/en/resources/support-articles/release-notes/RN-RAD-WIN-22-6-1-WIN7.html): 2022-06-21, Win7 x64, RX 5000 family; driver `21.09.12.01`, Driver Store `27.20.20912.1002`. | WHQL advertised on download listing; local signature NOT VERIFIED. Full package servicing dependencies unknown. Do not confuse with the separate 22.6.1 legacy-graphics Win10 release. | Documented family candidate; exact board ID/INF/provenance/runtime pending. GPU support does not resolve CPU/board/USB support. |
| Desktop LAN/audio | ASRock product page lists RTL8111H and ALC892/**897** variants. Installed codec/network IDs unknown. | Win7 driver version, signing, dependencies and license unresolved; no package selected. Audio controller PCI ID alone does not identify codec. | BLOCKED on inventory and official exact-ID research. |
| Both storage/USB/firmware/other devices | No exact controller, NVMe, ACPI, WLAN/BT, card-reader or peripheral inventory supplied. | No version, OS coverage, signature or redistribution grant verified. | BLOCKED, not presumed compatible from CPU/chipset names. |

All listed driver packages are proprietary candidates with redistribution rights **unverified**; no permission to redistribute is inferred from a public download. This applies to every row, including WHQL packages. Record exact EULA and package-specific dependencies during admission.

## Installation versus installed-OS blockers

| Area | Installation environment gate | Independently booted installed-OS gate |
|---|---|---|
| Firmware/video | Actual boot path, stock Setup visibility, keyboard, CSM/UEFI dependencies; Win7 does not provide a supported Secure Boot path. Existing incompatible settings mean BLOCKED, not permission to change them. | Boot files/partition mode/graphics initialization, cold boot with installer detached; Linux UEFI boot or a WinPE screen is not evidence. No UefiSeven/kernel patch trial in this slice. |
| USB | Stock Win7 lacks general native xHCI support. Exact controller drivers must make keyboard and source media work in the selected `boot.wim` index, or an approved native alternate input/media path is needed. | Same controller must bind to a lawful signed driver in `install.wim`/installed OS, with input and media still working after first boot. T460p OEM USB lead does not cover Ryzen USB controllers. |
| Storage | SATA AHCI/RAID/NVMe exact ID and driver determine target visibility; modern WinPE may apply a WIM but is a separate installation track. | Own boot-critical driver/servicing required. Stock AHCI is a candidate only for matching hardware/mode. Do not switch controller mode. Microsoft [NVMe support update](https://support.microsoft.com/en-us/topic/update-to-add-native-driver-support-in-nvm-express-in-windows-7-and-windows-server-2008-r2-03cd423b-d42e-66c2-722b-019d16455a6b) is a research lead, not a verified package for an unknown SSD. Follow-up KB3087873 still needs exact artifact review. |
| ACPI/chipset/CPU | Setup boot/enumeration/interrupt failure may block before storage. No inference from a graphics driver. | Power, resources, clocks, restart/shutdown, sleep and battery/hybrid graphics remain separate tests. INF naming software cannot fix unsupported ACPI behavior. |
| Signatures/updates | Selected offline image, SSU/SHA-2 and boot-start driver trust need review before deployment. | Check actual kernel Code Integrity and catalog chain. [KB3033929](https://learn.microsoft.com/en-us/security-updates/securityadvisories/2015/3033929) documents SHA-2 support; [2019 servicing requirements](https://support.microsoft.com/en-gb/servicing/os/windows/2020/09/2019-sha-2-code-signing-support-requirement-for-windows-and-wsus) cover KB4474419/KB4490628. These are OS trust/servicing references, not verified prerequisites for every candidate driver. Preserve the January 2020 profile pins; do not service now. |
| Graphics/network/peripherals | Basic Setup display suffices for this gate, not native acceleration. No online account/network required. | Native graphics driver, Aero and M0/M4 tests needed; Ethernet/WLAN/BT and optional devices independently classified. No automatic network activation. |

Both gates for both machines: **NOT RUN**. Candidate selection and driver admission: **BLOCKED** on exact inventory. No combined modified ISO is authorized.

## Recoverable validation plan — proposal only

1. **Inventory/review gate (now):** receive sanitized inventories and firmware facts, fill all exact-ID rows; select the T460p provisionally only if its actual configuration has an admissible native driver path. Desktop may remain blocked. Resolve spare disk/recovery availability.
2. **T0 admission:** pin lawful Windows input and servicing set, package URLs/hashes/licenses, INF sections and CAT/SYS signatures; document firmware assumptions and independent installation/target dependencies. Reuse accepted artifacts where hashes match, no broad rebuild. Relevant protected-parent full audits at the physical-deployment gate follow lab policy; do not repeatedly hash unrelated disks.
3. **T1–T3 prerequisites:** review applicable existing baseline component/integration/regression evidence and all outstanding relevant gates. In a separately approved disposable staging experiment, verify any new deployment recipe, x64/WOW64 smoke, signed package handling, fixture transfer and uninstall/rollback. VM tests cannot validate physical driver binding. Clearly mark hardware-only questions deferred to T4, not a fictitious T1–T3 pass.
4. **Approval/recovery gate:** obtain explicit maintainer approval for the exact machine, spare disk and written procedure, including any proposed firmware changes separately. Verify backups by a restore/recovery check, prepare lawful offline recovery/install media, and record current firmware settings/boot entries privately. Ensure disk-encryption recovery credentials remain with the maintainer and never enter project logs. If isolation of original storage requires chassis work, that too requires approval. Prefer original disks physically disconnected by the maintainer; otherwise stop and obtain a reviewed isolation plan. Never install into/partition an original system disk.
5. **T4 installation gate (future approval only):** maintainer identifies the dedicated spare disk through a private physical/serial check and an independent capacity/interface check; explicit confirmation before any erase. Boot approved media offline; record firmware path, input/display/source readability and target detection, then only the approved deployment. Any unexpected target or missing recovery path means STOP. No destructive command is provided in this inventory task.
6. **T4 installed-OS gate:** detach installer, boot only spare disk, record exact build/KBs, hardware IDs, loaded driver versions/signers, Code Integrity and Device Manager failures. Perform bounded spare-disk-only I/O, input, display/Aero/DWM, controlled reboot/shutdown. Reuse M0 `lab/win7-smoke.c` (confirm current build helper/artifact pins before transfer), native AMD64 and WOW64; M4 graphics-rendering and presentation-isolation fixtures (`lab/graphics-rendering.cmd`, `lab/presentation-isolation.cmd`) with their existing manifests/checksums. Run exit self-test before nine presentation cases; record API/readback/visual independently. Modern DXGI cases require the reviewed platform-update profile. Preserve any FAIL, do not force software globally to hide it. Optional network testing requires separate explicit isolated-network scope.
7. **Regression/rollback:** test a small predeclared legacy application workload, legacy shell/Aero, removal/rollback where meaningful, and repeat from an independently prepared spare-disk state only when approved. Restore original firmware settings/boot order if changes were authorized; detach spare disk and reconnect original only while powered off under the approved procedure. Confirm original NixOS boots and original storage/settings remain unchanged. Do not claim rollback from a successful Windows boot alone. Publish sanitized outcomes, commands, pins and failures; keep private originals local.

**Stop point:** maintainer-supplied inventory and recovery facts are required next. Physical execution, driver acquisition/admission, partitioning, installation, firmware changes and merges are not authorized by this plan.
