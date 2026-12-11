# Windows76

**Preserve the Windows 7 experience. Explore modern compatibility.**

Windows76 is an independent research and engineering project exploring how far Windows 7 SP1 (NT 6.1) can be extended for contemporary desktop use without replacing its original identity.

The project favors reproducible, reversible extensions over repackaged operating system images. It is not affiliated with Microsoft.

## Goals

- Preserve Aero Glass, Explorer, the Start menu and compatibility with existing Windows 7 applications.
- Integrate independently authored, app-local compatibility improvements first; evaluate VxKex separately where licensing and provenance permit.
- Investigate improved HiDPI support, including modern DPI APIs and, as a research goal, per-monitor scaling.
- Investigate graphics, hardware and runtime compatibility where feasible.
- Make build, installation, testing and rollback procedures reproducible.

These are goals, not implemented features. Full modern application compatibility, current security guarantees, and kernel or driver backports are not promised.

## Getting started

The current checkpoint is **M6.2-A accepted for bounded offline legacy research** on `m6/image-builder`. Recovery-d proves guest-initiated shutdown and restored isolation; the maintainer explicitly accepts unresolved Windows10/ADK patch-coverage risk under the documented offline-use conditions. This is **not security clearance**. M6.2-B real-input media/runner preparation is complete at host/static scope: actual source WIM/seven MSUs, all18 transfer-disc files read back PASS,101 tests PASS/2 optional parser checks SKIPPED; **guest servicing and runtime acceptance NOT RUN**. Historical a/b/c failures are retained. [Final acceptance](reports/2026-12-11-m6-worker-final-acceptance.md) · [Scratch handoff](docs/image-worker-scratch-run.md) · [Preparation evidence](reports/2026-12-11-m6-scratch-preparation.md) · [Existing servicing contract](docs/image-worker-servicing.md)

The DP0 control combines the exact CPython 3.11.9 x86/AMD64 runtimes with scoped app-local PathCch providers and the uninstrumented source-built Notepad++ editor. It preserves the original Windows desktop rather than replacing the shell. In accepted DP1, VxKex and experimental driver/kernel extensions are not enabled; the external backend experiment is confined to its separately retained child; DP1 w76dpi remains an explicitly optional separate application workspace, not a replacement for DP0. [Architecture and hardware tracks](docs/architecture.md) · [DP0 readiness matrix](research/integration/developer-preview-0.md) · [DP0 VM handoff](docs/developer-preview-0.md)

Start with:
- [AGENTS.md](AGENTS.md): engineering and agent collaboration rules.
- [STATUS.md](STATUS.md): current checkpoint and next actions.
- [ROADMAP.md](ROADMAP.md): milestones and exit criteria.
- [Laboratory workflow](docs/lab-workflow.md): VM, verification and physical test procedures.
- [Research notes](research/README.md) and [test reports](reports/README.md).

## Development model

GitHub is the shared source of truth for maintainers, ChatGPT and Codex. Experiments begin in an isolated Windows 7 SP1 x64 VM. Only reproducible, reviewed changes with a rollback plan advance to physical hardware.

The initial development host is Linux/NixOS with a pinned toolchain and accepted offline QEMU/KVM Windows 7 baselines. Separate graphics-profile VM evidence exists; it does not establish physical compatibility. Core boot/storage/input compatibility, user-supplied legacy device drivers and long-term modern kernel/driver research are independent tracks.

## Security and distribution

Windows 7 is unsupported for general desktop use. A compatibility extension does not restore OS security. Do not use the laboratory for sensitive accounts or data; keep networking disabled or narrowly isolated by default.

Use a legally obtained Windows installation. Do not commit or distribute Windows binaries, ISO images, leaked source, product keys, private dumps, or third-party code without verified redistribution rights. Original code licensing is pending a maintainer decision; public visibility alone grants no open-source license.

Windows76 is an independent research project, not an official Windows release.
