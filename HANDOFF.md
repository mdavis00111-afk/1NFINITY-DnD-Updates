# Active development handoff

Published alpha 0.0.39 on godot. Corrective candidate a5f7b0903055d64cab476f8bf7917c79a64984b2 on corrective-ai-039. Base 9e9c0ab5543b0d934900070cb76687ef544ad15c includes the separate composer workstream coordination. Corrective release ownership has been handed back for owner acceptance.

## Current checkpoint

Alpha 0.0.39 is live on godot through publication commit `a79339933b81c8be9e7e7bb97f38cd6c9646b587`. The public updater manifest pins source `34a157f48df66d8c1bf6ad177c88f92906d6f046`. Verified all 410 Git blobs, both served version stamps and the manifest at the updater URL. [Packaging run](https://github.com/mdavis00111-afk/1NFINITY-DnD-Updates/actions/runs/46247384653)

The corrective changes cover the gameplay semantic controller, adapter, policy, context and tool catalogue, the existing persistence and recovery services, DM prompt settings, and the semantic smoke fixture. All 14 Linux suites and eight focused semantic scenarios passed. The locally packaged 0.0.39 also passed the corrective scenario. Exact commands and evidence are in TESTING.md.

## Next implementation

Ordered improvement 1 is complete on `feature/dm-authority-profiles`. Combat DM packets carry the committed initiative order and active combatant throughout the encounter. Godot resolves ties before new AI-led encounter entry, advances turns, and indicates whether the DM should choose an NPC action or adjudicate a player input. Godot Linux gameplay and corrective-build smoke tests passed. Files: semantic_adapter.gd, semantic_controller.gd, tool_registry.gd, gameplay_session.gd and semantic_integration_smoke.gd. Improvement 2 is complete. The standing Adventure prompt carries the owner’s exact world-authority rule and limits world proposals to facts disclosed by DM narration. World, campaign, and dm-map suites passed, including a player-declared landmark staying out of committed records. Files: narrator_prompt.gd, semantic_adapter.gd and semantic_integration_smoke.gd. Next: NPC attitude.


Codex Cloud Linux owns the ordered DM authority, NPC attitude, and content-profile improvements on `feature/dm-authority-profiles`, based on live godot `21314184d55279b8999700e89b85299959c077eb` and carrying the tested combat outcome fix `f922fbb8`. Scope covers semantic packets, NPC creation and persistence, and prompt settings. In progress. Composer padding remains separate.

Codex Cloud Linux completed and pushed `f922fbb8fd12ee79e94cb65b7dc077ecf7d437a0` on `fix/combat-outcome-controls`. Godot 4.7.2 Linux passed all 14 suites and focused Victory, Escape, loss, and Adventure aftermath controls with disposable saves. The separate background novelist audit passed. The fix is ready for review and native Windows acceptance. The updater serves published 0.0.39.

Windows owner acceptance covers upgrading from 0.0.38 and rollback with saved data intact, live Gemini spell resolution and retry, campaign reopen with NPC death persisted, independent DM prompts, automatic combat turns and Adventure aftermath, and the approved 1280×720 layout. Known coverage limits are priced or consumed casting components, triggered reactions and the full level-up choice workflow. The separate composer padding work remains on fix/player-composer-padding.

## Other workstreams and regression boundaries
Performance overhaul historical feature/performance-overhaul checkpoint c3a0e3e24dc9eaf071dff7b81afea51c7e3f39d2; native code 2f304b6abb0dfeeccf9c80c831145a8a63b7cdea had Windows 13/14 and nine focused Linux scenarios passing; not current corrective evidence. Preserve pinned rules, persistent SQLite transport, background reads/settlement, retained panels/transcript, shared settings and targeted vital updates. Initial bind, remaining mechanical writes/reconciliation, revision-aware inventory/equipment/spell updates and owner performance acceptance remain review items. Do not revive obsolete feature branches without checking live ancestry.
Preserve compact Menu, character HUD, multiline composer Enter/Shift+Enter, manual dice, nine right tabs, persistent party, cached map preview and expanded map, full sheet/quest journal and draft guards. Preserve map committed revision boundary and fog/discovery; no GUI redesign in corrective work.
Historical processing stall showed saved reply on reopen; committed transcript refresh precedes deferred work, separate controller/commit/presentation status. Preserve provider deadlines, bounded recovery, exact boundary diagnostics and Copy log; verify on current source before claiming fixes. Cloud sync is separate from gameplay critical path.

## Historical evidence and coordination
Complete original handoff, all specialist checkpoints, source references, map/cartography, campaign, QA and release history remain in Git: godot 4311081cc77874f5c2349b55eeec749ba074c18e; corrective-ai-039 c7968d0623da3ecf0850a870f781c2439325bd48. Consult targeted historical sections for related work; old assignments/releases do not supersede current directive. Native Windows gameplay/visual acceptance by owner. No release or gameplay changes in consolidation.
Documentation consolidation complete; next Action 1 on corrective-ai-039. Update this section in place.
