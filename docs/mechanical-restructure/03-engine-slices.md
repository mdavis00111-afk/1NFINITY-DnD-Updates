# M03 — Shared executor and three vertical slices

**Depends on** accepted M02 foundation. **Approval** required. **Workstream** Godot execution and first executable records.

## Build sequence

1. Add typed dispatch from existing operation registry into the catalogue executor. Compile the chosen record into a bounded plan using trusted Godot handlers. Preflight source/target/restrictions, access and resources. Evaluate operations in order against projected state and commit one guarded result after completion. Bind any rule-defined decision or roll pause to the same request and record revision.
2. Reuse existing helpers for action budgets, ability modifiers, dice, attack/critical, damage and HP cap, inventory instances, slot debits, conditions, and death state. Extract shared validation and mutations where necessary. When a record becomes executable, route both entry directions to that executor and preserve the existing endpoint for unmigrated records. Never apply both.
3. Migrate the common Potion of Healing. Source its `2d4 + 2`, target, HP cap, eligible inventory instance and consumption. Check valid use, near-max HP, absent or equipped instance, correct change at one state revision and retry without a second roll or debit.
4. Build Fire Bolt's spatial/target checks, action and components, spell attack modifier, character-level scaling, hit/miss, criticals and typed fire damage. Cover the published object effect using verified object type and whether carried or worn. If world state cannot establish ignition prerequisites, prove the missing-fact decision and leave that coverage explicitly incomplete. Check miss, critical, levels 1/5/11/17, immunity and unsupported target.
5. Build Mage Hand's cast requirements, range and duration as an ongoing effect, with typed limits and clear character-action capabilities. Verify expiration, action timing and forbidden use. Keep contextual uses with the DM within the verified written limits. Review the exact RAW before encoding range, dismiss and disappearance conditions.
6. Implement the [Potion of Healing SQL icon pilot](item-icons.md#stage-acceptance). Resolve the stored canonical identity, display the existing red potion atlas cell, and cover inventory and existing potion artwork surfaces. Use the same reference for the legacy saved magic-item definition. Verify fallback and report cases without changing consumption.
7. Project the original text, verified rolls and changes and pinned written rules through the existing DM briefing. Confirm the UI reads the resulting HP/inventory/effects from SQLite. Cover same profile entry from Adventure and Combat at approved scope.

## Deliverables and gate

Three reviewable executable records, a reusable operation map and result projection, test evidence for successful/rejected/interrupted/retried requests, and a coverage handoff per record, plus the verified SQL-backed Potion of Healing icon and missing-icon report fixture. A missing spatial or duration prerequisite keeps affected behavior marked pending, even if companion operations pass. Prove a new same-family record uses data and existing handlers. No per-spell scripts.
