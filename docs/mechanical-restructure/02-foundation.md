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
