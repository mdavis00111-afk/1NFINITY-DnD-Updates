"""Report existing-atlas icon coverage for pinned equipment and magic items."""
import csv
import gzip
from pathlib import Path
import re
import sqlite3
import sys
from collections import Counter

ROOT = Path(__file__).resolve().parents[2]
CELLS = re.compile(r"loot:(0|[1-9][0-9]*):(0|[1-9][0-9]*)\Z")


def issues(db):
    for row in db.execute("""
        SELECT c.id,c.name,c.category,m.value,p.icon_ref,p.catalog_id,0
        FROM catalog c JOIN metadata m ON m.key='revision'
        LEFT JOIN icons.item_presentation p
          ON p.ruleset=(SELECT value FROM metadata WHERE key='ruleset')
          AND p.catalog_revision=m.value AND p.catalog_category=c.category AND p.catalog_id=c.id
        WHERE c.category IN ('equipment','magic-items')
        UNION ALL
        SELECT p.catalog_id,coalesce(c.name,'[unresolved name]'),p.catalog_category,
               p.catalog_revision,p.icon_ref,p.catalog_id,1
        FROM icons.item_presentation p LEFT JOIN catalog c
          ON c.category=p.catalog_category AND c.id=p.catalog_id
        WHERE c.id IS NULL
          OR p.catalog_revision!=(SELECT value FROM metadata WHERE key='revision')
          OR p.ruleset!=(SELECT value FROM metadata WHERE key='ruleset')
        ORDER BY 3,1
    """):
        item_id, name, category, revision, ref, mapped, orphan = row
        if orphan:
            issue, detail = "invalid", "Unknown canonical item or catalogue version"
        elif mapped is None:
            issue, detail = "unmapped", "No presentation row"
        elif not ref or not ref.strip():
            issue, detail = "empty", "No icon reference"
        else:
            match = CELLS.fullmatch(ref)
            valid = match and int(match[1]) < 18 and int(match[2]) < 34
            issue, detail = ("valid", "") if valid else ("invalid", "Unrecognized or out-of-bounds atlas cell")
        yield item_id, name, category, revision, ref, issue, detail


def main():
    db = sqlite3.connect(":memory:", uri=True)
    db.deserialize(gzip.decompress((ROOT / "game/data/rules.db.gz").read_bytes()))
    companion = (ROOT / "game/data/mechanics_catalogue.db").as_uri() + "?mode=ro"
    db.execute("ATTACH DATABASE ? AS icons", (companion,))
    rows = list(issues(db))
    db.close()
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(["catalog_id", "name", "category", "catalog_revision", "icon_ref", "issue", "detail"])
    writer.writerows(row for row in rows if row[5] != "valid")
    counts = Counter(row[5] for row in rows)
    print(f"Reviewed corpus candidates: {len(rows)}. Static atlas checks: {dict(sorted(counts.items()))}. "
          "Visual suitability and corpus exclusions require M04 review.", file=sys.stderr)


if __name__ == "__main__":
    main()
