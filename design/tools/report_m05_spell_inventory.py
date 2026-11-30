"""Inventory pinned M05 spell and condition requirements without inferring executable rules."""
import csv
import gzip
import json
import sqlite3
import sys
from contextlib import closing
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CARRY_FORWARD = {
    "cure-wounds": "Existing self-target first-level slice. Move its ordered heal plan to the common executor; other targets and upcasting remain staged.",
    "healing-word": "Existing self-target first-level slice. Preserve its bonus action; other targets and upcasting remain staged.",
    "fire-bolt": "M03 blocked. Requires verified distance, creature or object eligibility, and worn/carried facts for ignition.",
    "mage-hand": "M03 blocked. Requires verified origin and placement, a durable hand instance, duration, control and disappearance.",
}


def references(records):
    return ";".join(sorted({record["index"] for record in records}))


def spell_families(raw):
    tags = ["casting_access"]
    for key, name in (
        ("ritual", "ritual"),
        ("attack_type", "spell_attack"),
        ("dc", "saving_throw"),
        ("damage", "damage"),
        ("heal_at_slot_level", "healing_metadata"),
        ("area_of_effect", "area"),
        ("concentration", "concentration"),
    ):
        if raw.get(key):
            tags.append(name)
    if raw.get("duration") != "Instantaneous":
        tags.append("duration")
    if "M" in raw["components"]:
        tags.append("materials")
    damage_entries = raw.get("damage") or []
    if isinstance(damage_entries, dict):
        damage_entries = [damage_entries]
    if raw.get("higher_level") or len(raw.get("heal_at_slot_level", {})) > 1 or any(
        item.get("damage_at_slot_level") for item in damage_entries
    ):
        tags.append("slot_scaling_review")
    if any(item.get("damage_at_character_level") for item in damage_entries):
        tags.append("character_scaling")
    return tags


def rows(db):
    revision, = db.execute("SELECT value FROM metadata WHERE key='revision'").fetchone()
    for category, canonical_id, payload in db.execute(
        "SELECT category,id,payload FROM catalog WHERE category IN ('spells','conditions') ORDER BY category,id"
    ):
        raw = json.loads(payload)
        if raw["index"] != canonical_id:
            raise ValueError(f"Canonical identity mismatch: {category}/{canonical_id}")
        if category == "conditions":
            yield category, canonical_id, revision, raw["name"], "", "", "", "", "", "", "", "", "condition_lifecycle", (
                "Review application, restrictions, stacking, duration and expiry against each source of this condition."
            )
            continue
        components = raw["components"]
        work = [CARRY_FORWARD[canonical_id]] if canonical_id in CARRY_FORWARD else []
        if "M" in components:
            work.append("Review material cost, consumption and focus eligibility." if raw.get("material")
                        else "Material component text is absent from the pinned structured record.")
        if raw.get("attack_type") is None and not raw.get("dc"):
            work.append("Review targeting and outcome in written RAW; no structured attack or save field.")
        if raw.get("ritual"):
            work.append("Bind verified ritual access and extended casting time.")
        if not raw.get("desc"):
            work.append("Written description is absent.")
        yield (category, canonical_id, revision, raw["name"], raw["level"], raw["casting_time"], raw["range"],
               ";".join(components), raw["duration"], references(raw["classes"]), references(raw["subclasses"]),
               raw["ritual"], ";".join(spell_families(raw)),
               " ".join(work) or "Review exact target, prerequisites, resource use and outcome in written RAW.")


def main():
    with closing(sqlite3.connect(":memory:")) as db:
        db.deserialize(gzip.decompress((ROOT / "game/data/rules.db.gz").read_bytes()))
        writer = csv.writer(sys.stdout, lineterminator="\n")
        writer.writerow(("category", "canonical_id", "source_revision", "name", "level", "casting_time", "range",
                         "components", "duration", "classes", "subclasses", "ritual", "requirement_families", "next_work"))
        writer.writerows(rows(db))


if __name__ == "__main__":
    main()
