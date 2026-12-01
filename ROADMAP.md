# Roadmap
Binding final architecture in PROJECT_BRAIN; status in current-work. No new engine or GUI.

## Planned work — Mechanical SQL and Godot restructure

The [master build list](docs/mechanical-restructure/README.md) sequences source inventory, contract, loader and save compatibility, proof records, mechanical families, generation, turn integration and rollout. Read the [v0.0.61 audit](docs/mechanical-restructure/audit.md) first. M01 was accepted and M02 is complete on its development branch. The [item icon contract](docs/mechanical-restructure/item-icons.md) schedules the Potion of Healing lookup in M03 and source-wide mapping and gap reporting in M04. The [M03 checkpoint](docs/mechanical-restructure/03-engine-slices.md#development-checkpoint) verifies the potion and its art mapping. Verified spell range and effect prerequisites remain open. M04 reached its staged handoff with explicit backfill. M05 Step 5 is authoring reviewed spell and condition families. The owner authorized publication after the remaining development and rollout gates. The released version stays at v0.0.61.

## Current priority — architecture restoration
The ordered work is implemented across the Combat verification, clipboard diagnostics and approved outcomes/portraits branches. Local acceptance covers Linux and X11. Owner playtest covers the live Windows update, live Gemini and the original map case. The stateless relay and dialogue recovery correction is live for owner testing. The active DM narrates contextual actions such as shoving when no catalogue command matches. See TESTING.md and HANDOFF.md.

## Corrective 0.0.39

The four corrective workstreams were integrated into godot and alpha 0.0.39 is live. See TESTING.md for the scoped evidence, release checks and Windows owner acceptance.

The SQLite command sheet and the first mechanical/generation profiles are in place. Extend structured profiles as verified 2014 rules are available, reusing existing Godot handlers for other spell effects, item and weapon operations, and NPC and character generation branches. The written rules and executable parameters stay independently traceable.

## Deferred / separate work
Performance: preserve existing pinned rules, persistent IPC, background paths and retained UI; review initial binding, remaining main-thread mechanical/reconciliation paths, revision-aware inventory/equipment/spell projections and owner latency. Keep diagnostics safe and bounded.
Cloud sync optional, separate from gameplay critical path. Preserve campaign portability and local saves; no forced cloud dependency.
Persistent cartography: one campaign world, stable location IDs and parent relationships, world/regional ink-on-parchment, fog/discovery and red committed travel paths. Global mile plane x east/y north, nullable unknown positions. Later settlement/interior maps use parent-scoped feet/floors and known frame links, not enlarged world icons or fabricated global positions. No hidden disclosure or arbitrary generation; player projection separate from private context. Click known location for info, separate Open Map drilldown, Travel submits intent, browsing never moves party. Fast travel follows validated routes, pace, time/resources/conditions/encounters; no auto-success or teleport. Tactical geometry deferred beyond current combat scope. Original 150–250 art target and approved map controls retained; later local art/schema only in reviewed scope.
Custom items: preserve immutable official 2014/2018 catalogue, stable IDs and campaign-local typed definitions/instances/provenance. Reuse official templates for ordinary variants; novel DM-designed attributes explicitly grounded in rules, validated ranges/units/references/compatibility, no arbitrary SQL or silent bonuses. Preserve charges/state, distinguish custom from RAW, no silent cross-campaign promotion. Unsupported effects explicit until generic operations connected.
Preserve all existing GUI controls, approved layout, draft and save/reopen, equipment compatibility/hand occupancy/attunement/proficiency consequences, no direct UI writes or unnecessary AI roundtrip for deterministic equipment. Multi-intent actions ordered with durable IDs and actual outcomes, stop on decision/interruption; no fake success, ordinary conversation no mandatory roll.
Historical roadmap and assignments preserved at godot 4311081cc77874f5c2349b55eeec749ba074c18e and corrective-ai-039 c7968d0623da3ecf0850a870f781c2439325bd48.
