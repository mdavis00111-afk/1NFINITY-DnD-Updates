# Current implementation status

Branch corrective-ai-039; published 0.0.38, corrective 0.0.39 unpublished. Binding requirements and existing outcome functionality in PROJECT_BRAIN.md; architecture in architecture.md. Status below is source checkpoint evidence, not runtime acceptance.

## Implemented / partial

The release candidate adds DM-adjudicated travel on verified routes, including exact selection guards for map requests. The same packet loop refreshes local history on arrival, return, significant local changes and every 15 Adventure requests. Combat can end through adjudicated retreat or surrender using the same aftermath handoff. Exploration zero HP uses the existing death transitions, NPC archive and player recovery flow. Spell and damage effects can reference committed operation numbers so Godot derives damage totals and halves them on a verified save.

The corrective branch now keeps live location memory and separate Adventure and encounter histories. A DM action can request written rules and repeat verified mechanics before final narration. Standalone settlements and the existing work journal bind each step to a distinct request ID, actor and revision. The generic batch handles HP, temporary HP, conditions, effects, resource use, spell slots, ordinary ritual costs, item consumption and charges, currency and XP. Existing equipment, inventory transfer and story operations remain available. The automatic NPC scheduler advances after final narration, including bonus-only actions.

## Outstanding defects / validation

Publish the validated source through the existing godot alpha packaging workflow. Verify the public manifest, immutable source, 410 blob hashes and synchronized version stamps. Owner Windows gameplay, live Gemini, layout and updater rollback remain acceptance tests. Priced or consumed spell components, triggered reactions and full level-up choice application remain outside this candidate's implemented coverage.

## Evidence and next step

Godot 4.7.2 Linux import and all 14 smoke suites passed using disposable SQLite with `python3 design/tools/run_linux_smoke.py --semantic-mode corrective-build`. Eight focused semantic modes also passed: dm-map, conditional-check, chat-recovery, dm-first, transport-retry, menu-shortcuts, typed-invite and provider-format. The serialized dialogue request was captured through the Gemini HTTP body builder. The corrective fixture verified persistent lookups and replay, Fireball saves and rounded damage derived by Godot from committed rolls, atomic slot and NPC death updates, automatic NPC turns, distinct steering and memory, local return and 15-turn refresh, and exploration death recovery. The existing alpha packager completed an isolated local 0.0.39 dry run with 410 verified Git blobs and both version stamps synchronized. Live publication and native Windows acceptance are tracked separately.
