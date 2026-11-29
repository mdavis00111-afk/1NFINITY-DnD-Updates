## BINDING OWNER DIRECTIVE — Godot / AI authority and context contract

This directive supersedes conflicting historical architecture instructions. Correct existing integration; do not rebuild the engine. SQL rules, world records, inventory, character systems, GUI and mechanical infrastructure already exist.

- Outbound AI translates unrestricted natural language into canonical SQL lookup identifiers and typed mechanical requests. Godot does not parse player sentences or interpret contextual gameplay. Godot retrieves actual existing SQL entries and verifies actor-scoped availability, including spell access and slots.
- Godot owns deterministic dice, HP, damage, healing, death, effects, initiative, action economy, XP, gold, inventory, resource consumption, transactions and persistence. Defined mechanical requests may resolve before DM dispatch. DM interprets written rules and contextual effects; inbound AI translates its requests into generic engine operations. Continue until resolved; never let narration override committed results. No individual spell-effect GDScript or new SQL schema without demonstrated need.
- DM packet is a self-populating template, like linked spreadsheet cells, not a regenerated briefing. Existing editable steering prompt, one or two sentence campaign gist, approximately three-line location brief, relevant local history/relationships/quest facts, and current NPC identity/HP/death/effects. Add literal player input, requested written SQL entries and concise verified mechanical impact. Keep inventory, slots, XP, gold, dice arithmetic and receipts internal unless specifically relevant to adjudication. Preserve internal validation and recovery.
- AI maintains narrative continuity and supplies contextual world updates; Godot persists them against existing location/NPC/quest records. Retrieve relevant records on entry or return, significant changes, and approximately every 10–20 turns via normal requests, not additional AI calls. Mechanical state is current every turn. Respect individual NPC knowledge; no scripted reputation reactions. Verify actual Gemini conversation retention; preserve bounded rolling memory if needed, avoid duplication if history already retained.
- Adventure DM and Combat DM are separate conversations with distinct independently editable steering prompts, sharing the same translation, SQL and mechanical infrastructure. Combat isolation protects adventure narrative memory, not a separate rules engine. At entry send concise location, combatants, circumstances and relevant capabilities; during combat send current actor, action, applicable rules, HP/death/effects and verified impact. On exit send concise factual aftermath and resume original Adventure DM conversation. Godot owns automatic NPC turns and initiative.
- Action 1 is existing packet projection correction only. Preserve feature branch work; subsequent blocks remove contextual restrictions, complete generic execution and verify combat lifecycle. Do not publish incomplete 0.0.39. Read live PROJECT_BRAIN, HANDOFF, architecture and current-work before development and at checkpoints. Native Windows gameplay testing is owner-performed.

Status: documentation directive only; runtime completion, actual conversational retention, refresh scheduling and independent prompt editability remain to be verified. Published baseline 0.0.38; corrective branch corrective-ai-039. No tests or release performed by this documentation update.

## v0.0.37 — campaign novel owner acceptance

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


Update using the live channel. Open an existing campaign, check Where You Left Off, play a turn, and open Read the Novel from the campaign list. Check that chapters persist after restart and export to Markdown. Windows and live Gemini remain owner acceptance. Dedicated revisit briefs remain open.

## v0.0.36 — owner acceptance

Use the live channel as version authority. Owner tests the existing Update flow, campaign resume, narration, committed actor changes and Copy log. Remaining work includes domain-specific projection updates, resident scene data, and the separate OUT architecture.

## Performance overhaul — continue the unpublished feature checkpoint

Owner authorized publication after completion. Continue from the latest `feature/performance-overhaul` checkpoint using the live `godot` branch as the reconciliation base. v0.0.35 remains live. The feature branch implements persistent Windows SQLite IPC, shared settings and immutable batch caching, menu/tab/sheet retention, transcript reuse, targeted vital displays, and Copy log timing. Campaign metadata, synopsis, map preview and standalone narration settlement have background paths. The first Windows CI run exercised the production worker. See TESTING.md for the result and rerun the latest checkpoint before integration.

Finish moving the initial campaign bind, logical-turn settlement and mechanical tool execution off the main thread. Mechanical review currently calls controller-bound policies and must be separated from pure worker execution before moving it. Extend the revision-checked projection with targeted inventory, equipment and spell updates, and verify retained panel invalidation across live campaign changes. Measure actual navigation, campaign, turn, memory, idle CPU and rendering performance. Record production Windows acceptance separately from Linux fixtures. Resolve or explicitly triage the full-suite fixture failures before packaging.

## Next development task — finish latency timing in Copy log

Start from the latest `origin/godot`. Live updater: v0.0.35 on `godot`. Publication commit `ea215398be444a002b8a301d71343c0e16b86a05`, packaged source `a5b2b4168779303bdfbbe5f583302e3008b1d855`, 397 manifest files. The documented `feature/performance-log` branch had no remote ref at this audit. Recover an existing patch if available before starting a scoped diagnostics branch.

Review `game/main.gd`, the campaign manager and workspace, the semantic adapter/controller, and the SQLite bridge counters. Reuse existing timings and add missing boundaries so Copy log can show screen changes, campaign and rules reads, Gemini wait, and the gap between committing and displaying a DM reply. Include stage, elapsed milliseconds and safe request/attempt correlation where applicable. Verify bounded capture, successful and stalled turns, and exclusion of sensitive values.

Use a Windows reproduction to compare Main → Campaigns → resume and one ordinary message such as `hello`. Record whether and when the reply becomes visible in the open workspace. Use the resulting timings to identify the slowest or last completed boundary before optimizing. Keep this work separate from acceptance of the published GUI.

## Gameplay GUI redesign — candidate checkpoint

Verify live channel before installation. Owner checks all menu actions, multiline draft and Enter/Shift+Enter, equipment, party, all nine tabs, long descriptions and 1280×720 layout; confirm saved DM reply still appears once. Diagnose the separate hang independently. Presentation/navigation only: compact Menu, smaller character HUD with applicable slots, larger transcript, multiline composer (Enter/Shift+Enter), retained manual dice, nine right tabs, persistent party, deferred/cached map preview and expanded map. Full character sheet and quest journal remain available through their tabs; existing callbacks and authoritative data are reused. Canonical updates refresh left/right content without replacing the composer, transcript container or dice controls. No controller, prompt, SQL, cartography engine or updater installation logic changes. The separate hanging/performance issue remains outside scope. Windows runtime and visual acceptance are owner tests; native Godot is not available in this connector environment. Static edit anchors and reference review only; focused fixtures updated but not run.

## Windows saved DM reply and latency acceptance

Verify the live updater channel and read the latest PROJECT_BRAIN.md, HANDOFF.md and TESTING.md. The owner confirmed v0.0.33 saved a DM reply but displayed it only after reopening. Verify that the new build shows a fresh `hello` in the same open workspace. If a request fails, use Copy log for the installed version and latest `SEMANTIC_BOUNDARY`. If narration is visible and menu transitions still lag, time the Windows transitions separately from Gemini and isolate the remaining synchronous database calls.

## Current Windows DM format report

The owner reported the generic invalid narration message. The clipboard excerpt contained the Godot startup header but no semantic failure. Recover the installed version and current `SEMANTIC_BOUNDARY` from the Windows installation folder's `game.log`, then target the identified failure. The `feature/dm-log-diagnostics` checkpoint improves the validation message and makes Copy log include the newest in-memory boundary. Keep narration and authoritative consequences separate and leave the screen-lag work until the DM path is confirmed.

## Windows DM response acceptance

Review the live channel and the Separate DM response forms entry in PROJECT_BRAIN.md, plus HANDOFF.md and TESTING.md. On the owner PC, recover the saved `hello` with Turn → Retry and confirm a single reply. If the DM replies, measure screen switching separately before changing the render or SQLite paths. If the turn stops again, use Copy log and inspect the matching `SEMANTIC_BOUNDARY` before altering the contract further.

## v0.0.32 Windows acceptance

Read the live updater channel and the latest PROJECT_BRAIN.md, HANDOFF.md and TESTING.md entries. The owner confirmed the API connection and authorized the test update. In the affected campaign, use Turn → Retry for the saved `hello`. Check for a single DM reply and note the campaign opening and screen transition times. Use the top-right Copy log button if another provider request fails. Verify that Esc returns to Main and the draft survives reopening the campaign.

## Narration transport recovery checkpoint

Verify `feature/narration-transport-recovery` and live `godot`, then read the latest PROJECT_BRAIN.md, HANDOFF.md and TESTING.md entries. The owner log identifies a Gemini narration transport failure before settlement. The checkpoint adds a compact transport schema, safe HTTP diagnostics, guarded Retry and fewer synchronous reads. Reproduce the saved `hello` and measure actual campaign transition time on Windows. If narration still fails, use `SEMANTIC_BOUNDARY.transport` for the same attempt. Keep saved effects behind the existing recovery guards. The live updater remains v0.0.31.

## v0.0.31 response boundary correction

Read channel.json and the current PROJECT_BRAIN.md, HANDOFF.md and TESTING.md entries. Start with the owner's live Windows observation. On a failed input, check the SEMANTIC_BOUNDARY line in game.log and match the attempt ID. Use the published release's existing Update path. Unsupported mechanics and broader combat remain deferred; preserve ordinary conversation, typed invitations and verified conditional checks.

## Typed NPC invitations

Typed NPC invitations on the DM-first branch now use one Gemini call when the named NPC is uniquely resolved locally. v0.0.30 remains live. General Windows latency still needs measurement.

## Direction-only map sketch

The DM map now renders a direction-only sketch from committed relative geography while coordinates are unresolved. Combat remains deferred.

## DM map response integration

DM map discovery on feature/v031-dm-first is wired and tested. See TESTING.md for the focused --dm-map fixture. Exact coordinates and player movement remain separate from map discovery. Combat remains deferred.

## Conditional narration for basic checks

Continue the DM-first branch from its verified head. The two-call conditional check is implemented. Read TESTING.md and HANDOFF.md for its scope and recovery guarantees. Keep state changes behind Godot validation and use a follow-up only when the result requires a new DM decision.

## Native DM prompt and content controls

The native Storyteller and content-control port is on feature/v031-dm-first. Settings has Narrator guidance and per-profile Content Rules. Preserve existing settings when continuing the DM-first integration. No publication.

## v0.0.31 development handoff

Continue on feature/v031-dm-first from its verified remote head. Read PROJECT_BRAIN.md, HANDOFF.md, TESTING.md and the owner's architectural brief. Verify that godot and channel.json still point at the published v0.0.30 release. Complete and test contextual mechanics routing, actual cantrip effects, supported action parity and authoritative prose consequence handling before packaging.

## v0.0.30 owner acceptance and defect triage

Verify channel.json and read PROJECT_BRAIN.md, HANDOFF.md and TESTING.md. The normal command path now uses a compact interpreter packet, local lookups and mechanics, and a single ready-to-send DM packet. Run the owner acceptance cases in TESTING.md. If a path fails, report the exact input, expected and observed behavior, and relevant game.log or updater logs. Preserve the existing updater, player data and mechanical authority while addressing the reported defect.

## v0.0.29 owner live-test and defect-fix brief

Read live channel.json, PROJECT_BRAIN.md, HANDOFF.md and TESTING.md. Start with the owner's actual update or gameplay observation. Use the reported steps, expected and actual behavior, and logs to identify the first failed boundary. For updater startup failures use update.log, import.log and smoke.log. For gameplay use game.log and a disposable save. Preserve the verified updater, original 2014 RAW, Godot/SQLite authority, saves, settings and approved GUI. Deliver a focused fix, run suitable static checks, and record live testing separately. Do not treat old QA or handoff entries as new defect reports.

To exercise Step 7B, use “Read the inscription on [exact unique owned custom item name or instance ID]” with an intact custom object or gear. Read it again to verify the persisted text. See TESTING.md for rejection and restart cases. The next chat should prioritize reported defects over adding new features.

## v0.0.29 Step 8 checkpoint

Inspect the bound DM-ready packet using semantic_controller.inspect_dm_packet() during the active narration attempt. See PROJECT_BRAIN.md and TESTING.md. Step 9 owns provider-call budgets and dependent-action interpretation changes. Step 7B remains deferred and its proposal path is disabled. Continue from verified godot HEAD and keep the updater channel at v0.0.28.

## v0.0.29 Step 7B prerequisite

The Step 7B audit confirmed zero eligible producers on the Step 7A action set. Keep proposals disabled until a supported action has a required custom attribute whose absence leaves eligibility independently provable. When such an action exists, specify its attribute path and validation constraints, then recheck request, revision, actor, ownership, quantity and settlement before any approved write or one-time resume. Continue from the live godot tip. Keep v0.0.29 unpublished.

## v0.0.29 checkpoint — Step 7A complete

Development scope is unpublished. The updater still points to v0.0.28. Read the Step 7A record in PROJECT_BRAIN.md and owner cases in TESTING.md. Current handlers have no eligible actionable missing-custom case. An unknown slot, grip or weight prevents eligibility. An unsupported custom mechanic remains unsupported. Continue from the exact current godot HEAD.

For Step 7B, first identify a supported mechanic with an independently provable eligibility boundary and a required custom attribute. With the current action set the proposal path stays disabled. Any future eligible path must bind to the original request, revision, actor, owned instance, definition and quantity. Recheck that binding, local prerequisites and settlement before proposal persistence or a single exact action resumption. Preserve pinned RAW, Step 6 terminal rejection and existing recovery. Keep all releases unchanged.

## v0.0.29 checkpoint — step 6 local rejection handling

Unpublished. Root local policy denials and registry invalid/unsupported/decision_required/review_required results now use reject_local: reload, match active request, confirm no settlement, no prepared standalone or unresolved resolver state, no pending turn, unchanged revision and idle database before terminal rejected journal entry. Existing finish/refresh exposes reason and restores idle; queued natural input may advance after rejection. Provider failures, stale/busy/unconfirmed outcomes and post-story denials retain recovery/clarification. Generic review_required may include read failures; terminal retirement is allowed only after independent clean-state checks. No runtime/UI regression executed. Step 4 hotfixes deferred; steps 7–10 remain. Owner requires every checkpoint response to end with copyable next-step prompt. No publication.

## v0.0.29 checkpoint — step 5 lookup and mechanical integration

Owner authorized proceeding despite step 4 contextual gaps, to be hot-fixed later. Unpublished. Centralized interpreter-selected read-only lookups in tool_registry.interpreter_lookups: validates entire selection, checks campaign revision before and after, deduplicates typed queries, uses existing enquire API and bounds results. Adapter delegates; controller accepts only current-revision successful lookup entries on fresh interpretation. Existing execute_active -> registry.execute -> RAW/noncombat handlers retained, including settlement/recovery and transaction guards. Ordered steps retain historical selected context for later packet work, not mechanical authority. Step 5 integration checkpoint; runtime coverage unverified and step 4 blocked mechanics remain explicitly outstanding. Steps 6–10 preserved. No publication.

## v0.0.29 step 4 follow-up — additional local paths

Unpublished. Restored supported self-target spellcasting through the existing noncombat handler (pinned spell, class, source, slot, armor, free hand and material checks); quiet context and safe actor required. Added SQL-backed pickup of the controlled actor's own locally dropped possessions at the current location, requiring the matching public gameplay_change event; existing pickup handler still validates quantities and capacity. Other contextual gaps remain: no trusted producer for challenge difficulty, optional roll-feature decisions, route clearance, uninterrupted rest/attunement, NPC consent, general loot/object access or wait safety. Casting environmental verbal restrictions are not independently represented in the inspected handler; coverage is limited to its existing quiet noncombat slice. Step 4 remains incomplete; do not publish or advance to step 5 as if complete. Static source checks only; runtime and SQL integration tests not executed.

## v0.0.29 checkpoint — step 4 local authorization (partial capability coverage)

Unpublished checkpoint. Replaced provider-assessment authorization in semantic_policy and controller with a shared deterministic local decision, rechecked at registry execution. Retains exact request/revision binding, quiet encounter checks, pinned rules, committed descriptive source checks and existing mechanical handlers. Enables locally validated self-contained equipment, owned consumables/drop, self resources and preparation-window actions. Explicitly blocks checks/saves, travel, rest/attunement, transfers/party, loot/object access, casting and wait where required contextual facts or feature handling are not yet established; these are capability gaps, not implemented mechanics. No provider report or legacy authorization record is accepted. Existing descriptive source helper remains local-only. Step 4 authority replacement implemented but contextual coverage remains incomplete; extend structured fact validation before release, alongside steps 5–10. Static source checks only; no Godot runtime or regression execution. No publication.

## v0.0.29 checkpoint — step 3 response boundary

Unpublished owner-scoped checkpoint. Shared registry validates exact intent and query envelopes, bounds, registered types and ID formats, excludes administrative actions, and validates all queries before lookup execution. Adapter requires queries on action envelopes (empty allowed); status envelopes have only status/message. Controller revalidates normalized intent, removes provider assessment ingestion, rejects obsolete adjudication replies and routes stored ordered steps with fresh request IDs/revision after confirmed settlement instead of reinterpreting. Existing local descriptive review retained; legacy combined authorization no longer accepted by prepare_review. Local contextual authorization remains fail-closed pending step 4. Registry ID format validation is not proof of ownership/existence; those checks remain local. Explicit provider retry and legacy recovery, full ordered-action regression, and legacy mechanical argument fields remain for steps 4–10. Static edit checks only; native tests not run. Do not publish; channel stays v0.0.28.

## v0.0.29 development checkpoint — step 2 interpreter rewrite

Owner scoped this commit to step 2 and directly necessary integration only; do not publish. AI 1 prompt now selects typed intent and read-only lookups, no assessment or adjudication. Adapter rejects assessment-bearing action envelopes; controller no longer sends ruling shapes or independent-pass flag. Existing legacy contextual authorization remains fail-closed: actions needing assessment may stop until steps 3–4 replace that contract. Legacy argument schemas still require contextual fields; interpreter must clarify rather than invent them. Steps 3–10 remain outstanding, including local authorization, rejection completion, missing attributes, DM packet and dependent-action call budget. Existing narration and updater untouched. Static edit anchors checked; native/runtime and integration fixtures not run. Published baseline remains v0.0.28.

# OWNER DIRECTIVE — RUNTIME TESTING

All Godot runtime, Windows installation and live gameplay testing is performed by the owner on their PC. The AI developer performs available static source, dependency, schema, SQL and integration checks. Absence of local Godot is not a development or publication blocker. Complete authorized changes and publish through the existing updater for owner testing. No mandatory GitHub Actions gameplay tests or Codex handoff. Preserve existing integrity and safety requirements.

# ACTIVE TASK — OWNER-AUTHORIZED v0.0.29 AI PIPELINE REPLACEMENT

Execute this task now, as sole lead developer. This supersedes conflicting historical task queues and assessment protocols. The owner has already authorized all ten steps, source changes, wiring and publication. Do not ask for routine approval, return another plan, or stop after reading. Continue through implementation, integration and publication in the same session where tools permit. Current baseline v0.0.28; verify channel.json and HEAD first. Step 1 architectural decision complete; step 2 interpreter rewrite committed as an unpublished checkpoint; step 3 response boundary committed; step 4 authority replacement committed with deferred contextual gaps; step 5 integration checkpoint committed; step 6 rejection checkpoint committed; steps 7–10 outstanding. See checkpoint limitations above.

## Execute in order
1. Preserve existing Godot deterministic mechanics, SQLite rules and persistence, approved GUI, saves, settings, portraits, campaigns and updater. Inspect actual handlers and their prerequisites; no unrelated rebuild.
2. Rewrite AI 1 interpreter in game/gameplay/semantic_adapter.gd: original player input plus available context/catalogue in, typed intent and applicable read-only lookup requests out. No AI adjudication, success, dice, DC authority, narration or direct writes.
3. Replace the interpreter response contract and validate exact schemas, types, bounds, IDs and allowed query/action kinds. Wire adapter and semantic_controller.gd; remove obsolete assessment fields and repeated interpretation dependencies. Retain stale-response, replay and request/revision protections.
4. Replace AI contextual authorization with Godot validation in semantic_policy.gd and relevant callers. Use existing RAW handlers and persisted facts. Never replace safeguards with allow-all, invent rules, assume missing facts, or trust AI assertions of clearance/consent/DC. Implement necessary local validation; unsupported mechanics must return explicit local reasons.
5. Execute selected lookups through tool_registry.gd and existing rule/state APIs, then route typed actions through existing Godot mechanical handlers. Validate ownership, eligibility, targets, resources and applicable rules; Godot alone rolls and commits. Preserve transaction/idempotency and recovery behavior.
6. Wire definite Godot rejections to player-visible local reasons and return to idle/new input, without DM or AI reconsideration. Distinguish genuine rejection from provider failure, unresolved/prepared transactions and committed receipts; never discard or duplicate a committed action. Inspect complete_controller.gd and UI callers.
7. Implement the only extra AI exception: an owned item whose required attributes are missing. Godot detects this condition, requests a bounded attribute proposal, validates against available RAW and item definition constraints, persists safely and resumes original action once. No exception for absent ownership, failed eligibility or fabricated official rules. Reject invalid proposals without mutation.
8. Assemble inspectable DM-ready packet using original unaltered player text, selected rule records, relevant authoritative state, verified mechanical outcomes and relevant memory via turn_context.gd and controller. Do not develop new DM functionality in this milestone. Preserve existing narration/recovery compatibility and ensure game-side output can be inspected independently.
9. Eliminate repeat interpreter calls, including dependent-action reinterpretation. Handle supported multi-action requests using locally validated ordered steps and fresh state; stop safely on failure, preserving earlier committed outcomes. GUI mechanical actions use zero AI calls; ordinary natural-language actions one interpreter call; owned-item missing-attribute exception at most one additional call. Future DM narration is separate. Do not silently simplify requested functionality.
10. Review actual wiring and callers; update focused regression fixtures for call counts, ownership rejection, missing attributes, invalid proposals, stale/replay, persistence and DM packet. Run available local syntax/dependency/SQL and focused runtime checks; document exact results and unavailable tests. No mandatory GitHub Actions gameplay suites. Update Brain, NEXT_CHAT, HANDOFF and relevant testing/changelog records. Commit actual game changes, stamp v0.0.29 and publish via existing updater packaging; verify channel version, immutable source, complete manifest paths/blob hashes and version files. Never announce ready before publication is verified.

## Completion and communication
Read current source, not merely this brief. Primary files: semantic_adapter.gd, semantic_controller.gd, semantic_policy.gd, complete_controller.gd, tool_registry.gd, turn_context.gd; inspect related handlers and tests as needed. Preserve 2014 RAW, Godot/SQLite authority and no Python runtime. Combat and new DM development are outside this milestone; do not claim unsupported combat is implemented. Keep owner live gameplay as acceptance testing. If a real blocker prevents completion, state exact failed operation, completed commits and next actionable step; never present a plan as implementation. Final success response: UPDATE AND LIVE TEST — v0.0.29, verified release/source, changed files, checks actually run, remaining limitations and concise owner test instructions. End each response with copyable replacement prompt pointing to Brain and NEXT_CHAT. No further owner approval required.

---

# CURRENT OWNER DIRECTIVE — ACTIVE ALPHA DEVELOPMENT (2026-11-28)

This directive supersedes all earlier mandatory CI, release-hold, historical phase queue and architect approval instructions in repository documents. We are developing a playable alpha, not certifying a finished product.

- The owner selects the next feature or bug. If the owner says combat, implement combat in the existing game; do not restart C1–C6, rebuild unrelated systems, redesign approved GUI, or expand scope. Make only necessary supporting changes; explain material cross-system dependencies.
- One lead developer, working from current godot HEAD and channel.json. Implement directly, commit and publish owner-authorized incremental alpha updates. No repeated routine approval, manual relay, or status-only loops.
- Keep testing in-house: local source/syntax/dependency/SQL checks and focused local runtime checks when available, followed by owner live gameplay. Do not dispatch, rerun, wait for, or require GitHub Actions gameplay regression suites. Historical failures are evidence, not a mandatory development queue. Record unexecuted checks honestly. Packaging workflow is distribution infrastructure, not gameplay testing.
- Preserve saves, campaigns, settings, portraits, approved GUI, existing mechanics, 2014 RAW and Godot/SQLite authority. Gemini cannot override mechanics. No Python game runtime. Never publish secrets or personal saves. Do not waive manifest/hash integrity or knowingly ship destructive changes.
- Use existing automatic packaging and updater. Verify actual channel version, immutable source, manifest and version files before announcing UPDATE AND LIVE TEST — v[version]. Do not claim installation or gameplay success before observed.
- Update PROJECT_BRAIN.md and NEXT_CHAT.md at each development milestone; maintain HANDOFF.md, DEV_BRIEF.md, TESTING.md as relevant. Keep NEXT_CHAT concise and current. Historical records remain historical. New chats need only read PROJECT_BRAIN.md and NEXT_CHAT.md, then follow the owner's current request.

Current published alpha: v0.0.28, source e4cd886a9bd89d65c8649466cfcec09901e4547c, 397 packaged blobs. Live gameplay and installation acceptance outstanding. Earlier Linux baseline 12/14; semantic corrections unverified, GUI corrections owner-managed. No mandatory retest. Next task: complete step 4 contextual coverage and continue steps 5–10 of the active v0.0.29 directive above.

## Owner clarification — AI request budget
A natural-language action receives one Rules-Check interpretation. If Godot rejects it, display the deterministic reason directly (missing item, resource, eligibility etc.); no narration request, AI reconsideration or automatic retry. Successful ordinary actions receive interpretation and narration; supported direct GUI actions use zero AI requests. Additional AI requests are permitted only where a genuinely required attribute is absent from SQLite, to propose the missing attribute for validated persistence; never fabricate RAW or override a mechanical rejection. This is a standing requirement, not evidence that every runtime path has been verified.

## CURRENT OWNER CORRECTION — interpreter lookup pipeline (supersedes preceding AI budget wording)
AI 1 reads the original player input and returns the list of applicable Godot lookups. It is a lookup selector/interpreter, not a mechanical decision-maker. Godot performs the lookups against SQLite, checks ownership/resources/eligibility and owns deterministic mechanics. Godot assembles the unchanged original player message with retrieved applicable rules, relevant game data and verified mechanical results for AI 2 (DM). If Godot rejects the action (e.g. item not owned), return the Godot reason directly to the player, end the turn and await new input; no DM call or AI reconsideration. The sole additional-AI exception is an item the player possesses whose required item attributes are missing: AI may propose those attributes for Godot validation and persistence, then continue the action through Godot. Missing ownership or failed eligibility is not this exception. Do not invent RAW or override deterministic mechanics. This directive describes required architecture; existing implementation compliance is not yet verified. Do not rebuild unrelated systems to implement it.

## Current development priority
Owner prioritizes game-side AI lookup interpretation and Godot hard logic before further DM development. Inspect existing implementation against the owner-defined lookup pipeline, reuse existing registry/rules/persistence, and make scoped corrections only. Produce inspectable structured lookup, validation, mechanical outcome and DM-ready context output; rejected actions return local reasons. Do not expand narration or rebuild unrelated systems. Example combat outputs discussed are illustrative, not evidence of implemented combat. No runtime changes in this directive commit.

## v0.0.28 scoped lookup bridge
Enabled bounded read-only lookup list alongside existing typed action; local registry executes once, forwards successful results via existing selected_context, no interpreter follow-up. Existing contextual assessment safety remains; pure lookup-only protocol, automatic rejection turn completion, owned-item missing attribute exception and full combat remain outstanding. No DM changes. Native/live tests not executed. Owner alpha publication requested.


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
