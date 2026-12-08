# w76base prototype — IsWow64Process2

This is an independent experimental API implementation, parallel to M1 external-layer research. It does not complete M1 or M2 and does not incorporate VxKex code. The Windows76 project license is still pending. No third-party package is installed or redistributed.

## Contract and scope

Microsoft documents a process handle with query access, a required process-machine output, an optional native-machine output, and a BOOL result with extended error on failure. See [IsWow64Process2](https://learn.microsoft.com/en-us/windows/win32/api/wow64apiset/nf-wow64apiset-iswow64process2), [IsWow64Process](https://learn.microsoft.com/en-us/windows/win32/api/wow64apiset/nf-wow64apiset-iswow64process) and [GetNativeSystemInfo](https://learn.microsoft.com/en-us/windows/win32/api/sysinfoapi/nf-sysinfoapi-getnativesysteminfo).

The prototype is deliberately restricted to Windows 7 on AMD64. It queries the supplied process using IsWow64Process and maps a WOW64 process to I386, a native process to UNKNOWN, and the native architecture to AMD64. It propagates failure from the legacy API, supports omission of the optional output, explicitly rejects a NULL required output, and rejects other native architectures. The NULL-output failure policy is an implementation choice, not a confirmed native Windows result. Arbitrary invalid non-NULL pointers, ARM, native x86 Windows, modern reference behavior, and process lifetime races are not validated. Success last-error is unspecified. The named DLL exports the undecorated IsWow64Process2 with WINAPI calling convention.

## Verification

The test deliberately loads the matching DLL from the transfer medium via an explicit path. It checks the stock export is absent before and after the test, self and opposite-bitness owned child queries, optional native output, query-limited child handle, invalid NULL process handle versus the legacy API, child cleanup and DLL unload. It has a bounded child wait. A whole-process hang still needs a manual host deadline. No kernel changes, system DLL replacement, global hooks or system installation occur.

Build from the repository root:

```sh
bash tools/build-w76base.sh
```

The build produces x86 and x64 DLLs and test executables, repeat comparisons, PE reports, hashes and a read-only transfer ISO. Review the four PE reports before running. Expect correct architecture and OS/subsystem 6.1, the exact undecorated DLL export, and only stock-compatible runtime imports. The executable must not statically import the modern function. Check the x86 export alias particularly carefully. Build scripts have not yet been executed.

After T0 review:

```sh
nix develop --offline .#default --command bash tools/run-w76base.sh lab
```

Inside the guest run `D:\run.cmd` from CMD (use the actual CD drive letter), then shut down normally. Inspect build/m1/w76base/lab/serial.log for both architecture exits 0 and W76BASE-SUITE-END aggregate=0, plus all individual PASS records. A successful QEMU exit alone is insufficient. Verify base hash and repeat using staging after review. Keep the existing M1 stock probe overlays intact. Do not boot or modify the frozen base.

## Status

T0 and T1 prototype: NOT RUN. No application compatibility claim. External VxKex evaluation remains blocked on rights and build provenance. The first prototype test covers selected documented behavior, not full API equivalence or transparent application compatibility.
