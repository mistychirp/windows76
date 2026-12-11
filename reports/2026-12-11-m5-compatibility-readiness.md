# M5.3 compatibility readiness checkpoint

2026-12-11. Branch `m5/developer-preview-1`, base `50565a32b4e5a3315cb54ce871f697196d187e9e`. [Decision and concrete workload/controls](../research/compatibility/m53-vxkex-readiness.md) · [M5.2-B reported runtime assessment](2026-12-11-m5-dp1-runtime.md).

## Scope and outcome

**PASS read-only readiness work:** reused existing M1–M3 evidence, reconfirmed selected exact i486 source object and tree in retained bare mirror, rechecked ten relevant source-file identities, inspected actual setup/build/redirect boundaries, rehashed the three selected Firefox input/payload files. No new fork survey, download, upstream script execution, VxKex source build or upstream code incorporation. No modern browser or compatibility success claimed.

**BLOCKED integration:** no affirmative inherited/contributed-source license grant or full bundled-component rights established; lawful exact builder and reproducible output absent; selected setup performs system/machine-level actions outside Update Engine's per-user boundary. Default Explorer activation and configuration task are additional exclusions for any future servicing design. No component package produced, no registry/loader/injection configuration helper added, no elevation or system writes. Existing16 engine tests were not needlessly repeated: production engine, adoption/state/package/history and w76dpi remain unchanged.

**Selected application:** existing A04 Firefox128.0 ESR AMD64 en-US (`20240703235920`, source `4cff37e891cdf778f142fd8005c71b1dd88898b2`), not an already-working DP0 application renamed as improvement. Exact installer/firefox.exe/xul.dll pins match the M3 report. Static Win7 startup barriers are documented; **actual stock and DP1 browser execution NOT RUN**. Real failure must be observed before claiming a launch-rescue target. The current owned DPI and PathCch providers do not implement these browser dependencies.

**Implemented owned artifact:** `lab/m53-browser-workload.html`, SHA256 `371c03df8cfbe5bebfc1748c47273f49053b6795fe67361907898f0a12c60979`, offline deterministic DOM/JS sorting/filtering, Unicode editing, Find and normal Save Page As/reopen checks. No external resource, network code or browser-setting modification. `tools/test-m53-browser-workload.cjs` validates page logic using a minimal DOM stand-in. **PASS host test only; native Firefox/browser rendering/find/save behavior NOT RUN.** The fixture is not a browser, compositor, sandbox or networking test result. Saved textarea persistence is explicitly not assumed.

**Engine evolution review only:** preserve current W76PKG1/W76STATE1 and DP0/w76dpi revision/rollback history unchanged. Document a future explicitly allowlisted per-user second component, versioned migration preserving legacy state/history, per-component rollback and targeted migration/recovery tests. A privileged external layer is a separate approved servicing prerequisite, never an arbitrary-script component or falsely reversible pointer activation. No state migration or engine rebuild justified while second-component admissibility is blocked.

## Reproducible read-only checks

From topic checkout, run Git against the retained bare mirror, never build/execute from an upstream checkout:

```bash
mirror=/tmp/windows76-vxkex-i486-audit.git
rev=c8cc15d1ca1c4bbe64b67395a56f383ddda59b5d
git --git-dir="$mirror" rev-parse "$rev^{commit}" "$rev^{tree}"
git --git-dir="$mirror" ls-tree -r --name-only "$rev"
git --git-dir="$mirror" show "$rev:00-Documentation/Source File Header.txt"
git --git-dir="$mirror" show "$rev:02-Prebuilt DLLs/Readme.txt"
git --git-dir="$mirror" show "$rev:.github/workflows/build.yml"
git --git-dir="$mirror" show "$rev:KexSetup/perform.c"
git --git-dir="$mirror" show "$rev:KxCfgHlp/setcfg.c"
git --git-dir="$mirror" show "$rev:KexDll/dllmain.c"
git --git-dir="$mirror" show "$rev:KexDll/redirects.h"
node tools/test-m53-browser-workload.cjs
sha256sum lab/m53-browser-workload.html
```

Host: existing Linux/NixOS, Node stand-in test; no Windows guest. Private reviewed-file SHA256/size inventory: `build/m5/m53-readiness-a/source-review.json` (10 files), produced with Python `-I`/subprocess Git `show`, no upstream code staged in the repository. Source tree `c5b6fadd546610a32f4d68f86bb5d813a1fb5d99`. Browser file hash reproduction uses retained M3 root `/home/misty/windows76/build/m3/dpi-app-inventory-worktree/build/m3/dpi-app-inventory`:

```bash
root=/home/misty/windows76/build/m3/dpi-app-inventory-worktree/build/m3/dpi-app-inventory
sha256sum "$root/mozilla/128.0esr-Firefox%20Setup%20128.0esr.exe" \
  "$root/mozilla/128.0esr/core/firefox.exe" "$root/mozilla/128.0esr/core/xul.dll"
```

Expected respectively `5bf1a62e5626984a9042e1204bac2e57ac4f0c2fe494a41b4364cb7afecbb62e`, `43053ab5e6c21320412364cf88e67534bd3460b394f9f038e1d95f52e84a9b8b`, `3720d5223b63a2f9763dc37e53eb6b7a35a21b825d0bcaf07311f69b8fa5f3cb`. No new PE scan or large disk reads needed; accepted M3 static results reused, not promoted to runtime evidence.

## Next action and authorization boundaries

Make the pinned13048-byte/51-entry runtime archive accessible for independent review; do not rerun successful M5.2 operations. On the next already-approved offline guest session, one fresh-profile **unlayered Firefox128 DP1** launch/workload establishes the next practical blocker. Separately approved stock control supplies actual Win7 failure evidence. Exact command/workload/acceptance are in the linked readiness note. VxKex-enabled and deactivation arms remain BLOCKED pending affirmative rights, lawful builder/source-output chain and explicit narrowly scoped servicing approval. No security/sandbox weakening is acceptable as a workaround.

No agent guest launch, physical deployment, servicing, kernel/driver work, broad OEM investigation, registry mutation, host configuration change or main merge. Full-image hashing and disk structural verification **NOT RUN** (no guest/image touched). Existing missing host lifecycle receipts, independent staging, native interruption recovery, snapshot rollback, editor bytes, Aero and physical gates remain open. Publication contains owned fixture/test and documentation only. No VxKex/app/proprietary payloads committed; no generated component/install kit.
