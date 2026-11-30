# M01 acceptance fixtures and open decisions

These are future build cases, specified here as inputs and expected verified results for the owner and next chat. Dice shown are injected fixture values for an eventual local check. This stage evaluates the design and document structure only.

| Case | Input | Expected behavior | Stage |
| --- | --- | --- | --- |
| No-op and history | Six eligible turns per speaker, one local refusal, then current ordinary dialogue | Latest five real messages per speaker where available, chronological and same scope, current source once. Empty operation set. Adventure narrates once. | M07 |
| Offer only | Seller quotes 3 cp, player asks if that is negotiable | No transfer or debit. Godot forwards ordinary dialogue. | M07 |
| Agreed quote | Seller quoted 3 cp earlier, player says “I pay him” with only 10 gp | One typed transfer for 3 cp. Godot validates payer, payee and funds, commits once. Player holds 9 gp, 9 sp and 7 cp. | M07 |
| Inbound echo | DM confirms the previous payment after the debit | No second transfer, no unsolicited second Adventure call. The next inbound/outbound notes carry actual receipts. | M07 |
| Healing and retry | Potion instance quantity 1, HP 8/10, raw dice 1 and 4. Lost transaction acknowledgement and same request replay. | Verify roll total 7, actual restored 2, HP 10, one consumed instance. Same committed dice and revision on replay. | M02/M03 |
| Unknown or stale action | Record version unavailable, source actor mismatches, or target signature changed across pause | Explicit recovery or rejection. No new roll, resource debit, replay or execution of substitute profile. | M02/M03 |
| Fire Bolt | Creature, verified range/AC with a hit and a miss, caster levels 1/5/11/17, a qualifying critical and fire immunity | Dice scaling is 1/2/3/4 d10. Miss spends valid action without damage. Critical and immunity follow sourced rules. No forced ignition on creatures or carried objects. Unknown object facts gate the applicable branch. | M03 |
| Mage Hand | Cast within range, move to verified legal points, try to carry 11 lb or activate magic item, then dismiss or recast | Verified hand effect and expiry. Disallowed attempt cannot produce the forbidden result. Dismissal or recast removes the old instance; wait past the timer with verified time expires it once. | M03/M05 |
| Save-linked effect | Successful and failed saves with the same verified spell DC and effect dice, plus confirmed immunity case | Typed success/failure predicates choose exact operations. No provider-selected damage amount, flags or condition. Verify action and state delta through existing views. | M05 |
| NPC reuse | Bandit generation twice for same identity, then newer bundle revision | Same actor and saved state. Initial full template required for a new combatant. Different approved identity is a separate case. | M06 |
| Combat pause | NPC A prompts player save/reaction followed by NPC B and the player's turn. Close and reopen during pause. | Exact actor and decision restored. Verify result once, resume A if needed, then B. Final confirmed result narrated before player enabled. | M05/M07 |
| Existing saves | Legacy master/campaign, pending standalone/adopted actions, active encounter, portrait and custom item | Stable IDs and history, migration or safe compatibility read, no regeneration, no lost progression. | M02/M08 |

## Decision log

| Topic | Proposed decision | Remaining gate |
| --- | --- | --- |
| Asset layout | Read-only mechanical companion, linked to pinned catalogue. Immutable written RAW remains in the existing database. | Accept at M01 review. M02 proves loader and generated packaging contract. |
| Execution model | Ordered operations and typed predicates. Reuse local handlers. One transaction per complete command plus exact continuations. | Accept at M01 review. M02 specifies actual status mappings, durable continuation representation and caps. |
| Target facts | Use validated spatial/object records or a typed, scoped table ruling. A fact can establish authorized circumstances and cannot dictate a calculated result. | M03 must prove Fire Bolt creature targeting and Mage Hand range and clock or leave affected slices blocked. Qualifying object fire requires sourced object capability. |
| Timing and reactions | Use verified campaign elapsed time plus initiative/turn boundaries. Store exact pause/decision/trigger for applicable cases. | M03 needs a minimal clock adapter. M05 settles effect lifecycle edge cases and actor windows. |
| Sources | Public rules references linked by pinned identity. Private references are metadata pointers; no private text or unlicensed full records in distributed assets. | Bandit full profile is a source gap. Accept redistributable source before M06 marks it executable. |
| Existing saves | Start without mandatory schema changes. Prefer backward-compatible reader and additive data when necessary. | M02 identifies actual save changes and their rollback limits. M08 gates live rollout. |
| Scope and validation | Build by reviewed family/batch and exercise explicit design cases as authorized. | Live Gemini on hold. Future stage approvals are separate. |

M01 review asks the owner to accept these contract choices and authorize M02 separately. Source and design proof are enough to review M01. Runtime truth requires implementation and validation in the corresponding stage.
