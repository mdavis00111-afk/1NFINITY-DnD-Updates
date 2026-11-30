# M01 executable catalogue and runtime contract

**Status** — Proposed for owner review before M02. The design uses one typed executor and one authoritative campaign state. The worked [records](examples.md) and [verification cases](verification.md) define the initial contract boundary.

## Physical storage and provenance

Use a separate read-only mechanical SQLite asset, proposed path `game/data/mechanics_catalogue.db`. It is keyed to the existing pinned written rules catalogue, creature-source revision and explicit attribution. Keep the written catalogue and Rules Browser stable. In-place replacement of `rules.db.gz` would couple the public reference cache, hard-coded digest/size, browsing tables and execution migration. The companion build can be validated and versioned independently, with one mechanical profile per active identity. Preserve the existing SQLite transport and updater transaction. Include the new asset in the future release's approved paths.

Author reviewable text records compiled deterministically to SQLite by a development tool. The manifest pins the compiler/schema/capability versions and input digests. Use stable sort order, canonical encoding and a reproducible build check. Godot only reads the generated immutable asset. A rule source key includes ruleset, source revision, category and ID. Record links may identify redistributable pinned written entries or metadata for a privately held reference. Only existing distribution-authorized text may be returned or packaged. When no distributable verified rule source exists, record the gap and gate public executable coverage. Keep the existing 2014 rules lineage and 2018 supplements. Record any source conflict and the accepted reading before a converter chooses values.

## SQL schema draft

This DDL describes a new read-only asset. `rule_source` stores original written RAW references and attribution. `record` stores explicit inputs, costs, restrictions and capabilities plus ordered rules and receipt selection through child rows. `mechanics-v1` caps and allowed expression shapes are part of the validator, above SQLite's JSON checks.

```sql
PRAGMA foreign_keys = ON;
PRAGMA user_version = 1;
CREATE TABLE bundle_meta (
  key TEXT PRIMARY KEY NOT NULL,
  value TEXT NOT NULL
) WITHOUT ROWID;
CREATE TABLE rule_source (
  source_key TEXT PRIMARY KEY NOT NULL,
  ruleset TEXT NOT NULL,
  source_revision TEXT NOT NULL,
  category TEXT NOT NULL,
  canonical_id TEXT NOT NULL,
  locator TEXT NOT NULL,
  distribution TEXT NOT NULL CHECK (distribution IN ('public-link','private-pointer')),
  UNIQUE (ruleset, source_revision, category, canonical_id)
) WITHOUT ROWID;
CREATE TABLE record (
  record_key TEXT PRIMARY KEY NOT NULL,
  ruleset TEXT NOT NULL,
  category TEXT NOT NULL,
  canonical_id TEXT NOT NULL,
  revision INTEGER NOT NULL CHECK (revision > 0),
  name TEXT NOT NULL,
  kind TEXT NOT NULL CHECK (kind IN ('action','generation','condition','modifier','reference')),
  coverage TEXT NOT NULL CHECK (coverage IN ('executable','contextual','blocked')),
  primary_raw_key TEXT NOT NULL REFERENCES rule_source(source_key),
  inputs_json TEXT NOT NULL CHECK (json_valid(inputs_json) AND json_type(inputs_json) = 'object'),
  requires_json TEXT NOT NULL CHECK (json_valid(requires_json) AND json_type(requires_json) = 'array'),
  capabilities_json TEXT NOT NULL CHECK (json_valid(capabilities_json) AND json_type(capabilities_json) = 'array'),
  active INTEGER NOT NULL CHECK (active IN (0,1)),
  UNIQUE (ruleset, category, canonical_id, revision)
) WITHOUT ROWID;
CREATE UNIQUE INDEX one_active_revision ON record(ruleset, category, canonical_id) WHERE active = 1;
CREATE TABLE record_rule (
  record_key TEXT NOT NULL REFERENCES record(record_key),
  source_key TEXT NOT NULL REFERENCES rule_source(source_key),
  PRIMARY KEY (record_key, source_key)
) WITHOUT ROWID;
CREATE TABLE operation (
  record_key TEXT NOT NULL REFERENCES record(record_key),
  ordinal INTEGER NOT NULL CHECK (ordinal > 0),
  opcode TEXT NOT NULL,
  opcode_version INTEGER NOT NULL CHECK (opcode_version > 0),
  params_json TEXT NOT NULL CHECK (json_valid(params_json) AND json_type(params_json) = 'object'),
  when_json TEXT NOT NULL DEFAULT 'true' CHECK (json_valid(when_json)),
  output_key TEXT,
  PRIMARY KEY (record_key, ordinal),
  UNIQUE (record_key, output_key)
) WITHOUT ROWID;
CREATE TABLE receipt_field (
  record_key TEXT NOT NULL REFERENCES record(record_key),
  field TEXT NOT NULL,
  selector_json TEXT NOT NULL CHECK (json_valid(selector_json) AND json_type(selector_json) = 'object'),
  visibility TEXT NOT NULL CHECK (visibility IN ('table','local')),
  PRIMARY KEY (record_key, field)
) WITHOUT ROWID;
```

Bundle metadata includes the ruleset, pinned source digests, schema, format and compiler versions. Source locators are resolved through the pinned reference adapter. A reference, a contextual advisory and an executable action have distinct coverage. A new route can bind only an active executable profile whose applicable capability and source revision match. A known unsupported condition returns a scoped reason. Keep the compatible legacy handler for unmigrated records with an explicit routing decision.

## Item presentation data

The [item icon contract](../item-icons.md#persistent-sql-fields) adds an independent `item_presentation` table with an explicit `icon_ref` keyed by canonical item identity and pinned catalogue revision. The GUI uses this lookup from inventory, equipped items and other item views. This table has no link to operation availability, mechanical receipts, translator schemas or the DM briefing. See the staged pilot, full mapping and missing-icon report requirements.

## Typed plan grammar

- Argument types are bounded integers in named units, boolean, enum, internal ID, canonical catalogue reference, dice specification, typed selection, or a length-bounded list of those. A selector derives actor, chosen target, position, inventory, level, modifier, budget or verified context from the bound snapshot. Literal enums/ranges and selector paths are declared per opcode.
- Allowed expressions use typed operands and a finite named operator set. V1 needs comparisons, boolean conjunction/negation, checked integer arithmetic, declared rounded division and ordered level thresholds. Reads bind command inputs, exact record constants, verified snapshot facts or earlier operation outputs. Validate bounds, numeric units, arity, opcode version, source ruleset and key uniqueness in the compiler and loader. No expression can access provider prose, arbitrary paths, SQL, scripts or external services.
- Operations execute by increasing ordinal against a staged projection. A predicate can guard an operation on a target type or earlier result. Skips are recorded with a reason. The plan validator must prove all required dependencies are available on reachable paths, or the consumer must use an explicit defined value for the missing branch. No back edges, recursion, fall-through to another profile or implicit defaults. Arrays and multi-target operations use an explicitly bounded cardinality and stable selection order. Initial hard limits are implementation safety limits, recorded and reviewable separately from RAW.
- The initial operation families are precondition, action/slot/item budget, dice, attack, save/check, damage/heal, place/expire persistent effect, and verified result field selection. Other stages supply feature modifiers, timer transitions, concentration, reaction windows, equipment, transfers and generation primitives. All mechanical attack, damage, saving throw, modifiers and action outcomes come from Godot. Generation writes a new instance only after its full required creation plan succeeds.
- Verify required facts before consuming or rolling whenever possible. Represent unknown range, cover or object facts as an explicit missing input, distinct from false. Only Godot or an authorized contextual ruling may establish missing facts. The translator can map that ruling to typed intent. Godot binds the fact to the target, scene, request, revision and its public evidence or recorded table decision. Facts have limited scope and expiry. A ruling may establish circumstances, such as the location of an object, within the rule's permitted domain. It cannot set calculated outcomes.
- An operation may ask for a typed participant decision. The contract recognizes `needs_fact`, `needs_decision`, `rejected`, `committed` and `replayed` semantics. M02 maps these to the existing controller/status envelope. Required decisions verify the audience, actor, decision kind and accepted option. A failure due to a missing rule or unknown prerequisite is distinct from an ordinary RAW miss or failed saving throw.

## Authority, transaction and recovery

1. Godot resolves a command in a revision-bound campaign snapshot. Dispatch is an allowlisted mapping from the registered command and its canonical subject to an approved profile. Validate actor scope, target, ownership, components, availability and costs using state and profile data. Freeze submitted accepted facts and profile revision in any durable continuation.
2. Stage costs and ordered effects in memory. A valid attack miss still spends its applicable action or resource. A preflight rejection does not spend. A supported mode that reaches a decision boundary saves the exact continuation, chosen or rolled prior values, projected operation cursor, required choice and expected state revision. No new effects are published during a pure pause. If RAW or scope requires an earlier independently committed command, retain that existing receipt and bind later work to its event and revision.
3. Commit a completed command's receipt, change set, costs and revision together through the existing transaction guards. Confirm by readback before exposing the result. Godot refreshes SQLite-backed UI and reads the new revision before moving to the next command. Reuse exact settled dice/results on duplicate request. A same-ID mismatch, stale continuation or foreign actor cannot rebase silently. Use stable command IDs bound to campaign, logical action and sequence, plus canonical argument equality. Approved restart cases must recover from acknowledged and unacknowledged commit using the same identity.
4. Retain old receipts and history in their existing layout. Provide a common read projection over standalone `gameplay_requests` outcomes and adopted `turn_receipts`. New verified fields include request and actor, original input link, profile and revision, execution status, rolls and selected dice, outcomes, state deltas and pinned rule references. SQL receipt selectors can choose only explicitly approved fields from the verified outcome model. Godot filters by visibility and scene context before brief or GUI. Provider output never populates a verified receipt.
5. M02 starts with a compatibility reader and no mandatory save rewrite. If the continued execution model needs durable records beyond the existing journal, introduce additive versioned data for decisions and effect instances only. Do not reinterpret existing actor snapshots, original effect/death records, equipment/inventory, currency, receipts, encounters, masters or portraits. Separate game package rollback from user save restoration. Existing pending jobs need a compatible reader or a safe recovery boundary.

## Source and application order

Shared translator provides requested action, actor/target references and choices. Godot routes and computes. For normal Adventure, Godot reads confirmed current and prior inbound results for the next live brief. Every actual DM reply is translated through the same ingress and ends with confirmed state and a wait. Combat schedules one actor at a time with the same executor, decision handling and result schema. Existing independent conversations, approved screens and diagnostics remain the presentation layer.
