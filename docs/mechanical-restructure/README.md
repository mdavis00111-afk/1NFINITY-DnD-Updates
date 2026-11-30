# Mechanical SQL and Godot restructure

**Status** — Owner-requested architecture and development plan. M04 is in development under owner approval. M05 is authorized after the M04 completion gate. The audited baseline is v0.0.61, pinned source `02566080561eb054fb6d8b55e10d265fc3dce5dd`, with documentation head `dfdfd4bb7f54ebbac66e6a916c900102dd19db05`. The [source audit](audit.md) explains what exists and what needs replacing.

One shared translator prepares typed commands from the current message and recent references. SQLite holds versioned executable RAW definitions. Godot validates, resolves, rolls, and writes authoritative state after each command. The existing GUI projects that committed state. Adventure and Combat receive selected verified facts and written rules through their existing briefs and narrate naturally.

See the [build log](build-log.md) for the active stage, verified checkpoint and remaining work.

## Master build list

| Stage | Build plan | Depends on | Milestone to hand off |
| --- | --- | --- | --- |
| M01 | [Inventory coverage and approve the executable contract](01-contract.md) | This plan | Reviewable schema specification, record inventory, contracts and fixtures |
| M02 | [Build the catalogue loader and save-compatibility foundation](02-foundation.md) | M01 | Validated read-only bundle and isolated migration and receipt recovery proof |
| M03 | [Prove the engine with three vertical slices](03-engine-slices.md) | M02 | Healing potion, Fire Bolt and Mage Hand resolve through shared operations, with the [Healing Potion icon pilot](item-icons.md#stage-acceptance) |
| M04 | [Migrate weapons, equipment, items, features and non-spell rules](04-equipment-and-rules.md) | M03 | Reviewed batches route through the shared executor with parity evidence, plus [reviewed item icon mappings and tracked backfill](item-icons.md) |
| M05 | [Migrate spell, condition, duration and concentration families](05-spells-and-effects.md) | M03 | Verified batches plus durable ongoing effects, save and reaction contracts |
| M06 | [Migrate NPC generation and the existing character creator](06-generation.md) | M03 and approved feature/profile contracts in M04–M05 | Reviewed generation batches and preserve-and-retrieve compatibility |
| M07 | [Connect turn scheduling, briefing and the shared catalogue](07-turn-integration.md) | M03 and effect/decision contracts from M05 | Adventure ends after inbound settlement and Combat resumes actor by actor |
| M08 | [Migrate eligible legacy state, verify rollout and retire verified routes](08-rollout.md) | All applicable prior gates for the release batch | Compatibility evidence, release candidate and verified updater when approved |

**M01 accepted. M02 foundation is complete on its development branch. M03 has a verified potion and icon checkpoint, with the spell paths still gated.** M04 has staged development checkpoints. The owner authorized M05 after M04 meets its gate. M06–M08 require their own approval. See the [M01 package](01-contract.md#delivered-for-review) and [item icon contract](item-icons.md), which identifies the M02 checkpoint for M03. M04 and M05 can be authored in separate sessions after the shared contract stabilizes. While they overlap, use separate record batches and fixture files. One owner integrates the runtime handler map, generated database, shared schemas and published branch. M06 may inventory data while M04/M05 build and can implement only against agreed contracts. M07 can map legacy continuations early. Require M08's compatibility gate before any batch reaches the live updater. Owner approval determines which stages may share a release.

## How to run a stage across chats

1. Read [NEXT_CHAT.md](../../NEXT_CHAT.md), [PROJECT_BRAIN.md](../../PROJECT_BRAIN.md), [AGENTS.md](../../AGENTS.md), [HANDOFF.md](../../HANDOFF.md), this index and the assigned stage. Check the live manifest, remote godot head, prior evidence and overlapping ownership.
2. Discuss the named stage or record batch. Resolve required design decisions at its gate. The master plan authorizes planning only. Use the owner's stage-specific build approval and carry forward any explicit review or publication hold.
3. Record stage ID, scope and paths, owner, base SHA, scoped branch, dependencies and release authority in HANDOFF.md before runtime edits. Resume that branch when a checkpoint exists.
4. Implement in the scoped branch. Push a coherent checkpoint with changed files, record IDs and coverage, rules provenance, migration/recovery results, validation actually run, open defects, next owner action and commit SHA. Update this table's status by linking the handoff. Source and evidence in Git are the continuation context.
5. A normal ChatGPT session with Git write access can handle Markdown, data review or authorized record authoring. A stage needing SQL inspection, Godot execution, migration or package evidence uses a workspace that can exercise those requirements. When moving between environments, commit the actual work and leave the exact verification step and fixture. Continue when the capability is available.
6. Keep one publisher. Use [TESTING.md](../../TESTING.md) and the existing updater. Live Gemini testing remains on hold. Proposed focused fixtures in the stage plans describe required evidence and methods to agree for the stage. The repository's automated gameplay/UI test opt-in and owner manual playtest workflow still apply.

Suggested kickoff: **“Continue mechanical restructure stage Mxx from HANDOFF.md. Read the master index and stage plan, check dependencies, and discuss scope. When I say build it, complete the approved stage and update Git. Respect its documented publication scope.”**

## Completion definition

Maintain a ledger by ruleset, category and stable ID. Mark each approved release record as source-verified executable, intentionally contextual/reference-only, or explicitly unsupported with a reason and follow-up. Report denominators separately for those categories. The three examples prove the contract. Broader completion requires all categories in the approved coverage inventory, both turn flows, save compatibility and the rollout gates. In M04, documented artwork and missing-source rules may carry forward under the [stage gate](04-equipment-and-rules.md#deliverables-and-gate). Keep 2014 D&D 5e with the 2018 Basic Rules supplement and identify the exact source revision for every executable record.
