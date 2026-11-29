# Current implementation status

Branch corrective-ai-039; published 0.0.38, corrective 0.0.39 unpublished. Binding requirements and existing outcome functionality in PROJECT_BRAIN.md; architecture in architecture.md. Status below is source checkpoint evidence, not runtime acceptance.

## Implemented / partial

The release candidate adds DM-adjudicated travel on verified routes, including exact selection guards for map requests. The same packet loop refreshes local history on arrival, return, significant local changes and every 15 Adventure requests. Combat can end through adjudicated retreat or surrender using the same aftermath handoff. Exploration zero HP uses the existing death transitions, NPC archive and player recovery flow. Spell and damage effects can reference committed operation numbers so Godot derives damage totals and halves them on a verified save.

The corrective branch now keeps live location memory and separate Adventure and encounter histories. A DM action can request written rules and repeat verified mechanics before final narration. Standalone settlements and the existing work journal bind each step to a distinct request ID, actor and revision. The generic batch handles HP, temporary HP, conditions, effects, resource use, spell slots, ordinary ritual costs, item consumption and charges, currency and XP. Existing equipment, inventory transfer and story operations remain available. The automatic NPC scheduler advances after final narration, including bonus-only actions.

## Outstanding defects / validation

Next verify the final tree with the full Linux suite and additional focused semantic scenarios, verify the staged release inventory against live godot. Priced or consumed material components, triggered reactions and full level-up choice application remain outside the verified coverage. Preserve existing narrow handlers until equivalent typed coverage exists.

## Evidence and next step

Godot 4.7.2 Linux, disposable SQLite. `python3 design/tools/run_linux_smoke.py --semantic-mode corrective-build sqlite character layout campaign ai_profile gameplay world coordinator cartography_assets cartography_renderer persistence noncombat complete_gameplay semantic_integration` passed all 14 suites before the final item/charge and repair changes. The focused scenario verified serialized role separation, restart between operations, replay, atomic rollback, Fireball SQL/eligibility, saving throws, dice, slot debit, persistent NPC death, automatic bonus-only NPC turns and Adventure aftermath. Earlier `--semantic-mode dm-map sqlite campaign gameplay ai_profile semantic_integration` passed, including the real Gemini body builder. Native Windows and live Gemini remain owner acceptance.
