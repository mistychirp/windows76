# M4.2-B — T460p exact-device driver admission

2026-12-10. Continue `m4/hardware-inventory` from requested `82c7b031fa1e85031b3ab0218644563b417cf675`; preserve subsequent maintainer clarification `8835f2ec42d9c18085553142124144ce45cfc898` (internal partition target, external SSD transfer only). [Received inventory and pins](2026-12-10-m4-hardware-inventory-received.md) · [Initial matrix](../research/graphics/hardware-inventory.md) · [Updated dual-boot design](../research/installation/t460p-dual-boot.md)

## Scope / disposition

**PASS at static candidate-selection scope:** acquired four official Lenovo packages and their readmes via HTTPS, extracted without executing installers, and found matching Intel/NVIDIA OEM subsystem, xHCI revision and AHCI-compatible IDs in applicable x64 models sections. Prefer the OEM Optimus pair as a single candidate family over independently mixed Intel/NVIDIA releases. This is **not final driver admission**: kernel-policy trust, INF catalog membership, complete dependency/PE and payload review, Windows enumeration and all runtime behavior remain unverified. No installer, driver or guest executed. No hardware inventory rerun or disk/firmware configuration read/changed by this work.

## Acquisition and tools

All acquisition/extraction/logs local under ignored `build/m4/driver-admission/`. Each download, readme and extraction has its own new directory. Commands run from the trusted checkout, never inside downloaded/extracted trees. Readmes are evidence, not instructions executed. HTTP receipts show status 200 and effective URL equal to the requested official URL for all four EXEs; headers retained. Retrieval date UTC 2026-12-10. No publisher checksum independently retrieved: hashes below are local byte pins, not a vendor digest endorsement.

Official URLs share `https://download.lenovo.com/pccbbs/mobiles/`; use the exact filenames below, with `.txt` for the corresponding readme. OEM landing documents: [Optimus DS112551](https://pcsupport.lenovo.com/us/en/downloads/DS112551), [Intel graphics DS111916](https://pcsupport.lenovo.com/us/en/downloads/DS111916), [USB DS111904](https://pcsupport.lenovo.com/us/en/downloads/DS111904), [RST DS111901](https://pcsupport.lenovo.com/us/en/downloads/DS111901). Directly acquired readmes supersede the incomplete/ambiguous indexed descriptions in M4.2-A. The Optimus readme explicitly lists T460p machine types **20FW/20FX**, despite an HD 520-only summary; extracted Intel INF includes this machine's HD 530 subsystem.

| Filename / exact URL suffix | Bytes | Local SHA-256 | Readme release / version |
|---|---:|---|---|
| `r02d940w.exe` | 789781568 | `3b4c1bf614a39f8c5efe36ca449faf60c637547ac8821db940506a26a02acf53` | 2021-11-29; NVIDIA 30.0.14.7247 + Intel 21.20.16.5127; Win7/8.1 x64, T460p explicitly listed |
| `r07i624w.exe` | 131400624 | `3536ec27837af6fdec1961b0c348b9c8006a0a63dbb90d78e57694cb2b02e124` | 2019-10-10; Intel 21.20.16.5076; Win7/8.1 x64 T460p, standalone comparison only |
| `r07iu06w.exe` | 5734448 | `aa5248e067af0b45e472057af91d7bbea92a7c34d67bbe75ce9478e25dcd94c5` | Rev02 2020-08-18; USB 5.0.4.43; Win7 x86/x64 T460p/L460 |
| `r07ir04w.exe` | 1937328 | `bc345e5d2deb0b60b531e5344d90770789f6d636b7ddd9f62fddfb67d34d1ba7` | Rev02 2020-08-18; RST 14.5.2.1088; Win7 x86/x64, Win8.1 x64 T460p/L460 |

Readme SHA-256, same row order: `d36721908ade2b8f228f41bf615defdedebe8e914279a7e690ac222566ea8e75`, `d96955d747366a4f716148027be51f4c2dec1b22498ece2b1627bbf5a2872b7c`, `4dccd24461674e90bf8e6eaf683a0f781543f0d61e0662ee032c79d3d72330cb`, `1acc67a581609401cc1b054a7cefe1d04413b84f54365999efb1a573c340af29`.

- curl system executable; TLS validation retained; generic `HardwareDriverResearch/1.0` user agent, no personal data submitted.
- p7zip 17.05 lists wrappers as PE, not directly accessible Inno payload. `innoextract` 1.10-dev (Nix derivation 1.9-unstable-2025-02-06) successfully extracts all four. Paths containing literal `code$GetExtractPath$` are extractor output, not shell expansion to execute.
- `innoextract`: `/nix/store/q7ib1d1ds8bg6n8mjgnngj5vv0l4824h-innoextract-1.9-unstable-2025-02-06/bin/innoextract`, binary SHA-256 `a2e011be3a84b577615a7da1215925a01ea8eb644bd475d084d6e7e70e84105c`.
- `osslsigncode` 2.16/OpenSSL 3.5.9: `/nix/store/8zx281dc5zq5h23xkdfmw24ppb88adr0-osslsigncode-2.16/bin/osslsigncode`, binary SHA-256 `cffd1d4137e54746796151530143e5972e9ae05dd27a51298633ebec8091c013`.
- Project pinned flake remains unchanged. Offline attempt to realize the extractor from that pin could not complete (unavailable source/build dependencies); no successful build claimed. Bounded binary-cache tool realization instead used existing source `/nix/store/59pnz1gpkii5dk7yqicznp9b4rxcnp63-source`, `--max-jobs 0`. Two cached paths for extraction and one for signature tool were fetched; no host profile/configuration changed. Tool output/logs retained.

Reproduction (new root each time; retained root must not be overwritten):

```bash
root=build/m4/driver-admission-repeat
mkdir "$root"
for id in r07iu06w r07ir04w r07i624w r02d940w; do
    mkdir "$root/$id-download" "$root/$id-readme" "$root/$id-extracted"
    for ext in exe txt; do
        dir="$root/$id-download"
        test "$ext" = exe || dir="$root/$id-readme"
        curl -fLsS --proto '=https' --proto-redir '=https' \
            --connect-timeout 20 --max-time 300 -A 'HardwareDriverResearch/1.0' \
            -D "$dir/headers.txt" -o "$dir/$id.$ext" \
            "https://download.lenovo.com/pccbbs/mobiles/$id.$ext"
        sha256sum "$dir/$id.$ext"
    done
    "$innoextract" --extract --output-dir "$root/$id-extracted" "$root/$id-download/$id.exe"
done
python3 -I tools/audit-t460p-drivers.py "$root" "$root/audit.json"
python3 -I tools/test-audit-t460p-drivers.py
```

Set `innoextract` to the pinned executable above. Retained `audit.json` SHA-256: `f8982f7cabd45cf19bbad14d76dd2205e93865803ce7ccc45fa5b26c3a05eded` (generated before the separate NVIDIA filter expansion; that filter's check has its own log). The audit helper is a text/line/hash evidence generator, **not** an INF parser that makes admission decisions. It preserves all matching lines including newer OS sections; the applicability conclusions below are manual review. `audit.json` contains SHA-256 for extracted EXE/INF/CAT/SYS inputs and section/line observations, including files not fully reviewed. It is local, not committed proprietary content.

## Exact ID and NT 6.1 applicability

Identifiers are translated Linux observations from the received report, not actual Windows-enumerated IDs. No INF edits. Section selection follows Microsoft's [INF Manufacturer selection rules](https://learn.microsoft.com/en-us/windows-hardware/drivers/install/inf-manufacturer-section): highest eligible version not newer than target, with matching architecture. The mere presence of a newer section is not a Win7 match.

| Device / INF path beneath package extraction | Models section / line | Matching ID and install section | Result |
|---|---|---|---|
| Intel HD 530 in Optimus, `Intel/Graphics/igdlh64.inf` | `IntelGfx.NTamd64.6.1`, 182; Manufacturer at 160 | `PCI\VEN_8086&DEV_191B&SUBSYS_505017AA` → `iSKLD_w7` | PASS exact device + OEM subsystem; no REV restriction |
| NVIDIA 940MX, `nVidia/Display.Driver/nvlt.inf` | `NVIDIA_Devices.NTamd64.6.1`, 145; Manufacturer at 110 | `PCI\VEN_10DE&DEV_134D&SUBSYS_505017AA` → `Section022` | PASS exact device + OEM subsystem; no REV restriction |
| Intel standalone, `app/Graphics/igdlh64.inf` | `IntelGfx.NTamd64.6.1`, 174 | same HD 530 subsystem → `iSKLD_w7` | PASS alternative, not proposed as a replacement for the newer paired Intel component |
| xHCI, `Drivers/Win7/x64/iusb3xhc.inf` | `Intel.NTAMD64.6.1`, 75 | `PCI\VEN_8086&DEV_A12F&REV_31` → `IUsb3XhcModel` | PASS revision match; generic with respect to subsystem, not an exact SUBSYS match |
| USB hub, `Drivers/Win7/x64/iusb3hub.inf` | `Intel.NTAMD64.6.1`, 50 | `IUSB3\ROOT_HUB30` → `IUsb3HubModel` | PASS textual child-ID support; actual child enumeration NOT RUN |
| AHCI, `x64/iaAHCIC.inf` | `INTEL.NTamd64.5.2`, 91; Manufacturer at 28 lists 5.2 and 6.2 | `PCI\VEN_8086&DEV_A103&CC_0106` → `iaStorA_inst` | PASS generic device/class match applicable to NT 6.1 by version fallback; **not** a literal NTamd64.6.1 section, not SUBSYS-specific |

INF `DriverVer`: Optimus Intel `01/21/2020,21.20.16.5127`; NVIDIA `10/26/2021,30.0.14.7247`; standalone Intel `05/29/2019,21.20.16.5076`; xHCI/hub `05/11/2017,5.0.4.43`; AHCI `07/22/2015,14.5.2.1088`. Package release dates differ from embedded driver dates.

INF SHA-256, row order above: `d1ace275ce6f2fb8cae3dc824e6b089213cd7e0dfb226d0fb84ee0a6428dcbde`, `e1114e6affdd6ad04380b90af7b4a5251bedd07b80b471160cda27c8f835d8ea`, `76a67116f35850b381fa0497fe5cf37b60fdc22b8f39be2043164649d003394a`, `d4d07e6854e08e80c4049be5a4b91284b75c2bc412863b53739651f06da079bf`, `6a120389743a1e4dd25bd92ed7f405b68a0ca8dbfbc59809b5faeb8a6400ea93`, `35fa34b13cac03c84b43298779a29cd1ba82853f38cced284144c1c9fab8a4a9`.

## Services and installation-critical dependencies

- **xHCI/hub:** demand-start (3), kernel services `iusb3xhc`/`iusb3hub`, group Base. Both signed driver packages and their entire referenced file sets matter. A working xHCI controller without its root hub is not working input/media. On Win7 Setup, USB source/input requires drivers in the actual boot environment; installed Windows independently requires them in its target image. Do not stage only `boot.wim` and assume first boot. No staging performed.
- **HCSwitch:** `Drivers/HCSwitch/x64/iusb3hcs.inf` targets compatible ID `*PNP0A08`, not the xHCI PCI ID, in NTAMD64.6.1. Includes/Needs `machine.inf` / `PCI_DRV` and `PCI_DRV.Services`; boot-start service, Boot Bus Extender. Do not automatically include or discard based on its name: compare actual Windows root-bridge enumeration and OEM setup selection. HCSwitch signature/member/dependency admission remains NOT RUN; its presence in the package is not proof it is required on this T460p.
- **AHCI:** Win7 `iaStorA_inst.NTamd64` copies **both** `iaStorA.sys` and `iaStorF.sys`; services `iaStorA` (associated controller, boot-start, SCSI miniport) and `iaStorF` (boot-start filter). The HW section appends `iaStorF` to disk and CD-ROM class LowerFilters. Installing just iaStorA.sys or choosing the Win8 `iaStorA_inst_8` branch is not equivalent. Existing SATA AHCI mode must not change. Stock `msahci` remains a separate simpler hypothesis; its binding and boot on this exact device are NOT RUN, not a reason to require RST blindly. No RAID/NVMe requirement is inferred for this internal SATA target.
- **Intel graphics:** `iSKLD_w7.Services` adds `igfx` (demand-start kernel, Video group, `igdkmd64.sys`), content-protection HECI service and CUI service (auto-start, depends on SENS). MEI/content protection and graphics user-mode/WOW64 payloads need separate admission; not all vendor utilities are essential to the first baseline. No claim the service listing exhausts transitive dependencies.
- **NVIDIA:** `Section022` explicitly enables Optimus. Adds `nvlddmkm` (demand-start kernel, Video group) and **nvpciflt** (boot-start kernel filter). OEM pairing is supported by both exact INFs, not a demonstrated installer-order/runtime contract. Evaluate paired Intel before NVIDIA in an eventual approved test, verifying OEM setup configuration and filter requirements first. Do not infer that installing only the display SYS is safe or complete. No GFE/updater/network services are authorized.
- **OS prerequisites:** reuse the reviewed NT6.1 SP1 x64 servicing profile where applicable, including separate SHA-2/SSU trust review and KB2670838 for the modern M4 graphics cases. Readmes do not establish an exhaustive package-specific KB list. Kernel/user-mode imports, service/CopyFiles closure, Windows Setup ranking and runtime readiness remain pending. No security mechanism is disabled and no SYS/INF is patched.

## Catalogs, signatures and negative results

Checked with `osslsigncode verify -ignore-cdp -ignore-crl ...`; online revocation was deliberately **not checked**. Trust uses `/etc/ssl/certs/ca-certificates.crt` (SHA-256 `8cc12cd3daa607ff9a614d822259d3a4d84055a81bba9e78f0cb3d42c6f5fed9`); root stores were not modified, downloaded certificates were not promoted to trust anchors. Linux verification is not Windows NT6.1 Code Integrity.

| Target catalog | SHA-256 | Observed signer / digest | Verification |
|---|---|---|---|
| Optimus Intel `igdlh.cat` | `bd259f10929db78f52b92bb5f1c5e19d181f54a32695511aaca3c4b2fed22a13` | Microsoft Windows Hardware Compatibility Publisher; SHA256 | FAIL local chain/timestamp trust: missing issuer |
| NVIDIA `nvlt.cat` | `f4da959a2da78a4514bc6c05fa4737df72c6dc13182f5dd69f8221e16d926780` | same; SHA256 | FAIL local chain/timestamp trust: missing issuer |
| Standalone Intel `igdlh.cat` | `b2cdb2e7948ac787ddc1ce38458d873312cabacdfb8c97455ee007e3198e820a` | Microsoft Windows Hardware Compatibility Publisher; SHA1 | FAIL local chain/timestamp trust: missing issuer |
| AHCI `iaAHCIC.cat` | `e9fc74dd6ae2bdb787255249cc2138875b914b20e1fb5c0caa0df8bb4be7d190` | same; SHA1 | FAIL local chain/timestamp trust: missing issuer |
| xHCI `iusb3xhc.cat` | `ac94266d27f1a813207c89513b38726566f3300eea54e7ba30f848f99830256f` | same; SHA1 | FAIL local chain/timestamp trust: missing issuer |
| hub `iusb3hub.cat` | `e6b6daa1fb6e23da72ddc6baeb0e526279ace98954843fbdd8e180b9273f9421` | same; SHA1 | FAIL local chain/timestamp trust: missing issuer |

These are verification **failures**, not proven invalid signatures, and not signature PASS. The extracted signer names alone are untrusted metadata until validated. Logs show unavailable Microsoft issuer chains for catalog signers/timestamps. Three older Lenovo EXE wrapper checks similarly fail on missing issuer; timestamps verify. **Optimus EXE wrapper PASS** (Lenovo signer and timestamp chain under local trust, revocation excluded). That wrapper result does not grant trust to all drivers for NT6.1.

For `iusb3xhc.sys`, `iusb3hub.sys`, `iaStorA.sys`, `iaStorF.sys`, both Intel `igdkmd64.sys` versions, expanded `nvlddmkm.sys` and `nvpciflt.sys`, the tool reports matching current/calculated digest and **"File is signed in catalog"** for the selected CAT. This is bounded member-digest evidence **PASS**, while the overall invocation still exits 1 on trust failure. NVIDIA `.sy_` payloads were expanded with 7z into separate new directories; no executable loaded.

Attempts to check `.inf` as `osslsigncode ... -catalog CAT -in INF` fail with **unsupported input / ASN.1 initialization errors**. INF catalog membership is **BLOCKED** by this method, not FAIL evidence of tampering. Seven SYS member probes in `signatures/results.json`, plus `signatures/nvidia-nvpciflt.sys.txt`, are retained alongside all wrapper/catalog/INF failures. Full payload membership coverage NOT RUN.

Example reproduction, quote literal `$` paths:

```bash
sig=/nix/store/8zx281dc5zq5h23xkdfmw24ppb88adr0-osslsigncode-2.16/bin/osslsigncode
"$sig" verify -ignore-cdp -ignore-crl -in "$root/r02d940w-download/r02d940w.exe"
catpath="$root/"'r07ir04w-extracted/code$GetExtractPath$/x64/iaAHCIC.cat'
syspath="$root/"'r07ir04w-extracted/code$GetExtractPath$/x64/iaStorA.sys'
"$sig" verify -ignore-cdp -ignore-crl -catalog "$catpath" -in "$syspath"
# Preserve nonzero exits and logs; do not turn trust failures into PASS.
```

## Reproducible Windows verification proposal — NOT RUN; approval required

Do not launch a VM or Windows session under this task. After separate approval, use an existing disposable reference/staging context with a lawful, hash-pinned SDK `signtool.exe` (record SDK version, tool hash, Windows build/updates, trust-store state, date and network policy). Transfer exact extracted payloads read-only, verify hashes first; never run Setup.exe. No `/a` catalog auto-install, `signtool catdb`, certificate import or driver installation is needed for explicit verification.

For each candidate CAT and its INF/SYS, including both AHCI SYS and NVIDIA filter:

```bat
signtool.exe verify /pa /v package.exe
echo Exit=%ERRORLEVEL%
signtool.exe verify /kp /v /o 2:6.1.7601 catalog.cat
echo Exit=%ERRORLEVEL%
signtool.exe verify /kp /v /o 2:6.1.7601 /c catalog.cat driver.inf
echo Exit=%ERRORLEVEL%
signtool.exe verify /kp /v /o 2:6.1.7601 /c catalog.cat driver.sys
echo Exit=%ERRORLEVEL%
```

Record the exit immediately **after each** command, not only the last; retain signer, digest, timestamp, chain and target-policy results. Explicitly pair each file with its catalog; do not rely on embedded-signature-only checks. Run on the actual reviewed Win7 trust profile as well if needed: a modern Windows `/o` result does not reproduce an offline Win7 root store/revocation state. Missing SDK, roots or offline revocation data → BLOCKED/qualified result, not authorization to weaken policy or enable public networking. Verified catalog membership/trust still does not prove driver loading or hardware functionality.

## Device priority / remaining matrix

| Class | Exact devices | Current state |
|---|---|---|
| Installation-critical | xHCI A12F rev31 + root hub, keyboard/pointing and transfer source, firmware boot/video | USB INF candidate PASS; kernel trust/Setup enumeration and source/input path NOT RUN. ACPI input LEN0068/LEN0071/LEN2018 and firmware video assumptions unresolved. |
| First-boot-critical | AHCI A103 class0106, ACPI/PCI root bridge, required filters | AHCI static candidate PASS; boot/filter trust and stock msahci alternative NOT RUN. ACPI/firmware path unresolved. |
| Essential runtime | HD530 191B + 940MX 134D both SUBSYS505017AA, power/thermal A131, MEI A13A, battery, audio A170 / codec10EC0293, keyboard/touchpad | Graphics exact paired INFs PASS; other packages/dependencies NOT RUN. Sleep/thermal/battery must not be presumed safe from a boot. |
| Essential when testing network | Ethernet 8086:15B7 SUBSYS505017AA, WLAN8086:24F3 SUBSYS01308086 | Keep offline. WLAN Lenovo DS112216 / r07il13w remains an official candidate lead only; exact payload acquisition/INF/signature NOT RUN. Ethernet exact package unresolved; do not use an old similarly named generic listing. |
| Optional initially | Reader10EC:522A, BT8087:0A2B, camera04F2:B541, fingerprint138A:0090, TPM MSFT0101 | NOT RUN package admission; camera/inbox claim and TPM version compatibility must be checked, not assumed. Fingerprint/TPM enrollment is outside baseline scope. |
| Platform metadata/power | SMBus A123, LPC A14D, PMC A121, MEI/thermal and Lenovo ACPI | Need appropriate OEM chipset/MEI/DPTF/power/input records; chipset naming INFs are not functional USB/storage/ACPI replacements. |
| Desktop | received Radeon, AHCI, dual xHCI, NVMe and network IDs | Secondary, no new package acquisition. All M4.2-A platform restrictions/open gates retained. |

Additional official lead: [Lenovo Power Management DS539638](https://pcsupport.lenovo.com/us/en/downloads/ds539638), indexed Win7 x64 `n2hku07w_x64.exe` 1.67.16.42. No exact LEN0068 match claimed. Remaining device admission is deliberately incomplete; prioritize trust/dependency closure for the four core packages before broad downloads.

## Licensing / redistribution

Intel USB English license includes OEM/IHV/ISV and final single-user terms, use tied to Intel component products and conditional distribution clauses; no blanket Windows76 grant inferred. NVIDIA EULA restricts sublicensing/distribution; Linux/FreeBSD redistribution exception is not a Windows driver permission. Other payload licenses, Intel graphics/RST and Lenovo wrapper terms need complete review. All packages/extracted files stay private/local; no proprietary code, INF text copies or driver binaries committed. Local analysis is not redistribution approval.

## Test status / next gate

**PASS:** official-host retrieval and local SHA-256 pins, four static extractions, six focused INF observations with manual NT6.1 selection review, eight SYS catalog-member digest observations, one wrapper trust check (revocation excluded), audit helper synthetic test (both encodings), syntax/links/whitespace. **FAIL:** remaining wrapper and six catalog trust invocations under local roots. **BLOCKED:** INF catalog member checks via this tool, final kernel-policy admission and shared-disk deployment approval/recovery verification. **NOT RUN:** complete dependency closure/PE analysis, peripheral packages, Windows trust/loader tests, all new T1–T4, disk/firmware work, modified ISO and deployment.

The next gate is explicit approval for a pinned Windows signature-only procedure (or independently supplied equivalent evidence), followed by remaining dependency/device admission. Recovery backups are being prepared, completion unverified. The [internal-partition design](../research/installation/t460p-dual-boot.md) records the maintainer-confirmed layout and EFI/NVRAM risks. No destructive/firmware/driver action authorized. Preserve all prior M1–M3 gates and M4.1 bounded closure; no merge.
