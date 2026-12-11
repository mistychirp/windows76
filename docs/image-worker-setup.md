# M6.2-A — dedicated Desktop Windows10 servicing worker

2026-12-11. Preparation only, from `2896e49` on `m6/image-builder`.
M6.1 inspect/plan is unchanged. **No worker disk/VM/Windows/ADK installation or
servicing was performed by the agent.** Commands below are for the maintainer,
not evidence that they have run. [Inventory/evidence](../reports/2026-12-11-m6-worker-preparation.md) ·
[Next servicing procedure](image-worker-servicing.md)

**Desktop workflow update:** use the [installed VirtualBox workflow for `Windows76-WORKER`](image-worker-virtualbox.md), not the QEMU create/launch/verify/FAT transport commands below. The existing collector, ADK/security instructions, Linux verification and servicing contract remain valid. The QEMU-specific material is retained as prior preparation, not a second worker to create.

## Selected environment and concrete inputs

- Windows10 **AMD64 client**, preferably Pro22H2, native Windows10 DISM.
  [Microsoft's matrix](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/dism-supported-platforms?view=windows-10)
  lists Windows10→Windows7 as supported and Windows11→Windows7 as unsupported.
  Features/tool versions still require actual help and scratch validation.
- Existing Desktop candidate:
  `/run/media/misty/Ventoy/Win10_22H2_English_x64v1.iso`, 6140975104 bytes,
  SHA256 `a237a67e19fc7885d33dab4f073339d3f3d17f4ba3ca12c5df1090b3ec46e743`.
  UDF volume `CCCOMA_X64FRE_EN-US_DV9`; **index6 Pro AMD64 en-US**.
  Source WIM metadata is10.0.19041.2965 (shared Windows10 servicing base), **not
  proof of the eventual installed OS build/UBR**. Lawful acquisition/license and
  independent Microsoft acquisition-record hash comparison remain maintainer
  responsibilities; a locally computed hash is not publisher authentication.
- Preferred ADK: **Windows10 version2004, republished May2025**, Deployment Tools
  only. Not found locally. [Official version table](https://learn.microsoft.com/en-us/windows-hardware/get-started/adk-install)
  links [adksetup.exe](https://go.microsoft.com/fwlink/?linkid=2120254).
  Expected kit family10.1.19041.*, ADK DISM10.0.19041.*; actual installer/MSI/CAB
  and installed dependency hashes/version/signatures are **missing**, not guessed.
  oscdimg's own version need not equal the kit version; collect its actual identity.
  No WinPE add-on is required: original Windows7 boot.wim stays unchanged.
- Native and ADK tools must be inventoried separately. The future servicing
  procedure selects the **native Windows10 DISM by absolute path**; ADK provides
  deployment tooling/oscdimg and a separately recorded DISM, not silent PATH precedence.
- Pinned QEMU11.1.2/SeaBIOS, KVM, four CPUs and8192MiB are available on Desktop.
  Observed RAM available about20GiB/32GiB installed,12 logical CPUs, about117GiB
  host filesystem free. Use an **80GiB sparse independent QCOW2** initially,
  plus20GiB host reserve and2GiB growth overhead; 100GiB plus that reserve would
  not fit. Every create/boot rechecks remaining growth headroom. Thin provisioning
  is not a reservation against other host writers. Guest scratch requires32GiB
  actual free NTFS space; stop/revise capacity if Windows/updates leave less.

## Security/use decision before setup

Windows10 general support ended **2025-10-14**. Compatibility with Windows7 does
not imply current security support. [ESU](https://learn.microsoft.com/en-us/windows/whats-new/extended-security-updates)
requires eligible licensing/enrollment and Windows10 22H2; do not assume this
Desktop VM is enrolled or that consumer coverage remains available in December2026.
Obtain applicable lawful OS updates and record their actual versions. No NIC is
exposed by this launcher; do not add one merely to make setup succeed.

The current ADK page documents the KitBuilder issue
[GHSA-rf39-3f98-xr7r](https://github.com/wixtoolset/issues/security/advisories/GHSA-rf39-3f98-xr7r),
fixed in the republished May2025 Windows10 kit. It also warns of WSIM
CVE-2026-25166. [Current servicing notices](https://learn.microsoft.com/en-us/windows-hardware/get-started/adk-servicing)
list DISM CVE-2026-50435/50409/54987 fixes and patches for26100/28000 kits,
**not an established applicable19041 patch**. Do not apply a Windows11 ADK patch
to2004, install WSIM unnecessarily, claim the2025 republish fixes2026 issues, or
silently replace the chosen DISM. Pinning and signature observations do not clear
these advisories. Maintainer must review applicability/current fixes and record
a supported resolution or explicit isolated legacy-research risk decision
before kit use. That decision does not disable signatures/security or grant
servicing approval. No broad licensing/fork survey is needed.

If original media is unusable/missing, obtain Windows10 AMD64 through the
[official download](https://www.microsoft.com/en-us/software-download/windows10ISO)
or an entitled Microsoft subscription/licensing portal. Compare SHA256 to the
matching official acquisition record; downloads may differ from this older ISO.
No unofficial mirror, embedded product key or automatic multi-GB download.

## Maintainer setup — Desktop shell

From this topic checkout (not the main checkout), keep receipts private:

```bash
mkdir -p build/m6
nix develop --offline --no-write-lock-file .#default --command \
  python3 -I tools/image-worker-vm.py plan --output build/m6/my-worker-plan

# Only after lawful media/use/security review. No existing lab disk is referenced:
nix develop --offline --no-write-lock-file .#default --command \
  python3 -I tools/image-worker-vm.py create --confirm-create-independent-disk

nix develop --offline --no-write-lock-file .#default --command \
  python3 -I tools/image-worker-vm.py launch --run-id setup-01 --install \
  --install-iso /run/media/misty/Ventoy/Win10_22H2_English_x64v1.iso \
  --install-sha256 a237a67e19fc7885d33dab4f073339d3f3d17f4ba3ca12c5df1090b3ec46e743 \
  --confirm-boot --confirm-lawful-media
```

Default owned root is `build/m6/windows10-worker-01`; `--root` can select only
`build/m6/windows10-worker-NAME` in this checkout. No accepted lab path, backing
image, physical device, arbitrary disk or existing root is accepted. Creation
makes one independent80GiB QCOW2. Setup sees only that disk and read-only ISO;
install an edition for which the maintainer has rights, choose normal offline
local-account/OOBE options, leave security defaults intact. No keys in receipts.

Use **Start→Shut down**, not closing GTK, monitor quit, killing QEMU or force-off.
The launcher records QMP events, tool identities, exact argv and exit. Its QMP
socket uses a private short temporary path (not the deep run path); retained
logs are under the owned run. Interrupted launches preserve a PID/blocker and
may leave the guest running: inspect it and shut down normally; do not delete
locks, repair/rebase or restart blindly. The lock is cooperative, not a
filesystem sandbox; QEMU image locking and a maintenance-window check also apply.

After normal exit, create a **new** local observation file, then verify:

```bash
printf '%s\n' 'Observed normal Windows Start-menu shutdown; QEMU exited without force.' \
  > build/m6/setup-01-shutdown.txt
nix develop --offline --no-write-lock-file .#default --command \
  python3 -I tools/image-worker-vm.py verify --run-id setup-01 \
  --confirm-normal-shutdown --shutdown-receipt build/m6/setup-01-shutdown.txt
```

Write that observation only if true. Verification requires exit0 **and** QMP
SHUTDOWN guest=true/reason=guest-shutdown plus the observation, an independent
QCOW2 chain, read-only `qemu-img check` (no repair) and unchanged attached media.
It does not certify Windows installation/tool readiness. Fresh run IDs/output
names are mandatory; failed runs/disks are retained. Full worker disk hashing
is NOT RUN by routine verification; structural checks are explicitly narrower.

## Acquire ADK offline and prepare transfer media

On a separately authorized Windows acquisition computer, download the official
republished bootstrapper above. Observe its Microsoft Authenticode and hash;
keep a private manifest of every layout file. Per
[Microsoft's offline instructions](https://learn.microsoft.com/en-us/windows-hardware/get-started/adk-offline-install):

```powershell
Get-AuthenticodeSignature -LiteralPath C:\Downloads\adksetup.exe | Format-List
Get-FileHash -Algorithm SHA256 -LiteralPath C:\Downloads\adksetup.exe
# This downloads the layout; maintainer only, no agent automatic acquisition:
C:\Downloads\adksetup.exe /quiet /layout C:\W76-ADK2004-offline
```

Verify the **May2025 republished2004 release**, expected family and applicable
security disposition, not just a Microsoft-signed similarly named bootstrapper.
Bring the unchanged layout to Desktop. Paths below are placeholders for that
actual verified local layout. Do not execute code from downloaded directories
on Linux. Prepare a **fresh private** data-only ISO containing the layout and
owned collector, never a Windows installation image:

```bash
mkdir -p build/m6/worker-transfer-a/media/ADK
# Copy the verified offline layout here, including adksetup.exe and Installers/.
cp -a "$VERIFIED_ADK_LAYOUT/." build/m6/worker-transfer-a/media/ADK/
cp tools/collect-image-worker.ps1 build/m6/worker-transfer-a/media/
sha256sum tools/collect-image-worker.ps1
nix develop --offline --no-write-lock-file .#default --command \
  xorriso -as mkisofs -iso-level 3 -J -r -V W76WORKER \
  -o build/m6/worker-transfer-a/worker-tools.iso build/m6/worker-transfer-a/media
sha256sum build/m6/worker-transfer-a/worker-tools.iso
```

No transfer ISO was generated in M6.2-A because the ADK layout is absent.
Do not reuse/overwrite an old media tree. Inspect the assembled inventory and
record hashes before attach. This data ISO is **not** the reconstructed Windows7
installation ISO (which remains out of scope).

Create the separate owned64MiB MBR/FAT16 receipt disk (not any host disk):

```bash
python3 -I tools/image-worker-transfer.py create --confirm-create-receipt-disk
# Requires the exact existing dosfstools/mtools pins in that script; no auto-install.
nix develop --offline --no-write-lock-file .#default --command \
  python3 -I tools/image-worker-vm.py launch --run-id tools-01 \
  --transfer-iso "$PWD/build/m6/worker-transfer-a/worker-tools.iso" \
  --transfer-sha256 "$VERIFIED_TOOLS_ISO_SHA256" --receipt-disk \
  --confirm-boot --confirm-lawful-media
```

Verification/export must refer to the latest append-only launch-order record,
not a historical clean shutdown preceding a newer unverified boot.

This optional transport is the **only second writable disk**, strictly fixed
owned filename/size/owner record; install boot omits it. No host shares/NIC/USB
passthrough. The FAT partition is only for the final ZIP, not NTFS scratch.

## Maintainer commands inside Windows10

In elevated native64-bit Windows PowerShell5.1, identify the read-only W76WORKER
DVD drive, verify the collector hash against Desktop, and parse before execution:

```powershell
$dvd = @(Get-Volume | Where-Object { $_.FileSystemLabel -eq 'W76WORKER' })
if ($dvd.Count -ne 1 -or -not $dvd[0].DriveLetter) { throw 'Unique tools DVD required' }
$media = "$($dvd[0].DriveLetter):\"
Get-FileHash -Algorithm SHA256 -LiteralPath ($media + 'collect-image-worker.ps1')
$tokens = $null; $errors = $null
[void][Management.Automation.Language.Parser]::ParseFile(($media + 'collect-image-worker.ps1'), [ref]$tokens, [ref]$errors)
if ($errors.Count) { $errors | Format-List; throw 'Collector parse failed; preserve evidence' }

# Installation is maintainer action after the security/use review, NOT collector behavior:
$setup = Start-Process -FilePath ($media + 'ADK\adksetup.exe') -ArgumentList "/quiet /norestart /features OptionId.DeploymentTools" -Wait -PassThru
$setup.ExitCode
# Only0 or documented3010 are expected; on3010 reboot normally and collect in a new run.
# Other exits: preserve installer logs and STOP. Never suppress signing/security failures.
if (-not (Test-Path -LiteralPath C:\W76\Worker)) { New-Item -ItemType Directory -Path C:\W76\Worker -ErrorAction Stop }
& ($media + 'collect-image-worker.ps1') -WorkspaceRoot C:\W76\Worker -OutputDirectory C:\W76\Worker\identity-a
$LASTEXITCODE
```

Default installation is intentional: collector uses standard Program Files(x86)
ADK path, no custom `/installpath`. Honor the existing approved script execution
policy; if it blocks the owned script, stop for policy/signing review. Do not use
Bypass/Unrestricted or change security settings. Collector exit0 means complete
read-only captures, not security/servicing clearance; exit2 means BLOCKED.
Native parsing, C# compilation/process interop and actual collector commands are
**NOT RUN by the agent**; first use is an explicit native validation gate.

If setup requires reboot, first normal-shutdown/verify tools-01, then use new
run tools-02 (same ISO/pins/receipt disk), and collect after restart. Never treat
reboot-required as completed installation. A collector before ADK installation
can produce a truthful missing-tool BLOCKED receipt; keep it.

## Export, normal shutdown and independent Linux verification

After collecting, in Windows PowerShell (works for coherent BLOCKED receipts too):

```powershell
New-Item -ItemType Directory -Path C:\W76\Exports -ErrorAction Stop
Add-Type -AssemblyName System.IO.Compression.FileSystem
[IO.Compression.ZipFile]::CreateFromDirectory('C:\W76\Worker\identity-a', 'C:\W76\Exports\WORKER.ZIP', [IO.Compression.CompressionLevel]::Optimal, $false)
$vol = @(Get-Volume | Where-Object { $_.FileSystemLabel -eq 'W76RECEIPT' })
if ($vol.Count -ne 1 -or -not $vol[0].DriveLetter) { throw 'Unique owned receipt volume required' }
[IO.File]::Copy('C:\W76\Exports\WORKER.ZIP', "$($vol[0].DriveLetter):\WORKER.ZIP", $false)
# Stop if destination already exists: select a fresh receipt transport/run; do not overwrite evidence.
Stop-Computer
```

File.Copy with overwrite=false refuses an existing WORKER.ZIP. Use a new owned
transport/run if it already exists; keep the prior evidence. Keep all output private:
mounted-image inventory/logs can contain local paths. After actual normal shutdown
and QEMU exit, create the true observation file and run host verification, using
`tools-01` (or the actual run ID) rather than setup-01. Then:

```bash
python3 -I tools/image-worker-transfer.py export --verified-run tools-01 \
  --output build/m6/worker-export-a
COLLECTOR_SHA256=$(sha256sum tools/collect-image-worker.ps1 | cut -d ' ' -f1)
python3 -I tools/verify-image-worker.py \
  --receipts build/m6/worker-export-a/receipts --collector-sha256 "$COLLECTOR_SHA256" \
  --output build/m6/worker-verified-a
```

Exporter reads only the owned FAT partition with pinned mtools; no host mount,
QCOW2/NTFS extraction or guest code execution. ZIP paths, types, count, expanded
bytes and fresh output are checked. Verifier hashes all actual listed files,
rejects extra files/links/case aliases, checks exact collector/environment identity,
OS/build/tool family, fixed command observations and their raw streams. Missing
binaries remain null/BLOCKED, not fabricated outputs. Empty owned scratch dirs
are allowed. Its conservative512-entry total-tree bound can block unusually
large otherwise-complete collector bundles; retain them for review, not truncation.

Review raw mounted-image output and all signatures/versions/security notices.
Linux byte verification does **not** independently establish Windows publisher
trust or security support. Only after review may the actual environment digest
be supplied to `image-worker-request.py prepare --worker-environment-sha256 ...`.
This remains metadata-only and does not authorize servicing. Return the private
collector bundle/host receipts for review; do not publish binaries or raw paths.
