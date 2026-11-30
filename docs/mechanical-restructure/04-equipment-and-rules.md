# M04 — Weapons, armour, items, features and core rules

**Depends on** M03 executor and operation contracts. **Approval** all six steps in sequence. **Workstream** reviewed data and existing mechanics integration.

The owner approved mechanical data entry, SQL records, source implementation, runtime routing, fixtures and artwork mapping for all six steps without additional batch approvals. Codex owns M04 and may compile and validate reviewed records throughout development. Record completed batches and targeted Godot checks in the [build log](build-log.md). Follow the M03 execution contract and update the brain and Git handoffs at each completed step. The active stage is M04. Complete its gate before advancing in M01–M08 order. Publication uses the M08 release gate.

## Build sequence

1. Inventory working routes in Item Catalog, equipment and noncombat stores, Gameplay Session and RAW helpers. Begin with an approved batch of ordinary weapons/unarmed strikes, armour/shields and equipped item changes. Map attack and DC calculations to reviewed attributes and modifiers.
2. Migrate weapon damage dice, weapon properties, range/reach and handling rules. Record rules for ability selection, proficiency and attack contexts, including restrictions and resource or ammo changes when applicable. Route AC, proficiency, item assignments and carrying data through existing canonical records and ownership rules.
3. Move rations and healing profiles, class actions and resources, rests, trained checks and movement/interaction rules in reviewed families. Specify durations, reset clocks, charges, attunement, magic effects and interactions with conditions. Reuse payment authority, denominations and idempotency. Catalogue trade requirements stay in the translator command sheet while executable currency rules stay with mechanics.
4. Convert abilities, traits, proficiencies, feats, class/subclass and background feature effects with structured prerequisites, triggers, modifiers and outcomes. Maintain separate ledger rows for supported features, reference-only information and missing mechanics. M05 owns the shared ongoing-effects contract. Coordinate ordering and precedence there.
5. Compare record by record with old working routes. Add reusable primitives for sourced rules where current functions cannot express them. Keep record-specific exception tests and write each new batch with independent fixture IDs so parallel authors can integrate cleanly.

6. Complete the [item icon mapping](item-icons.md). Audit applicable canonical equipment and magic-item definitions, apply the shared SQL-backed presentation lookup across existing item displays, and reuse visually appropriate artwork. Generate the reusable report for missing rows, empty references and invalid or unsuitable art. Retain evidence of exclusions and outstanding artwork. Track later artwork and SQL backfills against the same report until full coverage.

## Deliverables and gate

Coherent implementation checkpoints with compiled records, runtime routing, written rules links, a parity/coverage matrix and evidence for successful, rejected and retried commands. Cover equipment state and combat action budget in both views. Preserve player-picked equipment, item IDs and custom definitions. Retire each legacy route only at M08's gate. The icon completion gate is valid, visually appropriate references for every applicable item. Keep unresolved visual coverage open when art is still missing.
