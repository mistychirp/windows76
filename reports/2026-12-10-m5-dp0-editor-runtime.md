# DP0 Notepad++ UTF-8 save and reopen

**Functional editor test — PASS (maintainer-reported).** The maintainer saved the UTF-8 document in Notepad++ and reopened it with the correct content.

**Independent byte-level verification — incomplete.** The local `W76-DP0-lifecycle-01` receipt archive passed its SHA-256 check (`933e354d7f5b9bef507ada6143d5cb69551412935d40e519baa7acfbadc24685`). It contains `editor-hash.txt` and omits `editor.txt`. The hash receipt records that CertUtil returned `0x80070002 (WIN32: 2)`, file not found. The archive establishes the result of the hash attempt. The functional PASS is based on the maintainer's observation.

During the next scheduled guest run, capture the saved file and verify its bytes independently against the expected UTF-8 content. This check is deferred to that run. [DP0 guest checklist](../docs/developer-preview-0.md#3-actual-guest-workload)
