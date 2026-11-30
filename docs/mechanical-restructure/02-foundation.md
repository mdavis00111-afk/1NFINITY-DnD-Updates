# M02 — Catalogue loader and save compatibility

**Depends on** accepted M01 schema, packaging decision and migration contract. **Approval** required. **Workstream** Godot loading, reproducible data build and recovery. Needs SQLite and Godot workspace checks.

## Build sequence

1. Implement a reproducible build path from reviewed record sources to versioned read-only SQLite. Pin ruleset and RAW revision, enforce identity, type, allowed operations, reference and branch checks, validate target and reply fields, and fail with record/category diagnostics. Keep runtime on the existing SQLite bridge. Any development tooling stays out of runtime.
2. Load the matching mechanical catalogue once per revision and look up by stable ID. Reuse official catalogue lookups for written RAW. Preserve the pinned legacy read path during migration. Verify bundled hashes, loader schema and update staging. Assign migrated status per record and make unsupported mismatches observable in Copy Turn Log.
3. Define one verified receipt representation with raw dice, selected results, before/after changes, resource deltas and source/revision linkage. Adapt standalone and adopted receipt readers. Keep request and revision guards, result readback and replay. Define the verified fields SQL records may request for the DM projection.
4. Add storage only where needed for persistent execution snapshots, continuation IDs or effects. Follow existing World/Gameplay migration patterns. Use synthetic copies of legacy, current, mid-turn and damaged fixtures, including characters with custom portraits and campaign-specific equipment. Make migration additive and atomic where possible. Do not import private or user test data into Git.
5. Verify a restart after commit but before acknowledgement, stale revision, repeated command ID with identical or different arguments, failed migration and older pending journal. Existing IDs, revision meaning and ref bindings survive. Preserve seed-independent retry by reusing settled dice and the previous outcome.

## Deliverables and gate

Commit loader, schema and authoring validation, receipt adapter, migration strategy or actual narrowly scoped migration, and fixture evidence. Demonstrate read-only catalogue load and rejection of invalid records. Apply migration twice on a copy and compare readback. Document precise application rollback and backup behavior. Route gameplay only after M03. Use existing packager for any later approved distribution paths.


## Delivered development checkpoint

M02 is complete on `feature/mechanical-m02-foundation`, based on coordination commit `f9cc101b1950d38cd10ca35933d3c65297d6b484`. [TESTING.md](../../TESTING.md) records the executed checks. The [handoff](../../HANDOFF.md) records the scope and remaining gates. M03 and publication await authorization.

### Catalogue contract exercised

- The reviewed input is [design/mechanics/catalogue.json](../../design/mechanics/catalogue.json). [Schema](../../design/mechanics/schema.sql) follows the M01 tables. Use `python3 design/tools/build_mechanics_catalogue.py` to generate the database and digest, and `--check` to compare the shipped pair byte for byte with a clean rebuild. The tool was exercised with Python SQLite 3.53.1. `python3 -B design/mechanics/test_catalogue.py` tests compiler input and constraints.
- The companion currently has one written-rules reference, Standard Exchange Rates. It advertises zero executable gameplay records. Compiler-only fixtures exercise ordered dice and comparison opcodes, typed branches, and receipt selectors. Inputs are bounded, and outputs from conditional operations cannot be read unconditionally. The M03 compiler must add capability and opcode schemas for the first actual execution paths.
- [Godot catalogue loader](../../game/rules/mechanics_catalogue.gd) verifies the shipped digest and matches the pinned uncompressed written-rules database hash through the existing catalogue. It opens SQLite read-only and caches the validated bundle in-process. Lookups return the active or exact requested revision and report unknown or non-executable coverage to the existing trace when a campaign request context is supplied.
- [Receipt compatibility reader](../../game/turns/mechanical_receipt.gd) reads existing standalone and adopted settlements, with separate mechanical and settlement revisions. It exposes saved local dice, outcomes, effects, resource information and applicable reference IDs where the legacy payload supplies them. No new history fields are invented. The table selector permits only exact approved fields from verified public receipts. Standalone table projection currently covers explicit dice requests. Pending adopted work stays ineligible for table projection. M03 adds complete before/after and resource facts for the first migrated records.

### Existing saves and rollback

M02 introduces no campaign or character schema migration. It leaves the existing world and gameplay migrations, exact request checks, work journal, and authoritative actor/inventory snapshots in use. Fixtures applied the existing migration twice to a synthetic legacy campaign and rejected an unsupported-schema fixture byte-for-byte. There is no new user data to downgrade. If this foundation is packaged in a later approved batch, the existing updater can roll the game files back to the prior manifest without reverting user saves solely because of M02. If future stages add save state, their own rollback must document reader compatibility and use the verified pre-migration backup only when necessary. Existing migrations may themselves require restoring their own local backup and preserving any newer progress before doing so.

Future approved package paths are `data/mechanics_catalogue.db`, `data/mechanics_catalogue.sha256`, `rules/mechanics_catalogue.gd`, `turns/mechanical_receipt.gd` and `tests/mechanics_foundation_smoke.gd`, relative to game. Packager staging was exercised against a local disposable Git origin. The public channel stayed at v0.0.61. The game uses its existing Windows SQLite transport. This stage's native Godot execution used the disposable Linux test bridge. Windows transport runtime and M03 mechanics remain unverified.
