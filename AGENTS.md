# AGENTS.md

## Mission and scope

Windows76 researches practical extensions to Windows 7 SP1 x64 (NT 6.1), preserving its original shell, Aero and legacy compatibility. This is not a Windows redistribution or a promise of modern security.

## Start of every session

1. Read README.md, STATUS.md, ROADMAP.md and this file. Inspect git status, current branch and recent commits; in a chat without a checkout, read the corresponding GitHub files and commits.
2. Read relevant existing research and reports before repeating experiments.
3. Identify the current milestone, target and acceptance criteria. Keep changes small and focused. Do not silently overwrite maintainer or other agent work.
4. Work on a topic branch for experimental code; request maintainer approval before merging experimental changes. Routine documentation may be updated on main when authorized.

## Engineering rules

- Prefer documented, native behavior and reversible user-mode extensions. Escalate to system binary or kernel research only when evidence shows the simpler approach cannot meet the objective.
- Do not equate adding an exported function with implementing its behavioral contract. Check ABI, error handling, architecture, side effects and legacy regressions.
- Initially target Windows 7 SP1 x64, including WOW64 where relevant. Pin exact OS builds, update sets, SDKs, tools and upstream revisions; do not assume one binary offset applies to other builds.
- Never disable security mechanisms merely to make a test pass. Keep guest networking isolated by default. Destructive edits, host changes, kernel patches, physical tests and experimental merges require explicit maintainer approval.
- Never commit proprietary Windows binaries, leaked source, ISO images, product keys, raw memory dumps, secrets or personal data. Verify third-party licensing before incorporating code. Record sources and licenses; do not invent findings or use unverified upstream artifacts.
- Use English for durable technical documentation and code comments. Conversation language is flexible.

## Verification

Follow docs/lab-workflow.md. Distinguish static analysis, build results, VM execution and hardware execution. A successful build or Wine run is not a successful Windows 7 test.
Record exact commands, input hashes, OS/build, VM snapshot, expected and actual behavior, logs, and rollback steps. Use routine fast disk verification by default as specified in docs/lab-workflow.md; reuse accepted parent hash pins rather than rereading large protected images at every run. Report skipped full-image hashing explicitly. Full audits are required at defined evidence gates or when integrity is in doubt. Use PASS, FAIL, BLOCKED or NOT RUN; distinguish hypotheses from observations. Record negative results too.
Do not claim access to local machines, tests or tools you do not have.

## Handoff

Before concluding any substantive work session:
- Update STATUS.md with what changed, evidence, current blockers and a concrete next step.
- Put durable technical findings under research/ and execution evidence under reports/.
- Reference relevant commits, files, upstream revisions and reproducible commands.
- List uncommitted changes, if any, and pending approvals. Never put secrets into a handoff.
- Report test status and limitations explicitly.

The next agent should be able to resume from the repository alone. Do not rely on private chat history. Ask the maintainer to sync/push local work if it cannot be accessed; never force-push or discard local changes.
