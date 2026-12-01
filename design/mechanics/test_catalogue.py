"""Focused authoring checks, run with python3 -B design/mechanics/test_catalogue.py."""
import copy
import csv
import gzip
import json
from pathlib import Path
import runpy
import sqlite3
import sys
from tempfile import TemporaryDirectory
import unittest

BUILDER = runpy.run_path(str(Path(__file__).resolve().parents[1] / "tools/build_mechanics_catalogue.py"))
COMPILE = BUILDER["compile_catalogue"]
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
ICON_REPORT = runpy.run_path(str(Path(__file__).resolve().parents[1] / "tools/report_item_icons.py"))["issues"]


class AuthoringTests(unittest.TestCase):
    def setUp(self):
        self.work = TemporaryDirectory()
        self.addCleanup(self.work.cleanup)
        self.path = Path(self.work.name)
        self.fixture = json.loads((BUILDER["DESIGN"] / "catalogue.json").read_text())
        self.profile = self.fixture["records"][0]
        self.profile.update(kind="action", coverage="executable", receipt={"rolls": "table"}, operations=[
            {"ordinal": 1, "opcode": "roll_dice", "version": 1,
             "params": {"count": 2, "sides": 4, "modifier": 2}, "when": True, "output": "total"},
            {"ordinal": 2, "opcode": "at_least", "version": 1,
             "params": {"value": {"output": "total"}, "threshold": 4}, "when": True, "output": "success"},
            {"ordinal": 3, "opcode": "roll_dice", "version": 1,
             "params": {"count": 1, "sides": 6, "modifier": 0}, "when": {"output": "success"}, "output": "bonus"},
        ])

    def compile(self):
        source = self.path / "fixture.json"
        source.write_text(json.dumps(self.fixture), encoding="utf-8")
        target = self.path / "fixture.db"
        COMPILE(source, target)
        return target

    def test_m05_rejects_unreviewed_damage_scaling(self):
        plan = next(row for row in self.fixture["records"] if row["capabilities"] == ["spell-numbers"])
        plan["operations"][0]["params"]["damage_dice"]["fire-bolt"]["dice"]["5"] = "3d10"
        with self.assertRaisesRegex(ValueError, "Spell damage tiers differ from pinned source"):
            self.compile()

    def test_m05_rejects_non_2014_exhaustion_threshold(self):
        plan = next(row for row in self.fixture["records"] if row["id"] == "exhaustion")
        plan["operations"][0]["params"]["speed_zero_at"] = 4
        with self.assertRaisesRegex(ValueError, "Invalid 2014 exhaustion threshold"):
            self.compile()

    def test_m05_rejects_altered_save_cantrip_cost(self):
        plan = next(row for row in self.fixture["records"] if row["id"] == "sacred-flame")
        plan["operations"][0]["params"]["slot_cost"] = 1
        with self.assertRaisesRegex(ValueError, "Save cantrip requires reviewed range, costs and save"):
            self.compile()

    def test_m05_healing_keeps_cost_roll_and_recovery_order(self):
        with sqlite3.connect(self.compile()) as db:
            for spell, sides, bonus_action in (("cure-wounds", 8, False), ("healing-word", 4, True)):
                operations = db.execute(
                    "SELECT opcode, params_json FROM operation WHERE record_key=? ORDER BY ordinal",
                    (f"spells/{spell}/1",)
                ).fetchall()
                self.assertEqual([op for op, _ in operations], ["reserve_spell_cast", "roll_spell_healing", "heal_hp"])
                self.assertEqual(json.loads(operations[0][1])["bonus_action"], bonus_action)
                self.assertEqual(json.loads(operations[1][1])["sides"], sides)

    def test_m05_inventory_matches_pinned_spells_and_conditions(self):
        root = BUILDER["ROOT"]
        report = runpy.run_path(str(root / "design/tools/report_m05_spell_inventory.py"))
        with sqlite3.connect(":memory:") as db:
            db.deserialize(gzip.decompress(BUILDER["RULES"].read_bytes()))
            expected = set(db.execute("SELECT category,id FROM catalog WHERE category IN ('spells','conditions')"))
            projected = list(report["rows"](db))
        with (root / "docs/mechanical-restructure/m05-spell-condition-inventory.csv").open() as artifact:
            recorded = list(csv.DictReader(artifact))
        keys = {(r["category"], r["canonical_id"]) for r in recorded}
        self.assertEqual(len(recorded), len(keys))
        self.assertEqual(keys, expected)
        self.assertEqual(len(recorded), len(projected))
        index = {r["canonical_id"]: r for r in recorded}
        self.assertIn("character_scaling", index["fire-bolt"]["requirement_families"])
        self.assertIn("M03 blocked", index["mage-hand"]["next_work"])
        self.assertEqual(index["healing-word"]["casting_time"], "1 bonus action")
        self.assertEqual(index["exhaustion"]["requirement_families"], "condition_lifecycle")

    def test_m04_missing_mechanics_log_matches_feature_ledger(self):
        root = BUILDER["ROOT"]
        report = runpy.run_path(str(root / "design/tools/report_m04_missing.py"))
        with (root / "docs/mechanical-restructure/m04-feature-coverage.csv").open() as ledger:
            expected = {(r["category"], r["canonical_id"], r["source_revision"])
                        for r in csv.DictReader(ledger) if r["status"] == "missing_mechanics"}
        with (root / "docs/mechanical-restructure/m04-missing-mechanics.csv").open() as artifact:
            reader = csv.reader(artifact)
            next(reader)
            recorded = [tuple(row) for row in reader]
        keys = {(row[0], row[1], row[3]) for row in recorded}
        self.assertEqual(len(recorded), len(keys))
        self.assertEqual(keys, expected)
        self.assertEqual(recorded, [tuple(str(value) for value in row) for row in report["rows"]()])

    def test_stage_coverage_ledgers_cover_compiled_revisions(self):
        with sqlite3.connect(BUILDER["BUNDLE"].resolve().as_uri() + "?mode=ro", uri=True) as db:
            compiled = {
                (category, item, revision): coverage
                for category, item, revision, coverage in db.execute(
                    "SELECT category, canonical_id, revision, coverage FROM record"
                )
            }
        rows = []
        for name in ("m04-parity.csv", "m05-healing-coverage.csv", "m05-spell-math-coverage.csv"):
            with (BUILDER["ROOT"] / "docs/mechanical-restructure" / name).open() as ledger:
                rows.extend(csv.DictReader(ledger))
        indexed = {(r["category"], r["canonical_id"], int(r["mechanical_revision"])): r["coverage"] for r in rows}
        self.assertEqual(len(indexed), len(rows), "Duplicate revision in the parity ledger")
        self.assertEqual(indexed, compiled)

    def test_m04_feature_ledger_covers_pinned_inventory(self):
        with (BUILDER["ROOT"] / "docs/mechanical-restructure/m04-feature-coverage.csv").open() as ledger:
            rows = list(csv.DictReader(ledger))
        classified = {(r["category"], r["canonical_id"]) for r in rows}
        categories = ("ability-scores", "backgrounds", "classes", "feats", "features", "proficiencies", "subclasses", "traits")
        with sqlite3.connect(":memory:") as raw:
            raw.deserialize(gzip.decompress(BUILDER["RULES"].read_bytes()))
            pinned = set(raw.execute(
                "SELECT category, id FROM catalog WHERE category IN (?,?,?,?,?,?,?,?)", categories
            ))
        self.assertEqual(len(classified), len(rows), "Duplicate feature identity")
        self.assertEqual(classified, pinned)
        self.assertTrue(all(r["status"] in {"supported", "reference_only", "missing_mechanics"}
                            and r["detail"].strip() for r in rows))

    def test_step_three_supply_and_touch_plans(self):
        with sqlite3.connect(self.compile()) as result:
            operations = dict(result.execute(
                """SELECT r.canonical_id, o.params_json FROM record r JOIN operation o USING(record_key)
                   WHERE r.active=1 AND r.canonical_id IN ('the-environment', 'lay-on-hands')"""
            ))
            self.assertEqual(json.loads(operations["the-environment"])["water_save_dc"], 15)
            self.assertEqual(json.loads(operations["lay-on-hands"])["cure_cost"], 5)

    def test_rest_recovery_preserves_original_clock_revision(self):
        with sqlite3.connect(self.compile()) as result:
            rows = result.execute(
                """SELECT r.revision, r.active, o.params_json
                   FROM record r JOIN operation o USING(record_key)
                   WHERE r.canonical_id='resting' ORDER BY r.revision"""
            ).fetchall()
            self.assertEqual([(rev, active) for rev, active, _ in rows], [(1, 0), (2, 1)])
            recovery = json.loads(rows[1][2])
            self.assertEqual(recovery["long_seconds"], 28800)
            self.assertEqual(recovery["starting_hp_minimum"], 1)
            self.assertEqual(recovery["maximum_light_seconds"], 7200)
            self.assertEqual(recovery["strenuous_restart_seconds"], 3600)
            self.assertEqual(recovery["hit_dice_divisor"], 2)
            self.assertEqual(recovery["minimum_hit_dice_recovery"], 1)

    def test_combat_movement_uses_sourced_costs(self):
        with sqlite3.connect(self.compile()) as result:
            key = "rule-sections/movement-and-position/1"
            opcode, params = result.execute(
                "SELECT opcode, params_json FROM operation WHERE record_key=?", (key,)
            ).fetchone() or (None, "{}")
            self.assertEqual(opcode, "combat_movement")
            self.assertEqual(json.loads(params), {
                "crawl_extra": 1, "difficult_extra": 1, "stand_speed_divisor": 2,
                "dash_speed_multiplier": 1, "action_cost": 1,
            })
            self.assertEqual(result.execute(
                "SELECT source_key FROM record_rule WHERE record_key=? ORDER BY source_key", (key,)
            ).fetchall(), [("actions-in-combat",), ("the-order-of-combat",)])

    def test_branch_and_receipt_compile(self):
        with sqlite3.connect(self.compile()) as result:
            self.assertEqual(result.execute("SELECT ordinal,opcode FROM operation WHERE record_key='rule-sections/standard-exchange-rates/1' ORDER BY ordinal").fetchall(),
                             [(1, "roll_dice"), (2, "at_least"), (3, "roll_dice")])
            self.assertEqual(result.execute("SELECT field,visibility FROM receipt_field WHERE record_key='rule-sections/standard-exchange-rates/1'").fetchone(),
                             ("rolls", "table"))

    def test_reject_modified_canonical_weapon_dice(self):
        dagger = next(row for row in self.fixture["records"] if row["id"] == "dagger")
        dagger["operations"][0]["params"]["rules"]["damage"]["sides"] = 6
        with self.assertRaisesRegex(ValueError, "Weapon projection differs from pinned source"):
            self.compile()

    def test_reject_unreviewed_opcode(self):
        self.profile["operations"][0]["opcode"] = "invent"
        with self.assertRaisesRegex(ValueError, "rule-sections/standard-exchange-rates: Unsupported opcode"):
            self.compile()

    def test_reject_conditional_output_read(self):
        last = copy.deepcopy(self.profile["operations"][1])
        last.update(ordinal=4, output="extra")
        last["params"]["value"] = {"output": "bonus"}
        self.profile["operations"].append(last)
        with self.assertRaisesRegex(ValueError, "conditional"):
            self.compile()

    def test_reject_wrong_type_predicate(self):
        self.profile["operations"][2]["when"] = {"output": "total"}
        with self.assertRaisesRegex(ValueError, "wrong-type"):
            self.compile()

    def test_reject_forward_predicate(self):
        self.profile["operations"][0]["when"] = {"output": "success"}
        with self.assertRaisesRegex(ValueError, "forward"):
            self.compile()

    def test_reject_unknown_raw(self):
        self.fixture["sources"][0]["id"] = "unknown-reference"
        with self.assertRaisesRegex(ValueError, "Unknown pinned RAW"):
            self.compile()

    def test_reject_private_receipt_selector(self):
        self.profile["receipt"]["target_dc"] = "table"
        with self.assertRaisesRegex(ValueError, "Unapproved receipt field"):
            self.compile()

    def test_report_identifies_empty_unmapped_and_invalid(self):
        with sqlite3.connect(":memory:") as result:
            result.executescript("""
                CREATE TABLE catalog(category,id,name);
                CREATE TABLE metadata(key,value);
                INSERT INTO metadata VALUES ('ruleset','fixture'),('revision','r1');
                INSERT INTO catalog VALUES ('equipment','a','Valid'),('equipment','b','Empty'),
                    ('equipment','c','Unmapped'),('equipment','d','Invalid');
                ATTACH DATABASE ':memory:' AS icons;
                CREATE TABLE icons.item_presentation(ruleset,catalog_revision,catalog_category,catalog_id,icon_ref);
                INSERT INTO icons.item_presentation VALUES ('fixture','r1','equipment','a','loot:10:0'),
                    ('fixture','r1','equipment','b',NULL),('fixture','r1','equipment','d','loot:18:0'),
                    ('fixture','r1','equipment','e','loot:10:0');
            """)
            self.assertEqual([(row[0], row[5]) for row in ICON_REPORT(result)],
                             [('a','valid'),('b','empty'),('c','unmapped'),('d','invalid'),('e','invalid')])

    def test_reject_invalid_presentation_cell(self):
        self.fixture["item_presentation"][0]["icon_ref"] = "loot:18:0"
        with self.assertRaisesRegex(ValueError, "Invalid existing loot atlas"):
            self.compile()

    def test_reject_conflicting_active_revision(self):
        alternative = copy.deepcopy(self.profile)
        alternative.update(revision=3, active=True)
        self.fixture["records"].append(alternative)
        with self.assertRaisesRegex(ValueError, "UNIQUE constraint"):
            self.compile()


if __name__ == "__main__":
    unittest.main()
