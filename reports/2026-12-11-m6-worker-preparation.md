# M6.2-A — servicing worker preparation

2026-12-11, Desktop Linux/NixOS AMD64. Topic `m6/image-builder`, starting
`2896e49630f4381e7ba41a41b5b2cf515e2138bf`. **Preparation implemented and focused
host/static checks PASS; actual worker/Windows/ADK/servicing execution NOT RUN.**
M6.1 accepted inspect/plan sources/policy/tests remain unchanged.

[Maintainer setup/export commands](../docs/image-worker-setup.md) ·
[Fixed first scratch procedure](../docs/image-worker-servicing.md) ·
[Durable findings](../research/installation/image-worker-preparation.md)

## Concrete readiness inventory

| Input/capability | Observation and status |
|---|---|
| Local Windows10 media | PASS content inventory: `/run/media/misty/Ventoy/Win10_22H2_English_x64v1.iso`,6140975104 bytes, SHA256 `a237a67e19fc7885d33dab4f073339d3f3d17f4ba3ca12c5df1090b3ec46e743`; UDF volume CCCOMA_X64FRE_EN-US_DV9. Lawful license/acquisition-record comparison PENDING, no hash-as-trust claim. |
| Contained install.wim | PASS streamed content/header/XML,5181270654 bytes, SHA256 `1fb8018df6ea6055729d60adf4181ee4bc18825b364567dcadda7cd1bcd7b8f7`;11 AMD64/en-US indexes, Pro index6. Metadata shared servicing base10.0.19041.2965; installed build/revision NOT RUN. No WIM file materialized. |
| Host capacity | Observed125730889728 bytes free at initial inventory (~117GiB),12 logical CPUs,32013MiB RAM/~20107MiB available; /dev/kvm exists and current account has read/write access. KVM execution NOT RUN. |
| Final proposed VM | Independent80GiB sparse QCOW2,4vCPU,8192MiB, SeaBIOS/i440fx11.1/IDE, NIC none.100GiB +20GiB reserve +2GiB overhead would exceed observed free space.80GiB fits those reserves; create/boot recheck headroom, guest requires32GiB free NTFS. |
| Windows10 worker/native DISM | BLOCKED: no installed worker or actual runtime/native tool hash collected. Media is not a running environment. |
| ADK2004/oscdimg/layout | BLOCKED: not found in scoped checkout/retained transfer-root file search; actual installer/payload/tool/dependency identities absent. Official May2025 republished Windows10 kit acquisition instructions supplied; no download performed. |
| Security/current updates | PENDING: Windows10 ESU/applicable OS updates and ADK advisory applicability/mitigation/use decision. Historical compatibility and valid signatures do not establish current security support. |
| Scratch servicing / finalization | NOT RUN; fixed metadata/procedure prepared, no executor or execution authorization. |

Scoped search: checkout to depth5 and `/home/misty/Windows76-transfer` to depth4,
matching ADK/oscdimg/dism.exe/Windows10 names; no claim of a whole-host forensic
inventory. No broad OEM/backend/API survey. Adjacent accepted Windows7 disks were
not attached, opened, changed or repeatedly hashed.

## Owned implementation

- `tools/image-worker-vm.py`: plan/create/launch/verify, confined dedicated roots,
  independent disk (no backing/snapshots), pinned QEMU/SeaBIOS, maintenance lock,
  fresh runs, headroom/KVM/RAM checks, explicit maintainer flags, read-only ISOs.
  Captures QMP guest shutdown and exit/argv/tool receipts; normal shutdown also
  requires maintainer attestation and clean structural check. Verification/export
  binds to the latest append-only launch record. Short private QMP Unix socket
  avoids deep checkout path limits; interruption never force-kills a guest.
- `tools/collect-image-worker.ps1`: elevated native AMD64 Windows PowerShell5.1,
  recognized Windows10 client/build checks, exact OS/UBR, native/ADK DISM/oscdimg,
  relevant DLL/EXE/version/signature inventories, NTFS/free space, mounted-image
  inventory and five fixed help/inventory commands. Fresh NTFS output and owned
  logs/scratch, bounded process/output capture, no mount/servicing/install/registry
  mutation. Actual hashes/signature observations separated; missing hashes null.
- `tools/image-worker-transfer.py`: maintainer-only fresh owned64MiB MBR/FAT16
  receipt disk, fixed ZIP offline export after verified latest shutdown, no host
  mount/NTFS/QCOW2 extraction. Bounded safe ZIP extraction; no guest scripts run.
- `tools/verify-image-worker.py`: independent Linux file-manifest/source hash,
  environment/OS/tool family/fixed command/raw stream validation. Coherent
  missing-tool BLOCKED receipts remain BLOCKED. Byte PASS is neither independent
  Windows signature verification nor security/servicing permission.
- `tools/image-worker-request.py`: accepted-lock-only fixed request/operation
  metadata and response validation. Actual environment pin absent/null until
  collected/reviewed; externally supplied real pin never authorizes execution.
  Exact original WIM/index/LZX and seven MSU/CAB/primary identities; states and
  exit3010/pending/supersedence preserved; no runtime PASS from an offline receipt.
- Focused host fixtures plus collector source-contract tests. No Update Engine,
  W76PKG1/W76STATE1 or M6.1 redesign, no DP0/engine WIM integration/ISO stage.

## Official compatibility/security review

Read only the targeted official documents: [DISM platform matrix](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/dism-supported-platforms?view=windows-10),
[ADK version/acquisition/security table](https://learn.microsoft.com/en-us/windows-hardware/get-started/adk-install),
[ADK servicing notices](https://learn.microsoft.com/en-us/windows-hardware/get-started/adk-servicing),
[offline layout instructions](https://learn.microsoft.com/en-us/windows-hardware/get-started/adk-offline-install),
[Windows10 media](https://www.microsoft.com/en-us/software-download/windows10ISO),
[ESU prerequisites](https://learn.microsoft.com/en-us/windows/whats-new/extended-security-updates).
No private project/user details were sent in those requests.

Windows10 host→Windows7 target supported, Windows11 host→Windows7 unsupported;
no Windows11 fallback. Preferred ADK2004 official linkid2120254 is republished
May2025 for the KitBuilder issue. Current pages also warn of2026 WSIM and DISM
vulnerabilities; inspected patches target26100/28000, not a confirmed19041 remedy.
No invented patch/security clearance; maintainer review/applicable fixes or an
explicit isolated legacy-research risk decision remain required before kit use.
No WinPE add-on/WSIM needed. No security bypass, policy weakening or automatic
large acquisition. Windows10 general support ended2025-10-14; actual ESU/current
OS update entitlement/status is not established by media availability.

## Commands and evidence

Private metadata only at `build/m6/worker-prep-a`:
`inventory.json`, `win10-media-list.txt`, `win10-wim-metadata.json`, test logs,
`host-plan-final`, `request-final`, `template-validation-final`, `final-checks.json`.
Earlier metadata checkpoints retained. No worker root/disk or transfer ISO exists.

```bash
nix develop --offline --no-write-lock-file .#default --command python3 -I tools/test-image-worker.py
nix develop --offline --no-write-lock-file .#default --command python3 -I tools/test-image-worker-collector.py
nix develop --offline --no-write-lock-file .#default --command python3 -I tools/test-image-builder.py
nix develop --offline --no-write-lock-file .#default --command python3 -I tools/image-worker-vm.py plan --output build/m6/worker-prep-a/host-plan-final
nix develop --offline --no-write-lock-file .#default --command python3 -I tools/image-worker-request.py prepare --input-lock build/m6/m61-inspect-e/input-lock.json --output build/m6/worker-prep-a/request-final
nix develop --offline --no-write-lock-file .#default --command python3 -I tools/image-worker-request.py validate-response --input-lock build/m6/m61-inspect-e/input-lock.json --request build/m6/worker-prep-a/request-final/request.json --response build/m6/worker-prep-a/request-final/response-template.json --evidence build/m6/worker-prep-a/request-final --output build/m6/worker-prep-a/template-validation-final
```

All output names must be fresh; choose new names to repeat. ISO listing used
pinned7z `l -slt`; WIM bytes streamed with7z `x -so`, SHA256/208-byte header and
bounded XML resource selection only, never written as WIM. Original ISO full
hash before and after agrees with the pin above; observed stat unchanged during
initial hash. Normal read access times are not preservation guarantees. No guest
snapshot/VM ID applies. Full protected-lab-disk audits NOT RUN/not applicable;
no accepted disk was involved.

**PASS:**23 synthetic worker/contract/receipt/export tests, exit0. They mock
qemu-img/QEMU-related actions using synthetic non-QCOW2 data; no real worker disk,
VM, FAT filesystem or Windows servicing tool executed. Covers fresh ownership,
no backing/accepted lab paths, aliases/links, storage/live-QEMU gates, offline
argv/readonly media, latest-run checks, shutdown semantics, ZIP traversal bounds,
manifest tampering/extra files, unknown commands/Win11, missing tools, exact
request/CAB/order/index/compression, worker binding, pending/superseded/3010 and
no fabricated runtime acceptance.

**PASS static only:** collector20 tests discovered,19 source-contract checks
PASS, optional PowerShell parser test **SKIPPED** (powershell/pwsh unavailable).
PowerShell5.1 parsing, C# compilation/native ABI/pipe/job execution, actual Windows
signatures/tool help/mounted-image output **NOT RUN**. Its substantial native
interop must first pass maintainer-controlled Windows validation. Trust-provider
calls may consult existing revocation policy and are not independently timed;
32MiB output-tree polling is a threshold, not a filesystem quota. No security
mechanism is disabled. Concurrent privileged mutation is outside the guarantee.

**PASS regression:** unchanged M6.1 suite19 tests, exit0. Total61 passing tests
and1 skipped check, with their different verification levels explicit. Prepared
host plan/request/NOT RUN response metadata validation exit0, execution BLOCKED.
No raw template is treated as execution evidence. Whitespace/local-link/source
scope checks also performed before commit.

## Exact checked identities

| Owned recipe | SHA256 |
|---|---|
| tools/collect-image-worker.ps1 | `6d9221f83211d67df581c5ce7023ad75e271d81002de2338f04ce036910b5460` |
| tools/image-worker-request.py | `517d1a222dc5eb14dafb95b3540592edf9214c56a5d7d887af70ba94126e778a` |
| tools/image-worker-transfer.py | `fe86b12ee1bf6ac47aa9f3f7fddbf7b7840c6c4571029e0e912e632156308c2a` |
| tools/image-worker-vm.py | `c5766adaa79784658b00ed081f285df836893a871703945dbc5b5749eb6ca4fe` |
| tools/test-image-worker-collector.py | `550ce72e89cf14f1f295bdd0c86dc3efcf0d5f2468b79cc0a0b666077da0129f` |
| tools/test-image-worker.py | `e492c864b804f065628c3c2127e8bc7c045899616cd1c62fce43e9a02b7f91d9` |
| tools/verify-image-worker.py | `96fbc038f189db5d76840be972286d435214068f8285969a00e10648820b3154` |

| Private metadata | SHA256 |
|---|---|
| host-plan-final/worker-plan.json | `981212cd2a0bd357997e5e2c37850644df4451b06f0782f1a8cd6e19f0b7b76b` |
| request-final/request.json | `ebbd7aafbe999e7d833fc8d30b8d49f97436f70d26a2a5fa3f8a7120d6350947` |
| request-final/operations.json | `81cc45eca1c559742bed954287c5c88433f86845b3d3f04f7951bd60ed7a5080` |
| request-final/response-template.json | `07f40f49bdf60ffbe7d91853ed4bbf8ed32259ce35d1ca95ef377136efe1803b` |


## Handoff and next action

Maintainer first confirms lawful Windows10 media/license and security/use
choices, then runs the exact create/launch/setup/normal-shutdown/verify sequence
in [setup](../docs/image-worker-setup.md). Obtain republished ADK layout officially
on an authorized acquisition machine, verify identities, install Deployment Tools
only inside the dedicated worker, run native parse/read-only collection, export
through the owned FAT transport and independently verify/review receipts. Actual
OS/tool/dependency/security/mount/free-space evidence then pins the worker.

Only after that is a separate fresh scratch-servicing experiment authorized.
Follow the prepared seven-package procedure, preserve negative/pending results,
and propose the smallest independent-disk boot-time finalization test if needed.
No source modification, captured-profile/frozen-image input, seed integration,
installation-ISO reconstruction, physical/firmware action or main merge.

Rollback: no original input changed and no guest exists; retain private metadata
and failed evidence. New owned tooling can be reverted by reviewed topic-branch
revert, never deletion/repair of retained lab state. Commit/push only owned code,
English docs/findings, this sanitized report and STATUS/ROADMAP. No proprietary
binaries/layout/media/raw receipts/secrets committed. Future worker execution
and servicing remain pending maintainer actions/authorization. No unrelated
tracked work changed.
