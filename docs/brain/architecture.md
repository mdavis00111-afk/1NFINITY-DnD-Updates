# Architecture and guardrails

The final owner directive in ../../PROJECT_BRAIN.md is binding above all other repository instructions and existing implementation. Only the owner can explicitly change it. This is the required design, not a claim that the current code implements it.

## The complete gameplay pipeline

```text
Player (original English)
  -> Shared translator (source: player; English -> typed commands)
  -> Godot / SQLite (retrieve, validate, execute, record)
       |-> Self-contained action: return actual success/failure to player;
       |   refresh GUI; stop. No DM or second translation needed.
       |-> Narrative/contextual action: Godot builds packet from existing
           records, applicable rules, actual results and verbatim input
           -> Active DM (plain-English narration)
                |-> Player (original response unchanged)
                |-> Same shared translator (source: DM)
                      -> Godot (execute, persist, refresh GUI/map)
```

One shared translator, one standing prompt, one real Godot command catalogue, two source-tagged uses. It is a teamster for Godot, not a narrator or mechanical authority. Source/context and previously committed operations distinguish player intentions from DM-established events. Give it the applicable registered command names, schemas and constraints; do not ask it to perform inventory checks or reproduce database records. Every natural-language gameplay input reaches the outbound use; every actual DM response reaches the inbound use, including no-operation dialogue. A self-contained Godot action needs no DM or inbound use. No DM-generated operation envelopes, no Godot English keyword/sentence parsing. Use typed validation, canonical IDs, applicable RAW, actor scope and durable transaction guards; no arbitrary SQL/code or invented commands/results.

## Shared translator — owner-approved prompt intent

```text
You are Godot's natural-language translator.
Read the supplied text and identify anything requiring a command in the supplied Godot command catalogue.
Distinguish player intentions from DM-established events. Do not invent facts or duplicate completed operations.
Return the applicable recognized commands and their required parameters, or an empty list if none are required.
Do not narrate, calculate outcomes, check possession or availability, retrieve records yourself, or construct DM packets. Godot handles those responsibilities.
```

This is the intended simple standing instruction, not a mandated literal implementation or schema. Codex must inspect the existing translator and determine the smallest working correction. Reuse existing Gemini connection, catalogue, packet construction and mechanical execution wherever possible. No artificial command restrictions; preserve genuine authorization and rule constraints. Determine the real causes before choosing whether a prompt change, catalogue/dispatch correction or other scoped change is required.

### Routing examples (behavior, not hardcoded phrases)

- Drink a healing potion: translate item use; Godot checks ownership, applies item RAW healing and consumes it, or returns not-owned error. Direct response and GUI update; no DM or inbound call required.
- Claim 500 gold without an established source: translate the attempted collection if applicable; Godot validates the actual source and rejects unsupported acquisition. No invented gold.
- Cast a spell in a contextual scene: Godot retrieves the written spell and checks access/slots; builds the DM packet if needed. Godot, not the translator, resolves mechanical outcomes.
- Ask an NPC a question: empty mechanical command list is valid; Godot sends original text and relevant context to DM.
- DM confirms a reward or reveals a location: same translator requests the applicable operations; Godot persists them once and updates GUI/map. Offers or previously committed actions are not new awards.

## Godot and live packet projection

Godot 4.7.2 executes deterministic 2014 5e RAW plus 2018 Basic Rules, owns dice, hit/miss, damage/healing, HP/death, conditions, action economy, resources, gold, inventory, XP/level progression, UI and authoritative state. SQLite stores rules and records. Zero HP follows applicable RAW rather than automatic death. Godot retrieves relevant existing records and constructs the packet from linked live fields: editable role steering, campaign gist, local brief, relevant local history/relationships/quests, literal unmodified player input, written SQL rules and concise verified outcomes including relevant actor state. No AI-generated export or duplicate verification of stored facts. Keep unrelated full dumps and internal receipts out of narrative packets. Godot maintains bounded role histories and refreshes relevant location records on entry/return, significant changes and periodically; mechanical state is current every turn.

## Narrators and inbound processing

Adventure DM narrates dialogue, story, circumstances and world events in natural English; it does not emit commands, decide mechanical results or update records. Combat DM is a separate narrator with the same boundary. Display the original response unchanged. Inbound translates applicable events to typed commands, distinguishing offers, hypotheticals and previously committed actions. Godot records new operations once, updates projections and includes actual results in subsequent relevant packets. Do not rewrite narration or force a further DM call after every response. DMs must not assert unresolved mechanical results as fact. Preserve stable IDs, transaction/revision guards, durable operation IDs, retries, readback and replay without duplicate mutations. A no-op is valid. Report unsupported capabilities rather than faking success.

## Combat handover

Separate Adventure and Combat conversations and independently editable steering prompts. Godot builds the entry brief from existing location, circumstances, participants, stats, equipment and rules; hands the encounter to the Combat DM. The same shared translator and mechanical engine serve combat input/output, with real encounter authorization. Godot handles initiative, active actor, scheduling, HP and verified outcomes. At encounter conclusion Godot builds the factual results brief and returns it to the original Adventure DM; no fight replay. Combat-specific orchestration must not restrict Adventure. Restore and test Adventure first; retain existing combat systems until separately corrected. Text-only theatre-of-mind and existing GUI.

## World and map

Inbound translates DM-disclosed locations, NPCs, routes, movement and other world facts. Godot resolves stable existing records, persists geography and committed movement, and renders from SQLite. Keep fog/discovery, known routes, parent relationships, coordinate frames and private/public projection boundaries. Do not invent coordinates or allow player claims alone to establish world facts. Owner reports map failure; trace DM output -> inbound -> typed operations -> SQL -> coordinate/view projection -> GUI and reproduce before claiming a fix.

## Integration boundaries

Audit semantic_adapter.gd, semantic_controller.gd, semantic_policy.gd, tool_registry.gd, turn_context.gd, complete_controller.gd, work_journal.gd and existing persistence/projections. Reuse registered rule lookups and mechanics; connect applicable supported operations to both uses of the shared translator without artificial allowlists. Do not add parallel engine/database/packet, per-spell handlers or English phrase parsers. Preserve approved GUI, campaigns, saves, portraits, settings, updater, stable IDs and transaction recovery. No Python runtime. Verify with TESTING.md; historical fixtures do not certify this new contract. No publication without owner approval. Historical designs retained in Git, not operative.
