# Windows 7 Universal CRT prerequisite plan

**Status.** Planning only. Acquisition, signature verification, servicing,
reboot, and post-update probes are NOT RUN. On 2026-12-08 the maintainer explicitly approved KB2999226 AMD64 installation on separate disposable LAB/STAGING overlays, conditional on successful package authenticity verification. No other prerequisite or host change was authorized. Verification and applicability gates remain; stop if blocked.

## Select and verify the official package

Use the Windows 7 SP1 AMD64 package `Windows6.1-KB2999226-x64.msu` from
Microsoft Download Center ID 49093. The architecture is selected for the
guest OS. Both the native and WOW64 runtime components are verified on the
same x64 guest. Do not select the x86 MSU for a WOW64 process. Microsoft
documents SP1 as the Windows 7 prerequisite and states that a restart may
be required. Later UCRT packages and Visual C++ redistributables are distinct
experiment inputs. [AMD64 Download Center entry](https://www.microsoft.com/en-us/download/details.aspx?id=49093)
· [KB2999226 prerequisites and file inventory](https://support.microsoft.com/en-us/servicing/os/windows/2020/04/update-for-universal-c-runtime-in-windows)
· [Microsoft UCRT deployment guidance](https://learn.microsoft.com/en-us/cpp/windows/universal-crt-deployment)

1. Acquire the package on a networked host from the publisher's link over
   HTTPS. Record retrieval time, source page, actual payload URL after
   redirects, file name, byte size and SHA-256. Keep it outside Git.
2. On a trusted, supported Windows verification system, use a pinned
   Microsoft SDK SignTool. Record the Authenticode result for the MSU
   where recognized, and unpack the MSU and contained update CAB as data
   into a scratch directory. Verify the signed package catalog with
   `signtool verify /pa /v <package.cat>`. Use
   `signtool verify /pa /v /c <package.cat> <member>` for applicable
   catalog members, including the package manifest where listed. Retain
   the raw output, signer chain, timestamp, digest and package identity.
   The catalog signature and membership checks establish more than a
   locally calculated download hash. A missing, invalid or unverifiable
   required signature is BLOCKED. Service the guest only with Windows
   signature validation enabled. [Microsoft SignTool verification](https://learn.microsoft.com/en-us/windows/win32/seccrypto/using-signtool-to-verify-a-file-signature)
3. Confirm the inner package identity is KB2999226 for AMD64 Windows 6.1,
   and record the edition, service pack, package list, current UCRT
   presence and pending servicing state on the fresh overlay. Check
   applicability and supersedence in Windows servicing. Keep any
   requested prerequisite or trust remediation separate for approval.

## Approved run and verification

1. After approval, create `win7-m2-ucrt-lab.qcow2` and
   `win7-m2-ucrt-staging.qcow2` independently from the frozen M0 disk.
   Verify the base SHA-256 and record each backing chain. Keep the
   stock hardware profile and NIC absent. Attach the verified package
   on read-only data media and reverify the transferred bytes.
2. Collect `ver`, `dism /online /get-packages /format:table` and
   `wmic qfe` before applying the package. Run the built-in Windows
   Update Standalone Installer elevated on the disposable guest. Use
   e.g. `wusa.exe D:\Windows6.1-KB2999226-x64.msu /quiet /norestart`
   with a waiting launcher, record the exit code and retain setup and
   CBS logs. Treat inapplicability, signature errors and timeout as
   separate outcomes.
3. Reboot the overlay normally after the install attempt, recording
   whether WUSA or servicing requested it. Recheck servicing after
   reboot. Require an installed state and no outstanding reboot for
   this update before taking post-update measurements. Shut down
   normally before extracting data.
4. Collect updated native and WOW64 export catalogs from the cold
   overlay and compare them to the frozen catalogs. Verify file hashes,
   versions, machines and forwarders for `ucrtbase.dll` and newly
   available `api-ms-win-crt-*.dll` in both directories. Rerun the same
   A01/A02 static scans with output paths separate from M2.3.
   Inspect normal/delay imports of the newly updated UCRT modules as a
   separate system dependency scan. In a copy of the updated catalog
   omit duplicate entries for the system modules supplied as scan
   inputs, so analysis does not manufacture local/stock collisions.
5. Probe representative physical contracts with owned x64 and x86
   `LoadLibraryW`/`GetProcAddress` controls, recording the DLL and
   symbol, module path, architecture, success or error codes, and
   any redirected provider. Verify an absent-contract negative control
   and repeat the owned stock smoke tests. Keep the PathCch prototype
   off these overlays. Any CPython runtime experiment requires
   separate authorization.
6. Recheck the frozen base hash, preserve both logs and cold overlays,
   and detach the transfer ISO. Roll back by setting aside the
   prerequisite overlays and booting a fresh overlay with the original
   package set.
