extends RefCounted
## Durable effect storage for the staged executor. Mutations are appended to
## the caller's guarded campaign transaction.

const SQL = preload("res://systems/sqlite.gd")
const DTO = preload("res://world/world_dto.gd")
const SCHEMA = "res://persistence/mechanical_effect_schema.sql"
const SCHEMA_VERSION = "1"

static func schema_statements() -> Array:
	var commands = []
	for line in FileAccess.get_file_as_string(SCHEMA).split(";"):
		if not line.strip_edges().is_empty():
			commands.append(SQL.stmt(line.strip_edges()))
	return commands

static func schema_state(path: String) -> Dictionary:
	var result = SQL.run(path,[
		SQL.stmt("SELECT value FROM meta WHERE key='mechanical_effect_schema'"),
		SQL.stmt("SELECT count(*) AS n FROM sqlite_master WHERE (type='table' AND name IN ('mechanical_effects','mechanical_effect_targets','mechanical_effect_conditions')) OR (type='view' AND name='mechanical_active_conditions') OR (type='index' AND name IN ('mechanical_active_concentration','mechanical_effect_deadline','mechanical_active_effect_targets'))"),
	],true)
	if not result.get("ok",false):
		return {"ok":false,"error":"Cannot verify effect schema."}
	var rows: Array = result["results"][0]
	var objects = DTO.sql_int(result["results"][1][0]["n"])
	if rows.is_empty() and objects==0:
		return {"ok":true,"installed":false}
	if rows.size()==1 and rows[0]["value"]==SCHEMA_VERSION and objects==7:
		return {"ok":true,"installed":true}
	return {"ok":false,"error":"Effect schema is incomplete or unsupported."}

static func ensure(path: String, campaign_id: String) -> Dictionary:
	var current = schema_state(path)
	if not current.get("ok",false) or current["installed"]:
		return current
	var schema = schema_statements()
	if schema.is_empty():
		return {"ok":false,"error":"Effect schema resource unavailable."}
	var all: Array = [SQL.stmt("INSERT INTO meta(key,value) VALUES('effect_schema_guard',(SELECT 'ok' FROM world_state WHERE campaign_id=? AND pending_turn_id IS NULL AND NOT EXISTS(SELECT 1 FROM meta WHERE key='mechanical_effect_schema')))",[campaign_id])]
	all.append_array(schema)
	all.append(SQL.stmt("INSERT INTO meta(key,value) VALUES('mechanical_effect_schema',?)",[SCHEMA_VERSION]))
	all.append(SQL.stmt("DELETE FROM meta WHERE key='effect_schema_guard'"))
	var result = SQL.run(path,all)
	var verified = schema_state(path)
	if not result.get("ok",false) and not verified.get("installed",false):
		return {"ok":false,"error":"Effect schema migration rolled back. Campaign must be idle."}
	return verified

# The caller binds deadlines from reviewed rules and verified world/initiative
# state. A crossed boundary may execute again after a retry with zero writes.
static func expire_at_world_time(second: int, revision: int) -> Dictionary:
	if not DTO.whole(second) or not DTO.whole(revision):
		return {"ok":false,"error":"Invalid world-time effect boundary."}
	return {"ok":true,"statement":SQL.stmt("UPDATE mechanical_effects SET ended_revision=?,end_reason='expired' WHERE ended_revision IS NULL AND deadline_kind='world_time' AND deadline_second<=? AND started_revision<=?",[revision,second,revision])}

static func expire_at_initiative(kind: String, encounter_id: String, round_number: int, actor_id: Variant, revision: int) -> Dictionary:
	if not kind in ["round_start","turn_start","turn_end"] or not DTO.id_valid(encounter_id) or not DTO.whole(round_number,1) or not DTO.whole(revision):
		return {"ok":false,"error":"Invalid initiative effect boundary."}
	if (kind=="round_start" and actor_id!=null) or (kind!="round_start" and not DTO.id_valid(actor_id)):
		return {"ok":false,"error":"Invalid actor at initiative effect boundary."}
	return {"ok":true,"statement":SQL.stmt("UPDATE mechanical_effects SET ended_revision=?,end_reason='expired' WHERE ended_revision IS NULL AND deadline_kind=? AND encounter_id=? AND deadline_round<=? AND boundary_actor_id IS ? AND started_revision<=?",[revision,kind,encounter_id,round_number,actor_id,revision])}

# The caller inserts the checked gameplay request in the same transaction.
# A replaced concentration spell ends with all of its target memberships.
static func apply(effect: Dictionary, targets: Dictionary) -> Dictionary:
	var keys = ["id","source_actor_id","source_request_id","record_key","started_revision","concentration","deadline_kind","deadline_second","encounter_id","boundary_actor_id","deadline_round"]
	if not DTO.exact_keys(effect,keys) or not DTO.id_valid(effect["id"]) or not DTO.id_valid(effect["source_actor_id"]) or not DTO.id_valid(effect["source_request_id"]) or not DTO.bounded_text(effect["record_key"],200) or not DTO.whole(effect["started_revision"]) or not effect["concentration"] is bool:
		return {"ok":false,"error":"Invalid effect instance."}
	if targets.is_empty() or targets.size()>128:
		return {"ok":false,"error":"An effect needs verified targets."}
	var revision = int(effect["started_revision"])
	var commands: Array = []
	if effect["concentration"]:
		commands.append(SQL.stmt("UPDATE mechanical_effects SET ended_revision=?,end_reason='replaced' WHERE source_actor_id=? AND concentration=1 AND ended_revision IS NULL",[revision,effect["source_actor_id"]]))
	var effect_args: Array = []
	for key in keys:
		effect_args.append(int(effect[key]) if key=="concentration" else effect[key])
	commands.append(SQL.stmt("INSERT INTO mechanical_effects(id,source_actor_id,source_request_id,record_key,started_revision,concentration,deadline_kind,deadline_second,encounter_id,boundary_actor_id,deadline_round) VALUES(?,?,?,?,?,?,?,?,?,?,?)",effect_args))
	var conditions = preload("res://turns/raw_mechanics.gd").CONDITIONS
	for target_id in targets:
		if not DTO.id_valid(target_id) or not targets[target_id] is Array or targets[target_id].size()>conditions.size():
			return {"ok":false,"error":"Invalid effect target."}
		commands.append(SQL.stmt("INSERT INTO mechanical_effect_targets(effect_id,target_actor_id) VALUES(?,?)",[effect["id"],target_id]))
		var seen = {}
		for condition in targets[target_id]:
			if not condition in conditions or seen.has(condition):
				return {"ok":false,"error":"Unknown or duplicate condition."}
			seen[condition]=true
			commands.append(SQL.stmt("INSERT INTO mechanical_effect_conditions(effect_id,target_actor_id,condition_id) VALUES(?,?,?)",[effect["id"],target_id,condition]))
	return {"ok":true,"statements":commands}

static func active_conditions(actor_id: String) -> Dictionary:
	if not DTO.id_valid(actor_id):
		return {"ok":false,"error":"Invalid effect target identity."}
	return {"ok":true,"statement":SQL.stmt("SELECT condition_id FROM mechanical_active_conditions WHERE target_actor_id=? ORDER BY condition_id",[actor_id])}

static func end_concentration(source_actor_id: String, effect_id: String, reason: String, revision: int) -> Dictionary:
	if not DTO.id_valid(source_actor_id) or not DTO.id_valid(effect_id) or not reason in ["dismissed","source_lost","concentration_lost"] or not DTO.whole(revision):
		return {"ok":false,"error":"Invalid concentration transition."}
	return {"ok":true,"statement":SQL.stmt("UPDATE mechanical_effects SET ended_revision=?,end_reason=? WHERE id=? AND source_actor_id=? AND concentration=1 AND ended_revision IS NULL AND started_revision<=?",[revision,reason,effect_id,source_actor_id,revision])}

static func end_target(effect_id: String, target_actor_id: String, reason: String, revision: int) -> Dictionary:
	if not DTO.id_valid(effect_id) or not DTO.id_valid(target_actor_id) or not reason in ["successful_save","target_lost","dispelled","cured","encounter_exit","rest"] or not DTO.whole(revision):
		return {"ok":false,"error":"Invalid effect target transition."}
	return {"ok":true,"statement":SQL.stmt("UPDATE mechanical_effect_targets SET ended_revision=?,end_reason=? WHERE effect_id=? AND target_actor_id=? AND ended_revision IS NULL AND EXISTS(SELECT 1 FROM mechanical_effects WHERE id=? AND ended_revision IS NULL AND started_revision<=?)",[revision,reason,effect_id,target_actor_id,effect_id,revision])}
