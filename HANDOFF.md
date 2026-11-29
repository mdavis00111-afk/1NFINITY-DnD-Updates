# Active development handoff

## Current task — final owner architecture correction

Task 1: Codex Cloud Linux is verifying the existing checkpoint before task 2. Codex Cloud Linux owns Combat DM integration on `fix/shared-combat-dm`, ready for review from owner-pinned Adventure checkpoint `2e528fc2a176cd413794c66aecfa8cd52a67ccad`. Final checkpoint `f61bff6fe39588c30223dd0625844923675093b7` is pushed. Shared Combat, Adventure, map and escape checks passed in Godot Linux with scripted transport. Live Gemini and native Windows remain pending. See branch-local TESTING.md. Scope: shared translator routing, combat briefing/history/aftermath, focused fixtures and project documentation. No overlapping active implementation owner recorded. No merge or release.

Codex Cloud Linux owns the Adventure translator investigation and correction on `fix/shared-adventure-translator`. Starting source `7a4126185b827f6615bb3bbe9f2d9220a42b3b3c`; implementation branches from this coordination commit. Scope: gameplay translator, Adventure routing/packets and applicable world/map operations, focused tests and project Markdown. Status: ready for review at `2e528fc2a176cd413794c66aecfa8cd52a67ccad`. Focused Godot Linux Adventure and map suites passed with scripted provider responses. Branch-local TESTING.md records coverage and the incompatible legacy fixture. Live Gemini, Windows and the owner's original map scenario remain pending. Combat orchestration and release publication are outside scope.

Owner explicitly authorized documentation amendments on 30 November 2026. ChatGPT Project lead, GitHub connector; base f46970e5e7dbab71308fc33548ab188125543366; coordination branch godot; scope: PROJECT_BRAIN.md, docs/brain/architecture.md, AGENTS.md, HANDOFF.md, NEXT_CHAT.md, docs/brain/current-work.md, ROADMAP.md, TESTING.md only. This documentation checkpoint refines the final owner directive: one shared translator with a simple prompt and source-tagged outbound/inbound uses, direct Godot-only mechanical return path, and investigation-first correction by Codex. Flow and prompt intent are in docs/brain/architecture.md. No gameplay changes, version bump or publication. Next implementation owner: Codex/lead to be assigned under normal scoped-branch handoff; no overlapping code edits authorized by this checkpoint.

Published version 0.0.40; manifest source 62cd07a8e5cdd9ca8d86eac6fc1c05b6b4968732. Source audit found no independent inbound AI stage, DM structured-command envelopes, restricted outbound direct dispatch and lexical death narration checks. Owner reports map non-functional; root cause unverified. These are deviations/defects, not approved architecture. Preserve unrelated inventory/portrait work and saves. Diagnose the existing translator and Adventure path first; prefer the smallest verified correction rather than a prescribed rebuild. Trace map end to end, test, then separately address Combat DM isolation. See NEXT_CHAT.md and TESTING.md. No new runtime tests executed in this documentation task.

## Task 2 — active clipboard diagnostics

Codex Cloud Linux owns `fix/clipboard-turn-diagnostics` from verified Combat checkpoint `ab279e2df0742c13d4fcfebedf4430663515e2bc`. Task 1 passed the ordered `shared-combat` and gameplay runs before this task began. Scope: in-game clipboard actions, read-only gameplay trace, focused tests and documentation. No overlap or release.

## Historical checkpoints — not active assignments

## Current checkpoint

Alpha 0.0.39 is live on godot through publication commit `a79339933b81c8be9e7e7bb97f38cd6c9646b587`. The public updater manifest pins source `34a157f48df66d8c1bf6ad177c88f92906d6f046`. Verified all 410 Git blobs, both served version stamps and the manifest at the updater URL. [Packaging run](https://github.com/mdavis00111-afk/1NFINITY-DnD-Updates/actions/runs/46247384653)

The corrective changes cover the gameplay semantic controller, adapter, policy, context and tool catalogue, the existing persistence and recovery services, DM prompt settings, and the semantic smoke fixture. All 14 Linux suites and eight focused semantic scenarios passed. The locally packaged 0.0.39 also passed the corrective scenario. Exact commands and evidence are in TESTING.md.

## Previous implementation

Ordered improvement 1 is complete on `feature/dm-authority-profiles`. Combat DM packets carry the committed initiative order and active combatant throughout the encounter. Godot resolves ties before new AI-led encounter entry, advances turns, and indicates whether the DM should choose an NPC action or adjudicate a player input. Godot Linux gameplay and corrective-build smoke tests passed. Files: semantic_adapter.gd, semantic_controller.gd, tool_registry.gd, gameplay_session.gd and semantic_integration_smoke.gd. Improvement 2 is complete. The standing Adventure prompt carries the owner’s exact world-authority rule and limits world proposals to facts disclosed by DM narration. World, campaign, and dm-map suites passed, including a player-declared landmark staying out of committed records. Files: narrator_prompt.gd, semantic_adapter.gd and semantic_integration_smoke.gd. Item 4 completed at source level. Item 4: updated the existing three independently editable campaign audience profiles, retaining family/standard/mature IDs and custom guidance. Junior (12–14), Standard and Mature guidance is selected by campaign ID for both DM roles through the existing narrator builder. Old unedited defaults migrate on read; duplicate default guidance omitted. Provider safeguards unchanged. Source review only; native profile, settings migration and both-role packet tests pending. Item 3 NPC attitude redesign CANCELLED by owner. Existing behavior retained.


ChatGPT Project lead owns item 4 after Codex interruption; Codex Cloud Linux previously owned the ordered DM authority, NPC attitude, and content-profile improvements on `feature/dm-authority-profiles`, based on live godot `21314184d55279b8999700e89b85299959c077eb` and carrying the tested combat outcome fix `f922fbb8`. Scope covers semantic packets, NPC creation and persistence, and prompt settings. In progress. Composer padding integrated from 44afb0bc; native visual validation pending.

Codex Cloud Linux completed and pushed `f922fbb8fd12ee79e94cb65b7dc077ecf7d437a0` on `fix/combat-outcome-controls`. Godot 4.7.2 Linux passed all 14 suites and focused Victory, Escape, loss, and Adventure aftermath controls with disposable saves. The separate background novelist audit passed. The fix is ready for review and native Windows acceptance. The updater serves published 0.0.39.

Windows owner acceptance covers upgrading from 0.0.38 and rollback with saved data intact, live Gemini spell resolution and retry, campaign reopen with NPC death persisted, independent DM prompts, automatic combat turns and Adventure aftermath, and the approved 1280×720 layout. Known coverage limits are priced or consumed casting components, triggered reactions and the full level-up choice workflow. Composer source patch carried into the feature candidate; no release yet.

## Other workstreams and regression boundaries
Performance overhaul historical feature/performance-overhaul checkpoint c3a0e3e24dc9eaf071dff7b81afea51c7e3f39d2; native code 2f304b6abb0dfeeccf9c80c831145a8a63b7cdea had Windows 13/14 and nine focused Linux scenarios passing; not current corrective evidence. Preserve pinned rules, persistent SQLite transport, background reads/settlement, retained panels/transcript, shared settings and targeted vital updates. Initial bind, remaining mechanical writes/reconciliation, revision-aware inventory/equipment/spell updates and owner performance acceptance remain review items. Do not revive obsolete feature branches without checking live ancestry.
Preserve compact Menu, character HUD, multiline composer Enter/Shift+Enter, manual dice, nine right tabs, persistent party, cached map preview and expanded map, full sheet/quest journal and draft guards. Preserve map committed revision boundary and fog/discovery; no GUI redesign in corrective work.
Historical processing stall showed saved reply on reopen; committed transcript refresh precedes deferred work, separate controller/commit/presentation status. Preserve provider deadlines, bounded recovery, exact boundary diagnostics and Copy log; verify on current source before claiming fixes. Cloud sync is separate from gameplay critical path.

## Historical evidence and coordination
Complete original handoff, all specialist checkpoints, source references, map/cartography, campaign, QA and release history remain in Git: godot 4311081cc77874f5c2349b55eeec749ba074c18e; corrective-ai-039 c7968d0623da3ecf0850a870f781c2439325bd48. Consult targeted historical sections for related work; old assignments/releases do not supersede current directive. Native Windows gameplay/visual acceptance by owner. No release or gameplay changes in consolidation.
Documentation consolidation complete; historical Action 1 superseded by the current task above.

## 0.0.40 integration checkpoint
Owner authorized merge into godot and waived full regression suite for alpha owner testing. ChatGPT project lead owns integration and release preparation; no concurrent Codex edits authorized. Base godot 7b494ece84cc27b55c6826802da3da1428fac118; feature 7ddde52a3f04d866e04ae1a13a4834592fd847df. Scope: items 1, 2, 4, existing combat outcome fix, composer padding and release documentation. Item 3 cancelled. Essential syntax/dependency and updater manifest/hash checks remain pending; no new runtime tests claimed. Published updater remains 0.0.39 until release publication.

0.0.40 source version prepared for owner testing. Full regression waived; essential release validation and publication pending. No new runtime tests claimed.

## 0.0.40 owner-testing publication
Manifest pins 62cd07a8e5cdd9ca8d86eac6fc1c05b6b4968732. Verified 14 changed Git blob IDs directly and 396 unchanged entries by complete Git comparison against verified 0.0.39 baseline; 410 unique paths, no discrepancies. Static dependency references and version stamps checked. Full regression waived by owner; native syntax/startup, SQLite runtime and Windows acceptance not executed. Publication via existing channel.json updater mechanism; packaging workflow not run.

## Inventory list layout
Owner requested main gameplay inventory grid become a list. ChatGPT lead, GitHub connector, base e804f4fa1ca1a18aefb9c62df822185897dcdc7e; scope game_workspace.gd and documentation. Single-column scrollable item buttons with icon, name, quantity and equipped marker; remove empty placeholders; preserve selection, filters and actions. Source change only; native visual acceptance pending. Published channel remains 0.0.40.
