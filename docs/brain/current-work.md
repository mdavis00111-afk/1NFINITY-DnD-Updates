# Current work and evidence

## M05 — spell and condition inventory

Codex Cloud Linux owns the M05 inventory on `feature/mechanical-m05-spells-effects` from `fdc70368d296664a876239f1734ad013cca07e07`. The generator, inventory, authoring fixture, M05 map notes and active handoff documents enumerate 319 spells and 15 conditions against pinned source. The report is deterministic and all 18 authoring checks passed. Next is the shared-executor transfer of the existing first-level healing slice. Fire Bolt and Mage Hand keep their M03 dependencies. The live updater remains v0.0.61.

The first-level self-target healing batch from `0ac155a6da61360319237ccccc9d00c5efc2577c` now uses ordered SQL plans and the shared executor. Changes cover catalogue, compiler, bundle/digest, executor, noncombat casting store, authoring and noncombat fixtures, healing coverage and active documentation. Verified Adventure Cure Wounds, Combat Healing Word, slot and bonus-action settlement, replay, and regression fixtures. Full casting and effects remain staged.

The M05 Step 2 shared executor adds verified target selection, caster attack modifier and save DC, cover, attack and saving throw outcomes, approved damage expressions, and per-target damage projection. The four shared rule records reference the pinned source. Godot verified Fire Bolt's character-level dice and Burning Hands' slot-level dice independently. The existing Fire Bolt and Mage Hand cast route dependencies remain open. Next is M05 Step 3 durable effects, concentration and clocks.

The M05 Step 3 foundation persists effect identities, target memberships, condition projections, concentration replacement and explicit expiry boundaries in campaign SQLite. The shared spell rule projects a Constitution save DC per verified damage source. Godot Linux verified isolated storage, concentration replacement, save-target removal, duplicate expiry, and unrelated condition preservation.

M05 Step 3 now also retains repeat-save triggers per exact effect and target, supports a verified initiative phase lookup and preserves existing effect instances during schema upgrade. The clock and stacking contract in the M05 map supplies the scheduler and record authoring boundaries. Production turn integration depends on the later map stages.

M05 Step 4 supplies durable decision windows for verified checks, saving throws, reactions and required choices. The staged store retains the actors, exact trigger window, effect IDs, remaining operations and action budget. A fresh Godot process recovered the pending window and replayed the settled result. Settlement rolls back together with a failed effect write. M07 owns live scheduling.

The first M05 Step 5 reviewed family compiles Sacred Flame and Poison Spray as one-action saving-throw cantrips with zero slot debit. The shared executor resolves verified range, visibility, casting components, saves, dice and target HP projections. The cantrip fixture uses supplied spatial facts. Production scheduling and broader spell and condition authoring remain open.

The latest M05 Step 5 batch compiles nine scoped condition projections, covering eight conditions and cumulative 2014 exhaustion. They bind active condition IDs and verified sense, ability or distance facts. The condition records do not change production read or write paths. The owner authorized progressing through update of the live channel after the prescribed gates. Live Gemini stays on hold.

M05 Step 5 now has scoped consequences for all 15 pinned conditions. Source-relative projection verifies the applicable charmer, fear visibility and voluntary approach. The effect store can recover each active condition's exact source. Unconscious and Petrified flag authoritative entry operations for the later settlement caller.

The shared spell save context now derives advantage, disadvantage, automatic failure and the combined modifier from verified actor stats, scoped condition IDs and the 2014 exhaustion profile. This supplies the planned scheduler with the checks needed before it rolls or opens a decision.

## M04 — staged development and open gate

The [build log](../mechanical-restructure/build-log.md) records active checkpoints, verification and the recovery point after interruption.

Codex Cloud Linux owns M04 on `feature/mechanical-m04-equipment-icons`, recovered from `0a41c0c3f9783c6fd2c2f7f09ffdf7db61f5cc7f` and clean restart `3ffbeda8837b47c5708303467bf4652755d9fb36`. The owner approved all six steps in build-map order and authorized source authoring and catalogue compilation. The owner restored Godot testing and validation while keeping the staged sequence binding. The M03 contract and save compatibility apply. M05 follows only after M04 meets its gate. M06–M08, the live updater and live Gemini are outside this checkpoint.

Step 1 routes equip, quick equip, swap and unequip projections through `rule-sections/wearing-and-wielding-items/1`. Existing owned-instance and physical eligibility checks, derived stats, SQL guards and replay remain with the store. A single shield don/doff in combat uses the existing action budget. Multi-action armour and ordinary draw/stow interactions require further handling from the prescribed weapon and interaction work. Ability-check resolution stops before settlement if its catalogue outcome is unavailable. Catalogue rebuild and SQLite integrity/foreign-key checks pass. Later batches add weapon profiles, core rules, feature components, parity and artwork evidence.

Step 2 weapon profile batch. The 37 ordinary weapons now compile as canonical weapon projections with pinned dice, grip, weapon categories, properties, range and throw range. Existing official melee attacks bind the equipped instance and catalogue revision, then use the projected damage and properties. The established attack and persistence routes remain. Ranged and thrown execution still require verified spatial and ammunition context, special weapons need dedicated execution, and carrying and handling parity are open. Existing compatible paths remain in service.

Step 3 core-rules batch. Rations use the shared owned-item debit and existing consumption interval. Second Wind and Lay on Hands bind catalogue healing and action-budget parameters. The current rest handler binds its minimum timing and long-rest interval, the existing travel handler derives duration from the pinned pace projection, and payment authority binds the canonical exchange rates without changing its transactional settlement. Current restrictions and reset behavior carry forward. Broader consumables, magic effects, attunement and interaction families remain open.

Step 4 feature batch. The gear projection binds pinned AC components for Barbarian and Monk Unarmored Defense, Draconic Resilience and the fighter Defense style. Trained checks bind the ordinary and expertise proficiency multipliers after verifying the saved character and skill. The feature ledger records supported components, references and unmigrated records. Durable effects and condition/trigger ordering remain with M05. Wider traits, feats and feature effects are still open.

Step 5 parity evidence maps every authored mechanical record and revision to its route, fixtures and known limit. The independent M04 fixture checks all 13 armour/shield calculations, attack and DC projections, proficiency, class AC prerequisites and representative weapon profiles. A compiler-level pinned-data match does not establish full combat or equipment parity. Open families and their missing facts remain explicit in both ledgers.

Step 6 artwork batch. Existing SQL presentation identities now share one texture resolver across inventory, occupied slots, hands, equipment inspection, ordinary and Victory loot, and character creator/sheet item controls. The full corpus report scans 608 source candidates and tracks 14 visually reviewed mappings, 590 unmapped, three requiring art review and one unsuitable candidate. No exclusions have been established. Full artwork and mechanical parity gates are open. M05 has conditional approval and remains pending until M04 passes its gate.

M04 ability modifier batch uses the pinned score-to-modifier rule for RAW checks and saving throws. Compiler, SQL bundle and parity fixtures were updated. Godot execution of fixtures is deferred. Continue remaining M04 work in build-map order.

M04 Step 1 has an ordinary draw/stow resource-cost projection backed by the Order of Combat and Actions in Combat records. It projects the free object interaction and any action cost from verified turn resources. No legacy turn routing was added. The armour change projection now pins the official 2014 Basic Rules equipment section as a supplemental public link. It projects armour duration, assisted removal and the shield action. The complete build supplies verified assistance, clocks and settlement. Godot fixtures remain deferred until the full build.

M04 Step 2 weapon context projection covers verified reach, ranged and thrown distance, finesse choice, proficiency, listed ammunition costs, loading limits, heavy weapons and lance handling. It returns costs and restrictions for complete-build settlement. The pinned strength rule now supplies carrying and push/drag/lift limits using verified effective size. The net profile supplies attack-count restriction and a sourced hit descriptor for eligible creatures. M05 owns durable restrained effects and their cleanup. Remaining weapon handling coverage stays open. Godot fixtures are authored and deferred.

M04 Step 3 extends the existing owned-consumable plan to greater, superior and supreme healing potions. Dice and modifiers are checked against pinned written rules. The family-level catalogue entry remains a rarity selector reference. The ring and cloak of protection now have sourced projections for AC and saves, gated on verified worn and attuned state. Action Surge now projects an extra action, tier usage and reset limits from the reviewed fighter feature. The attunement profile now projects initiation and ending conditions. Three pinned wands now supply reviewed charge limits, action cost and dawn recovery. The Magic Missiles wand projects its last-charge destruction check. Other core-rule families remain open.

M04 Step 3 adds pinned ground movement, rest recovery, Healer's Kit stabilization and Antitoxin descriptors with passing local Godot fixtures. The build log records the next map work and the complete-build settlement boundaries.

M04 Step 3 reviewed rule-authoring batch is closed. Daily food and water, Lay on Hands touch and cures, forced march, and ordinary object costs compile and pass targeted Godot fixtures. The next map work is Step 4 features. Complete-build effects and settlement remain with the prescribed later stages.

M04 Steps 4–6 reviewed batches are recorded in the build log. The verified feature projections and coverage checks pass. Reviewed icon mappings increased to 64. The ledgers retain 429 missing feature mechanics, 536 unmapped icon candidates and eight unsuitable candidates. M04 stays open.

The owner approved carrying artwork gaps and verified missing-source mechanics forward. The current feature ledger has 421 missing mechanics after adding sourced Archery, Dueling and three defensive traits. M04 remains active for sourced or unreviewed mechanics. See the staged build log.

The [M04 missing-items log](../mechanical-restructure/m04-missing-items.md) accounts for all 421 unresolved feature identities, links the artwork backlog and carries forward the M03 dependencies. Twenty-six rows name a reviewed next action. The rest preserve a pinned RAW review task.

Fire Bolt still requires verified spatial and target/object eligibility. Mage Hand needs verified targeting and a durable effect lifecycle. Live remains v0.0.61.

## Mechanical SQL and Godot restructure

See the [source audit and master stages](../mechanical-restructure/README.md). v0.0.61 shipped the first twelve mechanical parameter records. The future work covers standardised executable data and major execution-path changes. The [M01 package](../mechanical-restructure/01-contract.md#delivered-for-review) contains the inventory, executable contract, dry examples and gates. M01 was accepted and M02 is complete on its development branch. The [item icon contract](../mechanical-restructure/item-icons.md) defines SQL presentation lookup. The [M03 checkpoint](../mechanical-restructure/03-engine-slices.md#development-checkpoint) verifies the common potion and its atlas mapping. Fire Bolt and Mage Hand are blocked on verified context. M04 will map the remaining applicable items.

## Typed payments, verified Adventure brief and SQLite mechanics

The shared translator already returns the agreed payer, payee and exact denomination counts in `currency_transfer`. The Godot dispatcher now passes its own exact change authorization to the existing atomic transfer handler. The sender and eligible local recipient settle once under the durable request ID. Godot gets 2014 exchange values from SQLite and resolves the payment before narrating. The translator instructions and command profiles stay the same.

The next Adventure brief projects bounded public settlements from the preceding inbound reply alongside the current move. The brief also resolves written rule references from preceding commands in the same outbound move. These are verified results from the existing journal and SQLite, with no automatic Adventure DM round trip.

The shipped catalogue schema v2 adds executable parameter records for the existing ration, four healing potions, first-level self-target Cure Wounds and Healing Word, exchange rates, the NPC name pool, and selected level-one character traits and subclass data. Godot retains reusable execution, dice, validation and writes. Existing saves require no migration. Other mechanical rules and generation branches still use existing pinned data and Godot code or remain unsupported. See HANDOFF.md and TESTING.md.

## Combat turn briefing and player rolls

One scheduled actor per Combat DM move. Godot sends verified who, what and effect facts. A required player save or check pauses the saved turn for the Roll control. See HANDOFF.md and TESTING.md.

## SQLite command catalogue and turn handoff

The read-only bundled SQLite catalogue supplies translation fields and command-specific requirements. Godot sends verified results after normal ordered execution. See HANDOFF.md and TESTING.md.

## Shared translator simplification

One shared prompt, an applicable command list with command-specific fields in the Godot registry, and the last five verbatim messages ahead of current text. Godot routes mechanics and narration. See HANDOFF.md and TESTING.md.

## Purse payments and encounter recovery

All denominations are visible. Godot uses exact coins or 2014 exchange rates to settle authorized local payments and releases a rejected deferred debit safely. Encounter entry retains valid referenced actors and can recover a stuck lineup from known participants. See HANDOFF.md and TESTING.md.

## Menu navigation restructure

The opening screen, Start Quest, direct managers, campaign-draft character loop, Developer menu, API key link and display toggle are implemented using the existing screens and theme. Published as v0.0.55. See HANDOFF.md for the release evidence and TESTING.md for the pending owner checks.

## Portrait species audit

Four source-supported atlas labels corrected without moving art or changing the existing 500 tile references. See TESTING.md for scope and limitations.

Published 0.0.53 (manifest source 406c534a24a54bcec0b2ef9a672c2cbf49daf76c). The binding owner directive is in PROJECT_BRAIN.md. Review branch `fix/shared-adventure-translator` is based on coordination commit `fc10fee5d5c37ff0e8a8f22d8a9537e3b21ee1ad`.

## Active Combat workspace

Live v0.0.53 specifies one move per reply and uses the scheduled combatant. The shared inbound translator passes each attempted move to Godot for resolution. See HANDOFF.md.

Live v0.0.52 groups SQLite references by combatant, carries verified results through the NPC initiative chain and uses Player and DM labels across the game window. Backend details remain in Copy Turn Log. See HANDOFF.md.

Live v0.0.51 corrects unarmed and equipped attacks, Godot's turn scheduling, verified results in the Combat DM packet and the pursuit loop. See the latest section in HANDOFF.md for the implementation and TESTING.md for the evidence.

The v0.0.49 owner trace confirms that the encounter and Combat DM were active while the UI still looked like Adventure. Live v0.0.50 uses the original Combat art with live information and controls. Roll New adds a local draft to the selected lineup side. Only confirmation can save the actor and roll initiative. Victory, Withdraw and Death were rendered using the repository originals. The owner-supplied YOU vs THEM art now hosts the editable combatant rosters, with Add Participant and Roll New on each side. See HANDOFF.md and TESTING.md.

## Adventure return schema and DM brief size

Live 0.0.45 failed on the inbound schema for a first-turn ale offer. In v0.0.46, Gemini receives a shallow return envelope while Godot applies the existing typed and source-bound checks. Adventure gets a location briefing on first use or confirmed arrival, plus a brief recent history. Combat gets the opening briefing once and follows with the active turn and recent encounter context. The original narration is still relayed through inbound translation.

## Classified portrait grids

The five unchanged artwork blobs provide 500 classified portraits, with Grid 4 and 5 paths corrected. The workspace fits the selected image and shortens the frame for wider art. Character and NPC views preserve the selected image proportions. Explicit portraits take precedence and the manual crop remains available. The Adventure scene asks for a clear natural-language handover when a fight begins. Windows and live provider behavior are owner acceptance checks. See TESTING.md.

## Contextual gameplay and cartography

The shared translator receives up to five recent role-scoped exchanges in their original wording and separates them from the current player action and DM reply. Its Adventure geography reference lists fields and types without JSON Schema scaffolding. Adventure now supplies typed, source-bound payment, encounter, wait and map returns. The mapper uses a separate Gemini client and no transcript history. New campaign openings anchor a surrounding area at (0, 0). During gameplay, mapped geography is committed before a charted route can be used. The Adventure arrival prompt receives the saved location briefing. See TESTING.md.

## 0.0.42 owner testing — workspace and Gemini

The live screenshot shows a Gemini 503 status filling the gameplay response area. The owner also reported a 404. The 0.0.43 update keeps the saved turn pending for three 10-second resends on 404 or 5xx. Exhaustion presents a brief message with **Try again** beside the composer. The layout patch adjusts spacing and portrait fit within the approved workspace.

## Live owner testing — shared relay correction

The 0.0.41 trace showed the Adventure reply `{"continue":false,"discoveries":[],"operations":[],"story":[]}` blocking a turn despite requesting no mechanics. The translator also received prior prose copied from SQLite even though each provider call already starts fresh. The scoped relay branch removes that history, narrows schemas by reply role and keeps valid narration if the translation is unusable. A contextual shove follows the same relay to the active DM. The separate encounter-entry investigation remains open. See TESTING.md and [selected owner traces](../diagnostics/0.0.41/CODEX_REVIEW.md).

## Investigation and correction

- The campaign manager binds the production semantic controller with bind_ai. The workspace composer submits a journaled chat intent to that controller. The baseline interpreter supplies names for Godot's pinned SQL lookups and optionally invokes one of four direct operations. The Gemini schema and dispatch both enforce that narrow interface. Godot's completion branch then sends several already-settled chat operations back to the DM anyway.
- The baseline Adventure DM sends the geography, story and discovery envelopes itself, or requests mechanics and additional lookups. The adapter has no return translation stage. Its free-form death text guard can request a replacement passage.
- The branch keeps the same adapter, provider settings, registry, lookup code and settlement machinery. Source-tagged stages share the standing instruction. The player translation can select supported standalone operations, including an ordered sequence. Contextual or mixed input reaches Godot's packet builder with unchanged player text, written rules and verified outcomes. The Adventure DM receives a prose request without a JSON schema. The journal binds the exact reply and return attempt to the revision. No-op replies still go through return translation. Recovery retries that stage using saved prose.
- Translated world facts reuse the geography and story reconciliation transactions. A completed gift can transfer existing stock or use a narration-linked award container and existing guarded pickup. Player debits require a matching outbound consent command. Receipt identity, a persistent post-story cursor and the source event guard against replay. Repeat wording in a later, distinct response still depends on the translator recognizing it as historical unless the operation has a durable identity such as a registered quest reward.
- The baseline scripted map works if supplied valid world facts. Normal Adventure previously depended on the narrator generating that optional structured data. The sidebar minimum height of 230 px fell below the relative sketch draw threshold of 270 px, and a workspace refresh closed the expanded map. The branch feeds the same map projection from return translation, fits the relative sketch in the sidebar and refreshes the expanded view on a committed revision. Newly described places can be reported without map coordinates. Positioned paths still require established geometry.

## Combat DM integration

The owner-pinned Adventure checkpoint was `2e528fc2a176cd413794c66aecfa8cd52a67ccad`. The Combat review branch is `fix/shared-combat-dm`. The baseline already stored separate role settings, encounter-scoped histories, initiative, actions, victory and acknowledgement. Combat and aftermath still used DM-authored JSON. This branch moves both roles to the existing plain-prose adapter and return translator.

- Godot opens one combat conversation per encounter, with the current location, latest Adventure trigger, participants, equipment, capabilities, committed initiative and pinned combat rules. The existing scheduler controls the active actor and dispatches NPC turns. A player action still reaches the outbound translator. Standalone supported combat actions finish locally.
- The shared inbound translation accepts a source excerpt and one applicable scoped command or lookup per reply. The existing settlement/narration link records unchanged combat prose, using an internal no-effect observation as its anchor. The command, lookup and continuation are journaled. Godot verifies scope, resources and targets against the live encounter before execution. A continuation receives the committed result, and rolled damage uses saved roll and eligible saving-throw references. Opening and narrative-only replies translate to a no-op.
- After acknowledgement, Godot sends the factual result, known casualties, location, current adventurer state and relevant verified objectives to Adventure with its original guidance and bounded Adventure history. Encounter narration stays in its own history and the player log. The existing victory, loot and escape controls remain in use.

## Clipboard diagnostics

`fix/clipboard-turn-diagnostics` starts at the verified shared Combat checkpoint. Copy Log still uses the existing system-log export. Copy Chat uses the current transcript projection and displayed extras, with original player and DM wording and visible speaker labels. Copy Turn Log records a chronological, in-memory buffer for the current campaign controller. Every entry names both peers and includes observed order, request, turn, encounter and provider model when known. The Gemini transport exposes the actual JSON request body without headers. Return capture records the original text handed to gameplay, including malformed translator replies. The same SQLite bridge logs the SQL, bound values and results for the active campaign database, including the gameplay narration worker. Rule resolution from the pinned cache is captured at the Godot lookup stage.

The buffer retains up to 3,072 entries or 8 Mi characters, with a 128 Ki-character entry limit and explicit counts for eviction and clipping. Its scope is gameplay submissions that reach the controller and stages observed while it is active. Previous sessions, navigation-only background reads, raw HTTP response envelopes and the complete visual UI are outside it. The buffer is exported only through the explicit copy action. See TESTING.md for evidence and limits.

## Approved outcome art and portraits

`fix/approved-outcomes-portraits` adds an aspect-preserving artwork surface to Game Over, Victory/Recovered Loot and Retreat. Live controls sit over the approved button artwork. Live stats, choices and inventory rows replace mock data; the existing callbacks and SQLite mutations still drive the flow.

The repository contains 181 uploaded portrait assets, including 142 specific player combinations. Player selection checks race/class/gender first. NPC selection checks uploaded occupation or creature matches and known race. Known races use generic art when specific art is absent. The remaining player combinations include all gnome, tiefling and dragonborn class/gender variants and two halfling variants. No separate creature bestiary portraits or further ordinary-loot mockup were found.

Custom portrait paths take precedence. Generated NPCs persist the selected asset path. Existing NPCs resolve from stable stored fields without save migration. Add Portrait stages an editable source crop, with the live creator frame preview and unchanged source. On character save, unique files retain original bytes and the rendered PNG. Existing custom images and old save records remain usable.

## Remaining scope and evidence

See TESTING.md for actual executions. Live Gemini, native Windows, the owner's original map case and full legacy-fixture migration remain open. The existing engine has gaps in tactical movement, opportunity attacks, ranged/ammunition handling, contextual feature bonuses and full spell/component coverage. Combat uses established effect adjudication inputs and saved rolls. Fixed or bespoke damage without a verified roll and second-stage reactions have no new handler. No publication or version change.

## Historical implementation evidence (not current compliance)

### Implemented / partial before final directive

The release candidate adds DM-adjudicated travel on verified routes, including exact selection guards for map requests. The same packet loop refreshes local history on arrival, return, significant local changes and every 15 Adventure requests. Combat can end through adjudicated retreat or surrender using the same aftermath handoff. Exploration zero HP uses the existing death transitions, NPC archive and player recovery flow. Spell and damage effects can reference committed operation numbers so Godot derives damage totals and halves them on a verified save.

The corrective branch now keeps live location memory and separate Adventure and encounter histories. A DM action can request written rules and repeat verified mechanics before final narration. Standalone settlements and the existing work journal bind each step to a distinct request ID, actor and revision. The generic batch handles HP, temporary HP, conditions, effects, resource use, spell slots, ordinary ritual costs, item consumption and charges, currency and XP. Existing equipment, inventory transfer and story operations remain available. The automatic NPC scheduler advances after final narration, including bonus-only actions.

## Outstanding defects / validation

Windows owner acceptance covers upgrading from 0.0.38 and rollback with saved data intact, live Gemini spell resolution and retry, campaign reopen with NPC death persisted, independent DM prompts, automatic combat turns and Adventure aftermath, and the approved 1280×720 layout. Known coverage limits are priced or consumed casting components, triggered reactions and the full level-up choice workflow.

## Evidence and next step

Alpha 0.0.39 is live on godot through publication commit `a79339933b81c8be9e7e7bb97f38cd6c9646b587`. The public updater manifest pins source `34a157f48df66d8c1bf6ad177c88f92906d6f046`. Verified all 410 Git blobs, both served version stamps and the manifest at the updater URL. [Packaging run](https://github.com/mdavis00111-afk/1NFINITY-DnD-Updates/actions/runs/46247384653)

Linux validation and Windows acceptance are recorded in TESTING.md.

## Content profile checkpoint

Item 4: updated the existing three independently editable campaign audience profiles, retaining family/standard/mature IDs and custom guidance. Junior (12–14), Standard and Mature guidance is selected by campaign ID for both DM roles through the existing narrator builder. Old unedited defaults migrate on read; duplicate default guidance omitted. Provider safeguards unchanged. Source review only; native profile, settings migration and both-role packet tests pending. Item 3 NPC attitude redesign CANCELLED by owner. Composer padding integrated from 44afb0bc; native visual validation pending.

## 0.0.40 integration checkpoint
Owner authorized merge into godot and waived full regression suite for alpha owner testing. ChatGPT project lead owns integration and release preparation; no concurrent Codex edits authorized. Base godot 7b494ece84cc27b55c6826802da3da1428fac118; feature 7ddde52a3f04d866e04ae1a13a4834592fd847df. Scope: items 1, 2, 4, existing combat outcome fix, composer padding and release documentation. Item 3 cancelled. Essential syntax/dependency and updater manifest/hash checks remain pending; no new runtime tests claimed. Published updater remains 0.0.39 until release publication.

## 0.0.40 owner-testing publication
Manifest pins 62cd07a8e5cdd9ca8d86eac6fc1c05b6b4968732. Verified 14 changed Git blob IDs directly and 396 unchanged entries by complete Git comparison against verified 0.0.39 baseline; 410 unique paths, no discrepancies. Static dependency references and version stamps checked. Full regression waived by owner; native syntax/startup, SQLite runtime and Windows acceptance not executed. Publication via existing channel.json updater mechanism; packaging workflow not run.

## Inventory list layout
Owner requested main gameplay inventory grid become a list. ChatGPT lead, GitHub connector, base e804f4fa1ca1a18aefb9c62df822185897dcdc7e; scope game_workspace.gd and documentation. Single-column scrollable item buttons with icon, name, quantity and equipped marker; remove empty placeholders; preserve selection, filters and actions. Source change only; native visual acceptance pending. Published channel remains 0.0.40.
