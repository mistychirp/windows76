# Windows76 REFERENCE — initial inventory

Date: 2026-12-08. Maintainer-reported inventory from the separate Windows 11 QEMU/KVM VM. Local account created through Windows 11 Pro's work or school setup and Domain join instead option.

| Property | Reported value |
|---|---|
| EditionID | Professional |
| DisplayVersion | 26H2 |
| CurrentBuild | 26300 |
| UBR | 9974 |
| BuildLabEx | 26100.1.amd64fre.ge_release.240331-1435 |
| TpmPresent | True |
| TpmReady | True |
| Confirm-SecureBootUEFI | False |

The reported TPM is ready; Secure Boot is disabled. Preserve this configuration for the present user-mode experiments. Do not treat this inventory as a Secure Boot or hardware validation. No independent execution or ISO provenance verification was performed by the remote reviewer.

Next: record the installed Windows SDK Signing Tools version and hash, transfer the exact pinned KB2999226 MSU and tracked verifier, run the authenticity checks, and return the full transcript and receipt. Package verification, Windows 7 servicing and native PathCch comparison are NOT RUN as of this inventory. Approval for servicing remains conditional on successful trusted verification. REFERENCE is not a Windows 7 servicing target.
