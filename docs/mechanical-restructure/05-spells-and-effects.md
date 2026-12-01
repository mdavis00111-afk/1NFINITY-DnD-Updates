# M05 — Spells, conditions, duration and concentration

**Depends on** M03. **Approval** per family. **Workstream** shared rules runtime and reviewed spell/condition data.

## Build sequence

1. Inventory spells by requirement family and known source gaps. Start with casting access, timing, rituals, scaling and slot/material components, then attack spells, save effects, conditions, ongoing/concentration spells and more complex triggers. Move the current focused healing slice through the common executor while keeping its verified existing coverage.
2. Implement reusable selection, expression, attack and saving throw operations. Support typed caster/target stats, saving-throw DC, cover or advantage inputs, result-driven branches (including reduced damage), per-target results and deterministic immunity/resistance/vulnerability ordering. Verify upcasting and cantrip scaling separately. Track modifiers from effects rather than accepting a provider's computed amount.
3. Specify condition application/expiry, repeat saves, concentration transitions, damage-triggered checks, limitations, conflicts, stacks and cleanup. Define authoritative turn/round/time boundaries in and outside combat. Persist exact instance, source and target identities and apply expiry once. Plan for leave-encounter, rest and interrupted actions.
4. Implement shared decision continuations for player checks, saves, eligible reactions and other required choices. Confirm acting/choosing actor and trigger window, record remaining effects and action budget, preserve settled outcomes across restart and resume exactly once. Supply these contracts to M07.
5. Author reviewed spell and condition batches using those primitives. Keep evidence and open gaps for ranges, AoE, contextual limitations, materials, summons, persistent objects and special feature interactions. Route source-backed missing decisions openly. Stop on missing RAW or required unavailable facts instead of translating prose into arbitrary writes.

## Deliverables and gate

Versioned record batches, shared clock/effect and decision contracts, migration state if needed and checks for hit/miss, partial saves, concentration loss/replacement, end of initiative, unavailable resources and resume after restart. Catalogue rows advertised as executable require their applicable conditions and costs. Report environment and scope of native/provider verification.


## Step 1 spell and condition inventory checkpoint

The [pinned inventory](m05-spell-condition-inventory.csv) enumerates 319 spells and 15 conditions from `srd51-2018-r2`. Requirement tags are based on explicit source metadata. The rows carry timing, range, components, duration, ritual and class/subclass references. Cost, component consumption, exact targeting and effect eligibility require review of the written rules. Ten records have structured healing data, including effects that do more than restore HP. Tags can overlap.

The first executor batch is the verified existing self-target first-level Cure Wounds and Healing Word slice. The existing handler proves slot availability, class and subclass access, hand availability and action budget, and settles one request with a guarded write. Preserve those boundaries when moving the ordered heal calculation to the shared executor. The pinned expressions are `1d8 + MOD` and `1d4 + MOD`, respectively. The casting costs are an action and a bonus action, respectively. Broader target access, range and upcasting are separate reviewed work.

Fire Bolt still requires verified distance, target type and object eligibility, including worn or carried state for ignition. Mage Hand still requires a verified placement and a durable instance with control, duration and disappearance rules. Their blocked catalogue records carry forward.

Regenerate the inventory from the repository root.

```sh
python -B design/tools/report_m05_spell_inventory.py > docs/mechanical-restructure/m05-spell-condition-inventory.csv
```


## Step 1 first-level healing checkpoint

Cure Wounds and Healing Word now run through ordered SQL records in the shared mechanical executor. The [coverage ledger](m05-healing-coverage.csv) records the verified self-target and first-level scope. The existing store verifies casting access, components, action eligibility and the owned slot. The executor projects the slot debit, verified roll and capped healing. The store settles the outcome once under its existing revision and replay guards. Cure Wounds consumes an action when cast in Combat. Healing Word consumes a bonus action. The Life domain's verified first-level bonus and existing spell grant behavior carry forward.

The catalogue rebuild, 19 authoring checks and isolated Godot Linux import, noncombat, M04 parity and complete-gameplay suites passed. The focused fixture exercised Adventure Cure Wounds, Combat Healing Word, action and slot settlement, and replay preserving the original roll and revision. Fire Bolt and Mage Hand retain their existing blocked statuses. The next map work is the reviewed Step 2 shared attack and saving-throw family.

## Step 2 shared spell calculations checkpoint

Four shared SQL rule records supply caster statistics and pinned damage tiers, cover, saving throw comparison and reduced damage. The executor selects an explicit list of eligible instance IDs, evaluates attack and saving throw outcomes, resolves spell damage dice and projects each target's damage against verified defenses and HP. It reuses the common d20 and damage rules. The [coverage ledger](m05-spell-math-coverage.csv) records exact limits and fixture evidence. The disposable Linux suite verifies cantrip tiers separately from upcasting, including both sides of tier boundaries. Full spell targeting, resource settlement and ongoing modifiers are scheduled in later M05 steps. Fire Bolt and Mage Hand retain their blocked cast records.

Next implement Step 3 authoritative clocks, conditions and concentration, then Step 4 durable decision continuations and Step 5 reviewed spell families.

## Step 3 effect storage foundation

The effect schema lives in the campaign database. It stores the exact mechanical record revision, source actor and request, and target memberships. One active concentration instance per source actor is enforced in SQL. Replacing it in the cast transaction closes the old instance and all of its projected conditions. Conditions from independent instances retain their own membership and project once per condition and target. An individual target can leave an effect after its own successful save. Persisted end reasons and revisions preserve which transition settled first.

The staged store can install its additive schema on an idle campaign and append transitions to a guarded transaction. Explicit deadlines use the tracked world clock or a verified encounter's round and turn-start or turn-end boundary for the designated actor. Unknown clocks require a ruling. A repeated deadline update leaves the first settled end revision intact. The spell rule record supplies the 2014 Constitution save threshold of 10 or half the damage taken, rounded down if higher, for each verified damage source. Zero damage schedules no save.

The expiry store is exercised in isolation. The remaining Step 3 work binds clock events and condition modifiers to authoritative turn, rest and encounter transitions, including skipped actors and interrupted actions. Source-backed condition restrictions, stacking and repeat-save triggers still need integration. Step 4 owns the persisted decision window and restart-safe concentration and other player saves. Mage Hand also needs placement and an independently identifiable persistent object with control and disappearance rules.

### Boundary and stacking contract

An effect's pinned record supplies the deadline, repeat-save phase, restrictions, and any explicit rest or encounter-exit outcome. The source request binds the caster and targets at cast time. Repeat-save triggers store the target, originating effect, save ability, DC and turn phase. They become candidates only at the specified actor boundary while the same target membership and source instance are active. Resolve expiration for that boundary before looking up repeat saves. The continuation binds the verified encounter, round, actor, phase and effect identity to settle the same window once.

A six-second Combat round is one passage of in-world time, regardless of participant count. Initiative deadlines use the ordered round and actor edges. Adventure deadlines use the existing tracked world epoch. A missing epoch or a boundary that cannot be represented after encounter exit requires resolution from the pinned rule and verified context. A rest advances an established clock by its verified duration. Explicit rules govern rest-specific removals. An interruption during longer casting follows the casting rule and must preserve the unspent slot. Starting a different concentration effect, voluntarily ending concentration, incapacitation, death and a failed required save close the applicable source instance. A pending save retains the exact source effect and damage event.

Each condition contributes its consequence once even if multiple instances impose it. On expiry or cure of one instance, recompute from all remaining instances. For overlapping casts of the same spell, compare the reviewed potency per affected rule and apply only the most potent benefit. Different spells can combine when their applicable rules allow it. The pinned casting rule provides no universal resolution for materially different effects of indeterminate potency. Require a sourced comparison before projecting such an outcome. Keep the individual spell instances for expiry, dispel and concentration cleanup. Spell-specific limitations and condition restrictions stay with the reviewed effect families.

## Step 4 durable decision contract

A paused command has a stable request, command ordinal and trigger window. Its campaign decision row records the acting actor, choosing actor, listed options, exact remaining operation ordinals and active effect IDs. Initiative decisions also retain the authoritative action budget. A reaction window requires an available reaction. The scheduler supplies the exact trigger after verifying the rule and context.

The chooser and trigger must match the stored window. The settlement statement must run in the same existing guarded campaign transaction as the verified mechanic and revision advance. A rollback leaves the window open. Repeating the same settled selection returns the verified stored result without rerolling or spending again. A different choice against the settled window is rejected. A caller reopens the database and resolves a pending decision by request ID. M07 uses this contract when it schedules and resumes live turns.

## Step 5 visible-creature saving throw cantrips

Sacred Flame and Poison Spray are the first reviewed saving throw cantrip family. Their compiled records provide range, action cost, zero slot debit, save ability, cover treatment and character-level dice. The shared executor requires verified access, verbal and somatic components, a visible creature, a clear path and an available action before producing a cast projection. A successful save rolls no damage. A failed save resolves the pinned dice and applies the existing damage and HP projection. The fixture verifies the 60-foot Sacred Flame case against three-quarters cover and the 10-foot Poison Spray case against immunity.

The executor uses verified context in isolation. The production cast caller must bind that context and commit the same projection through the guarded pipeline. Four of the 319 pinned spell identities now have scoped executable records, two are explicitly blocked, and the remaining 313 have inventory entries awaiting individual review. The 15-condition inventory has independent condition storage and projection, with no completed per-condition executable records in this batch. Fire Bolt still requires the verified spatial and object states. Mage Hand still requires the persistent object and lifecycle work.

## Step 5 active condition consequence batch

The first condition batch compiles Blinded, Deafened, Incapacitated, Paralyzed, Poisoned, Prone, Restrained, Stunned and Exhaustion. It projects only consequences of an already committed condition and trusted context. Sight and hearing checks require explicit sensory facts. Prone and close-range critical rules require verified attack distance. Advantage and disadvantage are returned independently for the common roll resolver. Exhaustion projects the six cumulative 2014 levels from a verified level. The [coverage ledger](m05-spell-math-coverage.csv) records the scope. The next condition batch needs source-relative facts, entry and exit effects, or other context for Charmed, Frightened, Grappled, Invisible, Petrified and Unconscious.

## Step 5 source-relative and entry condition consequences

The second condition batch adds Charmed, Frightened, Grappled, Invisible, Petrified and Unconscious. The executor requires a verified actor relationship for Charmed and line-of-sight or voluntary movement facts for Frightened. SQLite exposes the active effect instance, source and record revision for each target condition. Grappled projects zero speed and the cleanup requirements. Invisible projects the written attack effects and the relevant observer and hiding requirements. Petrified and Unconscious project active restrictions and flag physical transitions. The settlement caller still has to apply the pinned transformation, suspended poison or disease, dropped items and Prone on entry where applicable. All fifteen pinned condition identities now have scoped executable projections. Their use by production turns remains part of integration.

The shared save context combines verified actor and effect modifiers, advantage and disadvantage, automatic failures and exhaustion before the scheduler generates dice or opens a decision. Its returned record keys identify the exact contributing condition profiles.
