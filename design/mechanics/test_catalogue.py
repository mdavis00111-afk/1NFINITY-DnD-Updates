"""Focused authoring checks, run with python3 -B design/mechanics/test_catalogue.py."""
import copy
import json
from pathlib import Path
import runpy
import sqlite3
from tempfile import TemporaryDirectory
import unittest

BUILDER = runpy.run_path(str(Path(__file__).resolve().parents[1] / "tools/build_mechanics_catalogue.py"))
COMPILE = BUILDER["compile_catalogue"]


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

    def test_branch_and_receipt_compile(self):
        with sqlite3.connect(self.compile()) as result:
            self.assertEqual(result.execute("SELECT ordinal,opcode FROM operation ORDER BY ordinal").fetchall(),
                             [(1, "roll_dice"), (2, "at_least"), (3, "roll_dice")])
            self.assertEqual(result.execute("SELECT field,visibility FROM receipt_field").fetchone(),
                             ("rolls", "table"))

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

    def test_reject_conflicting_active_revision(self):
        alternative = copy.deepcopy(self.profile)
        alternative["revision"] = 2
        self.fixture["records"].append(alternative)
        with self.assertRaisesRegex(ValueError, "UNIQUE constraint"):
            self.compile()


if __name__ == "__main__":
    unittest.main()
