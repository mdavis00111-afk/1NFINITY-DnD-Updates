extends RefCounted
## Canonical read projection over verified legacy settlements. It has no write path.

const SESSION = preload("res://persistence/gameplay_session.gd")
const TURN = preload("res://turns/turn_store.gd")
const PACK = preload("res://turns/agent_packets.gd")

static func read(campaign_id: String,request_id: String) -> Dictionary:
	var session = SESSION.new()
	var settlement = session.settlement(campaign_id,request_id)
	if not settlement.get("ok",false) or not settlement.get("found",false):
		return settlement
	var request: Dictionary = settlement["request"]
	var event_id: Variant = settlement["event_id"]
	var logical: Variant = settlement["logical_turn_id"]
	var result = {
		"ok":true,"found":true,"version":1,
		"request_id":request_id,"campaign_id":campaign_id,"actor_id":request["actor_id"],
		"kind":request["kind"],"status":settlement["status"],
		"prior_revision":request["expected_revision"],"settled_revision":settlement["revision"],
		"settlement_event_id":event_id,"logical_turn_id":logical,"profile":null,
		"mechanical_revision":null,
		"rolls":[],"outcomes":[],"changes":[],"resources":{},"rule_refs":[],"table":{},
	}
	var stored: Dictionary = settlement["result"]
	if logical!=null and settlement["status"] in ["accepted_pending","committed"]:
		var adopted = TURN.new().receipt_by_id(campaign_id,logical)
		if not adopted.get("ok",false):
			return adopted
		if not adopted.get("found",false) and settlement["status"]=="accepted_pending":
			return result
		if not adopted.get("found",false) or adopted["narration_event_id"]!=event_id:
			return {"ok":false,"error":"Mechanical receipt and settlement disagree."}
		var receipt: Dictionary=adopted["receipt"]
		if receipt["prior_revision"]!=request["expected_revision"]:
			return {"ok":false,"error":"Mechanical receipt revision does not match its request."}
		result["mechanical_revision"]=receipt["next_revision"]
		result["rolls"]=receipt["rolls"]
		result["outcomes"]=receipt["results"]
		result["changes"]=receipt["effects"]
		result["rule_refs"]=receipt["rule_refs"]
		if event_id!=null:
			var public_receipt = PACK.public_receipt(receipt)
			result["table"]={"rolls":public_receipt["rolls"],"outcomes":public_receipt["results"],"changes":public_receipt["effects"],"rule_refs":public_receipt["rule_refs"]}
	elif settlement["status"]=="committed":
		result["mechanical_revision"]=settlement["revision"]
		result["rolls"]=stored.get("rolls",[])
		result["outcomes"]=stored.get("results",[])
		result["changes"]=stored.get("changes",[])
		result["resources"]=stored.get("resources",{})
		result["rule_refs"]=stored.get("rule_refs",[])
		# Legacy handlers have distinct payloads. Only shared, explicit fields may
		# enter table projections until a record supplies canonical selectors.
		if request["kind"]=="item_use" and stored.get("profile") is String:
			result["profile"]=stored["profile"]
			result["table"]={"rolls":result["rolls"],"changes":result["changes"],"rule_refs":result["rule_refs"]}
			if stored.has("combat_budget"):
				result["resources"]={"spent":stored["combat_budget"]}
				result["table"]["resources"]=result["resources"]
		if request["kind"]=="roll_dice":
			result["table"]={"rolls":result["rolls"]}
	if not result["table"].is_empty():
		var state = session.token(campaign_id)
		if not state.get("ok",false):
			return state
		if not session.public_source(session.source(state,event_id)):
			result["table"]={}
	return result

static func table_fields(receipt: Dictionary,selectors: Array) -> Dictionary:
	var fields = {}
	if receipt.get("status")!="committed":
		return fields
	var verified: Dictionary = receipt.get("table",{})
	for entry in selectors:
		var field = entry.get("field","")
		if entry.get("visibility")=="table" and entry.get("selector")=={"field":field} and verified.has(field):
			fields[field]=verified[field]
	return fields.duplicate(true)
