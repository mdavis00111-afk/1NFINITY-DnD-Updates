"""Generate the M04 mechanics backfill inventory from the pinned source and feature ledger."""
import csv
import gzip
import json
import sqlite3
import sys
from contextlib import closing
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
LEDGER = ROOT / "docs/mechanical-restructure/m04-feature-coverage.csv"

# Reviewed next work for specific records. Everything else retains an explicit
# RAW review task so that description availability cannot hide an implementation gap.
REVIEWED = {
    "dwarven-toughness": ("M04", "Project +1 maximum HP per character level for a verified trait grant."),
    "cunning-action": ("M04", "Project the bonus-action budget and Dash, Disengage or Hide selection."),
    "extra-attack-1": ("M04", "Project the supported attacks per verified Attack action and feature tier."),
    "extra-attack-2": ("M04", "Project the supported attacks per verified Attack action and feature tier."),
    "extra-attack-3": ("M04", "Project the supported attacks per verified Attack action and feature tier."),
    "lucky": ("M05", "Bind the natural-one d20 reroll choice and retained result to the same roll request."),
    "unarmored-movement-2": ("M07", "Bind verified vertical or liquid movement and turn timing to the authored movement feature."),
    "darkvision": ("M07", "Bind observed lighting, range and sight facts to the vision projection."),
    "eldritch-invocation-eldritch-spear": ("M05", "Bind the range override to verified Eldritch Blast execution."),
    "eldritch-invocation-agonizing-blast": ("M05", "Bind the Charisma damage modifier to verified Eldritch Blast hits."),
    "eldritch-invocation-repelling-blast": ("M05/M07", "Bind each verified Eldritch Blast hit and forced-movement context."),
    "eldritch-invocation-eyes-of-the-rune-keeper": ("M07", "Bind a verified writing target and scene facts."),
    "stonecunning": ("M07", "Bind a verified stonework subject for the Intelligence (History) check."),
    "artificers-lore": ("M07", "Bind a verified relevant subject for the Intelligence (History) check."),
    "skill-versatility": ("M06", "Verify two distinct selected skill proficiencies in character generation."),
    "bard-expertise-1": ("M06", "Bind selected proficiencies to the existing doubled skill proficiency projection."),
    "bard-expertise-2": ("M06", "Bind additional selected proficiencies to the existing doubled skill proficiency projection."),
    "rogue-expertise-1": ("M04/M06", "Bind verified skill or thieves' tools choices; cover the thieves' tools roll path."),
    "rogue-expertise-2": ("M04/M06", "Bind additional verified expertise choices and their check paths."),
}
for caster in ("bard", "cleric", "druid", "paladin", "ranger", "sorcerer", "wizard"):
    REVIEWED[f"spellcasting-{caster}"] = (
        "M05/M06", "Bind class casting access and resources, and verify generation choices against the spell catalogue."
    )


def rows():
    with LEDGER.open(encoding="utf-8", newline="") as source:
        unresolved = [r for r in csv.DictReader(source) if r["status"] == "missing_mechanics"]
    with closing(sqlite3.connect(":memory:")) as db:
        db.deserialize(gzip.decompress((ROOT / "game/data/rules.db.gz").read_bytes()))
        revision, = db.execute("SELECT value FROM metadata WHERE key='revision'").fetchone()
        for row in sorted(unresolved, key=lambda item: (item["category"], item["canonical_id"])):
            category, canonical_id = row["category"], row["canonical_id"]
            if row["source_revision"] != revision:
                raise ValueError(f"Source revision mismatch for {category}/{canonical_id}")
            record = db.execute(
                "SELECT payload FROM catalog WHERE category=? AND id=?", (category, canonical_id)
            ).fetchone()
            raw = json.loads(record[0]) if record else {}
            description = raw.get("desc", "")
            has_description = bool(
                description.strip() if isinstance(description, str)
                else any(isinstance(line, str) and line.strip() for line in description or [])
            )
            if not has_description:
                status, stage = "missing_source", "source_backfill"
                next_work = "Locate and pin the approved written rule before authoring an executable record."
            elif canonical_id in REVIEWED:
                status = "reviewed_followup"
                stage, next_work = REVIEWED[canonical_id]
            else:
                status, stage = "raw_review_required", "M04"
                next_work = "Review the pinned rule and record prerequisites, trigger, costs and outcome or an exact source or stage dependency."
            yield (category, canonical_id, row["name"], revision,
                   f"game/data/2014/{category}.json#{canonical_id}", status, stage,
                   raw.get("level", ""), next_work)


def main():
    out = csv.writer(sys.stdout, lineterminator="\n")
    out.writerow(("category", "canonical_id", "name", "source_revision", "source_locator",
                  "disposition", "stage", "source_level", "next_work"))
    out.writerows(rows())


if __name__ == "__main__":
    main()
