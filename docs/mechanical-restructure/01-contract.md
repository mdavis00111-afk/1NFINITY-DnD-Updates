# M01 — Inventory and executable contract

**Depends on** this planning checkpoint. **Approval** required. **Workstream** architecture, source evidence and data design. Normal ChatGPT with Git access can own this stage. Use a workspace for a reproducible inventory of the binary SQLite assets.

## Build sequence

1. Establish the current live manifest, ruleset revision, official and batch sources, and actual Godot command registry. Create a checked-in inventory and coverage ledger format keyed by ruleset, source revision, category and canonical ID. Include spells, weapons, armour, ordinary and magical items, abilities, class and species/background features, conditions, core rules, generation and exceptions. Mark deterministic, contextual, missing source or unsupported. Track dependants and severity.
2. Specify the semantic command row as command with typed arguments, additional requirements with allowed sources, and special interpretation rules keyed by operation and scope. Document exact prompt order, historical messages as references and three passes in one request. Keep command arguments for requested action and inputs only. Include currency quote acceptance and duplicate acknowledgement fixtures.
3. Specify the executable schema and interpreter contract. A proposed shape is `record` keyed by ruleset/category/ID/revision with name, status and pinned RAW reference, `operation` keyed by record plus ordinal with a versioned operation and typed parameters, typed predicates/previous-result bindings, and an explicit receipt projection. Validate ordering, references, local typed variables, bounded selectors and branch destinations. Enumerate required capabilities, target selectors, action economy, costs, restrictions, required rolls, modifier/DC recipes, damage types, conditions, duration/concentration, changes and scaling. Support multiple ordered effects with hit/miss and save success/failure branches.
4. Write one dry structural example each for Fire Bolt, Potion of Healing, Mage Hand and Bandit. Include the relevant source IDs, expected inputs and receipt facts. Distinguish state the engine can verify from contextual facts the DM supplies. Establish what authorises and persists a table decision.
5. Decide physical storage and distribution. Evaluate the recommended separate, read-only mechanical SQLite asset keyed to the pinned written catalogue against updating the compressed rules database and checker. Keep a reproducible authoring source and compiler regardless of packaging. Define reference-only rows and the policy for missing or privately licensed sources.
6. Define the runtime contract for atomic command execution, sequential command receipt, decision pause and resume, result projection, versioning and old readers. Identify any data requiring additive save state. Agree where source lookup and deterministic mechanics begin and where DM judgement ends.

## Deliverables and gate

Deliver the record inventory, schema and examples, input/output contracts, save impact proposal, reproducible source identifiers, initial batch sizes and short decision log in Git. Review with the owner before M02. Report ambiguities about range, time, object effects, input authority or rules sourcing as decisions with blockers. Scope is contract and evidence. Runtime loaders, provider changes and release are outside this stage unless separately approved.


## Delivered for review

- [Source inventory](m01/inventory.md), [record ledger](m01/record-ledger.csv) and [command inventory](m01/command-inventory.csv)
- [Executable SQL and Godot contract](m01/contract.md) and [three-pass translator catalogue contract](m01/translator.md)
- [Four worked records](m01/examples.md), [verification fixtures and decision log](m01/verification.md)

M01 design and evidence are complete and await owner review. M02 awaits separate approval.
