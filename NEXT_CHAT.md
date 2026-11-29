# Codex — ordered tasks 1 and 2

Read live godot PROJECT_BRAIN.md, AGENTS.md, HANDOFF.md, docs/brain/architecture.md and current-work.md, ROADMAP.md and TESTING.md. Read corresponding documents on the active feature branch and reconcile coordination notes; do not discard completed work or overwrite concurrent edits. Published version 0.0.40; no release authorized.

## Task 1 — finish shared Combat DM integration

Continue active `fix/shared-combat-dm` work, based on corrected Adventure checkpoint `2e528fc2a176cd413794c66aecfa8cd52a67ccad`. Inspect its latest checkpoint first; if complete, review and verify rather than restart. Combat uses exactly the existing shared translator, command catalogue, Godot mechanics and SQLite records. Separate only narrator instructions, encounter-specific packet/context and conversation history. Combat DM does not need the campaign backstory. Godot builds entry and result briefs; original Adventure conversation resumes from verified aftermath, not a full combat transcript. Preserve corrected Adventure path. Determine the smallest reliable fix based on actual source and tests. Record a tested checkpoint before task 2.

## Task 2 — add clipboard diagnostics

Use the completed task 1 checkpoint as baseline. In existing in-game Menu/Settings dropdown retain Copy log (system log), and add adjacent Copy Chat and Copy Turn Log actions.

Copy Chat copies the actual current DM window transcript in order with speaker labels and unchanged text, including visible system results.

Copy Turn Log copies captured chronological per-turn data from actual pipeline boundaries: player input, outbound translator request/reply, Godot/SQLite lookups and commands/results, Godot-built DM packet and actual reply, inbound translator request/reply, Godot/SQLite committed updates/results, and displayed output. Every entry identifies actual sender -> recipient, component/role, direction (outbound or inbound where applicable), turn/stage order, encounter identity and model identifier when available. Distinguish Shared Translator AI (outbound), Shared Translator AI (inbound), Adventure DM, Combat DM, Godot, SQLite and Player/UI. Label requests and replies separately; record retries, errors, no-ops and skipped stages without fabricating missing calls. Copy actual payloads, not summaries. State capture scope and truncation or unavailable history. Exclude credentials/authorization headers/API keys and unrelated campaigns. No extra AI calls, gameplay changes or DM prompt tuning in task 2.

Use existing logging, pipeline and clipboard mechanisms where practical. Test all three copy actions, representative direct actions, narrative and combat turns, retry/failure and campaign isolation. Follow TESTING.md. Preserve GUI, saves, campaigns, portraits, settings and updater.

## Checkpoints and release

Follow normal handoff/branch procedure; coordinate a separate scoped task 2 branch from verified task 1 checkpoint. Update PROJECT_BRAIN.md and relevant handoff/testing/status files with actual changed files, test commands/results and blockers. Distinguish scripted provider tests from live Gemini and native Windows checks. No release, version bump, channel change or merge to godot for release without owner approval.
