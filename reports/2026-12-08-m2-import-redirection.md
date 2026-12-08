# M2 Windows 7 static import redirection

Date: 2026-12-08. Checkpoint: `4914e342d37ef83789dc07b13439d12bff2c06cd`.
Experiment: `m2/import-redirection-poc`, implementation `359e5a4` and
Unix QMP runner `075bcd9`. Host: NixOS x86_64 on Intel Core i7-6700HQ.
Lab target: Windows 7 Ultimate SP1 x64 6.1.7601, recorded media package set
KB2534111 and KB976902. See the [frozen M0 baseline](2026-12-08-m0-offline-baseline.md)
and [fixture design](../research/compatibility/import-redirection-poc.md).

## Build and static verification

From the repository root, with the pinned shells already realized:

```bash
bash tools/build-import-redirection.sh
sha256sum --check build/m2/import-redirection/SHA256SUMS
```

The build uses the unchanged Nix lock (nixpkgs
`2786a2a72088ecf32aea5b3ec52099e6a7cff78f`), GCC 16.2.0 for both MinGW
targets and xorriso 1.5.8.pl02. All ten binaries matched their repeat
builds byte for byte. ISO repeat equality and cross-host repeat equality
were NOT RUN. The w76base DLLs matched the previously recorded M1 hashes.

The pinned objdump reports (`build/m2/import-redirection/pe-*.txt`) and
the build-time PE verification showed that the originals have PE32/i386
and PE32+/AMD64 headers respectively and one KERNEL32.dll import
descriptor. The redirected copies have the same three import names
under w76proxy.dll. Each matching proxy exports only the three required
names, with the two legacy names forwarded to KERNEL32 and
IsWow64Process2 forwarded to the matching w76base DLL. The GNU linker emits
an empty proxy import table containing a null descriptor. The first
static attempt treated that table as unsupported, then passed after
validating the descriptor list as empty.

An independent byte comparison confirmed the only change was the 12-byte
DLL name field at file offset 0xa88 (x86) or 0xca8 (x64). Negative checks
on each architecture rejected a truncated header, out-of-range e_lfanew,
an unmapped RVA, an altered input hash, an altered proxy forwarder and an
existing output hard-linked to the original. The rejected rewrites left
the original intact.

| Artifact | SHA-256 |
|---|---|
| `media/x86/original.exe` | `902eabde84312456d09c90658ba9ffc65136b01899a6f2c4b50fabc30a9c6b11` |
| `media/x86/redirected.exe` | `db44670c66702085a466321629a57500ad9b90edb68287229a65bc9ea3e585ce` |
| `media/x86/runner.exe` | `7f00edecc147aceb686c99ae41973be5499875df84de8db24ca641c3c872d739` |
| `media/x86/w76base.dll` | `c2906d76cbc80b098fb7cc430e62747d3c3afe9d0fd2ee29be17f39a4a006f34` |
| `media/x86/w76proxy.dll` | `617c92907be6adfd13706089220de5d15214672e729ff0618540d56b1139770f` |
| `media/x64/original.exe` | `ba8890b49ef53a51d0836095f5797c05cdf18c82b5896a24a6feb746f874019d` |
| `media/x64/redirected.exe` | `5ac7caeb6439d61917f5737ea7f187d5ca772cb4b558e0fa9a8e6c2c67c9f3fb` |
| `media/x64/runner.exe` | `a45599a57e1e010b7ad1fee97cc3c554362b86449c22980e8924c4d8ad7d2ae2` |
| `media/x64/w76base.dll` | `e9a37e617412b62f873322169aa89895a86c6015bae642a0569dd3bf809389c2` |
| `media/x64/w76proxy.dll` | `fec8142e836f97d457920a5ab6053bbb749658549cbb833550da92f7828a0d54` |
| `media/run.cmd` | `7eb806ecdc60f3f2d296f71928cb7a761f2211bad0a64355be11c95e90905a69` |
| `probes.iso` | `20e0e2bd50ee6ed3570d6648c1c9df06825df85d65c2e931855ecc78ffb864a1` |

## Windows 7 execution

QEMU 11.1.2 used KVM with host CPU passthrough, i440FX 11.1, SeaBIOS,
four vCPUs, 8192 MiB RAM, standard VGA and IDE. The host ran NixOS
26.11.20261121.2786a2a and Linux 7.3.5. QMP confirmed KVM enabled,
an empty network backend list and the ISO attached read-only. Independent
`win7-m2-import-redirection-lab.qcow2` and
`win7-m2-import-redirection-staging.qcow2` overlays each had the
read-only M0 image as their sole parent.

Start the runner in the host context with KVM and Unix socket access.
Run each role once on a fresh overlay.

```bash
nix develop --offline .#default --command bash tools/run-import-redirection.sh lab
nix develop --offline .#default --command bash tools/run-import-redirection.sh staging
```

While each launcher runs, connect to its
`build/m2/import-redirection/<role>/qmp.sock` from a second terminal.
After the guest desktop appears, use the following host-side commands to
send Win+R and type `D:\run.cmd`. Choose the role on the first line.

```bash
python3 - lab <<'PY'
import json
import socket
import sys
import time
with socket.socket(socket.AF_UNIX) as qmp:
    qmp.settimeout(5)
    qmp.connect(f"build/m2/import-redirection/{sys.argv[1]}/qmp.sock")
    with qmp.makefile("rwb") as stream:
        print(stream.readline().decode().strip())

        def send(command, arguments):
            request = {"execute": command, "arguments": arguments}
            stream.write(json.dumps(request).encode() + b"\n")
            stream.flush()
            for line in stream:
                reply = json.loads(line)
                if "event" not in reply:
                    if reply != {"return": ""} and reply != {"return": {}}:
                        raise RuntimeError(reply)
                    return
            raise RuntimeError("QMP disconnected")

        send("qmp_capabilities", {})
        for key in ("meta_l-r", "d", "shift-semicolon", "backslash", "r",
                    "u", "n", "dot", "c", "m", "d", "ret"):
            send("human-monitor-command", {"command-line": f"sendkey {key}"})
            time.sleep(0.65 if key == "meta_l-r" else 0.18)
        print("After W76IMPORT-SUITE-END appears in the serial log, press Enter to shut down.")
        with open("/dev/tty") as terminal:
            terminal.readline()
        send("system_powerdown", {})
PY
```

Each child had a 10-second wait and a two-second cleanup wait. The
QEMU launch was bounded to 600 seconds with a 10-second kill grace
period. Initial attempts with QMP on the controlling terminal stalled
before boot with QEMU stopped. Those empty overlays and metadata were
preserved as `*-stdio-attempt`. The Unix QMP socket recovered the run
without guest or host configuration changes.

| Check | LAB x64 | LAB WOW64 x86 | STAGING x64 | STAGING WOW64 x86 |
|---|---|---|---|---|
| Stock Kernel32 export lookup | PASS, absent | PASS, absent | PASS, absent | PASS, absent |
| Original image startup | PASS, loader status 0xc0000139 | PASS, loader status 0xc0000139 | PASS, loader status 0xc0000139 | PASS, loader status 0xc0000139 |
| Redirected API call | PASS, exit 0 | PASS, exit 0 | PASS, exit 0 | PASS, exit 0 |
| Runner and suite | PASS, exit 0 | PASS, exit 0 | PASS, exit 0 | PASS, exit 0 |

For the stock image, CreateProcess returned a process handle and the
process then exited with STATUS_ENTRYPOINT_NOT_FOUND (0xc0000139),
before the fixture entry point. For the redirected image, the checked
machine pairs were 0x0000/0x8664 on native x64 and 0x014c/0x8664 on
WOW64. The fixture encodes API or value mismatches in distinct exit
codes. The serial transcript therefore records the checked result as an
exit status. Both suites ended with `W76IMPORT-SUITE-END aggregate=0`.

```bash
out=build/m2/import-redirection
cmp "$out"/{lab,staging}/serial.log
sha256sum "$out"/{lab,staging}/serial.log
sha256sum --check "$out/SHA256SUMS"
printf '%s  %s\n' 180e6901b8e1026b93afa1dab616d85d6c22c0126745f332649d5ce29ad743ae \
    lab/local/win7-baseline.qcow2 | sha256sum --check
```

Both serial logs hashed to
`ad54953f6a2c35cec2f7e0c59988448507e91c623b05a20c0d0b7fb47c639029`.
Each guest shut down normally via QMP `system_powerdown` and QEMU
exited 0. The final overlay checks and before/after hashes of the frozen
baseline, original fixtures and ISO passed. Raw transcripts, QMP logs,
backing chains and image checks are local under
`build/m2/import-redirection/{lab,staging}/`. The fixtures and proxy
ran from the optical drive. The experiment made no system DLL changes.
To roll back, set aside the test overlays and detach the transfer ISO.
The base was never booted directly.

T0 build, static verification and input rejection: PASS. T1 owned
fixture execution on both overlays and architectures: PASS. Initial
QMP stdio launch: FAIL before boot, recovered with Unix QMP. No
remaining blockers for this fixture. General application integration,
system regression coverage and hardware testing: NOT RUN.
