# Lab configuration

See [laboratory workflow](../docs/lab-workflow.md). This directory will hold reproducible VM definitions, provisioning scripts and baseline inventory manifests after host validation.

Keep actual VM images, media, product keys and machine-specific private settings in local storage (lab/local/ is ignored). Record a sanitized manifest with image hashes, guest build/updates, VM devices, pinned tools and snapshot/overlay identifiers.

The [Win32 smoke probe](win7-smoke.c) builds for x86 and x64 using the pinned development shells. The [build and preflight report](../reports/2026-12-08-m0-toolchain-preflight.md) records the artifact hashes, imports and diskless KVM result. Windows guest provisioning and runtime tests are pending.
