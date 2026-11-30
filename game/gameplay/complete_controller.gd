extends Node
const PERF_LOG = preload("res://systems/performance_log.gd")
## Explicit development-only binding. No live Gemini, no production manager wiring.
signal view_changed(snapshot: Dictionary)
signal death_choice_requested(choice: String)
const DEATH_SCREEN=preload("res://campaigns/death_screen.gd")
var death_overlay: Control
var escape_return_request_id=""
var outcome_dialog: AcceptDialog
var shown_outcomes: Dictionary={}
var observed_encounter_id: String=""
var death_workspace: WeakRef
signal semantic_requested(stage: String, packet: Dictionary)
signal semantic_cancelled(identity: Dictionary)
static var bindings: Dictionary={}
const CONTEXT=preload("res://gameplay/turn_context.gd")
const REG=preload("res://gameplay/tool_registry.gd")
const JOURNAL=preload("res://gameplay/work_journal.gd")
const BASE=preload("res://campaigns/campaign_store.gd")
const MIGRATE=preload("res://persistence/gameplay_migration.gd")
const UI=preload("res://gameplay/ui_intents.gd")
const DTO=preload("res://world/world_dto.gd")
const PACK=preload("res://turns/agent_packets.gd")
const WORLD=preload("res://world/world_store.gd")
const RECON=preload("res://world/geography_reconciler.gd")
const TRACE=preload("res://systems/turn_trace.gd")
const SQL=preload("res://systems/sqlite.gd")
const RAW=preload("res://turns/raw_mechanics.gd")
const DIRECT=["equip","swap","unequip","attune","unattune","item_use","item_drop","spell_cast"]
const CHOICES=["rest","resource_use","spell_prepare","spell_unprepare","travel","loot_pickup","loot_take_all","reconcile_legacy_slots"]
const SEMANTIC=["chat","skill_check","ability_check","saving_throw","quest_interact","party_add"]
var registry=REG.new()
var context_builder=CONTEXT.new()
var journal=JOURNAL.new()
var turn_trace: RefCounted
var trace_encounter=""
var campaign_id=""
var actor_id=""
var local_review: Callable
var critical_review: Callable
var data: Dictionary={}
var view: Dictionary={}
var committed_view: Dictionary={}
var committed_view_key: Array=[]
var status=""
var running=false
var closed=false
var inflight: Dictionary={}
var notifying=false

func failure(message: String) -> Dictionary:
	return {"ok":false,"error":message}

func bind_campaign(id: String, reviewer: Callable, prose_reviewer: Callable) -> Dictionary:
	if not is_inside_tree() or not campaign_id.is_empty() or not DTO.id_valid(id) or not reviewer.is_valid() or not prose_reviewer.is_valid():
		return failure("Explicit local development binding and reviewers required.")
	var existing=bindings.get(id)
	if existing is WeakRef and is_instance_valid(existing.get_ref()):
		return failure("Campaign already bound to another local controller.")
	var migrated=MIGRATE.new().ensure(id)
	if not migrated.get("ok",false):
		return migrated
	var found=journal.read(id)
	if not found.get("ok",false):
		return found
	campaign_id=id
	actor_id=found["state"]["actor_id"]
	local_review=reviewer
	critical_review=prose_reviewer
	data=found
	bindings[id]=weakref(self)
	turn_trace=TRACE.new(registry.session.path(id))
	sync_trace_context(active())
	# An old adopted turn without a C4 journal needs explicit recovery rather
	# than a new action. Never silently adopt another controller's work.
	var pending=registry.session.read(found["state"],[SQL.stmt("SELECT request_id FROM gameplay_requests WHERE status='accepted_pending'")])
	if not pending.get("ok",false):
		close_session()
		return failure("Pending request lookup failed.")
	if data["work"]["active"].is_empty() and (found["state"]["pending_turn_id"]!=null or not pending["sets"][0].is_empty()):
		status="Existing pending turn requires original controller recovery."
	else:
		status="Development controller ready."
	refresh_confirmed()
	advance.call_deferred()
	return {"ok":true}

func trace_identity(intent: Dictionary={}, encounter: String="") -> Dictionary:
	var job=active()
	if intent.is_empty():
		intent=job.get("intent",{})
	if encounter.is_empty():
		encounter=str(intent.get("args",{}).get("encounter_id",""))
	if encounter.is_empty() and job.get("intent",{}).get("request_id")==intent.get("request_id"):
		encounter=str(job.get("tool",{}).get("args",{}).get("encounter_id",""))
		if encounter.is_empty():
			var conversation=job.get("dm_reply_conversation","adventure")
			if conversation!="adventure":
				encounter=conversation
	if encounter.is_empty():
		encounter=trace_encounter
	return {"request_id":intent.get("request_id",""),"turn":data.get("state",{}).get("turn","unavailable"),"encounter":encounter if not encounter.is_empty() else "unavailable"}

func sync_trace_context(job: Dictionary) -> void:
	if turn_trace!=null and not job.is_empty():
		var context=trace_identity(job["intent"],str(job.get("tool",{}).get("args",{}).get("encounter_id","")))
		context["attempt"]=job.get("attempt",{}).get("attempt_id","")
		turn_trace.set_context(context)

func trace_stage(sender: String,recipient: String,stage: String,value: Variant) -> void:
	if turn_trace!=null:
		turn_trace.record(sender,recipient,stage,value)

func reload() -> bool:
	var latest=journal.read(campaign_id)
	if not latest.get("ok",false):
		status="Campaign work readback unavailable. Retry recovery."
		return false
	data=latest
	return true

func persist(work: Dictionary) -> bool:
	var incoming=work.get("active",{})
	var activates_turn=active().is_empty() and not incoming.is_empty()
	if activates_turn:
		sync_trace_context(incoming)
		trace_stage("Godot","Godot","Scheduled or accepted turn",incoming["intent"])
	var saved=journal.write(campaign_id,data,work)
	if not saved.get("ok",false):
		trace_stage("Godot","Godot","Journal write failed",saved)
		if activates_turn and turn_trace!=null:
			turn_trace.set_context({})
		status="Work not confirmed. Recover before retrying."
		return false
	data=saved
	sync_trace_context(active())
	return true

func active() -> Dictionary:
	return data.get("work",{}).get("active",{})

func update_active(job: Dictionary) -> bool:
	var work=data["work"].duplicate(true)
	work["active"]=job.duplicate(true)
	return persist(work)

func enquiry(kind: String,args: Dictionary,limit: int=64) -> Dictionary:
	var state=registry.session.token(campaign_id)
	if not state.get("ok",false):
		return state
	return registry.enquire(campaign_id,{"schema_version":"2","campaign_id":campaign_id,"expected_revision":state["revision"],"query_id":registry.session.make_id(),"kind":kind,"args":args,"limit":limit})

# Only the committed read model is passed to the workspace. Pending preview is
# a separate presentation field, never inserted into canonical event history.
func refresh() -> void:
	if closed:
		return
	if not reload():
		block_view("Campaign work readback unavailable.")
		return
	refresh_confirmed()

func refresh_confirmed(reuse_projection: bool=false) -> void:
	if closed:
		return
	var state=data["state"]
	var projection_key=[state["revision"],state["actor_id"],state["metadata"],state["pending_turn_id"]]
	var reuse=reuse_projection and projection_key==committed_view_key and not committed_view.is_empty()
	var projection_started = Time.get_ticks_usec()
	var fresh=committed_view.duplicate(true) if reuse else BASE.new().gameplay_view(campaign_id)
	PERF_LOG.record("campaign_projection_hit" if reuse else "campaign_projection_read", projection_started)
	var ext=fresh.get("interaction_extension",{})
	if ext.get("revision")!=state["revision"] or ext.get("actor_id")!=actor_id or fresh.get("campaign")!=state["campaign"]:
		committed_view={}
		committed_view_key=[]
		block_view("Committed view unavailable; actions disabled.")
		return
	if not reuse:
		var encounter_result = registry.session._encounter_read(state)
		if not encounter_result.get("ok",false):
			committed_view={}
			committed_view_key=[]
			block_view("Committed encounter unavailable; actions disabled.")
			return
		var encounter: Dictionary = encounter_result["encounter"]
		# Public presentation only; do not export private participant records.
		trace_encounter=str(encounter.get("id",""))
		fresh["combat_presentation"]={"active":not encounter.is_empty(),"status":encounter.get("status","none"),"round":encounter.get("round",0)}
		fresh["combat_presentation"]["player_dead"]=registry.session.player_death_state(state,encounter)=="dead"
		if not encounter.is_empty():
			observed_encounter_id=str(encounter.get("id",""))
			var public_actors: Dictionary={}
			public_actors[actor_id]={"name":fresh["actor"].get("name","You")}
			for row in ext.get("public_actors",[]):
				public_actors[row["actor_id"]]=row
			var order: Array=[]
			for entry in encounter.get("entries",[]):
				var id=entry["actor_id"]
				var official: Dictionary=public_actors.get(id,{})
				var disclosed=official.get("sheet")
				order.append({"id":id,"name":official.get("name","Unknown combatant"),"portrait":official.get("portrait",""),"hp":official.get("current_hp"),"hp_max":disclosed.get("combat",{}).get("hp_max") if disclosed is Dictionary else null,"initiative":entry["roll"]["total"],"ally":id in encounter.get("allied_ids",[]),"status":encounter.get("death_states",{}).get(id,{}).get("state","")})
			var ranked: Array=encounter.get("order",[])
			if not ranked.is_empty():
				order.sort_custom(func(a,b): return ranked.find(a["id"])<ranked.find(b["id"]))
			var latest_roll: Dictionary={}
			var recent=registry.session.read(state,[SQL.stmt("SELECT kind,result_payload FROM gameplay_requests WHERE status='committed' AND ((kind='encounter_attack' AND json_extract(result_payload,'$.encounter.id')=?) OR (kind IN ('roll_save','roll_check') AND json_extract(result_payload,'$.encounter_id')=? AND json_extract(result_payload,'$.actor_id')=?)) ORDER BY event_id DESC LIMIT 1",[encounter["id"],encounter["id"],actor_id])])
			if recent.get("ok",false) and not recent["sets"][0].is_empty():
				var row: Dictionary = recent["sets"][0][0]
				var result=JSON.parse_string(row["result_payload"])
				if result is Dictionary:
					if row["kind"]=="encounter_attack":
						var attack=result.get("attack_result",{})
						var roll=attack.get("attack",{})
						if roll.has("total"):
							var target: Dictionary=public_actors.get(result.get("target_id"),{})
							latest_roll={"label":"Attack · "+str(target.get("name","Target")),"total":roll["total"],"target_ac":roll.get("target"),"hit":attack.get("hit",false)}
							if not attack.get("damage",{}).is_empty():
								latest_roll["damage"]=result.get("damage",{}).get("damage",attack["damage"]["total"])
					else:
						var label_text = str(result.get("ability","")).to_upper()+(" save" if row["kind"]=="roll_save" else " check")
						latest_roll={"label":label_text,"success":result.get("success",false)}
						if result.get("total")!=null:
							latest_roll["total"]=result["total"]
			fresh["combat_presentation"].merge({"encounter_id":encounter["id"],"active_actor_id":encounter.get("active_actor_id"),"order":order,"latest_roll":latest_roll})
		else:
			var completed=registry.session.pending_outcome(state)
			if completed.get("ok",false) and not completed["encounter"].is_empty():
				fresh["combat_presentation"]["outcome"]=completed["encounter"]["completion"].duplicate(true)
				fresh["combat_presentation"]["outcome_id"]=completed["encounter"]["id"]
				trace_encounter=completed["encounter"]["id"]
		committed_view=fresh.duplicate(true)
		committed_view_key=projection_key
	var job=active()
	sync_trace_context(job)
	var work=data["work"]
	var busy=not job.is_empty()
	var queue_wait=not busy and not work["queued"].is_empty()
	var phase="idle" if not busy and ext.get("phase")=="idle" else "busy"
	if busy and job.get("stage") in ["retry","clarification","critical_blocked","encounter_review"]:
		phase="retryable" if job["stage"]=="retry" else "awaiting_decision"
	elif not busy and (ext.get("phase")!="idle" or queue_wait):
		phase="blocked"
	var caps: Array=[]
	var battle: Dictionary=fresh.get("combat_presentation",{})
	var fighting: bool=battle.get("active",false)
	var combat_input: bool=battle.get("status")=="active" and battle.get("active_actor_id")==actor_id
	if phase=="idle" and (not fighting or combat_input):
		caps=["chat","skill_check","ability_check","saving_throw"]
		if fresh.get("interaction") is Dictionary:
			caps+=DIRECT+["rest","resource_use","spell_prepare","spell_unprepare","travel","quest_interact"]
	# One durable queued chat, not a rebase of an old mechanical selection.
	if busy and not fighting and work["queued"].is_empty():
		caps.append("chat")
	var last=work["last"]
	var settled_id=last.get("request_id",ext.get("settled_request_id"))
	var settled_status=last.get("status",ext.get("settled_status"))
	if busy:
		settled_id=job["intent"]["request_id"]
		settled_status="accepted_pending"
	if not work["queued"].is_empty():
		settled_id=work["queued"]["intent"]["request_id"]
		settled_status="accepted_pending"
	for key in ["phase","supported_intents","settled_request_id","settled_status","status_text"]:
		var values={"phase":phase,"supported_intents":caps,"settled_request_id":settled_id,"settled_status":settled_status,"status_text":status}
		ext[key]=values[key]
	ext["active_turn_id"]=job.get("turn_id",job.get("intent",{}).get("request_id",ext.get("active_turn_id")))
	ext["queued_text"]=work["queued"].get("intent",{}).get("args",{}).get("text","")
	ext["can_queue"]=busy and not fighting and work["queued"].is_empty()
	ext["processing"]=busy
	ext["provider_retry_available"]=phase=="retryable" and job.get("message","")==GEMINI_UNAVAILABLE
	ext["reviewed_preview"]=preview_text(job,data["state"])
	ext["work_stage"]=job.get("stage","")
	ext["encounter_review"]=job.get("encounter_review",{})
	ext["pending_player_roll"]=job.get("player_roll",{}) if job.get("stage")=="player_roll" else {}
	ext["last_terminal"]=last
	ext["accepted_request_ids"]=[job.get("intent",{}).get("request_id"),work["queued"].get("intent",{}).get("request_id")]
	ext["request_history"]=work["history"]
	ext["queue_wait"]=queue_wait
	ext["draft"]=work["draft"]
	ext["local_binding"]=true
	ext["choice_tools"]=(DIRECT+CHOICES if fresh.get("interaction") is Dictionary else ["reconcile_legacy_slots"]) if phase=="idle" else []
	var packet=fresh.get("interaction")
	if packet is Dictionary:
		for key in ["phase","supported_intents","settled_request_id","settled_status","status_text","active_turn_id"]:
			packet[key]=ext[key]
		packet["can_queue"]=ext["can_queue"]
		# Physical options are offers for local review, not legal effects.
		for item in packet["inventory_instances"]:
			for opt in item["equip_options"]:
				opt["available"]=true
				opt["warning"]="Requires contextual and mechanical validation."
		# Cached projections are deep copies. Keep both presentations of the
		# same owned instances consistent without relying on shared references.
		ext["inventory_instances"]=packet["inventory_instances"]
		for opt in packet["spell_options"]:
			var slot=fresh["actor"].get("spellcasting",{}).get("slots",{}).get(str(opt["slot_level"]),{})
			opt["available"]=opt["spell_id"] in ["cure-wounds","healing-word"] and opt["slot_level"]==1 and DTO.whole(slot.get("maximum"),1) and DTO.whole(slot.get("spent")) and slot["spent"]<slot["maximum"]
			opt["warning"]="Self healing only; components and eligibility checked by engine."
		for opt in packet["preparation_options"]:
			opt["available"]=true
			opt["warning"]="Verified rest and complete prepared list required."
	if fresh.get("combat_presentation",{}).get("player_dead",false):
		ext["phase"]="blocked"
		ext["supported_intents"]=[]
		ext["choice_tools"]=[]
		ext["can_queue"]=false
		if packet is Dictionary:
			packet["phase"]="blocked"
			packet["supported_intents"]=[]
			packet["can_queue"]=false
	var notices: Array=work["history"].filter(func(row): return row.has("table_reply"))
	if not notices.is_empty():
		var events: Array=fresh.get("events",[])
		var merged: Array=[]
		for event in events:
			while not notices.is_empty() and notices[0]["table_reply"]["after"]<event.get("id",0):
				append_dialogue_reply(merged,notices.pop_front())
			merged.append(event)
		for notice in notices:
			append_dialogue_reply(merged,notice)
		fresh["events"]=merged
	fresh["interaction_extension"]=ext
	view=fresh
	notifying=true
	view_changed.emit(fresh.duplicate(true))
	notifying=false
	_sync_death_screen.call_deferred()
	_sync_outcome_screen.call_deferred()
	if not escape_return_request_id.is_empty():
		_open_escape_map_when_ready.call_deferred()

func append_dialogue_reply(events: Array,notice: Dictionary) -> void:
	var turn=notice["table_reply"]["turn"]
	events.append({"kind":"player_action","turn":turn,"text":notice["text"]})
	events.append({"kind":"table_reply","turn":turn,"text":notice["message"]})

func acknowledge(intent: Dictionary,ok: bool,message: String) -> Dictionary:
	return {"ok":ok,"request_id":intent.get("request_id",""),"message":message}

func submit(intent: Dictionary) -> Dictionary:
	if turn_trace==null or intent.get("campaign_id")!=campaign_id:
		return submit_intent(intent)
	turn_trace.refresh_secret()
	var context=trace_identity(intent)
	if active().is_empty():
		turn_trace.set_context(context)
	turn_trace.record("Player / GUI","Godot","Original input",intent,context)
	var result=submit_intent(intent)
	turn_trace.record("Godot","Player / GUI","Input acknowledgement",result,context)
	if active().is_empty():
		turn_trace.set_context({})
	return result

func submit_intent(intent: Dictionary) -> Dictionary:
	if closed or running or notifying or not reload():
		return acknowledge(intent,false,"Controller busy or unavailable.")
	var state=data["state"]
	var death_read=registry.session._encounter_read(state)
	if not death_read.get("ok",false) or registry.session.player_death_state(state,death_read["encounter"])=="dead":
		return acknowledge(intent,false,"Player death or encounter state unavailable.")
	if not (registry.session.request_valid(intent,"1") or registry.session.request_valid(intent,"2")) or intent["campaign_id"]!=campaign_id or intent["actor_id"]!=actor_id or intent["expected_revision"]!=state["revision"]:
		return acknowledge(intent,false,"Stale or invalid intention.")
	var kind=intent["kind"]
	var encounter: Dictionary=death_read["encounter"]
	if not encounter.is_empty():
		if encounter.get("status")!="active" or encounter.get("active_actor_id")!=actor_id:
			return acknowledge(intent,false,"It is not your combat turn.")
		if not active().is_empty() or not encounter.get("resources",{}).get(actor_id,{}).get("action",false):
			return acknowledge(intent,false,"Wait for the current combat action to finish.")
	if intent["schema_version"]=="1":
		if kind=="chat":
			if not DTO.exact_keys(intent["args"],["text"]) or not DTO.bounded_text(intent["args"]["text"],2000):
				return acknowledge(intent,false,"Invalid player text.")
		else:
			var guard=UI.new()
			guard.configure(view)
			if not kind in DIRECT+SEMANTIC+CHOICES or not guard.validate_args(kind,intent["args"]):
				return acknowledge(intent,false,"Selection is not offered.")
	elif not kind in view.get("interaction_extension",{}).get("choice_tools",[]) or not REG.TOOLS.has(kind) or not registry.arguments_valid(intent["args"],REG.TOOLS[kind][0]):
		return acknowledge(intent,false,"Explicit registered choice required.")
	var work=data["work"].duplicate(true)
	if intent["request_id"] in [work["active"].get("intent",{}).get("request_id"),work["queued"].get("intent",{}).get("request_id"),work["last"].get("request_id")] or work["history"].any(func(row): return row.get("request_id")==intent["request_id"]):
		return acknowledge(intent,false,"Request already recorded; recover original request.")
	var prior=registry.session.settlement(campaign_id,intent["request_id"])
	if not prior.get("ok",false) or prior.get("found",false):
		return acknowledge(intent,false,"Request identity unavailable or already settled.")
	var job={"intent":intent.duplicate(true),"stage":"new","tool":{},"attempt":{}}
	if not work["active"].is_empty():
		if kind!="chat" or intent["schema_version"]!="1" or not work["queued"].is_empty():
			return acknowledge(intent,false,"Only one next natural-language action may be queued.")
		work["queued"]=job
	else:
		if state["pending_turn_id"]!=null or not idle_database() or not work["queued"].is_empty() or view.get("interaction_extension",{}).get("phase")!="idle" or view.get("interaction_extension",{}).get("revision")!=state["revision"]:
			return acknowledge(intent,false,"Previous turn must be recovered.")
		work["active"]=job
	if kind=="chat":
		work["draft"]=""
	if not persist(work):
		# Unknown acknowledgement deliberately does not match C1 success/reject shape.
		return {}
	status="Input saved; processing."
	refresh_confirmed.call_deferred(true)
	advance.call_deferred()
	return acknowledge(intent,true,"Saved for processing, not yet resolved.")

func finish(status_code: String,message: String) -> void:
	trace_stage("Godot","Player / GUI","Terminal result",{"status":status_code,"message":message})
	var finishing=active()
	if finishing.get("outbound_direct",false) and not finishing.get("direct_narrative",false):
		trace_stage("Godot","Godot","Skipped stages","Direct operation ended this request without a narrator call or inbound translation.")
	retire_attempt()
	var work=data["work"].duplicate(true)
	var job=work["active"]
	work["last"]={"request_id":job["intent"]["request_id"],"status":status_code,"text":job["intent"]["args"].get("text",""),"message":message}
	if job.get("chat_refusal",false) or (status_code=="rejected" and job.get("outbound_direct",false)) or (status_code=="committed" and job.get("outbound_direct",false) and not job.get("direct_narrative",false) and job.get("tool",{}).get("kind")!="encounter_advance" and DTO.bounded_text(work["last"]["text"],2000)):
		var events: Array=committed_view.get("events",[])
		work["last"]["table_reply"]={"after":0 if events.is_empty() else events.back().get("id",0),"turn":data["state"]["turn"]}
	if job.has("npc_handoff"):
		work["last"]["npc_handoff"]=job["npc_handoff"]
	if status_code=="committed" and job.get("shared_adventure",false) and job.get("narration_event_id")!=null:
		work["last"]["adventure_inbound_requests"]=job.get("adventure_inbound_requests",[])
	work["history"].append(work["last"].duplicate(true))
	work["history"]=work["history"].slice(maxi(0,work["history"].size()-64))
	work["active"]={}
	inflight={}
	if persist(work):
		status=message
		refresh_confirmed(true)
		if turn_trace!=null:
			turn_trace.set_context({})
	else:
		block_view(status)
	advance.call_deferred()

func stop(stage: String,message: String) -> void:
	trace_stage("Godot","Player / GUI","Pipeline "+stage,message)
	var job=active().duplicate(true)
	job["stage"]=stage
	job["message"]=message
	retire_attempt()
	if update_active(job):
		status=message
		refresh_confirmed(true)
	else:
		block_view(status)

func tool_for(intent: Dictionary,state: Dictionary,kind: String,args: Dictionary) -> Dictionary:
	return {"schema_version":"2","campaign_id":campaign_id,"actor_id":actor_id,"expected_revision":state["revision"],"request_id":intent["request_id"],"kind":kind,"args":args.duplicate(true)}

# Deferred semantic adapter requests. Exact request/attempt/revision IDs are
# persisted first. A new attempt invalidates every earlier reply.
func ask(stage: String,job: Dictionary,payload: Dictionary) -> void:
	if JSON.stringify(payload).length()>120000:
		stop("retry","Semantic context exceeds the bounded packet budget.")
		return
	var state=data["state"]
	var identity={"campaign_id":campaign_id,"actor_id":actor_id,"request_id":job["intent"]["request_id"],"attempt_id":registry.session.make_id(),"revision":state["revision"],"stage":stage}
	var dispatch = prepare_dispatch(stage,payload,identity)
	if dispatch.is_empty():
		stop("retry","Semantic request could not fit or bind its outbound packet.")
		return
	job["stage"]=stage
	job["attempt"]=identity
	if not update_active(job):
		block_view(status)
		return
	inflight=identity.duplicate(true)
	status="Waiting for the Dungeon Master…" if stage=="narrate" else "Processing "+stage.replace("_"," ")+"…"
	refresh_confirmed(true)
	semantic_requested.emit(stage,{"identity":identity.duplicate(true),"data":dispatch.duplicate(true)})

func prepare_dispatch(_stage: String,payload: Dictionary,_identity: Dictionary) -> Dictionary:
	return payload

# Read-only context may reuse the currently emitted committed projection
# when identity, revision and campaign metadata all match a fresh token.
func context_view(state: Dictionary) -> Dictionary:
	if view.get("campaign",{})==state["campaign"] and view.get("interaction_extension",{}).get("revision")==state["revision"] and view.get("interaction_extension",{}).get("actor_id")==state["actor_id"]:
		return view
	return BASE.new().gameplay_view(state["campaign_id"])

func command_catalogue() -> Dictionary:
	return registry.catalogue()

func scene_context(state: Dictionary) -> Dictionary:
	var world=WORLD.new()
	var dm=world.scene_seed(state)
	if not dm.get("ok",false):
		return dm
	var ids: Array=[]
	for place in dm["locations"]:
		ids.append(place["id"])
	return PACK.public_world(state,dm,world.public_context_from_token(state,ids))

func advance() -> void:
	if closed or running or notifying or not reload():
		return
	if not inflight.is_empty() and registry.session.typed_equal(inflight,active().get("attempt")):
		return
	advance_loaded()

func advance_loaded() -> void:
	var work=data["work"]
	if work["active"].is_empty():
		if work["queued"].is_empty() or data["state"]["pending_turn_id"]!=null or not work["last"].get("status") in ["committed","rejected"] or not idle_database():
			return
		var next=work.duplicate(true)
		next["active"]=next["queued"]
		next["queued"]={}
		# Natural text is interpreted afresh only after settlement. Original
		# submission revision is retained for provenance, not used as tool revision.
		if not persist(next):
			return
	var job=active().duplicate(true)
	var state=data["state"]
	if job.is_empty():
		return
	match job["stage"]:
		"new","interpret":
			if job["intent"]["schema_version"]=="2" or job["intent"]["kind"] in DIRECT:
				if job["intent"]["expected_revision"]!=state["revision"]:
					stop("clarification","Selection changed; cancel and choose again.")
					return
				job["tool"]=tool_for(job["intent"],state,job["intent"]["kind"],job["intent"]["args"])
				job["stage"]="execute"
				if update_active(job):
					execute_active()
			else:
				ask_interpreter(state,job)
		"execute":
			execute_active()
		"narrate","critical","background","reconcile":
			recover_active()
		"post_story":
			process_story()
		"retry","clarification","critical_blocked":
			status=str(job.get("message","Awaiting recovery or clarification."))
			refresh()

func interpreter_context(state: Dictionary,job: Dictionary) -> Dictionary:
	return context_builder.interpreter_packet(state,job["intent"],registry)

func ask_interpreter(state: Dictionary,job: Dictionary) -> void:
	var packet = interpreter_context(state,job)
	if packet.is_empty():
		stop("retry","Revision-consistent interpreter references unavailable.")
		return
	ask("interpret",job,packet)

# Only retire a rejected root action when no durable or in-memory outcome
# can still require recovery. Never cancel a prepared or adopted transaction.
func reject_local(req: Dictionary,message: String,_code: String="") -> void:
	if not reload():
		return
	var job=active()
	if job.is_empty() or not registry.session.same_request(job.get("tool"),req):
		stop("retry","Local rejection identity changed; recover original request.")
		return
	var prior=registry.session.settlement(campaign_id,req["request_id"])
	if not prior.get("ok",false) or prior.get("found",false) or registry.noncombat.prepared.has(campaign_id) or registry.resolver.unresolved.has(campaign_id) or data["state"]["pending_turn_id"]!=null or data["state"]["revision"]!=req["expected_revision"] or not idle_database():
		stop("retry",message+" Recovery required before new input.")
		return
	finish("rejected",message)

func execute_active() -> void:
	if running or not reload():
		return
	var job=active()
	var req=job.get("tool",{})
	if req.is_empty():
		stop("retry","No validated tool request.")
		return
	trace_stage("Godot","Godot","Command selected",req)
	var prior=registry.session.settlement(campaign_id,req["request_id"])
	if not prior.get("ok",false):
		stop("retry","Settlement lookup unavailable.")
		return
	if prior.get("found",false):
		if not registry.session.same_request(prior["request"],req):
			stop("retry","Stored request differs; local review required.")
			return
		if prior["status"]=="committed":
			if prior.get("logical_turn_id")!=null:
				after_narration(job,prior)
			else:
				finish("committed",tool_message(req,prior,"Committed tool result restored."))
			return
		if prior["status"]=="accepted_pending":
			var recovered=registry.recover(campaign_id,req["request_id"])
			if recovered.get("status")=="pending_narration" or recovered.get("status")=="committed":
				recover_active()
				return
			if not recovered.get("ok",false):
				stop("retry","Adopted request recovery unavailable.")
				return
		elif prior["status"] in ["cancelled","rejected"]:
			finish(prior["status"],"Request already settled.")
			return
	if data["state"]["revision"]!=req["expected_revision"]:
		stop("retry","Tool request is stale; no automatic rebase.")
		return
	if req["kind"]=="combat_observe":
		running=true
		var observed=registry.session.combat_observe(campaign_id,req)
		trace_stage("Godot","Godot","Execution result",observed)
		running=false
		if observed.get("ok",false):
			finish("committed","Combat conversation recorded.")
		else:
			stop("retry",observed.get("error","Combat narration could not be recorded."))
		return
	if req["kind"]=="outcome_acknowledge":
		running=true
		var acknowledged=registry.session.acknowledge_outcome(campaign_id,req)
		trace_stage("Godot","Godot","Execution result",acknowledged)
		running=false
		if not acknowledged.get("ok",false):
			stop("retry",str(acknowledged.get("error","Outcome acknowledgement not confirmed.")))
			return
		if not reload():
			block_view("Outcome committed; refresh required.")
			return
		recover_active()
		return
	if req["kind"]=="death_recovery":
		running=true
		var recovery=registry.session.recover_player(campaign_id,req)
		trace_stage("Godot","Godot","Execution result",recovery)
		running=false
		if not recovery.get("ok",false):
			stop("retry",str(recovery.get("error","Recovery not confirmed.")))
			if is_instance_valid(death_overlay): death_overlay.allow_retry()
			return
		if is_instance_valid(death_overlay): death_overlay.queue_free()
		if not reload():
			block_view("Recovery committed; refresh required.")
			return
		recover_active()
		return
	if not prepare_review(req,"execute"):
		return
	running=true
	var settlement_started = Time.get_ticks_usec()
	var result=registry.execute(campaign_id,req,review_tool)
	PERF_LOG.record("mechanical_settlement", settlement_started)
	running=false
	if not reload():
		return
	if result.get("status")=="pending_narration":
		recover_active()
	elif result.get("ok",false):
		var confirmed=registry.session.settlement(campaign_id,req["request_id"])
		if confirmed.get("found",false) and confirmed["status"]=="committed":
			finish("committed",tool_message(req,confirmed,"Tool committed. Campaign refreshed."))
		else:
			stop("retry","Tool acknowledgement needs recovery.")
	else:
		var message=str(result.get("error","Tool not resolved."))
		var code = result.get("code")
		if code==REG.MISSING_CUSTOM_ATTRIBUTES:
			if registry.missing_custom_attributes_valid(result,req):
				missing_attributes(req,result)
			else:
				stop("retry","Missing item attribute result could not be verified.")
		elif code in ["invalid","unsupported","decision_required","review_required"]+REG.ITEM_REJECTIONS and not result.get("adopted_pending",false):
			reject_local(req,message,str(code))
		else:
			stop("retry",message)

func tool_message(req: Dictionary,settled: Dictionary,fallback: String) -> String:
	if req["kind"]=="inspect_inscription" and DTO.bounded_text(settled.get("result",{}).get("inscription"),160):
		return "Inscription: "+settled["result"]["inscription"]
	return fallback

func missing_attributes(req: Dictionary,result: Dictionary) -> void:
	reject_local(req,"Required custom item attributes are missing. "+result["error"])

func legacy_review_stages() -> bool:
	return true

func recover_active() -> void:
	if not reload():
		return
	var job=active().duplicate(true)
	var req=job.get("tool",{})
	if req.is_empty():
		stop("retry","Missing durable tool identity.")
		return
	var result=registry.recover(campaign_id,req["request_id"])
	if result.get("status")=="committed":
		after_narration(job,result)
		return
	if not result.get("ok",false) or result.get("status")!="pending_narration":
		stop("retry","Receipt recovery required.")
		return
	var state=data["state"]
	var receipt=result["receipt"]
	if state["pending_turn_id"]!=receipt["turn_id"] or not PACK.committed_receipt_usable(receipt):
		stop("retry","Committed receipt identity invalid.")
		return
	job["turn_id"]=receipt["turn_id"]
	var context=scene_context(state)
	if not context.get("ok",false):
		stop("retry","Narration context unavailable.")
		return
	var payload={"receipt":PACK.public_receipt(receipt),"player_text":result.get("player_text",""),"scene":context["scene"],"maturity_id":state["campaign"].get("maturity_id","standard"),"turn_id":job["turn_id"]}
	if job.get("stage")=="reconcile":
		reconcile(job,receipt,context["ids"])
	else:
		dispatch_narration(state,job,payload)

func dispatch_narration(state: Dictionary,job: Dictionary,payload: Dictionary) -> void:
	var public_view=context_view(state).get("interaction_extension",{})
	if public_view.get("revision")!=state["revision"]:
		stop("retry","Committed narration context changed.")
		return
	for key in ["public_actors","public_quests"]:
		payload[key]=public_view.get(key,[])
	payload["story"]=public_view.get("story_records",[])
	if legacy_review_stages() and job.get("stage") in ["critical","background"]:
		payload["candidate"]=job["candidate"].duplicate(true)
		ask(job["stage"],job,payload)
	else:
		ask("narrate",job,payload)

# Provider/mock replies are data only. The trusted review callback, not an
# AI boolean, authorizes critical prose. All claims requiring new mechanics
# are deferred; C2 busy guard remains intact.
func receive(identity: Dictionary,result: Dictionary) -> Dictionary:
	if closed or running or notifying or not reload():
		return failure("Controller unavailable.")
	var job=active().duplicate(true)
	if job.is_empty() or identity!=inflight or not registry.session.typed_equal(identity,job.get("attempt")) or identity.get("revision")!=data["state"]["revision"] or identity.get("stage")!=job["stage"] or JSON.stringify(result).length()>65536:
		return failure("Stale or invalid semantic reply.")
	var stage=job["stage"]
	inflight={}
	match stage:
		"interpret":
			if DTO.exact_keys(result,["status","message"]) and result["status"] in ["clarification","unsupported"] and DTO.bounded_text(result["message"],1000):
				stop("clarification",result["message"])
				return {"ok":true}
			if not DTO.exact_keys(result,["kind","args"]) or not REG.TOOLS.has(result["kind"]) or not registry.arguments_valid(result["args"],REG.TOOLS[result["kind"]][0]):
				stop("retry","Interpretation did not identify a supported typed action.")
				return failure(status)
			var args=result["args"].duplicate(true)
			if args.has("text") and job["intent"]["kind"]=="chat":
				args["text"]=job["intent"]["args"]["text"]
			job["tool"]=tool_for(job["intent"],data["state"],result["kind"],args)
			job["stage"]="execute"
		"narrate":
			if not DTO.exact_keys(result,["text"]) or not DTO.bounded_text(result["text"],12000):
				stop("retry","Invalid narration candidate.")
				return failure(status)
			job["candidate"]=PACK.identity(data["state"],job["turn_id"],identity["attempt_id"])
			job["candidate"]["text"]=result["text"]
			job["stage"]="critical"
		"critical":
			if not DTO.exact_keys(result,["claims"]) or not valid_claims(result["claims"],job["candidate"]["text"]):
				stop("critical_blocked","Invalid output interpretation.")
				return failure(status)
			var prior=registry.recover(campaign_id,job["tool"]["request_id"])
			if prior.get("status")!="pending_narration":
				stop("retry","Receipt unavailable for output review.")
				return failure(status)
			# Independent trusted code reviews exact candidate AND interpreted
			# claims against receipt/canon; never use provider approval flags.
			var context=scene_context(data["state"])
			if not context.get("ok",false):
				stop("retry","Critical review context unavailable.")
				return failure(status)
			var verdict=critical_review.call(job["candidate"].duplicate(true),result["claims"].duplicate(true),prior["receipt"].duplicate(true),context["scene"].duplicate(true))
			if not verdict is bool or not verdict:
				stop("critical_blocked","Critical claims need correction; no confirmed prose displayed.")
				return failure(status)
			job["critical_verified"]=true
			job["critical_claims"]=result["claims"].duplicate(true)
			job["stage"]="background"
		"background":
			if not DTO.exact_keys(result,["geography","story"]) or not result["geography"] is Dictionary or not valid_story(result["story"],job["candidate"]["text"]):
				stop("retry","Invalid deferred geography reply.")
				return failure(status)
			var context=scene_context(data["state"])
			if not context.get("ok",false) or not PACK.valid_geography(result["geography"],PACK.identity(data["state"],job["turn_id"],identity["attempt_id"]),job["candidate"]["text"],context["ids"]):
				stop("retry","Deferred geography failed validation.")
				return failure(status)
			job["geography"]=result["geography"].duplicate(true)
			job["story"]=result["story"].duplicate(true)
			job["story_index"]=0
			job["stage"]="reconcile"
		_:
			return failure("No semantic reply expected.")
	job["attempt"]={}
	if not update_active(job):
		return failure("Reply persistence unconfirmed.")
	refresh()
	advance.call_deferred()
	return {"ok":true}

func reconcile(job: Dictionary,receipt: Dictionary,known: Array) -> void:
	var bundle={"campaign_id":campaign_id,"actor_id":actor_id,"turn_id":job["turn_id"],"expected_revision":data["state"]["revision"],"receipt":receipt,"narration":job["candidate"],"geography":job["geography"]}
	var result=RECON.new().commit_bundle(campaign_id,bundle,known,job.get("critical_verified",false),str(job.get("narrative_recap","")),str(job.get("dm_conversation","adventure")),job.has("dm_reply"),job.get("map_positions",{}),job.get("charted_journey",{}))
	if not result.get("ok",false):
		stop("retry","Narration reconciliation unconfirmed.")
		return
	if not reload():
		block_view("The DM reply was saved. Use Turn → Retry to refresh the campaign.")
		return
	var settled=registry.recover(campaign_id,job["tool"]["request_id"])
	if settled.get("status")=="committed":
		after_narration(job,settled)
	else:
		stop("retry","Narration committed; settlement recovery required.")

func retry() -> Dictionary:
	if running or notifying or not reload() or active().is_empty():
		return failure("No recoverable request.")
	retire_attempt()
	var job=active().duplicate(true)
	job["attempt"]={}
	if job.get("stage")=="critical_blocked":
		job.erase("geography")
		job.erase("story")
		job.erase("candidate")
		job.erase("critical_verified")
		job.erase("critical_claims")
	job["stage"]="post_story" if job.get("narration_event_id")!=null else ("reconcile" if not job.get("geography",{}).is_empty() and job.get("critical_verified",false) else ("execute" if not job.get("tool",{}).is_empty() else "new"))
	if not update_active(job):
		return failure("Retry unconfirmed.")
	advance.call_deferred()
	return {"ok":true}

func cancel() -> Dictionary:
	if running or notifying or not reload() or active().is_empty():
		return failure("No cancellable request.")
	var job=active()
	var req=job.get("tool",{})
	if not req.is_empty():
		var prior=registry.session.settlement(campaign_id,req["request_id"])
		if not prior.get("ok",false):
			return prior
		if prior.get("found",false) and prior["status"]=="committed":
			if prior.get("logical_turn_id")!=null:
				after_narration(job,prior)
			else:
				finish("committed","Already committed.")
			return {"ok":true}
		if prior.get("found",false) or registry.noncombat.prepared.has(campaign_id) or registry.resolver.unresolved.has(campaign_id):
			var canceled=registry.cancel_uncommitted(campaign_id,req["request_id"])
			if not canceled.get("ok",false):
				return failure("Committed or unresolved receipt cannot be canceled; retry recovery.")
	if not reload():
		return failure("Cancellation readback unavailable.")
	finish("cancelled","Uncommitted request canceled; queued input retained.")
	return {"ok":true}

func close_session() -> void:
	closed=true
	if turn_trace!=null:
		turn_trace.close()
	retire_attempt()
	# All accepted work is durable. No callback can mutate after closure.
	var existing=bindings.get(campaign_id)
	if existing is WeakRef and existing.get_ref()==self:
		bindings.erase(campaign_id)

func _exit_tree() -> void:
	close_session()

# Trusted local adapter receives original intention independently of tool args.
func review_tool(req: Dictionary,scope: Dictionary) -> Dictionary:
	var job=active()
	if job.is_empty() or not local_review.is_valid():
		return {}
	var verdict: Dictionary=local_review.call(req.duplicate(true),scope.duplicate(true),job["intent"].duplicate(true))
	trace_stage("Godot","Godot","Registry validation",{"request":req,"scope":scope,"verdict":verdict})
	return verdict

# Untrusted bidirectional output DTO. A new effect may not be committed
# inside adopted narration: C5 must request a supported continuation or
# correction. Offers/descriptions do not themselves transfer anything.
func valid_claims(claims: Variant,text: String) -> bool:
	if not claims is Array or claims.size()>32:
		return false
	for claim in claims:
		if not DTO.exact_keys(claim,["kind","evidence","proposal"]) or not claim["kind"] in ["description","receipt_claim","offer","agency","disclosure","contradiction","required_effect"] or not DTO.bounded_text(claim["evidence"],1000) or not text.contains(claim["evidence"]):
			return false
		if claim["kind"]=="required_effect" or claim["proposal"]!=null:
			return false # No post-receipt mechanical continuation in C4.
	return true

func valid_story(stories: Variant,text: String) -> bool:
	if not stories is Array or stories.size()>8:
		return false
	var keys=REG.TOOLS["story_update"][0].keys()
	keys.erase("source_event_id")
	for story in stories:
		if not DTO.exact_keys(story,["evidence","args"]) or not DTO.bounded_text(story["evidence"],1000) or not text.contains(story["evidence"]) or not DTO.exact_keys(story["args"],keys):
			return false
		var args=story["args"].duplicate(true)
		args["source_event_id"]=1 # Shape placeholder only; real source assigned after commit.
		if args["visibility"]!="player" or not registry.arguments_valid(args,REG.TOOLS["story_update"][0]):
			return false
	return true

func after_narration(job: Dictionary,settled: Dictionary) -> void:
	var event_id=settled.get("event_id",settled.get("result",{}).get("narration_event_id"))
	if not DTO.whole(event_id,1):
		stop("retry","Narration settlement source event unavailable.")
		return
	job["narration_event_id"]=event_id
	job["stage"]="post_story"
	if update_active(job):
		status="DM reply saved."
		refresh_confirmed()
		continue_after_narration(job["intent"]["request_id"])
	else:
		# The narration transaction settled before the journal cursor write.
		# Read the authoritative view even when that cursor needs recovery.
		refresh()

func continue_after_narration(request_id: String) -> void:
	var tree=get_tree()
	await tree.process_frame
	await tree.process_frame
	if not closed and active().get("stage")=="post_story" and active().get("intent",{}).get("request_id")==request_id:
		advance()

# C3 story writes are standalone post-settlement operations, not part of the
# B2 receipt. Each receives a persisted local request ID and current revision.
# Only evidence present in the ACTUAL committed narration may be used.
func remember_adventure_inbound(job: Dictionary,req: Dictionary) -> void:
	if job.get("shared_adventure",false):
		var requests: Array=job.get("adventure_inbound_requests",[])
		requests.append(req["request_id"])
		job["adventure_inbound_requests"]=requests.slice(-12)

func process_story() -> void:
	if not reload():
		return
	var job=active().duplicate(true)
	var stories=job.get("story",[])
	var index=int(job.get("story_index",0))
	if index<0:
		stop("retry","Invalid deferred story cursor.")
		return
	if index>=stories.size():
		finish("committed","Turn and deferred processing complete.")
		return
	var source=registry.session.source(data["state"],job["narration_event_id"])
	var event_text=source.get("data",{}).get("text","")
	var item=stories[index]
	if source.get("kind")!="narration" or not event_text is String or not event_text.contains(item["evidence"]):
		stop("retry","Deferred evidence not present in committed narrative; review or skip.")
		return
	var req=job.get("story_request",{})
	if req.is_empty():
		var args=item["args"].duplicate(true)
		args["source_event_id"]=job["narration_event_id"]
		req={"schema_version":"2","campaign_id":campaign_id,"actor_id":actor_id,"expected_revision":data["state"]["revision"],"request_id":registry.session.make_id(),"kind":"story_update","args":args}
		job["story_request"]=req
		if not update_active(job):
			return
	var expected_args=item["args"].duplicate(true)
	expected_args["source_event_id"]=job["narration_event_id"]
	if not DTO.id_valid(req.get("request_id")) or req.get("kind")!="story_update" or req.get("campaign_id")!=campaign_id or req.get("actor_id")!=actor_id or not registry.session.typed_equal(req.get("args"),expected_args):
		stop("retry","Deferred story request differs from committed narrative proposal.")
		return
	var prior=registry.session.settlement(campaign_id,req["request_id"])
	if not prior.get("ok",false):
		stop("retry","Deferred story settlement unavailable.")
		return
	if not prior.get("found",false):
		if not registry.session.typed_equal(req.get("expected_revision"),data["state"]["revision"]):
			stop("retry","Deferred story revision changed.")
			return
		if not prepare_review(req,"post_story"):
			return
		running=true
		registry.execute(campaign_id,req,review_tool)
		running=false
		prior=registry.session.settlement(campaign_id,req["request_id"])
	if not prior.get("found",false) or not registry.session.same_request(prior["request"],req) or prior["status"]!="committed" or not reload():
		stop("retry","Deferred story proposal not committed; retry or explicitly skip.")
		return
	# Recovery of an already-present row must prove the EXACT request committed,
	# just as the fresh-execution branch does. Never advance a deferred cursor
	# after a rejected/cancelled request or a different request using this ID.
	if not prior.get("ok",false) or not prior.get("found",false) or not registry.session.same_request(prior.get("request"),req) or prior.get("status")!="committed":
		stop("retry","Deferred settlement differs or was not committed; preserve the pending work.")
		return
	remember_adventure_inbound(job,req)
	job["story_index"]=index+1
	job.erase("story_request")
	if update_active(job):
		refresh()
		advance.call_deferred()

func skip_deferred() -> Dictionary:
	if running or notifying or not reload() or active().get("narration_event_id")==null:
		return failure("No settled narrative with deferred work.")
	var req=active().get("story_request",{})
	if not req.is_empty():
		var prior=registry.session.settlement(campaign_id,req["request_id"])
		if not prior.get("ok",false) or registry.noncombat.prepared.has(campaign_id):
			return failure("Deferred settlement must be recovered first.")
	finish("committed","Optional deferred proposals explicitly skipped; committed narrative retained.")
	return {"ok":true}

func resume_queue() -> Dictionary:
	if closed or notifying or not reload() or not active().is_empty() or data["work"]["queued"].is_empty() or data["state"]["pending_turn_id"]!=null or not idle_database():
		return failure("No available queued action.")
	var work=data["work"].duplicate(true)
	work["active"]=work["queued"]
	work["queued"]={}
	if not persist(work):
		return failure("Queue recovery unconfirmed.")
	refresh()
	advance.call_deferred()
	return {"ok":true}

func discard_queue() -> Dictionary:
	if closed or notifying or not reload() or data["work"]["queued"].is_empty():
		return failure("No queued action.")
	var work=data["work"].duplicate(true)
	work["draft"]=work["queued"]["intent"]["args"]["text"]
	work["queued"]={}
	if not persist(work):
		return failure("Queue change unconfirmed.")
	refresh()
	return {"ok":true}

func save_draft(text: String) -> Dictionary:
	if closed or notifying or text.length()>2000 or not reload():
		return failure("Draft unavailable.")
	var work=data["work"].duplicate(true)
	work["draft"]=text
	return {"ok":true} if persist(work) else failure("Draft not confirmed.")

# Explicit development harness only. Existing campaign manager never calls it.
func mount_workspace(workspace: Node,leave: Callable,settings: Callable) -> Dictionary:
	if campaign_id.is_empty() or view.is_empty() or workspace.is_inside_tree() or not workspace.has_method("bind_development_controller"):
		return failure("Development workspace binding unavailable.")
	workspace.configure(view,view["campaign"],leave,settings,Callable(),false,"",submit)
	workspace.bind_development_controller(self)
	view_changed.connect(workspace.apply_authoritative_view,CONNECT_DEFERRED)
	death_workspace=weakref(workspace)
	_sync_death_screen.call_deferred()
	_sync_outcome_screen.call_deferred()
	return {"ok":true}

func _sync_death_screen() -> void:
	if closed or death_workspace==null or not active().is_empty() or not view.get("combat_presentation",{}).get("player_dead",false):
		return
	var workspace=death_workspace.get_ref()
	if not is_instance_valid(workspace) or not workspace.is_inside_tree() or is_instance_valid(death_overlay):
		return
	death_overlay=DEATH_SCREEN.new()
	death_overlay.z_index=100
	var recovery=registry.session.recovery_destination(data["state"])
	death_overlay.recovery_context={"available":recovery.get("ok",false),"description":"Recover at "+str(recovery.get("destination",{}).get("name","the last visited settlement")) if recovery.get("ok",false) else "No previously visited settlement available."}
	death_overlay.respawn_requested.connect(recover_from_death)
	death_overlay.final_chapter_requested.connect(func(): death_choice_requested.emit("final_chapter"))
	workspace.add_child(death_overlay)

func routes_to(destination: String,revision: int) -> Dictionary:
	var state=registry.session.token(campaign_id)
	if not state.get("ok",false) or state["revision"]!=revision or not DTO.id_valid(destination):
		return failure("Travel selection revision changed.")
	var context=scene_context(state)
	if not context.get("ok",false):
		return context
	var routes: Array=[]
	for route in context["scene"]["routes"]:
		if destination!=state["location_id"] and destination in [route["from_id"],route["to_id"]] and state["location_id"] in [route["from_id"],route["to_id"]]:
			routes.append(route)
	return {"ok":true,"routes":routes,"revision":revision}

func request_status(id: String) -> Dictionary:
	if not DTO.id_valid(id) or not reload():
		return failure("Delivery lookup unavailable.")
	for slot in ["active","queued"]:
		if data["work"][slot].get("intent",{}).get("request_id")==id:
			return {"ok":true,"recorded":true,"status":"accepted_pending"}
	for row in data["work"]["history"]:
		if row.get("request_id")==id:
			return {"ok":true,"recorded":true,"status":row["status"]}
	var prior=registry.session.settlement(campaign_id,id)
	if not prior.get("ok",false):
		return prior
	return {"ok":true,"recorded":prior.get("found",false),"status":prior.get("status")}

func idle_database() -> bool:
	var read=registry.session.read(data["state"],[SQL.stmt("SELECT request_id FROM gameplay_requests WHERE status='accepted_pending' LIMIT 1")])
	return read.get("ok",false) and read["sets"][0].is_empty()

func retire_attempt() -> void:
	var previous=inflight.duplicate(true)
	inflight={}
	if not previous.is_empty():
		semantic_cancelled.emit(previous)

const GEMINI_UNAVAILABLE = "Gemini is unavailable. Try again."

func provider_retry_status(identity: Dictionary,resend: int,total: int,delay: int) -> void:
	if not closed and identity==inflight:
		status="Gemini unavailable. Retrying in %d seconds (%d/%d)…" % [delay,resend,total] if delay>0 else "Retrying Gemini (%d/%d)…" % [resend,total]
		refresh_confirmed(true)

func provider_failed(identity: Dictionary,detail: String = "Provider request unavailable.",unavailable: bool=false) -> Dictionary:
	if closed or identity!=inflight:
		return failure("Stale provider failure ignored.")
	retire_attempt()
	if not reload():
		block_view("The AI request ended and the saved turn could not be read. Use Turn → Retry.")
		return failure(status)
	if not registry.session.typed_equal(identity,active().get("attempt")):
		block_view("The saved turn changed while the AI was responding. Use Turn → Retry to recover it.")
		return failure(status)
	stop("retry",GEMINI_UNAVAILABLE if unavailable else str(identity.get("stage","AI"))+": "+detail.left(600)+" Retry the saved request.")
	return {"ok":true}

func block_view(message: String) -> void:
	status=message
	if view.is_empty():
		return
	var blocked=view.duplicate(true)
	var ext=blocked.get("interaction_extension",{})
	ext["phase"]="blocked"
	ext["supported_intents"]=[]
	ext["choice_tools"]=[]
	ext["can_queue"]=false
	ext["status_text"]=message
	if blocked.get("interaction") is Dictionary:
		blocked["interaction"]["phase"]="blocked"
		blocked["interaction"]["supported_intents"]=[]
		blocked["interaction"]["status_text"]=message
	view=blocked
	notifying=true
	view_changed.emit(blocked.duplicate(true))
	notifying=false

func preview_text(job: Dictionary,state: Dictionary) -> String:
	return str(job.get("candidate",{}).get("text","")) if job.get("critical_verified",false) and state["pending_turn_id"]!=null else ""

# C5b overrides this to await independent bounded contextual assessment.
func prepare_review(_request: Dictionary,_resume_stage: String) -> bool:
	return true

# Trusted local lifecycle bridge, deliberately not registered as an AI tool or
# ordinary player intent. Future combat handlers must establish legal transitions.
func combat_lifecycle(request: Dictionary) -> Dictionary:
	if turn_trace==null or request.get("campaign_id")!=campaign_id or not active().is_empty():
		return execute_combat_lifecycle(request)
	turn_trace.set_context(trace_identity(request))
	trace_stage("Godot","Godot","Encounter lifecycle command",request)
	var result=execute_combat_lifecycle(request)
	trace_stage("Godot","Godot","Encounter lifecycle result",result)
	turn_trace.set_context({})
	return result

func execute_combat_lifecycle(request: Dictionary) -> Dictionary:
	if closed or running or notifying or campaign_id.is_empty() or not reload():
		return failure("Combat controller unavailable.")
	if not active().is_empty() or not inflight.is_empty() or data["state"]["pending_turn_id"]!=null or not idle_database():
		return failure("Recover the pending turn before changing the encounter.")
	var kind = request.get("kind")
	if not kind in ["encounter_start","encounter_order","encounter_advance","encounter_complete","encounter_action"]:
		return failure("Unsupported combat lifecycle operation.")
	running=true
	var result: Dictionary
	match kind:
		"encounter_start":
			result=registry.session.encounter_start(campaign_id,request)
		"encounter_order":
			result=registry.session.encounter_order(campaign_id,request)
		"encounter_advance":
			result=registry.session.encounter_advance(campaign_id,request)
		"encounter_complete":
			result=registry.session.encounter_complete(campaign_id,request)
		"encounter_action":
			result=registry.session.encounter_action(campaign_id,request)
	running=false
	if result.get("ok",false):
		# Refresh only from confirmed durable state, never the proposed request.
		refresh()
	return result

func _sync_outcome_screen() -> void:
	if closed or death_workspace==null:
		return
	var workspace=death_workspace.get_ref()
	if not is_instance_valid(workspace) or not workspace.is_inside_tree():
		return
	var presentation: Dictionary=view.get("combat_presentation",{})
	var outcome: Dictionary=presentation.get("outcome",{})
	var outcome_id: String=presentation.get("outcome_id","")
	if outcome_id.is_empty() or shown_outcomes.has(outcome_id) or presentation.get("player_dead",false):
		return
	if not outcome.get("victory",false) and not outcome.get("escaped",false):
		return
	shown_outcomes[outcome_id]=true
	if outcome.get("victory",false):
		workspace.show_victory_loot()
		return
	outcome_dialog=AcceptDialog.new()
	outcome_dialog.set_meta("combat_outcome_id",outcome_id)
	outcome_dialog.title="Escaped"
	workspace.add_child(outcome_dialog)
	var stage=preload("res://gameplay/outcome_art.gd").mount(outcome_dialog,preload("res://themes/combat_outcomes/escape_scene.png"))
	outcome_dialog.get_ok_button().hide()
	stage.action("Continue on your way",Vector4(0.116,0.864,0.481,0.969),func(): outcome_dialog.confirmed.emit())
	stage.action("Return to a known location",Vector4(0.515,0.864,0.882,0.969),func(): outcome_dialog.custom_action.emit("return"))
	var allies_fallen=outcome.get("fallen_allied_ids",[]).size()
	var rows=[
		{"top":0.610,"bottom":0.648,"original":"0","value":str(outcome.get("defeated_actor_ids",[]).size())},
		{"top":0.659,"bottom":0.699,"original":"Survived","value":"Survived" if allies_fallen==0 else "Allies fallen: "+str(allies_fallen)}
	]
	for row in rows:
		if row["value"]==row["original"]:
			continue
		var result_panel=ColorRect.new()
		result_panel.color=Color("#ddbb81")
		result_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
		stage.place(result_panel,Vector4(0.480,row["top"],0.653,row["bottom"]))
		var result=Label.new()
		result.text=row["value"]
		result.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		result.tooltip_text="Rounds: %s · Allies fallen: %s" % [outcome.get("round",0),allies_fallen]
		result.add_theme_font_override("font",preload("res://themes/fonts/EBGaramond.ttf"))
		result.add_theme_font_size_override("font_size",26)
		result.add_theme_color_override("font_color",Color("#322010"))
		stage.place(result,Vector4(0.485,row["top"],0.640,row["bottom"]))
	outcome_dialog.custom_action.connect(func(action):
		if action=="return":
			if acknowledge_current_outcome(true):
				if is_instance_valid(outcome_dialog):
					outcome_dialog.hide()
					outcome_dialog.queue_free()
			else:
				status="Escape acknowledgement not confirmed. Retry before travel."
	)
	outcome_dialog.confirmed.connect(func():
		if acknowledge_current_outcome():
			if is_instance_valid(outcome_dialog): outcome_dialog.queue_free()
		else:
			shown_outcomes.erase(outcome_id)
			if is_instance_valid(outcome_dialog): outcome_dialog.queue_free()
			_sync_outcome_screen.call_deferred())
	outcome_dialog.canceled.connect(func():
		shown_outcomes.erase(outcome_id)
		if is_instance_valid(outcome_dialog): outcome_dialog.queue_free()
		_sync_outcome_screen.call_deferred())
	outcome_dialog.borderless=true
	outcome_dialog.popup_centered(Vector2i(workspace.get_viewport_rect().size))

func _open_escape_map_when_ready() -> void:
	if closed or escape_return_request_id.is_empty() or death_workspace==null:
		return
	var settled: Dictionary = data["work"]["last"]
	if settled.get("request_id")!=escape_return_request_id or settled.get("status")!="committed" or not active().is_empty():
		return
	var workspace=death_workspace.get_ref()
	if is_instance_valid(workspace) and workspace.is_inside_tree() and workspace.can_intent("travel"):
		escape_return_request_id=""
		workspace.show_map()

func acknowledge_current_outcome(open_return_map: bool=false) -> bool:
	if closed or running or not reload() or not active().is_empty() or not idle_database():
		return false
	var eid=str(view.get("combat_presentation",{}).get("outcome_id",""))
	if eid.is_empty():
		return false
	var request={"schema_version":"2","campaign_id":campaign_id,"actor_id":actor_id,"expected_revision":data["state"]["revision"],"request_id":registry.session.make_id(),"kind":"outcome_acknowledge","args":{"encounter_id":eid}}
	var intent={"schema_version":"1","campaign_id":campaign_id,"actor_id":actor_id,"expected_revision":data["state"]["revision"],"request_id":request["request_id"],"kind":"chat","args":{"text":"Combat and loot selection are finished. Continue the adventure from the verified aftermath and current character state. Do not replay the fight or grant loot again."}}
	var work=data["work"].duplicate(true)
	work["active"]={"intent":intent,"tool":request,"stage":"execute","attempt":{},"turn_id":request["request_id"]}
	if not persist(work):
		return false
	if open_return_map:
		escape_return_request_id=request["request_id"]
	execute_active.call_deferred()
	return true

func recover_from_death() -> void:
	if not reload() or running or not active().is_empty() or not idle_database():
		if is_instance_valid(death_overlay): death_overlay.allow_retry()
		return
	var state=data["state"]
	var destination=registry.session.recovery_destination(state)
	if not destination.get("ok",false):
		if is_instance_valid(death_overlay): death_overlay.allow_retry()
		return
	var place=destination["destination"]
	var request={"schema_version":"2","campaign_id":campaign_id,"actor_id":actor_id,"expected_revision":state["revision"],"request_id":registry.session.make_id(),"kind":"death_recovery","args":{"destination_id":place["id"]}}
	var intent={"schema_version":"1","campaign_id":campaign_id,"actor_id":actor_id,"expected_revision":state["revision"],"request_id":request["request_id"],"kind":"chat","args":{"text":"Narrate waking up bandaged in the inn at "+str(place["name"])+". The recovery is already committed. Describe only; no new actions or mechanical changes."}}
	var work=data["work"].duplicate(true)
	work["active"]={"intent":intent,"tool":request,"stage":"execute","attempt":{},"turn_id":request["request_id"]}
	if not persist(work):
		if is_instance_valid(death_overlay): death_overlay.allow_retry()
		return
	execute_active()

