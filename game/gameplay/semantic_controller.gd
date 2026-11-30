extends "res://gameplay/complete_controller.gd"
const BACKGROUND_JOB = preload("res://systems/background_job.gd")
const NOVEL = preload("res://campaigns/novel_store.gd")
const PERF = preload("res://systems/performance_log.gd")
## Journaled gameplay and Gemini coordination for the campaign workspace.
const ADAPTER=preload("res://gameplay/semantic_adapter.gd")
const POLICY=preload("res://gameplay/semantic_policy.gd")
const REVIEW=preload("res://gameplay/independent_review.gd")
var last_dm_packet: Dictionary={}
var scene_cache_key: Array=[]
var scene_cache: Dictionary={}
var scene_reads=0
var scene_hits=0
const LOCAL_REFRESH_TURNS=15
const MAX_DM_OPERATIONS=16
const INTERACTION=preload("res://persistence/interaction_projection.gd")
var local_memory: Dictionary={}
var local_turns=0
var local_last_request=""
var briefed_encounter=""
const ADVENTURE_DIRECT=["equip","quick_equip","swap","unequip","item_use","item_drop","resource_use","spell_cast","spell_prepare","spell_unprepare","roll_dice","loot_pickup","loot_take_all","inspect_inscription","quest_claim_reward"]
const COMBAT_DIRECT=["encounter_attack","encounter_advance","encounter_action","item_use","spell_cast","resource_use","roll_dice"]
const COMBAT_RETURN=COMBAT_DIRECT+["roll_save","roll_check","apply_mechanics","encounter_complete"]
const TRANSFERS=["item_transfer","currency_transfer"]
const INBOUND_OPERATIONS=["object_interact","item_transfer","currency_transfer","party_membership","rest","attune","unattune","encounter_start"]
const DISCOVERY=["define_official","define_custom","actor_generate","loot_discover"]
const NARRATABLE=["combat_observe","roll_dice","roll_save","apply_mechanics","encounter_attack","quest_claim_reward","outcome_acknowledge","encounter_order","encounter_advance","encounter_action","encounter_start","death_recovery","equip","quick_equip","swap","unequip","attune","unattune","item_use","item_drop","item_transfer","currency_transfer","loot_pickup","loot_take_all","spell_cast","spell_prepare","spell_unprepare","resource_use","rest","object_interact","reconcile_legacy_slots","party_membership"]
var policy=POLICY.new()
var independent=REVIEW.new()
var adapter: Node
# Session-local monotonic timing only. No text, IDs, keys or campaign data
# are included in the samples. Restarted jobs have no fabricated durations.
var timing: Dictionary={}
var timing_samples: Array=[]
const TRANSLATOR_HISTORY_LIMIT = 5

func bind_ai(id: String,context_reviewer: Callable=Callable(),prose_reviewer: Callable=Callable(),transport_factory: Callable=Callable()) -> Dictionary:
	var novel=preload("res://campaigns/novel_store.gd").new()
	var completion=novel.completion_status(id)
	var closing=novel.final_request_status(id)
	if not closing.get("ok",false) or closing.get("pending",false):
		return {"ok":false,"error":"Final chapter pending or unavailable. Open campaign novel to retry."}
	if not completion.get("ok",false) or completion.get("completed",false):
		return {"ok":false,"error":"Campaign completed or completion status unavailable."}
	if not is_inside_tree() or is_instance_valid(adapter):
		return failure("Explicit development AI binding required.")
	policy.controller=self
	independent.controller=self
	if context_reviewer.is_valid() or prose_reviewer.is_valid():
		return failure("C5b binds its actual policy; fixture approval callbacks are not accepted.")
	adapter=ADAPTER.new()
	add_child(adapter)
	if not adapter.attach(self,transport_factory):
		return failure("Semantic adapter unavailable.")
	return bind_campaign(id,policy.review,policy.review_prose)

func matches(identity: Dictionary,stage: String) -> bool:
	return not closed and not running and not notifying and identity==inflight and reload() and not active().is_empty() and registry.session.typed_equal(identity,active().get("attempt")) and identity.get("stage")==stage and active().get("stage")==stage and identity.get("revision")==data["state"]["revision"]

func scene_context(state: Dictionary) -> Dictionary:
	var key=[state["campaign_id"],state["actor_id"],state["revision"],state["pending_turn_id"],state["metadata"],state["location_id"]]
	if key==scene_cache_key and not scene_cache.is_empty():
		scene_hits+=1
		return scene_cache.duplicate(true)
	var result=super.scene_context(state)
	scene_reads+=1
	if result.get("ok",false):
		scene_cache_key=key
		scene_cache=result.duplicate(true)
	return result

func command_catalogue() -> Dictionary:
	return context_builder.catalogue(registry)

# Local inspection uses the same data sent to the existing narration adapter.
# Return a defensive copy only for the active request at its live revision.
func inspect_dm_packet() -> Dictionary:
	if closed or last_dm_packet.is_empty():
		return {}
	var binding = last_dm_packet["binding"]
	var current = registry.session.token(campaign_id)
	var job = active()
	if not current.get("ok",false) or current["revision"]!=binding["revision"] or current["actor_id"]!=binding["actor_id"] or job.get("stage")!="narrate" or job.get("intent",{}).get("request_id")!=binding["intent_request_id"] or not registry.session.typed_equal(job.get("tool"),last_dm_packet["interpreted"]) or not registry.session.typed_equal(job.get("attempt"),inflight) or inflight.get("attempt_id")!=last_dm_packet["outbound"]["attempt_id"]:
		return {}
	return last_dm_packet.duplicate(true)

func interpreter_context(state: Dictionary,job: Dictionary) -> Dictionary:
	var clock = Time.get_ticks_msec()
	var current = registry.session._encounter_read(state)
	if not current.get("ok",false):
		return {}
	var encounter: Dictionary = current["encounter"]
	var packet: Dictionary={}
	if encounter.is_empty():
		packet=context_builder.interpreter_packet(state,job["intent"],registry)
	else:
		var roster=combat_reference_roster(state,encounter["order"])
		if not roster.is_empty():
			packet={"intent":job["intent"],"revision":state["revision"],"references":{"player_id":state["actor_id"]},"combat":{"encounter_id":encounter["id"],"active_actor_id":encounter.get("active_actor_id"),"participants":roster}}
	if not packet.is_empty():
		var applicable = ADVENTURE_DIRECT if encounter.is_empty() else COMBAT_DIRECT
		packet["source"]="player"
		var role_rows=registry.session.read(state,INTERACTION.role_memory_commands(state["actor_id"],str(encounter.get("id","")),true))
		if role_rows.get("ok",false):
			var memory=INTERACTION.memory_source(role_rows["sets"],12000)
			packet["recent_reference"]=translator_history(memory.get("moves",[]))
		if encounter.is_empty():
			var ext = context_view(state).get("interaction_extension",{})
			packet["references"]["local_quests"]=ext.get("public_quests",[]).filter(func(row): return row.get("location_id") in [null,state["location_id"]]).slice(0,12)
		var tools = command_catalogue()["tools"]
		packet["direct_operations"]=tools.filter(func(row): return row["id"] in applicable)
		if encounter.is_empty():
			packet["transfer_operations"]=tools.filter(func(row): return row["id"] in TRANSFERS)
	sample("interpreter_context_build",Time.get_ticks_msec()-clock)
	return packet

static func translator_history(moves: Array) -> Array:
	var messages: Array = []
	for row in moves:
		if not row["player_text"].is_empty():
			messages.append({"speaker":"player","text":row["player_text"]})
		if not row["text"].is_empty():
			messages.append({"speaker":"dm","text":row["text"]})
	return bound_translator_history(messages)

static func bound_translator_history(messages: Array) -> Array:
	var counts = {"player":0,"dm":0}
	var selected: Array = []
	for index in range(messages.size()-1,-1,-1):
		var message: Dictionary = messages[index]
		var speaker: String = message["speaker"]
		if counts[speaker]<TRANSLATOR_HISTORY_LIMIT:
			selected.push_front(message)
			counts[speaker]+=1
	return selected

func combat_reference_roster(state: Dictionary, ids: Array) -> Array:
	var scope=JSON.stringify(ids)
	var saved=registry.session.read(state,[
		SQL.stmt("SELECT a.id,a.payload,i.sheet FROM actors a LEFT JOIN actor_instances i ON i.actor_id=a.id WHERE a.id IN (SELECT value FROM json_each(?))",[scope]),
		SQL.stmt("SELECT i.actor_id,i.id,d.name,i.quantity,CASE WHEN json_type(d.attributes,'$.weapon_category')='text' OR json_extract(d.attributes,'$.category')='weapon' THEN 1 ELSE 0 END AS is_weapon FROM item_instances i JOIN item_definitions d ON d.id=i.definition_id WHERE i.actor_id IN (SELECT value FROM json_each(?)) ORDER BY i.actor_id,d.name,i.id",[scope]),
		combat_equipment_statement(ids)
	])
	if not saved.get("ok",false):
		return []
	var people: Dictionary={}
	for row in saved["sets"][0]:
		var record=JSON.parse_string(row["payload"])
		if not record is Dictionary:
			return []
		var person={"id":row["id"],"name":record.get("name",""),"items":[],"weapons":[],"skills":[],"spells":[]}
		var casting: Dictionary=record.get("spellcasting",{})
		var sources=["prepared_ids","always_prepared_ids","cantrip_ids","racial_cantrip_ids"]
		if not record.get("class_id") in ["wizard","cleric","druid"]:
			sources.append("known_ids")
		for field in sources:
			for spell in casting.get(field,[]):
				if not spell in person["spells"]:
					person["spells"].append(spell)
		for skill in record.get("skills",{}):
			person["skills"].append(skill)
		var sheet=JSON.parse_string(row["sheet"]) if row["sheet"] is String else {}
		var block=sheet.get("stat_block",{}) if sheet is Dictionary else {}
		for proficiency in block.get("proficiencies",[]):
			var skill=str(proficiency.get("proficiency",{}).get("index",""))
			if skill.begins_with("skill-") and not skill.trim_prefix("skill-") in person["skills"]:
				person["skills"].append(skill.trim_prefix("skill-"))
		for ability in block.get("special_abilities",[]):
			for spell in ability.get("spellcasting",{}).get("spells",[]):
				var id=str(spell.get("index",str(spell.get("url","")).get_file()))
				if not id.is_empty() and not id in person["spells"]:
					person["spells"].append(id)
		people[row["id"]]=person
	var hands: Dictionary={}
	for row in saved["sets"][2]:
		if row["slot"] in ["main_hand","off_hand"] and not hands.has(row["instance_id"]):
			hands[row["instance_id"]]=row["slot"]
	for row in saved["sets"][1]:
		var person: Dictionary=people[row["actor_id"]]
		if person["items"].size()==64:
			person["items_incomplete"]=true
			continue
		var item={"id":row["id"],"name":row["name"],"quantity":DTO.sql_int(row["quantity"])}
		person["items"].append(item)
		if DTO.sql_int(row["is_weapon"])==1:
			person["weapons"].append({"id":row["id"],"name":row["name"],"hand":hands.get(row["id"])})
	return ids.map(func(id):return people.get(id,{})).filter(func(person):return not person.is_empty())

func combat_equipment_statement(participants: Array) -> Dictionary:
	return SQL.stmt("SELECT e.actor_id,e.slot,e.grip,i.id AS instance_id,d.name,d.id AS definition_id FROM equipment_assignments e JOIN item_instances i ON i.id=e.instance_id JOIN item_definitions d ON d.id=i.definition_id WHERE e.actor_id=i.actor_id AND e.actor_id IN (SELECT value FROM json_each(?)) ORDER BY e.actor_id,e.slot",[JSON.stringify(participants)])

func prepare_dispatch(stage: String,payload: Dictionary,identity: Dictionary) -> Dictionary:
	if stage!="narrate":
		return super.prepare_dispatch(stage,payload,identity)
	var prompt = ADAPTER.narration_prompt(payload,identity)
	if prompt.length()>ADAPTER.MAX_CONTEXT:
		return {}
	var dispatch = payload.duplicate(true)
	dispatch["outbound"]={"attempt_id":identity["attempt_id"],"prompt":prompt,"sha256":prompt.sha256_text(),"characters":prompt.length(),"payload_characters":JSON.stringify(payload).length()}
	last_dm_packet=dispatch.duplicate(true)
	return dispatch

func dispatch_narration(_state: Dictionary,job: Dictionary,payload: Dictionary) -> void:
	ask("narrate",job,payload)

func ask(stage: String,job: Dictionary,payload: Dictionary) -> void:
	var rid=job["intent"]["request_id"]
	var clock=Time.get_ticks_msec()
	if timing.has(rid) and not timing[rid].has("first_stage"):
		timing[rid]["first_stage"]=clock
		if timing[rid].get("queued",false):
			sample("queue_wait",clock-int(timing[rid]["accepted"]))
	if stage!="narrate":
		var history: Array = payload.get("recent_reference",[])
		# Make room for the instructions without changing the current source text.
		while not history.is_empty() and JSON.stringify(payload).length()>ADAPTER.MAX_CONTEXT-5000:
			history.pop_front()
		super.ask(stage,job,payload)
		return
	last_dm_packet={}
	var expanded=payload.duplicate(true)
	var state=data["state"]
	var source_key=[state["revision"],state["actor_id"],state["metadata"],state["pending_turn_id"]]
	# A receipt may have advanced the revision since the last UI notification.
	if committed_view_key!=source_key:
		refresh_confirmed()
	var snap=committed_view
	var ext=snap.get("interaction_extension",{})
	if committed_view_key!=source_key or snap.is_empty():
		stop("retry","Context revision changed.")
		return
	expanded["character"]=context_builder.export_character(snap)
	var scene=expanded.get("scene",{}).duplicate(true)
	expanded["location_brief"]=context_builder.location_brief(scene)
	expanded.erase("actor")
	expanded.erase("inventory")
	expanded.erase("loot")
	expanded.erase("recent_events")
	expanded["public_actors"]=ext.get("public_actors",[]).slice(0,32)
	expanded["npc_state"]=expanded["public_actors"].map(func(row): return {"id":row["actor_id"],"name":row["name"],"hp":row.get("current_hp"),"occupation":row.get("occupation",""),"attitude":row.get("attitude"),"status":row.get("death_status"),"conditions":row.get("conditions",[]),"effects":row.get("active_effects",[])})
	var combat_read = registry.session._encounter_read(state)
	if not combat_read.get("ok",false):
		stop("retry","Authoritative combat context unavailable.")
		return
	var encounter: Dictionary = combat_read["encounter"]
	var encounter_id=str(encounter.get("id",""))
	var role_rows=registry.session.read(state,INTERACTION.role_memory_commands(state["actor_id"],encounter_id)+[SQL.stmt("SELECT 1 FROM sqlite_master WHERE type='table' AND name='npc_deaths'")])
	if not role_rows.get("ok",false):
		stop("retry","Revision-consistent DM memory unavailable.")
		return
	var sets: Array = role_rows["sets"]
	var memory=INTERACTION.memory_source(sets.slice(0,2))
	if not memory.get("ok",false):
		stop("retry","Revision-consistent recent moves unavailable.")
		return
	expanded["recent_moves"]=memory["moves"].map(func(row): return {"player_text":row["player_text"].left(800),"text":row["text"].left(1000)})
	expanded["narrative_recap"]=memory["recap"].get("text","")
	if not sets[2].is_empty():
		var retired=registry.session.read(state,[INTERACTION.retired_actors_statement(state["location_id"])])
		if not retired.get("ok",false):
			stop("retry","Verified NPC deaths unavailable.")
			return
		var projection=INTERACTION.new()
		for row in retired["sets"][0]:
			var npc=projection.public_actor(row,[])
			if not npc.is_empty() and not expanded["npc_state"].any(func(entry): return entry["id"]==npc["actor_id"]):
				expanded["public_actors"].append(npc)
				expanded["npc_state"].append({"id":npc["actor_id"],"name":npc["name"],"hp":0,"status":"dead","effects":[]})
	for npc in expanded["npc_state"]:
		var death = encounter.get("death_states",{}).get(npc["id"],{}).get("state","")
		if not death.is_empty():
			npc["status"]=death
	expanded["concise_outcome"]=context_builder.concise_outcome(job.get("tool",{}).get("kind",""),payload)
	if job.has("player_transfer") and job["player_transfer"].get("kind")!="currency_transfer":
		expanded["pending_payment"]=job["player_transfer"]
	if job.has("direct_failure"):
		expanded["concise_outcome"]["error"]=job["direct_failure"]
	if job.get("dm_resolution",false) or not job.get("dm_steps",[]).is_empty():
		var earlier = context_builder.dm_step_outcomes(state,job,registry.session)
		if not earlier.get("ok",false):
			stop("retry","Mechanical continuation could not verify earlier settlements.")
			return
		expanded["verified_steps"]=earlier["outcomes"]
		expanded["concise_outcome"]["operation_number"]=earlier["outcomes"].size()+1
		expanded["continue_mechanics"]=job.get("dm_resolution",false) and earlier["outcomes"].size()<MAX_DM_OPERATIONS-1
		if expanded["continue_mechanics"]:
			expanded["mechanical_catalogue"]=command_catalogue()["tools"].filter(func(row): return row["id"] in REG.DM_OPERATIONS and row["id"]!="encounter_start")

	expanded["automatic_combat"]=job.get("automatic_combat",false)
	expanded["combat_entry"]=job.get("combat_entry",false)
	expanded["combat_return"]=job.get("combat_return",false)
	expanded["handoff_result"]=job.get("handoff_result",{})
	if expanded["combat_entry"]:
		var origin=registry.session.read(state,INTERACTION.role_memory_commands(state["actor_id"],""))
		if not origin.get("ok",false):
			stop("retry","Encounter circumstances unavailable.")
			return
		var opening=INTERACTION.memory_source(origin["sets"])
		if not opening.get("ok",false):
			stop("retry","Encounter circumstances could not be read.")
			return
		if not opening["moves"].is_empty():
			expanded["combat_circumstances"]=opening["moves"].back()["text"].left(800)
	expanded["combat"]={"active":not encounter.is_empty(),"status":encounter.get("status","none"),"encounter_id":encounter.get("id"),"round":encounter.get("round",0),"order":encounter.get("order",[]),"initiative_groups":encounter.get("groups",[]),"active_actor_id":encounter.get("active_actor_id"),"allied_ids":encounter.get("allied_ids",[]),"resources":encounter.get("resources",{}),"death_states":encounter.get("death_states",{})}
	if not encounter.is_empty():
		var participants: Array = encounter["resources"].keys()
		var combatants = registry.session.read(state,[
			SQL.stmt("SELECT a.id,a.payload FROM actors a WHERE a.id IN (SELECT value FROM json_each(?))",[JSON.stringify(participants)]),
			combat_equipment_statement(participants),
			SQL.stmt("SELECT kind,result_payload FROM gameplay_requests WHERE status='committed' AND kind IN ('encounter_attack','encounter_action','apply_mechanics','spell_cast','resource_use','item_use') AND request_id<>? AND coalesce(json_extract(result_payload,'$.encounter.id'),json_extract(result_payload,'$.encounter_id'))=? ORDER BY event_id DESC LIMIT 1",[job.get("tool",{}).get("request_id",""),encounter["id"]])
		])
		if not combatants.get("ok",false):
			stop("retry","Current combatant capabilities unavailable.")
			return
		for row in combatants["sets"][0]:
			var actor = JSON.parse_string(row["payload"])
			if not actor is Dictionary:
				continue
			var participant_vitals: Dictionary = actor.get("combat",{})
			var death = encounter.get("death_states",{}).get(row["id"],{}).get("state","")
			var index: int=expanded["npc_state"].find_custom(func(entry): return entry["id"]==row["id"])
			var participant={"id":row["id"],"name":actor.get("name",""),"hp":participant_vitals.get("hp_current"),"conditions":participant_vitals.get("conditions",[]),"effects":participant_vitals.get("active_effects",[]),"status":death}
			if index<0:
				expanded["npc_state"].append(participant)
			else:
				expanded["npc_state"][index].merge(participant,true)
		expanded["combat_equipment"]=combatants["sets"][1]
		expanded["combat_recent_results"]=[]
		for row in combatants["sets"][2]:
			var result=JSON.parse_string(row["result_payload"])
			if result is Dictionary:
				expanded["combat_recent_results"].push_front(context_builder.concise_outcome(row["kind"],{"settlement":{"result":result}}))
	expanded["public_quests"]=ext.get("public_quests",[]).slice(0,32)
	if job.get("tool",{}).get("kind")=="outcome_acknowledge":
		expanded["verified_objectives"]=ext.get("story_records",[]).filter(func(row): return row.get("kind")=="objective" and row.get("visibility")=="player" and row.get("status")=="completed").slice(0,32)
	var stories: Array = ext.get("story_records",[])
	expanded["campaign_gist"]=context_builder.campaign_gist(stories,scene)
	var at = state["location_id"]
	var local_ids = expanded["npc_state"].map(func(row): return row["id"])
	var local_story: Array = stories.filter(func(row):
		return row.get("location_id")==at or (row.get("location_id")==null and row.get("participants",[]).any(func(person): return person.get("actor_id") in local_ids)))
	expanded["story"]=context_builder.select_story(local_story,scene,expanded["public_actors"],str(job["intent"]["args"].get("text",""))).filter(func(row): return not row["kind"] in ["overview","situation"]).slice(0,10)
	expanded["public_quests"]=expanded["public_quests"].filter(func(row): return row.get("location_id") in [null,at]).slice(0,6)
	var local_records = {"brief":expanded["location_brief"],"adjacent_places":scene.get("locations",[]).filter(func(row): return row["id"]!=at).map(func(row): return {"id":row["id"],"name":row["name"]}).slice(0,10),"routes":scene.get("routes",[]).slice(0,6),"relationships":scene.get("relationships",[]).filter(func(row): return at in [row["from_id"],row["to_id"]]).slice(0,6),"story":expanded["story"],"quests":expanded["public_quests"],"residents":local_ids}
	if encounter.is_empty():
		if local_last_request!=rid:
			local_turns+=1
			local_last_request=rid
		var previous = local_memory.get("records",{})
		var brief_request = rid if previous.get("brief",{}).get("id")!=at else local_memory.get("brief_request","")
		if previous!=local_records or local_turns>=LOCAL_REFRESH_TURNS or job.get("tool",{}).get("kind")=="outcome_acknowledge":
			var local_rows=registry.session.read(state,[INTERACTION.local_history_statement(state["actor_id"],at)])
			if not local_rows.get("ok",false):
				stop("retry","Verified local history unavailable.")
				return
			local_memory={"records":local_records.duplicate(true),"history":local_rows["sets"][0],"brief_request":brief_request}
			local_turns=0
		expanded["location_briefing"]=brief_request==rid
		var move_ids: Array = memory["moves"].map(func(row): return row["event_id"])
		expanded["local_history"]=local_memory["history"].filter(func(row): return not DTO.sql_int(row["id"]) in move_ids).map(func(row): return row["text"]).slice(0,4)
	expanded["dm_scene"]={"location":local_records["brief"],"adjacent_places":local_records["adjacent_places"],"routes":local_records["routes"],"relationships":local_records["relationships"],"location_history":expanded.get("local_history",[])}
	if encounter.is_empty():
		var arriving = job.get("tool",{}).get("kind") in ["travel","move"]
		if arriving:
			expanded["arrival_page"]={"location":local_records["brief"],"people":expanded["npc_state"],"routes":local_records["routes"],"facts":local_records["story"],"quests":local_records["quests"],"history":expanded.get("local_history",[])}
		if expanded["location_briefing"] or arriving or job.has("requested_destination") or job["intent"]["kind"]=="travel":
			var map = WORLD.new().known_chart(state)
			if map.get("ok",false):
				expanded["local_map"]={"current":at,"places":map["places"]}
	expanded["selected_context"]=job.get("selected_context",[])
	expanded["lookup_facts"]=job.get("lookup_facts",[])
	if not job.get("chronicle",[]).is_empty():
		expanded["chronicle"]=job["chronicle"]
	expanded["interpreted"]=job.get("tool",{})
	expanded["remaining_intents"]=job.get("remaining",[])
	if job["intent"]["kind"]=="travel":
		expanded["selected_travel"]=job["intent"]["args"]
	expanded["player_text"]=job["intent"]["args"].get("text",payload.get("player_text",""))
	expanded["campaign_context"]={"id":campaign_id,"title":state["campaign"].get("title",""),"maturity_id":state["campaign"].get("maturity_id","standard"),"elapsed_seconds":state["elapsed_seconds"]}
	var rule_action = job["tool"].get("kind",job["intent"]["kind"] if job["intent"]["kind"]=="travel" else "")
	expanded["situational_context"]=context_builder.situational(expanded["player_text"],rule_action,scene,ext)
	expanded["local_loot"]=ext.get("loot_containers",[]).slice(0,16)
	expanded["correction"]=job.get("correction","")
	expanded["prior_outcome"]=job.get("prior_outcome",{})
	if job.has("pending_consequence"):
		expanded["pending_for_narrator"]={"proposal":job["pending_consequence"]["proposal"],"status":"pending, not committed"}
	expanded["world_catalogue"]=context_builder.world_catalogue(registry)
	if job["tool"].is_empty() and job.has("lookup_revision"):
		expanded=context_builder.unresolved_packet(state,job,expanded,registry)
	else:
		expanded=context_builder.dm_packet(state,job,expanded,registry)
	if expanded.is_empty():
		stop("retry","Narration packet could not verify the current or earlier committed outcomes.")
		return
	if encounter.is_empty() and not expanded.get("combat_entry",false):
		var history: Array=data["work"]["history"]
		for index in range(history.size()-1,-1,-1):
			var previous=history[index]
			if not previous is Dictionary or not previous.get("adventure_inbound_requests") is Array:
				continue
			expanded["previous_inbound_results"]=context_builder.inbound_results(state,previous["adventure_inbound_requests"],registry.session)
			break
	var rules = context_builder.rules(expanded,rule_action)
	trace_stage("Godot","Godot","Narrator rules selected",rules)
	if not rules.get("ok",false):
		stop("retry","Pinned narration rule records unavailable.")
		return
	expanded["rules"]=rules["records"]
	sample("narration_context_build",Time.get_ticks_msec()-clock)
	super.ask(stage,job,expanded)

func availability_reply(job: Dictionary,message: String,source: String) -> Dictionary:
	job["chat_refusal"]=true
	if not update_active(job):
		return failure("The reply could not be saved.")
	trace_stage(source,"Player / GUI","Availability reply",message)
	finish("rejected",message)
	return {"ok":true}

func receive_interpreter_envelope(identity: Dictionary,envelope: Dictionary) -> Dictionary:
	if not matches(identity,"interpret"):
		return failure("Stale lookup translation.")
	var job = active().duplicate(true)
	var state = data["state"]
	if not job["tool"].is_empty() or not job.get("completed_steps",[]).is_empty():
		stop("clarification","Resolve the earlier saved action before submitting a new command.")
		return failure(status)
	if JSON.stringify(envelope).length()>8192:
		adapter.boundary("lookup_shape","bounded translation object",envelope)
		envelope={}
	var required = {"items":envelope.get("required_items",[]),"spells":envelope.get("required_spells",[])}
	if not registry.lookup_subjects_valid(required):
		adapter.boundary("required_subjects","item and spell name arrays",required)
		required={"items":[],"spells":[]}
	var subjects: Dictionary={}
	var subject_count=0
	for category in required:
		subjects[category]=required[category].duplicate()
		subject_count+=subjects[category].size()
	for category in REG.SUBJECT_CATEGORIES:
		var names: Array=subjects.get(category,[])
		if not envelope.has(category):
			continue
		if not registry.lookup_subjects_valid({category:envelope[category]}):
			adapter.boundary("lookup_subjects","canonical lookup names",envelope[category])
			continue
		for name in envelope[category]:
			if subject_count>=8:
				break
			if not names.any(func(existing): return registry.subject_matches_name(name,existing)):
				names.append(name)
				subject_count+=1
		subjects[category]=names
	var direct = envelope.get("direct_operation",{})
	var commands = envelope.get("commands",[])
	var transfer = envelope.get("player_transfer",{})
	var text = job["intent"]["args"].get("text","")
	if DTO.bounded_text(envelope.get("destination"),100):
		job["requested_destination"]=envelope["destination"]
	var clock = Time.get_ticks_msec()
	var encounter = registry.session._encounter_read(state)
	if not encounter.get("ok",false):
		stop("retry","Combat state unavailable.")
		return failure(status)
	var adventure: bool = encounter["encounter"].is_empty()
	var allowed = ADVENTURE_DIRECT if adventure else COMBAT_DIRECT
	if not commands is Array or commands.size()>4 or (not commands.is_empty() and (direct!={} or not commands.all(func(command): return registry.interpreter_action_valid(command) and command["kind"] in allowed))):
		adapter.boundary("ordered_translation","registered ordered commands for the active scene",commands)
		commands=[]
		direct={}
	elif not commands.is_empty():
		commands=commands.duplicate()
		direct=commands.pop_front()
	if not transfer is Dictionary or (not transfer.is_empty() and (not adventure or not registry.interpreter_action_valid(transfer) or not transfer["kind"] in TRANSFERS or transfer["args"]["from_actor_id"]!=state["actor_id"] or not transfer_has_current_text(job))):
		adapter.boundary("transfer_translation","explicit typed player transfer consent",transfer)
		transfer={}
	if not transfer.is_empty():
		job["player_transfer"]=transfer
	var active_id = state["actor_id"]
	if job.get("automatic_combat",false):
		var active_encounter = registry.session._encounter_read(state)
		if not active_encounter.get("ok",false) or not DTO.id_valid(active_encounter["encounter"].get("active_actor_id")):
			stop("retry","Active combatant unavailable for lookup.")
			return failure(status)
		active_id=active_encounter["encounter"]["active_actor_id"]
	trace_stage("Godot","Godot","Rule and reference lookup",{"subjects":subjects,"actor_id":active_id})
	var lookup = registry.lookup_subjects(state,subjects,text,active_id)
	trace_stage("Godot","Godot","Rule and reference lookup result",lookup)
	sample("interpreter_lookups",Time.get_ticks_msec()-clock,lookup.get("facts",[]).size())
	if not lookup.get("ok",false):
		if lookup.get("code")=="stale":
			stop("retry",lookup["error"])
			return failure(status)
		direct={}
		job["direct_failure"]=lookup["error"]
	var facts: Array=lookup.get("facts",[])
	if lookup.get("ok",false) and (not required["items"].is_empty() or not required["spells"].is_empty()):
		var eligibility=registry.required_access(required,facts)
		trace_stage("Godot","Godot","Required access validation",{"required":required,"verdict":eligibility})
		if not eligibility.get("ok",false):
			if eligibility.get("code")!="unconfirmed":
				trace_stage("Godot","Godot","Skipped stages","Godot confirmed required access is unavailable.")
				return availability_reply(job,eligibility["error"],"Godot")
			direct={}
			job["direct_failure"]=eligibility["error"]
	job["lookup_facts"]=facts
	job["required_spells"]=required["spells"]
	job["chronicle"]=NOVEL.new().relevant_passages(campaign_id,subjects.get("world",[]))
	job["lookup_revision"]=state["revision"]
	job["turn_id"]=job["intent"]["request_id"]
	job["stage"]="narrate"
	if not direct is Dictionary or (not direct.is_empty() and (job.get("automatic_combat",false) or not registry.interpreter_action_valid(direct) or not direct["kind"] in (ADVENTURE_DIRECT if adventure else COMBAT_DIRECT))):
		adapter.boundary("direct_translation","registered outbound mechanical request",direct)
		direct={}
	var payment_requested: bool = transfer.get("kind")=="currency_transfer" and not job.has("direct_failure")
	if payment_requested:
		if direct.is_empty():
			direct=transfer
		else:
			commands.append(transfer)
	if not direct.is_empty():
		job["tool"]=tool_for(job["intent"],state,direct["kind"],direct["args"])
		job["outbound_direct"]=true
		job["direct_adventure"]=adventure
		job["direct_combat"]=not adventure
		job["direct_narrative"]=true
		job["remaining"]=commands
		job["stage"]="execute"
		job["attempt"]={}
	retire_attempt()
	if not update_active(job):
		block_view(status)
		return failure("Resolved lookup facts could not be journaled.")
	if job["stage"]=="execute":
		execute_active()
	else:
		ask_unresolved_dm(job)
	return {"ok":true}

func basic_check_operation(state: Dictionary,job: Dictionary,check: Dictionary,scene: Dictionary) -> Dictionary:
	var sources: Array = scene.get("recent_events",[])+scene.get("location_history",[])
	sources.sort_custom(func(a,b): return a["event_id"]>b["event_id"])
	var evidence = 0
	for row in sources:
		if DTO.whole(row.get("event_id"),1) and registry.source_valid(state,int(row["event_id"])):
			evidence=int(row["event_id"])
			break
	if evidence==0:
		adapter.boundary("check_source","verified local scene event",check)
		return {}
	return {"kind":"ability_check","args":{"ability":check["ability"],"skill":check["skill"],"difficulty":check["difficulty"],"text":job["intent"]["args"]["text"],"source_event_id":evidence,"circumstances":[]}}

func receive_dm_lookup(job: Dictionary, subjects: Variant) -> Dictionary:
	var state: Dictionary=data["state"]
	var count: int=int(job.get("dm_lookup_count",0))
	if count>=4 or not subjects is Dictionary or subjects.is_empty() or not registry.lookup_subjects_valid(subjects):
		stop("clarification","Invalid or excessive additional rules lookup.")
		return failure(status)
	var current = registry.session._encounter_read(state)
	if not current.get("ok",false):
		stop("retry","Actor identity unavailable for rule lookup.")
		return failure(status)
	var encounter: Dictionary=current["encounter"]
	var acting_id=state["actor_id"] if encounter.is_empty() else encounter.get("active_actor_id")
	if not DTO.id_valid(acting_id):
		stop("retry","Active actor is unavailable for rule lookup.")
		return failure(status)
	trace_stage("Godot","Godot","Additional rule lookup",{"subjects":subjects,"actor_id":acting_id})
	var searched=registry.lookup_subjects(state,subjects,"",acting_id)
	trace_stage("Godot","Godot","Additional rule lookup result",searched)
	if not searched.get("ok",false):
		stop("retry",str(searched.get("error","Additional rules lookup unavailable.")))
		return failure(status)
	var facts: Array=job["lookup_facts"].duplicate(true)
	for fact in searched["facts"]:
		facts=facts.filter(func(existing): return existing["category"]!=fact["category"] or existing["subject"]!=fact["subject"])
		facts.append(fact)
	if JSON.stringify(facts).length()>32000:
		stop("clarification","Additional facts exceed the bounded action packet.")
		return failure(status)
	job["lookup_facts"]=facts
	job["dm_lookup_count"]=count+1
	job["attempt"]={}
	retire_attempt()
	if not update_active(job):
		block_view(status)
		return failure("Additional rules lookup could not be journaled.")
	recover_active()
	return {"ok":true}

func queue_combat_operation(job: Dictionary, operation: Dictionary, continues: bool) -> Dictionary:
	var state = data["state"]
	if operation["kind"]=="apply_mechanics":
		operation=operation.duplicate(true)
		if not resolve_roll_amounts(state,job,operation["args"].get("changes")):
			stop("clarification","A mechanical amount referred to a missing or mismatched roll in this action.")
			return failure(status)
	if not registry.interpreter_action_valid(operation) or not operation["kind"] in COMBAT_RETURN or not registry.dm_operation_bound(operation,job["lookup_facts"],""):
		stop("clarification","Requested mechanics have no supported local operation.")
		return failure(status)
	var steps: Array = job.get("dm_steps",[]).duplicate(true)
	var previous: Dictionary = job["tool"]
	var args: Dictionary = operation["args"].duplicate(true)
	if not previous.is_empty():
		if not job.get("dm_resolution",false) or steps.size()>=MAX_DM_OPERATIONS-1:
			stop("clarification","Mechanical continuation limit reached.")
			return failure(status)
		var settled = registry.session.settlement(campaign_id,previous["request_id"])
		if not settled.get("found",false) or settled["status"]!="committed" or not context_builder.current_narration_revision(state,job,settled["revision"],registry.session) or not registry.session.same_request(settled["request"],previous):
			stop("retry","The preceding mechanical operation could not be verified.")
			return failure(status)
		steps.append(previous)
	var request = tool_for(job["intent"],state,operation["kind"],args)
	if not previous.is_empty():
		request["request_id"]=registry.session.make_id()
	job["tool"]=request
	job["dm_steps"]=steps
	job["dm_selected"]=true
	var player_roll = pending_player_roll(request,state["actor_id"])
	job["dm_resolution"]=continues or (not player_roll.is_empty() and not job.get("automatic_combat",false))
	job["stage"]="execute" if player_roll.is_empty() else "player_roll"
	job["player_roll"]=player_roll
	job["attempt"]={}
	retire_attempt()
	if not update_active(job):
		block_view(status)
		return failure("DM operation could not be journaled.")
	if player_roll.is_empty():
		execute_active()
	else:
		status="Waiting for your "+player_roll["label"]+"."
		trace_stage("Godot","Player / GUI","Player roll requested",player_roll)
		refresh_confirmed(true)
	return {"ok":true}

static func pending_player_roll(request: Dictionary, player_id: String) -> Dictionary:
	var kind = request.get("kind")
	var args = request.get("args",{})
	if not kind in ["roll_save","roll_check"] or args.get("actor_id")!=player_id:
		return {}
	var abilities = {"str":"Strength","dex":"Dexterity","con":"Constitution","int":"Intelligence","wis":"Wisdom","cha":"Charisma"}
	var label: String = abilities.get(args.get("ability"),"Ability")
	var skill = args.get("skill")
	if skill is String and not skill.is_empty():
		label=skill.replace("-"," ").capitalize()
	return {"request_id":request["request_id"],"label":label+(" saving throw" if kind=="roll_save" else " check")}

func confirm_player_roll(request_id: String) -> Dictionary:
	if closed or running or notifying or not reload():
		return failure("Roll unavailable.")
	var job=active().duplicate(true)
	var request: Dictionary=job.get("tool",{})
	var state: Dictionary=data["state"]
	var pending = pending_player_roll(request,state["actor_id"])
	if job.get("stage")!="player_roll" or pending.get("request_id")!=request_id or request.get("expected_revision")!=state["revision"]:
		return failure("This roll is no longer pending.")
	job["confirmed_player_roll"]=request_id
	job.erase("player_roll")
	job["stage"]="execute"
	if not update_active(job):
		return failure("Roll confirmation could not be saved.")
	trace_stage("Player / GUI","Godot","Player confirmed roll",pending)
	refresh_confirmed(true)
	advance.call_deferred()
	return {"ok":true}

func committed_action_roll(state: Dictionary, request: Dictionary, expected_kind: String) -> Dictionary:
	if not registry.session.request_valid(request) or request["kind"]!=expected_kind or request["actor_id"]!=state["actor_id"] or request["campaign_id"]!=state["campaign_id"]:
		return {}
	var prior=registry.session.settlement(campaign_id,request["request_id"])
	if not prior.get("found",false) or prior["status"]!="committed" or prior["revision"]>state["revision"] or not registry.session.same_request(prior["request"],request):
		return {}
	return prior["result"]

# A DM may choose which committed roll and save govern damage. Godot resolves
# the actual total and any half-on-success rounding before storing the write.
func resolve_roll_amounts(state: Dictionary, job: Dictionary, changes: Variant) -> bool:
	if not changes is Array:
		return false
	var requests: Array=job.get("dm_steps",[]).duplicate()
	if not job["tool"].is_empty():
		requests.append(job["tool"])
	for change in changes:
		if not change is Dictionary or not change.get("amount") is Dictionary:
			continue
		var amount: Dictionary=change["amount"]
		if change.get("kind") not in ["damage","heal","temporary_hp"] or not DTO.exact_keys(amount,["roll","half_on_save"]) or not DTO.whole(amount["roll"],1,requests.size()):
			return false
		var roll=committed_action_roll(state,requests[int(amount["roll"])-1],"roll_dice")
		if roll.get("rolls",[]).size()!=1 or not DTO.whole(roll["rolls"][0].get("total"),-1000,11000):
			return false
		var total=maxi(0,int(roll["rolls"][0]["total"]))
		if amount["half_on_save"]!=null:
			if change["kind"]!="damage" or not DTO.whole(amount["half_on_save"],1,requests.size()):
				return false
			var save=committed_action_roll(state,requests[int(amount["half_on_save"])-1],"roll_save")
			if save.get("actor_id")!=change.get("target_id") or not save.get("success") is bool:
				return false
			if save["success"]:
				total=floori(total/2.0)
		change["amount"]=total
	return true

func combined_valid(result: Dictionary,state: Dictionary,turn_id: String,attempt: String,known: Array) -> bool:
	return DTO.exact_keys(result,["text","recap","geography","story","discoveries"]) and (result["recap"]=="" or DTO.bounded_text(result["recap"],3000)) and DTO.bounded_text(result["text"],12000) and PACK.valid_geography(result["geography"],PACK.identity(state,turn_id,attempt),result["text"],known) and valid_story(result["story"],result["text"]) and valid_discoveries(result["discoveries"],result["text"])

func normalize_narration(result: Dictionary,state: Dictionary,turn_id: String,attempt: String,known: Array) -> Dictionary:
	var allowed_keys = ["text","recap","geography","story","discoveries","requires_world_update"]
	var text = result.get("text")
	var problems: Array[String] = []
	if not result.has("text"):
		problems.append("missing narration text")
	elif not text is String:
		problems.append("narration text has the wrong type")
	elif text.strip_edges().is_empty():
		problems.append("empty narration text")
	elif text.length()>12000:
		problems.append("narration exceeds 12000 characters")
	if not result.get("requires_world_update",false) is bool:
		problems.append("world-update flag has the wrong type")
	if result.keys().any(func(key): return not key in allowed_keys):
		problems.append("unexpected reply fields")
	if not problems.is_empty():
		adapter.boundary("narration_shape","nonempty text with optional world proposals",result,{"problems":problems,"text_characters":text.length() if text is String else null})
		stop("retry","The DM reply could not be read ("+", ".join(problems)+"). Your turn is saved. Use Retry.")
		return {}
	var expected = PACK.identity(state,turn_id,attempt)
	var geo = expected.duplicate(true)
	geo.merge({"source_event_id":null,"facts":[]})
	var dropped: Array = []
	if result.has("geography") and result["geography"]!={}:
		var original = result["geography"]
		var bound = DTO.exact_keys(original,["facts"]) or (original is Dictionary and PACK.identity_matches(original,expected) and original.has("source_event_id") and original["source_event_id"]==null)
		if bound and original.get("facts") is Array and original["facts"].size()<=32:
			for fact in original["facts"]:
				var single = geo.duplicate(true)
				single["facts"]=[fact]
				if PACK.valid_geography(single,expected,text,known):
					geo["facts"].append(fact)
				elif not "geography" in dropped:
					dropped.append("geography")
		else:
			dropped.append("geography")
	var story: Array = []
	var proposed_story = result.get("story",[])
	if proposed_story is Array and proposed_story.size()<=8:
		for entry in proposed_story:
			if valid_story([entry],text):
				story.append(entry)
			elif not "story" in dropped:
				dropped.append("story")
	else:
		dropped.append("story")
	var discoveries = result.get("discoveries",[])
	if not valid_discoveries(discoveries,text):
		# Definitions and @index references are one group. Filtering would
		# change which definition an otherwise valid reference points to.
		dropped.append("discoveries")
		discoveries=[]
	if not dropped.is_empty():
		adapter.boundary("optional_"+ "_".join(dropped),"source-bound world proposals",result)
	if result.get("requires_world_update",false) and (not dropped.is_empty() or geo["facts"].is_empty() or not story.is_empty() or not discoveries.is_empty()):
		stop("retry","The DM's narration depends on a world update that cannot be verified with this reply. Retry the saved request.")
		return {}
	var recap = result.get("recap","")
	if not DTO.bounded_text(recap,3000):
		recap=""
	return {"text":text,"recap":recap,"geography":geo,"story":story,"discoveries":discoveries}

# Retain the fixture entry point while enforcing the same live boundary.
func receive_interpretation(identity: Dictionary,result: Dictionary,_selected: Array) -> Dictionary:
	return receive_interpreter_envelope(identity,result)

func tool_message(req: Dictionary,settled: Dictionary,fallback: String) -> String:
	if active().get("direct_adventure",false) or active().get("direct_combat",false) or active().get("combat_translated",false):
		var result = settled.get("result",{})
		if req["kind"]=="encounter_attack" and result.get("attack_result") is Dictionary:
			return "Attack hit." if result["attack_result"].get("hit",false) else "Attack missed."
		if req["kind"]=="roll_dice" and not result.get("rolls",[]).is_empty():
			return "Dice total: "+str(result["rolls"][0]["total"])+"."
		if result.has("hp_restored"):
			return "Action completed. Restored %s HP." % result["hp_restored"]
		var source=registry.session.source(data["state"],settled.get("event_id"))
		if registry.session.public_source(source) and DTO.bounded_text(source["data"].get("text"),1000):
			return source["data"]["text"]
	return super.tool_message(req,settled,fallback)

func standalone(job: Dictionary) -> bool:
	return job.get("tool",{}).get("kind") in NARRATABLE

func outcome(job: Dictionary) -> Dictionary:
	var req=job.get("tool",{})
	if standalone(job):
		var settled=registry.session.settlement(campaign_id,req["request_id"])
		if not settled.get("found",false) or not registry.session.same_request(settled["request"],req) or settled["status"]!="committed" or settled["logical_turn_id"]!=null:
			return {}
		var source=registry.session.source(data["state"],settled["event_id"])
		if not registry.session.public_source(source):
			return {}
		return {"kind":"standalone_settlement","request_id":req["request_id"],"event_id":settled["event_id"],"revision":settled["revision"],"action":req["kind"],"result":settled["result"],"summary":source["data"].get("text","")}
	var recovered=registry.recover(campaign_id,req.get("request_id",""))
	return recovered["receipt"] if recovered.get("status")=="pending_narration" else {}

func legacy_review_stages() -> bool:
	# Production combined protocol never dispatches obsolete review stages.
	return false

func ask_unresolved_dm(job: Dictionary) -> void:
	var state = data["state"]
	if job["lookup_revision"]!=state["revision"]:
		stop("retry","Unresolved DM context changed.")
		return
	var context = scene_context(state)
	if not context.get("ok",false):
		stop("retry","Current scene unavailable.")
		return
	ask("narrate",job,{"scene":context["scene"],"turn_id":job["turn_id"],"maturity_id":state["campaign"].get("maturity_id","standard")})

func recover_active() -> void:
	if not reload():
		return
	var job=active().duplicate(true)
	if job.has("dm_reply") and job.get("stage")=="inbound":
		ask_inbound(job)
		return
	if job["tool"].is_empty() and job.has("lookup_revision"):
		ask_unresolved_dm(job)
		return
	if job.has("check_branches"):
		var receipt = outcome(job)
		var results = receipt.get("results",[])
		if not PACK.committed_receipt_usable(receipt) or receipt["next_revision"]!=data["state"]["revision"] or receipt["turn_id"]!=data["state"]["pending_turn_id"] or results.size()!=1 or results[0]["kind"]!="ability_check" or not results[0]["outcome"] in ["success","failure","automatic_failure"]:
			stop("retry","Conditional narration needs the committed check receipt.")
			return
		var branch = "success" if results[0]["outcome"]=="success" else "failure"
		var attempt = job["check_attempt"]
		job["turn_id"]=receipt["turn_id"]
		var geo = PACK.identity(data["state"],job["turn_id"],attempt)
		geo.merge({"source_event_id":null,"facts":[]})
		var text = job["check_branches"][branch]
		job.erase("check_branches")
		job.erase("check_attempt")
		accept_combined(job,{"text":text,"recap":"","geography":geo,"story":[],"discoveries":[]},attempt)
		return
	if job.has("unresolved_prose"):
		var state = data["state"]
		var recovered = registry.recover(campaign_id,job["tool"]["request_id"])
		if recovered.get("status")!="pending_narration" or state["pending_turn_id"]!=recovered["receipt"]["turn_id"]:
			stop("retry","Observation receipt recovery required.")
			return
		job["turn_id"]=recovered["receipt"]["turn_id"]
		var proposal = job["unresolved_prose"].duplicate(true)
		var attempt = job["unresolved_attempt"]
		proposal["geography"].merge(PACK.identity(state,job["turn_id"],attempt),true)
		var context = scene_context(state)
		var world_check = proposal.duplicate(true)
		world_check["discoveries"]=proposal["discoveries"].filter(func(entry): return entry["kind"] in DISCOVERY)
		if not context.get("ok",false) or not combined_valid(world_check,state,job["turn_id"],attempt,context["ids"]):
			stop("retry","Saved DM proposal no longer matches the public scene.")
			return
		job.erase("unresolved_prose")
		job.erase("unresolved_attempt")
		accept_combined(job,proposal,attempt)
		return
	if not standalone(job):
		super.recover_active()
		return
	var rid=job["tool"]["request_id"]
	var event=RECON.new().standalone_event(campaign_id,rid)
	if not event.get("ok",false):
		stop("retry","Standalone narration recovery unavailable.")
		return
	if event.get("found",false):
		after_narration(job,event)
		return
	var verified=outcome(job)
	if verified.is_empty() or not context_builder.current_narration_revision(data["state"],job,verified["revision"],registry.session):
		stop("retry","Standalone settlement changed; recover before narration.")
		return
	job["turn_id"]=rid
	var context=scene_context(data["state"])
	if not context.get("ok",false):
		stop("retry","Narration context unavailable.")
		return
	var payload={"settlement":verified,"turn_id":rid,"scene":context["scene"],"player_text":job["intent"]["args"].get("text",""),"maturity_id":data["state"]["campaign"].get("maturity_id","standard")}
	if job.get("stage")=="reconcile":
		reconcile(job,verified,context["ids"])
	else:
		ask("narrate",job,payload)

func missing_attributes(req: Dictionary,result: Dictionary) -> void:
	var job = active().duplicate(true)
	if req["kind"]!="inspect_inscription" or job.get("attribute_attempted",false):
		super.missing_attributes(req,result)
		return
	job["attribute_attempted"]=true
	job["attribute_details"]=result["details"].duplicate(true)
	# The base dispatch saves the one-attempt marker before sending anything.
	super.ask("attribute",job,result["details"]["context"])

func receive_attribute(identity: Dictionary,result: Dictionary) -> Dictionary:
	if not matches(identity,"attribute"):
		return failure("Stale inscription proposal.")
	var job = active().duplicate(true)
	var req = job["tool"]
	retire_attempt()
	if not DTO.exact_keys(result,["inscription"]) or not registry.noncombat.inscription_valid(result["inscription"]):
		reject_local(req,"Invalid inscription proposal.")
		return failure("Invalid inscription proposal.")
	if not prepare_review(req,"execute"):
		return failure("Inscription inspection is no longer eligible.")
	running=true
	var resumed = registry.execute(campaign_id,req,review_tool,{"details":job.get("attribute_details"),"inscription":result["inscription"]})
	running=false
	if not reload():
		return failure("Inscription settlement unavailable.")
	var settled = registry.session.settlement(campaign_id,req["request_id"])
	if settled.get("found",false) and settled["status"]=="committed" and registry.session.same_request(settled["request"],req):
		finish("committed",tool_message(req,settled,"Inscription inspected."))
		return {"ok":true}
	if resumed.get("code") in ["invalid","unsupported","decision_required","review_required"]+REG.ITEM_REJECTIONS:
		reject_local(req,str(resumed.get("error","Inscription proposal rejected.")))
	else:
		stop("retry",str(resumed.get("error","Inscription settlement requires recovery.")))
	return failure(status)

func ask_inbound(job: Dictionary) -> void:
	var state = data["state"]
	if job.get("dm_reply_revision")!=state["revision"]:
		stop("retry","Saved DM reply no longer matches the session revision.")
		return
	var translation_job=job.duplicate(true)
	translation_job["intent"]["args"]["text"]=job["dm_reply"]
	var packet = interpreter_context(state,translation_job)
	if packet.is_empty():
		stop("retry","Translator references are unavailable.")
		return
	packet["source"]="dm"
	packet["text"]=job["dm_reply"]
	packet.erase("intent")
	packet["current_player_action"]=job["intent"]["args"].get("text","")
	if not packet["current_player_action"].is_empty():
		var history: Array = packet.get("recent_reference",[])
		history.append({"speaker":"player","text":packet["current_player_action"]})
		packet["recent_reference"]=bound_translator_history(history)
	packet.erase("direct_operations")
	packet.erase("transfer_operations")
	packet["player_transfer"]=job.get("player_transfer",{})
	if job.get("dm_reply_conversation","adventure")!="adventure":
		if packet.get("combat",{}).get("encounter_id")!=job["dm_reply_conversation"]:
			stop("retry","Combat conversation changed before return translation.")
			return
		packet["role"]="combat"
		packet["opening"]=job.get("combat_entry",false) or job.get("combat_return",false)
		packet["operations"]=registry.catalogue()["tools"].filter(func(row): return not packet["opening"] and row["id"] in COMBAT_RETURN)
		packet["lookup_facts"]=job.get("lookup_facts",[]).map(func(fact):
			return {"category":fact["category"],"subject":fact["subject"],"records":fact["records"].map(func(record): return {"id":record.get("index",""),"name":record.get("name","")})}
		)
		packet["combat"]["resolved_player_move"]=job.get("direct_combat",false) and not job["tool"].is_empty()
		if not job["tool"].is_empty():
			var earlier=context_builder.dm_step_outcomes(state,job,registry.session)
			var current=outcome(job)
			if not earlier.get("ok",false) or current.is_empty():
				stop("retry","Verified combat outcomes unavailable.")
				return
			packet["committed_operations"]=earlier["outcomes"]
			var latest=context_builder.concise_outcome(job["tool"]["kind"],{"settlement":current})
			latest["operation_number"]=packet["committed_operations"].size()+1
			packet["committed_operations"].append(latest)
		ask("inbound",job,packet)
		return
	if job.get("tool",{}).get("kind") in ["outcome_acknowledge","death_recovery"]:
		packet["role"]="aftermath"
		packet["operations"]=[]
		ask("inbound",job,packet)
		return
	var fresh_view=context_view(state)
	var projected = fresh_view.get("interaction_extension",{})
	packet["references"]["local_actors"]=projected.get("public_actors",[]).slice(0,16)
	var interaction=fresh_view.get("interaction")
	if interaction is Dictionary:
		packet["references"]["party_ids"]=interaction.get("party_members",[]).filter(func(row): return row.get("location_id")==state["location_id"]).map(func(row): return row["actor_id"])
	packet["references"]["local_objects"]=projected.get("story_records",[]).filter(func(row): return row.get("location_id")==state["location_id"] and str(row.get("identity_key","")).begins_with("object:")).slice(0,16)
	packet["operations"]=registry.catalogue()["tools"].filter(func(row): return row["id"] in INBOUND_OPERATIONS+DISCOVERY+["travel","story_update","ability_check"])
	packet["geography_fields"]=PACK.geography_fact_fields()
	var stock = registry.session.read(state,[SQL.stmt("SELECT a.id AS actor_id,i.id AS instance_id,d.name,i.quantity FROM item_instances i JOIN item_definitions d ON d.id=i.definition_id JOIN actors a ON a.id=i.actor_id JOIN actor_instances ai ON ai.actor_id=a.id WHERE a.location_id=? AND a.kind='npc' AND ai.visibility='player' ORDER BY a.id,i.id LIMIT 24",[state["location_id"]])])
	if not stock.get("ok",false):
		stop("retry","Local transfer references are unavailable.")
		return
	packet["references"]["local_npc_inventory"]=stock["sets"][0]
	if not job["tool"].is_empty():
		var verified = outcome(job)
		if verified.is_empty():
			stop("retry","Prior Godot operation could not be verified.")
			return
		packet["committed_operation"]={"kind":job["tool"]["kind"],"args":job["tool"]["args"],"result":context_builder.concise_outcome(job["tool"]["kind"],{"settlement":verified})}
		var earlier = context_builder.committed_steps(state,job,registry)
		if not earlier.get("ok",false):
			stop("retry","Earlier Godot operations could not be verified.")
			return
		packet["earlier_committed_operations"]=earlier["outcomes"]
	ask("inbound",job,packet)

func skip_combat_translation(identity: Dictionary,result: Dictionary,job: Dictionary,reason: String) -> Dictionary:
	adapter.boundary("combat_translation_skipped",reason,result)
	return receive_combat_translation(identity,{},job)

func receive_combat_translation(identity: Dictionary,result: Dictionary,job: Dictionary) -> Dictionary:
	var operations = result.get("operations",[])
	var lookup = result.get("lookup",{})
	var continues = result.get("continue",false)
	if not continues is bool or result.keys().any(func(key):return not key in ["operations","lookup","continue"]) or not operations is Array or operations.size()>1 or not lookup is Dictionary or (not lookup.is_empty() and (not operations.is_empty() or not registry.lookup_subjects_valid(lookup))) or ((job.get("combat_entry",false) or job.get("combat_return",false)) and (not operations.is_empty() or not lookup.is_empty())):
		return skip_combat_translation(identity,result,job,"Invalid combat return translation.")
	if job.get("direct_combat",false) and not job["tool"].is_empty() and (not operations.is_empty() or not lookup.is_empty()):
		return skip_combat_translation(identity,result,job,"The player move already has a committed combat receipt.")
	var operation: Dictionary={}
	if not operations.is_empty():
		var entry=operations[0]
		if not DTO.exact_keys(entry,["kind","args","evidence"]) or not entry["kind"] in COMBAT_RETURN or not entry["args"] is Dictionary or not DTO.bounded_text(entry["evidence"],1000) or not job["dm_reply"].contains(entry["evidence"]):
			return skip_combat_translation(identity,result,job,"Combat command requires an exact source excerpt and registered operation.")
		operation={"kind":entry["kind"],"args":entry["args"]}
		var checked=operation.duplicate(true)
		if checked["kind"]=="apply_mechanics":
			var changes=checked["args"].get("changes")
			if not changes is Array or changes.any(func(change):return change is Dictionary and (change.get("kind") in ["currency","xp"] or (change.get("kind") in ["damage","heal","temporary_hp"] and not change.get("amount") is Dictionary))) or not resolve_roll_amounts(data["state"],job,changes):
				return skip_combat_translation(identity,result,job,"Combat damage or healing requires a verified roll reference, and awards wait for Adventure.")
		if not registry.interpreter_action_valid(checked) or not registry.dm_operation_bound(checked,job["lookup_facts"],""):
			return skip_combat_translation(identity,result,job,"Combat command is unsupported or missing verified rules or ownership.")
		if operation["kind"]=="encounter_advance" and not job.get("automatic_combat",false):
			return skip_combat_translation(identity,result,job,"Only explicit player input can pass the player's turn.")
	if continues and not operation.get("kind") in ["roll_dice","roll_save","roll_check","apply_mechanics"]:
		return skip_combat_translation(identity,result,job,"Only a pending roll or effect can ask for another combat step.")
	if (not operation.is_empty() and not job["tool"].is_empty() and (not job.get("dm_resolution",false) or job.get("dm_steps",[]).size()>=MAX_DM_OPERATIONS-1)) or (not lookup.is_empty() and int(job.get("dm_lookup_count",0))>=4):
		return skip_combat_translation(identity,result,job,"The requested combat continuation is unavailable.")
	job["combat_continue"]=continues
	job["combat_previous"]=job["tool"]
	job["combat_operation"]=operation
	job["combat_lookup"]=lookup
	job["combat_attempt"]=identity["attempt_id"]
	job["tool"]=tool_for(job["intent"],data["state"],"combat_observe",{"encounter_id":job["dm_reply_conversation"]})
	job["tool"]["request_id"]=registry.session.make_id()
	job["stage"]="execute"
	job["attempt"]={}
	retire_attempt()
	if not update_active(job):
		return failure(status)
	execute_active()
	return {"ok":true}

func continue_combat_reply(job: Dictionary) -> void:
	var operation: Dictionary=job["combat_operation"]
	var lookup: Dictionary=job["combat_lookup"]
	var continues: bool=job.get("combat_continue",false)
	if operation.is_empty() and lookup.is_empty():
		var passed: bool=job.get("automatic_combat",false)
		if passed:
			trace_stage("Godot","Godot","NPC turn passed","No executable NPC action was returned.")
		var message="Combat reply saved."
		if passed:
			message="No verified NPC action. Turn passed."
		elif job.get("pass_after_narration",false):
			message="Combat reply saved. Turn passed."
		elif not job.get("combat_entry",false) and job.get("combat_previous",{}).is_empty():
			message="Combat reply saved. No mechanical action was resolved."
		finish("committed",message)
		return
	job["combat_translated"]=true
	job["combat_reply_anchor"]=job["tool"]["request_id"]
	job["tool"]=job["combat_previous"]
	for key in ["combat_operation","combat_lookup","combat_continue","combat_previous","combat_attempt","dm_reply","dm_reply_revision","narration_event_id","candidate","geography","critical_verified"]:
		job.erase(key)
	job["lookup_revision"]=data["state"]["revision"]
	job["turn_id"]=job["intent"]["request_id"]
	job["stage"]="narrate"
	if not operation.is_empty():
		queue_combat_operation(job,operation,continues)
	else:
		receive_dm_lookup(job,lookup)

func receive_inbound(identity: Dictionary,result: Dictionary,job: Dictionary) -> Dictionary:
	if job.get("dm_reply_conversation","adventure")!="adventure":
		return receive_combat_translation(identity,result,job)
	if job.get("tool",{}).get("kind") in ["outcome_acknowledge","death_recovery"]:
		if not result.is_empty():
			adapter.boundary("resolved_story_translation","no new mechanics for verified aftermath",result)
		result={}
	var state = data["state"]
	var focus = result.get("map_focus",{})
	var geography = result.get("geography",{})
	var facts = geography.get("facts",[]) if geography is Dictionary else []
	var new_geography = facts is Array and facts.any(func(fact): return fact is Dictionary and fact.get("kind") in ["place","route","relationship","terrain_region"] and DTO.bounded_text(fact.get("evidence"),1000) and job["dm_reply"].contains(fact["evidence"]))
	if not job.get("map_received",false) and (new_geography or valid_map_focus(focus,job["dm_reply"]) or (job.has("requested_destination") and result.get("travel",{})=={})):
		job["map_translation"]=result
		job["stage"]="map"
		retire_attempt()
		job["attempt"]={}
		if not update_active(job):
			return failure(status)
		ask_map(job)
		return {"ok":true}
	if valid_map_focus(focus,job["dm_reply"]) and job.has("requested_destination") and focus["destination"] is String and registry.subject_matches_name(focus["destination"].strip_edges().to_lower().trim_prefix("the "),job["requested_destination"].strip_edges().to_lower().trim_prefix("the ")):
		job["charted_journey"]=focus
	var context = scene_context(state)
	if not context.get("ok",false):
		stop("retry","Current scene unavailable.")
		return failure(status)
	var translated: Dictionary={}
	for key in ["geography","story","discoveries"]:
		if result.has(key):
			translated[key]=result[key]
	var operations = result.get("operations",[])
	var travel = result.get("travel",{})
	var check = result.get("check",{})
	if result.keys().any(func(key): return not key in ["geography","story","discoveries","operations","travel","check","wait","map_focus"]):
		adapter.boundary("return_translation_fields","Adventure translation fields",result)
	if not operations is Array or operations.size()>4:
		adapter.boundary("return_operations","up to four typed Adventure operations",operations)
		operations=[]
	if not travel is Dictionary or not check is Dictionary or (not travel.is_empty() and not check.is_empty()) or not job["tool"].is_empty():
		if travel!={} or check!={}:
			adapter.boundary("return_action","one travel or check for an unresolved action",{"travel":travel,"check":check})
		travel={}
		check={}
	var discoveries = translated.get("discoveries",[])
	if discoveries is Array:
		translated["discoveries"]=normalize_actor_proposals(discoveries)
	if discoveries is Array and discoveries.filter(func(entry): return entry is Dictionary and entry.get("kind")=="loot_discover").size()>1:
		adapter.boundary("return_loot","one loot container per reply",discoveries)
		translated.erase("discoveries")
	translated["text"]=job["dm_reply"]
	var normalized = normalize_narration(translated,state,job["turn_id"],identity["attempt_id"],context["ids"])
	if normalized.is_empty():
		return failure(status)
	var encounter_entry: Dictionary={}
	for operation in operations:
		if not valid_inbound_operation(operation,job["dm_reply"]):
			adapter.boundary("return_operation","source-bound Adventure operation",operation)
			job["translation_warning"]=true
			continue
		if operation["kind"]=="encounter_start":
			if not encounter_entry.is_empty():
				adapter.boundary("encounter_translation","one encounter entry per reply",operation)
				continue
			encounter_entry=operation.duplicate(true)
			job["encounter_suggested_allies"]=encounter_entry["args"].get("allied_ids",[])
			encounter_entry["args"].erase("allied_ids")
			continue
		if operation["kind"] in TRANSFERS and operation["args"]["from_actor_id"]==actor_id and not player_consents_to_transfer(job,operation):
			adapter.boundary("transfer_consent","player authorization for this exact transfer in the current move",operation)
			continue
		if not normalized["discoveries"].any(func(entry): return entry["kind"]==operation["kind"] and registry.session.typed_equal(entry["args"],operation["args"])):
			var was_completed = (job.get("completed_steps",[])+[job["tool"]]).any(func(step): return step.get("kind")==operation["kind"] and registry.session.typed_equal(step.get("args"),operation["args"]))
			if not was_completed:
				normalized["discoveries"].append(operation)
	if not encounter_entry.is_empty():
		normalized["discoveries"].append(encounter_entry)
	if job["tool"].is_empty():
		var operation = {"kind":"observe","args":{"text":job["intent"]["args"]["text"]}}
		if not travel.is_empty():
			var args = approved_travel(job,travel)
			if not args.is_empty():
				if job.has("requested_destination") or job["intent"]["kind"]=="travel" and job["intent"].get("schema_version")=="2":
					job["approved_chart_travel"]={"args":args,"difficult":job["adjudicated_difficult_terrain"]}
					job.erase("dm_selected")
				else:
					operation={"kind":"travel","args":args}
		if not check.is_empty():
			if DTO.exact_keys(check,["args","evidence"]) and registry.dm_check_valid(check["args"]) and DTO.bounded_text(check["evidence"],1000) and job["dm_reply"].contains(check["evidence"]):
				var verified_check=basic_check_operation(state,job,check["args"],context["scene"])
				if not verified_check.is_empty():
					operation=verified_check
					job["dm_basic_check"]=true
			else:
				adapter.boundary("check_translation","source-bound basic ability check",check)
		var wait = result.get("wait",{})
		if operation["kind"]=="observe" and not job.has("approved_chart_travel") and not job.has("charted_journey") and DTO.exact_keys(wait,["seconds","evidence"]) and DTO.whole(wait["seconds"],1,86400) and DTO.bounded_text(wait["evidence"],1000) and job["dm_reply"].contains(wait["evidence"]):
			operation={"kind":"wait","args":{"seconds":wait["seconds"],"text":job["intent"]["args"]["text"]}}
			job["dm_wait_seconds"]=wait["seconds"]
		job["tool"]=tool_for(job["intent"],state,operation["kind"],operation["args"])
		if job.has("direct_failure"):
			job["tool"]["request_id"]=registry.session.make_id()
		job["unresolved_prose"]=normalized
		job["unresolved_attempt"]=identity["attempt_id"]
		job["stage"]="execute"
		job["attempt"]={}
		retire_attempt()
		if not update_active(job):
			return failure(status)
		execute_active()
		return {"ok":true}
	return accept_combined(job,normalized,identity["attempt_id"])

func valid_map_focus(value: Variant,text: String) -> bool:
	return DTO.exact_keys(value,["evidence","destination"]) and DTO.bounded_text(value["evidence"],1000) and text.contains(value["evidence"]) and (value["destination"]==null or (DTO.bounded_text(value["destination"],100) and value["evidence"].to_lower().contains(value["destination"].to_lower())))

func ask_map(job: Dictionary) -> void:
	var state: Dictionary=data["state"]
	var map=WORLD.new().known_chart(state)
	if not map.get("ok",false):
		var identity=PACK.identity(state,job["turn_id"],registry.session.make_id())
		identity["attempt_id"]=identity["request_id"]
		receive_map(identity,{},job.duplicate(true))
		return
	ask("map",job,{"current_text":job["dm_reply"],"current_player_action":job["intent"]["args"].get("text",""),"origin":state["location_id"],"requested_destination":job.get("requested_destination"),"map":map,"translated_facts":job["map_translation"].get("geography",{})})

func receive_map(identity: Dictionary,result: Dictionary,job: Dictionary) -> Dictionary:
	var translation: Dictionary=job["map_translation"]
	job.erase("map_translation")
	job["map_received"]=true
	var facts = result.get("facts",[])
	if facts is Array and facts.size()<=32 and not facts.is_empty():
		var geography = translation.get("geography",{})
		var earlier: Array=geography.get("facts",[]) if geography is Dictionary and geography.get("facts",[]) is Array else []
		translation["geography"]={"facts":(earlier+facts.filter(func(f): return not f in earlier)).slice(0,32)}
	job["map_positions"]=ADAPTER.map_geometry(result)
	return receive_inbound(identity,translation,job)

func approved_travel(job: Dictionary,travel: Dictionary) -> Dictionary:
	if DTO.exact_keys(travel,["kind","args","evidence"]) and travel["kind"]=="travel" and DTO.bounded_text(travel["evidence"],1000) and job["dm_reply"].contains(travel["evidence"]) and DTO.exact_keys(travel["args"],["route_id","destination_id","pace","fast_travel","difficult"]) and travel["args"]["difficult"] is bool:
		var args = travel["args"].duplicate()
		args.erase("difficult")
		args["text"]=job["intent"]["args"]["text"]
		if registry.interpreter_action_valid({"kind":"travel","args":args}) and (job["intent"]["kind"]!="travel" or registry.session.typed_equal(args,job["intent"]["args"])):
			job["adjudicated_difficult_terrain"]=travel["args"]["difficult"]
			job["dm_selected"]=true
			return args
	adapter.boundary("travel_translation","approved route matching the current action",travel)
	return {}

func valid_inbound_operation(entry: Variant,text: String) -> bool:
	if not DTO.exact_keys(entry,["kind","args","evidence"]) or not entry["kind"] in INBOUND_OPERATIONS or not DTO.bounded_text(entry["evidence"],1000) or not text.contains(entry["evidence"]) or not entry["args"] is Dictionary:
		return false
	var args = entry["args"].duplicate()
	if entry["kind"] in ["party_membership","object_interact"]:
		if args.has("source_event_id"):
			return false
		args["source_event_id"]=1
	if entry["kind"]=="encounter_start":
		var allies = args.get("allied_ids",[])
		args.erase("allied_ids")
		if not DTO.exact_keys(args,["participant_ids"]) or not args["participant_ids"] is Array or not allies is Array:
			return false
		var ids: Array=args["participant_ids"]
		return ids.size()>=2 and ids.size()<=12 and allies.size()<=ids.size() and allies.all(func(id): return id in ids) and ids.all(func(id): return DTO.id_valid(id) or (id is String and id.begins_with("@") and id.substr(1).is_valid_int() and int(id.substr(1))>=0 and int(id.substr(1))<32 and id=="@"+str(int(id.substr(1)))))
	return registry.arguments_valid(args,REG.TOOLS[entry["kind"]][0])

func receive(identity: Dictionary,result: Dictionary) -> Dictionary:
	var stage=identity.get("stage","")
	if stage=="attribute":
		return receive_attribute(identity,result)
	if not matches(identity,stage):
		return failure("Stale semantic response.")
	if JSON.stringify(result).length()>65536:
		if stage=="map":
			return receive_map(identity,{},active().duplicate(true))
		adapter.boundary("response_limit","reply up to 65536 characters",result)
		if stage=="inbound":
			return receive_inbound(identity,{},active().duplicate(true))
		stop("retry","The AI reply exceeded the size limit. Retry the saved request.")
		return failure(status)
	var job=active().duplicate(true)
	if stage=="map":
		return receive_map(identity,result,job)
	if stage=="inbound":
		return receive_inbound(identity,result,job)
	if stage=="narrate":
		if not DTO.exact_keys(result,["text"]) or not DTO.bounded_text(result["text"],12000):
			stop("retry","The DM returned no usable prose.")
			return failure(status)
		job["dm_reply"]=result["text"]
		job["dm_reply_revision"]=data["state"]["revision"]
		job["dm_reply_conversation"]=str(adapter.payload.get("combat",{}).get("encounter_id",""))
		if job["dm_reply_conversation"].is_empty() or not adapter.payload.get("combat",{}).get("active",false):
			job["dm_reply_conversation"]="adventure"
		job["shared_adventure"]=job["dm_reply_conversation"]=="adventure"
		job["stage"]="inbound"
		job["attempt"]={}
		retire_attempt()
		if not update_active(job):
			block_view("The DM reply could not be saved.")
			return failure(status)
		ask_inbound(job)
		return {"ok":true}
	if stage=="adjudicate":
		stop("clarification","Obsolete provider assessment cannot authorize an action.")
		return failure(status)
	if stage=="interpret":
		return receive_interpreter_envelope(identity,result)
	if stage=="critical":
		var verified=outcome(job)
		var context=scene_context(data["state"])
		if verified.is_empty() or not context.get("ok",false):
			stop("retry","Outcome or canon unavailable.")
			return failure(status)
		var public_outcome=verified if standalone(job) else PACK.public_receipt(verified)
		var ext=BASE.new().gameplay_view(campaign_id).get("interaction_extension",{})
		if ext.get("revision")!=data["state"]["revision"]:
			stop("retry","Review context changed.")
			return failure(status)
		var known=independent.public_ids(context["scene"],ext)
		var original=str(job["intent"]["args"].get("text",""))
		var checked=independent.parse_report(result,job["candidate"]["text"],original,public_outcome,known)
		if not checked.get("ok",false):
			return correction(job,checked["error"])
		if not job.has("first_review"):
			job["first_review"]=result.duplicate(true)
			job["attempt"]={}
			inflight={}
			if not update_active(job):
				return failure("First review persistence unconfirmed.")
			advance.call_deferred()
			return {"ok":true}
		var merged=independent.reconcile(job["first_review"],result,job["candidate"]["text"],original,public_outcome,known)
		if not merged.get("ok",false):
			return correction(job,merged["error"])
		if not merged["effects"].is_empty():
			job["second_review"]=result.duplicate(true)
			return prepare_consequence(job,merged["effects"][0])
		job["critical_verified"]=true
		job["critical_claims"]=result["claims"].duplicate(true)
		job["second_review"]=result.duplicate(true)
		job["stage"]="background"
		if job.has("combined_world"):
			var world=job["combined_world"]
			job["geography"]=world["geography"]
			job["story"]=world["story"]
			job["discoveries"]=world["discoveries"]
			job["story_index"]=0
			job["discovery_index"]=0
			job["definition_refs"]={}
			job["discovery_receipts"]={}
			job["stage"]="reconcile"
		job["attempt"]={}
		inflight={}
		if not update_active(job):
			return failure("Critical review persistence unconfirmed.")
		refresh()
		advance.call_deferred()
		return {"ok":true}
	if stage=="background":
		if not DTO.exact_keys(result,["geography","story","discoveries"]) or not valid_discoveries(result["discoveries"],job["candidate"]["text"]):
			stop("retry","Invalid deferred discovery proposal.")
			return failure(status)
		job["discoveries"]=result["discoveries"].duplicate(true)
		job["discovery_index"]=0
		job["definition_refs"]={}
		job["discovery_receipts"]={}
		if not update_active(job):
			return failure("Discovery work persistence unconfirmed.")
		return super.receive(identity,{"geography":result["geography"],"story":result["story"]})
	return super.receive(identity,result)


func accept_combined(job: Dictionary,result: Dictionary,attempt: String) -> Dictionary:
	var verified=outcome(job)
	if verified.is_empty():
		stop("retry","Verified outcome unavailable.")
		return failure(status)
	# Recovery and aftermath are descriptive only; no new persistent writes.
	if job.get("tool",{}).get("kind")=="outcome_acknowledge":
		if not result["geography"].get("facts",[]).is_empty() or not result["story"].is_empty() or not result["discoveries"].is_empty():
			return correction(job,"Combat aftermath is already committed. Narrate only verified consequences; no new persistent changes.")
	if job.get("tool",{}).get("kind")=="death_recovery":
		if not result["geography"].get("facts",[]).is_empty() or not result["story"].is_empty() or not result["discoveries"].is_empty():
			return correction(job,"Recovery is already committed. Describe waking at the confirmed inn only; return no geography, story changes or discoveries.")
	var current_combat=registry.session._encounter_read(data["state"])
	if not current_combat.get("ok",false):
		stop("retry","DM conversation identity unavailable.")
		return failure(status)
	job["dm_conversation"]=job.get("dm_reply_conversation",current_combat["encounter"].get("id","adventure"))
	if job["dm_conversation"]!="adventure" and (not result["geography"].get("facts",[]).is_empty() or not result["story"].is_empty() or not result["discoveries"].is_empty()):
		return correction(job,"Combat narration may describe the verified action. Return world updates after combat.")
	job["candidate"]=PACK.identity(data["state"],job["turn_id"],attempt)
	job["candidate"]["text"]=result["text"]
	if result["recap"].is_empty():
		job.erase("narrative_recap")
		job.erase("local_recap_hash")
	else:
		job["narrative_recap"]=result["recap"]
		job["local_recap_hash"]=result["recap"].sha256_text()
	job["geography"]=result["geography"].duplicate(true)
	# Combined transport uses one identity; the B4 local transaction uses
	# distinct operation IDs for narration and geography. Allocate only
	# after checking the exact provider envelope above.
	job["geography"]["request_id"]=registry.session.make_id()
	job["story"]=result["story"].duplicate(true)
	job["discoveries"]=result["discoveries"].duplicate(true)
	job["story_index"]=0
	job["discovery_index"]=0
	job["definition_refs"]={}
	job["discovery_receipts"]={}
	job["local_candidate_hash"]=result["text"].sha256_text()
	job["local_outcome_hash"]=canonical_outcome_hash(verified)
	job["local_outcome_hash_version"]=2
	job["critical_verified"]=true
	job["stage"]="reconcile"
	job["attempt"]={}
	inflight={}
	if not update_active(job):
		adapter.diagnostic("narration_journal_write_unconfirmed")
		block_view(status)
		return failure("Combined narration persistence unconfirmed.")
	status="Saving the DM reply…"
	refresh_confirmed(true)
	advance.call_deferred()
	return {"ok":true}

func correction(job: Dictionary,message: String) -> Dictionary:
	inflight={}
	var count=int(job.get("correction_count",0))
	if count>=1:
		stop("critical_blocked",message+" Correction limit reached; no confirmed prose displayed.")
		return failure(status)
	job["correction_count"]=count+1
	job["correction"]=message
	job.erase("candidate")
	job.erase("combined_world")
	job.erase("critical_verified")
	job.erase("critical_claims")
	job.erase("first_review")
	job.erase("second_review")
	job.erase("verified_only")
	job["stage"]="narrate"
	job["attempt"]={}
	if not update_active(job):
		return failure("Correction persistence unconfirmed.")
	advance.call_deferred()
	return {"ok":true}

func reconcile(job: Dictionary,receipt: Dictionary,known: Array) -> void:
	var context=scene_context(data["state"])
	if not context.get("ok",false) or not reviewed_candidate(job,receipt,context["scene"]):
		stop("critical_blocked","Durable independent review no longer matches exact candidate/outcome; recover before committing narration.")
		return
	if standalone(job):
		# This reconciler owns only data and its guarded SQLite transaction.
		var reconciler = RECON.new()
		var work = reconciler.commit_standalone.bind(
			campaign_id, job["tool"], job["candidate"], job["geography"], known,
			job["intent"]["args"].get("text", ""), job.get("critical_verified", false),
			str(job.get("narrative_recap", "")),str(job.get("dm_conversation","adventure")),job.has("dm_reply"),job.get("map_positions",{}),job.get("charted_journey",{}))
		running = true
		BACKGROUND_JOB.start(get_tree(), work, reconciler, standalone_narration_saved.bind(job, Time.get_ticks_usec()), TRACE.context_for_database(registry.session.path(campaign_id)))
		return
	# Only the older review path requires all proposals to reconcile.
	if not job.has("dm_reply"):
		var planned=RECON.new().plan(data["state"],job["geography"],job["candidate"]["text"],known)
		if not planned.get("ok",false) or planned["audit"].any(func(row): return row["status"]!="accepted"):
			stop("retry","Deferred geography conflicts; reviewed preview remains provisional.")
			return
	super.reconcile(job,receipt,known)

func standalone_narration_saved(result: Dictionary, job: Dictionary, started: int) -> void:
	running = false
	PERF.record("standalone_narration_settlement", started)
	if closed or is_queued_for_deletion():
		return
	if not result.get("found", false):
		stop("retry", str(result.get("error", "Standalone narration reconciliation unconfirmed.")))
		return
	if not reload():
		block_view("The DM reply was saved. Use Turn → Retry to refresh the campaign.")
		return
	if not registry.session.same_request(active().get("tool"), job["tool"]):
		block_view("The DM reply was saved for a different pending request. Use Turn → Retry.")
		return
	var publication_started = Time.get_ticks_usec()
	after_narration(job, result)
	PERF.record("committed_narration_publish", publication_started)


func transfer_has_current_text(job: Dictionary) -> bool:
	var text: String = job.get("intent",{}).get("args",{}).get("text","")
	return has_message_content(text)

static func has_message_content(text: String) -> bool:
	return RegEx.create_from_string("[\\p{L}\\p{N}]").search(text)!=null

func player_consents_to_transfer(job: Dictionary, operation: Dictionary) -> bool:
	var consent: Dictionary = job.get("player_transfer",{})
	return transfer_has_current_text(job) and consent.get("kind")==operation["kind"] and registry.session.typed_equal(consent.get("args"),operation["args"])

func normalize_actor_proposals(entries: Array) -> Array:
	var normalized = entries.duplicate(true)
	var names: Dictionary = {}
	for entry in normalized:
		if not entry is Dictionary or entry.get("kind")!="actor_generate" or not entry.get("args") is Dictionary:
			continue
		var args: Dictionary = entry["args"]
		# Godot owns the durable key. Public discoveries use private stat blocks.
		args.erase("generation_key")
		if args.get("sheet_visibility")=="descriptive_only":
			args["sheet_visibility"]="private"
		args.merge({"existing_actor_id":null,"coins":null,"attitude":null})
		if args["existing_actor_id"]==null and DTO.bounded_text(args.get("name"),80):
			var name: String = args["name"]
			var key = name.strip_edges().to_lower()
			names[key]=int(names.get(key,0))+1
			if names[key]>1:
				var suffix = " "+str(names[key])
				args["name"]=name.left(80-suffix.length())+suffix
	return normalized

func valid_discoveries(value: Variant,text: String) -> bool:
	if not value is Array or value.size()>8:
		return false
	for entry in value:
		if not (DTO.exact_keys(entry,["evidence","kind","args"]) or (DTO.exact_keys(entry,["evidence","kind","args","award"]) and entry["kind"]=="loot_discover" and entry["award"]==true)) or not entry["kind"] in DISCOVERY or not DTO.bounded_text(entry["evidence"],1000) or not text.contains(entry["evidence"]) or not entry["args"] is Dictionary:
			return false
		var args=entry["args"].duplicate(true)
		if args.has("source_event_id") or (entry["kind"]=="actor_generate" and args.has("generation_key")):
			return false
		args["source_event_id"]=1
		if entry["kind"]=="actor_generate":
			args["generation_key"]="00000000000000000000000000000000"
			if args.get("visibility")!="player" or args.get("sheet_visibility")!="private":
				return false
		if not registry.arguments_valid(args,REG.TOOLS[entry["kind"]][0]):
			return false
	return true

# The journal's source pointer is not authority on its own. Bind it to
# the actual completed action's narration, not merely any public event with
# matching words. This remains valid after subsequent descriptive revisions.
func committed_job_source(job: Dictionary,state: Dictionary) -> bool:
	var req=job.get("tool",{})
	var event_id=job.get("narration_event_id")
	if not DTO.id_valid(req.get("request_id")) or not DTO.whole(event_id,1) or req.get("campaign_id")!=state["campaign_id"] or req.get("actor_id")!=state["actor_id"]:
		return false
	var settled=registry.session.settlement(state["campaign_id"],req["request_id"])
	if not settled.get("ok",false) or not settled.get("found",false) or not registry.session.same_request(settled.get("request"),req) or settled.get("status")!="committed":
		return false
	if standalone(job):
		var linked=RECON.new().standalone_event(state["campaign_id"],req["request_id"])
		return linked.get("ok",false) and linked.get("found",false) and linked.get("event_id")==event_id
	if settled.get("logical_turn_id")!=job.get("turn_id") or settled.get("event_id")!=event_id:
		return false
	var receipt=registry.resolver.store.receipt_by_id(state["campaign_id"],job["turn_id"])
	return receipt.get("ok",false) and receipt.get("found",false) and receipt.get("narration_event_id")==event_id

func discovery_arguments(job: Dictionary,state: Dictionary,index: int,request_id: String,recovered: Dictionary={}) -> Dictionary:
	var entries=job.get("discoveries",[])
	if index<0 or index>=entries.size() or not DTO.id_valid(request_id):
		return {}
	var entry=entries[index]
	var event_id=job.get("narration_event_id")
	if not DTO.whole(event_id,1) or not committed_job_source(job,state):
		return {}
	var source=registry.session.source(state,event_id)
	var text = str(source.get("data",{}).get("text",""))
	if source.get("kind")!="narration" or not registry.session.public_source(source) or not (valid_discoveries([entry],text) or (job.get("shared_adventure",false) and valid_inbound_operation(entry,text))):
		return {}
	var args=entry["args"].duplicate(true)
	if entry["kind"] in DISCOVERY+["party_membership","object_interact"]:
		args["source_event_id"]=event_id
	if entry["kind"]=="actor_generate":
		args["generation_key"]=request_id
		if args.get("existing_actor_id")==null and args.get("name") is String:
			var found=enquiry("actors",{"location_id":args["location_id"]},64)
			if not found.get("ok",false) or found.get("data",{}).get("truncated",true):
				return {}
			var matches_found: Array=[]
			for individual in found["data"].get("actors",[]):
				if str(individual.get("name","")).strip_edges().to_lower()==str(args["name"]).strip_edges().to_lower():
					matches_found.append(individual)
			if matches_found.size()>1 or (matches_found.size()==1 and (matches_found[0].get("occupation")!=args["occupation"] or matches_found[0].get("kind")!=args["kind"])):
				return {}
			if matches_found.size()==1:
				args["existing_actor_id"]=matches_found[0]["actor_id"]
				if not recovered.is_empty() and recovered.get("result",{}).get("actor_id")==args["existing_actor_id"] and recovered.get("request",{}).get("args",{}).get("existing_actor_id")==null:
					args["existing_actor_id"]=null
	if entry["kind"]=="encounter_start":
		for i in range(args["participant_ids"].size()):
			var ref: String=args["participant_ids"][i]
			if not ref.begins_with("@"):
				continue
			var earlier=int(ref.substr(1))
			if earlier>=index:
				return {}
			var generated=job.get("discovery_receipts",{}).get(str(earlier),{})
			var prior=registry.session.settlement(state["campaign_id"],str(generated.get("request_id","")))
			var actor=prior.get("result",{}).get("actor_id")
			if generated.get("kind")!="actor_generate" or prior.get("status")!="committed" or not registry.session.same_request(prior.get("request"),generated) or not DTO.id_valid(actor):
				return {}
			args["participant_ids"][i]=actor
	if entry["kind"]=="loot_discover":
		for item in args["items"]:
			if item["definition_id"].begins_with("@"):
				var reference=item["definition_id"].trim_prefix("@")
				if not reference.is_valid_int() or str(int(reference))!=reference or int(reference)<0 or int(reference)>=index:
					return {}
				var original=entries[int(reference)]
				if not original["kind"] in ["define_custom","define_official"]:
					return {}
				var recorded=job.get("discovery_receipts",{}).get(reference,{})
				var prior=registry.session.settlement(state["campaign_id"],str(recorded.get("request_id","")))
				var expected=original["args"].duplicate(true)
				expected["source_event_id"]=event_id
				if not prior.get("ok",false) or not prior.get("found",false) or prior.get("status")!="committed" or not registry.session.same_request(prior.get("request"),recorded) or recorded.get("kind")!=original["kind"] or not registry.session.typed_equal(recorded.get("args"),expected) or prior["revision"]>state["revision"]:
					return {}
				var definition=prior["result"].get("definition_id")
				if not definition is String or definition.is_empty() or definition.begins_with("@"):
					return {}
				item["definition_id"]=definition
	return args

func discovery_request_valid(req: Dictionary,job: Dictionary,state: Dictionary,settled: Dictionary={}) -> bool:
	var index=int(job.get("discovery_index",0))
	var entries=job.get("discoveries",[])
	if index<0 or index>=entries.size() or not registry.session.same_request(req,job.get("story_request")) or req.get("kind")!=entries[index]["kind"] or req.get("campaign_id")!=state["campaign_id"] or req.get("actor_id")!=state["actor_id"]:
		return false
	if settled.is_empty():
		if req.get("expected_revision")!=state["revision"]:
			return false
	elif not registry.session.same_request(settled.get("request"),req) or settled.get("status")!="committed" or settled.get("revision")!=state["revision"]:
		return false
	var expected=discovery_arguments(job,state,index,req.get("request_id",""),settled)
	return not expected.is_empty() and registry.session.typed_equal(req.get("args"),expected) and registry.arguments_valid(expected,REG.TOOLS[req["kind"]][0])

func stage_encounter_review(req: Dictionary,job: Dictionary,state: Dictionary) -> bool:
	if req["kind"]!="encounter_start" or not job.get("shared_adventure",false) or job.has("confirmed_encounter_allies"):
		return false
	var fresh=context_view(state)
	var ids: Array=req["args"]["participant_ids"].duplicate()
	var original: Array=job["discoveries"][int(job["discovery_index"])]["args"]["participant_ids"]
	var allies: Array=[actor_id]
	for suggestion in job.get("encounter_suggested_allies",[]):
		var index:int=original.find(suggestion)
		if index>=0 and ids[index] not in allies:
			allies.append(ids[index])
	var candidates: Dictionary={}
	var local_view=fresh.get("interaction_extension",{}).get("public_actors",[])
	for row in local_view:
		if row.get("location_id")==state["location_id"] and row.get("death_status")!="dead":
			candidates[row["actor_id"]]={"id":row["actor_id"],"name":row["name"],"role":row.get("occupation",""),"portrait":row.get("portrait","")}
	var interaction=fresh.get("interaction")
	if interaction is Dictionary:
		for member in interaction.get("party_members",[]):
			var member_id=member["actor_id"]
			if candidates.has(member_id):
				if not member_id in allies:
					allies.append(member_id)
				if not member_id in ids:
					ids.append(member_id)
	ids=ids.filter(func(id): return id!=actor_id and candidates.has(id))
	ids.push_front(actor_id)
	allies=allies.filter(func(id): return id in ids)
	job["encounter_review"]={"id":req["request_id"],"revision":state["revision"],"player":state["actor"].get("name","Player"),"actors":candidates.values(),"participants":ids,"allies":allies}
	job["stage"]="encounter_review"
	if update_active(job):
		status="Review the fight lineup before rolling initiative."
		refresh_confirmed(true)
	return true

func end_player_combat_turn() -> Dictionary:
	if closed or running or notifying or not reload() or not active().is_empty():
		return failure("Finish the pending action first.")
	var state=data["state"]
	var battle=registry.session._encounter_read(state)
	var encounter: Dictionary=battle.get("encounter",{})
	if encounter.get("status")!="active" or encounter.get("active_actor_id")!=actor_id or encounter.get("death_states",{}).get(actor_id,{}).get("state")=="dead":
		return failure("It is not your turn.")
	var req={"schema_version":"2","campaign_id":campaign_id,"actor_id":actor_id,"expected_revision":state["revision"],"request_id":registry.session.make_id(),"kind":"encounter_advance","args":{"encounter_id":encounter["id"],"active_actor_id":actor_id}}
	var result=combat_lifecycle(req)
	if result.get("ok",false):
		advance.call_deferred()
	return result

func roll_new_encounter_actor(review_id: String) -> Dictionary:
	if closed or running or notifying or not reload():
		return failure("Fight lineup is unavailable.")
	var job=active().duplicate(true)
	var review=job.get("encounter_review",{})
	if job.get("stage")!="encounter_review" or review.get("id")!=review_id or review.get("revision")!=data["state"]["revision"]:
		return failure("Fight lineup changed.")
	var drafts: Array=review["actors"].filter(func(row): return row.get("draft",false))
	if drafts.size()>=11:
		return failure("This lineup already has eleven new character drafts.")
	var names: Array=review["actors"].map(func(row): return row["name"].to_lower())
	var generator=preload("res://persistence/actor_generation.gd")
	var name: String=""
	for attempt in range(32):
		name=generator.roll_name()
		if not name.to_lower() in names:
			break
	if name.is_empty() or name.to_lower() in names:
		return failure("A unique local name could not be rolled.")
	var row={"id":registry.session.make_id(),"name":name,"role":"Commoner","draft":true}
	review["actors"].append(row)
	if not update_active(job):
		return failure("The new combatant draft could not be saved.")
	return {"ok":true,"actor":row}

func resolve_encounter_review(review_id: String, sides: Dictionary, cancelled: bool=false) -> Dictionary:
	if closed or running or notifying or not reload():
		return failure("Fight lineup is unavailable.")
	var job=active().duplicate(true)
	var review=job.get("encounter_review",{})
	if job.get("stage")!="encounter_review" or review.get("id")!=review_id or review.get("revision")!=data["state"]["revision"]:
		return failure("Fight lineup changed. Reopen the current lineup.")
	if cancelled:
		trace_stage("Player / GUI","Godot","Fight lineup cancelled",{"review_id":review_id})
		finish("committed","Fight cancelled. The narration remains in the log.")
		return {"ok":true}
	var allowed: Array=review["actors"].map(func(row): return row["id"])
	if sides.size()>11 or not sides.keys().all(func(id): return id in allowed) or not sides.values().all(func(side): return side in ["ally","enemy"]) or not "enemy" in sides.values():
		return failure("Choose at least one opponent and at most eleven other combatants.")
	var ids: Array=[actor_id]
	var allies: Array=[actor_id]
	var index=int(job["discovery_index"])
	var encounter: Dictionary=job["discoveries"][index]
	for row in review["actors"]:
		var selected=row["id"]
		if not sides.has(selected):
			continue
		var ref: String=selected
		if row.get("draft",false):
			var args={"template_ids":["commoner"],"existing_actor_id":null,"kind":"npc","name":row["name"],"occupation":"Commoner","location_id":data["state"]["location_id"],"visibility":"player","sheet_visibility":"private","possessions":[],"coins":null,"attitude":null}
			job["discoveries"].insert(index,{"kind":"actor_generate","args":args,"evidence":encounter["evidence"]})
			ref="@"+str(index)
			index+=1
		ids.append(ref)
		if sides[selected]=="ally":
			allies.append(ref)
	encounter["args"]["participant_ids"]=ids
	job["confirmed_encounter_allies"]=allies
	job.erase("encounter_review")
	job.erase("story_request")
	job["stage"]="post_story"
	if not update_active(job):
		return failure("Fight lineup could not be saved.")
	trace_stage("Player / GUI","Godot","Fight lineup confirmed",{"participants":ids,"allies":allies})
	advance.call_deferred()
	return {"ok":true}

# A disclosed story NPC has an identity but no ability scores yet. Stage the
# pinned baseline through the same receipt-backed path as other actor upgrades.
func stage_descriptive_combatants(req: Dictionary,job: Dictionary,state: Dictionary,text: String) -> bool:
	if req["kind"]!="encounter_start" or not job.get("shared_adventure",false):
		return false
	var ids: Array = req["args"]["participant_ids"]
	if not state["actor_id"] in ids:
		return false
	var locals: Dictionary = {}
	for row in context_view(state).get("interaction_extension",{}).get("public_actors",[]):
		if row.get("location_id")==state["location_id"]:
			locals[row["actor_id"]]=row
	var upgrades: Array = []
	var index=int(job["discovery_index"])
	var evidence: String=job["discoveries"][index]["evidence"]
	for actor_id in ids:
		if ids.count(actor_id)!=1:
			return false
		if actor_id==state["actor_id"]:
			continue
		var npc: Dictionary=locals.get(actor_id,{})
		if npc.is_empty():
			return false
		if npc.get("sheet_status")!="descriptive_only":
			continue
		if npc.get("kind")!="npc" or (not job.has("confirmed_encounter_allies") and not text.contains(npc["name"])):
			return false
		var args={"template_ids":["commoner"],"existing_actor_id":actor_id,"kind":"npc","name":npc["name"],"occupation":npc["occupation"],"location_id":state["location_id"],"visibility":"player","sheet_visibility":"private","possessions":[],"coins":null,"attitude":null}
		upgrades.append({"kind":"actor_generate","args":args,"evidence":evidence})
	if upgrades.is_empty():
		return false
	# The encounter has no settlement yet. Its next attempt gets a fresh
	# request bound to the revision after these upgrades.
	for entry in upgrades:
		job["discoveries"].insert(index,entry)
		index+=1
	job.erase("story_request")
	if update_active(job):
		trace_stage("Godot","Godot","Prepared descriptive encounter participants",upgrades)
		advance.call_deferred()
	return true

func process_story() -> void:
	if not reload():
		return
	var job=active().duplicate(true)
	if not committed_job_source(job,data["state"]):
		stop("retry","Deferred narration source does not belong to this committed action.")
		return
	if job.has("combat_operation"):
		continue_combat_reply(job)
		return
	if int(job.get("story_index",0))<job.get("story",[]).size():
		super.process_story()
		return
	if job.has("award_container"):
		collect_award(job)
		return
	var index=int(job.get("discovery_index",0))
	var discoveries=job.get("discoveries",[])
	if index<0 or int(job.get("story_index",0))<0:
		stop("retry","Invalid deferred world cursor.")
		return
	if index>=discoveries.size():
		if (job.has("charted_journey") or job.has("approved_chart_travel")) and start_charted_journey(job):
			return
		if job.has("pending_consequence"):
			process_consequence()
			return
		var notice = str(job.get("deferred_notice",""))
		var message = "Narration saved. A proposed action could not be verified." if job.get("translation_warning",false) else "Narration and deferred processing complete."
		finish("committed",notice if not notice.is_empty() else message)
		return
	var entry=discoveries[index]
	var source=registry.session.source(data["state"],job["narration_event_id"])
	if source.get("kind")!="narration" or not str(source.get("data",{}).get("text","")).contains(entry["evidence"]):
		stop("retry","Discovery source not committed.")
		return
	var req=job.get("story_request",{})
	if req.is_empty():
		if entry["kind"]=="encounter_start":
			var participants: Array = entry["args"]["participant_ids"]
			var available = participants.filter(func(id):
				if not str(id).begins_with("@"):
					return true
				var ref = int(str(id).substr(1))
				return ref>=0 and ref<index and discoveries[ref].get("kind")=="actor_generate"
			)
			if available.size()!=participants.size():
				trace_stage("Godot","Godot","Unavailable encounter proposals",{"participants":participants,"retained":available})
				if available.size()<2 or not actor_id in available:
					skip_rejected_discovery(job,"The fight lineup could not be verified.")
					return
				entry["args"]["participant_ids"]=available
				if update_active(job):
					advance.call_deferred()
				return
		var request_id=registry.session.make_id()
		var args=discovery_arguments(job,data["state"],index,request_id)
		if args.is_empty():
			stop("retry","Discovery arguments cannot be reconstructed.")
			return
		req=tool_for(job["intent"],data["state"],entry["kind"],args)
		req["request_id"]=request_id
		job["story_request"]=req
		if not update_active(job):
			return
	var prior=registry.session.settlement(campaign_id,req["request_id"])
	var executed: Dictionary={}
	if not prior.get("ok",false):
		stop("retry","Discovery settlement unavailable.")
		return
	if not prior.get("found",false):
		if entry["kind"] in TRANSFERS and req["args"]["from_actor_id"]==actor_id and not player_consents_to_transfer(job,req) and not registry.noncombat.prepared.has(campaign_id):
			skip_rejected_discovery(job,"Payment was not authorized for this move.")
			return
		if not discovery_request_valid(req,job,data["state"]):
			stop("retry","Discovery arguments differ from staged proposal.")
			return
		if stage_encounter_review(req,job,data["state"]):
			return
		if not prepare_review(req,"post_story"):
			return
		if stage_descriptive_combatants(req,job,data["state"],str(source["data"]["text"])):
			return
		running=true
		executed=registry.execute(campaign_id,req,review_tool)
		running=false
		trace_stage("Godot","Godot","Deferred operation result",executed)
		prior=registry.session.settlement(campaign_id,req["request_id"])
		if entry["kind"]=="currency_transfer" and executed.get("code") in ["insufficient_resources","invalid_data"] and prior.get("ok",false) and not prior.get("found",false) and not registry.noncombat.prepared.has(campaign_id):
			skip_rejected_discovery(job,executed["error"])
			return
	if not prior.get("found",false) or not registry.session.same_request(prior["request"],req) or prior["status"]!="committed" or not reload():
		stop("retry","Discovery not committed. "+str(executed.get("error","Review or skip the saved proposal.")))
		return
	# Recovery of an already-present row must prove the EXACT request committed,
	# just as the fresh-execution branch does. Never advance a deferred cursor
	# after a rejected/cancelled request or a different request using this ID.
	if not prior.get("ok",false) or not prior.get("found",false) or not registry.session.same_request(prior.get("request"),req) or prior.get("status")!="committed":
		stop("retry","Deferred settlement differs or was not committed; preserve the pending work.")
		return
	if not discovery_request_valid(req,job,data["state"],prior):
		stop("retry","Committed discovery differs from staged proposal.")
		return
	if not job.has("discovery_receipts"):
		job["discovery_receipts"]={}
	job["discovery_receipts"][str(index)]=req.duplicate(true)
	remember_adventure_inbound(job,req)
	if entry["kind"] in ["define_official","define_custom"] and prior["result"].has("definition_id"):
		job["definition_refs"][str(index)]=prior["result"]["definition_id"]
	if job.get("shared_adventure",false) and entry.get("award",false) and DTO.id_valid(prior["result"].get("container_id")):
		job["award_container"]=prior["result"]["container_id"]
	job["discovery_index"]=index+1
	job.erase("story_request")
	if update_active(job):
		refresh()
		advance.call_deferred()

func skip_rejected_discovery(job: Dictionary,message: String) -> void:
	var index = int(job.get("discovery_index",0))
	var kind: String = job["discoveries"][index]["kind"]
	trace_stage("Godot","Godot","Deferred operation skipped",{"index":index,"kind":kind,"reason":message})
	if kind in TRANSFERS:
		job["chat_refusal"]=true
	job["discovery_index"]=index+1
	job.erase("story_request")
	job["deferred_notice"]=message
	if update_active(job):
		advance.call_deferred()

# Collect the exact container created by the current narration's discovery.
# The request ID survives retries between discovery and pickup.
func start_charted_journey(job: Dictionary) -> bool:
	var state: Dictionary=data["state"]
	var approved: Dictionary=job.get("approved_chart_travel",{})
	var args: Dictionary=approved.get("args",{})
	if args.is_empty():
		var focus: Dictionary=job["charted_journey"]
		var routes=WORLD.new().charted_routes(state,str(focus["destination"]))
		trace_stage("Godot","Godot","Charted journey lookup",routes)
		if not routes.get("ok",false) or routes["routes"].size()!=1:
			return false
		var route: Dictionary=routes["routes"][0]
		args={"route_id":route["id"],"destination_id":route["destination_id"],"pace":"normal","fast_travel":false,"text":job["intent"]["args"]["text"]}
	var request=tool_for(job["intent"],state,"travel",args)
	request["request_id"]=registry.session.make_id()
	var next={"intent":job["intent"],"tool":request,"stage":"execute","attempt":{},"dm_selected":true,"adjudicated_difficult_terrain":approved.get("difficult",false),"chart_travel":true,"lookup_facts":[]}
	if update_active(next):
		execute_active()
	return true

func collect_award(job: Dictionary) -> void:
	var state = data["state"]
	var req = job.get("story_request",{})
	if req.is_empty():
		req=tool_for(job["intent"],state,"loot_take_all",{"container_id":job["award_container"],"source_event_id":job["narration_event_id"]})
		req["request_id"]=registry.session.make_id()
		job["story_request"]=req
		if not update_active(job):
			return
	var result=registry.execute(campaign_id,req,review_tool)
	var settled=registry.session.settlement(campaign_id,req["request_id"])
	if not settled.get("found",false) or settled.get("status")!="committed" or not registry.session.same_request(settled.get("request"),req) or not reload():
		stop("retry",result.get("error","Award pickup requires recovery."))
		return
	remember_adventure_inbound(job,req)
	job.erase("award_container")
	job.erase("story_request")
	if update_active(job):
		refresh()
		advance.call_deferred()

func finish(status_code: String,message: String) -> void:
	if not reload() or active().is_empty():
		return
	var job=active().duplicate(true)
	if status_code=="committed" and job.get("tool",{}).get("kind")=="combat_observe" and job.get("narration_event_id")==null:
		var context=scene_context(data["state"])
		if not context.get("ok",false):
			stop("retry","Combat narration context unavailable.")
			return
		job["turn_id"]=job["tool"]["request_id"]
		var normalized=normalize_narration({"text":job["dm_reply"]},data["state"],job["turn_id"],job["combat_attempt"],context["ids"])
		if not normalized.is_empty():
			accept_combined(job,normalized,job["combat_attempt"])
		return
	if status_code=="committed" and job.get("combat_translated",false) and job.get("tool",{}).get("kind")!="combat_observe":
		if job.get("dm_resolution",false):
			recover_active()
			return
		if not complete_narrated_combat_turn(job):
			return
		super.finish(status_code,message)
		return
	if status_code=="committed" and job.has("pending_consequence") and job.get("narration_event_id")!=null:
		process_consequence()
		return
	if status_code=="committed" and standalone(job) and ((not job.get("direct_adventure",false) and not job.get("direct_combat",false)) or (job.get("direct_narrative",false) and job.get("remaining",[]).is_empty())) and job["intent"]["kind"]=="chat" and job.get("narration_event_id")==null:
		recover_active()
		return
	if status_code=="committed" and job.get("narration_event_id")!=null and not complete_narrated_combat_turn(job):
		return
	if status_code=="committed" and not job.get("remaining",[]).is_empty():
		var settled=registry.session.settlement(campaign_id,job["tool"]["request_id"])
		if settled.get("found",false) and settled.get("logical_turn_id")!=null:
			var receipt=registry.resolver.store.receipt_by_id(campaign_id,settled["logical_turn_id"])
			if not receipt.get("found",false):
				stop("retry","Dependent action receipt unavailable.")
				return
			for result in receipt["receipt"]["results"]:
				if result.get("outcome") in ["failure","automatic_failure","failed"]:
					super.finish("cancelled","Prior mechanical outcome remains committed; dependent actions stopped after failure.")
					return
		if not settled.get("ok",false) or not settled.get("found",false) or settled["status"]!="committed" or not registry.session.same_request(settled.get("request"),job["tool"]):
			stop("retry","Dependent action cannot start without prior settlement.")
			return
		var done=job.get("completed_steps",[])
		done.append({"request_id":job["tool"]["request_id"],"kind":job["tool"]["kind"],"args":job["tool"]["args"],"event_id":settled["event_id"],"revision":settled["revision"]})
		if done.size()>=5:
			stop("clarification","Ordered action limit reached; remaining actions not executed.")
			return
		var remaining=job["remaining"].duplicate(true)
		var step=remaining.pop_front()
		if not registry.interpreter_action_valid(step):
			super.finish("cancelled","Prior steps committed; invalid stored dependent intent.")
			return
		var args=step["args"].duplicate(true)
		if args.has("text") and job["intent"]["kind"]=="chat":
			args["text"]=job["intent"]["args"]["text"]
		var req=tool_for(job["intent"],data["state"],step["kind"],args)
		req["request_id"]=registry.session.make_id()
		for previous in done:
			if previous["kind"]==req["kind"] and registry.session.typed_equal(previous["args"],req["args"]):
				super.finish("cancelled","Prior steps committed; repeated dependent action requires new intent.")
				return
		var next={"intent":job["intent"],"stage":"execute","tool":req,"attempt":{},"remaining":remaining,"completed_steps":done,"selected_context":job.get("selected_context",[])}
		if job.get("outbound_direct",false):
			for key in ["direct_adventure","direct_combat","direct_narrative","outbound_direct","lookup_facts","required_spells","chronicle","lookup_revision"]:
				next[key]=job[key]
			next["player_transfer"]=job.get("player_transfer",{})
		if job["intent"]["kind"]=="chat":
			next["input_evidence"]={"request":req.duplicate(true),"original":job["intent"]["args"]["text"],"revision":data["state"]["revision"]}
		if update_active(next):
			refresh()
			advance.call_deferred()
		return
	if status_code!="committed" and not job.get("completed_steps",[]).is_empty():
		message="Earlier ordered steps remain committed. Remaining action stopped. "+message
	super.finish(status_code,message)
	var rid=job["intent"]["request_id"]
	if timing.has(rid) and data.get("work",{}).get("last",{}).get("request_id")==rid:
		var completed=Time.get_ticks_msec()
		sample("input_to_terminal",completed-int(timing[rid]["accepted"]))
		if timing[rid].has("preview"):
			sample("preview_to_terminal",completed-int(timing[rid]["preview"]))
		timing.erase(rid)

# The same journal entry stays active until the last NPC result has been
# narrated back to the player. Recovery can replay the stored advance.
func complete_narrated_combat_turn(job: Dictionary) -> bool:
	if not advance_narrated_combat_turn(job):
		return false
	if not job.get("automatic_combat",false):
		return true
	var state: Dictionary=data["state"]
	var current=registry.session._encounter_read(state)
	if not current.get("ok",false):
		stop("retry","Combat turn readback unavailable.")
		return false
	var encounter: Dictionary=current["encounter"]
	if encounter.get("status")!="active" or encounter.get("death_states",{}).get(state["actor_id"],{}).get("state","alive")!="alive":
		return true
	var tool: Dictionary=job.get("tool",{})
	var result: Dictionary={}
	if tool.get("kind") in ["encounter_attack","spell_cast","item_use","encounter_action","apply_mechanics","resource_use","roll_save","roll_check"]:
		var receipt=outcome(job)
		if not receipt.is_empty():
			result=context_builder.concise_outcome(tool["kind"],{"settlement":receipt})
			if not result.has("actor_id") and not result.has("attacker_id"):
				result["actor_id"]=job.get("automatic_actor_id")
	if encounter.get("active_actor_id")!=state["actor_id"]:
		job["npc_handoff"]={"encounter_id":encounter["id"],"next_actor_id":encounter["active_actor_id"],"result":result}
		return update_active(job)
	var intent: Dictionary=job["intent"].duplicate(true)
	intent["request_id"]=registry.session.make_id()
	intent["expected_revision"]=state["revision"]
	trace_stage("Godot","Godot","NPC result ready for player handoff",result)
	var next={"intent":intent,"stage":"narrate","tool":{},"attempt":{},"turn_id":intent["request_id"],"lookup_revision":state["revision"],"lookup_facts":[],"combat_return":true,"handoff_result":result}
	if update_active(next):
		advance.call_deferred()
	return false

# Finish an automatic NPC turn after its final committed narration, even
# when the last action was a bonus action. Persist the request before advancing.
func advance_narrated_combat_turn(job: Dictionary) -> bool:
	var automatic: bool=job.get("automatic_combat",false)
	if not automatic and not job.get("pass_after_narration",false):
		return true
	var state: Dictionary = data["state"]
	var request: Dictionary = job.get("npc_advance",{})
	if request.is_empty():
		var current = registry.session._encounter_read(state)
		if not current.get("ok",false):
			stop("retry","Combat turn completion unavailable.")
			return false
		var encounter: Dictionary = current["encounter"]
		var active_id=job.get("automatic_actor_id") if automatic else state["actor_id"]
		if encounter.get("status")!="active" or encounter.get("active_actor_id")!=active_id or (active_id==state["actor_id"])==automatic or encounter.get("death_states",{}).get(state["actor_id"],{}).get("state")=="dead":
			return true
		var opponents: Array = encounter["order"].filter(func(actor): return not actor in encounter.get("allied_ids",[]))
		if not opponents.is_empty() and opponents.all(func(actor): return encounter.get("death_states",{}).get(actor,{}).get("state")=="dead"):
			return true
		request=tool_for(job["intent"],state,"encounter_advance",{"encounter_id":encounter["id"],"active_actor_id":active_id})
		request["request_id"]=registry.session.make_id()
		job["npc_advance"]=request
		if not update_active(job):
			block_view("Combat turn completion could not be journaled.")
			return false
	var advanced = registry.session.encounter_advance(campaign_id,request)
	if not advanced.get("ok",false):
		stop("retry",str(advanced.get("error","Combat turn advancement unavailable.")))
		return false
	if not reload():
		block_view("Combat advancement committed. Use Turn → Retry to refresh.")
		return false
	return true

func preview_text(job: Dictionary,state: Dictionary) -> String:
	if job.has("dm_reply") and job.get("narration_event_id")==null and DTO.bounded_text(job.get("dm_reply"),12000):
		return job["dm_reply"]
	var text=super.preview_text(job,state)
	if standalone(job) and job.get("critical_verified",false) and job.get("narration_event_id")==null:
		text=str(job.get("candidate",{}).get("text",""))
	if not text.is_empty() and not job.get("verified_only",false):
		var hash_value=text.sha256_text()
		if job.get("local_candidate_hash")!=hash_value and (job.get("first_review",{}).get("candidate_hash")!=hash_value or job.get("second_review",{}).get("candidate_hash")!=hash_value):
			return ""
	if not text.is_empty():
		var rid=job.get("intent",{}).get("request_id","")
		if timing.has(rid) and not timing[rid].has("preview"):
			var now=Time.get_ticks_msec()
			timing[rid]["preview"]=now
			sample("input_to_reviewed_preview",now-int(timing[rid]["accepted"]))
			if timing[rid].has("first_stage"):
				sample("critical_path",now-int(timing[rid]["first_stage"]))
	return text

func submit(intent: Dictionary) -> Dictionary:
	var clock=Time.get_ticks_msec()
	var was_busy=not active().is_empty()
	var result=super.submit(intent)
	sample("submit_ack",Time.get_ticks_msec()-clock)
	if result.get("ok",false):
		timing[intent["request_id"]]={"accepted":clock,"queued":was_busy}
	return result

func sample(stage: String,elapsed: int,lookup_count: int=-1) -> void:
	PERF.record_ms(stage, elapsed)
	var metric = {"stage":stage,"elapsed_ms":maxi(0,elapsed)}
	if lookup_count>=0:
		metric["lookup_count"]=lookup_count
	timing_samples.append(metric)
	timing_samples=timing_samples.slice(maxi(0,timing_samples.size()-128))

# Explicit recovery path: retain the committed mechanical result when the
# semantic service cannot safely reconcile prose. Never erase a visible preview
# without user choosing this alternative; remaining dependent steps are stopped.
func settle_verified_only() -> Dictionary:
	if closed or running or notifying or not reload():
		return failure("Controller unavailable.")
	var job=active().duplicate(true)
	if job.is_empty() or not job.get("stage") in ["retry","critical_blocked","clarification"] or job.get("narration_event_id")!=null:
		return failure("No unresolved committed outcome eligible for this recovery.")
	var verified=outcome(job)
	if verified.is_empty():
		return failure("Committed outcome unavailable.")
	retire_attempt()
	var state=data["state"]
	var turn_id=job["tool"]["request_id"] if standalone(job) else verified["turn_id"]
	var text=str(verified.get("summary","")) if standalone(job) else RECON.new().receipt_line(verified)
	if text.is_empty():
		return failure("Verified summary unavailable.")
	var candidate=PACK.identity(state,turn_id,registry.session.make_id())
	candidate["text"]=text
	var geography=PACK.identity(state,turn_id,registry.session.make_id())
	geography["source_event_id"]=null
	geography["facts"]=[]
	job["turn_id"]=turn_id
	job["candidate"]=candidate
	job["geography"]=geography
	job["critical_verified"]=true
	job["verified_only"]=true
	job.erase("narrative_recap")
	job.erase("local_recap_hash")
	job["story"]=[]
	job["discoveries"]=[]
	job["story_index"]=0
	job["discovery_index"]=0
	job["remaining"]=[]
	job.erase("pending_consequence")
	job.erase("consequence_request")
	job["stage"]="reconcile"
	job["attempt"]={}
	if not update_active(job):
		return failure("Verified-only recovery not confirmed.")
	advance.call_deferred()
	return {"ok":true}

# Store the unshown original, reviewed proposal, consent and both reports.
# Settle a corrected pending-offer narration under the original receipt
# before attempting a fresh C3 transfer. Never mutate while B2 is pending.
func prepare_consequence(job: Dictionary,claim: Dictionary) -> Dictionary:
	if job.has("pending_consequence") or job.get("is_consequence",false) or int(job.get("correction_count",0))>=1:
		return correction(job,"New transfer must await a separate player intention; no completed claim is verified.")
	var proposal=claim["proposal"]
	var original=str(job["intent"]["args"].get("text",""))
	if not DTO.bounded_text(proposal.get("consent"),2000) or not original.contains(proposal["consent"]):
		return correction(job,"No explicit original player consent for the proposed transfer.")
	job["pending_consequence"]={"proposal":proposal.duplicate(true),"evidence":claim["evidence"],"candidate":job["candidate"].duplicate(true),"candidate_hash":job["candidate"]["text"].sha256_text(),"first_review":job["first_review"].duplicate(true),"second_review":job["second_review"].duplicate(true),"original_request":job["tool"].duplicate(true),"revision":data["state"]["revision"]}
	return correction(job,"Keep the creative scene and dialogue, but show the specific proposed transfer as offered or pending, not completed. Do not claim inventory or gold changed yet.")

func process_consequence() -> void:
	if not reload():
		return
	var job=active().duplicate(true)
	var pending=job.get("pending_consequence",{})
	var state=data["state"]
	if pending.is_empty() or not DTO.whole(job.get("narration_event_id"),1):
		stop("retry","Continuation source unavailable.")
		return
	var root=registry.session.settlement(campaign_id,job["tool"]["request_id"])
	if not root.get("found",false) or root["status"]!="committed" or not registry.session.same_request(root["request"],pending["original_request"]) or state["pending_turn_id"]!=null or not idle_database():
		stop("retry","Original action and narration must settle before continuation.")
		return
	var source=registry.session.source(state,job["narration_event_id"])
	if source.get("kind")!="narration" or not registry.session.public_source(source) or not policy.source_text(source)==job["candidate"]["text"]:
		stop("retry","Committed continuation source differs from reviewed pending narrative.")
		return
	var req=job.get("consequence_request",{})
	if req.is_empty():
		var proposal=pending["proposal"]
		var args=independent.resolve_transfer(proposal,state)
		if args.is_empty():
			stop("clarification","Proposed transfer has no unique eligible owned possession. No acquisition occurred.")
			return
		req=tool_for(job["intent"],state,proposal["kind"],args)
		req["request_id"]=registry.session.make_id()
		job["consequence_request"]=req
		if not update_active(job):
			return
	var prior=registry.session.settlement(campaign_id,req["request_id"])
	if not prior.get("ok",false):
		stop("retry","Continuation settlement unavailable.")
		return
	if not prior.get("found",false):
		if req["expected_revision"]!=data["state"]["revision"]:
			stop("clarification","Continuation state changed; no transfer automatically rebased.")
			return
		if not prepare_review(req,"post_story"):
			return
		running=true
		registry.execute(campaign_id,req,review_tool)
		running=false
		prior=registry.session.settlement(campaign_id,req["request_id"])
	if not prior.get("found",false) or not registry.session.same_request(prior["request"],req) or prior["status"]!="committed" or not reload():
		stop("retry","Transfer not committed; recover or cancel without asserting acquisition.")
		return
	# Save the exact C3 settlement identity before narrating it. If interrupted
	# before this journal write, lookup above restores it without another move.
	var previous={"request_id":root["request"]["request_id"],"kind":root["request"]["kind"],"args":root["request"]["args"],"event_id":root["event_id"],"revision":root["revision"]}
	var done=job.get("completed_steps",[])
	done.append(previous)
	var next={"intent":job["intent"],"tool":req,"stage":"narrate","attempt":{},"turn_id":req["request_id"],"is_consequence":true,"remaining":job.get("remaining",[]),"completed_steps":done,"prior_outcome":{"original_request_id":previous["request_id"],"original_event_id":previous["event_id"],"pending_narration_event_id":job["narration_event_id"],"pending_text":job["candidate"]["text"],"proposal":pending["proposal"]},"selected_context":job.get("selected_context",[])}
	if update_active(next):
		refresh()
		advance.call_deferred()

# Do not silently skip a required transfer as if it were descriptive memory.
func skip_deferred() -> Dictionary:
	if not reload():
		return failure("Work recovery unavailable.")
	if active().has("pending_consequence"):
		return failure("A transfer is pending. Recover or explicitly cancel the transfer first.")
	return super.skip_deferred()

func cancel() -> Dictionary:
	if closed or running or notifying or not reload():
		return failure("Controller unavailable.")
	var job=active().duplicate(true)
	if job.get("stage")=="player_roll":
		return failure("Complete the required player roll before leaving this turn.")
	if not job.has("pending_consequence"):
		return super.cancel()
	if job.get("narration_event_id")==null:
		return failure("Original receipt still needs narration settlement; use verified-only recovery to omit the pending transfer.")
	var req=job.get("consequence_request",{})
	if not req.is_empty():
		var prior=registry.session.settlement(campaign_id,req["request_id"])
		if not prior.get("ok",false):
			return failure("Transfer settlement unavailable.")
		if prior.get("found",false) or registry.noncombat.prepared.has(campaign_id):
			return failure("Transfer may already be committed or prepared; recover it before cancellation.")
	if not job.get("story_request",{}).is_empty() and registry.noncombat.prepared.has(campaign_id):
		return failure("Deferred write must be recovered before cancellation.")
	retire_attempt()
	job.erase("pending_consequence")
	job.erase("consequence_request")
	job.erase("review_request")
	job.erase("review_resume")
	job.erase("context_review")
	job["remaining"]=[]
	job["stage"]="post_story"
	job["attempt"]={}
	if not update_active(job):
		return failure("Cancellation not confirmed.")
	status="Pending transfer canceled; previous committed narrative retained."
	refresh()
	advance.call_deferred()
	return {"ok":true}

func reject_local(req: Dictionary, message: String, code: String="") -> void:
	if not reload():
		return
	var job=active().duplicate(true)
	var steps: Array=job.get("dm_steps",[]).duplicate(true)
	var state: Dictionary=data["state"]
	var unresolved_translation = code in ["invalid","unsupported","decision_required","review_required","eligibility_unknown"]
	var resume_dm = job.get("outbound_direct",false) and job.get("completed_steps",[]).is_empty() and unresolved_translation and req["kind"]!="currency_transfer"
	var preserve_reply = job.has("unresolved_prose") and (job.get("dm_basic_check",false) or job.get("dm_selected",false))
	if (resume_dm or preserve_reply) and registry.session.same_request(job.get("tool"),req) and state["revision"]==req["expected_revision"] and state["pending_turn_id"]==null and idle_database():
		var attempted=registry.session.settlement(campaign_id,req["request_id"])
		if attempted.get("ok",false) and not attempted.get("found",false) and not registry.noncombat.prepared.has(campaign_id) and not registry.resolver.unresolved.has(campaign_id):
			trace_stage("Godot","Godot","Unresolved translated command",{"request":req,"code":code,"error":message})
			job["remaining"]=[]
			for key in ["outbound_direct","direct_adventure","direct_combat","direct_narrative","dm_selected","dm_basic_check","adjudicated_difficult_terrain"]:
				job.erase(key)
			if preserve_reply:
				job["tool"]=tool_for(job["intent"],state,"observe",{"text":job["intent"]["args"]["text"]})
			else:
				job["tool"]={}
				job["stage"]="narrate"
				job["direct_failure"]=message
				job["lookup_revision"]=state["revision"]
			if update_active(job):
				advance.call_deferred()
			return
	if job.get("combat_translated",false):
		if job.get("automatic_combat",false):
			trace_stage("Godot","Godot","NPC turn passed",{"rejected_action":req["kind"],"error":message})
			if complete_narrated_combat_turn(job):
				super.finish("committed","NPC action unavailable. Turn passed.")
		else:
			super.reject_local(req,message)
		return
	var count: int=int(job.get("mechanical_repairs",0))
	if count<2 and (not steps.is_empty() or job.get("automatic_combat",false)) and registry.session.same_request(job.get("tool"),req) and state["revision"]==req["expected_revision"] and state["pending_turn_id"]==null:
		var attempted=registry.session.settlement(campaign_id,req["request_id"])
		if attempted.get("ok",false) and not attempted.get("found",false) and not registry.noncombat.prepared.has(campaign_id) and not registry.resolver.unresolved.has(campaign_id):
			job["tool"]={} if steps.is_empty() else steps.pop_back()
			job["dm_steps"]=steps
			job["dm_resolution"]=not job["tool"].is_empty()
			job["mechanical_repairs"]=count+1
			job["correction"]=message
			job["stage"]="narrate"
			job["attempt"]={}
			if update_active(job):
				advance.call_deferred()
			return
	if job.get("automatic_combat",false):
		stop("clarification",message)
		return
	super.reject_local(req,message)

func prepare_review(req: Dictionary,resume_stage: String) -> bool:
	if not reload():
		return false
	var checked=policy.local_decision(req,active(),data["state"])
	trace_stage("Godot","Godot","Local command validation",{"request":req,"verdict":checked})
	if checked.get("ok",false):
		return true
	var message=str(checked.get("error","Local contextual authorization unavailable."))
	if checked.get("code")=="unconfirmed":
		stop("retry",message)
	elif resume_stage=="execute":
		reject_local(req,message)
	else:
		stop("clarification",message)
	return false

func dispatch_combat_turn(state: Dictionary,encounter: Dictionary,opening: bool) -> void:
	var rid=registry.session.make_id()
	var intent={"schema_version":"1","campaign_id":campaign_id,"actor_id":actor_id,"expected_revision":state["revision"],"request_id":rid,"kind":"chat","args":{"text":""}}
	var work=data["work"].duplicate(true)
	work["active"]={"intent":intent,"stage":"narrate","tool":{},"attempt":{},"turn_id":rid,"lookup_revision":state["revision"],"lookup_facts":[],"combat_entry":opening,"automatic_combat":not opening,"automatic_actor_id":encounter["active_actor_id"]}
	var previous: Dictionary=work["last"].get("npc_handoff",{})
	if not opening and previous.get("encounter_id")==encounter["id"] and previous.get("next_actor_id")==encounter["active_actor_id"]:
		work["active"]["handoff_result"]=previous["result"]
	if persist(work):
		ask_unresolved_dm(work["active"])

func advance() -> void:
	if closed or running or notifying:
		return
	if not reload():
		block_view("Saved turn readback unavailable. Use Turn → Retry.")
		return
	if not inflight.is_empty() and registry.session.typed_equal(inflight,active().get("attempt")):
		return
	var job=active().duplicate(true)
	if job.get("stage")=="player_roll":
		return
	if job.get("stage")=="new" and job.get("intent",{}).get("kind")=="travel" and job["intent"]["schema_version"]=="2":
		if job["intent"]["expected_revision"]!=data["state"]["revision"]:
			stop("clarification","Travel selection changed. Choose the route again.")
			return
		job["lookup_revision"]=data["state"]["revision"]
		job["lookup_facts"]=[]
		job["turn_id"]=job["intent"]["request_id"]
		job["stage"]="narrate"
		if update_active(job):
			ask_unresolved_dm(job)
		return
	if job.get("stage")=="attribute":
		stop("retry","Inscription proposal interrupted. Retry to check settlement or cancel.")
		return
	if job.get("stage")=="adjudicate":
		# Legacy pending assessment cannot authorize a write or restart an obsolete provider stage.
		stop("clarification","Legacy contextual assessment interrupted. Recover or clarify the pending action.")
		return
	var state = data["state"]
	if job.get("stage")=="map":
		ask_map(job)
		return
	if job.get("stage")=="inbound":
		ask_inbound(job)
		return
	if job.is_empty():
		var view_key = [state["revision"],state["actor_id"],state["metadata"],state["pending_turn_id"]]
		var combat_view = committed_view.get("combat_presentation",{})
		if view_key==committed_view_key and not combat_view.get("active",false) and not combat_view.has("outcome_id"):
			advance_loaded()
			return
	if job.is_empty() and idle_database():
		var current = registry.session._encounter_read(state)
		if current.get("ok",false):
			var e: Dictionary = current["encounter"]
			if e.is_empty():
				var pending = registry.session.pending_outcome(state)
				var completion = pending.get("encounter",{}).get("completion",{})
				if not completion.is_empty() and not completion.get("victory",false) and not completion.get("escaped",false):
					acknowledge_current_outcome()
					return
			if e.get("status")=="initiative_pending":
				var order: Array = registry.session.automatic_initiative_order(e["groups"])
				var req = {"schema_version":"2","campaign_id":campaign_id,"actor_id":actor_id,"expected_revision":state["revision"],"request_id":registry.session.make_id(),"kind":"encounter_order","args":{"encounter_id":e["id"],"order":order}}
				var settled = combat_lifecycle(req)
				if settled.get("ok",false):
					advance.call_deferred()
				else:
					status="Initiative could not be resolved."
				return
			if e.get("status")=="active" and e.get("death_states",{}).get(actor_id,{}).get("state","alive")=="alive":
				if briefed_encounter!=e["id"]:
					var history=registry.session.read(state,INTERACTION.role_memory_commands(actor_id,e["id"]))
					if not history.get("ok",false):
						block_view("Combat conversation unavailable.")
						return
					if history["sets"][0].is_empty():
						dispatch_combat_turn(state,e,true)
						return
					briefed_encounter=e["id"]
				var enemies: Array = e["order"].filter(func(a): return not a in e.get("allied_ids",[actor_id]))
				if not enemies.is_empty() and enemies.all(func(a): return e.get("death_states",{}).get(a,{}).get("state")=="dead"):
					var req = {"schema_version":"2","campaign_id":campaign_id,"actor_id":actor_id,"expected_revision":state["revision"],"request_id":registry.session.make_id(),"kind":"encounter_complete","args":{"encounter_id":e["id"],"active_actor_id":e["active_actor_id"],"reason":"defeat"}}
					combat_lifecycle(req)
					return
				var active_id: String = e["active_actor_id"]
				if not e["resources"][active_id]["action"] or e.get("death_states",{}).get(active_id,{}).get("state","alive")!="alive":
					var req = {"schema_version":"2","campaign_id":campaign_id,"actor_id":actor_id,"expected_revision":state["revision"],"request_id":registry.session.make_id(),"kind":"encounter_advance","args":{"encounter_id":e["id"],"active_actor_id":active_id}}
					var settled = combat_lifecycle(req)
					if settled.get("ok",false):
						advance.call_deferred()
					else:
						status="Combat advancement could not be confirmed."
					return
				if active_id!=actor_id:
					dispatch_combat_turn(state,e,false)
					return
	advance_loaded()

func retry() -> Dictionary:
	if closed or running or notifying or not reload():
		return failure("No recoverable request.")
	if active().is_empty():
		if not data["work"]["queued"].is_empty():
			return resume_queue()
		return failure("No recoverable request.")
	var job=active().duplicate(true)
	if job.get("stage") in ["encounter_review","player_roll"]:
		refresh_confirmed(true)
		return {"ok":true}
	trace_stage("Player / GUI","Godot","Retry requested",{"stage":job["stage"],"attempt":job["attempt"]})
	retire_attempt()
	job["attempt"]={}
	if job.get("stage")=="critical_blocked":
		for key in ["geography","story","candidate","critical_verified","critical_claims","first_review","second_review","verified_only"]:
			job.erase(key)
		job["correction_count"]=0
	# Recover a durable request first, not a new interpretation. Context
	# assessment can be refreshed only before an uncommitted write.
	if job.get("stage")=="adjudicate" or job.has("review_request"):
		job.erase("review_request")
		job.erase("review_resume")
		job["stage"]="post_story" if job.get("narration_event_id")!=null else ("execute" if not job.get("tool",{}).is_empty() else "new")
	elif job.get("narration_event_id")!=null:
		job["stage"]="post_story"
	elif not job.get("geography",{}).is_empty() and job.get("critical_verified",false):
		job["stage"]="reconcile"
	elif job.has("map_translation"):
		job["stage"]="map"
	elif job.has("dm_reply") and not job.has("unresolved_prose") and job.get("tool",{}).get("kind")!="combat_observe":
		job["stage"]="inbound"
	elif not job.get("tool",{}).is_empty():
		job["stage"]="execute"
	elif job.has("lookup_revision"):
		if job["lookup_revision"]==data["state"]["revision"]:
			job["stage"]="narrate"
		elif data["state"]["pending_turn_id"]==null and idle_database():
			job.erase("lookup_revision")
			job.erase("lookup_facts")
			job.erase("chronicle")
			job.erase("turn_id")
			job["stage"]="new"
		else:
			return failure("A saved turn must be recovered before refreshing this input.")
	else:
		job["stage"]="new"
	if not update_active(job):
		return failure("Retry persistence unconfirmed.")
	advance.call_deferred()
	return {"ok":true}

func canonical_outcome_hash(verified: Dictionary) -> String:
	# Normalize through the same JSON representation used by durable work.
	var normalized=JSON.parse_string(JSON.stringify(verified,"",true,true))
	if not normalized is Dictionary or not registry.session.typed_equal(verified,normalized):
		return ""
	return JSON.stringify(normalized,"",true,true).sha256_text()

func reviewed_candidate(job: Dictionary,verified: Dictionary,scene: Dictionary) -> bool:
	if not job.get("critical_verified",false):
		return false
	var text=str(job.get("candidate",{}).get("text",""))
	if not DTO.bounded_text(text,12000):
		return false
	if job.has("narrative_recap") and (not DTO.bounded_text(job["narrative_recap"],3000) or job.get("local_recap_hash")!=job["narrative_recap"].sha256_text()):
		return false
	if job.get("verified_only",false):
		var expected=str(verified.get("summary","")) if standalone(job) else RECON.new().receipt_line(verified)
		return text==expected
	if job.has("local_candidate_hash"):
		var version=job.get("local_outcome_hash_version",1)
		if not registry.session.typed_equal(version,1) and not registry.session.typed_equal(version,2):
			return false
		var expected=canonical_outcome_hash(verified) if registry.session.typed_equal(version,2) else JSON.stringify(verified).sha256_text()
		return not expected.is_empty() and job["local_candidate_hash"]==text.sha256_text() and job.get("local_outcome_hash")==expected
	var ext=BASE.new().gameplay_view(campaign_id).get("interaction_extension",{})
	if ext.get("revision")!=data["state"]["revision"]:
		return false
	var public_outcome=verified if standalone(job) else PACK.public_receipt(verified)
	var merged=independent.reconcile(job.get("first_review",{}),job.get("second_review",{}),text,str(job["intent"]["args"].get("text","")),public_outcome,independent.public_ids(scene,ext))
	return merged.get("ok",false) and merged.get("effects",[]).is_empty()
