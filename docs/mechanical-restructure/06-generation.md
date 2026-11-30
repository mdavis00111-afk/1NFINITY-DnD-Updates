# M06 — NPC and player character generation

**Depends on** M03 and the relevant approved M04/M05 feature and spellcasting contracts. **Approval** per batch. **Workstream** source profiles, actor generation and character creator integration.

## Build sequence

1. Audit the pinned creature batch, existing template adapter and generation key rules. Map canonical stats, hit dice or fixed HP, AC, movement, senses, gear, attack, skills, saves, traits, proficiencies and spellcasting into typed SQL. Model required choices and any allowed local rolls. Keep absent or contextual data explicit.
2. Begin with a reviewed Bandit profile. Bind a translator proposal to the existing registered generation command and canonical template ID. Use stored stats and Godot's approved rolls. Generate the sheet once. Reuse actor identity and authoritative state when a local NPC already exists. Verify descriptive upgrades, generation keys, death, privacy and the same name referring to distinct people where appropriate.
3. Map existing character options to sourced race, class, background, subclass, features, proficiencies, equipment, skills, spell choices and progression data. Encode choice prerequisites and defaults. Preserve interactive player choices and the current creator, draft and save behavior. Choose the initial playable subset and document legacy class cases as separate batches.
4. Route new creations through the same catalogue/validation primitives and store source revision and saved choices with the actor. Keep master character library and campaign records separate. Preserve manually chosen or custom portraits, NPC portrait consistency, stable actor IDs and any existing name, inventory, HP, conditions and progress when loading.
5. Verify fresh creation, editor round trip, campaign Add Character return, saved-character reopen and two calls with the same NPC generation reference. Check a different approved identity and audit a missing optional stat and a missing required stat separately.

## Deliverables and gate

Approved creature and class batches, explicit source and completeness ledger, retained old character and NPC snapshots, verification of duplicate prevention and no GUI redesign. Document which saved actors can continue using the legacy reader and which explicit upgrade actions can use new profiles. Existing NPC regeneration is outside scope.
