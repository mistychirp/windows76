# M2.6 UCRT prerequisite verification checkpoint

Branch `m2/ucrt-prerequisite`, base
`b6b26fd97acfe6aebfd98f35c2c9dc6e77d92f4e`. Maintainer approval covers only
the official KB2999226 AMD64 MSU, and only after trusted authenticity
verification succeeds. The Windows 11 reference VM was still being
prepared. This checkpoint stops before making servicing media.

## Package and data-only inspection

Retrieved at 2026-12-08 14:47:02 UTC using curl with TLS verification
and HTTPS-only redirects. The Download Center confirmation URL returned
404. The official product page HTML provided the direct payload URL,
which downloaded successfully. [Microsoft Download Center ID 49093](https://www.microsoft.com/en-us/download/details.aspx?id=49093)

| Input | Size in bytes | SHA-256 |
|---|---:|---|
| [Windows6.1-KB2999226-x64.msu](https://download.microsoft.com/download/1/1/5/11565a9a-ea09-4f0a-a57e-520d5d138140/Windows6.1-KB2999226-x64.msu) | 1034556 | `43234d2986ca9b0de75d5183977964d161a8395c3396279ddfc9b20698e5bc34` |
| Inner Windows6.1-KB2999226-x64.cab | 857963 | `374c2ef24e52c280fbdc3a0671e967a185f617e4b03761e864f5f532ba57e7d2` |

Local input to transfer to the verifier:
`build/m2/ucrt-prerequisite/package/Windows6.1-KB2999226-x64.msu`.
The [verification script](../tools/verify-ucrt-package.ps1) is tracked.
The package, binaries, output from signature tools, and catalogs stay local.

```bash
pkg=build/m2/ucrt-prerequisite/package
mkdir -p "$pkg"
curl --fail --silent --show-error --location --proto '=https' --proto-redir '=https' \
    --max-time 60 --write-out '%{url_effective}\n%{size_download}\n' \
    'https://download.microsoft.com/download/1/1/5/11565a9a-ea09-4f0a-a57e-520d5d138140/Windows6.1-KB2999226-x64.msu' \
    -o "$pkg/Windows6.1-KB2999226-x64.msu"
sha256sum "$pkg"/*.msu
nix develop --offline .#default --command 7z x -o"$pkg/outer" "$pkg/Windows6.1-KB2999226-x64.msu"
nix develop --offline .#default --command 7z x -o"$pkg/inner" \
    "$pkg/outer/Windows6.1-KB2999226-x64.cab" '*.cat' '*.mum'
```

The outer CAB reader extracted package properties, update XML, WSUSSCAN.cab
and the update CAB as data. The latter exposed eight CAT/MUM pairs.
Metadata names `Package_for_KB2999226~31bf3856ad364e35~amd64~~6.1.1.7`,
applicable to Windows 6.1 SP1 AMD64, and marks restart possible. The
extractor reported 17,208 trailing bytes beyond the outer cabinet and
15,632 beyond the inner cabinet. Both extractions completed. OpenSSL
listed the certificate subjects from the top catalog, and the same-stem
manifest's SHA-1 bytes were present in each corresponding CAT. Those
are structural observations. They provide no trust-chain or signed
membership result.

| Catalog | SHA-256 |
|---|---|
| `package_1_for_kb2999226_bf~31bf3856ad364e35~amd64~~6.1.1.7.cat` | `06beb45d555243b0a220a03815e80ead84e77f24082b2776e423c6b51d4c749d` |
| `package_1_for_kb2999226~31bf3856ad364e35~amd64~~6.1.1.7.cat` | `5b6efdbadeb9226d8a8bf3ecdd8f97ad75371ad2654b0eedee1fe29fb656dcfb` |
| `package_2_for_kb2999226_bf~31bf3856ad364e35~amd64~~6.1.1.7.cat` | `bff4f72ded7294a4eab1c8b9322e7b5e4cc4c3b401ab6e86c0f35496ff53352c` |
| `package_2_for_kb2999226~31bf3856ad364e35~amd64~~6.1.1.7.cat` | `4d1d3b45f69e9792f7226d4d87f6640e4852f94ee8583a428b2a8b1493a126db` |
| `package_for_kb2999226_sp1_bf~31bf3856ad364e35~amd64~~6.1.1.7.cat` | `fc4adbbfbd33fe20c28a7cb48163dd43ebebf2daf4896a5bf1e8afae0d5477e8` |
| `package_for_kb2999226_sp1~31bf3856ad364e35~amd64~~6.1.1.7.cat` | `b43647f1850a8206757ad82d5a8632407da8f8b901f6dcfcbc55fd7235ed8d60` |
| `update-bf.cat` | `ba76bb5557e3e7b354866f5126eb7440cb2f9379841930470b0577054627b400` |
| `update.cat` | `b2e8bbfe4fd271bb62811a95eb8ecb86da4d6d1312aec483c35ec6bc047ee396` |

## Maintainer verification on Windows 11 x64

Copy the exact MSU and `tools/verify-ucrt-package.ps1` to an approved
scratch directory. Use Windows PowerShell with the current trust
configuration and the x64 SignTool from a pinned, available Windows
SDK. The following assumes Windows SDK 10.0.26100.0. Record the actual
SDK version if a different installed SDK is used. Use a new output
directory. The MSU is inspected only.

```powershell
$msu = '.\Windows6.1-KB2999226-x64.msu'
$signtool = "${env:ProgramFiles(x86)}\Windows Kits\10\bin\10.0.26100.0\x64\signtool.exe"
Get-FileHash -Algorithm SHA256 $msu
.\verify-ucrt-package.ps1 -Msu $msu -SignTool $signtool -Output .\kb2999226-verification
```

The script verifies the exact MSU SHA-256 and length, requires
`Get-AuthenticodeSignature -FilePath $msu` to report `Valid` with a
Microsoft Corporation signer, extracts the MSU and inner CAB with
`expand.exe -F:*`, and confirms the inner CAB hash and AMD64 package
identity. For each of the eight same-stem CAT/MUM pairs, it runs the
following exact SignTool operations and requires exit 0 from both.
The raw output records chain, timestamp and hash evidence. A failed
verification leaves the checkpoint blocked. [Microsoft SignTool verification](https://learn.microsoft.com/en-us/windows/win32/seccrypto/using-signtool-to-verify-a-file-signature)

```powershell
& $signtool verify /pa /v .\kb2999226-verification\inner\update.cat
& $signtool verify /pa /v /c .\kb2999226-verification\inner\update.cat .\kb2999226-verification\inner\update.mum
```

Return `kb2999226-verification\verification.log` and
`kb2999226-verification\verification.json` for review. Expect a Microsoft
signer chain, successful signature and member results for all eight
pairs, and
`AUTHENTICITY_PASS sha256=43234d2986ca9b0de75d5183977964d161a8395c3396279ddfc9b20698e5bc34 catalogs=8`.
Report any warning or failure with its raw output. The JSON is a
handoff record, and the transcript and its provenance must be reviewed
before using it to authorize media creation.

## Stock controls

```bash
bash tools/build-ucrt-probes.sh
nix develop --offline .#default --command bash tools/run-import-redirection.sh lab --ucrt-stock
# In another terminal, once the guest desktop is ready:
nix develop --offline .#default --command python3 -B tools/qmp-lab.py build/m2/ucrt-stock/lab run
# After W76UCRT-END:
nix develop --offline .#default --command python3 -B tools/qmp-lab.py build/m2/ucrt-stock/lab powerdown
```

Both probe binaries matched repeat builds with pinned GCC 16.2.0 and
MinGW-w64 14.0.0. PE inspection found i386 and AMD64 images importing
only KERNEL32 and msvcrt. x86 SHA-256
`01ae6023e0b6164f0bd9e334b08db8292c75a261da5a206bcfdb2d9d49eb5fe0`.
x64 SHA-256 `e8f0bd1126158fe65674959df1e47c2ccfe486b8835c60abb060919c3b698525`.
The stock-only ISO, SHA-256
`75f00aa9112e633708392181b29cd0645a49b752e358cedc5a33a7a5cacaf08c`,
contained only the two probes and the stock command file. The run
recorded checkpoint b6b26fd with worktree changes. The stock manifest
records the exact source and binary hashes used.

Both architectures passed on the stock Windows 7 SP1 x64 6.1.7601
guest on the same offline KVM profile as M2.5. The separately named
`win7-m2-ucrt-stock-lab.qcow2` overlay performed 38 lookups per
architecture, including positive and negative controls and observational
module/owner queries. The tested UCRT modules were absent. Name-based
`SetWaitableTimerEx` resolution through the threadpool API-set DLL and
the three process-thread attribute lookups through the processthreads
API set resolved to the matching System32 or SysWOW64 KernelBase
export owner. Explicit system-path loads for those physical API-set
files returned 1114, despite the files being present. These are
specific `LoadLibraryW`/`GetProcAddress` observations. The APIs were
not invoked.

Serial SHA-256 is
`2e201e8979ace4749c468151265dd7e922b257632e19bee428f3c192a4b2d309`.
QMP recorded a clean guest shutdown. QEMU exited 0, the stock overlay
check passed, and the baseline SHA-256 matched
`180e6901b8e1026b93afa1dab616d85d6c22c0126745f332649d5ce29ad743ae`
before and after the run. Raw stock evidence is under
`build/m2/ucrt-stock/lab/`.

## Phase C procedure after authenticity PASS

1. Review the returned evidence, then run
   `nix develop --offline .#default --command bash tools/prepare-ucrt-media.sh <evidence-directory>`.
   This checks the reviewed receipt, MSU pin and stock build manifest.
   The missing-receipt rejection was exercised and created no ISO.
2. Launch each role independently with
   `nix develop --offline .#default --command bash tools/run-import-redirection.sh lab --ucrt`
   or the corresponding `staging` invocation. The runner caps QEMU
   time at 1,800 seconds. Use an elevated native guest Command Prompt
   and run `D:\run.cmd`. The command file captures DISM, QFE and Setup
   event inventories, checks the transferred hash, runs WUSA only once,
   records its exit code, and requests a reboot for exit 0 or 3010.
   On the next boot, run the same optical command as administrator.
   It verifies a different boot, Installed state and no CBS reboot
   pending, then runs the two probes. On any failure preserve the
   overlay and its logs. A completed install is not inferred from WUSA
   alone.
3. After the final success marker, shut down normally. In the pinned
   Nix shell run `bash tools/collect-win7-exports.sh --ucrt lab` and
   `bash tools/scan-ucrt.sh lab`, then repeat using `staging`. The
   collector reads the cold overlay's backing chain, verifies the
   original base and extracts System32/SysWOW64 and servicing logs
   without mounting the guest. The scanner makes separate updated
   catalogs and four CPython dependency reports per overlay. It also
   scans the UCRT system cohort separately and records before/after
   hashes. Compare LAB/STAGING and the original catalogs. Keep both
   overlays, checksums and logs outside Git. Set aside the updated
   overlays to return to stock.

**PASS** for official download and data extraction, repeat probe
builds, stock controls, the missing-evidence gate and baseline integrity.
**FAIL** for the superseded confirmation-page URL; recovered from the
official product page. **BLOCKED** for trusted package authenticity
pending the supported verification VM. Servicing media creation, WUSA,
servicing reboot, post-install probes and post-install rescans were
**NOT RUN**. CPython execution and modification were **NOT RUN**.
