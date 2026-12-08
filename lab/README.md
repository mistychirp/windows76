# Lab configuration

See [laboratory workflow](../docs/lab-workflow.md). This directory will hold reproducible VM definitions, provisioning scripts and baseline inventory manifests after host validation.

Keep actual VM images, media, product keys and machine-specific private settings in local storage (lab/local/ is ignored). Record a sanitized manifest with image hashes, guest build/updates, VM devices, pinned tools and snapshot/overlay identifiers.

The [Win32 smoke probe](win7-smoke.c) builds for x86 and x64 using the pinned development shells. The [inventory script](win7-inventory.cmd) runs both probes from read-only optical media and sends results to COM1. See the [build and preflight report](../reports/2026-12-08-m0-toolchain-preflight.md) and [offline baseline evidence](../reports/2026-12-08-m0-offline-baseline.md) for hashes, commands and the staging repeat.
