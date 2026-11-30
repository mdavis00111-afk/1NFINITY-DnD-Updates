# Mechanical rebuild log

## Resume point

- Active branch `feature/mechanical-m04-equipment-icons`. Resume baseline `80175d9027f5844ad3b0425aa7c42e0f9ba5f56c` on GitHub. Its tree matches the pre-resume local checkpoint `2ebb65a29a2c17009c543a8b1a8259eabe77aaf5`.
- Follow the [master build list](README.md) in M01–M08 order and each stage's prescribed sequence. The active stage is [M04](04-equipment-and-rules.md), with the reviewed Step 3 core-rule batch closed and Step 4 next. Advance when the applicable gate is met.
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
