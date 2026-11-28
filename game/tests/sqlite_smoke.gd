extends SceneTree
const SQL = preload("res://systems/sqlite.gd")
const CAT = preload("res://rules/catalog.gd")
const RULES = preload("res://rules/character_rules.gd")
func _initialize() -> void:
	var cat = CAT.new()
	if not cat.initialize():
		push_error("Rules SQLite: "+cat.last_error)
		quit(1)
		return
	if cat.rows("classes").size()!=12 or cat.rows("skills").size()!=18 or cat.get_record("spells","fire-bolt").is_empty():
		push_error("Catalogue counts or spell lookup failed.")
		quit(1)
		return
	var bandit = cat.get_record("monsters","bandit")
	var wolf = cat.get_record("monsters","wolf")
	if bandit.is_empty() or wolf.is_empty() or cat.rows("monsters").size() < 26:
		push_error("Creature batch import or lookup failed.")
		quit(1)
		return
	var pinned_calls = SQL.metrics()["calls"]
	var spell = cat.pinned_record("spells", "fire-bolt")
	spell["name"] = "fixture-modified"
	if cat.pinned_record("spells", "fire-bolt").get("name") == "fixture-modified" or SQL.metrics()["calls"] != pinned_calls:
		push_error("Pinned rules cache was mutable or queried SQLite.")
		quit(1)
		return
	var path = "user://sqlite-smoke-"+Crypto.new().generate_random_bytes(8).hex_encode()+".db"
	var result = SQL.run(path,[SQL.stmt("CREATE TABLE test(id TEXT PRIMARY KEY,value TEXT)"),SQL.stmt("INSERT INTO test VALUES(?,?)",["id","O'Brien — café"]),SQL.stmt("SELECT value FROM test WHERE id=?",["id"])])
	var ok = result.get("ok",false)
	if ok:
		ok = result["results"][2][0]["value"]=="O'Brien — café"
	var before = SQL.metrics()
	var bad = SQL.run(path,[SQL.stmt("UPDATE test SET value='uncommitted'"),SQL.stmt("INSERT INTO test VALUES('id','duplicate')")])
	var persisted = SQL.run(path,[SQL.stmt("BEGIN"),SQL.stmt("SELECT value FROM test"),SQL.stmt("COMMIT")],true)
	var after = SQL.metrics()
	if not ok or bad.get("ok", false) or not persisted.get("ok", false) or persisted["results"][1][0]["value"] != "O'Brien — café":
		push_error("SQLite parameter binding, explicit snapshot or rollback failed.")
		quit(1)
		return
	if after["worker_starts"] != 1 or before["worker_starts"] != 1 or after["calls"] != before["calls"] + 2:
		push_error("The SQLite smoke workload did not reuse one worker.")
		quit(1)
		return
	var rules = RULES.new()
	var draft = rules.fresh()
	draft["race_id"]="human"
	draft["class_id"]="wizard"
	draft["background_id"]="sage"
	draft["name"]="Test"
	rules.roll_scores(draft,"point")
	if rules.points_used(draft)!=0 or rules.scores(draft)["int"]!=9:
		push_error("Point buy or racial modifiers failed.")
		quit(1)
		return
	rules.roll_scores(draft,"array")
	if not rules.validate_step(draft,2).is_empty():
		push_error("Standard array check failed.")
		quit(1)
		return
	print("SQLite read, write, transaction, UTF-8, parameter binding, catalogue and ability checks passed.")
	quit(0)
