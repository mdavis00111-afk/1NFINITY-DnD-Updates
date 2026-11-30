# M04 restart — build-map review

Baseline: 8c71ff7d51449e7fd9a7b50301b187ab86d864dd. Owner directs exact M04 sequence, no redesign or later-stage work. Native validation deferred.

## Step 1 — working route inventory

| Route | Existing entry points | Review status |
|---|---|---|
| Item Catalog | physical_options, official_definition, custom_valid | 50 canonical equipment parameter profiles match pinned JSON; preserve custom identities |
| Equipment store | legacy assignment reconciliation | review pending |
| Noncombat store | gear_stats, equipment_action, wear_duration, weight, owned_guards, mirror_commands | AC profile routing authored; assignment, carrying, timing and proficiency parity pending |
| Gameplay Session | encounter_attack, _apply_encounter_attack, combat_proficiency | melee/unarmed routing authored; attack/DC and restriction parity pending |
| RAW helpers | game/turns/raw_mechanics.gd | existing armour penalty check confirmed; check/DC migration pending |

## Prior work disposition

A: retain canonical data (50/50 exact source projection match); SQL compilation pending.
B: retain source routing subject to parity review.
C: retain unarmed/handling work; armour penalty path confirmed; simplified redundant expression.
D: retain context projection, correct reach; remaining range, restrictions, ammunition costs and RAW links open.
E: retain three potion records for step 3; not a completed batch.

## Build-map ledger

1. Ordinary weapons/unarmed, armour/shields, equipment changes, attack/DC: in progress.
2. Damage, properties, range/reach, handling, proficiency, costs, AC, assignment, carrying: partial.
3. Consumables, resources, rests, checks, movement/interaction, duration, charges, attunement, currency: partial.
4. Abilities, traits, proficiencies, feats and features: open.
5. Parity, reusable primitives, independent fixtures: open.
6. Canonical icon mapping and report: open.

No compiled catalogue, native tests, or release. Existing schema extensions remain subject to M04 contract review. No work outside M04.

## R2 correction

M04 R2: step 1 correction moves ordinary unarmed attack preparation into the versioned operation record and shared mechanical executor; existing guarded combat settlement still performs rolls and commits. Compiler enforces the exact operation shape. Equipment profiles remain reference data; full attack/AC/assignment migration, receipt provenance, fixtures and compilation/native validation remain open. No release.
