# M01 source and coverage inventory

GitHub dev baseline `26be76425753e124ccbcd75bc8c656b67d35c589`. Live v0.0.61 pins `02566080561eb054fb6d8b55e10d265fc3dce5dd`. The [record ledger](record-ledger.csv) contains every identified source row in the shipped reference SQLite and core creature batch, plus all mechanical profiles. Its identity is `(source, category, id)`. The source alias resolves to an immutable package revision, with the common ruleset `5e-2014-2018`. Rows from different sources can describe the same concept. Counts are source rows.

| Alias | Source and extraction | Source rows |
| --- | --- | ---: |
| `rules-r2` | Decompress `game/data/rules.db.gz`, read `catalog(category,id,payload)` sorted by category and ID. Metadata revision `srd51-2018-r2`. Equipment family comes from `equipment_category.index`. Compressed SHA-256 `f254039b82f0099050372e88152dd081eb37ccd8b5bc6b67e4fe19dbbf041918`. | 1,968 |
| `creature-001` | `game/data/2014/creature_core_batch_001.json` sorted by `index`. Gameplay reads it as revision `2014-creature-core-batch-001`. Family uses `record_kind`. SHA-256 `58983e3f509bdc3b4d44b13433ff5bee335ba5d04c6c10d5ab5a120c96cdfe8e`. | 27 |
| `translator-v2` | `game/data/translator_catalogue.db`, SQLite user version 2. Read `mechanical_profiles(category,id)` sorted by category and ID. SHA-256 `73d15f3a7a72a8c12e6be2d0d91f8eb31fc5e669f01fbdf2e48eba5b636d1430`. | 12 |

Reference rows include 319 spells, 407 features, 290 levels, 362 magic items, 15 conditions and 33 core rule sections. Equipment has 37 weapon, 13 armour, 125 adventuring-gear, 31 tool and 40 mounts/vehicle records. Ability, skill, trait, ancestry, class, subclass, background, feat and other indexed categories remain enumerable in the ledger. The older `game/data/2014/INDEX.json` reports revision `srd51-2018-r1`. Use the pinned SQLite revision for canonical written rule links. The 27 creature rows explicitly identify incomplete combat coverage.

## Disposition and later builds

- `reference-input` covers ability-score, equipment-category, language, proficiency, skill and weapon-property definitions needed as references or selector inputs. This classification leaves associated mechanics in scope.
- `needs-review` is an inventory baseline. Review the actual record and existing handler before marking executable, contextual-only, source gap or unsupported.
- `legacy-parameters` identifies current v0.0.61 parameter records. They do not count toward new executor coverage. `M03-legacy` identifies the common potion's currently handled reference record.
- `partial-source` and `M06-source-gap` identify incomplete creature templates. `M03-gap` identifies Fire Bolt and Mage Hand pending the new executor and required verified inputs.
- Later batches add separate columns or an evidence overlay for target disposition, capability owner, blocking prerequisite, severity, source link, profile revision, evidence commit and result. Severity P0 blocks release safety or a required slice, P1 blocks approved record parity, P2 covers later coverage. An unsupported row remains in the denominator until the owner explicitly classifies it as contextual/reference-only or moves it out of the agreed release batch.

Proposed first batches after contract acceptance: M02 validates a minimal reference/control fixture with zero gameplay routes switched. M03 targets three canonical records. M04 first batch covers unarmed plus up to five common weapons, two armours and one shield. M05 first batch migrates the two existing healing profiles and exercises one approved saving-throw and one concentration profile with sourced records. M06 pilots one Bandit and one existing level-one class creation path. These are initial review batches. The full ledgers remain the migration scope.

## Command registry inventory

The [command inventory](command-inventory.csv) compares `command_profiles(field,kind,payload)` to `const TOOLS` in [tool_registry.gd](../../../game/gameplay/tool_registry.gd). 46 projected rows represent 37 unique registered commands. The registry defines 46 commands, including nine absent from this projection. Five response profiles are stored separately. No projected kind lacks a registry entry. Nine projected rows differ in argument keys. Most omit locally bound fields like `source_event_id` and `generation_key`. `encounter_start` supplies an additional proposed `allied_ids` field to review before execution. Each difference needs explicit projection-to-execution mapping. A registry-only command must be reviewed for appropriate local/source scope before any exposure change.
