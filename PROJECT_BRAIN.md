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

## Runtime checkpoint C — typed inscription and reward requests

Removed literal inscription and quest reward phrase gates from the AI pathway; typed outbound requests now retain owned item and public quest validation. Direct catalogue available outside combat. Existing handlers retained. No runtime tests or publication. Generic spell/effect execution and continuation remain outstanding.

## Runtime checkpoint B — packet projection and source review

Corrected indentation in outbound catalogue injection; ordinary settled narration now uses compact NPC state and original input rather than full receipt, character, loot and combat dumps. This is partial: concise action outcomes beyond NPC state, historical bookkeeping in memory, retired NPC state, generic spell effects, actor scope and continuation remain unverified or incomplete. No runtime tests. Feature branch corrective-ai-039.

## Runtime checkpoint A — partial outbound direct execution

Implemented typed outbound ordinary attack/end-turn dispatch, removed literal invitation and end-turn shortcuts, and added compact NPC HP/conditions projection and settled combat prompt. Existing attack transaction reused. Remaining: generic spell/effect operations, NPC actor scope, inscription and quest shortcuts, continuation, full packet minimization, death archive and validation. Source anchor checks only; no native tests or publication. Branch corrective-ai-039; base 550d8e4cbb66b48133c0693d156063ea1129da12.

# 1NFINITY D&D — active project brain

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


## Session entry
Read this file first, then HANDOFF.md (latest entries), docs/brain/architecture.md and docs/brain/current-work.md. Historical brain preserved byte-for-byte at docs/brain/history-through-cbd76fa.md; consult targeted history only. Do not append large transcripts to this index. Update current-work and this index on every development commit.

## Current checkpoint
Unpublished combat baseline cbd76fa; published alpha 0.0.37. Next owner test target 0.0.38. Outcome UI integration pending. See current-work for scope. Historical archive was moved by Git blob reference because the connector returned empty content for the oversized file; its contents were not independently reread.

## Outcome integration checkpoint
Initial native outcome dialog and victory corpse visibility wiring added on development/outcome-ui. Not release-ready; approved art/layout, persistent acknowledgement, death/escape actions and native validation remain pending.

## Verified binary artwork workflow
GitHub fetch_file with encoding=base64, strip whitespace, then create_blob with encoding=base64 preserves binary bytes: panel_gold.png round-trip returned identical Git blob SHA 51d4506815ebdecf78c20e0f1b8d8cb230d10551. Attach verified blob SHA to a tree entry (100644), commit and update branch with expected head. For new local artwork, obtain actual Base64 bytes through an available file bridge and compare Git blob SHA against original bytes before attaching. Local-to-connector transfer remains unverified; do not confuse existing-blob round-trip with successful new artwork upload. No release or runtime test performed.

## New artwork chunk transfer checkpoint
A 96-byte JPEG sample was reconstructed from two Base64 chunks and create_blob returned Git SHA 2124aedd03b4cea0ff06f3810077c1a8d9e7db84, matching the reported sample hash. Chunk concatenation is supported; full local-file bridging and full-image hash verification remain unresolved. Do not mark full artwork uploaded until verified tree entries exist. Direct Git DNS failure predates this work.

## Victory selection checkpoint
Added a native corpse-only victory loot entry point using existing per-container quantity and coin selection and authoritative pickup requests. This is interim: no multi-container atomic collection, approved artwork, persistent acknowledgement or native runtime validation. Ordinary loot UI unchanged.

## Victory settlement checkpoint
Victory per-container pickup now tracks request identity independently of UI acceptance, waits for idle and terminal authoritative request status, then reopens the remaining corpse selector. Rejected/cancelled requests are not reported as successful. Ordinary loot path unchanged. Multi-container selection, durable outcome acknowledgement, approved layout and runtime tests remain pending. Source review only.

## Victory projection correction
Source audit found the interim selector filtered for `corpse`, but NPC retirement and loot store actually persist `encounter_outcome`. Corrected selector to match authoritative source_kind. Persistent acknowledgement still pending; no native test or publication.

## Durable outcome acknowledgement
New completed victory/escape records carry outcome_pending in existing SQLite JSON. Controller recovers pending outcomes after reopen; explicit Continue acknowledges through guarded local transaction, not AI. Legacy records unchanged. Source-only checkpoint; runtime, failure recovery UI and full selection remain unverified. Existing _commit references action_seconds without a declared parameter in this baseline; must resolve before release.

## Combined victory selection checkpoint
Corrected prior documentation: action_seconds is declared at class scope with default zero; no code change required for that claim. Victory selector now gathers quantities across disclosed encounter loot containers and submits sequential existing guarded pickups, stopping on failure. This is not atomic across containers and returns to refreshed selector after completion for explicit acknowledgement; approved one-click continuation and artwork remain pending. Native tests not run.

## Escape return checkpoint
Escape outcome now offers Return to a known location, acknowledges through the existing guarded transaction and opens the existing world map route selector. Travel still requires disclosed destination, current revision, established route and explicit pace; no teleport, loot, healing or resource reset. This is an interim map-based return, not the approved dedicated destination layout. Acknowledgement precedes travel selection, so cancelling map leaves escape acknowledged. Runtime untested.

## Death recovery safety checkpoint
Death overlay now accepts recovery context before mounting and disables Return to village unless a trusted recovery destination is available. Current controller explicitly supplies unavailable context; no resurrection or relocation implemented. Existing final chapter signal unchanged. Need authoritative settlement selection and recovery transaction, including explicit house-rule HP/resource policy. Native validation pending.

## Death narration fail-safe checkpoint
Mandatory narrator authority now explicitly forbids unconfirmed actor death. Combined narration and recap are checked before candidate persistence; direct player death phrases without confirmed death and death wording when no current encounter death is confirmed trigger existing bounded correction/re-prompt, not a reroll. This conservative lexical gate may reject harmless historical wording and does not yet resolve individual NPC references when another actor is confirmed dead. Native tests pending; no release.

## Death fail-safe tightening
Read local actor HP and current encounter death state, plus durable retired NPC records when present. Positive HP never authorizes death. Ambiguous NPC death wording now fails closed even if another NPC died; explicit confirmed player death can pass. This is deliberately conservative, not full semantic actor-ID attribution: NPC death prose is regenerated without death assertions. Existing bounded correction path retained. Native tests pending.

## Owner-approved outcome contract
Respawn is at the last actually visited village, town or city (not nearest). Restore HP to maximum, clear death state and relocate; preserve all other stats, items, currency, spell slots, XP, quests and world history. After commit instruct existing Gemini narration to describe waking bandaged in the inn at the confirmed settlement. Final Chapter uses existing live book and quest history; prompt to conclude story and unresolved narrative threads, archive for reading. No separate story engine. Victory selected loot commits through existing pickup service, refreshes character card and automatically acknowledges outcome after last confirmed transfer; failure reopens selector. Victory continuation code added; respawn and final chapter transaction still pending. Native tests not run.

## Respawn implementation checkpoint
Added last-visited settlement lookup using world_discovery.last_visit_event_id, guarded local recovery transaction, death overlay recovery binding and post-commit existing chat narration request. Preserves inventory and other resources; closes encounter. Source only, metadata type and request schema must be verified in integration audit. Final chapter pending.

## Final chapter checkpoint
Existing novel writer drains pending passages then requests a final chapter from the manuscript, persists it in a singleton campaign_final_chapter table, and emits saved prose to campaign manager scrollable reader with Exit to Main Menu. Remaining: integrate final record into library/export, prevent resume, persist pending final request, retry UI, validate quest context and runtime. No release.

## Completed campaign resume prevention
Saved final chapter singleton is the durable completion marker. Library disables Resume; resume and workspace entry recheck marker; production semantic bind refuses completed or unreadable status. Legacy campaigns without final table remain playable. Existing book reading remains available; final chapter library/export integration and durable pending-final handling remain outstanding. Native tests not run.

## Final chapter library and durable retry
Chapter listing and Markdown export append saved final chapter using synthetic reader key final; ordinary manuscript query remains separate for generation. Completion synopsis is shown in library. Singleton durable final request survives restart and blocks gameplay resume while pending; novel reader Retry Writing resumes outstanding work, and death-screen request opens status/retry dialog. Completed writer stops generating. Existing final chapter remains idempotent. Source changes only; native validation and failure-dialog lifecycle audit pending.

## Native outcome GUI integration checkpoint
Victory now opens the collection screen directly rather than requiring an intermediate review dialog; native two-column layout includes quantity selection, item name/availability preview and selected unit count. Escape dialog enlarged; death recovery caption reflects last settlement. This is interim native layout, not approved art reproduction. Original JPEG transfer remains unresolved; icons, item value and full escape layout outstanding. Native testing not run. Closing victory dialog currently acknowledges leaving loot; audit before release.

## Loot GUI presentation
Victory item rows use existing icon resolver, item description preview, and selected known catalogue value including denomination conversion and ammunition lots; unknown prices marked partial. Resolver accepts optional exact definition-ID PNGs under themes/loot/by_id and retains existing glyphs if absent. No new art bytes uploaded or mapped; approved full-screen layouts remain incomplete. Native tests pending.

## Respawn source audit
Verified TURN.snapshot supplies raw JSON metadata and actor_payload, request schema 2 accepts the local recovery kind, and _commit guards exact actor/metadata/revision/inventory. Recovery now rejects malformed conditions and explicitly clears the controlled actor death-state entry in the completed encounter. Native runtime and narration-only routing remain unverified. Artwork preparation is separate; no publication.

## Victory settlement audit
Closing the victory window no longer acknowledges Leave All; it reopens the pending selector. Explicit acknowledgement failure reopens it as well. Immediate rejection during a subsequent corpse transfer now restores the selector instead of stranding the batch. Existing committed transfers remain authoritative; batch is not atomic. Recovery wake-up currently routes through ordinary chat interpretation; narration-only routing still requires correction. Native tests not run; no artwork or release changes.

## Recovery narration routing
After committed recovery, journal a narration-stage job bound to the exact existing recovery request, rather than submit ordinary chat for interpretation. Production standalone settlement narration recognizes death_recovery and verifies its committed result before dispatch. Existing retry settlement lookup prevents re-execution. Remaining risks: crash between recovery commit and narration journal save; combined narration discovery/story side effects and downstream packet compatibility require audit. Native runtime untested; no publication.

## Recovery narration side-effect guard
Reject recovery narration proposals containing geography facts, story changes or discoveries before candidate persistence; use existing bounded correction. Recovery remains a verified standalone settlement. Crash gap between recovery commit and narration journal remains outstanding; native runtime and packet compatibility unverified. Checked development tree at 14af5d8: no expected outcome or loot artwork paths present. No publication.

## Owner artwork arrival
Four owner-uploaded root assets relocated by existing Git blob SHA, preserving uploaded bytes: escape_scene.png, victory_scene.png and death_scene.jpeg under game/themes/combat_outcomes; combat_interface_reference.png under docs/art. Source references visually identified by matching filenames to supplied project JPEGs; uploaded bytes not independently decoded. Loot atlas not yet present. No GUI layout or mechanics changed in this commit; no publication.

## Binary upload fallback (owner-approved)
If direct binary upload fails (including DNS or connector byte-transfer limits), stop repeated transfer attempts. Provide the owner a verified downloadable file link and the GitHub upload link https://github.com/mdavis00111-afk/1NFINITY-DnD-Updates/upload/development/outcome-ui (or the current approved development branch). Owner uploads and commits via signed-in GitHub. Verify the new branch tree, then relocate the existing blob by SHA to the correct resource path, preserving bytes. Continue development; never claim upload before verification. Native live testing is performed by the owner.

## Outcome artwork binding
Death overlay now loads installed death JPEG. Victory and escape dialogs use installed artwork as dimmed panel textures behind authoritative native controls; this is an interim presentation, not exact approved layout. Loot atlas relocated unchanged to game/themes/loot/loot_atlas.jpeg; individual icon mapping remains outstanding. No mechanical changes. Native rendering untested; owner live testing. No publication.

## Loot atlas representative mapping
Workspace now uses AtlasTexture regions measured from the 1536x1024 supplied atlas, preserving existing item-specific and equipment glyphs. Explicit identifier-based representative categories for weapons, potions, scrolls, clothing, jewellery and supplies; unknown items retain text fallback. No rarity inference or mechanical changes. Not exhaustive per-item artwork mapping; native crop rendering untested.

## Recovery crash window safeguard
Journal exact death_recovery request in existing execute stage before committing relocation. Execute path handles only this local recovery operation, then resumes verified narration; existing settlement replay routes committed chat recovery to standalone narration without repeating mechanics. A crash before or after settlement retains request identity. Source audit only; native restart/retry acceptance remains owner testing. No publication.

## Escape acknowledgement audit
Closing escape dialog or failed Continue acknowledgement now disposes the old dialog and reopens the still-pending authoritative outcome. Successful acknowledgement disposes the dialog. Return-to-known-location still uses existing map travel, not teleportation. No healing or loot changes. Final chapter source reviewed: durable request marker, singleton chapter and archive guards exist; progress dialog retry lifecycle still requires correction. No publication or native testing.

## Final chapter retry audit
Progress dialog remains open on Retry Writing, disables retry during active provider generation, updates status and disposes on cancel or completed chapter. Durable final request and archived reader remain unchanged. Native dialog behavior not executed. No publication.

## Alpha 0.0.38 release request
Candidate ba194d3: 410 game paths, eight approved additions, no removals; checked case-insensitive path uniqueness and preload references in eight modified core scripts, no duplicate function declarations there. Full GDScript parse and SQL runtime tests not executed. Existing package workflow verifies all blob hashes before channel publication. Owner live acceptance pending.


### Candidate development record
# 1NFINITY D&D — active project brain

## Session entry
Read this file first, then HANDOFF.md (latest entries), docs/brain/architecture.md and docs/brain/current-work.md. Historical brain preserved byte-for-byte at docs/brain/history-through-cbd76fa.md; consult targeted history only. Do not append large transcripts to this index. Update current-work and this index on every development commit.

## Current checkpoint
Unpublished combat baseline cbd76fa; published alpha 0.0.37. Next owner test target 0.0.38. Outcome UI integration pending. See current-work for scope. Historical archive was moved by Git blob reference because the connector returned empty content for the oversized file; its contents were not independently reread.

## Outcome integration checkpoint
Initial native outcome dialog and victory corpse visibility wiring added on development/outcome-ui. Not release-ready; approved art/layout, persistent acknowledgement, death/escape actions and native validation remain pending.

## Verified binary artwork workflow
GitHub fetch_file with encoding=base64, strip whitespace, then create_blob with encoding=base64 preserves binary bytes: panel_gold.png round-trip returned identical Git blob SHA 51d4506815ebdecf78c20e0f1b8d8cb230d10551. Attach verified blob SHA to a tree entry (100644), commit and update branch with expected head. For new local artwork, obtain actual Base64 bytes through an available file bridge and compare Git blob SHA against original bytes before attaching. Local-to-connector transfer remains unverified; do not confuse existing-blob round-trip with successful new artwork upload. No release or runtime test performed.

## New artwork chunk transfer checkpoint
A 96-byte JPEG sample was reconstructed from two Base64 chunks and create_blob returned Git SHA 2124aedd03b4cea0ff06f3810077c1a8d9e7db84, matching the reported sample hash. Chunk concatenation is supported; full local-file bridging and full-image hash verification remain unresolved. Do not mark full artwork uploaded until verified tree entries exist. Direct Git DNS failure predates this work.

## Victory selection checkpoint
Added a native corpse-only victory loot entry point using existing per-container quantity and coin selection and authoritative pickup requests. This is interim: no multi-container atomic collection, approved artwork, persistent acknowledgement or native runtime validation. Ordinary loot UI unchanged.

## Victory settlement checkpoint
Victory per-container pickup now tracks request identity independently of UI acceptance, waits for idle and terminal authoritative request status, then reopens the remaining corpse selector. Rejected/cancelled requests are not reported as successful. Ordinary loot path unchanged. Multi-container selection, durable outcome acknowledgement, approved layout and runtime tests remain pending. Source review only.

## Victory projection correction
Source audit found the interim selector filtered for `corpse`, but NPC retirement and loot store actually persist `encounter_outcome`. Corrected selector to match authoritative source_kind. Persistent acknowledgement still pending; no native test or publication.

## Durable outcome acknowledgement
New completed victory/escape records carry outcome_pending in existing SQLite JSON. Controller recovers pending outcomes after reopen; explicit Continue acknowledges through guarded local transaction, not AI. Legacy records unchanged. Source-only checkpoint; runtime, failure recovery UI and full selection remain unverified. Existing _commit references action_seconds without a declared parameter in this baseline; must resolve before release.

## Combined victory selection checkpoint
Corrected prior documentation: action_seconds is declared at class scope with default zero; no code change required for that claim. Victory selector now gathers quantities across disclosed encounter loot containers and submits sequential existing guarded pickups, stopping on failure. This is not atomic across containers and returns to refreshed selector after completion for explicit acknowledgement; approved one-click continuation and artwork remain pending. Native tests not run.

## Escape return checkpoint
Escape outcome now offers Return to a known location, acknowledges through the existing guarded transaction and opens the existing world map route selector. Travel still requires disclosed destination, current revision, established route and explicit pace; no teleport, loot, healing or resource reset. This is an interim map-based return, not the approved dedicated destination layout. Acknowledgement precedes travel selection, so cancelling map leaves escape acknowledged. Runtime untested.

## Death recovery safety checkpoint
Death overlay now accepts recovery context before mounting and disables Return to village unless a trusted recovery destination is available. Current controller explicitly supplies unavailable context; no resurrection or relocation implemented. Existing final chapter signal unchanged. Need authoritative settlement selection and recovery transaction, including explicit house-rule HP/resource policy. Native validation pending.

## Death narration fail-safe checkpoint
Mandatory narrator authority now explicitly forbids unconfirmed actor death. Combined narration and recap are checked before candidate persistence; direct player death phrases without confirmed death and death wording when no current encounter death is confirmed trigger existing bounded correction/re-prompt, not a reroll. This conservative lexical gate may reject harmless historical wording and does not yet resolve individual NPC references when another actor is confirmed dead. Native tests pending; no release.

## Death fail-safe tightening
Read local actor HP and current encounter death state, plus durable retired NPC records when present. Positive HP never authorizes death. Ambiguous NPC death wording now fails closed even if another NPC died; explicit confirmed player death can pass. This is deliberately conservative, not full semantic actor-ID attribution: NPC death prose is regenerated without death assertions. Existing bounded correction path retained. Native tests pending.

## Owner-approved outcome contract
Respawn is at the last actually visited village, town or city (not nearest). Restore HP to maximum, clear death state and relocate; preserve all other stats, items, currency, spell slots, XP, quests and world history. After commit instruct existing Gemini narration to describe waking bandaged in the inn at the confirmed settlement. Final Chapter uses existing live book and quest history; prompt to conclude story and unresolved narrative threads, archive for reading. No separate story engine. Victory selected loot commits through existing pickup service, refreshes character card and automatically acknowledges outcome after last confirmed transfer; failure reopens selector. Victory continuation code added; respawn and final chapter transaction still pending. Native tests not run.

## Respawn implementation checkpoint
Added last-visited settlement lookup using world_discovery.last_visit_event_id, guarded local recovery transaction, death overlay recovery binding and post-commit existing chat narration request. Preserves inventory and other resources; closes encounter. Source only, metadata type and request schema must be verified in integration audit. Final chapter pending.

## Final chapter checkpoint
Existing novel writer drains pending passages then requests a final chapter from the manuscript, persists it in a singleton campaign_final_chapter table, and emits saved prose to campaign manager scrollable reader with Exit to Main Menu. Remaining: integrate final record into library/export, prevent resume, persist pending final request, retry UI, validate quest context and runtime. No release.

## Completed campaign resume prevention
Saved final chapter singleton is the durable completion marker. Library disables Resume; resume and workspace entry recheck marker; production semantic bind refuses completed or unreadable status. Legacy campaigns without final table remain playable. Existing book reading remains available; final chapter library/export integration and durable pending-final handling remain outstanding. Native tests not run.

## Final chapter library and durable retry
Chapter listing and Markdown export append saved final chapter using synthetic reader key final; ordinary manuscript query remains separate for generation. Completion synopsis is shown in library. Singleton durable final request survives restart and blocks gameplay resume while pending; novel reader Retry Writing resumes outstanding work, and death-screen request opens status/retry dialog. Completed writer stops generating. Existing final chapter remains idempotent. Source changes only; native validation and failure-dialog lifecycle audit pending.

## Native outcome GUI integration checkpoint
Victory now opens the collection screen directly rather than requiring an intermediate review dialog; native two-column layout includes quantity selection, item name/availability preview and selected unit count. Escape dialog enlarged; death recovery caption reflects last settlement. This is interim native layout, not approved art reproduction. Original JPEG transfer remains unresolved; icons, item value and full escape layout outstanding. Native testing not run. Closing victory dialog currently acknowledges leaving loot; audit before release.

## Loot GUI presentation
Victory item rows use existing icon resolver, item description preview, and selected known catalogue value including denomination conversion and ammunition lots; unknown prices marked partial. Resolver accepts optional exact definition-ID PNGs under themes/loot/by_id and retains existing glyphs if absent. No new art bytes uploaded or mapped; approved full-screen layouts remain incomplete. Native tests pending.

## Respawn source audit
Verified TURN.snapshot supplies raw JSON metadata and actor_payload, request schema 2 accepts the local recovery kind, and _commit guards exact actor/metadata/revision/inventory. Recovery now rejects malformed conditions and explicitly clears the controlled actor death-state entry in the completed encounter. Native runtime and narration-only routing remain unverified. Artwork preparation is separate; no publication.

## Victory settlement audit
Closing the victory window no longer acknowledges Leave All; it reopens the pending selector. Explicit acknowledgement failure reopens it as well. Immediate rejection during a subsequent corpse transfer now restores the selector instead of stranding the batch. Existing committed transfers remain authoritative; batch is not atomic. Recovery wake-up currently routes through ordinary chat interpretation; narration-only routing still requires correction. Native tests not run; no artwork or release changes.

## Recovery narration routing
After committed recovery, journal a narration-stage job bound to the exact existing recovery request, rather than submit ordinary chat for interpretation. Production standalone settlement narration recognizes death_recovery and verifies its committed result before dispatch. Existing retry settlement lookup prevents re-execution. Remaining risks: crash between recovery commit and narration journal save; combined narration discovery/story side effects and downstream packet compatibility require audit. Native runtime untested; no publication.

## Recovery narration side-effect guard
Reject recovery narration proposals containing geography facts, story changes or discoveries before candidate persistence; use existing bounded correction. Recovery remains a verified standalone settlement. Crash gap between recovery commit and narration journal remains outstanding; native runtime and packet compatibility unverified. Checked development tree at 14af5d8: no expected outcome or loot artwork paths present. No publication.

## Owner artwork arrival
Four owner-uploaded root assets relocated by existing Git blob SHA, preserving uploaded bytes: escape_scene.png, victory_scene.png and death_scene.jpeg under game/themes/combat_outcomes; combat_interface_reference.png under docs/art. Source references visually identified by matching filenames to supplied project JPEGs; uploaded bytes not independently decoded. Loot atlas not yet present. No GUI layout or mechanics changed in this commit; no publication.

## Binary upload fallback (owner-approved)
If direct binary upload fails (including DNS or connector byte-transfer limits), stop repeated transfer attempts. Provide the owner a verified downloadable file link and the GitHub upload link https://github.com/mdavis00111-afk/1NFINITY-DnD-Updates/upload/development/outcome-ui (or the current approved development branch). Owner uploads and commits via signed-in GitHub. Verify the new branch tree, then relocate the existing blob by SHA to the correct resource path, preserving bytes. Continue development; never claim upload before verification. Native live testing is performed by the owner.

## Outcome artwork binding
Death overlay now loads installed death JPEG. Victory and escape dialogs use installed artwork as dimmed panel textures behind authoritative native controls; this is an interim presentation, not exact approved layout. Loot atlas relocated unchanged to game/themes/loot/loot_atlas.jpeg; individual icon mapping remains outstanding. No mechanical changes. Native rendering untested; owner live testing. No publication.

## Loot atlas representative mapping
Workspace now uses AtlasTexture regions measured from the 1536x1024 supplied atlas, preserving existing item-specific and equipment glyphs. Explicit identifier-based representative categories for weapons, potions, scrolls, clothing, jewellery and supplies; unknown items retain text fallback. No rarity inference or mechanical changes. Not exhaustive per-item artwork mapping; native crop rendering untested.

## Recovery crash window safeguard
Journal exact death_recovery request in existing execute stage before committing relocation. Execute path handles only this local recovery operation, then resumes verified narration; existing settlement replay routes committed chat recovery to standalone narration without repeating mechanics. A crash before or after settlement retains request identity. Source audit only; native restart/retry acceptance remains owner testing. No publication.

## Escape acknowledgement audit
Closing escape dialog or failed Continue acknowledgement now disposes the old dialog and reopens the still-pending authoritative outcome. Successful acknowledgement disposes the dialog. Return-to-known-location still uses existing map travel, not teleportation. No healing or loot changes. Final chapter source reviewed: durable request marker, singleton chapter and archive guards exist; progress dialog retry lifecycle still requires correction. No publication or native testing.

## Final chapter retry audit
Progress dialog remains open on Retry Writing, disables retry during active provider generation, updates status and disposes on cancel or completed chapter. Durable final request and archived reader remain unchanged. Native dialog behavior not executed. No publication.


### Alpha 0.0.38 packaging
See TESTING.md for candidate validation. Windows installation and live acceptance remain owner tests.

Packaged 0.0.38 source 4b9a019f716154a316e3278f9c4c1ead51fee4e5; 410 verified Git blobs. Live acceptance outstanding.

## Alpha 0.0.39 development — first combat action slice
Local transactional Dash and Disengage actions, per-turn flags, Dash movement allowance, and zero-HP miss preservation. Existing encounter payloads remain readable. No provider exposure or movement geometry/opportunity attack execution yet; Disengage flag is recorded for future movement handler. Native tests and release pending. Not the complete combat milestone.


## Alpha 0.0.39 — owner-approved combat mode integration
Current published alpha 0.0.38. Owner authorizes implementation and publication of text-only combat mode: Gemini initiates encounter; Godot activates existing combat GUI and combat prompt, persists initiative and encounter state, resolves player/enemy actions using existing mechanics, and returns verified outcomes for narration. Existing victory/loot, escape, death/respawn and final chapter interfaces are retained. Restore normal prompt and GUI after outcome acknowledgement where applicable. No tactical mapping, geometry, new interface or exhaustive RAW simulation. Reuse existing spells, skills and resources; add only essential missing handlers. This supersedes older tactical roadmap scope. Native Windows acceptance by owner. Coordination checkpoint only; no runtime changes or release. Base 2fd1d41541159839593b06f3200bbc1e99bb08f9. Lead ChatGPT owns integration; no overlapping writer authorized.


## 0.0.39 combat entry wiring checkpoint
Registered encounter_start in the existing DM mechanics envelope, journal-bound local policy and registry dispatch; existing Godot initiative transaction reused. Encounter start settlement is player-visible for verified standalone narration. Rules-Check remains lookup-only; DM selects encounter initiation. Existing committed combat presentation is retained. Only established local actor IDs supported; new enemy generation, tie progression, combat prompt and action loop still pending. Source substitutions checked for unique anchors; no native tests or publication. Changed runtime: tool_registry.gd, semantic_policy.gd, gameplay_session.gd, semantic_controller.gd, semantic_adapter.gd.


## 0.0.39 combat prompt wiring
Narration packet now reads authoritative encounter state at the current revision and includes mode, initiative groups/order, active actor, round, allies, resources and death states. Combat-specific theatre-of-mind instructions activate only while an encounter exists; normal prompt resumes when it clears. Existing GUI presentation remains unchanged. Missing encounter read blocks dispatch rather than guessing. Combat action tools, tie resolution and enemy turn loop still outstanding. Unique source anchors checked; native runtime tests and publication not performed.


## 0.0.39 turn enforcement checkpoint
Exposed existing initiative tie ordering, turn advancement and Dash/Disengage through journal-bound DM tools. Local policy verifies encounter ID, active actor and phase; player turn advancement requires explicit end-turn wording. Godot retains cursor and resource authority. Active combat catalogue excludes ordinary actions and duplicate start. Existing settlement narration connected for these operations. No automatic enemy loop or attack/spell handler yet; player end-turn currently exact phrases. Source anchors checked, no native tests or release.


## 0.0.39 revised owner combat architecture — first implementation slice
Dedicated Combat DM prompt now branches before Adventure DM prompt construction, with a bounded encounter/action/outcome packet and one-action narration instructions. Same Gemini transport/model, separate role prompt. Removed initiative order and advance from provider-selectable operations; local controller handles explicit player end turn and deterministic tie ordering (stable actor ID order, interim choice). Existing journal and verified settlement narration reused. Automatic enemy scheduling, attacks/spells, automatic completion and authoritative aftermath handover remain unimplemented. Native runtime tests and publication pending. This supersedes provider-controlled turn advancement.


## 0.0.39 local scheduler and aftermath checkpoint
Idle Godot scheduler resolves pending initiative ties, advances nonplayer turns after their action budget is spent, and completes verified all-enemies-dead victories. Adventure DM receives latest acknowledged completed encounter summary from SQLite with participant IDs, casualties and completion reason; current character state remains in normal packet. Historical summary repeats as context, not a new event. No inferred loot or duration. Automatic enemy action generation, attacks/spells, escape and immediate aftermath narration remain outstanding. No native tests or release. Source anchors checked.


## 0.0.39 post-loot continuation checkpoint
Existing victory loot UI already acknowledges after the last selected transfer or Leave All / Continue. Acknowledgement now journals a standalone continuation before committing, executes the existing outcome transaction, and reuses verified settlement narration with the Adventure DM. Escape acknowledgement uses the same path. Committed outcome receipt includes casualties, participants, completion and location; current character packet provides post-loot state. No new loot awards or fight replay. Retry uses the existing request identity. Explicit per-encounter collected-loot delta not added; native tests and publication outstanding. Source anchors checked.


## 0.0.39 narrative-only aftermath checkpoint
Post-loot acknowledgement records a narrative projection of verified outcome, named casualties where actor name exists, location and finished loot selection. Dedicated Adventure DM continuation prompt omits full inventory, character sheet, combat resources, dice, local loot and raw settlement. Includes established public objective title/status/description and narrative recap; prohibits new persistent writes. Older settlements retain a minimal fallback. Automatic quest-item recovery recognition and bounty/objective completion are not implemented by this slice; only already committed objective status is supplied, never inferred by narrator. Native tests and publication pending. Source anchors checked.


## 0.0.39 retrieval objective foundation
Trusted local story-store binding accepts an established single physical item instance and objective ID. Central standalone transaction evaluates active bound retrieval objectives after ownership writes, records completion and history atomically, and leaves parent quest/reward unchanged. Post-loot prompt includes public completed objective records. No name matching or discovery completion. Binding caller/UI/provider integration, boss objectives, reward claim and adopted-turn acquisition paths remain outstanding. No native tests or release; source anchors checked. Lazy additive table preserves existing saves.


## 0.0.39 quest lifecycle local foundation
Added local trusted kill-target and gold reward binding methods, atomic kill objective progression from persisted NPC deaths, and single-claim gold reward transaction checking local issuer, funds and all objectives. Quest completion on claim is distinct from objective completion. These are persistence methods only: Adventure DM authoring and player claim dispatch are not yet connected; reward carrying-capacity and issuer eligibility checks require further integration. Gold-only reward slice is interim, not full item/XP rewards. No runtime/SQL tests or release. Source anchors checked.


## 0.0.39 quest dispatch links
Existing reviewed story_update now binds retrieval/kill objectives via structured identity keys and gold promises via issuer participant role, atomically with new story records. Registered quest_claim_reward in Adventure DM catalogue, local policy and verified narration dispatch. Claim currently requires explicit exact quest title wording; authoring requires already established IDs and existing parent quest. No new UI. Native/SQL tests and publication pending. Remaining limitations: natural-language claim breadth, acceptance flow, bound-objective anti-override validation, reward capacity/issuer eligibility and item/XP rewards. Source anchors checked.


## 0.0.39 attack command integration
Registered encounter_attack in DM catalogue, active combat policy, registry and verified narration. Godot reads equipped official main-hand melee weapon, pinned damage dice, ability modifiers and proficiencies, then reuses existing transactional attack resolver. No provider numerical inputs. Initial slice excludes ranged/ammunition, unarmed, special weapons, complex effects and damage traits; NPCs need compatible persisted equipment/statistics. Theatre-of-mind reach and feature handling still need audit. No native or SQL tests, no publication. Source anchors checked.


## 0.0.39 custom item attack dispatch
Removed official-only restriction for validated custom item definitions. Attack reads persisted mechanical_attributes.damage, properties and applicable typed attack/damage bonuses, respecting attunement. No inferred custom proficiency (explicit definition ID only). Extra damage packets, ranged, official magic item effects and other unsupported mechanics remain outstanding; do not claim all items executable. No native/SQL tests or publication. Source anchors checked.


## 0.0.39 corrective integration checkpoint
Added automatic journaled NPC action dispatch and spent-action advancement for both sides; reject prose-only unresolved combat and enforce journaled actor authority. Guard structured quest objective status/progress from narration and check reward issuer identity and carrying capacity. One-action turn advancement is an interim theatre-of-mind decision; bonus actions, queue/death/retry edge cases, job schema and equipment context require validation. Combat spells, retreat, full item effects and quest acceptance remain open. No native/SQL tests or publication. Source anchors checked.


## 0.0.39 shared gameplay integration
Owner requires one Godot mechanics engine for exploration and combat. Existing self-healing spell, potion and class-resource handlers now share an encounter-budget gate and atomic encounter payload update within their existing prepared transaction. Rations remain exploration-only. Combat DM catalogue exposes existing spell and item commands; original lookup binding retained. Class resources reachable through existing explicit commands, not yet DM operation binding. No duplicate effects. Existing spell scope remains first-level self healing; additional spell/item effects must be implemented in shared mechanics. NPC effects, bonus-action scheduling, spell turn restrictions, retreat and quest acceptance still require work. Source anchor checks only; no native or SQL execution, no publication.


## 0.0.39 Rules-Check routing correction
Automatic NPC combat jobs now enter the existing journaled interpretation stage rather than constructing an empty verified lookup packet. Rules-Check receives encounter status, active actor and participant IDs and remains lookup-only; existing SQL lookup and revision-bound DM dispatch are reused. Player combat already uses this path for ordinary actions; local initiative/end-turn shortcuts retained pending semantic dispatch correction. NPC-specific ownership lookup and equipment context, negative lookup handling, queued-turn scheduling and broader mechanics remain to be reviewed. No native or SQL tests executed; unique source anchors checked. No publication.


## 0.0.39 compact Combat DM brief
Owner requires concise fact briefs, not full database dumps. Combat prompt now separates unresolved action facts (active equipment IDs from guarded SQL read, current action resources, participant context, lookup facts and applicable rules) from settled narration (verified outcome, participant names, action and location). Adventure DM continuity packet unchanged. NPC lookup ownership remains player-scoped and needs separate correction; no claim of complete NPC spell/item support. Source anchor checks only; native/SQL execution and publication pending.


## 0.0.39 initiative-driven turn loop
Owner confirms simplified one-action theatre-of-mind turns, persistent opening initiative and automatic NPC turns until the player is active. Scheduler now prioritizes encounter lifecycle and NPC turns over queued player text; skips nonliving active combatants using existing encounter advancement. Combat brief includes a single turn command distinguishing player input from NPC action; settled narration stops after the verified action. No AI initiative control. Existing action-spent advancement retained per owner simplified loop; bonus-only actions and unsupported NPC actions still need explicit completion handling. Source anchors checked; no native/SQL tests or publication.


## 0.0.39 semantic spell/item dispatch correction
Lookup-only stage now returns spell access and owned item facts even when unavailable, instead of rejecting based on literal player phrases. DM spell/item operation binding uses exact verified spell/instance IDs rather than phrase templates; existing execution eligibility, ownership and resource guards remain. Combat prompt explicitly forbids inventing unavailable effects. Quest claim, invitation, inscription and legacy end-turn shortcuts remain separate outstanding dispatch work; NPC-specific lookup ownership and bonus-only turn completion remain outstanding. Source anchors checked; no native/SQL tests or publication.


## 0.0.39 owner-confirmed Combat DM packet contract
Both unresolved and settled combat prompts now carry original action, stored initiative order, active combatant, Godot-retrieved lookup facts and applicable written rules; settled prompt also carries verified outcome. No duplicate rule fields or AI initiative authority. Existing revision-bound lookup pipeline retained. This is a packet-contract change, not new mechanics. NPC ownership scope, unsupported action completion and runtime validation remain outstanding. Source anchors checked; no publication.


## 0.0.39 owner authority clarification (supersedes earlier packet design)
Every valid natural-language action goes to the DM with original input and applicable written rules. Rules-Check identifies lookup subjects only. Godot retrieves data, validates eligibility, executes typed dice and state operations, and maintains initiative; DM adjudicates context and selects operations. Invalid actions should be rejected before DM adjudication where eligibility is established. Combat settled prompt no longer repeats rule/lookup data; unresolved prompt omits full player combat stats and turn resource table, retains participant and equipment IDs for existing typed attack contract. Existing mechanical handlers preserved. Pre-DM semantic eligibility, generic effects including Fireball, remaining literal shortcuts and NPC ownership still incomplete; no native/SQL tests or publication. Source anchors checked.


## 0.0.39 pre-DM eligibility gate
Rules-Check now separately identifies required possessed items and spells for actual requested use, not mere mentions. Godot validates those against retrieved ownership/access facts before player DM dispatch. Existing execution guards retained; automatic NPC jobs excluded until actor-specific lookup is implemented. Ritual intent, material components, resource eligibility and interpreter omission handling remain incomplete. Generic mechanical effects remain unimplemented; existing spell handler limited to self-healing. Source anchors checked; no runtime/SQL tests or publication.


## Generic dice command checkpoint
Added roll_dice to the shared DM registry, exploration/combat catalogues, current-request authorization and durable gameplay_session transaction. AI chooses dice count/sides/modifier; Godot rolls and records values without selecting a rule or effect. Existing settled narration path still ends the action; multi-step continuation and generic state mutations remain outstanding. No native/SQL tests or publication; source replacement anchors checked. Direct godot checkpoint, not a feature-branch merge.
