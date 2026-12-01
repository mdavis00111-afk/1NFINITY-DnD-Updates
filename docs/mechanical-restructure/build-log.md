# Mechanical rebuild log

## Resume point

- Active branch `feature/mechanical-m04-equipment-icons`. Resume baseline `80175d9027f5844ad3b0425aa7c42e0f9ba5f56c` on GitHub. Its tree matches the pre-resume local checkpoint `2ebb65a29a2c17009c543a8b1a8259eabe77aaf5`.
- Follow the [master build list](README.md) in M01–M08 order and each stage's prescribed sequence. The active stage is [M04](04-equipment-and-rules.md), with reviewed checkpoints for Steps 4–6. Artwork and verified missing-source gaps can carry forward. The remaining sourced or unreviewed mechanics control the M04 gate. Advance when the applicable gate is met.
- The owner lifted testing and validation limits. Use targeted checks for the staged rebuild and record their actual results. Complete-build routing and legacy retirement follow their assigned stages. The release channel remains v0.0.61.
- M03 carry-forward. Fire Bolt requires verified spatial and target facts including object eligibility. Mage Hand requires verified targeting and durable effect handling. Preserve these dependencies through M05 and M07.

## 2026-11-30 resume baseline

| Check | Result |
| --- | --- |
| GitHub branch comparison | Verified `80175d9` and matching source tree |
| `python -B design/tools/run_linux_smoke.py m04_parity noncombat world` | Passed on Godot 4.7.2 Linux with the disposable SQLite bridge |
| Remaining coverage | M04 Step 3 still has core families to author. Step 4 feature components, Step 5 parity and Step 6 art coverage remain open. The existing art report has 14 reviewed mappings across 608 source candidates. |

The coordination handoff records the exact GitHub ref after each checkpoint. For recovery, use that ref and this log to find the active batch, its validation and the next uncompleted map work.

## 2026-11-30 M04 Step 3 movement and rest checkpoint

- Authored `movement-and-position/1` for verified ground movement, difficult terrain and crawling, prone transitions, Dash and Disengage. The complete build supplies verified routes and commits the turn resources and stance changes.
- Authored `resting/2` for rest eligibility and HP/Hit Die recovery. Revision 1 remains available for historical references. Rest activity, prior benefit time, occupied resources and repeat requests settle through the complete build.
- Deterministic catalogue rebuild and 13 authoring checks passed. Godot 4.7.2 Linux import, M04 parity, noncombat, world, and gameplay passed with disposable SQLite.
- Resume with the remaining Step 3 consumable, class-resource and supply families. M04 Steps 4–6 and their gates remain open.

## 2026-11-30 M04 Step 3 consumable checkpoint

- Added pinned Healer's Kit and Antitoxin profiles to the companion catalogue. They project one use. The kit requires an available action and a living target at zero HP. Antitoxin describes an hour of advantage on saves against poison for eligible creature types.
- Executed the reproducible catalogue comparison, 13 authoring checks, Godot 4.7.2 Linux import and the focused M04 parity suite. All passed, including empty-item, missing action, dead target and excluded creature type cases.
- Resume M04 Step 3 with daily supply rules and remaining resource and consumable families. The complete build binds owned instance state and settles the debit. M05 owns the durable poison-saving-throw effect. Steps 4–6 remain open.


## 2026-11-30 M04 Step 3 closeout

- Compiled daily food and water from `the-environment/1`, including full-food reset, half-day starvation tracking, hot-weather water requirements, the Constitution save boundary and exhaustion increments.
- Compiled `lay-on-hands/2` for verified touch, target eligibility, exact healing or distinct poison/disease cures, the shared resource pool and long-rest replenishment. The original revision remains available.
- Compiled `movement/2` for forced-march hours and fast-pace passive Perception, and `actions-in-combat/1` for the ordinary object interaction versus action budget.
- Reviewed Step 3 families now cover supplies, healing, class resources, rests, trained checks, movement, interaction, exchange and the reviewed magic item charge and attunement cases. Other canonical records remain tracked by their stated coverage. Durable effects, scheduled decisions and authoritative turn settlement follow the prescribed later-stage gates.
- Deterministic database comparison, SQLite integrity and foreign-key checks, 14 authoring checks and isolated Godot 4.7.2 Linux import, M04 parity, noncombat, world and gameplay all passed.
- Next map work is M04 Step 4 features. This checkpoint closes the reviewed Step 3 rule-authoring batch. The M04 stage gate remains open. The live updater remains v0.0.61.

## 2026-12-01 M04 Step 4 feature checkpoint

- Added sourced projections for Paladin and Ranger Defense, Jack of All Trades, Remarkable Athlete, three movement traits/features, five proficiency-grant traits and Grappler.
- Updated the feature ledger with 21 supported components, 153 reference-only entries and 429 missing mechanics. Background identities and narrative features remain contextual. Grappler and Monk movement declare the verified state they need for later integration.
- Deterministic rebuild and 14 authoring checks passed. The Godot 4.7.2 Linux parity and noncombat rerun passed after removing a duplicate fixture variable.
- Continue Step 5 for the compiled and classified scope. The completeness gate still records missing feature mechanics.

## 2026-12-01 M04 Step 5 coverage checkpoint

- Added repeatable checks that reconcile every compiled revision and coverage value with the parity matrix, and every pinned ability, trait, proficiency, background, feat, class, subclass and feature identity with the feature ledger. Duplicate identities fail the checks.
- All 16 authoring checks passed. The approved rules and typed projection contract define expected behavior. The source inventory identifies inputs and cases. Existing noncombat replay and rejection evidence remains recorded separately from complete-build settlement.
- Proceed with the Step 6 artwork sweep. Unmigrated feature records and complete-build validation remain explicit.


## 2026-12-01 M04 Step 6 artwork checkpoint

- Added 50 explicit canonical matches from the inspected existing atlas, theme glyphs and approved Backpack artwork. The same SQL presentation lookup resolves all 64 mapped identities.
- Regenerated the 608-candidate report. It records 64 reviewed mappings, 536 unmapped candidates and eight unsuitable candidates, with zero excluded, empty or invalid references. The remaining applicability and artwork gaps keep Step 6 open.
- Deterministic catalogue and icon report comparisons, SQLite integrity and foreign keys, and all 16 authoring checks passed. Godot 4.7.2 Linux imported the disposable project and passed M04 parity, noncombat, world, gameplay, character and layout. The parity fixture loaded every mapped texture.
- Resume M04 with the unresolved feature and artwork ledgers. The M04 stage gate and later stages remain open. The live updater stays at v0.0.61.


## 2026-12-01 M04 gate clarification and sourced feature batch

- The owner approved carrying missing and unsuitable artwork forward. Keep all 544 outstanding candidates in the existing artwork report. No source identity was excluded to clear the stage gate.
- A verified missing-source mechanic can carry forward with its gap recorded. The feature ledger still has 421 missing mechanics after this batch. The pinned inventory contains descriptions for these records, so their individual source sufficiency and dependencies still need review. Several exact M05–M07 dependencies are recorded.
- Compiled eight sourced projections for Archery and Dueling, plus Dwarven Resilience, Hellish Resistance and Brave. Authoring and focused Godot parity and noncombat checks passed.
- Resume the remaining Step 4 source-backed review and implementation. The art backlog does not gate that work. The live updater remains v0.0.61.


## 2026-12-01 M04 backfill inventory

- The [missing-items log](m04-missing-items.md) links the complete 421-record mechanics inventory, the 544 outstanding artwork candidates and the two M03 dependencies. The mechanics inventory records 26 specific follow-ups and 395 pinned records still requiring individual RAW review.
- The source audit found descriptions for all 421 records. It established inventory and source identity for the backlog. Review and implementation remain explicit by record.
- The deterministic missing-mechanics report was compared with the checked-in CSV. Coverage checks verify exact identity, source revision and uniqueness. The live updater remains at v0.0.61.


## 2026-12-01 M05 start

- The owner authorized M05 inventory on `feature/mechanical-m05-spells-effects` from verified M04 checkpoint `fdc70368d296664a876239f1734ad013cca07e07`. M04 backfill stays on its own branch.
- The pinned inventory accounts for 319 spells and 15 conditions. Source metadata identifies casting, materials, rituals, scaling and outcome requirements without assigning executable coverage.
- Deterministic report comparison, exact source identity check and all 18 authoring checks passed. Next is the common-executor migration of the verified first-level healing slice. Fire Bolt and Mage Hand remain explicitly gated.


## 2026-12-01 M05 Step 1 first-level healing

- On `feature/mechanical-m05-spells-effects`, based on `0ac155a6da61360319237ccccc9d00c5efc2577c`, authored `spells/cure-wounds/1` and `spells/healing-word/1`. Each plan stages its slot cost, evaluates verified dice including the existing Life domain bonus, and caps recovery at maximum HP.
- Bound both established casting routes to the shared executor and retained the store's action, ownership, revision and replay authority. The record audit keeps M04 and M05 rows distinct.
- The deterministic catalogue comparison, SQLite integrity and foreign keys, 19 authoring checks and Godot 4.7.2 Linux import, noncombat, M04 parity and complete-gameplay suites passed. The isolated fixture verified Adventure Cure Wounds and Combat Healing Word with exact replay.
- Resume M05 Step 2 with the mapped shared attack and saving-throw primitives. Fire Bolt and Mage Hand remain gated by their verified context and lifecycle prerequisites. The live updater remains v0.0.61.

## 2026-12-01 M05 Step 2 shared spell calculations

- Based on GitHub checkpoint `3be38e06f6d6e69a4dd4ff32ae0a6b9a249581a2`. Compiled four reviewed rule records and added shared selection, dice, attack, save and damage projections. Fire Bolt, Burning Hands and Sacred Flame supply pinned damage expressions. This batch adds zero executable spell casts.
- All 20 authoring checks passed, including rejection of altered scaling. The catalogue builds deterministically. SQLite integrity is `ok` with no foreign-key violations. Godot 4.7.2 Linux passed import, spell math, noncombat, M04 parity and complete-gameplay using the disposable SQLite harness.
- Continue M05 Step 3 with durable conditions, concentration and effect clocks. Fire Bolt and Mage Hand retain their existing dependencies. Live updater v0.0.61 and the provider hold remain in effect.

## 2026-12-01 M05 Step 3 effect storage foundation

- Based on verified GitHub checkpoint `313eac2b62cf1f5f41f5645cb3d1c673c6f972eb`. Added a staged additive SQLite schema for instance identity, target membership, conditions, concentration and world/initiative expiry. Bumped the shared spell numbers record to revision 2 for the damage-triggered Constitution save threshold.
- Rebuilt the catalogue deterministically and passed all 20 authoring checks plus SQL integrity and foreign-key checks. Godot 4.7.2 Linux disposable import and all five suites passed, including persisted isolation and duplicate-expiry checks. The staged storage fixture uses its own database.
- Continue Step 3 with authoritative boundary integration, condition limitations, reviewed repeat-save triggers, rest, skipped-actor and encounter exit cleanup. Step 4 binds shared decision continuations. Fire Bolt and Mage Hand retain their context dependencies. Live updater v0.0.61.

## 2026-12-01 M05 Step 3 repeat saves and boundary contract

- Based on `70cec9ff89e2dfa5f7a0a7b0fca25c67c9421edb`. Persisted exact repeat-save source, target, phase, ability and DC. The M05 map records the authoritative clock, stacking and cleanup boundaries. Step 4 consumes the resulting decision candidates, and the later scheduler binds live turn boundaries.
- The additive schema upgrade preserves an existing effect. Five isolated Godot Linux suites and import passed. All 20 authoring checks passed and the catalogue is deterministic.
- Continue the M05 decision contract. Reviewed spells and condition families must bind their exact rules. Fire Bolt and Mage Hand retain their incomplete casting records. The live updater remains v0.0.61.

## 2026-12-01 M05 Step 4 durable decision windows

- Based on `cf62c069eb997fbd40fcdae9f93a07a633735354`. Added the versioned campaign SQLite decision store and guarded settlement statements. The persisted rows bind stable requests, command ordinals, trigger windows, actors, remaining work and action budgets.
- Verified Godot 4.7.2 Linux import and six suites. The decision fixture reopened in separate processes before and after resolution. It verified eligibility, rollback, one settlement, replay and SQLite integrity. The mechanical bundle rebuilt byte for byte and all 20 authoring checks passed.
- M05 Step 5 is the reviewed spell and condition family authoring gate. Live scheduling uses this contract in M07. The live updater remains v0.0.61.

## 2026-12-01 M05 Step 5 visible-creature cantrip batch

- Based on `203f95cf05a0161fba852d7d60851a49965a3c3b`. Compiled the reviewed Sacred Flame and Poison Spray family and added the shared cost, target, save and damage projection. The compiler checks range, components, action timing, zero-slot cost, save, cover exception and scaling against the pinned sources.
- Passed deterministic compilation, SQLite integrity and foreign keys, all 21 authoring checks and six isolated Godot 4.7.2 Linux suites after import.
- Continue the reviewed spell and condition families. Four spell records now have scoped executable plans. Fire Bolt and Mage Hand remain blocked. M05 completion and M06–M08 remain ahead. Live updater v0.0.61.

## 2026-12-01 M05 Step 5 active condition consequences

- Based on `acd26246dad7da534596d53b29f80a14c969f001`. Added nine pinned condition projections and fixture coverage for sensory failures, stacking, attack distance and cumulative exhaustion. Application, expiry and command settlement remain separate contracts.
- The catalogue rebuilt byte for byte. SQL integrity and foreign keys, 22 authoring checks and six Godot 4.7.2 Linux suites passed.
- The owner authorized completing the remaining build and publishing after the documented gates. Continue M05 Step 5 before M06–M08. Live updater v0.0.61 and the live Gemini hold remain in effect.

## 2026-12-01 M05 Step 5 condition sources and entry consequences

- Based on `b91232b09fb5758db8fcee503c38658f5191ffe2`. Added six scoped profiles and the effect-source lookup. All 15 pinned condition identities now have scoped projections. The ledger identifies entry, cleanup and verified-context requirements.
- Deterministic compilation, SQL integrity and foreign keys, 22 authoring checks and six Godot Linux suites passed. An additional focused run verified surviving effect source identity after expiry.
- M05 still needs broader reviewed spell batches and production bindings. Fire Bolt requires verified range and creature or object eligibility. Mage Hand requires durable placement and the object lifecycle. M06–M08 and publication remain open. Live updater v0.0.61.

## 2026-12-01 M05 Step 5 condition-aware spell saves

- Based on `eb80aec519f89e3550e8c88b68da9952fb277164`. The shared executor now binds verified actor modifiers and active condition and exhaustion projections before the save decision or roll. Six Godot 4.7.2 Linux suites and 22 authoring tests passed. The catalogue remains deterministic.
- This is staged executor evidence. The remaining reviewed spell batches and authoritative caller bindings are open. M06–M08 and the live publication gate are pending.
