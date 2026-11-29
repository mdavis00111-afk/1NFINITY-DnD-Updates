# Active development handoff

Published alpha 0.0.38. Codex in the Cloud Linux workspace owns the authorized 0.0.39 corrective implementation on corrective-ai-039. Coordination base 0e017bf27acb12086d18a5bb6bab226a896cb5be and resumed checkpoint 05a1cf49cec3812b27fad28a89d4e92fc595598f. Write scope covers the four corrective AI integration actions, focused validation, handover and the completed updater release. Implementation active. No overlapping writer recorded. Reconciled coordination tip 114e490e4368118008a6c7f7201b646f0e8686df.

## Current checkpoint

The corrective branch now keeps live location memory and separate Adventure and encounter histories. A DM action can request written rules and repeat verified mechanics before final narration. Standalone settlements and the existing work journal bind each step to a distinct request ID, actor and revision. The generic batch handles HP, temporary HP, conditions, effects, resource use, spell slots, ordinary ritual costs, item consumption and charges, currency and XP. Existing equipment, inventory transfer and story operations remain available. The automatic NPC scheduler advances after final narration, including bonus-only actions.

Godot 4.7.2 Linux, disposable SQLite. `python3 design/tools/run_linux_smoke.py --semantic-mode corrective-build sqlite character layout campaign ai_profile gameplay world coordinator cartography_assets cartography_renderer persistence noncombat complete_gameplay semantic_integration` passed all 14 suites before the final item/charge and repair changes. The focused scenario verified serialized role separation, restart between operations, replay, atomic rollback, Fireball SQL/eligibility, saving throws, dice, slot debit, persistent NPC death, automatic bonus-only NPC turns and Adventure aftermath. Earlier `--semantic-mode dm-map sqlite campaign gameplay ai_profile semantic_integration` passed, including the real Gemini body builder. Native Windows and live Gemini remain owner acceptance.

Base: godot 114e490e4368118008a6c7f7201b646f0e8686df. Files changed since the packet checkpoint: complete_controller.gd, semantic_adapter.gd, semantic_controller.gd, semantic_policy.gd, tool_registry.gd, turn_context.gd, actor_generation.gd, gameplay_session.gd, interaction_projection.gd, noncombat_store.gd, raw_mechanics.gd and semantic_integration_smoke.gd.

## Next implementation

Next verify the final tree with the full Linux suite and additional focused semantic scenarios, confirm location return and periodic refresh, and verify release inventory against live godot. Priced/consumed components, reaction casting, full level-up choice application and off-encounter zero-HP/death are outstanding. Preserve existing narrow handlers until equivalent typed coverage exists.

## Other workstreams and regression boundaries
Performance overhaul historical feature/performance-overhaul checkpoint c3a0e3e24dc9eaf071dff7b81afea51c7e3f39d2; native code 2f304b6abb0dfeeccf9c80c831145a8a63b7cdea had Windows 13/14 and nine focused Linux scenarios passing; not current corrective evidence. Preserve pinned rules, persistent SQLite transport, background reads/settlement, retained panels/transcript, shared settings and targeted vital updates. Initial bind, remaining mechanical writes/reconciliation, revision-aware inventory/equipment/spell updates and owner performance acceptance remain review items. Do not revive obsolete feature branches without checking live ancestry.
Preserve compact Menu, character HUD, multiline composer Enter/Shift+Enter, manual dice, nine right tabs, persistent party, cached map preview and expanded map, full sheet/quest journal and draft guards. Preserve map committed revision boundary and fog/discovery; no GUI redesign in corrective work.
Historical processing stall showed saved reply on reopen; committed transcript refresh precedes deferred work, separate controller/commit/presentation status. Preserve provider deadlines, bounded recovery, exact boundary diagnostics and Copy log; verify on current source before claiming fixes. Cloud sync is separate from gameplay critical path.

## Historical evidence and coordination
Complete original handoff, all specialist checkpoints, source references, map/cartography, campaign, QA and release history remain in Git: godot 4311081cc77874f5c2349b55eeec749ba074c18e; corrective-ai-039 c7968d0623da3ecf0850a870f781c2439325bd48. Consult targeted historical sections for related work; old assignments/releases do not supersede current directive. Native Windows gameplay/visual acceptance by owner. No release or gameplay changes in consolidation.
Documentation consolidation complete; next Action 1 on corrective-ai-039. Update this section in place.
