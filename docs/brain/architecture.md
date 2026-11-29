## BINDING OWNER DIRECTIVE — Godot / AI authority and context contract

This directive supersedes conflicting historical architecture instructions. Correct existing integration; do not rebuild the engine. SQL rules, world records, inventory, character systems, GUI and mechanical infrastructure already exist.

- Outbound AI translates unrestricted natural language into canonical SQL lookup identifiers and typed mechanical requests. Godot does not parse player sentences or interpret contextual gameplay. Godot retrieves actual existing SQL entries and verifies actor-scoped availability, including spell access and slots.
- Godot owns deterministic dice, HP, damage, healing, death, effects, initiative, action economy, XP, gold, inventory, resource consumption, transactions and persistence. Defined mechanical requests may resolve before DM dispatch. DM interprets written rules and contextual effects; inbound AI translates its requests into generic engine operations. Continue until resolved; never let narration override committed results. No individual spell-effect GDScript or new SQL schema without demonstrated need.
- DM packet is a self-populating template, like linked spreadsheet cells, not a regenerated briefing. Existing editable steering prompt, one or two sentence campaign gist, approximately three-line location brief, relevant local history/relationships/quest facts, and current NPC identity/HP/death/effects. Add literal player input, requested written SQL entries and concise verified mechanical impact. Keep inventory, slots, XP, gold, dice arithmetic and receipts internal unless specifically relevant to adjudication. Preserve internal validation and recovery.
- AI maintains narrative continuity and supplies contextual world updates; Godot persists them against existing location/NPC/quest records. Retrieve relevant records on entry or return, significant changes, and approximately every 10–20 turns via normal requests, not additional AI calls. Mechanical state is current every turn. Respect individual NPC knowledge; no scripted reputation reactions. Verify actual Gemini conversation retention; preserve bounded rolling memory if needed, avoid duplication if history already retained.
- Adventure DM and Combat DM are separate conversations with distinct independently editable steering prompts, sharing the same translation, SQL and mechanical infrastructure. Combat isolation protects adventure narrative memory, not a separate rules engine. At entry send concise location, combatants, circumstances and relevant capabilities; during combat send current actor, action, applicable rules, HP/death/effects and verified impact. On exit send concise factual aftermath and resume original Adventure DM conversation. Godot owns automatic NPC turns and initiative.
- Action 1 is existing packet projection correction only. Preserve feature branch work; subsequent blocks remove contextual restrictions, complete generic execution and verify combat lifecycle. Do not publish incomplete 0.0.39. Read live PROJECT_BRAIN, HANDOFF, architecture and current-work before development and at checkpoints. Native Windows gameplay testing is owner-performed.

Status: documentation directive only; runtime completion, actual conversational retention, refresh scheduling and independent prompt editability remain to be verified. Published baseline 0.0.38; corrective branch corrective-ai-039. No tests or release performed by this documentation update.

## Owner clarification — live minimal DM context template

Reuse existing packet assembly as a live field projection, not an AI-generated character export. Persistent fields: editable steering prompt, concise campaign gist and relevant quest continuity, approximately three-line current area brief with relevant return-visit memory, current relevant NPC identity/HP/death/effects. Turn fields: literal player input, requested existing SQL rule entries, concise verified rule-based impact. Narrative memory prevents drift and preserves area/quest continuity; it is not authoritative mechanics. Godot retains inventory, slots, XP, gold, dice arithmetic and resource consumption; only relevant availability failures or adjudication facts reach DM. No new SQL or parallel packet system. Documentation checkpoint only; runtime packet correction remains outstanding.

## Owner clarification — generic spell execution

Outbound AI identifies spell and targets; Godot looks up SQL rule and confirms caster access and slot availability. DM receives original input and written rule, interprets spell and contextual effects, and requests generic mechanical operations. Godot rolls, consumes resources, applies damage and persists HP, death and conditions; return concise resulting NPC state. Unambiguous defined attack mechanics may resolve before narration; contextual or undefined effects are adjudicated by DM, never per-spell GDScript. Rolls determine applicable outcomes, not narration. No individual spell-effect implementation. This supersedes any instruction requiring Godot to interpret spell effects independently. Documentation clarification only; generic runtime operations remain incomplete.

# Architecture and guardrails

## BINDING OWNER CLARIFICATION — execution and minimal DM packet (0.0.39)

This section supersedes every conflicting lookup-only outbound instruction and verbose DM packet instruction below. The engine infrastructure already exists; correct its AI integration, do not rebuild it.

- Outbound AI interprets unrestricted player language into specific canonical lookup and typed mechanical requests. Godot never parses player sentences or synonyms to select actions. Resolve established mechanical actions before DM dispatch using existing deterministic services; where contextual judgement is necessary, the DM can request further operations through inbound AI.
- Godot retrieves requested SQL rules and actor-scoped facts, verifies availability, executes requested dice and state changes, and owns HP, death, XP, gold, inventory, effects, initiative and persistence. AI interprets written rules; do not implement individual spell/item effects in GDScript. Preserve integrity checks, existing UI, transactions and recovery.
- Separate internal execution receipts from the DM-facing packet. The DM gets the original player input unchanged, relevant requested written rules, concise verified outcomes and relevant scene continuity. Every turn include current relevant NPC name/identity, HP or death status, and active effects (e.g. trapped, frozen, unconscious, panicked). Do not dump attack rolls, AC calculations, damage arithmetic, XP, gold, inventory, transaction IDs or other internal bookkeeping into routine narration context. Supply additional facts only when relevant or requested for adjudication. Never allow narration to override committed outcomes.
- Example: "I hit the goblin" -> execute attack internally -> DM gets original input and "Goblin — Dead" (or current HP/effects). "I cast Fireball" -> retrieve written Fireball rule, execute applicable rolls and damage internally -> DM gets original input, written rule and "Goblin — 3 HP" plus relevant active effects. Examples are not literal dispatch patterns.
- Remove redundant natural-language shortcuts, race/class check gates, artificial command whitelists and per-effect restrictions from AI dispatch once equivalent generic operations are connected. Retain deterministic initiative and XP progression, automatic NPC turns, actor identity, revision and replay protection. Continue internally until resolved; no unnecessary DM round trips or player intervention.
- Acceptance: inspect actual outbound and DM packets; verify paraphrases resolve identically, NPC state is refreshed every turn, ordinary resolved actions do not require DM mechanical adjudication, and internal bookkeeping remains internal. No new SQL schema without demonstrated need.

Documentation-only checkpoint based on 2d401e0fde0e2251c17cbe4353a2a0c69dd4a7b2; lead developer via GitHub connector. Runtime implementation and validation remain outstanding; published version remains 0.0.38. No release or runtime tests in this checkpoint.


## CORRECTIVE INTEGRATION SCOPE — owner clarification

The engine is already built. This is corrective refactoring of the AI interface, not a new engine build. The earlier checklist's description of generic state operations as outstanding infrastructure is withdrawn. Existing persistence, inventory/equipment, currency, HP/death, spells/slots, resources, initiative, NPCs, quests, world/time, revision guards and transaction machinery must be reused.

Actual remaining scope:
1. Audit existing tool registry and persistence functions; map each AI request to an existing lookup or mutation. Add thin typed adapters only where existing functions couple storage to contextual adjudication.
2. Correct outbound lookup scope and availability checks, including NPC identity; send original input plus written rules and relevant records.
3. Replace the restricted DM command catalogue and hardcoded spell/item/ability eligibility and literal sentence dispatch with generic lookup/dice/data commands. Remove obsolete effect-specific paths from AI dispatch only after equivalent generic operations are connected; preserve working UI and persistence callers. Do not simply remove guards while leaving unsupported handlers exposed.
4. Wire the existing controller/work journal to return actual operation receipts to the DM and continue until final narration, with distinct durable operation IDs and replay protection. Preserve initiative sequencing and stop at player turn.
5. Verify existing systems through the corrected integration, then package/publish using the existing updater. No new database, GUI, rules engine or parallel persistence system.

Source focus: game/gameplay/tool_registry.gd, semantic_adapter.gd, semantic_controller.gd, semantic_policy.gd, turn_context.gd, complete_controller.gd and work_journal.gd; persistence changes limited to extracting reusable existing mutations where necessary. No wholesale rollback or rebuilding. This supersedes conflicting earlier scope descriptions. Existing source implementations are not evidence of successful runtime tests. Current checkpoint is documentation only; runtime restrictions remain until the replacement path is implemented and verified.


## CORE STRUCTURE AND EXECUTION GATE — binding owner instruction

This is the core architecture of the entire game, not a feature proposal. All historical instructions that conflict with it are superseded.

Player input → outbound AI extracts lookup requests → Godot retrieves SQL records and written rules, verifies requested possession/availability → original input plus relevant results goes to DM → DM adjudicates → inbound AI extracts typed commands → Godot executes dice/data operations and returns results → repeat internally until final narration. No player intervention between operations.

Godot is a librarian, dice service, UI and authoritative record keeper. It does not interpret spells, items, player sentences, contextual rules or choose gameplay outcomes. Adding a spell or item to SQL must not require new GDScript effect code. AI determines what to roll and what changes to request; Godot validates identities, availability, numeric bounds, revisions and transaction integrity, executes and records. No arbitrary SQL or AI-invented dice. Godot maintains initiative sequencing and XP thresholds, presents written level-up choices and records selected changes. This applies to every gameplay system.

### Ordered completion checklist (0.0.39)
1. Architecture briefs — committed.
2. Outbound semantic lookup extraction — implemented, untested.
3. SQL rule and availability lookup — partial; NPC scope and eligibility gaps remain.
4. Original input and relevant facts to DM — implemented, untested.
5. Inbound typed command extraction — partial.
6. Generic roll_dice — committed, untested.
7. Generic state operations — outstanding: HP/temp HP, inventory/equipment, currency, spells/slots, resources, conditions/effects, XP/progression, NPC/world/quest records, location/time and turn resources. Reuse existing safe persistence, not per-spell or per-item adjudication.
8. Repeated command/result loop — outstanding: durable operation IDs, actual receipts, continuation until final prose, no duplicate mutations, bounded recovery. Do not finish a turn merely because a roll returned.
9. Remove legacy hardcoded contextual adjudication, literal player sentence dispatch and spell/item-specific effect restrictions once equivalent generic paths are wired.
10. Apply and verify the same pipeline across all gameplay systems, including NPC turns and level-up.
11. Validate syntax, dependencies, SQL schema/transactions, replay/recovery and release hashes. Report only tests actually executed. Owner performs native Windows gameplay and visual acceptance; not a prerequisite to Alpha publication.
12. Package and publish via existing automatic updater; verify manifest and release hashes before claiming publication.

### Development execution discipline
When owner authorizes completion, proceed through the entire remaining checklist without requesting approval between steps or returning a progress-only answer instead of doing available work. Do not repeat architecture explanations in place of implementation. Inspect actual source, implement, commit, verify and continue. A prompt change, documentation commit or isolated primitive is not completion. Stop only for a genuine blocker that cannot be resolved with available tools, and identify the exact failed operation and remaining work. Follow repository branch coordination and preserve saves, approved GUI and updater. Update PROJECT_BRAIN.md and current-work on every development commit. Keep statuses evidence-based; do not silently mark partial features complete.

Checkpoint base: c0715b4a683fbea3dabfdc899534b7995b1d88fa. Published 0.0.38; development 0.0.39. This documentation checkpoint does not implement or test the remaining steps.


## AUTHORITATIVE GLOBAL GAMEPLAY CONTRACT — OWNER DIRECTIVE
This supersedes all conflicting historical design notes and applies to EVERY gameplay system, not just combat. Do not reinterpret this boundary in later sessions.

1. Original player input goes to the game-side AI, which isolates the required Godot lookup requests. It does not adjudicate.
2. Godot retrieves written rules and authoritative data from SQL, verifies requested possession and availability, rejects confirmed invalid actions before DM dispatch, and attaches only necessary rules and facts to the original input. No inventory dumps or redundant verification by the DM.
3. The AI DM interprets the action, applies the supplied rules, makes contextual gameplay decisions and narrates. Every valid natural-language action goes through the DM; do not create a separate Godot adjudication path.
4. Inbound AI extracts relevant typed Godot commands from DM replies. Godot validates command shape, authority, current state and transaction integrity, performs requested dice rolls, retrieves data and records changes. Return actual results to AI for further adjudication or narration. Never invent or overwrite results. No raw AI SQL or arbitrary code execution.
5. Godot is a lookup, dice, UI and persistence layer, not a game decision-maker. Use reusable operations for inventory, currency, spells, slots, HP, damage, healing, conditions, resources, NPCs, world, quests, movement, time, XP and every other gameplay system. Do not build a separate hardcoded interpretation or effect engine for each spell or item. Existing deterministic arithmetic and integrity checks remain.
6. Godot stores initiative and controls turn sequencing, stopping for player input. AI chooses actions and contextual rulings. Godot tracks XP and applies written level thresholds, presents applicable level-up choices and records selected changes; it does not choose character options or invent XP awards.
7. Preserve existing UI, saves, campaign continuity and updater. Original 2014 5e RAW remains the rules basis. No Python runtime.
8. This is the target architecture, NOT a claim of completed implementation. Existing typed handlers remain until safely replaced. Generic mechanical operations, inbound extraction coverage, remaining literal shortcuts, NPC ownership, eligibility edge cases and turn completion require implementation and verification. Do not claim publication or tests without evidence.

Current verified development base: 64940b00fc2881222d372b731189a0cb4b3c3a6a; published 0.0.38, development 0.0.39. This checkpoint changes documentation only; no runtime or SQL tests executed.


## Binding owner architecture — supersedes all earlier conflicting designs
- Game-side inbound Rules-Check AI reads the original player input and isolates the SQL lookups and eligibility queries Godot must perform. It does not decide the outcome.
- Godot retrieves written 2014 rules and authoritative records, validates requested access, and attaches only relevant results to the original input. Invalid requests are returned to the player before DM dispatch when established.
- DM interprets the original input using the supplied rules and context, makes all gameplay rulings and narrates. Do not send inventory dumps or ask the DM to reverify engine facts.
- Inbound AI translates DM replies into registered typed Godot commands. A structured DM operation envelope may implement this role without an extra provider call; never dispatch raw prose or invent synonym lists. If the DM requires a roll, Godot rolls and returns the verified result; DM uses it to decide and narrate. Repeat as needed without duplicating effects.
- Godot is the SQL librarian, dice service and authoritative record keeper: read, add, remove and update inventory, spells, HP, resources, conditions, world records and XP. It does not select game actions, adjudicate context, choose targets or invent outcomes. Validate identity, availability, bounds, revision and transaction integrity; no arbitrary AI SQL.
- XP awards are AI-directed and recorded by Godot. At a rules-defined level threshold Godot retrieves the applicable progression rules, presents required selections, and records selected changes. No invented choices or automatic narrative decisions.
- Combat uses the same pipeline. Godot maintains opening initiative and tells the DM the active actor; AI chooses NPC actions and adjudicates player actions. Stop for player input. Narration never overrides verified state.
- Prefer reusable typed dice and record operations over per-spell hardcoding. Preserve existing working handlers until equivalent shared operations are validated. Existing limited handlers are not proof of general spell support.
- Current implementation is partial: generic effect execution, multi-step roll/result continuation, NPC ownership, full eligibility and progression integration require verification or implementation. Do not claim completion from prompt changes.

Godot 4.7.2 owns deterministic mechanics, dice, UI and authoritative state. SQLite stores rules and persistent state. Original 2014 D&D 5e RAW supplemented by 2018 Basic Rules. Gemini Rules-Check interprets actions; Gemini Narration narrates verified outcomes only. No Python runtime dependency. Preserve approved GUI, saves, campaigns, settings and portraits. Publish via existing updater; validate syntax, dependencies, SQL and release hashes. Owner performs live Windows acceptance; never claim unexecuted tests passed.
