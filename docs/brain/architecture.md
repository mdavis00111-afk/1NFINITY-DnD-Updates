# Architecture and guardrails

The final owner directive in ../../PROJECT_BRAIN.md is binding above all other repository instructions and existing implementation. Only the owner can explicitly change it. This is the required design, not a claim that the current code implements it.

## The complete gameplay pipeline

```text
Player (original English)
  -> Outbound AI (translate using Godot's actual command catalogue)
  -> Godot / SQLite (retrieve, validate, execute, record, construct packet)
  -> Active DM (plain-English narration)
       |-> Player (unchanged response)
       |-> Inbound AI (translate using Godot's actual command catalogue)
             -> Godot / SQLite (validate, execute, record, refresh GUI/map)
```

Godot coordinates the pipeline and owns all packet assembly and persistence. Both translators are teamsters for Godot: independent stages, not narrators or mechanical authorities. Each gets the registered applicable command names, schemas and constraints. Every gameplay input and DM output passes through the corresponding translator, including no-operation dialogue. No DM-generated operation envelopes, no bypass or substitution to save provider calls, no Godot English keyword/sentence parsing. Use typed validation, canonical IDs, applicable RAW, actor scope and durable transaction guards; no arbitrary SQL/code or invented commands/results.

## Godot and live packet projection

Godot 4.7.2 executes deterministic 2014 5e RAW plus 2018 Basic Rules, owns dice, hit/miss, damage/healing, HP/death, conditions, action economy, resources, gold, inventory, XP/level progression, UI and authoritative state. SQLite stores rules and records. Zero HP follows applicable RAW rather than automatic death. Godot retrieves relevant existing records and constructs the packet from linked live fields: editable role steering, campaign gist, local brief, relevant local history/relationships/quests, literal unmodified player input, written SQL rules and concise verified outcomes including relevant actor state. No AI-generated export or duplicate verification of stored facts. Keep unrelated full dumps and internal receipts out of narrative packets. Godot maintains bounded role histories and refreshes relevant location records on entry/return, significant changes and periodically; mechanical state is current every turn.

## Narrators and inbound processing

Adventure DM narrates dialogue, story, circumstances and world events in natural English; it does not emit commands, decide mechanical results or update records. Combat DM is a separate narrator with the same boundary. Display the original response unchanged. Inbound translates applicable events to typed commands, distinguishing offers, hypotheticals and previously committed actions. Godot records new operations once, updates projections and includes actual results in subsequent relevant packets. Do not rewrite narration or force a further DM call after every response. DMs must not assert unresolved mechanical results as fact. Preserve stable IDs, transaction/revision guards, durable operation IDs, retries, readback and replay without duplicate mutations. A no-op is valid. Report unsupported capabilities rather than faking success.

## Combat handover

Separate Adventure and Combat conversations and independently editable steering prompts. Godot builds the entry brief from existing location, circumstances, participants, stats, equipment and rules; hands the encounter to the Combat DM. The same translators and mechanical engine serve combat input/output, with real encounter authorization. Godot handles initiative, active actor, scheduling, HP and verified outcomes. At encounter conclusion Godot builds the factual results brief and returns it to the original Adventure DM; no fight replay. Combat-specific orchestration must not restrict Adventure. Restore and test Adventure first; retain existing combat systems until separately corrected. Text-only theatre-of-mind and existing GUI.

## World and map

Inbound translates DM-disclosed locations, NPCs, routes, movement and other world facts. Godot resolves stable existing records, persists geography and committed movement, and renders from SQLite. Keep fog/discovery, known routes, parent relationships, coordinate frames and private/public projection boundaries. Do not invent coordinates or allow player claims alone to establish world facts. Owner reports map failure; trace DM output -> inbound -> typed operations -> SQL -> coordinate/view projection -> GUI and reproduce before claiming a fix.

## Integration boundaries

Audit semantic_adapter.gd, semantic_controller.gd, semantic_policy.gd, tool_registry.gd, turn_context.gd, complete_controller.gd, work_journal.gd and existing persistence/projections. Reuse registered rule lookups and mechanics; connect applicable supported operations to both translators without artificial allowlists. Do not add parallel engine/database/packet, per-spell handlers or English phrase parsers. Preserve approved GUI, campaigns, saves, portraits, settings, updater, stable IDs and transaction recovery. No Python runtime. Verify with TESTING.md; historical fixtures do not certify this new contract. No publication without owner approval. Historical designs retained in Git, not operative.
