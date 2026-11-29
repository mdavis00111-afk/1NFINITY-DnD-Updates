# Roadmap
Published 0.0.40. Binding final architecture in PROJECT_BRAIN; status in current-work. No new engine or GUI.

## Current priority — architecture restoration
Diagnose the existing translator and restore one shared translator with outbound/inbound uses, a direct Godot-only mechanical return path, and Godot-owned narrative packet construction. Prefer smallest verified correction rather than a prescribed rewrite. Verify applicable mechanics, no-op dialogue, persistence and reported map failure end to end. Then separately verify/correct Combat DM handover and encounter isolation. Reuse existing mechanics and GUI. Do not merge roles, parse English in Godot or permit DM command envelopes. No publication until tested and owner approved.
## Codex task 1 — finish shared Combat DM integration
Complete the active combat task on the corrected Adventure baseline; preserve the Adventure conversation, use the same translator and Godot mechanics, supply encounter-only context and return the verified results brief. See HANDOFF.md for the active branch/checkpoint.
## Codex task 2 — DM tuning diagnostics (after task 1)
Add Copy Chat and Copy Turn Log alongside existing Copy log in the in-game dropdown; use actual visible transcript and actual per-turn shared pipeline data to support owner-led DM tuning. See Codex task 2 in PROJECT_BRAIN.md. No gameplay or DM prompt changes in the diagnostic task.
## Corrective 0.0.39

The four corrective workstreams were integrated into godot and alpha 0.0.39 is live. See TESTING.md for the scoped evidence, release checks and Windows owner acceptance.

## Deferred / separate work
Performance: preserve existing pinned rules, persistent IPC, background paths and retained UI; review initial binding, remaining main-thread mechanical/reconciliation paths, revision-aware inventory/equipment/spell projections and owner latency. Keep diagnostics safe and bounded.
Cloud sync optional, separate from gameplay critical path. Preserve campaign portability and local saves; no forced cloud dependency.
Persistent cartography: one campaign world, stable location IDs and parent relationships, world/regional ink-on-parchment, fog/discovery and red committed travel paths. Global mile plane x east/y north, nullable unknown positions. Later settlement/interior maps use parent-scoped feet/floors and known frame links, not enlarged world icons or fabricated global positions. No hidden disclosure or arbitrary generation; player projection separate from private context. Click known location for info, separate Open Map drilldown, Travel submits intent, browsing never moves party. Fast travel follows validated routes, pace, time/resources/conditions/encounters; no auto-success or teleport. Tactical geometry deferred beyond current combat scope. Original 150–250 art target and approved map controls retained; later local art/schema only in reviewed scope.
Custom items: preserve immutable official 2014/2018 catalogue, stable IDs and campaign-local typed definitions/instances/provenance. Reuse official templates for ordinary variants; novel DM-designed attributes explicitly grounded in rules, validated ranges/units/references/compatibility, no arbitrary SQL or silent bonuses. Preserve charges/state, distinguish custom from RAW, no silent cross-campaign promotion. Unsupported effects explicit until generic operations connected.
Preserve all existing GUI controls, approved layout, draft and save/reopen, equipment compatibility/hand occupancy/attunement/proficiency consequences, no direct UI writes or unnecessary AI roundtrip for deterministic equipment. Multi-intent actions ordered with durable IDs and actual outcomes, stop on decision/interruption; no fake success, ordinary conversation no mandatory roll.
Historical roadmap and assignments preserved at godot 4311081cc77874f5c2349b55eeec749ba074c18e and corrective-ai-039 c7968d0623da3ecf0850a870f781c2439325bd48.
