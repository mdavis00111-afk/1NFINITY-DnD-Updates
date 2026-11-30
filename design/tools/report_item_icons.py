"""Report reviewed artwork coverage for pinned equipment and magic items."""
import argparse
import csv
import gzip
from pathlib import Path
import json
import sqlite3
import sys
from collections import Counter
from build_mechanics_catalogue import icon_reference_valid

ROOT = Path(__file__).resolve().parents[2]


def issues(db, reviews=None):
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
        review = (reviews or {}).get((category,item_id), {})
        if orphan:
            issue, detail = "invalid", "Unknown canonical item or catalogue version"
        elif review.get("status") == "excluded" and mapped is None:
            issue, detail = "excluded", review["detail"]
        elif mapped is None:
            issue, detail = "unmapped", "No presentation row or approved artwork"
            if review.get("status") in {"needs_art_review", "unsuitable"}:
                issue, detail = review["status"], review["detail"]
            elif review.get("status") == "valid":
                detail = "Reviewed artwork has no SQL presentation row"
        elif review.get("status") == "excluded":
            issue, detail = "invalid", "An excluded item has a presentation row"
        elif not ref or not ref.strip():
            issue, detail = "empty", "No icon reference"
        else:
            if not icon_reference_valid(ref):
                issue, detail = "invalid", "Unrecognized, missing or out-of-bounds artwork reference"
            elif reviews is None:
                issue, detail = "valid", ""
            elif review.get("icon_ref") != ref or not review.get("detail"):
                issue, detail = "needs_art_review", "Renderable reference has no matching visual review evidence"
            else:
                issue, detail = review["status"], review["detail"]
        yield item_id, name, category, revision, ref, issue, detail


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--issues-only", action="store_true", help="Omit valid and excluded rows")
    args = parser.parse_args()
    review_rows = json.loads((ROOT / "design/mechanics/item_art_review.json").read_text())
    reviews = {(row["category"], row["id"]): row for row in review_rows}
    if len(reviews) != len(review_rows) or any(
        not row["detail"].strip() or row["status"] not in {"valid","needs_art_review","unsuitable","excluded"}
        for row in review_rows
    ):
        raise ValueError("Invalid or duplicate visual review evidence")
    db = sqlite3.connect(":memory:", uri=True)
    db.deserialize(gzip.decompress((ROOT / "game/data/rules.db.gz").read_bytes()))
    companion = (ROOT / "game/data/mechanics_catalogue.db").as_uri() + "?mode=ro"
    db.execute("ATTACH DATABASE ? AS icons", (companion,))
    rows = list(issues(db, reviews))
    source_ids = set(db.execute("SELECT category,id FROM catalog WHERE category IN ('equipment','magic-items')"))
    if not reviews.keys() <= source_ids:
        raise ValueError("Visual review refers to an unknown canonical item")
    db.close()
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(["catalog_id", "name", "category", "catalog_revision", "icon_ref", "issue", "detail"])
    writer.writerows(row for row in rows if not args.issues_only or row[5] not in {"valid", "excluded"})
    counts = Counter(dict.fromkeys(("valid", "unmapped", "empty", "invalid", "unsuitable", "needs_art_review", "excluded"), 0))
    counts.update(row[5] for row in rows)
    print(f"Scanned: {len(source_ids)}. Applicable pending exclusion review: {len(source_ids) - counts['excluded']}. "
          f"Coverage: {dict(sorted(counts.items()))}. Godot texture checks are separate.", file=sys.stderr)


if __name__ == "__main__":
    main()
