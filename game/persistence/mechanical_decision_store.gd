extends RefCounted
## The shared executor binds a verified trigger, actors, choices and suspended
## operations. The campaign session owns the surrounding guarded transaction.

const SQL = preload("res://systems/sqlite.gd")
const DTO = preload("res://world/world_dto.gd")
const SCHEMA = "res://persistence/mechanical_decision_schema.sql"
const STORE = preload("res://persistence/mechanical_effect_store.gd")

static func fail(message: String) -> Dictionary:
	return {"ok":false,"error":message}

static func ensure(path: String, campaign_id: String) -> Dictionary:
	var check = [
		SQL.stmt("SELECT value FROM meta WHERE key='mechanical_decision_schema'"),
		SQL.stmt("SELECT count(*) AS n FROM sqlite_master WHERE (type='table' AND name='mechanical_decisions') OR (type='index' AND name='mechanical_one_pending_decision')"),
	]
	var status = SQL.run(path,check,true)
	if not status.get("ok",false):
		return fail("Cannot inspect decision storage.")
	var rows: Array = status["results"][0]
	var objects = DTO.sql_int(status["results"][1][0]["n"])
	if rows.size()==1 and rows[0]["value"]=="1" and objects==2:
		return {"ok":true}
	if not rows.is_empty() or objects!=0:
		return fail("Decision storage is incomplete or unsupported.")
	var schema = STORE.schema_statements(SCHEMA)
	if schema.is_empty():
		return fail("Decision schema resource unavailable.")
	var batch: Array = [SQL.stmt("INSERT INTO meta(key,value) VALUES('decision_schema_guard',(SELECT 'ok' FROM world_state WHERE campaign_id=? AND pending_turn_id IS NULL AND NOT EXISTS(SELECT 1 FROM meta WHERE key='mechanical_decision_schema')))",[campaign_id])]
	batch.append_array(schema)
	batch.append(SQL.stmt("INSERT INTO meta VALUES('mechanical_decision_schema','1')"))
	batch.append(SQL.stmt("DELETE FROM meta WHERE key='decision_schema_guard'"))
	var written = SQL.run(path,batch)
	status=SQL.run(path,check,true)
	if status.get("ok",false) and status["results"][0]==[{"value":"1"}] and DTO.sql_int(status["results"][1][0]["n"])==2:
		return {"ok":true}
	return fail("Decision schema migration could not be confirmed." if written.get("ok",false) else "Decision schema migration rolled back.")

static func continuation_valid(value: Variant) -> bool:
	if not DTO.exact_keys(value,["record_key","remaining_ordinals","effect_ids","action_budget","options"]):
		return false
	if not DTO.bounded_text(value["record_key"],200) or not value["remaining_ordinals"] is Array or value["remaining_ordinals"].size()>32 or not value["effect_ids"] is Array or value["effect_ids"].size()>128 or not value["options"] is Array or value["options"].is_empty() or value["options"].size()>32:
		return false
	var prior = 0
	for ordinal in value["remaining_ordinals"]:
		if not DTO.whole(ordinal,prior+1,10000):
			return false
		prior=int(ordinal)
	var ids = {}
	for id in value["effect_ids"]:
		if not DTO.id_valid(id) or ids.has(id):
			return false
		ids[id]=true
	var seen = {}
	for option in value["options"]:
		if not DTO.bounded_text(option,80) or seen.has(option):
			return false
		seen[option]=true
	var budget = value["action_budget"]
	if budget==null:
		return true
	return DTO.exact_keys(budget,["action","bonus_action","reaction","movement_spent"]) and budget["action"] is bool and budget["bonus_action"] is bool and budget["reaction"] is bool and DTO.whole(budget["movement_spent"],0,100000)

static func open_window(decision: Dictionary) -> Dictionary:
	var keys = ["id","request_id","command_ordinal","window_key","kind","acting_actor_id","choosing_actor_id","opened_revision","continuation"]
	if not DTO.exact_keys(decision,keys) or not DTO.id_valid(decision["id"]) or not DTO.id_valid(decision["request_id"]) or not DTO.id_valid(decision["acting_actor_id"]) or not DTO.id_valid(decision["choosing_actor_id"]) or not DTO.whole(decision["command_ordinal"],1,10000) or not DTO.whole(decision["opened_revision"],0,DTO.MAX_INT-1) or not DTO.bounded_text(decision["window_key"],200) or not decision["kind"] in ["ability_check","saving_throw","reaction","choice"] or not continuation_valid(decision["continuation"]):
		return fail("Invalid decision window.")
	var budget = decision["continuation"]["action_budget"]
	if decision["kind"]=="reaction" and (budget==null or not budget["reaction"]):
		return fail("No verified reaction is available for this window.")
	var args = []
	for key in keys.slice(0,8):
		args.append(decision[key])
	args.append(JSON.stringify(decision["continuation"],"",true,true))
	return {"ok":true,"statement":SQL.stmt("INSERT INTO mechanical_decisions(id,request_id,command_ordinal,window_key,kind,acting_actor_id,choosing_actor_id,opened_revision,continuation_json) VALUES(?,?,?,?,?,?,?,?,?)",args)}

static func read_window(path: String, id: String) -> Dictionary:
	if not DTO.id_valid(id):
		return fail("Invalid decision ID.")
	var response = SQL.run(path,[SQL.stmt("SELECT * FROM mechanical_decisions WHERE id=?",[id])],true)
	if not response.get("ok",false):
		return fail("Cannot read decision window.")
	var rows: Array = response["results"][0]
	if rows.is_empty():
		return {"ok":true,"found":false}
	var row: Dictionary = rows[0]
	var continuation = JSON.parse_string(row["continuation_json"])
	var settled = row["settled_revision"]!=null
	var result = JSON.parse_string(row["result_json"]) if settled else null
	if not continuation_valid(continuation) or (settled and not result is Dictionary):
		return fail("Stored decision window failed validation.")
	row["opened_revision"]=DTO.sql_int(row["opened_revision"])
	row["settled_revision"]=DTO.sql_int(row["settled_revision"])
	row["command_ordinal"]=DTO.sql_int(row["command_ordinal"])
	row.erase("continuation_json")
	row.erase("result_json")
	return {"ok":true,"found":true,"settled":settled,"window":row,"continuation":continuation,"result":result}

static func accept_choice(snapshot: Dictionary, chooser: String, window_key: String, option: String) -> Dictionary:
	if not snapshot.get("ok",false) or not snapshot.get("found",false):
		return fail("Decision window unavailable.")
	var window: Dictionary = snapshot["window"]
	if window["choosing_actor_id"]!=chooser or window["window_key"]!=window_key or not option in snapshot["continuation"]["options"]:
		return fail("Decision actor, trigger window or choice does not match.")
	if snapshot["settled"]:
		if window["selected_option"]!=option:
			return fail("This decision already settled with a different option.")
		return {"ok":true,"replayed":true,"result":snapshot["result"],"revision":window["settled_revision"]}
	return {"ok":true,"replayed":false,"continuation":snapshot["continuation"].duplicate(true)}

# The guard and settlement are appended to the same batch as the choice's
# verified effects and world revision change. Stale or duplicate writes abort.
static func settle(snapshot: Dictionary, chooser: String, window_key: String, option: String, revision: int, result: Dictionary) -> Dictionary:
	var accepted = accept_choice(snapshot,chooser,window_key,option)
	if not accepted.get("ok",false) or accepted["replayed"]:
		return accepted
	var window: Dictionary = snapshot["window"]
	if window["opened_revision"]!=revision or not DTO.whole(revision,0,DTO.MAX_INT-1):
		return fail("Stale decision revision.")
	var data = JSON.stringify(result,"",true,true)
	if data.length()>65536:
		return fail("Decision result exceeds the receipt limit.")
	var id: String = window["id"]
	return {"ok":true,"statements":[
		SQL.stmt("INSERT INTO meta(key,value) VALUES('decision_settlement_guard',(SELECT 'ok' FROM mechanical_decisions d JOIN world_state w ON w.revision=d.opened_revision WHERE d.id=? AND d.choosing_actor_id=? AND d.window_key=? AND d.opened_revision=? AND d.settled_revision IS NULL AND EXISTS(SELECT 1 FROM json_each(d.continuation_json,'$.options') WHERE value=?)))",[id,chooser,window_key,revision,option]),
		SQL.stmt("UPDATE mechanical_decisions SET settled_revision=?,selected_option=?,result_json=? WHERE id=?",[revision+1,option,data,id]),
		SQL.stmt("DELETE FROM meta WHERE key='decision_settlement_guard'"),
	]}

static func pending_for_request(path: String, request_id: String) -> Dictionary:
	if not DTO.id_valid(request_id):
		return fail("Invalid decision request identity.")
	var response = SQL.run(path,[SQL.stmt("SELECT id FROM mechanical_decisions WHERE request_id=? AND settled_revision IS NULL",[request_id])],true)
	if not response.get("ok",false):
		return fail("Cannot recover pending decision.")
	var rows: Array = response["results"][0]
	return {"ok":true,"found":false} if rows.is_empty() else read_window(path,rows[0]["id"])
