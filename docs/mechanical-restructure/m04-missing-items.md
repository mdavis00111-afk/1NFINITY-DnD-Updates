# M04 missing-items log

Use this log to resume backfill by canonical ID and pinned source revision.

| Backlog | Outstanding | Recorded disposition |
| --- | ---: | --- |
| [Mechanics](m04-missing-mechanics.csv) | 421 | 26 have a reviewed next action. The other 395 have a pinned description and still need individual RAW review. |
| [Artwork](m04-item-icon-coverage.csv) | 544 | 536 are unmapped and eight had unsuitable inspected artwork. The report also records 64 reviewed mappings. |
| M03 carry-forwards | 2 | Fire Bolt needs verified spatial and target facts, including object eligibility. Mage Hand needs verified targeting and a durable effect lifecycle. See the [M03 handoff](03-engine-slices.md#development-checkpoint). |

The mechanics inventory accounts for every `missing_mechanics` row in the [feature coverage ledger](m04-feature-coverage.csv). It distinguishes a known follow-up from a record that still requires RAW review. The source check found a pinned description for all 421 records. Description availability alone does not establish that all required rule details are present. No record in this sweep was classified as absent from the source.

For backfill, use the canonical ID and source revision, implement and verify the scoped rule, then update the coverage ledger and rebuild this report. Keep verified later-stage dependencies and exact missing-source evidence with the affected record. Artwork backfills update the existing artwork review and coverage reports. The approval to carry artwork and verified missing-source gaps forward is recorded in the [M04 map](04-equipment-and-rules.md#deliverables-and-gate).

Regenerate the mechanics inventory from the repository root.

```sh
python -B design/tools/report_m04_missing.py > docs/mechanical-restructure/m04-missing-mechanics.csv
```
