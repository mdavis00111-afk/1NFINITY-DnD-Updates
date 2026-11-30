extends RefCounted
## Trusted local persistence service. No provider-facing generic SQL endpoint.
## All C2 writes use one canonical world revision and durable request settlement.
const SQL = preload("res://systems/sqlite.gd")
const COMBAT_ATTACK = preload("res://turns/combat_attack.gd")
const COMBAT_DEATH = preload("res://turns/combat_death.gd")
const BASE = preload("res://campaigns/campaign_store.gd")
const TURN = preload("res://turns/turn_store.gd")
const WORLD = preload("res://world/world_store.gd")
const DTO = preload("res://world/world_dto.gd")
const UI = preload("res://gameplay/ui_intents.gd")
const EVENT = "(SELECT event_id FROM gameplay_requests WHERE request_id=?)"
const VERSION = "2"
# Local trusted adapter only. Default C2 administrative operations take no time.
var action_seconds: int = 0

func fail(message: String) -> Dictionary:
	return {"ok":false,"error":message}

func make_id() -> String:
	return Crypto.new().generate_random_bytes(16).hex_encode()

func path(id: String) -> String:
	return BASE.new().path_for(id)

func token(id: String) -> Dictionary:
	return TURN.new().snapshot(id,true)

func read(state: Dictionary, statements: Array) -> Dictionary:
	return WORLD.new().read_sets(state,statements)

func request_valid(request: Variant,version: String = VERSION) -> bool:
	return DTO.exact_keys(request,["schema_version","campaign_id","actor_id","expected_revision","request_id","kind","args"]) and request["schema_version"]==version and DTO.id_valid(request["campaign_id"]) and DTO.id_valid(request["actor_id"]) and DTO.id_valid(request["request_id"]) and DTO.whole(request["expected_revision"],0,DTO.MAX_INT-2) and DTO.bounded_text(request["kind"],80) and request["args"] is Dictionary and json_safe(request) and JSON.stringify(request,"",true,true).length()<=65536 and typed_equal(request,JSON.parse_string(JSON.stringify(request,"",true,true)))

# Compare requests in the same JSON representation used by durable storage.
# Godot JSON decodes numbers as floats, including nested integer operands.
func same_request(a: Variant,b: Variant) -> bool:
	if not a is Dictionary or not b is Dictionary:
		return false
	var left = JSON.new()
	var right = JSON.new()
	if not request_valid(a,str(a.get("schema_version",""))) or not request_valid(b,str(b.get("schema_version",""))):
		return false
	if not a["schema_version"] in ["1","2"] or not b["schema_version"] in ["1","2"]:
		return false
	if not json_safe(a) or not json_safe(b):
		return false
	if left.parse(JSON.stringify(a,"",true,true))!=OK or right.parse(JSON.stringify(b,"",true,true))!=OK:
		return false
	return left.data is Dictionary and right.data is Dictionary and typed_equal(a,b) and typed_equal(a,left.data) and typed_equal(b,right.data)

# Compare numeric leaves without coercing strings or booleans.
func typed_equal(a: Variant,b: Variant) -> bool:
	if typeof(a) in [TYPE_INT,TYPE_FLOAT] and typeof(b) in [TYPE_INT,TYPE_FLOAT]:
		return json_safe(a) and json_safe(b) and float(a)==float(b)
	if typeof(a)!=typeof(b):
		return false
	if a is Dictionary:
		if a.size()!=b.size():
			return false
		for key in a:
			if not b.has(key) or not typed_equal(a[key],b[key]):
				return false
		return true
	if a is Array:
		if a.size()!=b.size():
			return false
		for i in range(a.size()):
			if not typed_equal(a[i],b[i]):
				return false
		return true
	return a==b

# Reject values that JSON cannot represent losslessly as request operands.
func json_safe(value: Variant) -> bool:
	match typeof(value):
		TYPE_NIL, TYPE_BOOL, TYPE_STRING:
			return true
		TYPE_INT, TYPE_FLOAT:
			return is_finite(float(value)) and float(value)>-9007199254740992.0 and float(value)<9007199254740992.0
		TYPE_ARRAY:
			for item in value:
				if not json_safe(item):
					return false
			return true
		TYPE_DICTIONARY:
			for key in value:
				if not key is String or not json_safe(value[key]):
					return false
			return true
	return false

func settlement(id: String,request_id: String) -> Dictionary:
	if not DTO.id_valid(request_id):
		return fail("Invalid request identity.")
	var state = token(id)
	if not state.get("ok",false):
		return state
	var readback = read(state,[SQL.stmt("SELECT * FROM gameplay_requests WHERE request_id=? AND actor_id=?",[request_id,state["actor_id"]])])
	if not readback.get("ok",false):
		return readback
	if readback["sets"][0].is_empty():
		return {"ok":true,"found":false}
	var row: Dictionary = readback["sets"][0][0]
	var request = JSON.parse_string(row["request_payload"])
	var result = JSON.parse_string(row["result_payload"])
	if not (request_valid(request,"1") or request_valid(request,"2")) or not result is Dictionary or request["request_id"]!=request_id or request["campaign_id"]!=id or request["actor_id"]!=state["actor_id"] or request["kind"]!=row["kind"]:
		return fail("Corrupt request settlement.")
	# The persisted request and its relational settlement must agree. A failed
	# read is not evidence of absence and cannot authorize replay or another roll.
	var expected_revision = DTO.sql_int(row["expected_revision"])
	var settled_revision = DTO.sql_int(row["settled_revision"])
	var event_id = DTO.sql_int(row["event_id"])
	var logical = row["logical_turn_id"]
	var status = row["status"]
	if expected_revision==null or expected_revision!=request["expected_revision"] or settled_revision==null or settled_revision<expected_revision or settled_revision>state["revision"] or (logical!=null and not DTO.id_valid(logical)) or not status in ["accepted_pending","committed","rejected","cancelled"]:
		return fail("Request settlement revision or identity mismatch.")
	if status=="accepted_pending" and (logical==null or settled_revision!=expected_revision or row["event_id"]!=null):
		return fail("Invalid pending request settlement.")
	if status=="committed" and (event_id==null or event_id<1 or (logical!=null and (result.get("turn_id")!=logical or result.get("narration_event_id")!=event_id))):
		return fail("Committed request provenance mismatch.")
	if status in ["rejected","cancelled"] and row["event_id"]!=null:
		return fail("Invalid terminal request settlement.")
	return {"ok":true,"found":true,"request":request,"status":status,"logical_turn_id":logical,"revision":settled_revision,"event_id":event_id,"result":result}

# All mutations are only called with locally validated, already adjudicated
# requests. Merely constructing an envelope does not establish authorization.
func roll_requested_dice(id: String,request: Dictionary) -> Dictionary:
	var ctx=begin(id,request,"roll_dice",["count","sides","modifier"])
	if not ctx.get("ok",false) or ctx.get("replayed",false):
		return ctx
	var a=request["args"]
	if not DTO.whole(a["count"],1,100) or not DTO.whole(a["sides"],4,100) or not int(a["sides"]) in [4,6,8,10,12,20,100] or not DTO.whole(a["modifier"],-1000,1000):
		return fail("Invalid requested dice.")
	var values: Array=[]
	var total=int(a["modifier"])
	for i in range(int(a["count"])):
		var value=randi_range(1,int(a["sides"]))
		values.append(value)
		total+=value
	action_seconds=0
	return _commit(ctx,[],{"kind":"roll_dice","rolls":[{"roll_id":make_id(),"sides":a["sides"],"values":values,"modifier":a["modifier"],"total":total}]},"Requested dice rolled.")

func begin(id: String,request: Dictionary,kind: String,fields: Array) -> Dictionary:
	if not request_valid(request) or request["campaign_id"]!=id or request["kind"]!=kind or not DTO.exact_keys(request["args"],fields):
		return fail("Invalid C2 request envelope.")
	var state = token(id)
	if not state.get("ok",false):
		return state
	if request["actor_id"]!=state["actor_id"]:
		return fail("Wrong controlled actor.")
	var prior = settlement(id,request["request_id"])
	if not prior.get("ok",false):
		return prior
	if prior.get("found",false):
		if not same_request(prior["request"],request):
			return fail("Request ID already used with different arguments.")
		return {"ok":true,"replayed":true,"settlement":prior,"result":prior["result"]}
	if state["revision"]!=request["expected_revision"] or state["pending_turn_id"]!=null:
		return fail("Stale revision or committed narration pending.")
	var busy = read(state,[SQL.stmt("SELECT request_id FROM gameplay_requests WHERE status='accepted_pending' LIMIT 1")])
	if not busy.get("ok",false) or not busy["sets"][0].is_empty():
		return fail("Another request is pending.")
	return {"ok":true,"state":state,"request":request}

func source(state: Dictionary,event_id: Variant) -> Dictionary:
	if not DTO.whole(event_id,1):
		return {}
	var r = read(state,[SQL.stmt("SELECT id,kind,turn,payload FROM events WHERE id=?",[int(event_id)])])
	if not r.get("ok",false) or r["sets"][0].size()!=1:
		return {}
	var row: Dictionary = r["sets"][0][0]
	row["data"]=JSON.parse_string(row["payload"])
	return row if row["data"] is Dictionary else {}

func public_source(event: Dictionary) -> bool:
	var data = event.get("data",{})
	return event.get("kind") in ["campaign_created","narration","mechanical_receipt","gameplay_change"] and data is Dictionary and data.get("visibility","player")=="player"

# Private helper, commands are built ONLY by reviewed local code. No external
# request accepts SQL, actor patches or raw effects.
func _commit(context: Dictionary,commands: Array,result_data: Dictionary,message: String,visibility: String = "player") -> Dictionary:
	var state: Dictionary = context["state"]
	var request: Dictionary = context["request"]
	var id = state["campaign_id"]
	var rid = request["request_id"]
	if not visibility in ["player","private"] or not DTO.bounded_text(message,4000) or not DTO.whole(state["revision"],0,DTO.MAX_INT-2):
		return fail("Invalid local event.")
	var turn = TURN.new()
	var batch: Array = [turn.guard(state)]
	batch.append_array(turn.inventory_guards(state))
	batch.append(SQL.stmt("INSERT INTO meta(key,value) VALUES('c2_request_guard',(SELECT 'ok' WHERE EXISTS(SELECT 1 FROM meta WHERE key='gameplay_schema' AND value='1') AND NOT EXISTS(SELECT 1 FROM gameplay_requests WHERE status='accepted_pending' OR request_id=?)))",[rid]))
	if not DTO.whole(action_seconds,0,86400) or (state["elapsed_seconds"]!=null and not DTO.whole(int(state["elapsed_seconds"])+action_seconds)):
		return fail("Invalid deterministic action duration.")
	var elapsed = null if state["elapsed_seconds"]==null else int(state["elapsed_seconds"])+action_seconds
	var game_time = "Unspecified" if elapsed==null else "Elapsed "+str(elapsed)+" seconds (tracked epoch)"
	if action_seconds>0:
		result_data=result_data.duplicate(true)
		result_data["elapsed_seconds"]=action_seconds
	batch.append(SQL.stmt("INSERT INTO events(turn,game_time,kind,payload) VALUES(?,?,'gameplay_change',?)",[state["turn"],game_time,JSON.stringify({"request_id":rid,"kind":request["kind"],"text":message,"visibility":visibility,"location_id":state["location_id"]})]))
	batch.append(SQL.stmt("INSERT INTO gameplay_requests(request_id,actor_id,kind,expected_revision,status,request_payload,result_payload,settled_revision,event_id) VALUES(?,?,?,?,'committed',?,?,?,last_insert_rowid())",[rid,state["actor_id"],request["kind"],state["revision"],JSON.stringify(request,"",true,true),JSON.stringify(result_data,"",true,true),state["revision"]+1]))
	batch.append_array(commands)
	batch.append_array(objective_progress_commands(state,rid))
	batch.append_array(kill_progress_commands(rid))
	batch.append(SQL.stmt("UPDATE world_state SET revision=revision+1,elapsed_seconds=? WHERE campaign_id=?",[elapsed,id]))
	batch.append(SQL.stmt("DELETE FROM meta WHERE key='c2_request_guard'"))
	batch.append(SQL.stmt("DELETE FROM meta WHERE key='turn_write_guard'"))
	var saved = SQL.run(path(id),batch)
	if not saved.get("ok",false):
		var prior = settlement(id,rid)
		if prior.get("found",false) and same_request(prior["request"],request) and prior["status"]=="committed":
			return {"ok":true,"replayed":true,"result":prior["result"],"revision":prior["revision"]}
		return fail("Transaction rejected or unconfirmed; look up request before retry.")
	var confirmed=settlement(id,rid)
	if not confirmed.get("found",false) or not same_request(confirmed["request"],request) or confirmed["status"]!="committed":
		return fail("Transaction acknowledged but settlement readback unavailable; recover by request ID. "+str(confirmed.get("error","Request identity or status mismatch.")))
	return {"ok":true,"replayed":false,"result":confirmed["result"],"revision":confirmed["revision"],"event_id":confirmed["event_id"]}

# C3/C4 durable adoption only. A local controller must first validate the exact
# v1 intent and assign a logical turn. This does not run mechanics or narrate.
func adopt(id: String,request: Dictionary,turn_id: String) -> Dictionary:
	if not request_valid(request,"1") or not UI.FIELDS.has(request["kind"]) or not DTO.exact_keys(request["args"],UI.FIELDS[request["kind"]]) or request["kind"] in ["retry","cancel"]:
		return fail("Invalid local adoption.")
	return _adopt(id,request,turn_id)

# C3 registry calls this only after exact semantic tool validation. This is
# not a generic provider endpoint or proof of player intent.
func adopt_tool(id: String,request: Dictionary,turn_id: String) -> Dictionary:
	if not request_valid(request) or not request["kind"] in ["ability_check","skill_check","saving_throw","observe","conversation","wait","move","travel","object_check"]:
		return fail("Not a registered adopted mechanical action.")
	return _adopt(id,request,turn_id)

func _adopt(id: String,request: Dictionary,turn_id: String) -> Dictionary:
	if request["campaign_id"]!=id or not DTO.id_valid(turn_id):
		return fail("Invalid adoption identity.")
	var state = token(id)
	if not state.get("ok",false) or request["actor_id"]!=state.get("actor_id"):
		return fail("Campaign or actor unavailable.")
	var prior = settlement(id,request["request_id"])
	if not prior.get("ok",false):
		return prior
	if prior.get("found",false):
		return prior if same_request(prior["request"],request) and prior["logical_turn_id"]==turn_id else fail("Request already bound.")
	if state["revision"]!=request["expected_revision"] or state["pending_turn_id"]!=null:
		return fail("Cannot adopt stale or pending request.")
	var batch = [TURN.new().guard(state),SQL.stmt("INSERT INTO meta(key,value) VALUES('c2_adopt_guard',(SELECT 'ok' WHERE NOT EXISTS(SELECT 1 FROM gameplay_requests WHERE status='accepted_pending' OR logical_turn_id=?) AND NOT EXISTS(SELECT 1 FROM turn_receipts WHERE turn_id=?)))",[turn_id,turn_id]),SQL.stmt("INSERT INTO gameplay_requests(request_id,actor_id,kind,expected_revision,logical_turn_id,status,request_payload,result_payload,settled_revision) VALUES(?,?,?,?,?,'accepted_pending',?,'{}',?)",[request["request_id"],state["actor_id"],request["kind"],state["revision"],turn_id,JSON.stringify(request,"",true,true),state["revision"]]),SQL.stmt("DELETE FROM meta WHERE key='c2_adopt_guard'"),SQL.stmt("DELETE FROM meta WHERE key='turn_write_guard'")]
	var saved = SQL.run(path(id),batch)
	var confirmed = settlement(id,request["request_id"])
	if confirmed.get("found",false) and same_request(confirmed["request"],request) and confirmed["logical_turn_id"]==turn_id:
		return confirmed
	return fail("Adoption not confirmed; reconcile request before resolving.") if not saved.get("ok",false) else fail("Adoption readback unavailable.")

func adoption_binding(id: String,request_id: String,turn_id: String) -> Dictionary:
	var prior = settlement(id,request_id)
	if not prior.get("found",false) or prior["status"]!="accepted_pending" or prior["logical_turn_id"]!=turn_id:
		return fail("Exact pending adoption unavailable.")
	var state = token(id)
	if not state.get("ok",false):
		return state
	var result = read(state,[SQL.stmt("SELECT request_payload FROM gameplay_requests WHERE request_id=? AND status='accepted_pending' AND logical_turn_id=?",[request_id,turn_id])])
	if not result.get("ok",false) or result["sets"][0].size()!=1:
		return fail("Adoption readback changed.")
	return {"ok":true,"binding":{"request_id":request_id,"request_payload":result["sets"][0][0]["request_payload"]}}

# Receipt-backed final settlement; no second outcome or revision increment.
# Cancellation/rejection is only permitted after the trusted controller proves
# there is no prepared/ambiguous receipt in memory, and durable SQL agrees.
func settle_adopted(id: String,request_id: String,status: String,local_no_prepared: bool = false) -> Dictionary:
	if not status in ["committed","rejected","cancelled"]:
		return fail("Invalid settlement status.")
	var prior = settlement(id,request_id)
	if not prior.get("found",false):
		return fail("Adopted request unavailable.")
	if prior["status"]!="accepted_pending":
		return prior if prior["status"]==status else fail("Terminal settlement is immutable.")
	var state = token(id)
	if not state.get("ok",false) or not DTO.id_valid(prior["logical_turn_id"]):
		return fail("Adopted turn unavailable.")
	var turn_id = prior["logical_turn_id"]
	var event_id: Variant = null
	var receipt = TURN.new().receipt_by_id(id,turn_id)
	if not receipt.get("ok",false):
		return receipt
	var result_data: Dictionary = {}
	if status=="committed":
		if not receipt.get("found",false) or receipt.get("narration_event_id")==null or state["pending_turn_id"]!=null or receipt["receipt"]["prior_revision"]!=prior["request"]["expected_revision"]:
			return fail("Committed narrated receipt not established.")
		event_id=receipt["narration_event_id"]
		result_data={"turn_id":turn_id,"narration_event_id":event_id}
	elif not local_no_prepared or receipt.get("found",false) or state["pending_turn_id"]!=null:
		return fail("Cannot discard a prepared or committed outcome.")
	var batch = [TURN.new().guard(state),SQL.stmt("INSERT INTO meta(key,value) VALUES('c2_settle_guard',(SELECT 'ok' FROM gameplay_requests WHERE request_id=? AND logical_turn_id=? AND status='accepted_pending' AND actor_id=?))",[request_id,turn_id,state["actor_id"]])]
	if status=="committed":
		batch.append(SQL.stmt("INSERT INTO meta(key,value) VALUES('c2_receipt_guard',(SELECT 'ok' FROM turn_narrations WHERE turn_id=? AND event_id=?))",[turn_id,event_id]))
	else:
		batch.append(SQL.stmt("INSERT INTO meta(key,value) VALUES('c2_receipt_guard',(SELECT 'ok' WHERE NOT EXISTS(SELECT 1 FROM turn_receipts WHERE turn_id=?)))",[turn_id]))
	batch.append(SQL.stmt("UPDATE gameplay_requests SET status=?,result_payload=?,settled_revision=?,event_id=? WHERE request_id=?",[status,JSON.stringify(result_data,"",true,true),state["revision"],event_id,request_id]))
	for key in ["c2_settle_guard","c2_receipt_guard","turn_write_guard"]:
		batch.append(SQL.stmt("DELETE FROM meta WHERE key=?",[key]))
	SQL.run(path(id),batch)
	var confirmed = settlement(id,request_id)
	return confirmed if confirmed.get("found",false) and confirmed["status"]==status else fail("Settlement not confirmed; retry lookup.")


# Successful idempotent identity reuse with a NEW request ID still gets a
# durable settlement, but does not create a false narrative event or revision.
func _reuse(ctx: Dictionary,result_data: Dictionary,event_id: Variant) -> Dictionary:
	var state: Dictionary = ctx["state"]
	var request: Dictionary = ctx["request"]
	if not DTO.whole(event_id,1) or source(state,event_id).is_empty():
		return fail("Reuse provenance unavailable.")
	var batch = [TURN.new().guard(state),SQL.stmt("INSERT INTO meta(key,value) VALUES('c2_reuse_guard',(SELECT 'ok' WHERE NOT EXISTS(SELECT 1 FROM gameplay_requests WHERE status='accepted_pending' OR request_id=?)))",[request["request_id"]]),SQL.stmt("INSERT INTO gameplay_requests(request_id,actor_id,kind,expected_revision,status,request_payload,result_payload,settled_revision,event_id) VALUES(?,?,?,?,'committed',?,?,?,?)",[request["request_id"],state["actor_id"],request["kind"],state["revision"],JSON.stringify(request,"",true,true),JSON.stringify(result_data,"",true,true),state["revision"],int(event_id)]),SQL.stmt("DELETE FROM meta WHERE key='c2_reuse_guard'"),SQL.stmt("DELETE FROM meta WHERE key='turn_write_guard'")]
	SQL.run(path(state["campaign_id"]),batch)
	var prior = settlement(state["campaign_id"],request["request_id"])
	if prior.get("found",false) and same_request(prior["request"],request) and prior["status"]=="committed":
		return {"ok":true,"replayed":true,"result":prior["result"],"revision":prior["revision"]}
	return fail("Reuse settlement not confirmed.")

# Trusted local encounter lifecycle. Not a provider tool. Existing encounter
# table and C2 transaction/settlement are the sole persistence authority.
const INITIATIVE = preload("res://turns/combat_initiative.gd")

func encounter_read(id: String) -> Dictionary:
	var state = token(id)
	if not state.get("ok",false):
		return state
	return _encounter_read(state)

func _encounter_read(state: Dictionary) -> Dictionary:
	var q = read(state,[SQL.stmt("SELECT id,status,payload FROM encounters WHERE status NOT IN ('resolved','completed','closed','defeated')")])
	if not q.get("ok",false):
		return q
	var rows: Array = q["sets"][0]
	if rows.is_empty():
		return {"ok":true,"encounter":{}}
	if rows.size()!=1:
		return fail("Multiple unresolved encounters require review.")
	var row: Dictionary = rows[0]
	var e = JSON.parse_string(row["payload"])
	if not e is Dictionary or e.get("version")!="combat-1" or e.get("id")!=row["id"] or e.get("status")!=row["status"] or not e.get("entries") is Array or not e.get("order") is Array or not e.get("groups") is Array:
		return fail("Unsupported or invalid encounter record.")
	if e["status"]=="active":
		if not DTO.whole(e.get("round"),1) or not DTO.whole(e.get("cursor"),0,e["order"].size()-1) or not INITIATIVE.resolve_order(e["groups"],e["order"]) or e.get("active_actor_id")!=e["order"][int(e["cursor"])]:
			return fail("Invalid encounter turn state.")
	elif e["status"]!="initiative_pending":
		return fail("Unsupported encounter status.")
	if not _encounter_resources_valid(e):
		return fail("Encounter turn resources missing or invalid; review required.")
	return {"ok":true,"encounter":e,"raw":row["payload"]}

# A conversation entry with no mechanical operation uses the usual
# settlement and narration link. This request is internal to the controller.
func combat_observe(id: String, request: Dictionary) -> Dictionary:
	var ctx = begin(id,request,"combat_observe",["encounter_id"])
	if not ctx.get("ok",false) or ctx.get("replayed",false):
		return ctx
	var encounter = _encounter_read(ctx["state"])
	if not encounter.get("ok",false) or encounter["encounter"].get("id")!=request["args"]["encounter_id"]:
		return fail("Combat conversation is no longer active.")
	return _commit(ctx,[],{},"Combat conversation recorded.")

func encounter_start(id: String, request: Dictionary, automatic_order: bool=false, confirmed_allies: Variant=null) -> Dictionary:
	var ctx = begin(id,request,"encounter_start",["participant_ids"])
	if not ctx.get("ok",false) or ctx.get("replayed",false):
		return ctx
	var state: Dictionary = ctx["state"]
	var ids = request["args"]["participant_ids"]
	if not ids is Array or ids.size()<2 or ids.size()>64 or not state["actor_id"] in ids:
		return fail("Encounter requires local participants including the controlled actor.")
	var current = _encounter_read(state)
	if not current.get("ok",false) or not current["encounter"].is_empty():
		return fail("An unresolved encounter already exists or cannot be read.")
	var seen: Dictionary = {}
	var queries: Array = []
	for actor in ids:
		if not DTO.id_valid(actor) or seen.has(actor):
			return fail("Invalid or duplicate participant.")
		seen[actor]=true
		queries.append(SQL.stmt("SELECT id,payload FROM actors WHERE id=? AND location_id=?",[actor,state["location_id"]]))
	var q = read(state,queries)
	if not q.get("ok",false):
		return q
	var entries: Array = []
	var resources: Dictionary = {}
	var commands: Array = [SQL.stmt("INSERT INTO meta(key,value) VALUES('combat_guard',(SELECT 'ok' WHERE NOT EXISTS(SELECT 1 FROM encounters WHERE status NOT IN ('resolved','completed','closed','defeated'))))"),SQL.stmt("DELETE FROM meta WHERE key='combat_guard'")]
	for rows in q["sets"]:
		if rows.size()!=1:
			return fail("Participant is missing or not at the current location.")
		var row: Dictionary = rows[0]
		var a = JSON.parse_string(row["payload"])
		if not a is Dictionary or not a.get("ability_scores") is Dictionary or not DTO.whole(a["ability_scores"].get("dex"),1,30):
			return fail("Participant Dexterity unavailable.")
		var combat = a.get("combat",{})
		if not combat is Dictionary or not DTO.whole(combat.get("hp_current"),1) or not combat.get("conditions") is Array or not combat.get("active_effects",[]) is Array or not DTO.whole(combat.get("exhaustion",0),0,5):
			return fail("Participant initiative effects or HP require review.")
		resources[row["id"]]={"action":true,"bonus_action":true,"reaction":true,"movement_spent":0}
		# Context-dependent conditions and feature bonuses require later coverage.
		for condition in combat["conditions"]:
			if condition!="poisoned":
				return fail("Participant condition requires initiative review.")
		var equipment = a.get("equipment",{})
		if not equipment is Dictionary or not equipment.get("armor_penalty",false) is bool:
			return fail("Participant equipment requires review.")
		var disadvantage = combat.get("exhaustion",0)>=1 or "poisoned" in combat["conditions"] or equipment.get("armor_penalty",false)
		entries.append(INITIATIVE.initiative(row["id"],floori((int(a["ability_scores"]["dex"])-10)/2.0),"disadvantage" if disadvantage else "normal"))
		commands.append(SQL.stmt("INSERT INTO meta(key,value) VALUES('combat_guard',(SELECT 'ok' FROM actors WHERE id=? AND location_id=? AND payload=?))",[row["id"],state["location_id"],row["payload"]]))
		commands.append(SQL.stmt("DELETE FROM meta WHERE key='combat_guard'"))
	var groups = INITIATIVE.ordered_groups(entries)
	if groups.is_empty():
		return fail("Initiative ordering failed.")
	var allied_ids: Array = [state["actor_id"]]
	if confirmed_allies!=null:
		if not confirmed_allies is Array or not state["actor_id"] in confirmed_allies or confirmed_allies.size()>=ids.size() or not confirmed_allies.all(func(id): return id in ids and confirmed_allies.count(id)==1):
			return fail("Confirmed sides require unique local allies and at least one opponent.")
		allied_ids=confirmed_allies.duplicate()
	else:
		var party = read(state,[SQL.stmt("SELECT actor_id FROM party_members WHERE status='member'")])
		if not party.get("ok",false):
			return party
		for member in party["sets"][0]:
			if member["actor_id"] in ids:
				allied_ids.append(member["actor_id"])
	var e = {"allied_ids":allied_ids,"version":"combat-1","id":make_id(),"status":"initiative_pending","entries":entries,"groups":groups,"order":[],"round":0,"cursor":0,"active_actor_id":null,"resources":resources}
	var tied = false
	for group in groups:
		tied = tied or group["actor_ids"].size()>1
		e["order"].append_array(group["actor_ids"])
	if automatic_order:
		e["order"]=automatic_initiative_order(groups)
		_encounter_activate(e)
	elif tied:
		e["order"]=[]
	else:
		_encounter_activate(e)
	commands.append(SQL.stmt("INSERT INTO encounters(id,status,payload) VALUES(?,?,?)",[e["id"],e["status"],JSON.stringify(e)]))
	return _commit(ctx,commands,{"encounter":e},"Encounter initiative recorded.","player")

static func automatic_initiative_order(groups: Array) -> Array:
	var order: Array = []
	for group in groups:
		var tied: Array = group["actor_ids"].duplicate()
		tied.sort()
		order.append_array(tied)
	return order

func _encounter_activate(e: Dictionary) -> void:
	e["status"]="active"
	e["round"]=1
	e["cursor"]=0
	e["active_actor_id"]=e["order"][0]

func encounter_order(id: String, request: Dictionary) -> Dictionary:
	var ctx = begin(id,request,"encounter_order",["encounter_id","order"])
	if not ctx.get("ok",false) or ctx.get("replayed",false):
		return ctx
	var current = _encounter_read(ctx["state"])
	if not current.get("ok",false):
		return current
	var e: Dictionary = current["encounter"]
	var order = request["args"]["order"]
	if e.get("id")!=request["args"]["encounter_id"] or e.get("status")!="initiative_pending" or not order is Array:
		return fail("No matching pending initiative.")
	for actor in order:
		if not DTO.id_valid(actor):
			return fail("Invalid initiative actor.")
	if not INITIATIVE.resolve_order(e["groups"],order):
		return fail("Only tied initiative positions may be reordered.")
	e["order"]=order.duplicate()
	_encounter_activate(e)
	return _encounter_save(ctx,current,e,"Initiative ties resolved.")

func encounter_advance(id: String, request: Dictionary) -> Dictionary:
	var ctx = begin(id,request,"encounter_advance",["encounter_id","active_actor_id"])
	if not ctx.get("ok",false) or ctx.get("replayed",false):
		return ctx
	var current = _encounter_read(ctx["state"])
	if not current.get("ok",false):
		return current
	var e: Dictionary = current["encounter"]
	if e.get("id")!=request["args"]["encounter_id"] or e.get("status")!="active" or e.get("active_actor_id")!=request["args"]["active_actor_id"]:
		return fail("Encounter or active combatant changed.")
	var death_states: Dictionary = e.get("death_states",{})
	if death_states.get(ctx["state"]["actor_id"],{}).get("state")=="dead":
		return fail("Player death confirmed; encounter advancement stopped.")
	var found=false
	for _step in range(e["order"].size()):
		e["cursor"]=int(e["cursor"])+1
		if e["cursor"]==e["order"].size():
			e["cursor"]=0
			e["round"]=int(e["round"])+1
		e["active_actor_id"]=e["order"][e["cursor"]]
		if death_states.get(e["active_actor_id"],{}).get("state")!="dead":
			found=true
			break
	if not found:
		return fail("No surviving combatant; encounter completion required.")
	var resources: Dictionary = e["resources"][e["active_actor_id"]]
	resources["action"]=true
	resources["bonus_action"]=true
	resources["reaction"]=true
	resources["movement_spent"]=0
	if e.has("turn_flags"):
		e["turn_flags"].erase(e["active_actor_id"])
	var commands: Array = []
	var saves: Array = []
	var deaths: Dictionary = e.get("death_states",{})
	var actor_id: String = e["active_actor_id"]
	var death: Dictionary = deaths.get(actor_id,{})
	if not death.is_empty():
		if not COMBAT_DEATH.valid(death):
			return fail("Invalid encounter death state.")
		if death["state"]=="dying":
			var q = read(ctx["state"],[SQL.stmt("SELECT payload FROM actors WHERE id=? AND location_id=?",[actor_id,ctx["state"]["location_id"]])])
			if not q.get("ok",false) or q["sets"][0].size()!=1:
				return fail("Dying actor unavailable.")
			var raw: String = q["sets"][0][0]["payload"]
			var actor = JSON.parse_string(raw)
			if not actor is Dictionary or not actor.get("combat") is Dictionary:
				return fail("Invalid dying actor.")
			var combat: Dictionary = actor["combat"]
			if combat.get("hp_current")!=0 or not combat.get("conditions") is Array or not "unconscious" in combat["conditions"]:
				return fail("Dying actor HP or condition mismatch.")
			var face = randi_range(1,20)
			var next = COMBAT_DEATH.death_save(death,face)
			if not next.get("ok",false):
				return fail("Death save rejected.")
			deaths[actor_id]=next
			e["death_states"]=deaths
			saves.append({"actor_id":actor_id,"round":e["round"],"face":face,"outcome":next})
			if next["state"]=="alive":
				combat["hp_current"]=1
				combat["conditions"].erase("unconscious")
			commands.append(SQL.stmt("INSERT INTO meta(key,value) VALUES('combat_guard',(SELECT 'ok' FROM actors WHERE id=? AND payload=?))",[actor_id,raw]))
			commands.append(SQL.stmt("UPDATE actors SET payload=? WHERE id=?",[JSON.stringify(actor),actor_id]))
			commands.append(SQL.stmt("DELETE FROM meta WHERE key='combat_guard'"))
			if next["state"]=="dead" and actor_id!=ctx["state"]["actor_id"]:
				commands.append_array(_retire_dead_npc(actor_id,e["id"],ctx["state"]["location_id"],next))
			death=next
		if death["state"]!="alive":
			resources["action"]=false
			resources["bonus_action"]=false
			resources["reaction"]=false
	commands.append(SQL.stmt("INSERT INTO meta(key,value) VALUES('combat_guard',(SELECT 'ok' FROM encounters WHERE id=? AND payload=?))",[e["id"],current["raw"]]))
	commands.append(SQL.stmt("UPDATE encounters SET payload=? WHERE id=?",[JSON.stringify(e),e["id"]]))
	commands.append(SQL.stmt("DELETE FROM meta WHERE key='combat_guard'"))
	return _commit(ctx,commands,{"encounter":e,"death_saves":saves},"Combat turn advanced.","player")

func _encounter_save(ctx: Dictionary,current: Dictionary,e: Dictionary,message: String) -> Dictionary:
	var commands = [SQL.stmt("INSERT INTO meta(key,value) VALUES('combat_guard',(SELECT 'ok' FROM encounters WHERE id=? AND payload=?))",[e["id"],current["raw"]]),SQL.stmt("UPDATE encounters SET status=?,payload=? WHERE id=?",[e["status"],JSON.stringify(e),e["id"]]),SQL.stmt("DELETE FROM meta WHERE key='combat_guard'")]
	if e.get("completion",{}).get("victory",false):
		for defeated_id in e["completion"]["defeated_actor_ids"]:
			commands.insert(1,SQL.stmt("UPDATE loot_containers SET visibility='player' WHERE source_kind='encounter_outcome' AND source_actor_id=? AND location_id=? AND status='available'",[defeated_id,ctx["state"]["location_id"]]))
	return _commit(ctx,commands,{"encounter":e},message,"player" if ctx["request"]["kind"] in ["encounter_order","encounter_action"] else "private")

# Resources are budgets, not permission to perform an arbitrary action.
# Only trusted mechanical handlers may call consumption after checking legality.
func _encounter_resources_valid(e: Dictionary) -> bool:
	var resources = e.get("resources")
	if not resources is Dictionary or resources.size()!=e["entries"].size():
		return false
	for entry in e["entries"]:
		if not entry is Dictionary or not resources.has(entry.get("actor_id")):
			return false
		var r = resources[entry["actor_id"]]
		if not DTO.exact_keys(r,["action","bonus_action","reaction","movement_spent"]) or not r["action"] is bool or not r["bonus_action"] is bool or not r["reaction"] is bool or not DTO.whole(r["movement_spent"],0):
			return false
	return true

# Build a resource change in memory for inclusion in the same transaction as
# the eventual mechanical effect. No standalone provider-facing spending API.
# Movement cost must already include terrain and other applicable modifiers.
func encounter_spend_resource(e: Dictionary,actor_id: String,kind: String,cost: int = 0,speed_limit: int = 0) -> bool:
	if e.get("status")!="active" or not _encounter_resources_valid(e) or not e["resources"].has(actor_id):
		return false
	if kind!="reaction" and e["active_actor_id"]!=actor_id:
		return false
	if e.get("death_states",{}).get(actor_id,{}).get("state","alive")!="alive":
		return false
	if e.get("death_states",{}).values().any(func(d): return not COMBAT_DEATH.valid(d)):
		return false
	var r: Dictionary = e["resources"][actor_id]
	if kind=="movement":
		var extra: int = speed_limit if e.get("turn_flags",{}).get(actor_id,{}).get("dash",false) else 0
		if cost<=0 or speed_limit<0 or cost>speed_limit+extra-int(r["movement_spent"]):
			return false
		r["movement_spent"]=int(r["movement_spent"])+cost
		return true
	if not kind in ["action","bonus_action","reaction"] or cost!=0 or not r[kind]:
		return false
	r[kind]=false
	return true

# Trusted local lifecycle operation. The caller must establish that hostilities
# have ended; this does not itself kill, move, surrender or loot any actor.
# Keep the final encounter record for recovery and later loot presentation.
func encounter_action(id: String, request: Dictionary) -> Dictionary:
	var ctx = begin(id,request,"encounter_action",["encounter_id","actor_id","action"])
	if not ctx.get("ok",false) or ctx.get("replayed",false):
		return ctx
	var current = _encounter_read(ctx["state"])
	if not current.get("ok",false):
		return current
	var e: Dictionary = current["encounter"]
	var args: Dictionary = request["args"]
	if e.get("id")!=args["encounter_id"] or e.get("active_actor_id")!=args["actor_id"] or not args["action"] in ["dash","disengage"]:
		return fail("Unsupported action or inactive combatant.")
	var q = read(ctx["state"],[SQL.stmt("SELECT payload FROM actors WHERE id=? AND location_id=?",[args["actor_id"],ctx["state"]["location_id"]])])
	if not q.get("ok",false) or q["sets"][0].size()!=1:
		return fail("Combat actor unavailable.")
	var actor = JSON.parse_string(q["sets"][0][0]["payload"])
	if not actor is Dictionary or not actor.get("combat") is Dictionary:
		return fail("Invalid combat actor.")
	var combat: Dictionary = actor["combat"]
	if not DTO.whole(combat.get("hp_current"),1) or not combat.get("conditions") is Array or not combat["conditions"].is_empty() or not combat.get("active_effects") is Array or not combat["active_effects"].is_empty():
		return fail("Actor conditions require a dedicated handler.")
	if not encounter_spend_resource(e,args["actor_id"],"action"):
		return fail("Action unavailable.")
	var flags: Dictionary = e.get("turn_flags",{})
	var actor_flags: Dictionary = flags.get(args["actor_id"],{})
	actor_flags[args["action"]]=true
	flags[args["actor_id"]]=actor_flags
	e["turn_flags"]=flags
	return _encounter_save(ctx,current,e,"Combat action recorded: "+args["action"])

func encounter_complete(id: String, request: Dictionary) -> Dictionary:
	var ctx = begin(id,request,"encounter_complete",["encounter_id","active_actor_id","reason"])
	if not ctx.get("ok",false) or ctx.get("replayed",false):
		return ctx
	var current = _encounter_read(ctx["state"])
	if not current.get("ok",false):
		return current
	var e: Dictionary = current["encounter"]
	var args: Dictionary = request["args"]
	if e.get("status")!="active" or e.get("id")!=args["encounter_id"] or e.get("active_actor_id")!=args["active_actor_id"]:
		return fail("Encounter or active combatant changed.")
	if not args["reason"] in ["defeat","surrender","retreat","hostilities_ended"]:
		return fail("Invalid encounter completion reason.")
	var deaths: Dictionary = e.get("death_states",{})
	var player_state: String = deaths.get(ctx["state"]["actor_id"],{}).get("state","alive")
	if player_state=="dead":
		return fail("Confirmed player death requires the death workflow.")
	var allies = read(ctx["state"],[SQL.stmt("SELECT actor_id FROM party_members WHERE status='member'")])
	if not allies.get("ok",false):
		return allies
	var allied_ids: Array = [ctx["state"]["actor_id"]]
	for row in allies["sets"][0]:
		allied_ids.append(row["actor_id"])
	allied_ids=e.get("allied_ids",allied_ids)
	var victory: bool = args["reason"]=="defeat" and player_state=="alive"
	var defeated: Array = []
	if victory:
		for participant in e["order"]:
			if participant in allied_ids:
				continue
			if deaths.get(participant,{}).get("state")!="dead":
				victory=false
				break
			defeated.append(participant)
		victory=victory and not defeated.is_empty()
	if args["reason"]=="defeat" and not victory:
		return fail("Victory requires verified defeat of the opposing combatants.")
	var escaped: bool = args["reason"]=="retreat" and player_state=="alive"
	if args["reason"]=="retreat" and not escaped:
		return fail("An incapacitated controlled actor cannot independently retreat.")
	var fallen_enemies: Array = []
	var fallen_allies: Array = []
	for participant in e["order"]:
		if deaths.get(participant,{}).get("state")=="dead":
			if participant in allied_ids:
				fallen_allies.append(participant)
			else:
				fallen_enemies.append(participant)
	e["status"]="completed"
	e["completion"]={"reason":args["reason"],"round":e["round"],"last_active_actor_id":e["active_actor_id"],"victory":victory,"escaped":escaped,"defeated_actor_ids":fallen_enemies,"fallen_allied_ids":fallen_allies,"loot_eligible":victory}
	e["active_actor_id"]=null
	e["outcome_pending"]=true
	return _encounter_save(ctx,current,e,"Encounter completed.")

# Read-only aftermath for Adventure DM; no inferred loot, time or casualties.
func latest_combat_aftermath(state: Dictionary) -> Dictionary:
	var q = read(state,[SQL.stmt("SELECT payload FROM encounters WHERE status='completed' AND json_extract(payload,'$.outcome_pending')=0 ORDER BY rowid DESC LIMIT 1")])
	if not q.get("ok",false):
		return q
	if q["sets"][0].is_empty():
		return {"ok":true,"aftermath":{}}
	var e = JSON.parse_string(q["sets"][0][0]["payload"])
	if not e is Dictionary or not e.get("completion") is Dictionary:
		return fail("Invalid completed combat aftermath.")
	return {"ok":true,"aftermath":{"encounter_id":e["id"],"completion":e["completion"],"participant_ids":e.get("order",[]),"allied_ids":e.get("allied_ids",[]),"death_states":e.get("death_states",{})}}

# Only newly completed outcomes are marked pending; legacy saves are unchanged.
func pending_outcome(state: Dictionary) -> Dictionary:
	var q=read(state,[SQL.stmt("SELECT id,payload FROM encounters WHERE status='completed' AND json_extract(payload,'$.outcome_pending')=1 ORDER BY rowid DESC LIMIT 1")])
	if not q.get("ok",false):
		return q
	if q["sets"][0].is_empty():
		return {"ok":true,"encounter":{}}
	var row=q["sets"][0][0]
	var e=JSON.parse_string(row["payload"])
	if not e is Dictionary or e.get("id")!=row["id"] or not e.get("completion") is Dictionary:
		return fail("Invalid pending outcome.")
	return {"ok":true,"encounter":e}

func acknowledge_outcome(id: String,request: Dictionary) -> Dictionary:
	var ctx=begin(id,request,"outcome_acknowledge",["encounter_id"])
	if not ctx.get("ok",false) or ctx.get("replayed",false):
		return ctx
	var eid=request["args"]["encounter_id"]
	var q=read(ctx["state"],[SQL.stmt("SELECT payload FROM encounters WHERE id=? AND status='completed'",[eid])])
	if not q.get("ok",false) or q["sets"][0].size()!=1:
		return fail("Outcome unavailable.")
	var raw=q["sets"][0][0]["payload"]
	var e=JSON.parse_string(raw)
	if not e is Dictionary or e.get("outcome_pending")!=true:
		return fail("Outcome already acknowledged or unavailable.")
	var commands=[SQL.stmt("INSERT INTO meta(key,value) VALUES('outcome_guard',(SELECT 'ok' FROM encounters WHERE id=? AND payload=?))",[eid,raw]),SQL.stmt("UPDATE encounters SET payload=json_set(payload,'$.outcome_pending',json('false')) WHERE id=?",[eid]),SQL.stmt("DELETE FROM meta WHERE key='outcome_guard'")]
	var completion: Dictionary = e["completion"]
	var facts: Array = []
	var casualties: Array = completion.get("defeated_actor_ids",[])+completion.get("fallen_allied_ids",[])
	for casualty in casualties:
		var person = read(ctx["state"],[SQL.stmt("SELECT payload FROM actors WHERE id=?",[casualty])])
		if not person.get("ok",false) or person["sets"][0].size()!=1:
			return fail("Combat casualty identity unavailable.")
		var actor = JSON.parse_string(person["sets"][0][0]["payload"])
		if not actor is Dictionary:
			return fail("Combat casualty record invalid.")
		facts.append({"event":"death","actor_id":casualty,"name":str(actor.get("name",""))})
	var narrative = {"result":"victory" if completion.get("victory",false) else ("escape" if completion.get("escaped",false) else "combat ended"),"facts":facts,"reason":completion.get("reason",""),"loot_selection_finished":true,"location_id":ctx["state"]["location_id"]}
	return _commit(ctx,commands,{"encounter_id":eid,"completion":completion,"participant_ids":e.get("order",[]),"death_states":e.get("death_states",{}),"location_id":ctx["state"]["location_id"],"narrative_aftermath":narrative},"Combat and loot selection completed.","player")

# Read a specific completed encounter without reopening it or changing state.
func encounter_completed_read(id: String, encounter_id: String) -> Dictionary:
	if not DTO.id_valid(encounter_id):
		return fail("Invalid encounter identity.")
	var state = token(id)
	if not state.get("ok",false):
		return state
	var q = read(state,[SQL.stmt("SELECT payload FROM encounters WHERE id=? AND status='completed'",[encounter_id])])
	if not q.get("ok",false):
		return q
	if q["sets"][0].size()!=1:
		return fail("Completed encounter not found.")
	var e = JSON.parse_string(q["sets"][0][0]["payload"])
	if not e is Dictionary or e.get("version")!="combat-1" or e.get("id")!=encounter_id or e.get("status")!="completed" or not e.get("completion") is Dictionary or not e.get("entries") is Array or not _encounter_resources_valid(e):
		return fail("Invalid completed encounter record.")
	return {"ok":true,"encounter":e}

# Trusted resolved attack specification only. Not a registry or AI operation.
# Future weapon/spell handlers must derive every spec field from owned gear,
# rules and verified context. Reject unsupported zero-HP transitions for now.
# Provider selects identities only; all numerical inputs come from pinned rules and saved actors.
# Player sheets store proficiency. Generated combatants keep the pinned CR
# on their instance sheet, including campaigns created before this release.
func combat_proficiency(actor: Dictionary, stored_sheet: Variant) -> int:
	var bonus=actor.get("proficiency_bonus")
	if DTO.whole(bonus,2,9):
		return int(bonus)
	var sheet=JSON.parse_string(stored_sheet) if stored_sheet is String else {}
	var challenge=sheet.get("stat_block",{}).get("challenge_rating") if sheet is Dictionary else null
	if challenge is String:
		match challenge:
			"1/8","1/4","1/2": return 2
		if challenge.is_valid_float():
			challenge=challenge.to_float()
	if DTO.number(challenge,0,30):
		return maxi(2,ceili(float(challenge)/4.0)+1)
	return 0

func encounter_attack(id: String,request: Dictionary) -> Dictionary:
	var ctx=begin(id,request,"encounter_attack",["encounter_id","attacker_id","target_id","weapon_instance_id"])
	if not ctx.get("ok",false) or ctx.get("replayed",false):
		return ctx
	var a: Dictionary=request["args"]
	var state: Dictionary=ctx["state"]
	var selected=a["weapon_instance_id"]
	var q=read(state,[SQL.stmt("SELECT a.payload AS actor,g.sheet,d.catalog_id,d.catalog_category,d.catalog_revision,d.origin,d.name,d.attributes,e.grip,i.id AS instance_id,i.condition,i.attunement,d.id AS definition_id FROM actors a LEFT JOIN actor_instances g ON g.actor_id=a.id LEFT JOIN equipment_assignments e ON e.actor_id=a.id AND e.slot IN ('main_hand','off_hand') LEFT JOIN item_instances i ON i.id=e.instance_id AND i.actor_id=a.id LEFT JOIN item_definitions d ON d.id=i.definition_id WHERE a.id=? AND a.location_id=? ORDER BY CASE e.slot WHEN 'main_hand' THEN 0 ELSE 1 END",[a["attacker_id"],state["location_id"]])])
	if not q.get("ok",false):
		return q
	var equipped: Array=q["sets"][0]
	if equipped.is_empty():
		return {"ok":false,"code":"ineligible","error":"The attacking combatant is unavailable."}
	var actor=JSON.parse_string(equipped[0]["actor"])
	if not actor is Dictionary:
		return fail("Invalid attacking combatant record.")
	var mods=actor.get("ability_modifiers",{})
	var proficiency=combat_proficiency(actor,equipped[0]["sheet"])
	if not mods is Dictionary or not DTO.whole(mods.get("str"),-5,10) or proficiency==0:
		return {"ok":false,"code":"unsupported","error":"Authoritative attack statistics unavailable."}
	var row: Dictionary={}
	var weapon: Dictionary={}
	for candidate in equipped:
		if selected==null or candidate["instance_id"]==null:
			continue
		var attributes=JSON.parse_string(candidate["attributes"]) if candidate["attributes"] is String else null
		if selected==candidate["instance_id"] or (selected=="equipped" and attributes is Dictionary and (attributes.has("weapon_category") or attributes.get("category")=="weapon")):
			row=candidate
			weapon=attributes if attributes is Dictionary else {}
			break
	if row.is_empty():
		if selected!=null and selected!="equipped":
			return {"ok":false,"code":"ineligible","error":"The combatant does not have that weapon equipped."}
		var strength=int(mods["str"])
		var modifier_result = _catalogue_attack_modifier(strength,proficiency)
		if not modifier_result.get("ok",false):
			return modifier_result
		var unarmed_spec={"modifier":modifier_result["modifier"],"advantage":false,"disadvantage":false,"count":0,"sides":0,"damage_modifier":1+strength,"damage_type":"bludgeoning","resistant":false,"vulnerable":false,"immune":false}
		return _apply_encounter_attack(ctx,a,unarmed_spec,"player","Unarmed strike")
	var catalog=preload("res://persistence/item_catalog.gd").new()
	if weapon.is_empty() or row["condition"] in ["damaged","broken"]:
		return {"ok":false,"code":"ineligible","error":"The equipped weapon is not usable."}
	var custom: bool=row["origin"]=="custom"
	var attack_bonus: int=0
	var damage_bonus: int=0
	var properties: Array=[]
	var weapon_profile: Dictionary={}
	if custom:
		if not catalog.custom_valid(weapon):
			return fail("Invalid stored custom definition.")
		var attrs=weapon.get("mechanical_attributes")
		if not attrs is Dictionary or not attrs.get("damage") is Dictionary:
			return fail("Item has no validated attack damage.")
		var range_data=attrs.get("range_feet")
		if range_data!=null and int(range_data["normal"])>10:
			return fail("Ranged attack handling required.")
		for property in weapon["properties"]:
			properties.append(str(property).strip_edges().to_lower())
		for effect in weapon.get("effects",[]):
			if effect["requires_attunement"] and row["attunement"]!="attuned":
				continue
			match effect["kind"]:
				"attack_bonus": attack_bonus+=int(effect["parameters"]["amount"])
				"damage_bonus": damage_bonus+=int(effect["parameters"]["amount"])
				"extra_damage_on_hit": return fail("Item requires additional damage packet handling.")
	else:
		if row["origin"]!="official" or row["catalog_category"]!="equipment" or row["catalog_revision"]!=preload("res://rules/catalog.gd").REVISION or not typed_equal(weapon,catalog.official("equipment",row["catalog_id"])):
			return fail("Unverified official weapon.")
		var record = preload("res://rules/mechanics_catalogue.gd").lookup("equipment",row["catalog_id"])
		if not record.get("executable",false):
			return fail("Canonical weapon profile unavailable.")
		var projected = preload("res://rules/mechanical_executor.gd").weapon_profile(record["profile"],row["grip"]=="two_handed")
		if not projected["ok"]:
			return projected
		weapon_profile=projected["weapon"]
		if weapon_profile["attack_kind"]!="Melee":
			return fail("Ranged attacks require verified distance and applicable ammunition handling.")
		properties=weapon_profile["properties"]
	if "special" in properties or ("heavy" in properties and actor.get("size","").to_lower() in ["small","tiny"]):
		return fail("Weapon requires additional combat rules.")
	var profs=actor.get("proficiency_ids",[])
	if not profs is Array or not DTO.whole(mods.get("dex"),-5,10):
		return {"ok":false,"code":"unsupported","error":"Authoritative attack statistics unavailable."}
	var mod=int(mods["str"])
	if "finesse" in properties:
		mod=maxi(mod,int(mods["dex"]))
	var proficient= str(weapon_profile.get("category","")).to_lower()+"-weapons" in profs
	for pid in profs:
		var record=catalog.official("proficiencies",str(pid))
		if record.get("reference",{}).get("index")==row["catalog_id"]:
			proficient=true
	var count: int
	var sides: int
	var dtype: String
	if custom:
		var damage: Dictionary=weapon["mechanical_attributes"]["damage"]
		count=int(damage["count"])
		sides=int(damage["sides"])
		dtype=damage["type"]
		proficient=row["definition_id"] in profs
	else:
		var damage = weapon_profile["damage"]
		if not damage is Dictionary or int(damage["fixed"])!=0:
			return fail("Unsupported weapon damage.")
		count=int(damage["count"])
		sides=int(damage["sides"])
		dtype=damage["type"]
		if row["sheet"] is String:
			var sheet=JSON.parse_string(row["sheet"])
			if sheet is Dictionary:
				proficient=proficient or sheet.get("stat_block",{}).get("actions",[]).any(func(action): return str(action.get("name","")).nocasecmp_to(row["name"])==0)
	var modifier_result = _catalogue_attack_modifier(mod,proficiency if proficient else 0)
	if not modifier_result.get("ok",false):
		return modifier_result
	var spec={"modifier":int(modifier_result["modifier"])+attack_bonus,"advantage":false,"disadvantage":false,"count":count,"sides":sides,"damage_modifier":mod+damage_bonus,"damage_type":dtype,"resistant":false,"vulnerable":false,"immune":false}
	return _apply_encounter_attack(ctx,a,spec,"player",row["name"])

func _catalogue_attack_modifier(ability_modifier: int, proficiency_modifier: int) -> Dictionary:
	var record = preload("res://rules/mechanics_catalogue.gd").lookup("rule-sections","making-an-attack")
	if not record.get("ok",false) or not record.get("executable",false):
		return fail("Attack modifier record unavailable.")
	return preload("res://rules/mechanical_executor.gd").attack_modifier(record["profile"],ability_modifier,proficiency_modifier)

func encounter_resolved_attack(id: String,request: Dictionary,spec: Dictionary) -> Dictionary:
	var ctx = begin(id,request,"encounter_resolved_attack",["encounter_id","attacker_id","target_id","spec"])
	if not ctx.get("ok",false) or ctx.get("replayed",false):
		return ctx
	var args: Dictionary = request["args"]
	if not typed_equal(args["spec"],spec):
		return fail("Attack specification is not bound to request.")
	return _apply_encounter_attack(ctx,args,spec,"private")

func _apply_encounter_attack(ctx: Dictionary,args: Dictionary,spec: Dictionary,visibility: String,weapon: String="") -> Dictionary:
	if not DTO.exact_keys(spec,["modifier","advantage","disadvantage","count","sides","damage_modifier","damage_type","resistant","vulnerable","immune"]):
		return fail("Attack specification is not bound to request.")
	for key in ["advantage","disadvantage","resistant","vulnerable","immune"]:
		if not spec[key] is bool:
			return fail("Invalid attack flags.")
	for key in ["modifier","count","sides","damage_modifier"]:
		if not DTO.whole(spec[key],-30,100):
			return fail("Invalid attack number.")
	if not spec["damage_type"] is String:
		return fail("Invalid damage type.")
	var current = _encounter_read(ctx["state"])
	if not current.get("ok",false):
		return current
	var e: Dictionary = current["encounter"]
	var attacker = args["attacker_id"]
	var target = args["target_id"]
	if not DTO.id_valid(attacker) or not DTO.id_valid(target) or attacker==target or e.get("id")!=args["encounter_id"] or e.get("status")!="active" or e.get("active_actor_id")!=attacker or not e["resources"].has(target):
		return fail("Invalid combat participants or turn.")
	var state: Dictionary = ctx["state"]
	var q = read(state,[SQL.stmt("SELECT id,kind,payload FROM actors WHERE id=? AND location_id=?",[attacker,state["location_id"]]),SQL.stmt("SELECT id,kind,payload FROM actors WHERE id=? AND location_id=?",[target,state["location_id"]])])
	if not q.get("ok",false):
		return q
	var actors: Array = []
	var commands: Array = []
	for rows in q["sets"]:
		if rows.size()!=1:
			return fail("Combat participant is not local.")
		var row: Dictionary = rows[0]
		var actor = JSON.parse_string(row["payload"])
		if not actor is Dictionary or not actor.get("combat") is Dictionary:
			return fail("Invalid combat actor.")
		var combat: Dictionary = actor["combat"]
		if not DTO.whole(combat.get("hp_max"),1) or not DTO.whole(combat.get("hp_current"),0,int(combat["hp_max"])) or not DTO.whole(combat.get("hp_temp",0),0) or not combat.get("conditions") is Array or not combat.get("active_effects",[]) is Array or not combat.get("active_effects",[]).is_empty():
			return fail("Actor effects or HP require a dedicated combat handler.")
		var at_zero: bool = combat["hp_current"]==0
		var prior: Dictionary = e.get("death_states",{}).get(row["id"],{})
		if at_zero and (row["id"]!=target or not COMBAT_DEATH.valid(prior) or not prior["state"] in ["dying","stable"] or combat["conditions"]!=["unconscious"]):
			return fail("Invalid zero HP target.")
		if not at_zero and not combat["conditions"].is_empty():
			return fail("Actor effects or HP require a dedicated combat handler.")
		actors.append(actor)
		commands.append(SQL.stmt("INSERT INTO meta(key,value) VALUES('combat_guard',(SELECT 'ok' FROM actors WHERE id=? AND location_id=? AND payload=?))",[row["id"],state["location_id"],row["payload"]]))
		commands.append(SQL.stmt("DELETE FROM meta WHERE key='combat_guard'"))
	var victim: Dictionary = actors[1]
	var combat: Dictionary = victim["combat"]
	if not weapon.is_empty():
		for key in ["damage_resistances","damage_immunities","damage_vulnerabilities"]:
			if not victim.get(key,[]).is_empty() or not combat.get(key,[]).is_empty():
				return fail("Target requires dedicated damage-type adjudication.")
	if not DTO.whole(combat.get("armor_class"),0,100) or not encounter_spend_resource(e,attacker,"action"):
		return fail("Attack action or target AC unavailable.")
	var result = COMBAT_ATTACK.resolve(int(spec["modifier"]),int(combat["armor_class"]),spec["advantage"],spec["disadvantage"],int(spec["count"]),int(spec["sides"]),int(spec["damage_modifier"]),spec["damage_type"])
	if not result.get("ok",false):
		return result
	var amount = int(result["damage"].get("total",0))
	var damage = COMBAT_ATTACK.damage_projection(amount,int(combat["hp_current"]),int(combat["hp_max"]),int(combat.get("hp_temp",0)),spec["resistant"],spec["vulnerable"],spec["immune"])
	if not damage.get("ok",false):
		return damage
	var death: Dictionary = {}
	if damage["hp_after"]==0 and (damage["hp_before"]>0 or int(damage["overflow"])>0):
		# Ordinary enemies die at zero; special cases need a separate handler.
		if damage["hp_before"]==0:
			death=COMBAT_DEATH.damage_at_zero(e["death_states"][target],int(damage["overflow"]),int(combat["hp_max"]),result["critical"])
		else:
			death=COMBAT_DEATH.at_zero(int(damage["overflow"]),int(combat["hp_max"]),q["sets"][1][0]["kind"]=="enemy",false)
		if not death.get("ok",false):
			return fail("Invalid zero HP outcome.")
		var death_states: Dictionary = e.get("death_states",{})
		death_states[target]=death
		e["death_states"]=death_states
		if death["state"]!="dead" and not "unconscious" in combat["conditions"]:
			combat["conditions"].append("unconscious")
	combat["hp_current"]=damage["hp_after"]
	combat["hp_temp"]=damage["temporary_hp_after"]
	commands.append(SQL.stmt("UPDATE actors SET payload=? WHERE id=?",[JSON.stringify(victim),target]))
	if death.get("state")=="dead" and target!=state["actor_id"]:
		commands.append_array(_retire_dead_npc(target,e["id"],state["location_id"],death))
	commands.append(SQL.stmt("INSERT INTO meta(key,value) VALUES('combat_guard',(SELECT 'ok' FROM encounters WHERE id=? AND payload=?))",[e["id"],current["raw"]]))
	commands.append(SQL.stmt("UPDATE encounters SET payload=? WHERE id=?",[JSON.stringify(e),e["id"]]))
	commands.append(SQL.stmt("DELETE FROM meta WHERE key='combat_guard'"))
	return _commit(ctx,commands,{"encounter":e,"attacker_id":attacker,"target_id":target,"weapon":weapon,"attack_result":result,"damage":damage,"death":death},"Combat attack resolved.",visibility)

# Preserve foreign-key identity for historical records; remove from active location.
# A later schema migration can separate historical identities from living actors.
func _retire_dead_npc(actor_id: String,encounter_id: String,location_id: String,death: Dictionary) -> Array:
	return [SQL.stmt("CREATE TABLE IF NOT EXISTS npc_deaths(actor_id TEXT PRIMARY KEY NOT NULL,encounter_id TEXT NOT NULL,location_id TEXT NOT NULL,actor_snapshot TEXT NOT NULL,outcome TEXT NOT NULL)"),SQL.stmt("INSERT INTO npc_deaths(actor_id,encounter_id,location_id,actor_snapshot,outcome) SELECT id,?,?,payload,? FROM actors WHERE id=? AND kind IN ('npc','enemy') AND location_id=?",[encounter_id,location_id,JSON.stringify(death),actor_id,location_id]),SQL.stmt("INSERT INTO meta(key,value) VALUES('npc_death_guard',(SELECT 'ok' FROM npc_deaths WHERE actor_id=? AND encounter_id=?))",[actor_id,encounter_id]),SQL.stmt("UPDATE party_members SET status='departed' WHERE actor_id=?",[actor_id]),SQL.stmt("INSERT INTO loot_containers(id,location_id,source_kind,source_key,source_actor_id,source_event_id,name,visibility,status) SELECT ?,?,'encounter_outcome',id,id,(SELECT max(id) FROM events),'Recoverable possessions','private','available' FROM actors WHERE id=?",[actor_id,location_id,actor_id]),SQL.stmt("DELETE FROM equipment_assignments WHERE actor_id=?",[actor_id]),SQL.stmt("DELETE FROM equipment_review WHERE actor_id=?",[actor_id]),SQL.stmt("UPDATE item_instances SET actor_id=NULL,container_id=?,attunement=CASE WHEN attunement='attuned' THEN 'unattuned' ELSE attunement END WHERE actor_id=?",[actor_id,actor_id]),SQL.stmt("DELETE FROM inventory WHERE actor_id=?",[actor_id]),SQL.stmt("INSERT INTO loot_currency(container_id,denomination,quantity) SELECT ?,d.denom,COALESCE(json_extract(a.payload,'$.coins.'||d.denom),0) FROM actors a CROSS JOIN (SELECT 'cp' AS denom UNION ALL SELECT 'sp' UNION ALL SELECT 'ep' UNION ALL SELECT 'gp' UNION ALL SELECT 'pp') d WHERE a.id=?",[actor_id,actor_id]),SQL.stmt("UPDATE actors SET payload=json_set(payload,'$.inventory',json('[]'),'$.equipment',json('{}'),'$.coins',json_object('cp',0,'sp',0,'ep',0,'gp',0,'pp',0)) WHERE id=?",[actor_id]),SQL.stmt("UPDATE actors SET location_id=NULL WHERE id=? AND kind IN ('npc','enemy')",[actor_id]),SQL.stmt("CREATE TRIGGER IF NOT EXISTS npc_death_no_relocation BEFORE UPDATE OF location_id ON actors WHEN NEW.location_id IS NOT NULL AND EXISTS(SELECT 1 FROM npc_deaths WHERE actor_id=OLD.id) BEGIN SELECT RAISE(ABORT,'Dead NPC cannot return to active world'); END"),SQL.stmt("DELETE FROM meta WHERE key='npc_death_guard'")]

# Owner-approved local recovery; never exposed as an AI tool.
static func player_death_state(state: Dictionary, encounter: Dictionary) -> String:
	var on_sheet = state.get("actor",{}).get("combat",{}).get("death_state",{})
	var death = encounter.get("death_states",{}).get(state.get("actor_id"),on_sheet)
	return death["state"] if death is Dictionary and COMBAT_DEATH.valid(death) else "alive"

func recovery_destination(state: Dictionary) -> Dictionary:
	var q=read(state,[SQL.stmt("SELECT l.id,l.name FROM locations l JOIN world_discovery d ON d.location_id=l.id WHERE lower(l.kind) IN ('village','town','city') AND d.visibility='player' AND d.last_visit_event_id IS NOT NULL ORDER BY d.last_visit_event_id DESC,l.id LIMIT 1")])
	if not q.get("ok",false) or q["sets"][0].is_empty():
		return fail("No previously visited settlement available.")
	return {"ok":true,"destination":q["sets"][0][0]}

func recover_player(id: String,request: Dictionary) -> Dictionary:
	var ctx=begin(id,request,"death_recovery",["destination_id"])
	if not ctx.get("ok",false) or ctx.get("replayed",false):
		return ctx
	var state=ctx["state"]
	var current=_encounter_read(state)
	if not current.get("ok",false):
		return current
	var e=current["encounter"]
	if player_death_state(state,e)!="dead":
		return fail("Player death not confirmed.")
	var destination=recovery_destination(state)
	if not destination.get("ok",false) or destination["destination"]["id"]!=request["args"]["destination_id"]:
		return fail("Recovery destination changed.")
	var place=destination["destination"]
	var actor=JSON.parse_string(state["actor_payload"])
	var record=JSON.parse_string(state["metadata"])
	if not actor is Dictionary or not record is Dictionary or not actor.get("combat") is Dictionary:
		return fail("Recovery snapshot unavailable.")
	var combat=actor["combat"]
	if not DTO.whole(combat.get("hp_max"),1) or combat.get("hp_current")!=0:
		return fail("Invalid recovery HP.")
	combat["hp_current"]=combat["hp_max"]
	if not combat.get("conditions") is Array:
		return fail("Invalid recovery conditions.")
	combat["conditions"]=combat["conditions"].filter(func(condition): return not condition in ["unconscious","dead"])
	combat.erase("death_state")
	actor["location_id"]=place["id"]
	record["location_id"]=place["id"]
	var commands=[SQL.stmt("UPDATE actors SET location_id=?,payload=? WHERE id=?",[place["id"],JSON.stringify(actor),state["actor_id"]]),SQL.stmt("UPDATE meta SET value=? WHERE key='campaign'",[JSON.stringify(record)])]
	if not e.is_empty():
		e["death_states"].erase(state["actor_id"])
		e["status"]="completed"
		e["active_actor_id"]=null
		e["outcome_pending"]=false
		e["completion"]={"reason":"death_recovery","victory":false,"escaped":false}
		commands.append_array([SQL.stmt("INSERT INTO meta(key,value) VALUES('recovery_guard',(SELECT 'ok' FROM encounters WHERE id=? AND payload=?))",[e["id"],current["raw"]]),SQL.stmt("UPDATE encounters SET status='completed',payload=? WHERE id=?",[JSON.stringify(e),e["id"]]),SQL.stmt("DELETE FROM meta WHERE key='recovery_guard'")])
	return _commit(ctx,commands,{"destination":place},"Recovered at "+str(place["name"])+".")

# Explicit instance bindings, never item-name matching. Run after ownership
# changes inside the same transaction; discovery alone cannot satisfy them.
func objective_binding_schema() -> Dictionary:
	return SQL.stmt("CREATE TABLE IF NOT EXISTS objective_item_bindings(objective_id TEXT PRIMARY KEY REFERENCES story_records(id),instance_id TEXT NOT NULL,actor_id TEXT NOT NULL,completed_event_id INTEGER REFERENCES events(id))")

func objective_progress_commands(state: Dictionary,rid: String) -> Array:
	var eligible = "SELECT b.objective_id FROM objective_item_bindings b JOIN story_records o ON o.id=b.objective_id JOIN story_records q ON q.id=o.parent_id JOIN item_instances i ON i.id=b.instance_id WHERE b.completed_event_id IS NULL AND o.kind='objective' AND o.status='active' AND q.status='active' AND i.actor_id=b.actor_id AND b.actor_id=? AND i.quantity=1"
	return [objective_binding_schema(),
		SQL.stmt("UPDATE objective_item_bindings SET completed_event_id="+EVENT+" WHERE objective_id IN ("+eligible+")",[rid,state["actor_id"]]),
		SQL.stmt("UPDATE story_records SET status='completed',progress_current=progress_max,updated_event_id="+EVENT+" WHERE id IN (SELECT objective_id FROM objective_item_bindings WHERE completed_event_id="+EVENT+")",[rid,rid]),
		SQL.stmt("INSERT INTO story_history(record_id,event_id,request_id,snapshot) SELECT o.id,o.updated_event_id,?,json_object('kind','objective','status','completed','title',o.title,'description',o.description,'progress_current',o.progress_current,'progress_max',o.progress_max,'instance_id',b.instance_id) FROM story_records o JOIN objective_item_bindings b ON b.objective_id=o.id WHERE b.completed_event_id="+EVENT,[rid,rid])]

func kill_binding_schema() -> Dictionary:
	return SQL.stmt("CREATE TABLE IF NOT EXISTS objective_kill_bindings(objective_id TEXT PRIMARY KEY REFERENCES story_records(id),target_actor_id TEXT NOT NULL,completed_event_id INTEGER REFERENCES events(id))")

func kill_progress_commands(rid: String) -> Array:
	return [kill_binding_schema(),
		SQL.stmt("CREATE TABLE IF NOT EXISTS npc_deaths(actor_id TEXT PRIMARY KEY NOT NULL,encounter_id TEXT NOT NULL,location_id TEXT NOT NULL,actor_snapshot TEXT NOT NULL,outcome TEXT NOT NULL)"),
		SQL.stmt("UPDATE objective_kill_bindings SET completed_event_id="+EVENT+" WHERE completed_event_id IS NULL AND EXISTS(SELECT 1 FROM npc_deaths d WHERE d.actor_id=target_actor_id) AND objective_id IN (SELECT o.id FROM story_records o JOIN story_records q ON q.id=o.parent_id WHERE o.kind='objective' AND o.status='active' AND q.status='active')",[rid]),
		SQL.stmt("UPDATE story_records SET status='completed',progress_current=progress_max,updated_event_id="+EVENT+" WHERE id IN (SELECT objective_id FROM objective_kill_bindings WHERE completed_event_id="+EVENT+")",[rid,rid]),
		SQL.stmt("INSERT INTO story_history(record_id,event_id,request_id,snapshot) SELECT o.id,o.updated_event_id,?,json_object('kind','objective','status','completed','title',o.title,'target_actor_id',b.target_actor_id) FROM story_records o JOIN objective_kill_bindings b ON b.objective_id=o.id WHERE b.completed_event_id="+EVENT,[rid,rid])]
func reward_binding_schema() -> Dictionary:
	return SQL.stmt("CREATE TABLE IF NOT EXISTS quest_reward_bindings(quest_id TEXT PRIMARY KEY REFERENCES story_records(id),issuer_id TEXT NOT NULL,gp INTEGER NOT NULL CHECK(gp>0),claimed_event_id INTEGER REFERENCES events(id))")
