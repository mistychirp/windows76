# Windows76 Update Engine v0.1.1 / DP1 component model

M5.2-B.1 CBS correction, 2026-12-11. Experimental **offline, per-user, native AMD64** update candidate for accepted Win7 SP1/M2.9. No GUI/network/service/elevation, driver, registry writes, bootloader or trust-store changes. [Runtime handoff](developer-preview-1.md) · [M5.1 closure](../reports/2026-12-10-m5-dp0-runtime.md)

## Image Builder boundary (M6.0)

[Initial-image design](image-builder.md) references the exact accepted DP0 manifest, engine binary and optional inactive w76dpi package; it does not add identities or rewrite W76PKG1/W76STATE1. Standard-user enrollment runs actual native adoption after OS/kit verification; no prefilled state from a captured profile. Microsoft CBS, machine seed and drivers/backend are not per-user engine operations or pointer rollback. Image Builder and completion recipe are preparation/future work, not implemented engine capabilities.

## Project architecture

- **Update Engine:** package verification, adoption, dependency/platform checks, immutable revisions, activation/version state, transaction/recovery and rollback. This iteration implements a bounded v0.1 command-line engine, not arbitrary third-party package installation.
- **Update Center:** future native graphical frontend for that engine; not implemented.
- **Update Repository:** future signed release/package metadata, keys, distribution/availability; no network infrastructure implemented.
- **Image Builder:** future initial OS deployment consuming the same component identities/manifests/dependencies. Initial Windows deployment is distinct from incremental updates; users must not reinstall Windows to gain a component.

DP0 remains the installed integration control. DP1 adds an optional **w76dpi0.1.0** application-local component using exact reviewed M3 bytes. The original DP0 editor, Python and working configuration are never moved/replaced by the engine.

## Commands and scope

`w76update.exe status`, `adopt DP0-MANIFEST-PIN`, `inspect PACKAGE MANIFEST-PIN`, `install PACKAGE MANIFEST-PIN`, `rollback`, `recover`, `launch --opt-in`, `launch --fallback`.

Native path is derived from the current user's LocalAppData shell folder, not arbitrary `--root`/output arguments. Engine data under `%LOCALAPPDATA%\Windows76\UpdateEngine`; adopted DP0 at sibling `DeveloperPreview0`. No elevation needed. The engine executable can be bootstrapped from verified read-only media or copied to the managed `Windows76\Tools\UpdateEngine-0.1.1` path; it does not self-update.

`adopt` checks all immutable files referenced by the independently pinned DP0 manifest. v0.1 admits only the current accepted DP0 manifest `2751cedc1b811a79749b38d32d7358526e5c4006cfff5d38e71b762aa12982a4`. Additional user-created editor files/config may exist; they are retained, not included in immutable hashes. Adopt records DP0 version0.0.0; status reports its known Python3.11.9/editor8.8.8 inputs, not live process enumeration. Changing an immutable file blocks adoption/install/rollback rather than silently absorbing it. Do not update the installed DP0 helpers in place with the corrected source helper; use the separately transferred helper for new smoke receipts.

Native mutations/inspect/launch require Win7 build7601, native AMD64 and read-only direct CBS queries for the seven exact accepted M2.9 primary AMD64 identities in Installed state112 (DWORD type and four-byte size required). The identity table is `src/update-engine/baseline.h`, pinned to the accepted M2.9 servicing/authenticity evidence. No KB-substring enumeration, subpackage acceptance, alternate version or QFE fallback. Every check emits all seven expected identities, numeric open/query errors, value type/size, observed state or unavailable, and per-package PASS/FAIL. Native queries use only KEY_QUERY_VALUE with the 64-bit registry view. This is a baseline compatibility guard, not a full OS hash/servicing authenticity audit. It may block modified/superseded profiles; do not remove the guard just to run. Host tests use a separate `W76_HOST_TEST` binary with synthetic pins/root and failpoints; that binary is never transferred as Windows engine.

## Versioned `.w76pkg` format

**v0.1 is a directory transport**, not ZIP/CAB/EXE. A directory named `w76dpi-0.1.0-amd64.w76pkg` contains `manifest.txt` and exactly two files beneath `app`. The builder enforces the suffix; engine validates contents independent of suffix. There is no archive execution/extraction/parser: passing an archive file is rejected because it is not a directory. Future archive transports must explicitly reject traversal, links, duplicate/case-colliding names and unexpected entries before extraction; none is implicitly supported now.

Canonical metadata:

```text
W76PKG 1
component w76dpi
version 0.1.0
arch amd64
baseline win7-sp1-amd64-m2.9
requires dp0 0.0.0
file <lowercase-SHA256> <decimal-byte-count> app/notepad++.exe
file <lowercase-SHA256> <decimal-byte-count> app/w76dpi.dll
```

Metadata/version/dependency are deliberately exact in this slice. No generic semver resolver, optional scripts, services, uninstall hooks, system ownership or additional components. The manifest's independently supplied SHA256 is verified before parsing; every file size/hash is checked. Native production candidate additionally requires exact reviewed editor/provider digests, so a new version requires reviewed source/pin changes, not just a new metadata value.

Reject malformed/duplicate manifests, unknown metadata, architecture/dependency/baseline mismatch, missing/extra files or directories, case duplicates, traversal/absolute paths, backslashes, ADS/colon, reserved DOS names, trailing dots/spaces, symlinks, junction/reparse points, hardlinked payloads and oversized metadata/payloads. No executable or manifest script runs during inspection/install. SHA256 is an original portable implementation checked against hashlib-derived file pins in tests; source retained. Current package has AMD64 editor/provider only: it cannot load into x86 programs. x86 Python is unaffected, not converted to DPI-aware operation.

## File ownership and activation

- `revisions/<manifest-pin>/`: retained immutable package. Every activation/launch revalidates destination manifest/payload against recorded pin. No package-file mutation after install; engine copies into fresh staging first and never overwrites an existing revision without verification.
- `UserData/<pin>-opt-in/`: separate portable editor workspace made from verified revision; original DP0 `config.xml` is copied once if present, never moved or written. Exact EXE/DLL and portable marker checked at launch. Runtime config, session and trace files belong to the user, not immutable package. Existing workspace state/config is preserved across rollback/reinstall; no automatic config migration back into DP0.
- `UserData/<pin>-fallback/`: isolated negative-control workspace without provider. **`--fallback` intentionally requests adapter routing (`W76_NPP_DPI=1`) while omitting the DLL**, reproducing M3's unavailable-provider arm; it is not the disabled-variable arm. The reviewed adapter must choose upstream fallback. No global environment or app settings are persisted; child environment is scoped and parent restored. It does not fabricate successful DPI calls.
- Original `DeveloperPreview0/`: inspected but never modified by the engine. Original Python and uninstrumented editor remain launchable after update/rollback.
- `state.txt`, `pending.txt`, `history/*.txt`, `engine.log`, `failures.log`, `staging/*`: engine-owned metadata/logs/orphan data. No automatic cleanup/deletion or replacement of user documents.

The engine is not an application sandbox: user-instructed editor save paths and inherited app configuration can direct normal app I/O. Use managed scratch for the test and review config before launch. The automatic engine write set is confined to its managed user tree; no protection against a malicious same-user process racing file checks is claimed. Reparse/linked entries are rejected, including the DP0 config leaf via the full-path ancestor walk.

`install` changes only the active revision pointer after validation. It does **not** auto-run or silently opt into DPI. User explicitly runs `launch --opt-in`. `rollback` swaps current/previous pointers; from first component install it returns to `none` (DP0-only). A second rollback can reselect the retained version only after validation; alternatively `install` the package again. No shell file associations or default editor are changed. No Windows reinstallation, DP0 retirement or Python replacement is involved.

## Transactions and recovery

One OS-held engine lock serializes operations. New package/workspace copies use unique staging directories. Workspace becomes visible only after copy completion; partial copies remain orphan staging, never active. State contains adopted DP0 manifest, current and previous pointers in one strict record. Before activation, a flushed `pending.txt` stores before/after records. State is replaced with an atomic same-directory operation (Windows MoveFileEx with WRITE_THROUGH, metadata file FlushFileBuffers). Receipt/journal is archived after commit. Logs report failures and every native command returns explicit0/1 (process/bootstrap errors may be distinct nonzero).

Every invocation checks a pending journal. If state equals before, retain before; if it equals after, validate active destination and retain committed state. If a committed new revision is invalid and before validates, restore before. Unknown/corrupt/conflicting state fails closed for manual review. Interrupted metadata operations do not silently guess a new installation. State-replacement/log-archive failure can return nonzero **after** activation committed: run `recover`/`status`, do not assume nonzero means nothing changed.

Inactive revision corruption must not block rollback to a valid destination. Damaged bytes are retained, never reactivated without validation. Orphan staging and old revisions remain for inspection and disk usage; manual cleanup is future work. No power-loss guarantee for filesystem/controller caches or hardware failure is claimed. Recovery validates visible bytes; backups/snapshots remain required. Do not delete journal/state to make a test pass. No physical crash tests performed.

## First functional component: exact M3 scope

- w76dpi source `e83ec67522cdcb8a51c8c1241c18d4c5347ed3d4`, reviewed M3.3-D cross-layout report; AMD64 DLL `9cb26144ea2a48a0491113ffc071884c04641f8d7a14fce69e702597611c1973`.
- Npp adapter source `833a009c23832698b998c2719334fd819d375ccf`, upstream8.8.8 `9d87ac96d14d10224d6f8f0c1b3033b1b61cb969`; EXE `e91b387a372572d6ad2b904066471e63dbaee2be880808730346014710f47de9`.
- Prior real-app evidence:3,411 successful routed calls across three APIs; exact private hash/path and export owners; unsupported contexts fall back. At144 DPI, avoids upstream double-scaling of already adjusted metrics (e.g. scroll26 rather than39). This is a **bounded numerical compatibility correction**, not proven visible improvement, full PMv2, universal app support or rectangle API runtime coverage.
- New package adds incremental delivery and isolated activation; does not reimplement/reopen DPI research. Validate one real editor workload at the existing recorded144-DPI context and compare trace routing/results. At96 DPI, routing can pass while the numerical double-scaling benefit is unobservable; label benefit demonstration BLOCKED rather than claiming improvement. No broad scale/monitor campaign required.
- The original 0.1.0 engine loaded natively and status passed; adoption/inspection failed the CBS substring bug. Corrected 0.1.1 CBS execution and package activation/launch on the actual DP0 profile remain NOT RUN. Smallest unresolved experiment is DP0 adoption → package install → actual adapter trace/editor check → Python/control editor → rollback → reinstall; original profile preserved.

## Trust / future secure distribution

Independent pins establish **identity, not publisher authenticity**. The same file supplying both payload and expected hash is not independent trust. Offline v0.1 requires maintainer-vetted manifest/engine pins from a separate trusted record; package contents cannot select their own trust. No certificate/root-store change or signature-enforcement bypass. This is not a production-secure updater.

Future repository must authenticate versioned canonical metadata with offline-controlled root keys and separate release roles, threshold/rotation/revocation/recovery policy, expiration, replay/freeze detection, monotonic version/rollback-index tracking, compatibility/channel policy and explicit user-authorized rollback exceptions. Local version state is not currently tamper-proof or anti-rollback. Network/TLS alone is insufficient. GUI and signing infrastructure are not implemented here. Public redistribution/licensing remains separate; private source/recipe material accompanies retained artifacts. VxKex rights/build readiness stays blocked and is deferred, not a package dependency.
