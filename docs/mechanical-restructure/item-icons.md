# Item artwork lookup and coverage

Item artwork is a presentation lookup. Godot resolves the official item identity and the GUI loads the mapped texture or atlas cell. The existing renderer, artwork, layout, controls and item ownership stay in place. Translator requests, DM briefs, mechanics, receipts, rarity, equipment rules and SQL state writes are independent of the artwork.

## Source baseline

- `game/gameplay/game_workspace.gd` uses hardcoded fallback names and ID substring rules in `item_icon()`. Inventory rows and Victory loot call it. Occupied Body and Shield slots use generic art. The single-weapon button uses an equipment-list ID rather than consistently resolving the assigned instance. The slot placeholder atlas serves empty slots.
- Existing candidates include owner artwork in `res://themes/loot/loot_atlas.jpeg`, theme atlas entries and the existing Shortsword and Backpack assets. The current first Potions cell, zero-based `loot:10:0`, is a red potion. The atlas was inspected visually. Its existing crop resolver remains the authority for the cell geometry.
- Official definitions already preserve `catalog_category`, `catalog_id` and `catalog_revision`. Inventory, equipped slots and loot also have instance and definition IDs. A saved magic item can have a definition ID such as `magic:potion-of-healing-common`, while its canonical ID is `potion-of-healing-common`. Resolve this through stored definition metadata or an explicit legacy alias. Display names, instance IDs and item-name substrings are unsuitable keys.

## Persistent SQL fields

The next companion catalogue schema adds an independent table keyed by official item identity. It can live in the packaged companion SQLite asset alongside the mechanical tables. It has no foreign key to an executable profile. Items can receive art before any mechanical migration. The build validates every canonical key against the matching written catalogue and ships the artwork and catalogue through the existing updater.

```sql
CREATE TABLE item_presentation (
  ruleset TEXT NOT NULL,
  catalog_revision TEXT NOT NULL,
  catalog_category TEXT NOT NULL
    CHECK (catalog_category IN ('equipment','magic-items')),
  catalog_id TEXT NOT NULL,
  icon_ref TEXT CHECK (icon_ref IS NULL OR length(trim(icon_ref)) > 0),
  PRIMARY KEY (ruleset, catalog_revision, catalog_category, catalog_id)
) WITHOUT ROWID;
```

`icon_ref` is an explicit approved reference. Reuse the existing artwork resolution for `loot:<row>:<column>` and allow explicit `theme:<key>` or `texture:res://...` references through the existing asset resolution layer. The compiler and report recognize only registered namespaces, case-exact packaged resource paths and valid indices; a path must load as a texture, and an atlas cell must resolve within the real bounds. Record the reviewed artwork selection in the authoring mapping. Multiple items can share suitable art when that association is explicit and reviewed. A SQL row can carry NULL while suitable art is pending. Missing, unknown and invalid references use the current GUI fallback without affecting eligibility, ownership or execution.

The GUI uses one shared presentation lookup/resolver and caches results by catalogue version and canonical identity where useful. It reads the icon from the projected item definition. The equipped instance resolves the same definition as the inventory and loot row. Resolve old official IDs with existing definition metadata or approved aliases. Campaign custom, unresolved legacy or private item definitions retain current fallback behavior unless an explicit authorized art reference exists. No save migration is needed for official mappings or later artwork backfill. Do not export private item data in the public catalogue report.

## Reusable missing-icon report

Implement a repeatable development report that starts from applicable canonical item definitions and left joins `item_presentation` using all four identity columns. Scan the existing packaged 246 equipment and 362 magic-item source records and reconcile them with clickable/displayable definitions and variants. Track explicit exceptions with a reason and include them in coverage totals. There are 608 source rows to review, not 608 proven applicable icons.

Export a deterministic CSV or equivalent machine-readable artifact sorted by category and canonical ID. Include `catalog_id`, `name`, `category`, `catalog_revision`, `icon_ref`, `issue` and `detail`. Distinguish these cases and include a count of each:

- `unmapped` — applicable item has no mapping row.
- `empty` — row has NULL, empty or whitespace-only reference. Blank strings are rejected on a new build; the report can also audit incomplete authoring inputs.
- `invalid` — malformed reference, unregistered theme key, missing or wrong-type resource, out-of-bounds atlas cell or orphan canonical key. For an orphan mapping use the item ID and available source name, and identify the unresolved name explicitly if absent.
- `needs_art_review` — a renderable candidate is unverified or unsuitable for that specific item. Track genuinely missing artwork for later creation and SQL backfill.

The report also prints scanned, applicable, valid and excluded totals. Record differences between static resource/path checks and Godot load/atlas validation. A fallback displayed to the player does not count as a mapped icon. Final coverage requires every applicable canonical item to have a valid, visually appropriate reference and no unresolved report findings. If the initial M04 sweep cannot reach coverage with existing assets, list the outstanding artwork separately and keep coverage open. Backfill the mapping and rerun the same report when the art arrives.

## Stage acceptance

**M03** adds this schema and lookup for the common Potion of Healing, using `magic-items / potion-of-healing-common` and the inspected existing `loot:10:0` cell as the starter mapping. Show the exact same resolved texture in the inventory and any existing potion detail/loot display with an artwork control. Confirm a saved `magic:` definition and a canonical definition resolve identically. Verify a missing or invalid reference uses the existing fallback without affecting potion ownership or consumption. Use a focused report fixture with valid, unmapped, empty and invalid examples to prove the reporting contract.

**M04** audits the full corpus, records explicitly appropriate mappings from current art, and applies the shared lookup consistently to inventory and filtered inventory, occupied equipment and hands, item detail/inspection, ordinary loot and Victory loot, and applicable character sheet/creator or other item-selection views. Preserve empty-slot glyphs, portraits, cropping, layout and interaction behavior. For text-only surfaces, retain the approved layout and use existing artwork controls where available. Verify representative shared mappings across views and the actual content of the missing-icon report. Track artwork gaps to the final coverage gate.

Start M03 from the [verified M02 engine foundation](https://github.com/mdavis00111-afk/1NFINITY-DnD-Updates/commit/1189399d70d2a2cd6702bc578e7fb2e9a175e524) with the latest staged docs on `godot`. Reconcile those references before editing M03. This contract update leaves the M02 checkpoint intact.


## M04 development coverage

Run `python -B design/tools/report_item_icons.py` from the repository root for all candidates or add `--issues-only` for gaps. The [checked-in report](m04-item-icon-coverage.csv) uses the pinned source, compiled SQL mappings and explicit visual evidence in `design/mechanics/item_art_review.json`. The initial sweep reviewed 14 mappings for use. It recorded 590 unmapped candidates, three candidates needing art review and one rejected art candidate. The scan is conservative about applicability and records no exclusions without evidence. The full coverage gate is open.

The 2026-12-01 sweep added 50 explicitly reviewed mappings from existing packaged art. The current report records 64 valid, 536 unmapped and eight unsuitable candidates. The focused Godot fixture loaded all 64 mapped textures. Review applicability and provide suitable art for remaining items before closing the gate.
