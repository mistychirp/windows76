# M2.9 — January 2020 Windows 7 baseline

M2.9 uses the dedicated `m2/updated-baseline` branch at input
`67ac026744cbe1fb8fbaec4ba3e12468731f0a94`. The two planned guests are
independent children of frozen M0 Windows 7 Ultimate SP1 x64 6.1.7601.
The KB2999226 LAB and STAGING parents from M2.6 are separate controls.
[Baseline plan](../research/installation/updated-baseline-plan.md) ·
[Input manifest](../research/installation/updated-baseline-inputs.json) ·
[Authenticity review](2026-12-09-updated-baseline-authenticity-review.md)

## Preparation and installation order

All nine local MSUs matched the committed manifest. The local copies of
`verification.json`, `verification.log` and `top-level-verification.log`
matched the original byte lengths and SHA-256 values in the authenticity
review. This validates the identity of the reviewed artifacts. The
original detailed SignTool transcript has the coverage limitation
documented in that review. The M0 disk and both M2.6 parents matched
their existing pins. Pre-media host headroom was approximately 47 GiB.

The proposed seven-package order was retained. Each step requests a
normal reboot and verifies the recorded package identity with DISM after
the boot ID changes. This also supplies the restart between SHA-2 support
and the January packages.

| Position | Package | Applicability and ordering rationale |
|---|---|---|
| 1 | KB3020369 | April 2015 servicing stack. Microsoft documents an immediate follow-up timing issue when installing other updates with it. [Microsoft KB3020369](https://support.microsoft.com/en-us/topic/april-2015-servicing-stack-update-for-windows-7-and-windows-server-2008-r2-437ee749-51e0-6265-be9e-73fbd115d315) |
| 2 | KB3125574-v4 | Convenience rollup requires SP1, KB3020369 and at least 4 GB of free guest disk space. Its published replacements include KB2614451 and KB2800422. [Microsoft KB3125574](https://support.microsoft.com/de-de/topic/convenience-rollupupdate-f%C3%BCr-windows-7-sp1-und-windows-server-2008-r2-sp1-da9b2435-2a1c-e7fa-43f5-6bfb34767d65) |
| 3 | KB2670838 | Graphics and imaging platform update requires SP1 and a reboot. Check its actual applicability to the rolled-up guest. The listed replacement chain covers graphics and media fixes. [Microsoft KB2670838](https://support.microsoft.com/en-gb/topic/platform-update-for-windows-7-sp1-and-windows-server-2008-r2-sp1-d97da9ca-c15c-b21f-ebb0-838f7be8d9f6) |
| 4–5 | KB4490628, KB4474419-v3 | The March stack and September SHA-2 support must both be installed and followed by a reboot before later updates. [Microsoft SHA-2 requirements](https://support.microsoft.com/en-us/servicing/os/windows/2020/09/2019-sha-2-code-signing-support-requirement-for-windows-and-wsus) |
| 6 | KB4536952 | January servicing stack recommended before the monthly rollup. Microsoft lists KB4531786 as its direct predecessor. The lab records the state of all earlier selected stack packages. [Microsoft KB4536952](https://support.microsoft.com/sv-se/topic/servicing-stack-uppdatering-f%C3%B6r-windows-7-sp1-och-server-2008-r2-sp1-14-januari-2020-4225b262-2df0-09fb-9762-6eb26fa29699) |
| 7 | KB4534310 | January 14 public monthly rollup includes November KB4525251 changes. The January 31 preview incorporates this rollup and is deferred to a separate profile. [Microsoft KB4534310](https://support.microsoft.com/en-gb/servicing/os/windows-7/2020/01/january-14-2020-kb4534310-monthly-rollup) · [Microsoft KB4539601](https://support.microsoft.com/en-us/servicing/os/windows-7/2020/01/january-31-2020-kb4539601-preview-of-monthly-rollup) |
| Conditional | KB2999226 | Microsoft lists SP1 as the Windows 7 prerequisite. After the rollups, check actual provider and forwarder resolution on both architectures. Attempt the standalone MSU only if all selected probes report clean absence on both architectures. Mixed or unexpected evidence stops for review. [Microsoft KB2999226](https://support.microsoft.com/en-au/servicing/os/windows/2020/04/update-for-universal-c-runtime-in-windows) |

## Reproduction and evidence

From the repository root in the host context, using separate launch
sessions for individual roles:

```bash
python3 -B tools/verify-updated-baseline-inputs.py
nix develop --offline .#default --command bash tools/prepare-updated-baseline.sh
nix develop --offline .#default --command bash tools/run-import-redirection.sh lab --updated
```

With the guest desktop visible and `run=build/m2/updated-baseline/lab`,
use the local QMP helper to inspect the network and block devices. Open a
native administrator Command Prompt with normal UAC and run
`D:\run.cmd`. After each serial `W76UPDATED-REBOOT` marker, wait for
Windows to finish restarting and open a fresh elevated prompt to run the
same command. The guest records boot IDs, WUSA results, exact DISM state
and full inventories in `C:\Windows76-Updated`. It resumes from those
records, keeping the previous attempts and avoiding repeat installations.
A missing or nonaccepted WUSA result halts the run. Each requested package
must reach Installed after a distinct boot. A later Superseded state is
recorded only for a package already verified Installed in that guest.

```bash
run=build/m2/updated-baseline/lab
python3 -B tools/qmp-lab.py "$run" inspect
python3 -B tools/qmp-lab.py "$run" admin-prompt
# Confirm the guest displays the Windows Command Processor UAC prompt.
python3 -B tools/qmp-lab.py "$run" confirm-admin
python3 -B tools/qmp-lab.py "$run" run-admin
# After the final suite marker, or to preserve a stopped run:
python3 -B tools/qmp-lab.py "$run" powerdown
```

After reviewing successful LAB servicing, collect the cold evidence and
static reports before launching STAGING with the same commands and the
`staging` role. Both guests boot from their own overlays with no NIC.
An owned DLL and probe per architecture exercise an ordinary load and
`LoadLibraryExW` with flag combination `0x1100`. The probe also looks up
the three secure directory APIs and checks the loaded file's path and its
owned export's result. The four CPython packages are read as data for
dependency scanning. [Microsoft LoadLibraryExW contract](https://learn.microsoft.com/en-us/windows/win32/api/libloaderapi/nf-libloaderapi-loadlibraryexw)

```bash
nix develop --offline .#default --command bash tools/collect-win7-exports.sh --updated lab
nix develop --offline .#default --command bash tools/scan-updated-baseline.sh lab
nix develop --offline .#default --command bash tools/run-import-redirection.sh staging --updated
nix develop --offline .#default --command bash tools/collect-win7-exports.sh --updated staging
nix develop --offline .#default --command bash tools/scan-updated-baseline.sh staging
```

If servicing stops, shut down the guest cleanly and use
`tools/collect-win7-exports.sh --updated-evidence lab` in the pinned
shell to extract servicing evidence for review. The collector validates
the MBR bounds and converts only the Windows partition into one temporary
sparse NTFS image. It removes that image under the default settings.
Keep the failed overlay and its original logs. Rollback consists of
setting aside the disposable overlays and retaining their unchanged M0
backing file.

Preparation built the two probes and the two owned DLLs twice with the
pinned MinGW shells. An initial DLL repeat differed because the linker
chose an output-path-dependent image base. Fixing the image bases
produced matching repeats. PE inspection verified native AMD64 and
i386 machines, the single undecorated `W76FixtureValue` export, and the
loader's `KERNEL32.dll` and `msvcrt.dll` dependencies. Seven prior
collector scratch-lifecycle mock checks passed. The transfer ISO had
SHA-256 `e43da45a8962514d1c8bddfaa509b9c9e9e3c14f771e4227e95067a2189ec975`.
It contains the seven selected MSUs and the conditional UCRT MSU.

## UPDATED-LAB guest results

LAB used the offline QEMU 11.1.2 KVM/i440FX/SeaBIOS profile at harness
commit `c2dfd18`. Its backing chain was
`win7-m2-updated-baseline-lab.qcow2 → win7-baseline.qcow2`. QMP
confirmed KVM and an empty network backend list. The guest reported
`6.1.7601` and 63,022,690,304 bytes of free disk space before servicing.
The seven WUSA calls used `/quiet /norestart`. The batch then requested
seven normal restarts and checked a distinct Windows boot ID each time.

| KB | WUSA exit | Verified AMD64 package version | DISM final state |
|---|---:|---|---|
| KB3020369 | 0 | 6.1.1.1 | Installed |
| KB3125574-v4 | 3010 | 6.1.4.4 | Installed |
| KB2670838 | 3010 | 7.1.7601.16492 | Installed |
| KB4490628 | 0 | 6.1.1.2 | Installed |
| KB4474419-v3 | 3010 | 6.1.3.2 | Installed |
| KB4536952 | 0 | 6.1.1.3 | Installed |
| KB4534310 | 3010 | 7601.24544.1.9 | Installed |

The installed identities were the exact AMD64 inputs from the authenticity
review, including `Microsoft-Windows-PlatformUpdate-Win7-SRV08R2-Package-TopLevel`
and `Package_for_RollupFix` for KB2670838 and KB4534310, respectively.
The initial queries for the exact packages returned `0x800f0805`.
All seven post-reboot queries and final queries returned 0 and
`State : Installed`. The final CBS reboot check was clear.

KB2999226 was skipped before WUSA. DISM returned `0x800f0805` for
the exact standalone identity, while the UCRT provider and three
selected forwarders all resolved in both native and WOW64 processes
from the updated OS. `ucrtbase.dll` reported `10.0.14393.2990` in
both directories. This is observed runtime availability after the seven
updates.

Both unmodified legacy controls passed. Both architecture probes found
`AddDllDirectory`, `RemoveDllDirectory` and `SetDefaultDllDirectories`
in Kernel32 at runtime. Both the flag-zero and `0x1100` calls loaded
the expected owned optical-media fixture, returned error 0, and invoked
its export to obtain 7601. The `0x1100` cases measured loader behavior
on owned DLLs. CPython execution remains outside this run.

The cold LAB catalog captured 2,339 native candidates and 1,929 WOW64
candidates, with 35 decoded API-set v2 contracts in each architecture.
The WOW64 catalog records six legacy NE files as non-PE inputs. Each
CPython scan had zero input issues. All four summary files match M2.6
byte-for-byte. The updated catalogs no longer come from the UCRT-only
profile, so the complete scan JSON files carry new catalog hashes.

| CPython archive | Architecture | Import records | Physical API-set candidates | Ambiguous API-set records | Unresolved API-set records |
|---|---|---:|---:|---:|---:|
| 3.8.10 | AMD64 | 3770 | 671 | 3 | 0 |
| 3.8.10 | WOW64 x86 | 3649 | 671 | 3 | 0 |
| 3.11.9 | AMD64 | 3961 | 613 | 4 | 3 |
| 3.11.9 | WOW64 x86 | 3823 | 616 | 4 | 3 |

The three unresolved records for each 3.11.9 build are the
`PathCchCombineEx`, `PathCchFindExtension` and `PathCchSkipRoot` imports
from `api-ms-win-core-path-l1-1-0.dll`. The unresolved and ambiguous
records are static results. The runtime flag probe applies to the
owned fixture only.

The cold numeric `VS_FIXEDFILEINFO` resources show
`6.1.7601.24545` for `ntdll.dll`, `kernel32.dll`, `kernelbase.dll`
and `apisetschema.dll` in both architecture directories, and also for
native `ntoskrnl.exe`. The guest's descriptive version strings were
older for the first three DLLs. The two resource forms are preserved
separately. The graphics DLLs `d3d11.dll` and `dxgi.dll` both reported
`6.2.9200.16492`.

```bash
nix develop --offline .#default --command python3 -B tools/report-win7-fixed-versions.py \
    build/m2/updated-baseline/lab/stock/files/Windows
```

QMP observed `guest-shutdown`, and the separately recorded QEMU exit
code was 0. The host command session returned 143 during the post-run
media hash pass. The original host log and partial hash output are
preserved. The independent recheck verified all 26 manifest entries,
and the qcow2 check and all three parent/baseline hashes passed. The
LAB serial SHA-256 is
`13f3ce993a3ce42325848cdc88932ae43ad2704ef12326765f21fadc5c8a2ac9`.
Cold collection saved CBS, DISM, Windows Update and per-stage records.
The collector used one 15 GiB sparse scratch partition, then deleted
it. The post-scan hash check again confirmed the frozen baseline and
both original UCRT parents. STAGING is the independent repeat.
