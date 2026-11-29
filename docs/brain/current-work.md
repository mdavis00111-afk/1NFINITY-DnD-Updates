# Current implementation status

Branch corrective-ai-039; published 0.0.38, corrective 0.0.39 unpublished. Binding requirements and existing outcome functionality in PROJECT_BRAIN.md; architecture in architecture.md. Status below is source checkpoint evidence, not runtime acceptance.

## Implemented / partial
- Outbound semantic extraction and revision-bound SQL retrieval; original input passed to DM; inbound typed extraction partial. Player actual-use possession/spell access gate and exact verified IDs; mere mentions not rejected.
- Shared roll_dice registry/catalogue, current-request authorization and durable gameplay_session transaction. Settled narration currently ends action.
- Encounter start, persisted initiative, stable tie order, scheduler prioritizes NPCs, skips nonliving actors, advances spent action and verifies victory. Automatic NPC journaled interpretation and actor authorization. Dash/Disengage flags, no movement geometry.
- Existing melee attack transaction with official/custom persisted weapon data and attunement; limited self-heal/potion/class-resource shared budget gate. No generic spell effects.
- Quest retrieval/kill bindings, atomic objective progress, gold reward single claim and structured story dispatch; objective anti-override and issuer/capacity guards.
- Dedicated combat role prompt and compact verified Adventure aftermath after acknowledgement, legacy fallback. Actual conversation isolation not verified.
- Feature A–C: typed outbound ordinary attack/end-turn, removal of literal invitation/end-turn/inscription/reward gates, compact NPC HP/conditions and ordinary settled packet, original input, catalogue indentation correction. Existing transaction and validation reused.

## Outstanding defects / validation

Action 1 partial checkpoint: unresolved adventure NPCs retain live HP/effects with compact identity/occupation details; combat participants use live NPC projection; concise receipt outcome labels preserve check success/failure without duplicate NPC state or arithmetic. Source anchors checked; native and serialized packet execution not run. Local refresh, retired NPCs, role settings and combat capability regression review remain open.
Action 1 checkpoint 31518d9eef5c1e02109035316d543db826944c13: actual adapter serialization removes duplicate NPC state, routine full settlement/receipt, campaign metadata, novel excerpts and repeated historical combat aftermath; unresolved requests retain necessary public actors, situational and loot context. Gemini transport verified stateless (single user contents); retain bounded rolling memory. Source readback verified, native and representative packet execution not run. Remaining: concise non-NPC outcomes, local refresh/brief, retired NPC projection, combat entry and role settings verification. Action 1 remains open.
Action 1: full actual DM packet minimization, concise outcomes beyond NPC state, retired NPC death projection, historical bookkeeping leakage, local continuity and refresh scheduling, actual Gemini retention and independent steering editability. Verify representative serialized packets; preserve internal receipts and world updates.
Later blocks: actor-scoped NPC equipment/ownership, negative lookup and eligibility (rituals, materials, slots, resources, interpreter omission); generic state/effect operations including Fireball, distinct durable command IDs and continuation until final prose; remaining contextual/literal gates only after replacement; bonus-only and unsupported NPC action completion, queue/death/retry edge cases, job schema, retreat, ranged/ammunition/unarmed/special attacks, reach/traits/extra damage/magic effects, class-resource DM binding, progression. Quest acceptance, binding caller coverage, adopted-turn acquisition, item/XP rewards and eligibility remain incomplete.
Outcome regression: sequential loot not atomic, interim art/layout, exhaustive icon mapping, escape cancellation after acknowledgement, conservative death lexical guard, native restart/recovery/packet compatibility and final chapter lifecycle/quest context pending. Preserve approved respawn and archive behavior in brain.
Performance: initial binding, remaining mechanical writes/reconciliation, revision-aware inventory/equipment/spell updates and owner latency acceptance; see HANDOFF for historical evidence. Preserve existing GUI, map and persistence.

## Evidence and next step
No native or SQL execution certified for corrective changes; source anchor checks only. No publication. Action 1 per NEXT_CHAT; subsequent blocks in ROADMAP. Historical full status preserved at godot 4311081cc77874f5c2349b55eeec749ba074c18e and corrective-ai-039 c7968d0623da3ecf0850a870f781c2439325bd48. Update existing sections in place.
