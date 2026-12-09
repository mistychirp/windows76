# M3.2-D build and diagnostic handoff

Starting checkpoint `f8cb00a` with the maintainer's [M3.2-C runtime evidence](2026-12-09-m3-w76dpi-runtime.md). The [diagnostic plan](../research/graphics/w76dpi-effective-dpi.md) records the rounding model, readiness mechanism, foreign-awareness limits and 12-cell matrix.

| Check | Result |
|---|---|
| Host ratio assertions under UBSan | PASS for 120/144/192, observed 144 ratios, unity, ambiguous range, changing geometry gate, invalid size, contradictory axes and wide integer input |
| Win32 and AMD64 MinGW GCC 16.2.0 diagnostic build and binary repeats | PASS |
| Binutils 2.46 PE inspection | PASS for PE32/PE32+, console subsystem 6.1 and Win7-era DLL dependencies. The prototype queries are resolved dynamically. |
| xorriso 1.5.8.pl02 repeat and media manifest | PASS, byte-identical diagnostic ISO outputs |
| Original control identity | PASS, rebuilt control ISO matches the M3.2-C reported hash and the candidate DLLs are unchanged |
| New diagnostic matrix, peer events on Win7 and live DESKTOP caps reads | NOT RUN |
| VM execution, VM changes and full disk hashing in this session | NOT RUN |

From the topic checkout, use a fresh output directory.

```bash
mkdir -p build/m3
gcc -Wall -Wextra -Werror -std=c17 -fsanitize=undefined \
    lab/dpi-ratio-test.c -o build/m3/dpi-ratio-test
build/m3/dpi-ratio-test
bash tools/build-w76dpi-effective.sh
sha256sum --check build/m3/w76dpi-effective/SHA256SUMS
sha256sum --check build/m3/w76dpi-effective/control/SHA256SUMS
cmp build/m3/w76dpi-effective/media.iso build/m3/w76dpi-effective/repeat.iso
```

| Artifact under `build/m3/w76dpi-effective/` | SHA-256 |
|---|---|
| `media.iso` | `d18b76e195da9e95f9a34c123a9efacb15f62d4d2a47b3c9ddb9241961c05ffc` |
| `control/media.iso` | `859c68e2e7c77d52ec3587be9581e32ff1db1ebabb60cba0aa8e2ce2f5dfa5fb` |
| `media/x86/w76dpi-effective.exe` | `7f463b9a4efd6fc02a28fa782f66442a4fee0fc65e4807b684bd6313cf6c2119` |
| `media/x64/w76dpi-effective.exe` | `0b6ae6dc465ac4d6b048bd11aab5280eb178e4f8cfc0d0e5a36a9dcd62faafdf` |
| `media/x86/w76dpi.dll` | `39ae763bfc9234e38d849bea7c3949d7a98ae707daf34a055f27c718f74f6638` |
| `media/x64/w76dpi.dll` | `0f47c8f596526de8221324cfec070c8fe312311331da1a06d82cafd7434b75af` |

The ignored output directory contains the complete build and media manifests and the PE and compiler reports. The standalone data ISO contains the diagnostic runner and both architecture pairs plus the original corpus and runner under `control/`.

## Manual guest commands

Use the verified diagnostic ISO in offline GRAPHICS-LAB. Select the corresponding scale through Display and sign back in for each change. Set and record the physical resolution for each matrix cell. Replace the drive letter if needed. Verify the copied files and record the mode and lab snapshot with each transcript.

```bat
cd /d D:\
for %A in (x86 x64) do @for %F in (w76dpi.dll w76dpi-effective.exe) do @certutil -hashfile %A\%F SHA256
rem Run one command at the matching current session scale.
run.cmd 96
run.cmd 120
run.cmd 144
run.cmd 192
rem At 1024x768, run the original strict control separately at each matching scale.
control\run.cmd 96
control\run.cmd 144
```

Use the diagnostic filename printed by the runner under `%TEMP%\w76-effective-*.txt`. The original control uses `%TEMP%\w76dpi-prototype-{96,144}.txt`. Preserve the original failure separately and copy logs before repeating the strict control. For each cell check both witness exits before interpreting the observer and peer output. Keep `SETUP-MISMATCH`, `NUMERIC-UNSUPPORTED`, readiness timeouts, unstable samples and UNKNOWN results as distinct observations. Save logs, guest hashes and matrix settings before detaching the ISO. No disk audit is needed for routine runs.
