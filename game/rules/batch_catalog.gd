extends RefCounted
## Immutable, packaged records. The old generated SQL cache remains on disk for rollback.
const PACKS = ["res://data/2014/creature_core_batch_001.json"]
static var cached_rows: Array[Dictionary] = []
static var loaded = false
var last_error: String = ""

func rows() -> Array:
	last_error = ""
	if loaded:
		return cached_rows.duplicate(true)
	var indexed: Dictionary = {}
	for path in PACKS:
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not parsed is Array:
			last_error = "Invalid reference batch: " + path
			return []
		for record in parsed:
			if not record is Dictionary or not record.get("index") is String or not record.get("category") is String or not record.get("name") is String:
				last_error = "Invalid reference record: " + path
				return []
			var key = [record["category"], record["index"]]
			if indexed.has(key):
				last_error = "Duplicate reference record: " + path
				return []
			indexed[key] = {"category": key[0], "id": key[1], "name": record["name"], "record": record}
	cached_rows.assign(indexed.values())
	cached_rows.sort_custom(func(a, b):
		if a["category"] != b["category"]:
			return a["category"] < b["category"]
		return a["name"].nocasecmp_to(b["name"]) < 0)
	loaded = true
	return cached_rows.duplicate(true)
