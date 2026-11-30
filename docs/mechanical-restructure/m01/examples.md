# M01 worked profile drafts

These dry records specify inputs, typed operations and expected facts for design review. Operation labels below map to versioned opcodes or guarded groups in the [contract](contract.md). No row is marked migrated by these examples.

## Fire Bolt — `spells/fire-bolt`

Pinned source `5e-2014-2018/srd51-2018-r2/spells/fire-bolt`. Verified pinned fields include ranged spell attack, one action, V/S, 120 ft, fire damage and character-level dice thresholds. Applicable spell attack and damage references belong in `record_rule`.

| Order | Typed operation | Dependency or result |
| ---: | --- | --- |
| 10 | Validate caster access, V/S, action and target type creature or object, actual range ≤120 ft and applicable verified attack context | Snapshot, accepted target and relevant context. Verify object damage and ignition classification before executing the affected object branch. |
| 20 | Spend applicable action; execute ranged spell attack | Godot selects spellcasting ability/proficiency and verified modifiers versus target AC. Rolls an attack with applicable advantage/disadvantage. Output hit and critical. Cantrip spends no spell slot. |
| 30 | Roll damage on hit | At character levels 1/5/11/17 use 1/2/3/4 d10 fire. Apply RAW critical dice rules when eligible. Miss skips damage. |
| 40 | Apply verified typed fire damage on hit | Creature branch applies defenses, HP and death transitions. Object branch needs verified durability/defense handling or an explicit missing capability. |
| 50 | Apply ignition fact on verified object hit only if flammable and neither worn nor carried | Uses pre-bound facts. An unsupported object state cannot be supplied as a fabricated outcome. |

Receipt selects caster, target, attack dice/total/hit/critical, damage dice/applied damage, relevant public impact and ignition if verified. Initial M03 target is the creature path. Full Fire Bolt coverage requires object target support. Verify object rules and AC/HP facts from the correct source before enabling that route.

## Potion of Healing — `magic-items/potion-of-healing-common`

Pinned source `5e-2014-2018/srd51-2018-r2/magic-items/potion-of-healing-common`, with relevant activating-an-item and damage-and-healing sections. Start with self-use parity. Review other administering behavior as a separate scoped route.

| Order | Typed operation | Dependency or result |
| ---: | --- | --- |
| 10 | Validate self target, held/accessible owned item instance and applicable activity/action/availability | Existing instance identity, pinned definition and verified action eligibility. |
| 20 | Stage action cost when applicable and one consumable decrement | If unavailable, reject before rolling. |
| 30 | Roll healing `{count:2,sides:4,modifier:2}` | Output raw dice and total healing. |
| 40 | Apply healing capped at target maximum HP | Commit updated HP and inventory together. |

Receipt selects target, die values and total, actual HP restored/remaining and consumed quantity. Source is compiled separately from the shipped legacy healing JSON. A full or near-full HP case still respects valid item use and the HP cap.

## Mage Hand — `spells/mage-hand`

Pinned source `5e-2014-2018/srd51-2018-r2/spells/mage-hand`. Verified pinned text and metadata require V/S, one action, chosen point within 30 ft, one minute and no concentration. The hand vanishes if ever farther than 30 ft from the caster or recast. Dismissal and control each use an action.

| Order | Typed operation | Dependency or result |
| ---: | --- | --- |
| 10 | Validate spell access, V/S, action, verified reachable rule-defined position and available duration clock | Same canonical position/range vocabulary as Fire Bolt. |
| 20 | Consume action if applicable, stage ending previous instance from same caster and create typed hand instance | Cantrip with no slot. One-minute lifetime, no concentration link. |
| 30 | Register permitted control and expiry transitions | Control action moves hand at most 30 ft per use. Maximum carry 10 lb. Forbid attacks and magic-item activation. Track separation, recast, dismissal and elapsed-time expiry. |
| 40 | Expose applicable interaction limits and RAW to the DM | Actual unlocked or open status and object possession rely on verified state. Contextual manipulation stays narrative within confirmed rules. |

Receipt selects caster, public position, duration/expiry, active instance identity and relevant limitations. If the game lacks enough authoritative clock or movement facts, report that limitation and gate that affected route. Neither a GM claim that time passed nor untracked distance becomes persisted expiration without an authorized timing/fact input.

## Bandit — `monsters/bandit`

Source `5e-2014-2018/2014-creature-core-batch-001/monsters/bandit`. The packaged batch cites a 2018 Basic Rules PDF page and explicitly marks its actions, traits and special effects unencoded. Match the specific legitimate source and redistributable references before activating a complete profile.

| Order | Typed operation | Dependency or result |
| ---: | --- | --- |
| 10 | Resolve identity from registered `actor_generate` with canonical Bandit ref and accepted scene bindings | Godot derives generation key and source event and checks known actors. Matching existing NPC returns the existing actor record unchanged. |
| 20 | Stage new profile snapshot | Known base attributes STR 11 DEX 12 CON 12 INT 10 WIS 10 CHA 10, AC 12, walk 30 ft, HP 11 or authorized roll using `2d8+2`. Source defines allowed selection. Existing actor retains original HP. |
| 30 | Verify and populate full sourced gear, attacks, proficiencies, saves, traits, movement, special abilities and spellcasting applicability | Keep unknown fields distinct from verified absence. Complete profile awaits source review and build. |
| 40 | Insert one authoritative actor identity, canonical revision and validated sheet | Require the complete profile for a new mechanical combatant. Retain scoped visibility and stable identity on repeat. |

Receipt selects public identity/reference and generation or reuse result. Private sheet stats stay within authorized gameplay projections. A partial descriptive NPC remains available through the existing route with explicit coverage. It cannot receive invented combat statistics.
