# M6.1 read-only inspector findings

2026-12-11. [Usage](../../docs/image-builder-cli.md) ·
[Verification/identities](../../reports/2026-12-11-m6-image-builder-readonly.md)

- **Observed PASS:** the exact retained M6.0 assets can be resolved through a
  private logical-ID map without creating the old verifier's missing defaults.
  All selected pins and exact CBS ordering agree; no source/package reassembly
  is necessary for inspect/plan. Directory inventories cover immutable manifest
  bytes plus all files, including notices/source.
- **Observed parser failure and correction:** original UDF catalog filenames
  contain spaces (`sources/install_Windows 7 ULTIMATE.clg` and three siblings).
  Keep original-media inventory validation separate from owned-package naming
  rules. Allowing original internal spaces does not require permitting traversal,
  links, Windows-reserved components or arbitrary extraction/commands.
- **Observed PASS:** unchanged pinned offline Nix shell provides the same
  Python/7-Zip/xorriso/qemu-img bytes as M6.0. Arbitrary bare-shell executables
  are not interchangeable. Only the owned reader command shapes execute;
  qemu-img is identified but not invoked on any disk.
- **Observed PASS:** two actual inspect and two plan runs produce identical
  canonical lock/readiness/plan bytes while operation/timestamp receipts differ.
  HEAD and actual recipe hashes belong in the lock: a later commit changes HEAD
  and thus the lock digest even with unchanged payloads. Compare identities at
  the same checkout state, not a timestamp-bearing receipt against a lock.
- **Observed source preservation:** each successful run has equal full ISO
  before/after SHA256 and expected streamed WIM hashes. This does not establish
  full WIM/CBS/ACL integrity or guest functionality; it is read-only identity and
  bounded metadata evidence. Access times and adversarial same-user races are
  outside the guarantee.
- **Execution BLOCKED, not an inspector failure:** exact Windows10 AMD64 worker,
  DISM10/oscdimg/dependencies/environment/use rights remain unpinned. No hidden
  Windows11 fallback, auto-acquisition or editable authorization flag is needed
  for valid metadata planning. Offline servicing, seed ACL/user completion and
  independent clean-install acceptance remain separately unimplemented/unrun.

Next work starts with lawful supported-worker identities and explicit bounded
preparation/scratch-servicing authorization. Preserve original media, frozen lab
images, failed receipts and the private path map; no broad upstream/API/driver
research or retained-guest recapture is required by these findings.
