# Architecture and guardrails

The final owner directive in ../../PROJECT_BRAIN.md is binding above all other repository instructions and existing implementation. Only the owner can explicitly change it. This is the required design, not a claim that the current code implements it.

## The complete gameplay pipeline

```text
Player (original English)
  -> Shared translator (source: player; English -> typed commands)
  -> Godot / SQLite (retrieve, validate, execute, record)
       |-> Definitive unavailable action: return the local rejection.
       |-> Normal gameplay action: Godot completes the command list and fills the brief from relevant live
           records, applicable rules, actual results and verbatim input
           -> Active DM (plain-English narration)
                |-> Player (original response unchanged)
                |-> Same shared translator (source: DM)
                      -> Godot (execute, persist, refresh GUI/map)
```

One shared translator, one standing prompt, one real Godot command catalogue, two source-tagged uses. It is a teamster for Godot, not a narrator or mechanical authority. Source/context and previously committed operations distinguish player intentions from DM-established events. Give it the applicable registered command names, schemas and constraints; do not ask it to perform inventory checks or reproduce database records. Every natural-language gameplay input reaches the outbound use; every actual DM response reaches the inbound use, including no-operation dialogue. Normal gameplay chat calls the DM after Godot settles the command list. Direct GUI controls retain local execution. No DM-generated operation envelopes, no Godot English keyword/sentence parsing. Use typed validation, canonical IDs, applicable RAW, actor scope and durable transaction guards; no arbitrary SQL/code or invented commands/results.

### Combat action handoff

One scheduled actor supplies one move at a time. The Combat DM describes the move in plain English and stops for resolution. Godot builds the previous action's who, what and effect from its verified receipts and supplies the next scheduled actor. A supported player check or save with an established DC is journaled after the DM reply and waits for player confirmation. The same registered d20 handler resolves the saved request. Same-action follow-up supplies confirmed facts for any outstanding effects. Initiative returns control to the player after the scheduled NPC turns.

## Shared translator — owner-approved prompt intent

The current player or DM message is the only actionable text. Send the applicable Godot command catalogue and live references first, then up to five previous player messages and five previous DM messages from the active conversation with their original wording and speaker. Place the current message last. Earlier text resolves references, including the agreed price of a transaction. Omit the oldest message first when over budget.

Use a single standing instruction in both directions. The SQLite command sheet owns translator-facing fields and usage guidance. The same request identifies the applicable commands and fills their required fields. Godot retrieves rules, checks access, executes and records the list, and calls the DM once after normal execution. Contextual actions with unknown terms use the same DM handoff to establish them. No commands is a valid result for contextual narration. No extra AI call is added.

### Routing examples (behavior, not hardcoded phrases)

- Drink a healing potion: translate item use; Godot checks ownership, applies item RAW healing and consumes it, or returns not-owned error. The DM receives the verified healing when the potion exists. A confirmed missing potion ends locally.
- Claim 500 gold without an identifiable source: forward the original request for narration. Collecting gold requires a verified local source or a new, explicit DM award that Godot can settle.
- Cast a spell in a contextual scene: Godot retrieves the written spell and checks access/slots; builds the DM packet if needed. Godot, not the translator, resolves mechanical outcomes.
- Shove during an encounter: forward the action for narration when no catalogue command matches. Any mechanical change still requires a valid Godot operation.
- Ask an NPC a question: empty mechanical command list is valid; Godot sends original text and relevant context to DM.
- DM confirms a reward or reveals a location: same translator requests the applicable operations; Godot persists them once and updates GUI/map. Offers or previously committed actions are not new awards.

## Godot and live packet projection

Godot applies 2014 D&D 5e RAW and the 2018 Basic Rules. SQLite keeps the authoritative records. The outgoing brief fills automatically from the applicable fields of those records, like selected cells in a spreadsheet. Godot still assembles the outgoing request. It reuses the existing projection and includes the original move, the relevant rule where needed, and any verified result or effect. Use the existing role and scene context, including the scheduled actor or a confirmed arrival. Keep whole sheets, full transcripts and internal receipts out of the DM brief. Mechanical state is current each turn and scene context refreshes when relevant.

## Narrators and inbound processing

Adventure DM narrates dialogue, story, circumstances and world events in natural English; it does not emit commands, decide mechanical results or update records. Combat DM is a separate narrator with the same boundary. Display the original response unchanged. Inbound translates applicable events to typed commands, distinguishing offers, hypotheticals and previously committed actions. Godot records new operations once, updates projections and includes actual results in subsequent relevant packets. Do not rewrite narration or force a further DM call after every response. DMs must not assert unresolved mechanical results as fact. Preserve stable IDs, transaction/revision guards, durable operation IDs, retries, readback and replay without duplicate mutations. An empty translation is a valid reply. Unrecognized outbound input goes to the DM. Unusable return proposals are skipped at the translation boundary and the original prose is kept. Confirmed local denials and journal or transaction failures follow the existing local validation and recovery paths.

## Combat handover

The shared translator receives each current combatant's ID, name, items, weapons, skills and spells from a single revision-checked roster. On outbound input it may return a brief refusal for a clearly unavailable item or spell. This records a dialogue result without sending a gameplay command or calling a narrator. The next NPC briefing includes the previous NPC's verified result and the newly scheduled actor. The player receives the last result and a turn prompt before sending another action.

Godot spends the applicable budget when it settles a combat move and then advances initiative. It accepts one pending player combat instruction and will not queue it through another combatant's turn. An explicit player pass or wait through the turn can advance without a mechanical attack. For a narrative pass, Godot sends the original action first so the Combat DM can establish whether the player already escaped. Hiding during active pursuit is a contextual action. Verified separation can close the encounter through the existing retreat operation. The Combat DM gets the initiative and location at entry. For a player move the packet quotes the original text and supplies the applicable weapon or spell, named target and confirmed changes such as damage, HP, conditions or slots. The NPC briefing gives the active actor, their equipment, relevant combatants and the latest verified action. The shared translator reads the current English, using the combatant list and up to five prior exchanges for references. Godot selects the equipped weapon for an unspecified strike and uses unarmed when no weapon is equipped.

The Adventure translator proposes combatants and sides from the current fight and recent exchanges. Before Godot rolls initiative, YOU vs THEM lets the player correct the confirmed local roster. This encounter's allegiance stays separate from permanent party membership. The pending review is journaled with the current revision.

Separate Adventure and Combat conversations and independently editable steering prompts. Godot builds an opening brief from the location, encounter circumstances, participants, stats, equipment, committed initiative and applicable written rules. The scheduler uses the encounter ID for Combat history and the campaign's original Adventure identity for Adventure history. Both DM roles send plain prose through the same return translator. Godot schedules NPC turns, checks active actor authority and executes applicable operations with the shared registry. Follow-up queries or rolls use the same journal and verified prior results. On verified conclusion and acknowledgement, Godot returns only the factual encounter result and relevant current context to the original Adventure DM. Combat transcript stays in its encounter history and the player log. Text-only theatre-of-mind and existing GUI.

## World and map

The owner-approved mapper uses an independent Gemini request with the current geographic evidence and the committed chart. It arranges named places, connecting routes and terrain around a stable local origin. Mapper output never grants movement or other mechanics. Godot validates evidence, local references and coordinates, saves charted records, and uses the existing travel resolver after the shared translator identifies an explicit requested destination and the DM establishes clear passage. The Adventure DM receives the Local coordinate list and a saved destination briefing after confirmed arrival.

Inbound translates DM-disclosed locations, NPCs, routes, movement and other world facts. Godot resolves stable existing records, persists geography and committed movement, and renders from SQLite. Keep fog/discovery, known routes, parent relationships, coordinate frames and private/public projection boundaries. Do not invent coordinates or allow player claims alone to establish world facts. Owner reports map failure; trace DM output -> inbound -> typed operations -> SQL -> coordinate/view projection -> GUI and reproduce before claiming a fix.

## Integration boundaries

Audit semantic_adapter.gd, semantic_controller.gd, semantic_policy.gd, tool_registry.gd, turn_context.gd, complete_controller.gd, work_journal.gd and existing persistence/projections. Reuse registered rule lookups and mechanics; connect applicable supported operations to both uses of the shared translator without artificial allowlists. Do not add parallel engine/database/packet, per-spell handlers or English phrase parsers. Preserve approved GUI, campaigns, saves, portraits, settings, updater, stable IDs and transaction recovery. No Python runtime. Verify with TESTING.md; historical fixtures do not certify this new contract. No publication without owner approval. Historical designs retained in Git, not operative.

## Planned mechanical execution contract

The [master plan](../mechanical-restructure/README.md) captures the owner's mechanical SQL restructure and the required review gates. It keeps the current wiring as the migration baseline. The future catalogue supplies ordered typed effects and their approved inputs. Godot owns calls to reusable operations, verification and receipt generation. The existing SQLite campaign state and brief remain authoritative projections. The three shared-translator steps use command-specific catalogue data in one request.

## Item artwork presentation

The [item icon contract](../mechanical-restructure/item-icons.md) defines persistent SQL references keyed by canonical item identity. The GUI retrieves the approved texture or atlas cell for inventory, equipment and applicable item displays. Presentation lookups stay independent of mechanics, translator and narrator. M03 introduces the Healing Potion pilot. M04 maps the source corpus and audits missing artwork.

## Maintaining the translator catalogue

The runtime reads `game/data/translator_catalogue.db` using the existing SQLite bridge. `PRAGMA user_version` identifies the schema. `command_profiles` is keyed by `(field, kind)` and its `payload` stores the translator-facing argument list and usage requirements. `response_profiles` holds role-specific response fields keyed by profile. Update the appropriate row for an interpretation issue and check `PRAGMA integrity_check` before shipping. Godot operation IDs, execution and authoritative argument validation remain in the registered handlers. The updater ships the catalogue and gameplay saves require no migration.

`mechanical_profiles` is keyed by category and canonical ID. Its typed data selects supported parameters for existing Godot handlers. It is separate from the translator-visible command profiles. Godot validates and resolves the operation, updates state and emits the receipt. A profile is neither arbitrary executable code nor a change to the published written rules. Current coverage is listed in PROJECT_BRAIN.md.
