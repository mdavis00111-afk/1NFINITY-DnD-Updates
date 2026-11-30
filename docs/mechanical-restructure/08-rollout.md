# M08 — Save migration, release and legacy retirement

**Depends on** applicable prior gates for the batch. Apply this gate to each proposed runtime release. **Approval** for the exact batch and publication. **Workstream** integration and packaging.

## Build sequence

1. Reconcile the coverage ledger and stable IDs against packaged SQL and the current active Godot registry. Require source provenance, migration status and evidence for each supported batch. Leave a known route in the existing engine until its replacement is accepted. Unsupported operations must surface their actual gap. Avoid two writers for the same command.
2. Verify read-only definitions affect new commands and approved upgrades. Existing serialized instances and receipts keep their original meaning. Use existing transactional migration guards, version markers and verification. Retain separate campaign and master-character stores, user portraits, schedules, saves, settings, history and action IDs. Preserve encountered state in saves from before and during a pending action. Resume old pending work against its compatible reader or stop safely and retain it for recovery.
3. Where new state requires additive migration, create and verify a consistent local backup, run on an isolated copy first, migrate transactionally and validate integrity, foreign keys and authoritative counts/identities. A failed validation leaves the old save intact. Define whether old binaries can read the newer state. If incompatible, document recovery using the verified legacy backup and account for gameplay after migration. Do not silently downgrade or drop state.
4. Follow the repo's build and packaging checks. Establish the agreed acceptance evidence for legacy open/save, custom portraits and equipment, GUI projections, offline mechanics, retries, Adventure and Combat, including the actual Windows SQLite transport where the stage scope calls for it. Separate scripted, native and owner observed evidence. Keep Gemini on hold.
5. Publish only with the documented approval. Coordinate a single publisher, update Git handoff and verify manifest, immutable source, approved new distribution paths, synchronized version stamps and downloaded hashes. Existing launcher/updater contract stays in force. Record a rollback procedure for assets plus state and a first owner playtest list.
6. Retire verified redundant code or data in a separate scoped cleanup or a clearly named rollout batch. Check old opens, pending continuations, rules-browser links and receipt decoding before removal. Preserve source history in Git.

## Deliverables and gate

Save compatibility matrix, migration and recovery evidence, coverage ledger with remaining limitations, release checkpoint and updater verification when authorized. Report the exact tested versions and environment plus outstanding manual steps. Keep the master index, PROJECT_BRAIN.md, HANDOFF.md, ROADMAP.md and TESTING.md up to date.
