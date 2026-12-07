# Roadmap

Milestones are provisional research checkpoints, not scheduled releases or commitments to deliver every feature. Reorder based on evidence. Record changes in STATUS.md.

| Milestone | Scope | Exit criteria |
|---|---|---|
| M0 / v0.0.1 | Foundation | Documentation, pinned development environment, isolated Windows 7 SP1 x64 baseline and reproducible first smoke test. |
| M1 / v0.1.0 | Compatibility baseline | Review VxKex variants and licenses; pin a candidate; compare stock and extended guests using a versioned application/API matrix; document failures. |
| M2 / v0.2.0 | Win32 extensions | Demonstrate one independently tested missing API or compatibility improvement with ABI and regression coverage, plus rollback. |
| M3 / v0.3.0 | Modern DPI | Measure stock scaling; audit DPI APIs; demonstrate a documented DPI improvement; investigate per-monitor state and coordinate semantics without claiming full PMv2. |
| M4 / v0.4.0 | Graphics and hardware | Inventory drivers and graphics APIs; establish hardware compatibility; evaluate third-party graphics work with verified provenance and licenses. |
| M5 / v0.5.0 | Integration | Repeatable install/uninstall of validated modules; staging tests from pristine baseline; maintainer-approved hardware test. |
| M6 / v1.0.0 | Research preview | Documented capabilities and limitations, reproducible deployment and recovery, validated target workloads. Not a security-certified daily-driver OS. |

## Non-goals for the initial milestones

- Replacing NT 6.1 with a different kernel or shipping a repackaged Windows ISO.
- Supporting every Windows 10/11 application or driver.
- Disabling signature enforcement, anti-cheat or security protections as routine compatibility fixes.
- Treating PMv2, modern WDDM or comprehensive security backports as established capabilities.

## Prioritization

Prefer a small verified vertical slice over broad untested changes. The first code deliverable should be a baseline probe and its repeatable test, not a patched kernel or global injection mechanism.
