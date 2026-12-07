# Windows76

**Preserve the Windows 7 experience. Explore modern compatibility.**

Windows76 is an independent research and engineering project exploring how far Windows 7 SP1 (NT 6.1) can be extended for contemporary desktop use without replacing its original identity.

The project favors reproducible, reversible extensions over repackaged operating system images. It is not affiliated with Microsoft.

## Goals

- Preserve Aero Glass, Explorer, the Start menu and compatibility with existing Windows 7 applications.
- Evaluate and extend Win32 compatibility, initially through VxKex and related projects.
- Investigate improved HiDPI support, including modern DPI APIs and, as a research goal, per-monitor scaling.
- Investigate graphics, hardware and runtime compatibility where feasible.
- Make build, installation, testing and rollback procedures reproducible.

These are goals, not implemented features. Full modern application compatibility, current security guarantees, and kernel or driver backports are not promised.

## Getting started

This repository is at the foundation stage. No installable Windows76 build exists yet.

Start with:
- [AGENTS.md](AGENTS.md): engineering and agent collaboration rules.
- [STATUS.md](STATUS.md): current checkpoint and next actions.
- [ROADMAP.md](ROADMAP.md): milestones and exit criteria.
- [Laboratory workflow](docs/lab-workflow.md): VM, verification and physical test procedures.
- [Research notes](research/README.md) and [test reports](reports/README.md).

## Development model

GitHub is the shared source of truth for maintainers, ChatGPT and Codex. Experiments begin in an isolated Windows 7 SP1 x64 VM. Only reproducible, reviewed changes with a rollback plan advance to physical hardware.

The initial development host is Linux/NixOS with QEMU/KVM. The exact toolchain and guest image are to be established and recorded.

## Security and distribution

Windows 7 is unsupported for general desktop use. A compatibility extension does not restore OS security. Do not use the laboratory for sensitive accounts or data; keep networking disabled or narrowly isolated by default.

Use a legally obtained Windows installation. Do not commit or distribute Windows binaries, ISO images, leaked source, product keys, private dumps, or third-party code without verified redistribution rights. Original code licensing is pending a maintainer decision; public visibility alone grants no open-source license.

Windows76 is an independent research project, not an official Windows release.
