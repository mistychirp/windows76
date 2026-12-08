# M2.8 — CPython 3.11.9 app-local runtime

The dedicated topic branch `m2/cpython311-runtime` starts at
`e05a9b7a59e514e053c7a8b6bd5844ad323758ce`. The owned runtime harness is
`a163faf`. The target is Windows 7 Ultimate SP1 x64 6.1.7601 with the previously
verified KB2999226 servicing state, tested with native AMD64 and WOW64 x86
processes. [Runtime plan](../research/compatibility/cpython311-runtime-plan.md)
· [M2.7 evidence](2026-12-08-m2-cpython-integration.md)
· [UCRT parent evidence](2026-12-08-m2-ucrt-servicing.md)

## Input and media verification

**PASS.** Both official embeddable archives passed the existing publisher MD5,
pinned SHA-256 and ZIP CRC checks. Safe extraction materialized 33 original
files for x86 and 34 for AMD64. Each positive directory contains a byte-for-byte
copy of its corresponding negative directory and one additional DLL.
[Original archive provenance](2026-12-08-m2-dependency-inventory.md)

| Input | SHA-256 |
|---|---|
| `python-3.11.9-embed-win32.zip` | `daf24de7fb3b173e94e56a201d3f38dfedebbdc7ed1925f7aeb8ed588e2b4189` |
| `python-3.11.9-embed-amd64.zip` | `009d6bf7e3b2ddca3d784fa09f90fe54336d5b60f0e0f305c37f400bf83cfd3b` |
| x86 parity v1 DLL | `e07931aaaef83b02f591c2bfe42d218cfbd1ffdac0bebef7b5faab85c427a6a9` |
| AMD64 parity v1 DLL | `c0596bdffefd3f6dbc953fc3e3a4784ac74be0bf1c3a8daf573f07d10ee62cc5` |
| Transfer ISO | `82f62670bd675575968b59b6e871737359ad00f0b52ffbaac1b598e95ad22ee5` |

The PE check verified matching machines and optional header types for
`python.exe`, `python311.dll`, and the provider. Both original
`python311.dll` import descriptors for `api-ms-win-core-path-l1-1-0.dll`
contain exactly `PathCchCombineEx`, `PathCchFindExtension` and
`PathCchSkipRoot`. Each provider exports those three names directly
and imports `GetProcessHeap`, `HeapAlloc` and `HeapFree` from
`KERNEL32.dll`. The parity DLLs were copied under the exact contract name
only in the positive directories. The two unchanged legacy executables
passed their M2.2 hash checks before staging.

## Reproduction

Prepare the read-only ISO from the existing local archives, parity binaries,
and controls using the pinned Nix shells. Run the guest launch commands in
separate host sessions. Review LAB before starting STAGING.

```bash
nix develop --offline .#default --command bash tools/prepare-cpython311-media.sh
nix develop --offline .#default --command bash tools/run-import-redirection.sh lab --cpython311
nix develop --offline .#default --command bash tools/run-import-redirection.sh staging --cpython311
```

With `run=build/m2/cpython311/lab` or `run=build/m2/cpython311/staging`,
use the QMP helper from a separate terminal. Inspect the attached disks,
KVM and network state. Wait for the desktop, then start `D:\run.cmd`.
After the serial transcript has captured the outcome, power down the guest.

```bash
nix develop --offline .#default --command python3 -B tools/qmp-lab.py "$run" inspect
nix develop --offline .#default --command python3 -B tools/qmp-lab.py "$run" run
nix develop --offline .#default --command python3 -B tools/qmp-lab.py "$run" powerdown
```

The launcher uses QEMU 11.1.2 with KVM and SeaBIOS, a local QMP socket,
no guest NIC, a read-only ISO and a 600-second host timeout. Each directly
launched guest process has a 45-second bound. The two negative processes
run before the positive cases. Each interpreter starts from its own application
directory with `PATH` restricted to System32 and `-E` to ignore Python
environment variables. The runner records whether CreateProcess failed
or a created process exited with a loader or application status. A failed
control or workload stops the suite. The workload calls
`GetModuleHandleW` and `GetModuleFileNameW` for the expected DLL to read the
already-loaded module path. Its writable scratch directory is on the
disposable child, and the original runtime files remain on optical media.

## LAB result and stop point

| Check | LAB AMD64 | LAB WOW64 x86 | STAGING |
|---|---|---|---|
| Unchanged legacy control before experiment | PASS, exit 0 | PASS, exit 0 | NOT RUN |
| Negative control without provider | PASS, loader exit `0xc0000135` | PASS, loader exit `0xc0000135` | NOT RUN |
| Positive startup and version | PASS, `Python 3.11.9`, exit 0 | NOT RUN | NOT RUN |
| Workload with provider | FAIL, `_ctypes` import, exit 1 | NOT RUN | NOT RUN |
| Loaded provider path | BLOCKED by diagnostic import failure | NOT RUN | NOT RUN |
| Unchanged legacy control after experiment | NOT RUN | NOT RUN | NOT RUN |

Both negative CreateProcess calls started processes that then returned
`STATUS_DLL_NOT_FOUND` (`0xc0000135`) before printing any CPython output.
Adding the single parity DLL to the AMD64 application directory allowed
the same pinned executable to print its version and exit 0. The positive
workload then started the interpreter and produced this traceback:

```text
Traceback (most recent call last):
  File "D:\smoke.py", line 2, in <module>
    import ctypes
  File "ctypes\__init__.py", line 8, in <module>
ImportError: DLL load failed while importing _ctypes: The parameter is incorrect.
END positive-workload-x64 exit=0x00000001
unexpected result; stopping suite
W76PY311-SUITE-END aggregate=1
```

This is an exception during Python execution, distinct from the negative
loader exits. The diagnostic uses `ctypes` before collecting the module
path, so the failure also prevented the remaining standard-library,
arithmetic, JSON, path, Unicode file and subprocess assertions. The
positive version output establishes startup with the added provider on
AMD64. The exact loaded path remains unverified. In the existing M2.6
AMD64 inventory, all 236 direct `_ctypes.pyd` import records have either
a matching export or a physical API-set candidate. Those static results
do not establish the failure's cause. No follow-up guest workload was
run after this failure. STAGING was neither created nor booted.

The next review should consider an owned external module enumeration
probe against the live interpreter so path verification can proceed
independently of `ctypes`. Isolate `import _ctypes` from the rest of the
owned workload in a fresh authorized child before proposing a workaround.

## Integrity and preserved evidence

Disk headroom was about 49 GiB at the start and 48 GiB at completion.
The launcher enforced its 4 GiB minimum before creating the child. No RAW
disk or standalone NTFS scratch image was created. QMP verified KVM was
enabled, the expected ISO was attached read-only and the network was
empty. The verified chain was:

```text
lab/local/win7-m2-cpython311-lab.qcow2
  -> lab/local/win7-m2-ucrt-lab.qcow2
     -> lab/local/win7-baseline.qcow2
```

QMP captured `guest-shutdown`. QEMU exited 0, and the separate LAB host
launcher returned 1 for the failed suite. The post-run qcow2 check
reported no errors. Both UCRT parent hashes and the frozen baseline hash
matched before and after the LAB run. All 155 media manifest entries
passed the post-run check, and a separate comparison matched every
extracted original file in both directories to its corresponding ZIP
member byte-for-byte.

| Disk | Verified SHA-256 |
|---|---|
| Frozen baseline | `180e6901b8e1026b93afa1dab616d85d6c22c0126745f332649d5ce29ad743ae` |
| KB2999226 LAB parent | `a76d850d2ed1db6789cd349a95604962ad5d0865c580d34b38d2fcf5fbec3de3` |
| KB2999226 STAGING parent | `12f8efc31382603b928d655a3036ded77ee266b65b9a39d7fdea6fd2b15abe91` |

The 1,133-byte serial log has SHA-256
`c7db49a3ea346019f7ec4330cc0bbe6c11e67f79c725df1f1b36e0c88d32d048`.
It is stored with the QMP captures, chain JSON, exit code and post-run
checks in `build/m2/cpython311/lab/`. The standalone host transcript is
`build/m2/cpython311/lab-host.log`. Preserve the named LAB child with
these files for review. A repeat requires a new disposable child and
output directory. All proprietary application media and Windows images
remain outside Git.
