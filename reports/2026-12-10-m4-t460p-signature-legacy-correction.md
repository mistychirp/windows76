# M4.2-B.3.1 — Windows PowerShell 2.0 and CLR 2.0 correction

The B.3.1 runtime receipt review and current replacement ISO are in the
[B.3.2 provider correction](2026-12-10-m4-t460p-signature-provider-correction.md).
The build commands below document the historical B.3.1 revision.

The maintainer reports verification of the original B.2/B.3 inputs, both read-only ISOs including their readbacks, and the protected M0 and M2.9 STAGING parent hashes. The fresh QCOW2 child booted offline under the accepted ThinkPad QEMU/KVM profile. The guest reported NT 6.1.7601, native AMD64 Windows PowerShell 2.0 and CLR 2.0.50727.8669. D: was `W76_B3_PAYLOAD` and E: was `W76_B3_TOOLS`. Default effective execution policy was Restricted with all five scopes Undefined. The maintainer used process-scoped RemoteSigned for the bootstrap.

**First bootstrap FAIL.** Its call to `$sha.Dispose()` failed because the CLR 2.0 `SHA256Managed` object exposed no public method by that name. The original runner contained the same call in `Get-Sha256`. SignTool was never reached. Standalone loader compatibility, stock module provenance, all trust controls and native Windows 7 verification remain **NOT RUN**. The original B.3 media and attempt are evidence, and the corrected bootstrap creates a separate directory for each retry.

## Compatibility audit and host checks

| Area | Audit and correction |
| --- | --- |
| CLR 2.0 hash and file handling | Both hash helpers stream through `SHA256.Create()` and `ComputeHash(Stream)`. Public `HashAlgorithm.Clear()` and `Stream.Close()` run in nested `finally` blocks. File and receipt I/O uses CLR 2.0 `System.IO` APIs. PowerShell 7 host checks hashed the known bytes `abc` in both helpers and reopened the inputs exclusively to check cleanup. The 2.0 reference metadata exposes `Clear`, `ComputeHash` and `Close`; the public parameterless hash `Dispose` is absent. [Microsoft HashAlgorithm.Clear versions](https://learn.microsoft.com/en-us/dotnet/api/system.security.cryptography.hashalgorithm.clear?view=netframework-4.8) · [Microsoft explicit legacy IDisposable implementation](https://learn.microsoft.com/en-us/dotnet/api/system.security.cryptography.hashalgorithm.system-idisposable-dispose) |
| PowerShell language and cmdlets | Reviewed both scripts against the PowerShell 2.0 language surface. Uses version-2 strict mode, `try/catch/finally`, splatting, arrays, hashtables, and explicit continuation on multiline Boolean expressions. Uses stock file/registry provider operations with known paths, ASCII/UTF-8 content parameters, WMI `Win32_OperatingSystem` and `Win32_QuickFixEngineering`, and `Import-Csv -Path -Delimiter` for the pinned table. Uses no `Get-FileHash`, CIM, `Get-Content -Raw`, `$PSScriptRoot`, or newer constructor syntax. Registry reads still depend on the stock guest account's access. [Microsoft PowerShell 2.0 language specification](https://www.microsoft.com/en-us/download/details.aspx?id=9706) · [Microsoft splatting version history](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_splatting) |
| Store and version inventory | Reads stock certificate stores using the typed `StoreLocation` constructor and `OpenExistingOnly` (read-only access value zero) with `Close()`. The runner reads version resources through the CLR 2.0 `FileVersionInfo.GetVersionInfo` API to avoid dependence on extended PowerShell file properties. It records PowerShell, CLR, pointer size and effective policy with the guest receipt. |
| Observer and receipts | The pinned PE32+ observer has no CLR dependency. Its existing 70 normal imports resolve against the accepted Windows 7 export catalog. The observer waits on the single debug child, captures original stdout and stderr to separate new files, then writes the unsigned Win32 child-exit receipt. The runner captures the native process exit immediately, compares signed and unsigned representations, and requires both streams and a valid matching child exit before admitting provenance. Missing, malformed or duplicate exit rows cannot produce PASS; help output is read from both streams. No Windows API or observer byte change was needed. [Microsoft debugger event behavior](https://learn.microsoft.com/en-us/windows/win32/debug/debugging-events) · [Microsoft file-handle path API requirements](https://learn.microsoft.com/en-us/windows/win32/api/fileapi/nf-fileapi-getfinalpathnamebyhandlew) |
| Controls gate | The one-command launcher exposes only the controls path. Bootstrap folders under `C:\W76-B3-1\run-*` are exclusive and printed before work starts. A zero exit still requires review of actual SignTool semantics and the recorded module provenance before any explicit `-RunPrimary` invocation. |

Inspected the Mono 11.3.0 **2.0 API reference metadata** from the retained Nix Wine package. This was a file-only check, with no Wine or Windows execution. `mscorlib.dll` SHA-256 `c126f01e3d9b20294b019641fea442488f8c59ae5444dabaae85f93790126e17` and `System.dll` SHA-256 `3b2dbbdb3c4779b30cd805b5b5a452e68f9f30baac4f8a72ee566be767475a37`. The host test checked the named reference methods and exercised the runner's receipts with a synthetic shell child. Exits 0, 1, 2 and 37 and distinct streams passed. Five negative cases blocked as expected (malformed receipt, mismatched exit, absent receipt, absent required providers and launch failure). The prior six provider controls and 24 command-vector checks also passed. PowerShell 7.4.13 execution covered those host checks only. The real PowerShell 2.0 launcher, Windows argument binding, debugger capture and Win7 CBS/WMI runtime are still unverified.

## New private tools ISO

Build from the topic checkout with xorriso 1.5.8.pl02 and the already pinned observer and SignTool.

```bash
out=build/m4/driver-signature-native-b31
bash tools/build-t460p-signature-legacy-iso.sh "$out" \
  build/m4/driver-signature-native-b3-handoff/media/signature-module-observer.exe \
  build/m4/signature-test-tools/10.0.19041.1/signtool.exe
(cd "$out" && sha256sum --check SHA256SUMS)
pwsh -NoLogo -NoProfile -File tools/test-t460p-signature-legacy.ps1 -LegacyApi "$legacy_api"
pwsh -NoLogo -NoProfile -File tools/test-t460p-native-plan.ps1 \
  -Payload "$PWD/build/m4/driver-signature-verification-b2"
```

Set `legacy_api` to the retained Mono 11.3.0 `lib/mono/2.0-api` directory. The new disc is a private, non-bootable Joliet/Rock Ridge data ISO. Two builds were byte-identical. Full ISO readback matched the staged tree and all five entries in the embedded manifest. The original B.3 staged manifest and the unchanged B.2 payload reverified. No full guest disk hashing was performed in this scope.

| File | SHA-256 |
| --- | --- |
| `w76-b31-tools.iso` (884,736 bytes) | `bff16708ffc7921bbd7fef11f9a0abef425f045f0e86b771a1064652935b855a` |
| ISO `SHA256SUMS` | `c9396444e2c0adbf47ff1c2dcd02e530eda10b83dfa536452ae83ee65850e0fe` |
| `bootstrap.ps1` | `eb12568c5c376bcd8b3390f8dafbf6d255577058179e422f234e8baa5e26ad84` |
| `run-t460p-signature-native.ps1` | `13fa2497f787c3390d25e8f5d6d28d62e479ab3807bb7321b71cb593c98928b9` |
| `run.cmd` (ISO CRLF bytes) | `7b38b99bb71ff82de8d2539954802f8f8ebdc7ecb239c3122420b0d4fde9f0cd` |
| `signature-module-observer.exe` | `f6099ca5d75c888b1849e81c4519ba5147f31d1b652e1b2a96ed8e03e3769eae` |
| `candidate/signtool.exe` | `2ac86024b1fe60edc32f43ac6c21fc94999a023f8a1076e43c0806ac55ec7e1e` |

## Maintainer transfer and guest command

Transfer only `build/m4/driver-signature-native-b31/w76-b31-tools.iso` to the ThinkPad using the same private transfer path. Keep the existing read-only payload ISO and original tools ISO. Run these checks from the directory containing the transferred new ISO:

```bash
printf '%s  %s\n' bff16708ffc7921bbd7fef11f9a0abef425f045f0e86b771a1064652935b855a \
  w76-b31-tools.iso | sha256sum --check
readback=$(mktemp -d "${TMPDIR:-/tmp}/w76-b31-readback.XXXXXXXX")
xorriso -osirrox on -indev w76-b31-tools.iso -extract / "$readback"
(cd "$readback" && sha256sum --check SHA256SUMS)
```

On the disposable offline child, keep D: `W76_B3_PAYLOAD` and replace only the read-only E: attachment with `W76_B31_TOOLS`. For QEMU, replace the prior tools ISO pathname in its existing CD drive argument, preserving the device slot, `media=cdrom` and `readonly=on`. Keep the prior failed attempt and use the accepted NIC-free profile. From the guest's native CMD prompt, type:

```bat
E:\run.cmd
```

Enter the child and parent IDs and NIC state at the prompt. The launcher and its runner use `-ExecutionPolicy RemoteSigned` on their two child PowerShell processes. This applies only to those processes and leaves persistent policy and driver-signature enforcement alone. If higher-precedence policy blocks the script, retain the failure. [Microsoft execution policy scope](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.security/set-executionpolicy)

Return the entire printed receipt directory and the console's numeric bootstrap exit. The original trust-control acceptance criteria still apply. Wait for semantic and stock DLL provenance review before running primary verification. The correction was prepared and host-tested without booting a guest or performing Windows trust verification. [Controls and review rules](2026-12-10-m4-t460p-signature-native-preparation.md#guest-commands--controls-first)
