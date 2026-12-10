# M3.3-D cross-layout build and handoff

Starting checkpoint `8a182dd7b94b413fe406b1fda1197e93a9c93b17`. The held-out 96/120/144/192 readings remain the target oracle and the prior 144/192 unaware settings remain source evidence. [Held-out report](2026-12-10-m3-w76dpi-layout-heldout.md) · [Runtime report](2026-12-10-m3-w76dpi-layout-runtime.md) · [Updated contract](../research/graphics/w76dpi-cross-layout.md)

## Coverage and verification

| Focused host corpus, 504 calls | M3.3-C | M3.3-D |
|---|---:|---:|
| Successful API returns | 200 | 350 |
| Explicit unsupported results | 304 | 154 |
| Successful returns differing from measured target | 12 | 0 |
| Successful returns equal to measured target | 188 | 350 |

The increase of 150 successful calls comprises 90 ordinary frame, caption, caption-button-height and menu metrics, 12 aware small-caption metrics, 36 ordinary/menu rectangles and 12 aware tool rectangles. Both versions ran their actual C entry points on the host against stubbed live settings and legacy controls. M3.3-C's 12 wrong values are four scrollbar axes from 120 to 144 and four each from 144 to 120 and 192. Historical runtime totals used a broader corpus and are distinct from this controlled comparison.

| Check | Status |
|---|---|
| Host corpus, same-context legacy controls, rounding and failure checks with UBSan | PASS |
| NCM/legacy disagreement, legacy geometry mismatch, missing integer anchor, ambiguous anchor and composition-off refusal | PASS on host substitutes |
| Cross-context overflow and unchanged invalid/refused RECT | PASS on host substitutes |
| Windows 7 focused guest corpus and regression function calls | NOT RUN |
| VM execution/modification and full disk hashing | NOT RUN |

From the topic checkout, use the fixed baseline source for the comparison. Rebuild historical M3.3-C guest media at its own commit. Its runner expects the earlier refusal policy.

```bash
mkdir -p build/m3/cross-host
git show 8a182dd7b94b413fe406b1fda1197e93a9c93b17:src/w76dpi/layout.c > build/m3/cross-host/baseline.c
flags=(-std=c17 -Wall -Wextra -Werror -fsanitize=undefined -Ilab/layout-host -Isrc/w76dpi)
gcc "${flags[@]}" -DBASELINE lab/w76dpi-cross-test.c build/m3/cross-host/baseline.c -o build/m3/cross-host/baseline
gcc "${flags[@]}" lab/w76dpi-cross-test.c src/w76dpi/layout.c -o build/m3/cross-host/current
for variant in baseline current; do
    build/m3/cross-host/"$variant" > build/m3/cross-host/"$variant".log
    tail -1 build/m3/cross-host/"$variant".log
done
bash tools/build-w76dpi-cross-layout.sh
sha256sum --check build/m3/w76dpi-cross-layout/SHA256SUMS
cmp build/m3/w76dpi-cross-layout/{media,repeat}.iso
```

## Deterministic media

MinGW GCC 16.2.0 and Binutils 2.46, with xorriso 1.5.8.pl02. Two builds of every binary and both ISOs matched byte-for-byte. The six PE reports and raw headers passed machine, PE magic, version 6.1, subsystem, zero timestamp, ASLR/NX and import-group checks. The four names and exact ordinals matched both prior definitions. The aware manifest is embedded only in the aware fixtures. No awareness setter or static modern DPI import was found. The previous DPI query C file and both export definition files compare unchanged against the starting commit. One intermediate fixture build failed for a missing integer-limit header. The corrected final build passed.

| Artifact under `build/m3/w76dpi-cross-layout/` | SHA-256 |
|---|---|
| `media/x86/cross-aware.exe` | `e4efc614aba9c452be2d4da3b12130bbb57ade3b37745b196e16a791d142ccbe` |
| `media/x86/cross-default.exe` | `5531fd22fb597a8c1a53159d774071ba91f1e1bf6dbaa293eb4768f741f45d7d` |
| `media/x86/w76dpi.dll` | `d56c0facafb59c06d7687754d3bd6ffddd63e54e69ad48c5d5c588f5a9e5f38b` |
| `media/x64/cross-aware.exe` | `bf99f3f81ecbee12d25bcee7e911ee2409129452df9244e5079c8af44dbf14fc` |
| `media/x64/cross-default.exe` | `83134228ca3ee10cbf1f7726df8c198cb7ea35afcea93f911e5905d839b780c3` |
| `media/x64/w76dpi.dll` | `9cb26144ea2a48a0491113ffc071884c04641f8d7a14fce69e702597611c1973` |
| `media/run.cmd` | `8c0df10c505302d098a602aefdfb3e8eeeee82ec51b5d4b2b79c1e498d4d305d` |
| `media.iso` | `a5a2c469583aba7a0855a1f5a506169cbaf3d9165a6cb476ae9b5ed2d21d12e1` |

The full build manifest, compiler logs and six PE reports remain in ignored local output.

## Manual GRAPHICS-LAB commands

Attach the data ISO read-only in the existing offline one-monitor Aero profile. Record the OS/update set, snapshot, DPI, resolution and file hashes. Use the normal display UI and sign back in to change the session scale. Run 144 first. Use a separate verified 192 session for the normalization repeat. Either command tests all four target DPIs from that one session. Avoid concurrent settings changes. Use the actual optical drive in place of D.

```bat
cd /d D:\
for %A in (x86 x64) do @for %F in (w76dpi.dll cross-aware.exe cross-default.exe) do @certutil -hashfile %A\%F SHA256
run.cmd 144
rem Run in a separate, manually selected and verified 192 DPI session.
run.cmd 192
```

The runner gates default callers on the two fresh manifest-aware controls. Record actual awareness and the NCM row; a mismatch above 96 is a setup block. Each completing caller runs 84 corpus queries and independent legacy checks, then records prior system/owned/invalid DPI queries, the four name/ordinal pairs and failure-atomicity checks. A successful aware caller has 63 supported corpus calls and 21 expected refusals. An actually unaware caller has 49 supported calls and 35 expected refusals. Compare with the printed literal values and preserve all disagreements, including changed live settings. Save the printed `%TEMP%\w76-cross-*.txt` path and detach the ISO. Keep both prior VMs and baseline evidence intact. Routine structural verification suffices for this test.
