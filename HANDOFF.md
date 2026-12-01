# Active development handoff

## M05 — spell and condition inventory

Codex Cloud Linux owns the M05 inventory on `feature/mechanical-m05-spells-effects` from `fdc70368d296664a876239f1734ad013cca07e07`. The generator, inventory, authoring fixture, M05 map notes and active handoff documents enumerate 319 spells and 15 conditions against pinned source. The report is deterministic and all 18 authoring checks passed. Next is the shared-executor transfer of the existing first-level healing slice. Fire Bolt and Mage Hand keep their M03 dependencies. The live updater remains v0.0.61.

The first-level self-target healing batch from `0ac155a6da61360319237ccccc9d00c5efc2577c` now uses ordered SQL plans and the shared executor. Changes cover catalogue, compiler, bundle/digest, executor, noncombat casting store, authoring and noncombat fixtures, healing coverage and active documentation. Verified Adventure Cure Wounds, Combat Healing Word, slot and bonus-action settlement, replay, and regression fixtures. Full casting and effects remain staged.

The M05 Step 2 shared executor adds verified target selection, caster attack modifier and save DC, cover, attack and saving throw outcomes, approved damage expressions, and per-target damage projection. The four shared rule records reference the pinned source. Godot verified Fire Bolt's character-level dice and Burning Hands' slot-level dice independently. The existing Fire Bolt and Mage Hand cast route dependencies remain open. Next is M05 Step 3 durable effects, concentration and clocks.

This batch is based on GitHub `3be38e06f6d6e69a4dd4ff32ae0a6b9a249581a2`. It updates `design/mechanics/catalogue.json`, `design/mechanics/test_catalogue.py`, `design/tools/build_mechanics_catalogue.py`, `design/tools/run_linux_smoke.py`, the catalogue database and checksum in `game/data/`, `game/rules/mechanical_executor.gd`, `game/tests/m05_spell_math_smoke.gd`, the M05 map and spell math ledger, the build log, and the active handoff and testing notes. All 20 authoring checks, deterministic compilation, SQLite checks, Godot import and four Linux suites passed.

The M05 Step 3 foundation persists effect identities, target memberships, condition projections, concentration replacement and explicit expiry boundaries in campaign SQLite. The shared spell rule projects a Constitution save DC per verified damage source. Godot Linux verified isolated storage, concentration replacement, save-target removal, duplicate expiry, and unrelated condition preservation.

Based on Step 2 GitHub checkpoint `313eac2b62cf1f5f41f5645cb3d1c673c6f972eb`. Files include `game/persistence/mechanical_effect_schema.sql`, `game/persistence/mechanical_effect_store.gd`, `game/tests/m05_effect_storage_smoke.gd`, the shared executor, catalogue/compiler and generated database/digest, smoke runner, coverage ledger and handoff documentation. Verified additive installation and reopening in the isolated fixture. The staged store requires a guarded settlement caller. Adventure and Combat production routing, reviewed spell families and decision continuations remain open.

M05 Step 3 now also retains repeat-save triggers per exact effect and target, supports a verified initiative phase lookup and preserves existing effect instances during schema upgrade. The clock and stacking contract in the M05 map supplies the scheduler and record authoring boundaries. Production turn integration depends on the later map stages.

Based on `70cec9ff89e2dfa5f7a0a7b0fca25c67c9421edb`. Changed repeat-save SQL, effect store, executor save bound, effect fixture, M05 map, build log and handoff documentation. Verified upgrade from schema 1, exact actor and phase lookup, and settled membership removal. The catalogue and all 20 authoring checks and five targeted Godot suites pass.

M05 Step 4 supplies durable decision windows for verified checks, saving throws, reactions and required choices. The staged store retains the actors, exact trigger window, effect IDs, remaining operations and action budget. A fresh Godot process recovered the pending window and replayed the settled result. Settlement rolls back together with a failed effect write. M07 owns live scheduling.

Based on `cf62c069eb997fbd40fcdae9f93a07a633735354`. Changed `game/persistence/mechanical_decision_schema.sql`, `game/persistence/mechanical_decision_store.gd`, `game/tests/m05_decision_smoke.gd`, the Linux smoke runner, M05 map and active docs. Godot Linux import and six suites passed. Catalogue deterministic check and all 20 authoring checks passed. The staged window API needs the M07 guarded scheduler. Fire Bolt and Mage Hand retain verified-context dependencies.

The first M05 Step 5 reviewed family compiles Sacred Flame and Poison Spray as one-action saving-throw cantrips with zero slot debit. The shared executor resolves verified range, visibility, casting components, saves, dice and target HP projections. The cantrip fixture uses supplied spatial facts. Production scheduling and broader spell and condition authoring remain open.

Based on `203f95cf05a0161fba852d7d60851a49965a3c3b`. Changed the catalogue, compiler, database and digest, shared executor, authoring and spell math fixtures, coverage ledger, M05 map and active handoff docs. Deterministic compilation, SQLite integrity, 21 authoring checks and six Godot Linux suites passed. Four active spell records are scoped executable and two are blocked. Continue reviewed spell and condition families before the M05 gate.

The latest M05 Step 5 batch compiles nine scoped condition projections, covering eight conditions and cumulative 2014 exhaustion. They bind active condition IDs and verified sense, ability or distance facts. The condition records do not change production read or write paths. The owner authorized progressing through update of the live channel after the prescribed gates. Live Gemini stays on hold.

Based on `acd26246dad7da534596d53b29f80a14c969f001`. Changed the catalogue and compiler, generated database and digest, shared executor, authoring and spell-math fixtures, condition coverage, map, roadmap and handoff notes. Godot Linux import and six focused suites passed. SQL integrity, foreign keys, deterministic build and 22 authoring checks passed.

M05 Step 5 now has scoped consequences for all 15 pinned conditions. Source-relative projection verifies the applicable charmer, fear visibility and voluntary approach. The effect store can recover each active condition's exact source. Unconscious and Petrified flag authoritative entry operations for the later settlement caller.

Based on `b91232b09fb5758db8fcee503c38658f5191ffe2`. Changed catalogue/compiler, generated DB/digest, active effect store, shared executor, spell-math and effect-storage fixtures, condition coverage and handoff. Broader spell execution and routing remain open.

The shared spell save context now derives advantage, disadvantage, automatic failure and the combined modifier from verified actor stats, scoped condition IDs and the 2014 exhaustion profile. This supplies the planned scheduler with the checks needed before it rolls or opens a decision. Based on `eb80aec519f89e3550e8c88b68da9952fb277164`. Changed the shared executor, spell-math fixture and handoff documentation.

## M04 — staged development and open gate

The [build log](docs/mechanical-restructure/build-log.md) records active checkpoints, verification and the recovery point after interruption.

Codex Cloud Linux owns M04 on `feature/mechanical-m04-equipment-icons`, recovered from `0a41c0c3f9783c6fd2c2f7f09ffdf7db61f5cc7f` and clean restart `3ffbeda8837b47c5708303467bf4652755d9fb36`. The owner approved all six steps in build-map order and authorized source authoring and catalogue compilation. The owner restored Godot testing and validation while keeping the staged sequence binding. The M03 contract and save compatibility apply. M05 follows only after M04 meets its gate. M06–M08, the live updater and live Gemini are outside this checkpoint.

Step 1 routes equip, quick equip, swap and unequip projections through `rule-sections/wearing-and-wielding-items/1`. Existing owned-instance and physical eligibility checks, derived stats, SQL guards and replay remain with the store. A single shield don/doff in combat uses the existing action budget. Multi-action armour and ordinary draw/stow interactions require further handling from the prescribed weapon and interaction work. Ability-check resolution stops before settlement if its catalogue outcome is unavailable. Catalogue rebuild and SQLite integrity/foreign-key checks pass. Later batches add weapon profiles, core rules, feature components, parity and artwork evidence.

Step 2 weapon profile batch. The 37 ordinary weapons now compile as canonical weapon projections with pinned dice, grip, weapon categories, properties, range and throw range. Existing official melee attacks bind the equipped instance and catalogue revision, then use the projected damage and properties. The established attack and persistence routes remain. Ranged and thrown execution still require verified spatial and ammunition context, special weapons need dedicated execution, and carrying and handling parity are open. Existing compatible paths remain in service.

Base `a3434720572d34e5c161901a93f4fd5f043bbd46`. Changed catalogue, compiler, compiler fixtures, database/digest, gameplay session, shared executor and noncombat fixture, along with the brain, current-work, testing and handoff.

Step 3 core-rules batch. Rations use the shared owned-item debit and existing consumption interval. Second Wind and Lay on Hands bind catalogue healing and action-budget parameters. The current rest handler binds its minimum timing and long-rest interval, the existing travel handler derives duration from the pinned pace projection, and payment authority binds the canonical exchange rates without changing its transactional settlement. Current restrictions and reset behavior carry forward. Broader consumables, magic effects, attunement and interaction families remain open.

Base `3a275bcd436ab5f03200030df04ea561a18cdb39`. Changed catalogue, compiler, compiler fixtures, database/digest, noncombat store, shared executor, RAW mechanics, the foundation fixture and active documentation.

Step 4 feature batch. The gear projection binds pinned AC components for Barbarian and Monk Unarmored Defense, Draconic Resilience and the fighter Defense style. Trained checks bind the ordinary and expertise proficiency multipliers after verifying the saved character and skill. The feature ledger records supported components, references and unmigrated records. Durable effects and condition/trigger ordering remain with M05. Wider traits, feats and feature effects are still open.

Changed catalogue, compiler, database/digest, noncombat store, shared executor, RAW mechanics, feature coverage ledger and active documentation.

Step 5 parity evidence maps every authored mechanical record and revision to its route, fixtures and known limit. The independent M04 fixture checks all 13 armour/shield calculations, attack and DC projections, proficiency, class AC prerequisites and representative weapon profiles. A compiler-level pinned-data match does not establish full combat or equipment parity. Open families and their missing facts remain explicit in both ledgers.

Changed the M04 parity matrix, native parity fixture, Linux runner and active documentation.

Step 6 artwork batch. Existing SQL presentation identities now share one texture resolver across inventory, occupied slots, hands, equipment inspection, ordinary and Victory loot, and character creator/sheet item controls. The full corpus report scans 608 source candidates and tracks 14 visually reviewed mappings, 590 unmapped, three requiring art review and one unsuitable candidate. No exclusions have been established. Full artwork and mechanical parity gates are open. M05 has conditional approval and remains pending until M04 passes its gate.

Changed catalogue, SQL database/digest, compiler, icon reporter and review data, presentation resolver, workspace, interaction projection, character creator/sheet, noncombat and parity fixtures, icon coverage report and project documents.

Linux integration evidence and baseline reproduction are recorded in TESTING.md. The artwork/runtime checkpoint is `df9e6279c4d674434b5028c6947ca15547085e7b`. See the record and artwork ledgers for the remaining work before the M04 gate.

M04 ability modifier batch uses the pinned score-to-modifier rule for RAW checks and saving throws. Compiler, SQL bundle and parity fixtures were updated. Godot execution of fixtures is deferred. Continue remaining M04 work in build-map order.

M04 Step 1 has an ordinary draw/stow resource-cost projection backed by the Order of Combat and Actions in Combat records. It projects the free object interaction and any action cost from verified turn resources. No legacy turn routing was added. The armour change projection now pins the official 2014 Basic Rules equipment section as a supplemental public link. It projects armour duration, assisted removal and the shield action. The complete build supplies verified assistance, clocks and settlement. Godot fixtures remain deferred until the full build.

M04 Step 2 weapon context projection covers verified reach, ranged and thrown distance, finesse choice, proficiency, listed ammunition costs, loading limits, heavy weapons and lance handling. It returns costs and restrictions for complete-build settlement. The pinned strength rule now supplies carrying and push/drag/lift limits using verified effective size. The net profile supplies attack-count restriction and a sourced hit descriptor for eligible creatures. M05 owns durable restrained effects and their cleanup. Remaining weapon handling coverage stays open. Godot fixtures are authored and deferred.

M04 Step 3 extends the existing owned-consumable plan to greater, superior and supreme healing potions. Dice and modifiers are checked against pinned written rules. The family-level catalogue entry remains a rarity selector reference. The ring and cloak of protection now have sourced projections for AC and saves, gated on verified worn and attuned state. Action Surge now projects an extra action, tier usage and reset limits from the reviewed fighter feature. The attunement profile now projects initiation and ending conditions. Three pinned wands now supply reviewed charge limits, action cost and dawn recovery. The Magic Missiles wand projects its last-charge destruction check. Other core-rule families remain open.

M04 Step 3 adds pinned ground movement, rest recovery, Healer's Kit stabilization and Antitoxin descriptors with passing local Godot fixtures. The build log records the next map work and the complete-build settlement boundaries.

M04 Step 3 reviewed rule-authoring batch is closed. Daily food and water, Lay on Hands touch and cures, forced march, and ordinary object costs compile and pass targeted Godot fixtures. The next map work is Step 4 features. Complete-build effects and settlement remain with the prescribed later stages.

M04 Steps 4–6 reviewed batches are recorded in the build log. The verified feature projections and coverage checks pass. Reviewed icon mappings increased to 64. The ledgers retain 429 missing feature mechanics, 536 unmapped icon candidates and eight unsuitable candidates. M04 stays open.

The owner approved carrying artwork gaps and verified missing-source mechanics forward. The current feature ledger has 421 missing mechanics after adding sourced Archery, Dueling and three defensive traits. M04 remains active for sourced or unreviewed mechanics. See the staged build log.

The [M04 missing-items log](docs/mechanical-restructure/m04-missing-items.md) accounts for all 421 unresolved feature identities, links the artwork backlog and carries forward the M03 dependencies. Twenty-six rows name a reviewed next action. The rest preserve a pinned RAW review task.

Fire Bolt still requires verified spatial and target/object eligibility. Mage Hand needs verified targeting and a durable effect lifecycle. Live remains v0.0.61.

Changed files: PROJECT_BRAIN.md, HANDOFF.md, TESTING.md, docs/brain/current-work.md, docs/mechanical-restructure/04-equipment-and-rules.md, design/mechanics/catalogue.json, design/tools/build_mechanics_catalogue.py, game/data/mechanics_catalogue.db, game/data/mechanics_catalogue.sha256, game/persistence/noncombat_store.gd, game/rules/mechanical_executor.gd, game/turns/turn_resolver.gd and game/tests/noncombat_smoke.gd.

## M03 potion and item artwork checkpoint

Codex / workspace and GitHub connector. Scope approved for M03 on `feature/mechanical-m03-slices`, reconciling coordination base `21f65d6dff92119a0ab4d8d3af41e766898a1476` with the verified M02 foundation `1189399d70d2a2cd6702bc578e7fb2e9a175e524`. The owner confirmed use of the existing atlas. No ZIP dependency. [M03 evidence](docs/mechanical-restructure/03-engine-slices.md#development-checkpoint) covers the executable potion, GUI SQL mapping and reproducible report. Both spell slices still need typed, verified local facts. Mage Hand also needs durable effect lifecycle support. No release or live Gemini.

Runtime work covers `game/data/mechanics_catalogue.{db,sha256}`, `game/rules/{mechanics_catalogue,mechanical_executor}.gd`, `game/persistence/noncombat_store.gd`, `game/gameplay/{game_workspace,turn_context}.gd`, `game/turns/mechanical_receipt.gd` and existing fixture `game/tests/noncombat_smoke.gd`. Authoring and compare work is in `design/mechanics/` and `design/tools/{build_mechanics_catalogue,report_item_icons}.py`. See TESTING.md. M04 full mapping and publication await approval.

## Item icon mapping — staged requirements

The owner added [SQL item icon references and a missing-icon report](docs/mechanical-restructure/item-icons.md) before M03. M03 pilots the common Potion of Healing. M04 covers the full canonical item corpus and applicable views. Use the verified M02 development checkpoint below together with the current `godot` documentation. This update is planning only. M03, M04 and publication await their build approval.

## M02 mechanical foundation — complete on development branch

Codex / workspace and GitHub connector. Owner authorized M02 on `feature/mechanical-m02-foundation`, coordination base `f9cc101b1950d38cd10ca35933d3c65297d6b484`. [M02 delivery](https://github.com/mdavis00111-afk/1NFINITY-DnD-Updates/blob/1189399d70d2a2cd6702bc578e7fb2e9a175e524/docs/mechanical-restructure/02-foundation.md#delivered-development-checkpoint) covers deterministic SQLite build, immutable loader, legacy receipt projection and restart/replay evidence. Runtime changes are `game/data/mechanics_catalogue.{db,sha256}`, `game/rules/mechanics_catalogue.gd`, `game/turns/mechanical_receipt.gd` and the focused `game/tests/mechanics_foundation_smoke.gd`. Authoring and fixture scope is `design/mechanics/`, `design/tools/build_mechanics_catalogue.py` and `design/tools/run_linux_smoke.py`. The verified branch checkpoint is `1189399d70d2a2cd6702bc578e7fb2e9a175e524`. See [validation](https://github.com/mdavis00111-afk/1NFINITY-DnD-Updates/blob/1189399d70d2a2cd6702bc578e7fb2e9a175e524/TESTING.md). Existing save schemas, translators, gameplay routes and public updater are unchanged. M03 and publication require approval. Live Gemini remains on hold.

## Mechanical SQL and Godot restructure — M01 delivered for review

Codex / workspace and GitHub connector. Owner authorized M01 design and evidence only on `docs/mechanical-m01-contract` from `26be76425753e124ccbcd75bc8c656b67d35c589`. Live baseline v0.0.61. The [M01 package](docs/mechanical-restructure/01-contract.md#delivered-for-review) records the audited inventory, proposed mechanical SQLite and Godot contract, shared translator requirements, source gaps, four dry examples and fixtures. The [master list](docs/mechanical-restructure/README.md) records sequencing. Validate M01 with TESTING.md. Next, review the contract choices and explicitly authorize M02. No runtime ownership or release. Live Gemini remains on hold.

## Typed payments, verified Adventure brief and SQLite mechanics

Codex / workspace and GitHub connector. Coordination base `b01f2b89fda41b1acd63c9e9b108e597460d0b9d`, branch `fix/sqlite-mechanics-and-payments`. Implementation complete for the typed payment handoff, retained Adventure settlements and the existing mechanical/generation profiles documented in PROJECT_BRAIN.md. Remaining coverage includes broader spell effects, additional generation branches and owner Windows playtesting.

Runtime files are `game/data/translator_catalogue.db`, `game/gameplay/{complete_controller,semantic_adapter,semantic_controller,tool_registry,translator_command_sheet,turn_context}.gd`, `game/persistence/{actor_generation,noncombat_store}.gd` and `game/rules/character_rules.gd`. Uses existing assets and updater paths. See TESTING.md for build evidence. Published v0.0.61 at `6efaab5e96150f86a530c27f0ecafe6c62d05f67`. The scoped candidate is `838c28c753b314d495384c0a7dbbfd4924fe6e9b` and the updater pins stamped source `02566080561eb054fb6d8b55e10d265fc3dce5dd`. All 605 manifest entries, all 12 changed downloads and both version stamps were verified. Owner Windows playtesting is next. Live Gemini remains on hold.

## Combat turn briefing and player rolls

Codex / workspace and GitHub connector, base `d281c5396a667fece9836fc1c84167d0b8c656ac`, branch `fix/combat-turn-brief-and-roll`. The Combat DM uses a single scheduled actor and `who`, `what`, and `effect` facts from Godot's receipts. Inbound player checks and saves commit the NPC prose, journal an exact pending roll and wait for the Roll button. Confirmation reuses the request ID. The existing initiative scheduler moves to the next actor after resolution. The SQLite catalogue describes `roll_save` and `roll_check` for the shared translator. Published v0.0.60 at `871e012280697942113fb2f2ecd60468e2ea4f82`, pinned source `38bc0f377f9496de9586b20d8d0c785359c3543c`. Verified all 605 manifest entries and fourteen changed downloads. Windows and live-provider acceptance are pending. Live Gemini remains on hold.

## SQLite command catalogue and turn handoff

Codex / workspace and GitHub connector, base `43aacc9a320c1577fe723652d8104be3507ccbae`, branch `fix/sqlite-command-sheet`. The shipped `game/data/translator_catalogue.db` holds the translator-facing command entries and response profiles. The shared instruction asks for a second pass over required fields in the same request. History uses five messages per speaker. Successful normal command lists settle ahead of one DM handoff, with prior results and the final result verified from durable receipts. Agreed player currency transfers settle before narration. Published v0.0.59 at `73f9129d3dfc7cefc891088d9af326be3c3e187c`, pinned source `00c82dd429aacd3da7bbce5847f7be5c86cdc5b4`. Verified all 605 manifest entries and twelve changed downloads, including both new catalogue assets. Owner Windows and provider playtest remains pending. Live Gemini remains on hold.

## Shared translator simplification

Codex / workspace and GitHub connector, base `d27c10ee97452dc3903b4ab0e749bca65c920c59`, branch `fix/shared-translator-five-messages`. The shared instruction is direction-neutral. `tool_registry.gd` owns command-specific fields and currency reference guidance. The adapter sends that list and up to five verbatim messages ahead of the current text. Godot owns availability and routes mixed moves using the command's quoted source coverage. The candidate includes updated semantic fixtures. Published v0.0.58 at `f5ce9eb603f98e349d3b040c662d2b6f1daf9c81`, pinned source `67c6b4ee2046ce340b612a7058e4ec149fab0ad2`. Verified all 603 manifest entries and six changed downloads. Owner playtest pending. Live Gemini remains on hold.

## Purse payments and encounter recovery

Codex / workspace and GitHub connector. Base `372cebd790f9518981a4315256b67004d5e7ec12`, branch `fix/purse-and-encounter-recovery`. Source complete against coordination commit `79e633d9e6809b0bbb82d21f193b596fd95554d4`. Adventure and Combat show all five coin denominations. Verified local player payments use exact denominations first and make change at the bundled 2014 rates. Deterministic rejections finish without reattempting a debit. Adventure encounter review can recover already-saved lineups that reference missing new-NPC proposals and can normalize provider-generated fields before staging fresh proposals. Published v0.0.57 at `c6f0cb77670495ae0991dd941e8afe26f9352198`, pinned source `c700113b1203a0b306ffc3c0fa74d5015a6ace46`. Verified all 603 manifest entries and seven changed downloads. Owner playtest pending. Live Gemini remains on hold.

## Gemini content threshold label

Codex / workspace and GitHub connector. Base `50dd86c94e1d50a778021c02e208d8b5fd4a6662`, branch `fix/explicit-gemini-block-none`. The four existing threshold menus explicitly label `BLOCK_NONE (no category filter)`. The existing save and request path was verified locally. Published v0.0.56 at `35b1a925b3c91b749b45fb68d3e2bea607169257`, pinned source `21788f7fa53f899d0a217940cbae0b699435607a`. All 603 updater manifest entries and the three changed downloads were verified. Owner UI acceptance is pending. Live Gemini remains on hold.

## Menu navigation restructure

Codex takeover on `feature/menu-navigation-restructure` from `bcff1d2e2ceb5874086cdd8d0aeac734f85dd9d7`, with integration base `35dca58b9f9f9e0e07c2d9919e692e8228ade5e2`. The two existing manager commits are preserved. Runtime changes are `game/main.gd`, `game/campaigns/campaign_manager.gd`, `game/players/character_manager.gd` and `game/players/character_creator.gd`. Published v0.0.55 at `c1e1454ce65091c8f5f9b700e3410ff577b2b93f`, built from candidate `93c7b250fb61cb2a01e1bfdb4487559fb2beb3a2`. The public updater pins `5c5323ee97303eba87cfecca6a986e57d4334304`; all 603 manifest entries and six changed downloads were verified. [Packaging run](https://github.com/mdavis00111-afk/1NFINITY-DnD-Updates/actions/runs/46379551777) Owner next manually checks menu routes, campaign draft save/cancel, developer return paths and settings from gameplay. Build checks are in TESTING.md. Live Gemini remains on hold.

## Development chat kickoff

Codex / GitHub connector, base `3470d7090611623f55533f880b10597879da83cf`, branch `docs/owner-playtest-release-workflow`, documentation only. Use NEXT_CHAT.md for the current prompt. Discuss and agree the scope, then carry “build it” through edits, Git integration, the existing live updater and the written handoff in one turn. The owner playtests manually after publication. Automated gameplay and GUI tests are opt-in. Existing packaging and public updater checks still apply. The current updater manifest identifies v0.0.54. Live Gemini testing remains on hold. This checkpoint updates NEXT_CHAT.md, AGENTS.md, PROJECT_BRAIN.md, HANDOFF.md and TESTING.md.

## Portrait species audit — source verified

ChatGPT lead / GitHub connector, base `7071050e642b115245fb60751e2e3caa31a4431a`, branch `fix/portrait-species-audit`. Owner requested visual species label corrections. All five atlas originals were visually reviewed against the live catalogue, with local original PNG Git blob hashes matched to the pinned live tree. Four visually supported tag corrections: Grid 1 row 10 column 5 water genasi → ice-themed genasi (existing art-only label); Grid 4 row 5 column 9 human → elf ranger; Grid 5 row 1 column 5 human → elf paladin; Grid 5 row 7 column 4 human serving maid → elf adventurer (occupation uncertain). Rows/columns are one-based here. 22 individual class-specific halfling portraits and the generic halfling portrait use consistent stylized features; pointed ears alone do not establish elf ancestry. Nine generic race portraits and selected other player portraits were also inspected; no supported renames identified in that sample. Not an exhaustive visual check of the other 150+ individual portraits. All 500 tags parsed and matched the loader's existing species, gender and role syntax; sheet sizes, boundaries, positions and asset paths unchanged. No Godot executable available; native GUI acceptance not run. No changes to actors, class/race mechanics, or portrait matching code. Existing saved asset references remain valid.

Changed only `game/assets/portraits/grids/catalogue.json`, PROJECT_BRAIN.md, HANDOFF.md, TESTING.md and current-work notes. Static checks support a metadata-only release; native Godot owner acceptance outstanding. No new distribution paths. Verified candidate `dd0fe4fc0be1739a1c7143cb7a05428fde921835`; integrated into godot and requested approved metadata-only alpha v0.0.54 packaging. Publication must be confirmed from channel.json.

## One move per Combat DM reply

Published as v0.0.53. Public updater and changed downloads verified. The Windows and Gemini playtest is in NEXT_CHAT.md.

Codex Linux, `fix/combat-dm-turn-brief` from `c7b0819`. Combat's standing instructions define a turn-based 2014 D&D 5e encounter and put initiative and mechanical results at the table. The live brief gives the narrator one phase at a time. Entry stops before any action. A player brief covers the submitted move. An NPC brief narrates the previous result when present and describes one action for the scheduled NPC. A continuation stays on that same action. The return reports the final result and waits for the player. Custom Combat wording is retained under the table instructions. Exact legacy defaults load the new default.

Changes are limited to `game/campaigns/narrator_prompt.gd`, `game/gameplay/semantic_adapter.gd`, and assertions in the existing semantic smoke test. The shared inbound translator and Godot scheduler continue to handle the actual NPC prose and resolution. See TESTING.md.

## Live roster and player-facing dialogue

Published as v0.0.52. Public updater and changed downloads verified. The Windows and live Gemini checks are in NEXT_CHAT.md.

Codex on Linux, branch `fix/combat-roster-and-narration` from `40c62e2`. The shared translator sees a fresh, initiative-scoped roster from SQLite in both combat directions. Each participant exposes recorded item handles, weapon assignments, spell IDs and skill IDs. Adventure keeps its existing context and its inventory marks an incomplete list explicitly. The translator can reply with a short refusal before a mechanical action is submitted. The same Player and DM chat presentation applies in both roles. No actual narrator call is invented in diagnostics. Godot remains the authority for commands that reach execution.

The Combat DM sees the previous NPC's verified result and only the current initiative actor's next move. The final result is narrated when control returns to the player, and that reply also reaches the shared translator. The release changes `game/gameplay/{complete_controller,game_workspace,semantic_adapter,semantic_controller,turn_context}.gd` and the existing semantic smoke fixture. No new assets, saved-data migration, updater or rule changes. See TESTING.md for Linux, Windows and Gemini status.

## Combat turn correction

Published as v0.0.51. Public updater and changed downloads verified. The Windows and live Gemini playtest is in NEXT_CHAT.md.

Codex on Linux, branch `fix/combat-turn-resolution` from `d676a90`. Two owner traces show an ordinary insult or physical action can trigger combat. In the retained tail, an unarmed strike returned narrative only. NPC weapon attempts returned empty translations. Repeated waiting and hiding did not advance initiative. Two inbound attempts used `arguments` or `id` and `reason:encounter_end` instead of registered fields and a valid reason. The logs had dropped older entries, so they do not establish the cause of every earlier armed strike.

The shared attack command lets Godot select the equipped weapon or use an unarmed strike when none is equipped. An explicit strike choice still takes precedence. Godot checks the active actor, spends the action, rolls and updates HP in one settlement. A resolved move reaches Combat with the original player text and its verified result. Godot advances spent turns and refuses queued input during combat. An explicit wait through the turn can be narrated before advancing. A narrated escape with a valid return command uses the existing Withdraw screen and Adventure aftermath. The Combat DM receives the scene and initiative at entry. During a move it receives the original action, the named result and the applicable state changes from the saved records. The latest verified action can supply context. The request exposes a compact combatant list and up to five exchanges to the shared translator. The shared translator instructions stay brief and use the supplied catalogue. The user’s editable narrator settings and the Adventure route are preserved.

Changed sources are `game/gameplay/{complete_controller,semantic_adapter,semantic_controller,tool_registry,turn_context}.gd`, `game/persistence/{gameplay_session,noncombat_store}.gd`, `game/turns/combat_attack.gd` and the existing `game/tests/semantic_integration_smoke.gd`. No save migration or added AI service. Direct self-healing spells can select the existing spell source and slot locally. Spells outside the direct catalogue retain the existing contextual path. Windows and live Gemini acceptance are pending.

## Combat artwork and lineup checkpoint

Published as v0.0.50. The public updater and all changed downloads were verified. The owner can continue with the Windows playtest in NEXT_CHAT.md.

Codex on Linux, branch `fix/active-combat-panel`, based on `8766e4a`. The owner reported that v0.0.49 went back to the normal Adventure layout after accepting the lineup. The turn log records confirmed participants, committed initiative, a Combat DM opening and an NPC turn. The NPC had no recorded weapon for the narrated attack, and inbound translation produced no executable action.

The checkpoint mounts a dedicated full-screen Combat view while the encounter is active. The view uses the original Combat artwork from `docs/art/combat_interface_reference.png`, with live character, transcript, initiative, turn, encounter and roll information. The existing input, menu and controls move back to Adventure after combat. End Turn uses Godot's existing turn lifecycle. Each lineup side can roll a draft NPC locally. Confirmation writes the selected draft through the existing actor and initiative pipeline. Discarding the draft adds no actor to the campaign. The Combat DM is reminded to use recorded capabilities or pass. Victory and Withdraw use the original art without window chrome. Death retains its original art and uses the saved recovery destination.

Scope includes `game/gameplay/{complete_controller,game_workspace,semantic_adapter,semantic_controller,semantic_policy}.gd`, `game/themes/combat_outcomes/{active_combat,fight_lineup}.png`, `game/tests/semantic_integration_smoke.gd`, and this checkpoint's Markdown updates. Linux Godot 4.7.2 results are in TESTING.md.

The owner uploaded the YOU vs THEM PNG at `bc405e7`. The candidate corrects the duplicated filename extension without changing the image bytes. The original artwork is now the full lineup background, with the six sample characters replaced by live rosters. The Add Participant and confirmation controls use the matching regions of the artwork. Both sides scroll for larger fights. The two new game art paths are `themes/combat_outcomes/active_combat.png` and `themes/combat_outcomes/fight_lineup.png`. Windows and live Gemini acceptance are pending.

## Encounter lineup review

Published as v0.0.49. The public updater and changed downloads were verified. Owner next tests the screen and the live translator's suggested sides.

Branch `fix/encounter-lineup-review`, based on `b62181f`. The Adventure return translator proposes participant IDs with optional allied IDs using the current fight evidence and recent context. Known local party members are proposed as allies. Before rolls, the saved turn waits on the YOU vs THEM screen. The player stays on Your Side. Both columns show live portraits and names, with separate add and remove controls for established, disclosed local actors. Confirmation preserves sides for this encounter without changing permanent party membership. At least one enemy is required. Cancel fight keeps saved narration. Audit entries record confirmation or cancellation.

The editor binds to the current saved request and revision. On confirmation the controller stages the approved participants, preserves the existing actor-generation checks, and executes the existing initiative path. Legacy encounter proposals without allied IDs still use party membership as the initial suggestion.

## v0.0.47 descriptive NPC initiative recovery

Published v0.0.48. The public updater and changed downloads were verified. Owner next tests recovery of the existing Gisela fight on Windows.

Branch `fix/descriptive-npc-initiative`, based on `4c2b236`. The owner trace shows a valid inbound `encounter_start` with Talan and Gisela. Godot saved the DM's prose but deferred initiative failed because Gisela was a local story-only NPC with no Dexterity score. The earlier three turns were dialogue and offers with no applicable mechanical change.

Before an unsettled, source-bound Adventure encounter executes, Godot stages private Commoner baseline sheets for named descriptive NPCs in the disclosed local participant list. Existing canonical sheets and translator-proposed actor upgrades take precedence. The existing actor generator preserves the actor ID, portrait, and recorded coins and attitude. The fallback adds no items. The encounter gets a fresh request at the post-upgrade revision and initiative still comes from the existing roller. Retry handles an existing saved failed request without resending Adventure narration. This resolves missing initiative stats and leaves improvised weapons to existing combat coverage. Original Windows logs remain private.

## v0.0.46 missing inbound commands, mapper rejection and equipment modal

Branch `fix/live-json-and-equipment-modal`, based on `2b788d4`. The owner confirmed v0.0.46 installed and the previous folder remained. The private Turn Log shows four inbound HTTP 200 responses containing `{"operations":[{}]}`. The third followed a clear NPC strike attempt and an explicit fight announcement. Godot rejected the empty operation and recorded observation without a mechanical change. The second turn also shows a mapper HTTP 400 for excessive schema states. The Windows console records two conflicting exclusive equipment dialogs.

The adapter requests JSON output without a provider response schema for actionable inbound and mapping. The command catalogue, evidence, geographic fields and Godot validators still define accepted output. Combat opening and aftermath remain no-operation briefs. Hand selection hides its current window before showing slot selection from both equipment entry points. Published v0.0.47 at `01dd00d`. The updater manifest and changed downloads were verified. Windows and live Gemini are the remaining playtest checks. Original playtest logs stay private.

## Adventure first-turn rejection and concise DM briefs

Published v0.0.46 at `1243b7c` and verified the public updater and changed downloads. The next step is the owner Windows and live Gemini test. See NEXT_CHAT.md.

Branch `fix/adventure-inbound-provider-schema`, based on `2f02898` after live 0.0.45. Owner Windows trace recorded Gemini HTTP 400 before inbound translation of the first ale offer. Gemini reported too many constraint states. The failed turn retained the original DM reply, with no verified settlement. The adapter sends a shallow Adventure response schema and keeps the existing command catalogue and geography contract in the prompt. The controller's typed validation, receipt guards and SQLite remain in use. After updating to v0.0.46, Menu → Turn / Retry can resume the saved inbound stage.

The same branch now sends both uses of the translator the latest five completed exchanges, with original wording and a separate current source. Long packets drop the oldest complete exchange first. The Adventure inbound request includes a compact geography field list generated from the same shapes used by the mapper schema and removes repeated inventory definition references.

The historical 0.0.30 source split interpreter context from the verified DM packet, and 0.0.36 introduced the persistent SQLite worker. This change focuses on actual sent DM prompts. Adventure receives a first-location or arrival briefing and at most three recent exchanges, then concise local references on routine turns. Combat receives the entry circumstances, initiative and capabilities at entry, then the active combatant, verified results and at most two encounter exchanges. The Adventure aftermath retains a fuller Adventure recap to return to the original thread. Role histories are stored independently and replayed as excerpts on fresh Gemini requests. The owner’s source log is private and is not included in Git.

## Owner-authorized 0.0.45 playtest

Published on the live Godot updater channel at `6d658c6`, pinned source `886fee11de542486d44a98c811f9100ca65c4ff4`. The manifest and representative direct downloads were verified. The next step is the owner's Windows and live Gemini playtest. See NEXT_CHAT.md.

Integrated portrait checkpoint `3cd818b` from `fix/classified-portrait-grids`. The five original sheets retain their original blobs. The game distributes the five PNGs, the 500-entry catalogue and the grid loader. The in-game header can shorten to fit wider portraits. Character creator, character sheet and NPC cards fit the portrait without stretching or cover-cropping. The manual crop workflow still saves the selected crop and original separately. Adventure's scene prompt asks the DM to name the participants and pause when hostilities actually start. The existing translator, encounter validation, separate Combat history and verified Adventure aftermath handle the handover. The owner will test conversation, outdoors and mapping, and two ways to start a fight on Windows with live Gemini. See NEXT_CHAT.md and TESTING.md.

## Contextual gameplay and campaign cartography

Codex Cloud Linux continued from `4d22d38` on `fix/contextual-turns-cartography`. Runtime scope covers campaign opening and mapping, the existing semantic adapter/controller and policy, interaction projection, NPC transfer and generation, and the existing world store and geography reconciler. The candidate carries a contextual cartography fixture, adapted map/arrival and input reference assertions, and an attributed 2014 Guard core record. The live updater serves 0.0.44 at publication `9f607a9` from `e121a859288ac2f265a2aa3ff385e859eabb07e8`. Eleven Godot Linux checks passed. All 594 Git blob hashes and both served version stamps were verified. Windows and live Gemini remain owner acceptance checks. [Packaging run](https://github.com/mdavis00111-afk/1NFINITY-DnD-Updates/actions/runs/46335411241)

## Owner-authorized alpha 0.0.43

Codex Cloud Linux prepared `release/0.0.43-prepare` from the verified retry and workspace candidate `bb8cc2dcbb4ab6aa2762d6cbc7d031f0b719e780`. Six focused Godot Linux checks passed. See TESTING.md. The owner directed publication when requested updates are complete. The live updater serves 0.0.43 from `2e22d3d` and pins `23d77978cd679b0748bc20f7845efd09f27cecba`. The public manifest, all 594 Git blobs and both served version stamps were verified. Windows and live Gemini remain owner acceptance checks. [Packaging run](https://github.com/mdavis00111-afk/1NFINITY-DnD-Updates/actions/runs/46325511423)

## Alpha 0.0.42 workspace and Gemini follow-up

Codex Cloud Linux; reviewed base `36dc952`; branch `fix/gemini-retry-workspace-fit`. Scope is `semantic_adapter.gd`, `complete_controller.gd`, `game_workspace.gd`, and the semantic smoke fixture. The screenshot shows HTTP 503 and the owner also reported HTTP 404. The gameplay adapter retries both on the saved stage, and the workspace has a direct retry control. Local layout work is limited to the mounted gameplay workspace from the screenshot. See TESTING.md for evidence. Published version 0.0.42.

## Owner-authorized alpha 0.0.42

Codex Cloud Linux published the owner-approved live test from `643ea908c4ee98c8fefdd3ee12edef9e7154208f` on `release/0.0.42-prepare`, based on `0c7a13a`. It includes the reviewed concise narrator prompts, role-scoped schema fix and stateless relay, including contextual shove narration. The separate encounter-entry branch has no gameplay commits. The live updater serves 0.0.42 from `a37f656` and pins `f0ea469cfc45259f6d948edb583e2df604ffc3d3`. All nine Linux cases passed on the candidate. The public manifest and both served version stamps were verified. Next is owner acceptance on Windows and live Gemini. [Packaging run](https://github.com/mdavis00111-afk/1NFINITY-DnD-Updates/actions/runs/46323180746)

## Shared translator relay review

Codex Cloud Linux owns `fix/stateless-translator-relay`, based on current godot `0c7a13a` with concise narrator settings carried forward from `9638c7e`. Scope includes `complete_controller.gd`, `semantic_controller.gd`, `semantic_adapter.gd`, `tool_registry.gd`, `turn_context.gd`, `geography_reconciler.gd` and the semantic integration fixture. The branch contains the role-scoped schema correction, fresh translation requests, no-op fallbacks and unchanged narration when a map proposal is deferred. The owner confirmed that contextual actions such as shoving are expected to reach the active DM for narration. See TESTING.md for verification and outstanding acceptance. Published version 0.0.41.

## Live 0.0.41 owner playtest — held for independent Codex review

ChatGPT lead / GitHub connector; base `180012682fc1dd731acd991640db49824048d708`; documentation-only evidence handoff on godot. Read `docs/diagnostics/0.0.41/CODEX_REVIEW.md` and both trace extracts. Owner continues testing; Codex should independently diagnose and propose the smallest verified correction, not blindly apply ChatGPT's suggestions. Existing schema candidate and hostile-action branch are held. No gameplay edits, version bump, merge or publication authorized by this checkpoint. Published 0.0.41.

## Live 0.0.41 Adventure inbound schema defect — candidate held

ChatGPT lead / GitHub connector; base ff1468ea53bbfb44f5eccb0cb00cbdf4fdd9de50; branch `fix/adventure-inbound-schema-041`. Fresh campaign trace establishes that the Adventure translator was permitted to return `continue:false`, which the controller rejected as an unexpected field. Scope: role-specific inbound response schema, safe empty-field compatibility, focused shared-Adventure/Combat fixtures and documentation. Prior hostile-action branch held without code changes; no overlapping active implementation. Candidate `9f1411d09f9f5359c795bb7107fdcc92478222d1` on `fix/adventure-inbound-schema-041` implements role-scoped inbound response fields and typed empty-field compatibility. Regression fixtures added for the fresh trace envelope, mixed dialogue and Combat schema. Source/diff review complete; no native Godot available in connector environment. Native shared-adventure/shared-combat runs required; do not publish before validation. Owner can use Retry on 0.0.41 as a temporary recovery attempt. Published remains 0.0.41; hostile-action work remains held.

## Live 0.0.41 hostile-action defect — held

ChatGPT lead / GitHub connector. Base 2788eae72aa9104eee8298217ff0ce3f17cd1add; scoped branch `fix/live-hostile-entry-041`. Owner live trace: hostile action routed to an observation with no roll, punch rejected before narration, local NPCs descriptive-only. Scope: shared translator routing, source-bound Adventure encounter entry/promotion, Combat opening context and focused fixture; do not invent unarmed/shove mechanics or alter unrelated systems. No concurrent Codex assignment recorded. Native/live acceptance pending; do not publish incomplete work.

## Current task — final owner architecture correction

Codex Cloud Linux owns the concise narrator prompt review on `fix/concise-narrator-prompts` from live 0.0.41 documentation tip `2788eae`. Scope: narrator wording, audience line, compatibility tests and project notes. Ready for review at `9638c7e`. Profile, campaign, Adventure/map and Combat checks passed in Godot Linux with scripted provider replies. Live version is 0.0.41.

Tasks 3 and 4 are complete. Review branch `fix/approved-outcomes-portraits` checkpoint `5c6f4d5` includes the verified clipboard and Combat work. Codex Cloud Linux compared Game Over, Victory/Recovered Loot, Retreat and the crop editor at 1280×720. The owner-authorized 0.0.41 manifest is live from publication commit `eaacf38`, pins `24b55eec122adc696492b3fe6d4a034ddd29e829` and contains 594 verified blobs. The packaging run succeeded. See TESTING.md for the local evidence and pending Windows and live Gemini acceptance.

Ordered task 2 is ready for review on `fix/clipboard-turn-diagnostics` from verified Combat checkpoint `ab279e2df0742c13d4fcfebedf4430663515e2bc`. Code: `game_workspace.gd`, `main.gd`, `complete_controller.gd`, `semantic_controller.gd`, `semantic_adapter.gd`, `tool_registry.gd`, `turn_trace.gd`, `sqlite.gd`, `background_job.gd`, `gemini.gd` and `semantic_integration_smoke.gd`. Project records: PROJECT_BRAIN.md, HANDOFF.md, TESTING.md, NEXT_CHAT.md, ROADMAP.md and docs/brain/current-work.md. See TESTING.md for actual diagnostics, native Linux and regression evidence. Next: native Windows and live Gemini acceptance. Published version 0.0.40.

Codex Cloud Linux completed the Combat DM review branch `fix/shared-combat-dm`, based on owner-pinned Adventure commit `2e528fc2a176cd413794c66aecfa8cd52a67ccad`. Code and fixtures: `semantic_adapter.gd`, `semantic_controller.gd`, `complete_controller.gd`, `turn_context.gd`, `gameplay_session.gd`, `narrator_prompt.gd`, `semantic_integration_smoke.gd`. Project records: PROJECT_BRAIN.md, HANDOFF.md, TESTING.md, NEXT_CHAT.md, ROADMAP.md, docs/brain/architecture.md and docs/brain/current-work.md. Ready for review. Godot Linux tests and remaining live Gemini, native Windows and mechanics gaps are documented in TESTING.md. Published version 0.0.40.

Codex Cloud Linux completed the scoped review branch `fix/shared-adventure-translator` from `fc10fee5d5c37ff0e8a8f22d8a9537e3b21ee1ad`. Code scope: `semantic_adapter.gd`, `semantic_controller.gd`, `semantic_policy.gd`, `turn_context.gd`, `work_journal.gd`, `narrator_prompt.gd`, `gemini.gd`, `game_workspace.gd`, `map_canvas.gd`, `map_window.gd` and `semantic_integration_smoke.gd`. Project records: PROJECT_BRAIN.md, HANDOFF.md, docs/brain/current-work.md, NEXT_CHAT.md, ROADMAP.md and TESTING.md. Status: ready for review with the test evidence and open issues listed in TESTING.md. Next: live Gemini and Windows owner acceptance, then separately review Combat orchestration. Published channel remains 0.0.40.

Owner explicitly authorized documentation amendments on 30 November 2026. ChatGPT Project lead, GitHub connector; base f46970e5e7dbab71308fc33548ab188125543366; coordination branch godot; scope: PROJECT_BRAIN.md, docs/brain/architecture.md, AGENTS.md, HANDOFF.md, NEXT_CHAT.md, docs/brain/current-work.md, ROADMAP.md, TESTING.md only. This documentation checkpoint refines the final owner directive: one shared translator with a simple prompt and source-tagged outbound/inbound uses, direct Godot-only mechanical return path, and investigation-first correction by Codex. Flow and prompt intent are in docs/brain/architecture.md. No gameplay changes, version bump or publication. Next implementation owner: Codex/lead to be assigned under normal scoped-branch handoff; no overlapping code edits authorized by this checkpoint.

Published version 0.0.40 pins `62cd07a8e5cdd9ca8d86eac6fc1c05b6b4968732`. The review branch does not change its manifest, save schema, updater or release stamps. Scope and known gaps are documented in docs/brain/current-work.md.

## Task 2 — clipboard diagnostics review history

Codex Cloud Linux owns `fix/clipboard-turn-diagnostics` from verified Combat checkpoint `ab279e2df0742c13d4fcfebedf4430663515e2bc`. Task 1 passed the ordered `shared-combat` and gameplay runs before this task began. Final checkpoint `ee49ec471a829c815620fc4c5e998bd4cc26d87b` is pushed. Godot Linux diagnostics, menu, Adventure, Combat, map and escape regressions passed with scripted transport. Both new actions passed Linux/X11 clipboard round trips. See branch-local TESTING.md. Native Windows and live Gemini remain pending. Scope: in-game clipboard actions, read-only gameplay trace, focused tests and documentation. No overlap or release.

## Historical checkpoints — not active assignments

## Current checkpoint

Alpha 0.0.39 is live on godot through publication commit `a79339933b81c8be9e7e7bb97f38cd6c9646b587`. The public updater manifest pins source `34a157f48df66d8c1bf6ad177c88f92906d6f046`. Verified all 410 Git blobs, both served version stamps and the manifest at the updater URL. [Packaging run](https://github.com/mdavis00111-afk/1NFINITY-DnD-Updates/actions/runs/46247384653)

The corrective changes cover the gameplay semantic controller, adapter, policy, context and tool catalogue, the existing persistence and recovery services, DM prompt settings, and the semantic smoke fixture. All 14 Linux suites and eight focused semantic scenarios passed. The locally packaged 0.0.39 also passed the corrective scenario. Exact commands and evidence are in TESTING.md.

## Previous implementation

Ordered improvement 1 is complete on `feature/dm-authority-profiles`. Combat DM packets carry the committed initiative order and active combatant throughout the encounter. Godot resolves ties before new AI-led encounter entry, advances turns, and indicates whether the DM should choose an NPC action or adjudicate a player input. Godot Linux gameplay and corrective-build smoke tests passed. Files: semantic_adapter.gd, semantic_controller.gd, tool_registry.gd, gameplay_session.gd and semantic_integration_smoke.gd. Improvement 2 is complete. The standing Adventure prompt carries the owner’s exact world-authority rule and limits world proposals to facts disclosed by DM narration. World, campaign, and dm-map suites passed, including a player-declared landmark staying out of committed records. Files: narrator_prompt.gd, semantic_adapter.gd and semantic_integration_smoke.gd. Item 4 completed at source level. Item 4: updated the existing three independently editable campaign audience profiles, retaining family/standard/mature IDs and custom guidance. Junior (12–14), Standard and Mature guidance is selected by campaign ID for both DM roles through the existing narrator builder. Old unedited defaults migrate on read; duplicate default guidance omitted. Provider safeguards unchanged. Source review only; native profile, settings migration and both-role packet tests pending. Item 3 NPC attitude redesign CANCELLED by owner. Existing behavior retained.


ChatGPT Project lead owns item 4 after Codex interruption; Codex Cloud Linux previously owned the ordered DM authority, NPC attitude, and content-profile improvements on `feature/dm-authority-profiles`, based on live godot `21314184d55279b8999700e89b85299959c077eb` and carrying the tested combat outcome fix `f922fbb8`. Scope covers semantic packets, NPC creation and persistence, and prompt settings. In progress. Composer padding integrated from 44afb0bc; native visual validation pending.

Codex Cloud Linux completed and pushed `f922fbb8fd12ee79e94cb65b7dc077ecf7d437a0` on `fix/combat-outcome-controls`. Godot 4.7.2 Linux passed all 14 suites and focused Victory, Escape, loss, and Adventure aftermath controls with disposable saves. The separate background novelist audit passed. The fix is ready for review and native Windows acceptance. The updater serves published 0.0.39.

Windows owner acceptance covers upgrading from 0.0.38 and rollback with saved data intact, live Gemini spell resolution and retry, campaign reopen with NPC death persisted, independent DM prompts, automatic combat turns and Adventure aftermath, and the approved 1280×720 layout. Known coverage limits are priced or consumed casting components, triggered reactions and the full level-up choice workflow. Composer source patch carried into the feature candidate; no release yet.

## Other workstreams and regression boundaries
Performance overhaul historical feature/performance-overhaul checkpoint c3a0e3e24dc9eaf071dff7b81afea51c7e3f39d2; native code 2f304b6abb0dfeeccf9c80c831145a8a63b7cdea had Windows 13/14 and nine focused Linux scenarios passing; not current corrective evidence. Preserve pinned rules, persistent SQLite transport, background reads/settlement, retained panels/transcript, shared settings and targeted vital updates. Initial bind, remaining mechanical writes/reconciliation, revision-aware inventory/equipment/spell updates and owner performance acceptance remain review items. Do not revive obsolete feature branches without checking live ancestry.
Preserve compact Menu, character HUD, multiline composer Enter/Shift+Enter, manual dice, nine right tabs, persistent party, cached map preview and expanded map, full sheet/quest journal and draft guards. Preserve map committed revision boundary and fog/discovery; no GUI redesign in corrective work.
Historical processing stall showed saved reply on reopen; committed transcript refresh precedes deferred work, separate controller/commit/presentation status. Preserve provider deadlines, bounded recovery, exact boundary diagnostics and Copy log; verify on current source before claiming fixes. Cloud sync is separate from gameplay critical path.

## Historical evidence and coordination
Complete original handoff, all specialist checkpoints, source references, map/cartography, campaign, QA and release history remain in Git: godot 4311081cc77874f5c2349b55eeec749ba074c18e; corrective-ai-039 c7968d0623da3ecf0850a870f781c2439325bd48. Consult targeted historical sections for related work; old assignments/releases do not supersede current directive. Native Windows gameplay/visual acceptance by owner. No release or gameplay changes in consolidation.
Documentation consolidation complete; historical Action 1 superseded by the current task above.

## 0.0.40 integration checkpoint
Owner authorized merge into godot and waived full regression suite for alpha owner testing. ChatGPT project lead owns integration and release preparation; no concurrent Codex edits authorized. Base godot 7b494ece84cc27b55c6826802da3da1428fac118; feature 7ddde52a3f04d866e04ae1a13a4834592fd847df. Scope: items 1, 2, 4, existing combat outcome fix, composer padding and release documentation. Item 3 cancelled. Essential syntax/dependency and updater manifest/hash checks remain pending; no new runtime tests claimed. Published updater remains 0.0.39 until release publication.

0.0.40 source version prepared for owner testing. Full regression waived; essential release validation and publication pending. No new runtime tests claimed.

## 0.0.40 owner-testing publication
Manifest pins 62cd07a8e5cdd9ca8d86eac6fc1c05b6b4968732. Verified 14 changed Git blob IDs directly and 396 unchanged entries by complete Git comparison against verified 0.0.39 baseline; 410 unique paths, no discrepancies. Static dependency references and version stamps checked. Full regression waived by owner; native syntax/startup, SQLite runtime and Windows acceptance not executed. Publication via existing channel.json updater mechanism; packaging workflow not run.

## Inventory list layout
Owner requested main gameplay inventory grid become a list. ChatGPT lead, GitHub connector, base e804f4fa1ca1a18aefb9c62df822185897dcdc7e; scope game_workspace.gd and documentation. Single-column scrollable item buttons with icon, name, quantity and equipped marker; remove empty placeholders; preserve selection, filters and actions. Source change only; native visual acceptance pending. Published channel remains 0.0.40.
