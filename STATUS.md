# Project status

Last updated: 2026-12-07

## Current checkpoint

M0 / Project Foundation — IN PROGRESS.

The project has been initiated. No compatibility code, Windows VM, driver experiment, or HiDPI improvement has been built or tested yet. No upstream dependency has been selected.

## Agreed direction

- Windows 7 SP1 x64 as the initial target; preserve original desktop and legacy software behavior.
- Linux/NixOS development host, QEMU/KVM laboratory, then maintainer-approved physical testing.
- GitHub as shared project memory across ChatGPT and Codex.
- User-mode extensions first; system-level changes only when justified.
- English durable documentation. No distribution of proprietary Windows files.

## Next action

Prepare the laboratory on the maintainer's Linux/NixOS host.

1. Clone the repository and inspect local Nix, QEMU/KVM and libvirt availability (read-only checks first).
2. Propose a pinned flake/dev shell and minimal smoke-test toolchain; validate locally before committing a lockfile.
3. Ask the maintainer to supply a legally obtained Windows 7 SP1 x64 image locally. Record edition, image hash, update baseline and VM configuration without publishing the image or keys.
4. Set up an isolated guest with a clean immutable baseline; record the exact procedure and capture the first baseline report.
5. Inventory VxKex variants, source revisions, licensing and build requirements before choosing one.

## Blockers / open decisions

- No local VM or test execution evidence is available yet.
- Exact Windows edition, installation media, update list and toolchain versions are unselected.
- Original project license and third-party dependency licenses need maintainer review.
- Guest graphics/display configuration and physical test hardware have not been validated.

## Test status

T0 static/build: NOT RUN. T1 component: NOT RUN. T2 integration: NOT RUN. T3 regression: NOT RUN. T4 bare metal: NOT RUN.

## Handoff

Next agent: read AGENTS.md and docs/lab-workflow.md, then start with the local environment inventory. Do not claim completed VM setup or modify the host without approval. Update this checkpoint with actual findings.
