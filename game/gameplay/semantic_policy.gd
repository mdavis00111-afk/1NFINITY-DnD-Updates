extends RefCounted
## Local authorization from journal-bound requests and persisted facts.
## C3 independently validates mechanics; provider assessments are never authority.
const REG=preload("res://gameplay/tool_registry.gd")
const CAT=preload("res://rules/catalog.gd")
const DTO=preload("res://world/world_dto.gd")
const SQL=preload("res://systems/sqlite.gd")
const RAW=preload("res://turns/raw_mechanics.gd")
const PACK=preload("res://turns/agent_packets.gd")
const BASE=preload("res://campaigns/campaign_store.gd")
const CHECKS=["ability_check","skill_check","object_check","saving_throw"]
const ROUTES=["move","travel"]
const ROUTINE=["conversation","observe"]
const DIRECT_SAFE=["equip","quick_equip","swap","unequip","reconcile_legacy_slots"]
const DESCRIPTIVE=["define_official","define_custom","actor_generate","loot_discover","story_update"]
var controller: Node
var rule_catalogue = CAT.new()

func source_text(source: Dictionary) -> String:
	var data=source.get("data",{})
	return str(data.get("text",""))

func intent_text(req: Dictionary,job: Dictionary,state: Dictionary) -> String:
	if req["kind"] in DESCRIPTIVE:
		return source_text(controller.registry.session.source(state,req["args"].get("source_event_id")))
	return str(job["intent"]["args"].get("text",JSON.stringify(job["intent"]["args"])))

func rule_shape(req: Dictionary) -> Dictionary:
	if req["kind"] in CHECKS:
		return {"seconds":"nonnegative integer or null if unknown","establish_clock":"false","optional_features_resolved":"true only if actual supported features accounted for","verified_circumstances":req["args"]["circumstances"],"effect_dc":"null except verified existing structured effect"}
	if req["kind"] in ROUTES:
		return {"difficult":"boolean based on actual route/terrain","clearance":"verified_unobstructed_supplied_foot_travel only if established","establish_clock":"false"}
	if req["kind"] in ROUTINE+["wait"]:
		return {"safe_nonmechanical":"true only if no unresolved challenge","seconds":req["args"].get("seconds",0),"establish_clock":"false, or true for explicit known-duration wait starting a local tracked epoch if unknown"}
	return {}

func bound_request(req: Dictionary,job: Dictionary,state: Dictionary) -> bool:
	if req.get("campaign_id")!=state["campaign_id"] or req.get("actor_id")!=state["actor_id"] or req.get("expected_revision")!=state["revision"] or not REG.TOOLS.has(req.get("kind")) or not controller.registry.arguments_valid(req["args"],REG.TOOLS[req["kind"]][0]):
		return false
	if controller.registry.session.same_request(req,job.get("tool")) or controller.registry.session.same_request(req,job.get("story_request")) or controller.registry.session.same_request(req,job.get("consequence_request")):
		return true
	return false

func direct_safe(req: Dictionary,job: Dictionary,state: Dictionary) -> bool:
	if not bound_request(req,job,state) or not controller.registry.noncombat.quiet_context(state):
		return false
	var intent=job["intent"]
	var exact=intent["kind"]==req["kind"] and controller.registry.session.typed_equal(intent["args"],req["args"])
	if req["kind"] in ROUTINE and intent["kind"] in ["chat","travel"] and req["args"]["text"]==intent["args"]["text"] and RAW.actor_ready(state["actor"],false):
		return true
	return exact and req["kind"] in DIRECT_SAFE and controller.registry.noncombat.safe_actor(state)

# Only local state and the exact journal-bound request can authorize mechanics.
func local_decision(req: Dictionary,job: Dictionary,state: Dictionary) -> Dictionary:
	if not bound_request(req,job,state):
		return {"ok":false,"error":"Request identity or campaign revision changed."}
	var kind=req["kind"]
	var args=req["args"]
	var nc=controller.registry.noncombat
	var dm_selected = job.get("dm_selected",false) and controller.registry.session.same_request(req,job.get("tool"))
	if job.get("shared_adventure",false) and controller.registry.session.same_request(req,job.get("story_request")) and controller.committed_job_source(job,state):
		if kind in controller.INBOUND_OPERATIONS:
			dm_selected=controller.discovery_request_valid(req,job,state)
		elif kind=="loot_take_all":
			dm_selected=args["source_event_id"]==job.get("narration_event_id") and args["container_id"]==job.get("award_container")
	if kind=="roll_dice" and job.get("direct_adventure",false) and not nc.quiet_context(state):
		return {"ok":false,"error":"Adventure dice request is unavailable during an encounter."}
	if kind in ["roll_dice","roll_save","roll_check","apply_mechanics"]:
		if job["intent"]["kind"]!="chat" or not controller.registry.session.same_request(req,job.get("tool")):
			return {"ok":false,"error":"Operation must match the current DM action."}
		var current = controller.registry.session._encounter_read(state)
		if not current.get("ok",false):
			return current
		var encounter: Dictionary = current["encounter"]
		var acting_id = state["actor_id"] if encounter.is_empty() else encounter.get("active_actor_id")
		if not DTO.id_valid(acting_id) or (acting_id!=state["actor_id"])!=job.get("automatic_combat",false) or (kind=="apply_mechanics" and args["actor_id"]!=acting_id):
			return {"ok":false,"error":"Active combatant authority changed."}
		if kind=="roll_check" and (encounter.is_empty() or args["actor_id"]!=state["actor_id"]):
			return {"ok":false,"error":"A required check must be for the player in this encounter."}
		if kind in ["roll_check","roll_save"] and not encounter.is_empty() and args["actor_id"]==state["actor_id"] and job.get("confirmed_player_roll")!=req["request_id"]:
			return {"ok":false,"error":"The player must trigger this roll."}
		return {"ok":true,"ruling":{}}
	if kind in ["encounter_order","encounter_advance","encounter_action","encounter_attack","encounter_complete"]:
		if job["intent"]["kind"]!="chat" or not controller.registry.session.same_request(req,job.get("tool")):
			return {"ok":false,"error":"Combat action requires the current DM chat request."}
		var current = controller.registry.session._encounter_read(state)
		if not current.get("ok",false):
			return {"ok":false,"error":"Encounter unavailable."}
		var e: Dictionary = current["encounter"]
		if e.get("id")!=args["encounter_id"]:
			return {"ok":false,"error":"Encounter changed."}
		if kind=="encounter_order":
			return {"ok":true,"ruling":{}} if e.get("status")=="initiative_pending" else {"ok":false,"error":"Initiative already resolved."}
		if e.get("status")!="active" or e.get("active_actor_id")!=args.get("actor_id",args.get("active_actor_id",args.get("attacker_id"))):
			return {"ok":false,"error":"It is not that combatant’s turn."}
		if (e["active_actor_id"]!=state["actor_id"])!=job.get("automatic_combat",false):
			return {"ok":false,"error":"Combatant authority does not match the journaled turn."}
		if e["active_actor_id"]==state["actor_id"] and kind=="encounter_advance" and not job.get("outbound_direct",false):
			return {"ok":false,"error":"Only the player may explicitly end their turn."}
		if kind=="encounter_complete" and (not dm_selected or (args["reason"]=="retreat" and e["active_actor_id"]!=state["actor_id"])):
			return {"ok":false,"error":"Encounter completion needs the current DM adjudication and matching combatant."}
		return {"ok":true,"ruling":{}}
	if not nc.quiet_context(state):
		if not kind in ["spell_cast","item_use","resource_use"] or job.get("automatic_combat",false) or nc.shared_combat_budget({"request":req,"state":state}).is_empty():
			return {"ok":false,"error":"Action unavailable in current encounter context."}
	var ruling: Dictionary={}
	if kind=="quest_claim_reward":
		var q=controller.registry.session.read(state,[SQL.stmt("SELECT id FROM story_records WHERE id=? AND kind='quest' AND visibility='player'",[args["quest_id"]])])
		if job["intent"]["kind"]!="chat" or (not job.get("outbound_direct",false) and not dm_selected) or not q.get("ok",false) or q["sets"][0].size()!=1:
			return {"ok":false,"error":"Public quest and translated player claim required."}
		return {"ok":true,"ruling":{}}
	if kind=="encounter_start":
		if job["intent"]["kind"]!="chat" or (not dm_selected and not controller.registry.session.same_request(req,job.get("tool"))):
			return {"ok":false,"error":"Encounter start requires the current DM chat request."}
		var ids = args["participant_ids"]
		if ids.size()<2 or ids.size()>64 or not state["actor_id"] in ids:
			return {"ok":false,"error":"Encounter requires the player and local opponents."}
		var allies = job.get("confirmed_encounter_allies")
		if allies==null:
			return {"ok":true,"ruling":{}}
		var original: Array=job["discoveries"][int(job["discovery_index"])]["args"]["participant_ids"]
		var resolved: Array=[]
		for ally in allies:
			var index:int=original.find(ally)
			if index<0 or index>=ids.size():
				return {"ok":false,"error":"Confirmed ally is missing from the lineup."}
			resolved.append(ids[index])
		return {"ok":true,"ruling":{"allied_ids":resolved}}
	if kind in DESCRIPTIVE:
		if descriptive_assessment(req,job,state).is_empty():
			return {"ok":false,"error":"Committed descriptive source or staged proposal unavailable."}
	elif kind=="inspect_inscription":
		if job["intent"]["kind"]!="chat" or not job.get("outbound_direct",false):
			return {"ok":false,"error":"Translated player inspection request required."}
		var owned = nc.read_owned(state,state["actor_id"])
		if not owned.get("ok",false):
			return owned
		if not owned["items"].has(args["instance_id"]):
			return {"ok":false,"error":"Selected item is not owned."}
	elif direct_safe(req,job,state):
		if kind in ROUTINE:
			ruling={"safe_nonmechanical":true,"seconds":0,"establish_clock":false}
	elif kind in ["equip","quick_equip","swap","unequip","item_use","item_drop","resource_use","spell_prepare","spell_unprepare","spell_cast"]:
		if not nc.safe_actor(state):
			return {"ok":false,"error":"Actor outside supported noncombat mechanics."}
		# Self-contained handlers independently validate ownership, equipment,
		# target, quantities, resources and the committed preparation window.
		if args.has("target_id") and args["target_id"]!=state["actor_id"]:
			return {"ok":false,"error":"Only explicit self-target use is supported."}
		if args.has("instance_id"):
			var owned=nc.read_owned(state,state["actor_id"])
			if not owned.get("ok",false):
				return {"ok":false,"code":owned.get("code","review_required"),"error":"Authoritative ownership or equipment state unavailable."}
			if not owned["items"].has(args["instance_id"]):
				return {"ok":false,"error":"Selected item is not owned."}
			if args.has("quantity") and args["quantity"]>owned["items"][args["instance_id"]]["quantity"]:
				return {"ok":false,"error":"Requested quantity exceeds owned quantity."}
	elif kind in CHECKS:
		if kind!="ability_check" or not job.get("dm_basic_check",false) or job["intent"]["kind"]!="chat" or args["text"]!=job["intent"]["args"]["text"] or not args["circumstances"].is_empty() or not RAW.actor_ready(state["actor"]):
			return {"ok":false,"error":"This check needs local challenge or feature handling outside the supported basic check."}
		var source = controller.registry.session.source(state,args["source_event_id"])
		if not controller.registry.session.public_source(source) or not controller.registry.source_valid(state,int(args["source_event_id"])):
			return {"ok":false,"error":"The check's local scene evidence is unavailable."}
		if args["skill"]!=null:
			var skill = rule_catalogue.pinned_record("skills", args["skill"])
			if skill.is_empty():
				return {"ok":false,"error":"Pinned skill is unavailable."}
		ruling={"seconds":0,"establish_clock":false,"optional_features_resolved":true,"verified_circumstances":[],"effect_dc":null}
	elif kind in ROUTES:
		if not dm_selected or not job.get("adjudicated_difficult_terrain") is bool:
			return {"ok":false,"error":"Route and hazards need contextual adjudication."}
		ruling={"difficult":job["adjudicated_difficult_terrain"],"clearance":"verified_unobstructed_supplied_foot_travel","establish_clock":false}
	elif kind in ["rest","attune","unattune"]:
		if not dm_selected:
			return {"ok":false,"error":"Uninterrupted rest or attunement needs contextual adjudication."}
	elif kind in ["item_transfer","currency_transfer","party_membership"]:
		var direct_payment: bool = kind=="currency_transfer" and job.get("direct_adventure",false) and controller.registry.session.same_request(req,job.get("tool"))
		if (direct_payment or job.get("shared_adventure",false)) and kind in controller.TRANSFERS and args["from_actor_id"]==state["actor_id"]:
			if not controller.player_consents_to_transfer(job,req):
				return {"ok":false,"error":"Player consent for this exact transfer is missing."}
			if kind=="currency_transfer":
				ruling={"make_change":true}
		if not dm_selected and not (direct_payment and args["from_actor_id"]==state["actor_id"]):
			return {"ok":false,"error":"Participant consent needs contextual adjudication."}
	elif kind in ["loot_pickup","loot_take_all"]:
		if not nc.can_handle_loot(state):
			return {"ok":false,"error":"Actor cannot handle the loot."}
		if dm_selected or (job.get("direct_adventure",false) and controller.registry.session.same_request(req,job.get("tool"))):
			if not controller.registry.source_valid(state,int(args["source_event_id"])):
				return {"ok":false,"error":"Committed local container source unavailable."}
		else:
			var verdict = selected_loot_access(req,job,state)
			if not verdict.get("ok",false):
				return verdict

	elif kind=="object_interact":
		if not dm_selected:
			return {"ok":false,"error":"Unlocked and unobstructed object state is not established."}
	elif kind=="wait":
		if job.get("dm_wait_seconds")!=args["seconds"] or not RAW.actor_ready(state["actor"],false):
			return {"ok":false,"error":"Safe uninterrupted duration is not established locally."}
		ruling={"safe_nonmechanical":true,"seconds":args["seconds"],"establish_clock":state["elapsed_seconds"]==null}
	else:
		return {"ok":false,"error":"Action has no supported local contextual authorization."}
	for section in REG.TOOLS[kind][2]:
		if rule_catalogue.pinned_record("rule-sections", section).is_empty():
			return {"ok":false,"error":"Pinned applicable rule unavailable: "+section}
	return {"ok":true,"ruling":ruling}

# Derive descriptive clearance only from the exact staged proposal and committed public narration.
# The registry still validates the typed operation and performs its own transaction.
func selected_loot_access(req: Dictionary, job: Dictionary, state: Dictionary) -> Dictionary:
	var intent: Dictionary = job["intent"]
	var session = controller.registry.session
	if intent["schema_version"]!="2" or not session.same_request(req,intent):
		return {"ok":false,"error":"Container access needs an explicit selection or contextual adjudication."}
	var args: Dictionary = req["args"]
	var result = session.read(state,[SQL.stmt("SELECT source_kind,source_actor_id FROM loot_containers WHERE id=? AND source_event_id=? AND location_id=? AND visibility='player' AND status='available'",[args["container_id"],int(args["source_event_id"]),state["location_id"]])])
	if not result.get("ok",false):
		return {"ok":false,"code":"unconfirmed","error":"Committed container access unavailable."}
	if result["sets"][0].size()!=1:
		return {"ok":false,"error":"Selected container is no longer available."}
	var container: Dictionary = result["sets"][0][0]
	if container["source_kind"]=="drop" and container["source_actor_id"]==state["actor_id"]:
		return {"ok":true}
	if container["source_kind"]=="encounter_outcome":
		var outcome = session.pending_outcome(state)
		if not outcome.get("ok",false):
			return {"ok":false,"code":"unconfirmed","error":"Committed victory outcome unavailable."}
		var completion = outcome["encounter"].get("completion",{})
		if completion.get("victory",false) and container["source_actor_id"] in completion.get("defeated_actor_ids",[]):
			return {"ok":true}
	return {"ok":false,"error":"Container access needs contextual adjudication."}

func descriptive_assessment(req: Dictionary,job: Dictionary,state: Dictionary) -> Dictionary:
	if not req["kind"] in DESCRIPTIVE or not controller.registry.session.same_request(req,job.get("story_request")) or not bound_request(req,job,state):
		return {}
	if not controller.committed_job_source(job,state) or (req["kind"]!="story_update" and not controller.discovery_request_valid(req,job,state)):
		return {}
	var event_id=job.get("narration_event_id")
	if req["args"].get("source_event_id")!=event_id or not DTO.whole(event_id,1):
		return {}
	var source=controller.registry.session.source(state,event_id)
	if source.get("kind")!="narration" or not controller.registry.session.public_source(source):
		return {}
	var entries=job.get("story",[]) if req["kind"]=="story_update" else job.get("discoveries",[])
	var index=int(job.get("story_index",0)) if req["kind"]=="story_update" else int(job.get("discovery_index",0))
	if index<0 or index>=entries.size():
		return {}
	var entry=entries[index]
	if req["kind"]!="story_update" and entry.get("kind")!=req["kind"]:
		return {}
	var evidence=entry.get("evidence","")
	if not DTO.bounded_text(evidence,2000) or not source_text(source).contains(evidence):
		return {}
	return {"disposition":"supported","intent_evidence":evidence,"context":[{"event_id":event_id,"evidence":evidence}],"ruling":{},"reason":"Committed descriptive proposal; no player resource authorization."}

func review(req: Dictionary,scope: Dictionary,intent: Dictionary) -> Dictionary:
	var out={"request_id":req["request_id"],"campaign_id":req["campaign_id"],"actor_id":req["actor_id"],"expected_revision":req["expected_revision"],"accepted":false,"ruling":{},"reason":"Independent contextual evidence unavailable."}
	var state=controller.registry.session.token(req["campaign_id"])
	var job=controller.active()
	if not state.get("ok",false) or scope.get("location_id")!=state["location_id"] or scope.get("revision")!=state["revision"] or not controller.registry.session.typed_equal(intent,job.get("intent")) or not bound_request(req,job,state):
		return out
	var checked=local_decision(req,job,state)
	if checked.get("ok",false):
		out["accepted"]=true
		out["ruling"]=checked["ruling"]
		out["reason"]="Deterministic local authorization; registered handler validates mechanics."
	else:
		out["reason"]=checked.get("error","Local authorization unavailable.")
	return out

# C4 compatibility callback checks the same durable independent reports.
func review_prose(candidate: Dictionary,_claims: Array,outcome: Dictionary,scene: Dictionary) -> bool:
	var job=controller.active()
	return candidate==job.get("candidate") and controller.reviewed_candidate(job,outcome,scene)
