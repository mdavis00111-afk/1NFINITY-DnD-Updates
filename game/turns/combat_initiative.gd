extends RefCounted
## Pure initiative ordering helpers. No state mutation, persistence or AI authority.
## Inputs are trusted actor IDs and Dexterity modifiers from committed actor records.
const RAW = preload("res://turns/raw_mechanics.gd")

static func initiative(actor_id: String, dexterity_modifier: int, mode: String = "normal") -> Dictionary:
	if actor_id.is_empty() or not mode in ["normal", "advantage", "disadvantage"]:
		return {}
	var receipt = RAW.roll_receipt("initiative", mode, dexterity_modifier, 0)
	# Initiative is an ability check without a success threshold.
	receipt.erase("target")
	receipt.erase("result")
	return {"actor_id": actor_id, "roll": receipt}

static func ordered_groups(entries: Array) -> Array:
	# Ties are deliberately unresolved: the DM decides monster ties and
	# player/monster ties; players decide ties among their own characters.
	var totals: Dictionary = {}
	var seen: Dictionary = {}
	for entry in entries:
		if not entry is Dictionary or not entry.get("actor_id") is String or not entry.get("roll") is Dictionary:
			return []
		var id: String = entry["actor_id"]
		var total = entry["roll"].get("total")
		if id.is_empty() or seen.has(id) or not total is int:
			return []
		seen[id] = true
		if not totals.has(total):
			totals[total] = []
		totals[total].append(id)
	var scores = totals.keys()
	scores.sort()
	scores.reverse()
	var groups: Array = []
	for score in scores:
		groups.append({"total": score, "actor_ids": totals[score]})
	return groups

static func resolve_order(groups: Array, proposed: Array) -> bool:
	var offset = 0
	for group in groups:
		var ids: Array = group["actor_ids"]
		if offset + ids.size() > proposed.size():
			return false
		var chosen = proposed.slice(offset, offset + ids.size())
		var expected = ids.duplicate()
		chosen.sort()
		expected.sort()
		if chosen != expected:
			return false
		offset += ids.size()
	return offset == proposed.size() and offset > 0
