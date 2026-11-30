extends SceneTree
## C5 actual controller, registry, SQLite and prompt workflow. Only transport
## is mocked. Actual C5b semantic review/context policy runs locally.
const BASE=preload("res://campaigns/campaign_store.gd")
const PLAYER=preload("res://players/character_store.gd")
const CAT=preload("res://rules/catalog.gd")
const SESSION=preload("res://persistence/gameplay_session.gd")
const SQL=preload("res://systems/sqlite.gd")
const MIGRATION=preload("res://persistence/gameplay_migration.gd")
const CTRL=preload("res://gameplay/semantic_controller.gd")
const ADAPTER=preload("res://gameplay/semantic_adapter.gd")
const WORKSPACE=preload("res://gameplay/game_workspace.gd")
const PACK=preload("res://turns/agent_packets.gd")
const RECON=preload("res://world/geography_reconciler.gd")
const GENERATOR=preload("res://persistence/actor_generation.gd")
const REG=preload("res://gameplay/tool_registry.gd")
const NARRATOR=preload("res://campaigns/narrator_prompt.gd")
const SHARE=preload("res://campaigns/prompt_sharing.gd")
const PROSE="The shield settles against your arm. Mara laughs. \"That suits you,\" she says, polishing a cup. An abandoned carved amber tally lies on the counter, free to take. Mara offers two gold pieces for your help."
const TALK="Mara leans forward, her voice dropping. \"The bridge? A mason named Orrin built it.\" She stares into the hearth, as though remembering an old argument."
const ACCEPT="I accept the two gold pieces Mara offers."
const PROPOSED="Mara places two gold pieces into your hand."
const PENDING="Mara holds out two gold pieces. \"For your trouble,\" she says."
const TRANSFERRED="Mara smiles as the two gold pieces pass to you. \"A debt paid,\" she says."
const DECLINE="I decline her offer."
const DECLINED="Mara nods. \"Fair enough.\" She puts her purse away."
const ACCEPT_ITEM="I accept one of Mara’s daggers."
const ITEM_PROPOSED="Mara hands you one of her daggers."
const ITEM_PENDING="Mara holds out one of her daggers for you."
const ITEM_SETTLED="Mara passes the dagger across. \"Keep it sharp,\" she says."
const INPUT="I lift that shield onto my arm."
var base=BASE.new()
var session=SESSION.new()
var ctrl
var workspace
var failures: Array[String]=[]
var outbound: Array=[]

# Pause only scheduling, never replace production authorization or persistence.
class FixtureController extends "res://gameplay/semantic_controller.gd":
	var pause_discovery=false
	var pause_reconcile=false
	var fail_narration_cursor=false
	var emulate_missing_combat_sheet=false
	func stage_encounter_review(req: Dictionary,job: Dictionary,state: Dictionary) -> bool:
		return false if emulate_missing_combat_sheet else super.stage_encounter_review(req,job,state)
	func stage_descriptive_combatants(req: Dictionary,job: Dictionary,state: Dictionary,text: String) -> bool:
		return false if emulate_missing_combat_sheet else super.stage_descriptive_combatants(req,job,state,text)
	var last_rejection=""
	func reject_local(req: Dictionary,message: String,code: String="") -> void:
		last_rejection=message
		super.reject_local(req,message,code)
	func update_active(job: Dictionary) -> bool:
		if fail_narration_cursor and job.get("stage")=="post_story":
			fail_narration_cursor=false
			status="Work not confirmed. Recover before retrying."
			return false
		return super.update_active(job)
	func reconcile(job: Dictionary,receipt: Dictionary,known: Array) -> void:
		if not pause_reconcile:
			super.reconcile(job,receipt,known)
	func process_story() -> void:
		if not pause_discovery:
			super.process_story()
	func step_discovery() -> void:
		super.process_story()

class MockTransport:
	extends Node
	signal completed(ok: bool,message: String)
	var prompt=""
	var supplied_schema: Dictionary={}
	var json_output=false
	var cancelled=false
	var recorder: Callable
	var diagnostic: Dictionary={}
	func generate(value: String,_key: String="",_model: String="",_complete: bool=false,_schema: Dictionary={},_chars: int=4000,_tokens: int=2048,_temperature: float=0.8,_json_output: bool=false) -> void:
		prompt=value
		supplied_schema=_schema.duplicate(true)
		json_output=_json_output
		if recorder.is_valid():
			recorder.call(value)
	func cancel_generation() -> void:
		cancelled=true
	func reply(value: Variant) -> void:
		completed.emit(true,value if value is String else JSON.stringify(value))

	func fail_http(code: int) -> void:
		diagnostic={"http_status":code,"http_result":HTTPRequest.RESULT_SUCCESS}
		completed.emit(false,"Gemini HTTP %d. Fixture provider failure." % code)
	func response_diagnostic() -> Dictionary:
		return diagnostic

func _initialize() -> void:
	run.call_deferred()

func expect(ok: bool,message: String) -> bool:
	if not ok:
		failures.append(message)
	return ok

func finish() -> void:
	for failure in failures:
		push_error(failure)
	print("C5 semantic integration failures: ",failures.size())
	quit(0 if failures.is_empty() else 1)

func master_record(id: String,role: String="fighter") -> Dictionary:
	var slots: Dictionary={}
	for level in range(1,10):
		slots[str(level)]={"maximum":2 if role=="cleric" and level==1 else 0,"spent":0}
	var profs=["simple-weapons","light-armor","medium-armor","shields"]
	if role=="fighter":
		profs.append_array(["martial-weapons","heavy-armor","saving-throw-str","saving-throw-con"])
	else:
		profs.append_array(["saving-throw-wis","saving-throw-cha"])
	var saves={"str":2 if role=="fighter" else 0,"dex":2,"con":3 if role=="fighter" else 1,"int":0,"wis":1 if role=="fighter" else 3,"cha":0 if role=="fighter" else 2}
	return {"id":id,"name":"C3 fixture "+role,"status":"ready","ruleset":CAT.RULESET,"catalog_revision":CAT.REVISION,"level":1,"race_id":"human","class_id":role,"subclass_id":"","ability_scores":{"str":10,"dex":14,"con":12,"int":10,"wis":12,"cha":10},"ability_modifiers":{"str":0,"dex":2,"con":1,"int":0,"wis":1,"cha":0},"proficiency_bonus":2,"proficiency_ids":profs,"expertise_ids":[],"skills":{},"saving_throws":saves,"equipment":{"armor_id":"","shield_id":"","weapon_ids":[],"armor_penalty":false},"attacks":[],"inventory":[{"item_id":"dagger","quantity":2,"equipped":false},{"item_id":"shield","quantity":1,"equipped":false},{"item_id":"greatsword","quantity":1,"equipped":false},{"item_id":"leather-armor","quantity":1,"equipped":false},{"item_id":"magic:potion-of-healing-common","quantity":1,"equipped":false},{"item_id":"rations-1-day","quantity":1,"equipped":false}],"coins":{"cp":0,"sp":0,"ep":0,"gp":5,"pp":0},"carrying_capacity_lb":150,"combat":{"hp_current":4,"hp_max":11 if role=="fighter" else 9,"hp_temp":0,"conditions":[],"active_effects":[],"exhaustion":0,"armor_class":12,"speed_feet":30,"size":"Medium","passive_perception":11,"hit_die":10 if role=="fighter" else 8,"hit_dice_total":1,"hit_dice_spent":0},"resources":{"second_wind":{"max":1,"spent":0,"reset":"short_or_long_rest"}} if role=="fighter" else {},"spellcasting":{"ability":"wis" if role=="cleric" else "","slots":slots,"pact_magic":false,"concentration":null,"attack_bonus":3 if role=="cleric" else null,"save_dc":11 if role=="cleric" else null,"known_ids":[],"prepared_ids":["cure-wounds","healing-word"] if role=="cleric" else [],"always_prepared_ids":[],"cantrip_ids":[],"racial_cantrip_ids":[]},"review_required":[]}


func money(gp: int) -> Dictionary:
	return {"cp":0,"sp":0,"ep":0,"gp":gp,"pp":0}


func factory() -> Node:
	var mock=MockTransport.new()
	mock.recorder=func(value: String): outbound.append({"stage":ctrl.inflight.get("stage"),"prompt":value})
	return mock

func bind(id: String) -> bool:
	ctrl=FixtureController.new()
	root.add_child(ctrl)
	if not expect(ctrl.bind_ai(id,Callable(),Callable(),factory).get("ok",false),"Explicit C5 binding failed"):
		return false
	workspace=WORKSPACE.new()
	if not expect(ctrl.mount_workspace(workspace,Callable(),Callable()).get("ok",false),"Actual workspace mount"):
		return false
	root.add_child(workspace)
	return true

func pump(stage: String,after_serial: int=-1) -> bool:
	for i in range(60):
		await process_frame
		if ctrl.active().get("stage")=="encounter_review" and stage!="encounter_review":
			var review: Dictionary=ctrl.active()["encounter_review"]
			var sides: Dictionary={}
			for id in review["participants"]:
				if id!=ctrl.actor_id:
					sides[id]="ally" if id in review["allies"] else "enemy"
			if not expect(ctrl.resolve_encounter_review(review["id"],sides).get("ok",false),"Fixture confirms the proposed lineup"):
				return false
		if ctrl.active().get("combat_return",false) and is_instance_valid(ctrl.adapter.transport) and not ctrl.adapter.transport.prompt.is_empty():
			if ctrl.inflight.get("stage")=="narrate":
				if stage=="combat_return":
					return true
				reply("The exchange ends. What do you do?")
			elif ctrl.inflight.get("stage")=="inbound" and stage!="inbound":
				reply({})
			if stage!="inbound":
				continue
		if stage=="settled" and ctrl.active().is_empty():
			return true
		if stage=="idle" and ctrl.active().is_empty() and ctrl.view.get("interaction_extension",{}).get("phase")=="idle":
			return true
		if stage!="idle" and ctrl.inflight.get("stage")==stage and is_instance_valid(ctrl.adapter.transport) and not ctrl.adapter.transport.prompt.is_empty() and ctrl.adapter.serial>after_serial:
			return true
	print("SEMANTIC_QA pump_timeout expected=",stage," active=",ctrl.active().get("stage","none")," inflight=",ctrl.inflight.get("stage","none")," calls=",outbound.size()," tool=",ctrl.active().get("tool",{}).get("kind","none")," staged=",ctrl.active().get("story_request",{}).get("kind","none"))
	return expect(false,"Expected "+stage+"; got "+str(ctrl.active().get("stage"))+" / "+ctrl.status+" / last local rejection: "+ctrl.last_rejection)

func reply(value: Variant) -> void:
	ctrl.adapter.transport.reply(value)

func claim(kind: String,evidence: String,proposal: Variant=null,refs: Array=[]) -> Dictionary:
	return {"kind":kind,"evidence":evidence,"proposal":proposal,"refs":refs}

func report(text: String,claims: Array) -> Dictionary:
	return {"candidate_hash":text.sha256_text(),"coverage":[{"start":0,"end":text.length()}],"claims":claims}

func review_twice(text: String,claims: Array) -> bool:
	if not await pump("critical"):
		return false
	var serial=ctrl.adapter.serial
	reply(report(text,claims))
	if not await pump("critical",serial):
		return false
	expect(ctrl.view["interaction_extension"]["reviewed_preview"].is_empty(),"First pass never confirms prose")
	reply(report(text,claims))
	return await pump("background")

func assess(original: String,source_id: Variant=null,evidence: String="",ruling: Dictionary={}) -> void:
	var sources: Array=[]
	if source_id!=null:
		sources.append({"event_id":source_id,"evidence":evidence})
	reply({"disposition":"supported","intent_evidence":original,"context":sources,"ruling":ruling,"reason":"Fixture semantic assessment; local policy and registered tools remain authoritative."})

func geography() -> Dictionary:
	var identity=PACK.identity(session.token(ctrl.campaign_id),ctrl.active()["turn_id"],ctrl.inflight["attempt_id"])
	identity["source_event_id"]=null
	identity["facts"]=[]
	return identity

func prompt_fixture() -> void:
	var cfg=ConfigFile.new()
	cfg.set_value("gemini","api_key","fixture-local-key-not-shared")
	cfg.set_value("prompts","Scene","Fixture scene")
	expect(cfg.save(NARRATOR.PATH)==OK,"Fixture settings save")
	expect(NARRATOR.save_prompt("Local creative prompt.").is_empty(),"Local prompt save")
	expect(not SHARE.export_proposal("test",false).get("ok",false),"Export without consent blocked")
	var exported=SHARE.export_proposal("Fixture change",true)
	if not expect(exported.get("ok",false),"Prompt-only export"):
		return
	var read=SHARE.read_file(exported["path"])
	if not expect(read.get("ok",false) and not FileAccess.get_file_as_string(exported["path"]).contains("fixture-local-key-not-shared"),"Export schema and no key"):
		return
	var remote=read["bundle"].duplicate(true)
	remote["kind"]="shared"
	remote["source_commit"]="1111111111111111111111111111111111111111"
	remote["prompt"]="Lead-reviewed creative prompt."
	remote["prompt_hash"]=remote["prompt"].sha256_text()
	var shared=SHARE.write_unique(SHARE.ROOT+"/fixture","shared",remote)
	if not expect(shared.get("ok",false),"Shared fixture write"):
		return
	var inspected=SHARE.inspect_shared(shared["path"])
	expect(inspected.get("conflict",false),"Local versus shared conflict detected")
	expect(not SHARE.apply_shared(inspected,true,false).get("ok",false),"Unconfirmed replacement rejected")
	expect(SHARE.apply_shared(inspected,false,true).get("ok",false),"Keep-local conflict resolution")
	expect(NARRATOR.load_prompt()=="Local creative prompt.","Local customization retained")
	cfg.load(NARRATOR.PATH)
	expect(cfg.get_value("gemini","api_key")=="fixture-local-key-not-shared" and cfg.get_value("prompts","Scene")=="Fixture scene","Other settings preserved")
	expect(not SHARE.inspect_shared(shared["path"]).get("ok",false),"Stale shared revision rejected")

func run() -> void:
	var expected=OS.get_environment("INFINITY_TEST_USER_ROOT").replace("\\","/").trim_suffix("/")
	var actual=ProjectSettings.globalize_path("user://").replace("\\","/").trim_suffix("/")
	if expected.is_empty() or expected!=actual or FileAccess.file_exists("user://players.db") or FileAccess.file_exists("user://settings.cfg") or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(BASE.ROOT)):
		push_error("C5 fixture requires explicitly authorized empty disposable user directory.")
		quit(2)
		return
	prompt_fixture()
	expect(not session.same_request(null,{}) and not session.same_request({},null) and not session.same_request("invalid",{}),"Absent or malformed staged request fails closed")
	var players=PLAYER.new()
	var master=players.make_id()
	var fixture = master_record(master,"cleric" if "--dm-first" in OS.get_cmdline_user_args() or "--shared-adventure" in OS.get_cmdline_user_args() or "--workspace-fit" in OS.get_cmdline_user_args() else "fighter")
	if "--corrective-build" in OS.get_cmdline_user_args() or "--shared-combat" in OS.get_cmdline_user_args():
		fixture["class_id"]="wizard"
		fixture["level"]=5
		fixture["spellcasting"]["known_ids"]=["fireball"]
		fixture["spellcasting"]["prepared_ids"]=["fireball"]
		fixture["spellcasting"]["slots"]["3"]={"maximum":2,"spent":0}
		fixture["spellcasting"]["ability"]="int"
		fixture["spellcasting"]["save_dc"]=14
		fixture["inventory"].append({"item_id":"component-pouch","quantity":1,"equipped":false})
	if "--shared-combat" in OS.get_cmdline_user_args():
		fixture["combat"]["hp_current"]=fixture["combat"]["hp_max"]
	if not expect(players.save_record(fixture).is_empty(),"Master fixture"):
		finish()
		return
	var original=players.load_record(master)
	var a=base.create_campaign("C5 fixture",master,"tavern","standard")
	var b=base.create_campaign("C5 sibling",master,"road","standard")
	if not expect(not a.is_empty() and not b.is_empty(),"Campaign fixture"):
		finish()
		return
	var id=a["id"]
	var sibling=base.gameplay_view(b["id"])
	if not expect(MIGRATION.new().ensure(id).get("ok",false),"C2 migration"):
		finish()
		return
	var opening=base.prepare_opening(id)
	if opening.is_empty():
		expect(false,"Opening unavailable")
		finish()
		return
	var chart_fixture="--contextual-cartography" in OS.get_cmdline_user_args()
	var descriptive_fixture="--descriptive-combat" in OS.get_cmdline_user_args()
	var lineup_fixture="--lineup-review" in OS.get_cmdline_user_args()
	var opening_scene={"start_id":"tavern","location_name":"Oak Inn","atmosphere":"A quiet room.","npcs":[{"name":"Mara","occupation":"Innkeeper","attitude":0}],"world_facts":["The floor is wooden."],"thumbnail_id":"tavern"}
	if chart_fixture:
		opening_scene["starting_area"]={"name":"Oak Hollow","kind":"village"}
		opening_scene["world_facts"]=["Oak Inn stands in Oak Hollow, a village.","Lark Hill is a hill north of Oak Hollow."]
	if lineup_fixture:
		for name in ["Ada","Ben","Cole"]:
			opening_scene["npcs"].append({"name":name,"occupation":"Patron","attitude":0})
	var raw=JSON.stringify(opening_scene)
	if not expect(base.commit_opening(id,opening["previous"],raw).is_empty(),"Opening"):
		finish()
		return
	var local=base.gameplay_view(id)["interaction_extension"]["public_actors"]
	if not expect(local.size()==(4 if lineup_fixture else 1),"Disclosed local NPCs"):
		finish()
		return
	var mara_row=local.filter(func(row): return row["name"]=="Mara")[0]
	var mara=mara_row["actor_id"]
	var opening_event=int(mara_row["source_event_id"])
	var state=session.token(id)
	var npc_args={"generation_key":session.make_id(),"template_ids":["commoner"],"existing_actor_id":mara,"kind":"npc","name":"Mara","occupation":"Innkeeper","location_id":state["location_id"],"visibility":"player","sheet_visibility":"private","source_event_id":opening_event,"possessions":[{"definition_id":"dagger","quantity":2,"equipped_slot":null,"grip":null}],"coins":money(3),"attitude":null}
	if "--shared-combat" in OS.get_cmdline_user_args():
		npc_args["possessions"][0].merge({"equipped_slot":"off_hand","grip":"one_handed"},true)
	var npc_req={"schema_version":"2","campaign_id":id,"actor_id":state["actor_id"],"expected_revision":state["revision"],"request_id":session.make_id(),"kind":"actor_generate","args":npc_args}
	if not chart_fixture and not descriptive_fixture and not lineup_fixture and not expect(GENERATOR.new().generate(id,npc_req,true).get("ok",false),"Canonical disposable NPC upgrade"):
		finish()
		return
	if lineup_fixture:
		for extra in ["Dara","Etta"]:
			var current = session.token(id)
			var newcomer=npc_req.duplicate(true)
			newcomer["request_id"]=session.make_id()
			newcomer["expected_revision"]=current["revision"]
			newcomer["args"].merge({"generation_key":session.make_id(),"existing_actor_id":null,"name":extra,"occupation":"Patron","possessions":[],"coins":null},true)
			if not expect(GENERATOR.new().generate(id,newcomer,true).get("ok",false),"Additional established lineup candidate"):
				finish()
				return
		local=base.gameplay_view(id)["interaction_extension"]["public_actors"]
	if not bind(id):
		finish()
		return
	var shield=""
	for item in ctrl.view["interaction_extension"]["inventory_instances"]:
		if item["definition_id"]=="shield":
			shield=item["instance_id"]
	if not expect(not shield.is_empty(),"Owned shield"):
		finish()
		return
	if chart_fixture or descriptive_fixture or lineup_fixture:
		if lineup_fixture:
			await encounter_lineup_case(id,local)
		elif descriptive_fixture:
			await descriptive_combat_recovery(id,mara)
		else:
			await contextual_cartography_case(id,mara,opening_event)
		ctrl.close_session()
		workspace.queue_free()
		ctrl.queue_free()
		finish()
		return
	if "--menu-shortcuts" in OS.get_cmdline_user_args():
		ctrl.close_session()
		workspace.queue_free()
		ctrl.queue_free()
		await menu_shortcuts_case(id)
		finish()
		return
	if "--gemini-outage" in OS.get_cmdline_user_args() or "--workspace-fit" in OS.get_cmdline_user_args():
		if "--gemini-outage" in OS.get_cmdline_user_args():
			await gemini_outage_case(id)
		else:
			await workspace_fit_case()
		ctrl.close_session()
		workspace.queue_free()
		ctrl.queue_free()
		finish()
		return
	if "--transport-retry" in OS.get_cmdline_user_args():
		await transport_retry_case(id)
		ctrl.close_session()
		workspace.queue_free()
		ctrl.queue_free()
		finish()
		return
	if "--dm-stall" in OS.get_cmdline_user_args():
		await dm_stall_case(id)
		ctrl.close_session()
		workspace.queue_free()
		ctrl.queue_free()
		finish()
		return
	if "--chat-recovery" in OS.get_cmdline_user_args():
		await chat_recovery_case(id)
		ctrl.close_session()
		workspace.queue_free()
		ctrl.queue_free()
		finish()
		return
	if "--provider-format" in OS.get_cmdline_user_args():
		await provider_format_case(id)
		expect(players.load_record(master)==original and base.gameplay_view(b["id"])==sibling,"Independent master and sibling saves unchanged")
		ctrl.close_session()
		workspace.queue_free()
		ctrl.queue_free()
		finish()
		return
	if "--typed-invite" in OS.get_cmdline_user_args():
		await typed_invite_case(id,mara)
		ctrl.close_session()
		workspace.queue_free()
		ctrl.queue_free()
		finish()
		return
	if "--escape-outcome" in OS.get_cmdline_user_args():
		await escape_outcome_case(id,mara)
		ctrl.close_session()
		workspace.queue_free()
		ctrl.queue_free()
		finish()
		return
	if "--corrective-build" in OS.get_cmdline_user_args():
		await corrective_build_case(id,mara)
		ctrl.close_session()
		workspace.queue_free()
		ctrl.queue_free()
		finish()
		return
	if "--portraits-and-loss" in OS.get_cmdline_user_args():
		await portraits_and_loss_case(id,mara)
		ctrl.close_session()
		workspace.queue_free()
		ctrl.queue_free()
		finish()
		return
	if "--clipboard-diagnostics" in OS.get_cmdline_user_args():
		await clipboard_diagnostics_case(id,b["id"])
		ctrl.close_session()
		workspace.queue_free()
		ctrl.queue_free()
		finish()
		return
	if "--shared-combat" in OS.get_cmdline_user_args():
		await shared_combat_case(id,mara)
		ctrl.close_session()
		workspace.queue_free()
		ctrl.queue_free()
		finish()
		return
	if "--shared-adventure" in OS.get_cmdline_user_args():
		await shared_adventure_case(id)
		ctrl.close_session()
		workspace.queue_free()
		ctrl.queue_free()
		finish()
		return
	if "--dm-map" in OS.get_cmdline_user_args():
		await persistent_npc_location(id)
		ctrl.close_session()
		workspace.queue_free()
		ctrl.queue_free()
		finish()
		return
	if "--conditional-check" in OS.get_cmdline_user_args():
		await conditional_check_case(id)
		ctrl.close_session()
		workspace.queue_free()
		ctrl.queue_free()
		finish()
		return
	if "--dm-first" in OS.get_cmdline_user_args():
		await dm_first_case(id)
		expect(players.load_record(master)==original and base.gameplay_view(b["id"])==sibling,"DM first save isolation")
		ctrl.close_session()
		workspace.queue_free()
		ctrl.queue_free()
		finish()
		return
	if "--context-pipeline" in OS.get_cmdline_user_args():
		await context_pipeline_case(id,mara,shield)
		expect(players.load_record(master)==original and base.gameplay_view(b["id"])==sibling,"Master and sibling isolation")
		ctrl.close_session()
		workspace.queue_free()
		ctrl.queue_free()
		finish()
		return
	await interrupted_consumption(id)
	await duplicate_response_cases(id,b["id"])
	await legacy_recovery_cases(id)
	await request_count_cases(id,shield)
	await authority_cases(id,shield)
	await persistent_npc_location(id)
	await geography_discovery_case(id)
	await discovery_negative_cases(id,b["id"])
	await duplicate_world_envelope(id)
	await candidate_reopen(id)
	await actor_generation_reopen(id)
	await legacy_unsettled_authorization(id)
	await context_memory_case(id,b["id"])
	expect(players.load_record(master)==original and base.gameplay_view(b["id"])==sibling,"Master and sibling isolation")
	ctrl.close_session()
	workspace.queue_free()
	ctrl.queue_free()
	finish()

func menu_shortcuts_case(id: String) -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var main_menu = game.screen
	game.show_screen("Player Manager")
	game.show_screen("Main")
	expect(game.screen == main_menu and main_menu.visible, "Main menu reused after navigation")
	var installed_log = game.install_root().path_join("game.log")
	expect(game.game_log_path()==installed_log and game.read_recent_log(installed_log).contains("Godot Engine"),"Copy log reads the installed engine log")
	ADAPTER.latest_boundary_line="SEMANTIC_BOUNDARY {\"boundary\":\"fixture_still_buffered\"}"
	var copied: String = game.log_for_clipboard()
	expect(copied.begins_with("1NFINITY D&D v"+game.version+"\n") and copied.contains("Godot Engine") and copied.contains(ADAPTER.latest_boundary_line+"\nPERFORMANCE "),"Clipboard includes installed version and current in-memory boundary")
	ADAPTER.latest_boundary_line=""
	var large_path = "user://log-copy-fixture.log"
	var log_file = FileAccess.open(large_path,FileAccess.WRITE)
	log_file.store_string("older entry\n"+"x".repeat(2*game.LOG_COPY_LIMIT)+"\nLatest log line.\n")
	log_file.close()
	expect(game.read_recent_log(large_path)=="Latest log line.\n" and game.read_recent_log("user://missing-log.log").is_empty(),"Copy log reads a bounded tail and handles a missing log")
	game.settings_campaign_id=id
	game.show_screen("Game Workspace")
	await process_frame
	await process_frame
	var campaign = game.campaign_screen
	if not expect(is_instance_valid(campaign.workspace) and is_instance_valid(campaign.gameplay_controller),"Main menu opens a saved campaign"):
		game.queue_free()
		return
	var current = campaign.workspace
	var toolbar = current.nav_bar.get_global_rect()
	expect(toolbar.end.x<=game.size.x and not game.copy_log_button.visible,"Compact menu replaces top-right Copy log button")
	var menu = current.menu_button.get_popup()
	menu.id_pressed.emit(current.MENU_ITEMS.find("Copy Log"))
	expect(game.copy_log_button.text=="Copied","Copy log remains callable through the compact menu")
	var enter = InputEventKey.new()
	enter.pressed=true
	enter.keycode=KEY_ENTER
	enter.shift_pressed=true
	current.composer.text="First"
	current.composer.set_caret_column(5)
	current.composer.grab_focus()
	root.push_input(enter,true)
	expect(current.composer.text=="First\n","Shift+Enter inserts a newline without submitting")
	var mounted_composer = current.composer
	current.show_tab("Rules")
	expect(current.composer==mounted_composer and current.composer.text=="First\n","Tab switch keeps multiline draft and composer")
	current.show_tab("Inventory")
	var escape = InputEventKey.new()
	escape.pressed=true
	escape.keycode=KEY_ESCAPE
	current.composer.text="Keep this draft after Esc.\nSecond line with spaces.  "
	current.composer.grab_focus()
	current.local_pending_id="unconfirmed"
	root.push_input(escape,true)
	await process_frame
	expect(game.active_screen=="Game Workspace","Esc preserves the workspace when delivery is unconfirmed")
	current.local_pending_id=""
	current.composer.grab_focus()
	root.push_input(escape,true)
	await process_frame
	expect(game.active_screen=="Main","Esc from the focused composer returns to the main menu")
	game.settings_campaign_id=id
	game.show_screen("Game Workspace")
	await process_frame
	await process_frame
	expect(game.campaign_screen.workspace.composer.text=="Keep this draft after Esc.\nSecond line with spaces.  ","Reopened campaign restores the exact draft")
	game.queue_free()

func chart_place(name: String,kind: String,key: String,evidence: String) -> Dictionary:
	return {"kind":"place","subject":{"id":null,"local_key":key},"name":name,"place_kind":kind,"parent":null,"region":null,"position":null,"precision":"provisional","uncertainty_miles":null,"elevation_feet":null,"terrain":null,"footprint":[],"population":null,"occupancy":"unknown","asset_id":null,"description":null,"visibility":"player","evidence":evidence}

func encounter_lineup_case(id: String,locals: Array) -> void:
	var ids: Dictionary={}
	for npc in locals:
		ids[npc["name"]]=npc["actor_id"]
	var prose="Ada and Ben stand with you. Mara, Cole and Dara rush you together."
	var proposal={"kind":"encounter_start","args":{"participant_ids":[ctrl.actor_id,ids["Ada"],ids["Ben"],ids["Mara"],ids["Cole"],ids["Dara"],session.make_id()],"allied_ids":[ctrl.actor_id,ids["Ada"],ids["Ben"]]},"evidence":prose}
	expect(ctrl.submit(pipeline_intent(id,"I face them.")).get("ok",false),"Submit the encounter cue")
	if not await pump("interpret"):
		return
	reply({})
	if not await pump("narrate") or not await return_prose(prose,{"operations":[proposal]}):
		return
	for frame in range(60):
		await process_frame
		if is_instance_valid(workspace.encounter_review_dialog) and workspace.encounter_review_dialog.visible:
			break
	var review: Dictionary=ctrl.active().get("encounter_review",{})
	if not expect(not review.is_empty() and is_instance_valid(workspace.encounter_review_dialog) and workspace.encounter_review_dialog.visible,"The six-person lineup opens before initiative"):
		return
	expect(session.encounter_read(id)["encounter"].is_empty() and review["allies"]==[ctrl.actor_id,ids["Ada"],ids["Ben"]] and review["participants"].size()==6,"No initiative before confirmation, suggested sides are reflected, and unknown IDs are discarded")
	expect(not ctrl.resolve_encounter_review(review["id"],{ids["Ada"]:"ally"}).get("ok",false),"A lineup with no enemy cannot start")
	await capture_outcome("fight-lineup")
	var screen: CanvasLayer=workspace.encounter_review_dialog
	var remove=screen.find_children("*","Button",true,false).filter(func(node): return node.get_meta("actor_id","")==ids["Ben"])
	if not expect(remove.size()==1,"Ben can be removed from Your Side"):
		return
	remove[0].pressed.emit()
	var add_ally=screen.find_child("AddAlly",true,false)
	for i in range(1,add_ally.item_count):
		if add_ally.get_item_metadata(i)==ids["Etta"]:
			add_ally.item_selected.emit(i)
			break
	var roll_new=screen.find_child("RollNewAlly",true,false)
	roll_new.pressed.emit()
	var drafts: Array=ctrl.active()["encounter_review"]["actors"].filter(func(row): return row.get("draft",false))
	if not expect(drafts.size()==1 and session.encounter_read(id)["encounter"].is_empty(),"Roll New drafts a local ally before initiative"):
		return
	for frame in range(4):
		await process_frame
	var ally_scroll=screen.find_child("AllyRoster",true,false) as ScrollContainer
	var enemy_scroll=screen.find_child("EnemyRoster",true,false) as ScrollContainer
	if not expect(is_instance_valid(ally_scroll) and is_instance_valid(enemy_scroll),"Each lineup side has a roster scroller"):
		return
	ally_scroll.scroll_vertical=1000
	enemy_scroll.scroll_vertical=1000
	expect(ally_scroll.scroll_vertical>0 and enemy_scroll.scroll_vertical==0,"The fourth ally scrolls and three opponents fit (ally offset %s, opponent offset %s)" % [ally_scroll.scroll_vertical,enemy_scroll.scroll_vertical])
	var rolled_name: String=drafts[0]["name"]
	var before = session.read(session.token(id),[SQL.stmt("SELECT id FROM actors WHERE json_extract(payload,'$.name')=?",[rolled_name])])
	expect(before.get("ok",false) and before["sets"][0].is_empty(),"Drafting does not create a campaign NPC")
	var calls=outbound.size()
	var confirm=screen.find_child("ConfirmLineup",true,false)
	expect(confirm.get_global_rect().end.y<=root.size.y and confirm.get_global_rect().end.x<=root.size.x,"Confirm is visible inside the viewport")
	confirm.pressed.emit()
	if not await pump("narrate"):
		return
	var encounter: Dictionary=session.encounter_read(id)["encounter"]
	expect(encounter["order"].size()==7 and ids["Ben"] not in encounter["order"] and ids["Etta"] in encounter["order"],"Initiative uses the edited lineup")
	expect(ids["Ada"] in encounter["allied_ids"] and ids["Etta"] in encounter["allied_ids"] and encounter["allied_ids"].size()==4,"Confirmed encounter sides persist")
	expect(outbound.size()==calls+1 and ctrl.inspect_dm_packet().get("combat_entry",false),"Confirmation goes straight to initiative and the Combat opening")
	expect(outbound.back()["prompt"].contains("stop before anyone acts"),"The actual opening brief stops at initiative")
	var saved = session.read(session.token(id),[SQL.stmt("SELECT id FROM actors WHERE json_extract(payload,'$.name')=?",[rolled_name])])
	expect(saved.get("ok",false) and saved["sets"][0].size()==1 and saved["sets"][0][0]["id"] in encounter["allied_ids"],"The confirmed draft gets one permanent NPC ID on the chosen side")
	for frame in range(8):
		await process_frame
	expect(workspace.combat_panel.get_parent().visible and workspace.combat_panel.find_child("EndCombatTurn",true,false)!=null,"Committed initiative switches the workspace to its Combat panel")
	await capture_outcome("active-combat")

	if not await return_prose("Both sides take their places.",{}):
		return
	var order: Array=encounter["order"]
	var player_index=order.find(ctrl.actor_id)
	for expected in order.slice(0,player_index):
		if not await exercise_lineup_npc(encounter["id"],expected,false):
			return
	if not await pump("idle"):
		return
	expect(ctrl.end_player_combat_turn().get("ok",false),"Pass to start a full multi-NPC initiative cycle")
	var sequence=order.slice(player_index+1)+order.slice(0,player_index)
	for i in range(sequence.size()):
		if not await exercise_lineup_npc(encounter["id"],sequence[i],i>0):
			return
	if not await pump("combat_return"):
		return
	expect(ctrl.inspect_dm_packet()["handoff_result"].get("actor_id")==sequence.back(),"The final NPC result is sent to the DM on return to the player")
	expect(outbound.back()["prompt"].contains("Stop and wait for their move"),"The final Combat brief hands control back to the player")
	if not await return_prose("The fight pauses at your turn.",{}) or not await pump("idle"):
		return
	expect(session.encounter_read(id)["encounter"]["active_actor_id"]==ctrl.actor_id,"All six NPCs finish in order before input returns")

func exercise_lineup_npc(encounter_id: String, expected: String, carry: bool) -> bool:
	if not await pump("narrate"):
		return false
	var packet: Dictionary=ctrl.inspect_dm_packet()
	if not expect(packet["combat"]["active_actor_id"]==expected and packet.get("automatic_combat",false),"Only the scheduled NPC can take this turn"):
		return false
	expect(outbound.back()["prompt"].contains("only the named active NPC's move and one action") and outbound.back()["prompt"].contains("wait for the table to resolve"),"Each NPC brief allows one action before resolution")
	if carry:
		expect(not packet.get("handoff_result",{}).is_empty() and outbound.back()["prompt"].contains("previous_npc_result"),"The previous NPC's verified result reaches the next NPC turn")
	return await combat_operation("The active combatant dashes toward the line.","encounter_action",{"encounter_id":encounter_id,"actor_id":expected,"action":"dash"})

func descriptive_combat_recovery(id: String,npc: String) -> void:
	var state = session.token(id)
	var actor_id = state["actor_id"]
	var prose = "Mara lunges at you with her mug. A fight has started between you and Mara."
	ctrl.emulate_missing_combat_sheet=true
	expect(ctrl.submit(pipeline_intent(id,"Come on then!")).get("ok",false),"Submit the original challenge")
	if not await pump("interpret"):
		return
	reply({})
	if not await pump("narrate") or not await return_prose(prose,{"operations":[{"kind":"encounter_start","args":{"participant_ids":[actor_id,npc]},"evidence":prose}]}):
		return
	for frame in range(60):
		await process_frame
		if ctrl.active().get("stage")=="retry":
			break
	if not expect(ctrl.status.contains("Participant Dexterity unavailable") and ctrl.active().has("narration_event_id") and ctrl.active().get("story_request",{}).get("kind")=="encounter_start","Original behavior saves the fight prose and leaves initiative uncommitted"):
		return
	var old_request = ctrl.active()["story_request"]["request_id"]
	var calls = outbound.size()
	ctrl.emulate_missing_combat_sheet=false
	if not expect(ctrl.retry().get("ok",false),"Retry the saved deferred encounter") or not await pump("narrate"):
		return
	var encounter: Dictionary = session.encounter_read(id).get("encounter",{})
	expect(encounter.get("order",[]).size()==2 and npc in encounter.get("order",[]),"Godot rolls initiative with the exact existing NPC ID")
	var rows = session.read(session.token(id),[SQL.stmt("SELECT catalog_id FROM actors WHERE id=?",[npc]),SQL.stmt("SELECT kind,count(*) AS total FROM gameplay_requests WHERE status='committed' AND kind IN ('actor_generate','encounter_start') GROUP BY kind ORDER BY kind")])
	if expect(rows.get("ok",false),"Read the committed upgrade and encounter"):
		expect(rows["sets"][0][0]["catalog_id"]=="commoner","Use the pinned Commoner baseline for the story-only NPC")
		expect(rows["sets"][1].size()==2 and rows["sets"][1].all(func(row): return int(row["total"])==1),"Exactly one actor upgrade and encounter commit")
	expect(not session.settlement(id,old_request).get("found",false),"The failed encounter request ID never commits")
	expect(ctrl.inspect_dm_packet().get("combat_entry",false) and outbound.size()==calls+1,"Retry reaches Combat opening without regenerating Adventure prose or translation")
	expect(ctrl.view["events"].filter(func(row): return row.get("text")==prose).size()==1,"Prior Adventure narration remains one committed entry")
	if not await return_prose("The fight begins.",{}):
		return
	if encounter.get("active_actor_id")!=actor_id:
		if not await pump("narrate") or not await return_prose("Mara holds back.",{}):
			return
	if not await pump("idle"):
		return
	for frame in range(4):
		await process_frame
	var end_turn=workspace.combat_panel.find_child("EndCombatTurn",true,false)
	if not expect(is_instance_valid(end_turn) and not end_turn.disabled,"Combat enables End Turn for the ready player"):
		return
	end_turn.pressed.emit()
	if not await pump("narrate"):
		return
	expect(session.encounter_read(id)["encounter"]["active_actor_id"]==npc,"End Turn advances directly to the NPC without a player translation")

func contextual_cartography_case(id: String,npc: String,opening_event: int) -> void:
	var state=session.token(id)
	var map_store=preload("res://world/world_store.gd").new()
	var map=map_store.map_view(id)
	if not expect(map.get("ok",false) and map["party_location"]["x"]==0 and map["party_location"]["y"]==0 and map["locations"].any(func(row): return row["name"]=="Oak Hollow" and row["x"]==0 and row["y"]==0),"Opening anchors the named surrounding village and inn"):
		return
	var hill_text="Lark Hill is a hill north of Oak Hollow."
	var source=session.source(state,opening_event)
	var saved=preload("res://world/geography_reconciler.gd").new().commit_opening_chart(state,opening_event,source["data"]["text"],map["locations"].map(func(row): return row["id"]),[chart_place("Lark Hill","hill","hill",hill_text)],{"hill":{"x":0,"y":1.5}})
	expect(saved,"Starting mapper facts commit against the saved opening")
	ctrl.refresh()
	var quote="Mara offers you the key for one gold piece."
	expect(ctrl.submit(pipeline_intent(id,"What do I owe?")).get("ok",false),"Ask for a price")
	if not await pump("interpret"):
		return
	reply({})
	if not await pump("narrate") or not await return_prose(quote,{}) or not await pump("idle"):
		return
	expect(ctrl.submit(pipeline_intent(id,"I settle up with her.")).get("ok",false),"Contextual acceptance")
	if not await pump("interpret"):
		return
	var earlier=ctrl.adapter.payload["recent_reference"]
	expect(earlier.any(func(row): return row["speaker"]=="dm" and row["text"]==quote),"Translator can resolve a current reference from both sides of an earlier turn")
	var payment={"kind":"currency_transfer","args":{"from_actor_id":state["actor_id"],"to_actor_id":npc,"coins":money(1)}}
	reply({"player_transfer":payment})
	if not await pump("narrate"):
		return
	expect(session.token(id)["actor"]["coins"]["gp"]==4,"Agreed payment settles before the DM sees it")
	var paid="Mara accepts the gold piece."
	payment["evidence"]=paid
	if not await return_prose(paid,{"operations":[payment]}) or not await pump("idle"):
		return
	var ledger=ctrl.registry.noncombat.read_owned(session.token(id),npc)
	expect(session.token(id)["actor"]["coins"]["gp"]==4 and ledger.get("actor",{}).get("coins",{}).get("gp")==1,"The existing descriptive NPC and player ledgers settle the single gold once")
	var wait_text="Five minutes pass without interruption."
	expect(ctrl.submit(pipeline_intent(id,"I give it five minutes.")).get("ok",false),"Wait intent")
	if not await pump("interpret"):
		return
	reply({})
	if not await pump("narrate"):
		return
	expect(not outbound.back()["prompt"].contains("Location briefing") and outbound.back()["prompt"].contains("Oak Inn"),"Routine Adventure turn uses the place name and recent context without replaying its briefing")
	if not await return_prose(wait_text,{"wait":{"seconds":300,"evidence":wait_text}}) or not await pump("idle"):
		return
	expect(session.token(id)["elapsed_seconds"]==300,"Godot advances a verified wait")
	var requested="I head for Alder Woods."
	var passage="The way to Alder Woods is clear. Alder Woods is a forest beyond the crossroads."
	expect(ctrl.submit(pipeline_intent(id,requested)).get("ok",false),"Uncharted destination accepted")
	if not await pump("interpret"):
		return
	reply({"destination":"Alder Woods"})
	if not await pump("narrate"):
		return
	expect(ctrl.inspect_dm_packet()["local_map"]["places"].any(func(row): return row["name"]=="Lark Hill" and row["y"]==1.5),"DM Local receives established coordinates")
	if not await return_prose(passage,{"map_focus":{"destination":"Alder Woods","evidence":passage}}) or not await pump("map"):
		return
	expect(ctrl.adapter.payload["current_text"]==passage and ctrl.adapter.payload["current_player_action"]==requested,"Mapper receives the current map evidence and action")
	var mapper = ctrl.adapter.transport
	var config: Dictionary = preload("res://systems/gemini.gd").request_payload(mapper.prompt,mapper.supplied_schema,4096,0.2,"",mapper.json_output)["generationConfig"]
	expect(config.get("responseMimeType")=="application/json" and not config.has("responseJsonSchema") and mapper.prompt.contains("geography_fields"),"Mapper uses JSON mode with geographic field guidance and no nested provider schema")
	reply({"facts":[chart_place("Alder Woods","forest","woods",passage)],"positions":[{"key":"woods","x":1.5,"y":0.5}],"terrain":[]})
	if not await pump("narrate"):
		return
	var arrival=ctrl.inspect_dm_packet().get("arrival_page",{})
	expect(outbound.back()["prompt"].contains("Location briefing") and outbound.back()["prompt"].contains("Alder Woods"),"Actual Adventure prompt includes the confirmed arrival update")
	expect(arrival.get("location",{}).get("name")=="Alder Woods" and session.token(id)["location_id"]!=state["location_id"],"Godot commits travel before the destination page is sent")
	if not await return_prose("You are at the edge of Alder Woods.",{}) or not await pump("idle"):
		return
	map=map_store.map_view(id)
	expect(map["party_location"]["name"]=="Alder Woods" and map["travel"].size()==1,"Visited destination, coordinates and travel survive fresh SQLite readback")
	var route=map["travel"][0]["route_id"] if not map["travel"].is_empty() else ""
	if not expect(not route.is_empty(),"Walking route was recorded"):
		return
	expect(ctrl.submit(pipeline_intent(id,"Let's go back to the inn.")).get("ok",false),"Return journey accepted")
	if not await pump("interpret"):
		return
	reply({"destination":"Oak Inn"})
	if not await pump("narrate"):
		return
	var return_clear="The way back to Oak Inn is clear."
	var travel={"kind":"travel","evidence":return_clear,"args":{"route_id":route,"destination_id":state["location_id"],"pace":"normal","fast_travel":false,"difficult":false}}
	if not await return_prose(return_clear,{"travel":travel}) or not await pump("narrate"):
		return
	var back=ctrl.inspect_dm_packet().get("arrival_page",{})
	expect(back.get("location",{}).get("name")=="Oak Inn" and back.get("people",[]).any(func(row): return row["name"]=="Mara"),"Returning restores the existing place and its residents")
	if not await return_prose("You are back at Oak Inn.",{}) or not await pump("idle"):
		return
	var assault="Elin, the guard, thrusts a spear at you."
	expect(ctrl.submit(pipeline_intent(id,"I step aside to let the guard pass.")).get("ok",false),"Current action before an NPC attack")
	if not await pump("interpret"):
		return
	reply({})
	if not await pump("narrate"):
		return
	var actor={"template_ids":["guard"],"existing_actor_id":null,"kind":"npc","name":"Elin","occupation":"guard","location_id":state["location_id"],"visibility":"player","sheet_visibility":"private","possessions":[{"definition_id":"spear","quantity":1,"equipped_slot":"main_hand","grip":"one_handed"}],"coins":null,"attitude":null}
	var hostile={"operations":[{"kind":"encounter_start","args":{"participant_ids":[state["actor_id"],"@0"]},"evidence":assault}],"discoveries":[{"kind":"actor_generate","args":actor,"evidence":assault}]}
	if not await return_prose(assault,hostile) or not await pump("narrate"):
		return
	expect(ctrl.inspect_dm_packet().get("combat_entry",false) and session.encounter_read(id).get("encounter",{}).get("order",[]).size()==2,"Newly established guard receives a canonical identity before initiative and Combat briefing")


func gemini_outage_case(id: String) -> void:
	var input = "I ask Mara how the old bridge was built."
	var request = pipeline_intent(id,input)
	var calls = outbound.size()
	expect(ctrl.submit(request).get("ok",false),"The turn is saved before Gemini is contacted")
	if not await pump("interpret"):
		return
	var outbound_identity = ctrl.inflight.duplicate()
	var first_prompt = ctrl.adapter.transport.prompt
	var first_serial = ctrl.adapter.serial
	var started = Time.get_ticks_msec()
	ctrl.adapter.transport.fail_http(404)
	for frame in range(4):
		await process_frame
	var timer: Timer = ctrl.adapter.deadline
	if not expect(not timer.is_stopped() and is_equal_approx(timer.wait_time,10.0) and ctrl.status.contains("10 seconds (1/3)"),"HTTP 404 schedules the same request in 10 seconds"):
		return
	while not is_instance_valid(ctrl.adapter.transport) and Time.get_ticks_msec()-started<20000:
		await process_frame
	var elapsed = Time.get_ticks_msec()-started
	print("Gemini HTTP 404 resend elapsed milliseconds: ",elapsed)
	expect(elapsed>=10000 and elapsed<20000,"The first resend observed the real ten-second interval")
	if not await pump("interpret",first_serial):
		return
	expect(ctrl.inflight==outbound_identity and ctrl.adapter.transport.prompt==first_prompt,"The resend keeps the original request and prompt")
	reply({})
	if not await pump("narrate"):
		return
	var prose = "Mara says the old bridge was built by the millwright."
	reply(prose)
	if not await pump("inbound"):
		return
	var inbound_identity = ctrl.inflight.duplicate()
	var inbound_prompt = ctrl.adapter.transport.prompt
	workspace.composer.text="A draft for the next turn."
	for index in range(4):
		var serial = ctrl.adapter.serial
		ctrl.adapter.transport.fail_http(503)
		for frame in range(4):
			await process_frame
		if index<3:
			if not expect(ctrl.inflight==inbound_identity and is_equal_approx(timer.wait_time,10.0) and not timer.is_stopped() and not workspace.provider_retry_button.visible,"HTTP 503 schedules a bounded retry while keeping the saved reply"):
				return
			ctrl.adapter.resend_at_msec=Time.get_ticks_msec()
			timer.start(0.01)
			if not await pump("inbound",serial):
				return
			expect(ctrl.adapter.transport.prompt==inbound_prompt,"Each inbound resend carries the same exact reply")
	if not expect(ctrl.active().get("stage")=="retry" and ctrl.inflight.is_empty() and timer.is_stopped() and workspace.status.text=="Gemini is unavailable. Try again." and workspace.provider_retry_button.visible,"After three failed resends the workspace offers Try again"):
		return
	expect(outbound.size()-calls==7 and not session.settlement(id,request["request_id"]).get("found",false),"Exhaustion never executes mechanics or sends another DM call")
	expect(workspace.turn_log_for_clipboard().contains("Provider resend scheduled") and workspace.turn_log_for_clipboard().contains("Gemini HTTP 503"),"The trace retains retry timing and technical details")
	workspace.provider_retry_button.pressed.emit()
	if not await pump("inbound"):
		return
	expect(ctrl.adapter.payload["text"]==prose and ctrl.inflight!=inbound_identity,"Try again resumes from the saved DM reply")
	reply({})
	if not await pump("idle"):
		return
	expect(not workspace.provider_retry_button.visible and workspace.composer.text=="A draft for the next turn.","Recovery preserves draft text and hides Try again")
	expect(outbound.slice(calls).filter(func(row): return row["stage"]=="narrate").size()==1 and ctrl.view["events"].filter(func(row): return row.get("text")==prose).size()==1,"Recovery never regenerates or duplicates the DM narration")

func workspace_fit_case() -> void:
	root.size=Vector2i(1268,716)
	workspace.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for frame in range(4):
		await process_frame
	var narrower = workspace.get_viewport_rect().size.x
	expect(workspace.right_panel.get_global_rect().end.x<=narrower,"Right workspace fits the compact playtest width")
	var controls = workspace.dice_type.get_parent().get_children()
	expect(controls[0].size.x>=controls[0].custom_minimum_size.x and controls[3].size.x>=53 and controls[4].size.x>=68,"Dice label, Roll button, and result retain room for their text")
	expect(workspace.location_label.get_global_rect().end.x<narrower,"Campaign location text is inset from the top frame")
	var slots = workspace.left_body.find_children("*","Label",true,false).filter(func(node): return node.text=="Spell slots")
	expect(slots.size()==1 and slots[0].get_parent().get_parent().get_theme_stylebox("panel").get_margin(SIDE_LEFT)>=7,"Spell slot caption clears its frame")
	var cards = workspace.party_body.get_child(1)
	var player_card = cards.get_child(0).get_child(0)
	expect(player_card.get_child(0).stretch_mode==TextureRect.STRETCH_KEEP_ASPECT_CENTERED and player_card.get_child(1).max_lines_visible==2,"Party portrait fits and the name can wrap")
	for item in workspace.inventory_cells.values():
		expect(item.get_theme_stylebox("normal").get_margin(SIDE_LEFT)>=10,"Inventory captions clear the sloped border")
	await capture_outcome("workspace-fit")
	workspace.show_equipped_weapons()
	var parent_dialog = workspace.get_child(-1)
	var main_hand = parent_dialog.find_children("*","Button",true,false).filter(func(node): return node.text=="Main Hand")
	if not expect(main_hand.size()==1 and parent_dialog.visible,"Equipped weapons opens with the main-hand choice"):
		return
	main_hand[0].pressed.emit()
	var slot_dialog = workspace.get_child(-1)
	expect(not parent_dialog.visible and slot_dialog!=parent_dialog and slot_dialog.visible,"Slot dialog takes over after the original exclusive window is hidden")
	slot_dialog.hide()
	slot_dialog.queue_free()

func transport_retry_case(id: String) -> void:
	var before = SQL.metrics()["calls"]
	expect(ctrl.reload(),"Independent bounded journal read")
	var journal_reads = SQL.metrics()["calls"]-before
	before=SQL.metrics()["calls"]
	ctrl.advance()
	expect(SQL.metrics()["calls"]-before==journal_reads,"Idle tick reads the journal once")
	var intent = pipeline_intent(id,"hello")
	expect(ctrl.submit(intent).get("ok",false),"Submit hello")
	if not await pump("interpret"):
		return
	reply({})
	if not await pump("narrate"):
		return
	var initial = ctrl.inspect_dm_packet()
	ctrl.adapter.transport.completed.emit(false,"Gemini HTTP 400. Fixture transport rejection.")
	for _i in range(40):
		await process_frame
		if ctrl.active().get("stage")=="retry":
			break
	if not expect(ctrl.active().get("stage")=="retry" and not session.settlement(id,intent["request_id"]).get("found",false),"Transport failure holds hello before mechanics"):
		return
	expect(ctrl.retry().get("ok",false),"Retry uncommitted narration")
	if not await pump("narrate"):
		return
	var retry_packet = ctrl.inspect_dm_packet()
	expect(outbound.size()==3 and retry_packet["player_text"]=="hello" and retry_packet["outbound"]["attempt_id"]!=initial["outbound"]["attempt_id"],"Retry refreshes attempt without translating or settling twice")
	var state = session.token(id)
	var bumped = SQL.run(session.path(id),[SQL.stmt("UPDATE world_state SET revision=revision+1 WHERE campaign_id=?",[id])])
	expect(bumped.get("ok",false),"Simulate intervening canonical revision")
	expect(ctrl.retry().get("ok",false),"Revise only the unresolved lookup context")
	if not await pump("interpret"):
		return
	expect(ctrl.adapter.payload["intent"]["args"]["text"]=="hello" and ctrl.inflight["revision"]==state["revision"]+1,"Stale unresolved retry rereads facts at live revision")
	reply({})
	if not await pump("narrate"):
		return
	reply({"text":"The innkeeper says hello."})
	if not await pump("idle"):
		return
	expect(session.settlement(id,intent["request_id"]).get("status")=="committed" and outbound.size()==5,"Recovered original request commits once")

func dm_stall_case(id: String) -> void:
	var reads = SQL.metrics()["calls"]
	ctrl.refresh_confirmed(true)
	expect(SQL.metrics()["calls"]==reads,"Journal-only refresh uses the confirmed projection without starting SQLite")
	var intent = pipeline_intent(id,"Hello, Mara.")
	expect(ctrl.submit(intent).get("ok",false),"Save the player's hello")
	if not await pump("interpret"):
		return
	reply({})
	if not await pump("narrate"):
		return
	var old_attempt = ctrl.adapter.serial
	expect(not ctrl.adapter.deadline.is_stopped(),"Provider wait has a watchdog")
	ctrl.adapter.deadline.start(0.02)
	for _i in range(60):
		await process_frame
		if ctrl.active().get("stage")=="retry":
			break
	if not expect(ctrl.active().get("stage")=="retry" and ctrl.inflight.is_empty() and ctrl.status.contains("timed out"),"A silent transport clears waiting and offers Retry"):
		return
	ctrl.adapter.received(old_attempt,Time.get_ticks_msec(),true,"{\"text\":\"Late reply.\"}")
	expect(not session.settlement(id,intent["request_id"]).get("found",false),"Timeout and late callback cannot settle the saved action")
	expect(ctrl.retry().get("ok",false),"Retry the original turn")
	if not await pump("narrate"):
		return
	var bump = SQL.run(session.path(id),[SQL.stmt("UPDATE world_state SET revision=revision+1 WHERE campaign_id=?",[id])])
	expect(bump.get("ok",false),"Simulate a changed campaign revision during the request")
	reply({"text":"A stale reply."})
	for _i in range(40):
		await process_frame
		if ctrl.active().get("stage")=="retry":
			break
	if not expect(ctrl.active().get("stage")=="retry" and ctrl.inflight.is_empty() and ADAPTER.latest_boundary_line.contains("reply_not_applied"),"Rejected current reply clears waiting without opening another request"):
		return
	expect(ctrl.retry().get("ok",false),"Recover the saved action against the new revision")
	if not await pump("interpret"):
		return
	reply({})
	if not await pump("narrate"):
		return
	var composer = workspace.composer
	var narration = "Mara looks up. ‘Hello there.’"
	reply({"text":narration})
	var displayed_before_deferred_work = false
	for _i in range(60):
		await process_frame
		if workspace.log_list.find_children("*","Label",true,false).any(func(label): return label.text==narration):
			displayed_before_deferred_work=ctrl.active().get("stage")=="post_story"
			break
	expect(displayed_before_deferred_work,"Saved DM prose appears in the current window before deferred work")
	expect(workspace.composer==composer,"A chat-only reply updates the transcript without rebuilding the whole workspace")
	if not await pump("idle"):
		return
	expect(session.settlement(id,intent["request_id"]).get("status")=="committed" and outbound.size()==5,"Original input settles once after timeout and stale response")
	var second = pipeline_intent(id,"I say hello again.")
	expect(ctrl.submit(second).get("ok",false),"Save the next turn before simulating a cursor update failure")
	if not await pump("interpret"):
		return
	reply({})
	if not await pump("narrate"):
		return
	ctrl.fail_narration_cursor=true
	var saved_prose = "Mara laughs. ‘Hello again.’"
	reply({"text":saved_prose})
	for _i in range(60):
		await process_frame
		if workspace.log_list.find_children("*","Label",true,false).any(func(label): return label.text==saved_prose):
			break
	expect(ctrl.active().get("stage")=="reconcile" and workspace.status.text.contains("Recover") and workspace.log_list.find_children("*","Label",true,false).any(func(label): return label.text==saved_prose),"A failed cursor update still displays authoritative committed prose and recovery status")
	expect(ctrl.retry().get("ok",false),"Retry recovers the saved reply's journal cursor")
	if not await pump("idle"):
		return
	expect(outbound.size()==7 and session.settlement(id,second["request_id"]).get("status")=="committed" and workspace.log_list.find_children("*","Label",true,false).filter(func(label): return label.text==saved_prose).size()==1,"Recovering the saved reply avoids another Gemini call or duplicate narration")

func chat_recovery_case(id: String) -> void:
	var calls = outbound.size()
	var initial = session.token(id)
	workspace.composer.text="A request that the provider will fail."
	workspace.submit_chat()
	if not await pump("interpret"):
		return
	reply("Malformed provider text")
	for _i in range(40):
		await process_frame
		if ctrl.active().get("stage")=="retry":
			break
	if not expect(ctrl.active().get("stage")=="retry","Failed request is waiting for recovery"):
		return
	workspace.composer.text="hello"
	workspace.submit_chat()
	await process_frame
	expect(ctrl.data["work"]["queued"].get("intent",{}).get("args",{}).get("text")=="hello","Hello is durably queued while previous request needs recovery")
	workspace.composer.text="keep this unsent draft"
	workspace.submit_chat()
	expect(workspace.get_node_or_null("TurnProcessing")!=null and workspace.status.text.contains("queued"),"A blocked Enter explains the queue and opens recovery")
	expect(workspace.composer.text=="keep this unsent draft" and outbound.size()==calls+1,"Blocked chat keeps the draft and sends no request")
	expect(ctrl.cancel().get("ok",false),"Cancel only the uncommitted failed turn")
	await process_frame
	expect(session.token(id)["revision"]==initial["revision"] and ctrl.view["interaction_extension"]["queue_wait"],"Cancel preserves saved hello without mutating the game")
	expect(ctrl.retry().get("ok",false),"Retry resumes the existing queue when no active turn remains")
	if not await pump("interpret"):
		return
	expect(ctrl.adapter.payload["intent"]["args"]["text"]=="hello","Recovered hello keeps exact input")
	reply({})
	if not await pump("narrate"):
		return
	expect(ctrl.inspect_dm_packet().get("player_text")=="hello","The DM receives the exact hello")
	reply({"text":"The innkeeper looks up. Hello, traveler."})
	if not await pump("idle"):
		return
	expect(outbound.size()==calls+3 and workspace.can_intent("chat"),"Hello completes with two calls and the composer accepts more input")

func provider_format_case(id: String) -> void:
	var inputs = ["Hello.","I look around.","What can I see?","I ask the innkeeper about the town.","I sit down and have a conversation."]
	for index in range(inputs.size()):
		var intent = pipeline_intent(id,inputs[index])
		var calls = outbound.size()
		expect(ctrl.submit(intent).get("ok",false),"Natural input submitted")
		if not await pump("interpret"):
			return
		var schema: Dictionary = ctrl.adapter.transport.supplied_schema
		expect(schema["properties"].has("items") and schema.get("required",[]).is_empty(),"Translator transport schema accepts empty lookup object")
		reply({})
		if not await pump("narrate"):
			return
		var packet = ctrl.inspect_dm_packet()
		var attempt = ctrl.inflight.duplicate(true)
		expect(packet.get("player_text")==inputs[index] and packet["outbound"]["sha256"]==outbound.back()["prompt"].sha256_text() and packet["outbound"]["attempt_id"]==attempt["attempt_id"],"Exact command, prompt hash and attempt survive to DM")
		var dm_schema: Dictionary = ctrl.adapter.transport.supplied_schema
		var forms = dm_schema.get("anyOf",[])
		if not expect(dm_schema.get("type")=="object" and forms.size()==4,"DM provider exposes independent prose, check, mechanics and lookup forms"):
			return
		expect(forms[0]["required"]==["text"] and forms[0]["properties"]["geography"]=={"type":"object"} and not forms[0]["properties"].has("check"),"Narration form has only prose fields and shallow world proposals")
		expect(forms[1]["required"]==["check"] and forms[1]["properties"].has("branches") and forms[2]["required"]==["mechanics"] and forms[3]["required"]==["lookup"] and forms.all(func(form): return not form["additionalProperties"]),"Checks and operations are mutually exclusive with prose")
		var text = "The innkeeper turns toward the table."
		var response = {"text":text}
		if index==0:
			# Reproduce the key and type shape from the v0.0.32 Windows log.
			response.merge({"check":{},"branches":{},"mechanics":{},"geography":{},"story":[],"discoveries":[],"recap":"","requires_world_update":false})
		if index==1:
			response.merge({"geography":{"facts":[{"kind":"unsupported"}]},"story":[{}],"discoveries":[{}]})
		if index==2:
			response=combined(text)
		reply(response)
		if not await pump("idle"):
			return
		var settled = session.settlement(id,intent["request_id"])
		var token = session.token(id)
		var source = session.source(token,settled.get("event_id"))
		expect(settled.get("status")=="committed" and source.get("data",{}).get("text")==text and outbound.size()-calls==2,"Prose commits in two calls with or without optional world data")
		expect(settled.get("request",{}).get("kind")=="observe","Prose and empty placeholders authorize only the existing observation")
		expect(not ctrl.receive(attempt,response).get("ok",false) and session.token(id)["revision"]==token["revision"],"Duplicate response cannot mutate settled turn")
	var mixed = pipeline_intent(id,"I say hello again.")
	expect(ctrl.submit(mixed).get("ok",false),"Mixed response test submitted")
	if not await pump("interpret"):
		return
	reply({})
	if not await pump("narrate"):
		return
	var unchanged = session.token(id)
	reply({"text":"The innkeeper says hello.","check":{"ability":"int","skill":null,"difficulty":"easy"}})
	for _i in range(40):
		await process_frame
		if ctrl.active().get("stage")=="retry":
			break
	expect(ctrl.active().get("stage")=="retry" and ctrl.status.contains("combined narration and mechanics") and session.token(id)["revision"]==unchanged["revision"] and not session.settlement(id,mixed["request_id"]).get("found",false),"A populated mechanical field beside prose leaves the turn uncommitted")
	if not expect(ctrl.cancel().get("ok",false),"Uncommitted mixed reply can be canceled"):
		return
	var incomplete = pipeline_intent(id,"Is anyone else here?")
	expect(ctrl.submit(incomplete).get("ok",false),"Narration format diagnostic test submitted")
	if not await pump("interpret"):
		return
	reply({})
	if not await pump("narrate"):
		return
	var before_format = session.token(id)
	reply({"recap":"fixture private recap","requires_world_update":"false","fixture private unexpected key":"fixture private value"})
	for _i in range(40):
		await process_frame
		if ctrl.active().get("stage")=="retry":
			break
	var log_line = ADAPTER.latest_boundary_line
	var diagnostic = JSON.parse_string(log_line.trim_prefix("SEMANTIC_BOUNDARY "))
	expect(diagnostic is Dictionary and diagnostic.get("validation",{}).get("problems")==["missing narration text","world-update flag has the wrong type","unexpected reply fields"] and not log_line.contains("fixture private"),"Missing text, malformed flag and unexpected fields are diagnosed without copying private keys or values")
	expect(ctrl.active().get("stage")=="retry" and ctrl.status.contains("missing narration text") and session.token(id)["revision"]==before_format["revision"],"Invalid reply shows a specific cause and leaves the saved turn uncommitted")
	if not expect(ctrl.cancel().get("ok",false),"Invalid narration reply can be canceled"):
		return
	var guarded = pipeline_intent(id,"I ask whether the road is open.")
	expect(ctrl.submit(guarded).get("ok",false),"Consequential response test submitted")
	if not await pump("interpret"):
		return
	reply({})
	if not await pump("narrate"):
		return
	var before = session.token(id)
	reply({"text":"The party is in another town.","requires_world_update":true,"geography":{}})
	for _i in range(40):
		await process_frame
		if ctrl.active().get("stage")=="retry":
			break
	expect(ctrl.active().get("stage")=="retry" and session.token(id)["revision"]==before["revision"],"Invalid consequential proposal holds before any commit")

func typed_invite_case(id: String,mara: String) -> void:
	var original = "  Mara, would you come along with me?  "
	var before = session.token(id)
	var calls = outbound.size()
	workspace.composer.text=original
	workspace.submit_chat()
	if not await pump("interpret"):
		return
	reply({"world":["Mara"]})
	if not await pump("narrate"):
		return
	var packet = ctrl.inspect_dm_packet()
	expect(packet.get("player_text")==original and packet.get("lookup_facts",[])[0]["actors"].any(func(row): return row["actor_id"]==mara),"Typed invitation reaches DM with exact command and visible NPC")
	expect(outbound.size()-calls==2 and outbound.back()["stage"]=="narrate","Paraphrased invitation uses translation and narration")
	reply(combined("Mara smiles. ‘Thanks, but I’m staying here tonight.’"))
	if not await pump("idle"):
		return
	var after = session.token(id)
	var rows = SQL.run(session.path(id),[SQL.stmt("SELECT actor_id FROM party_members WHERE actor_id=? AND status='member'",[mara])],true)
	expect(after["actor"]==before["actor"] and rows.get("ok",false) and rows["results"][0].is_empty(),"Invitation settles without changing the actor or roster")
	expect(outbound.size()-calls==2,"No extra provider call after NPC responds")

func conditional_check_case(id: String) -> void:
	var intent = pipeline_intent(id,"I try to work out what the inn's carved emblem represents.")
	var start = outbound.size()
	expect(ctrl.submit(intent).get("ok",false),"Conditional check accepted")
	if not await pump("interpret"):
		return
	reply({})
	if not await pump("narrate"):
		return
	ctrl.pause_reconcile=true
	var check = {"ability":"int","skill":null,"difficulty":"nearly_impossible"}
	var branches = {"success":"The pattern clicks into place.","failure":"The pattern remains puzzling."}
	reply({"check":check,"branches":branches})
	for _i in range(60):
		await process_frame
		if ctrl.active().get("stage")=="reconcile":
			break
	if not expect(ctrl.active().get("stage")=="reconcile","Selected branch staged from durable roll"):
		return
	var pending = session.settlement(id,intent["request_id"])
	var stored = ctrl.registry.resolver.store.receipt_by_id(id,pending["logical_turn_id"])
	if not expect(stored.get("found",false) and stored["receipt"]["rolls"].size()==1,"One durable roll"):
		return
	var chosen = stored["receipt"]["results"][0]["outcome"]
	expect(ctrl.active()["candidate"]["text"]==branches[chosen] and outbound.size()-start==2,"Verified check selects the matching prose in two calls")
	ctrl.close_session()
	workspace.queue_free()
	ctrl.queue_free()
	await process_frame
	if not bind(id) or not await pump("idle"):
		return
	var after = ctrl.registry.resolver.store.receipt_by_id(id,pending["logical_turn_id"])
	expect(after["receipt"]==stored["receipt"] and outbound.size()-start==2,"Reopening preserves the roll and uses no extra provider call")
	var settled = session.settlement(id,intent["request_id"])
	var event = session.source(session.token(id),settled["event_id"])
	expect(event.get("data",{}).get("text")==branches[chosen],"Only the chosen branch enters narration history")

	intent=pipeline_intent(id,"I try to remember who designed the emblem.")
	start=outbound.size()
	expect(ctrl.submit(intent).get("ok",false),"Check-only request accepted")
	if not await pump("interpret"):
		return
	reply({})
	if not await pump("narrate"):
		return
	var serial = ctrl.adapter.serial
	reply({"check":check})
	if not await pump("narrate",serial):
		return
	var packet = ctrl.inspect_dm_packet()
	expect(packet.get("receipt",{}).get("rolls",[]).size()==1 and outbound.size()-start==3,"Check-only path returns the verified roll to a third call")
	reply(combined("The carving offers no clear answer."))
	await pump("idle")

func dm_first_case(id: String) -> void:
	var before = session.token(id)
	var command = "I cast Mage Hand and use it to carry my knife and cut the rope."
	var request = pipeline_intent(id,command)
	var calls = outbound.size()
	expect(ctrl.submit(request).get("ok",false),"Unstructured spell command accepted")
	if not await pump("interpret"):
		return
	expect(not ctrl.adapter.payload.has("catalogue") and ctrl.adapter.payload["intent"]["args"]["text"]==command,"Translator receives exact command without action catalogue")
	reply({"spells":["Mage Hand"],"items":["knife"],"required_spells":["Mage Hand"],"required_items":["knife"]})
	if not await pump("idle"):
		return
	expect(outbound.size()==calls+1 and ctrl.status.contains("knife") and session.token(id)["revision"]==before["revision"],"Missing item locally rejected without DM")
	var missing_spell = pipeline_intent(id,"I cast Mage Hand.")
	calls=outbound.size()
	expect(ctrl.submit(missing_spell).get("ok",false),"Unavailable spell submitted")
	if not await pump("interpret"):
		return
	reply({"spells":["Mage Hand"],"required_spells":["Mage Hand"]})
	if not await pump("idle"):
		return
	expect(outbound.size()==calls+1 and ctrl.status.contains("Mage Hand"),"Unavailable spell denied locally")
	var talk = pipeline_intent(id,"  What if I could cast Mage Hand?  ")
	calls=outbound.size()
	expect(ctrl.submit(talk).get("ok",false),"Hypothetical accepted")
	if not await pump("interpret"):
		return
	reply({"spells":["Mage Hand"]})
	if not await pump("narrate"):
		return
	var packet = ctrl.inspect_dm_packet()
	if not expect(not packet.is_empty() and packet["unresolved_intent"],"DM receives the unresolved packet"):
		return
	expect(packet["character"]["combat"] == ctrl.committed_view["actor"]["combat"], "DM and HUD share confirmed actor combat values")
	expect(packet["character"]["owned_instances"] == ctrl.committed_view["interaction_extension"]["inventory_instances"].slice(0,64), "DM exports the workspace inventory")
	expect(packet["player_text"]==talk["args"]["text"] and not packet.has("receipt") and session.token(id)["revision"]==before["revision"],"Exact command reaches DM before mechanics")
	expect(packet["lookup_facts"][0]["records"][0]["index"]=="mage-hand" and not packet["lookup_facts"][0]["access"]["slot_required"],"Pinned Mage Hand cantrip has no slot requirement")
	expect(packet["outbound"]["sha256"]==outbound.back()["prompt"].sha256_text(),"DM prompt hash exact")
	reply(combined("Mara smiles at the idea."))
	if not await pump("idle"):
		return
	expect(outbound.size()==calls+2 and session.token(id)["actor"]==before["actor"],"Hypothetical settles with no mechanics or extra calls")
	var ration: Dictionary = {}
	for item in ctrl.view["interaction_extension"]["inventory_instances"]:
		if item["definition_id"]=="rations-1-day":
			ration=item
	if not expect(not ration.is_empty(),"Ration available"):
		return
	var use = pipeline_intent(id,"I eat my "+ration["name"])
	calls=outbound.size()
	expect(ctrl.submit(use).get("ok",false),"Item action accepted")
	if not await pump("interpret"):
		return
	reply({"items":[ration["name"]],"required_items":[ration["name"]]})
	if not await pump("narrate"):
		return
	var serial = ctrl.adapter.serial
	reply({"mechanics":{"kind":"item_use","args":{"instance_id":ration["instance_id"],"quantity":1,"target_id":before["actor_id"]}}})
	if not await pump("narrate",serial):
		return
	packet=ctrl.inspect_dm_packet()
	expect(packet.get("settlement",{}).get("result",{}).get("consumed")==1 and outbound.size()==calls+3,"DM receives actual item settlement")
	reply(combined("The ration tastes of dried grain."))
	if not await pump("idle"):
		return
	expect(session.settlement(id,use["request_id"]).get("result",{}).get("consumed")==1,"One durable consumption")
	var cast = pipeline_intent(id,"I cast Cure Wounds on myself.")
	var spell = {"spell_id":"cure-wounds","source":"prepared","slot_level":1,"target_id":before["actor_id"]}
	calls=outbound.size()
	var prior_spent = session.token(id)["actor"]["spellcasting"]["slots"]["1"]["spent"]
	expect(ctrl.submit(cast).get("ok",false),"Leveled cast submitted")
	if not await pump("interpret"):
		return
	reply({"spells":["Cure Wounds"],"required_spells":["Cure Wounds"]})
	if not await pump("narrate"):
		return
	expect(session.token(id)["actor"]["spellcasting"]["slots"]["1"]["spent"]==prior_spent,"Spell lookup does not debit a slot")
	serial=ctrl.adapter.serial
	reply({"mechanics":{"kind":"spell_cast","args":spell}})
	if not await pump("narrate",serial):
		return
	var leased = ctrl.inspect_dm_packet()
	var settled = session.settlement(id,cast["request_id"])
	expect(leased.get("settlement",{}).get("result",{}).get("rolls",[]).size()==1 and settled["result"]["slot_spent"]==prior_spent+1 and outbound.size()==calls+3,"Leveled cast produces a local roll and one debit")
	ctrl.close_session()
	workspace.queue_free()
	ctrl.queue_free()
	await process_frame
	if not bind(id) or not await pump("narrate"):
		return
	expect(session.settlement(id,cast["request_id"])==settled and ctrl.inspect_dm_packet().get("settlement",{}).get("result",{})==settled["result"],"Recovered cast preserves receipt, roll and slot debit")
	reply(combined("The healing magic settles."))
	if not await pump("idle"):
		return
	await pipeline_inscription_case(id)


# Focused v0.0.30 mode. The legacy suite includes older provider contracts.
func context_pipeline_case(id: String,mara: String,shield: String) -> void:
	var legacy_rules = ctrl.context_builder.rules({"settlement":{"result":{"rule_refs":["movement"]}},"selected_context":[],"situational_context":{}},"equip")
	expect(legacy_rules.get("ok",false) and legacy_rules["records"].any(func(row): return row["id"]=="movement"),"Legacy equipment settlement rule string still resolves")
	var state = session.token(id)
	var original = "  I ask Mara about the Oak Inn.  "
	var intent = {"schema_version":"1","campaign_id":id,"actor_id":state["actor_id"],"request_id":session.make_id(),"expected_revision":state["revision"],"kind":"chat","args":{"text":original}}
	var counter = ctrl.context_builder.memory_reads
	var scene_counter = ctrl.scene_reads
	var calls = outbound.size()
	expect(ctrl.submit(intent).get("ok",false),"Exact command accepted")
	if not await pump("interpret"):
		return
	var input = ctrl.adapter.payload
	expect(input["intent"]["args"]["text"]==original and input["revision"]==state["revision"],"Exact command and revision reach interpreter")
	expect(input["references"]["npcs"].any(func(npc): return npc["id"]==mara) and input["references"]["inventory"].any(func(item): return item["instance_id"]==shield) and input["references"]["locations"].any(func(place): return place["id"]==state["location_id"]),"Public NPC, location and owned item IDs included")
	expect(not input.has("rules") and not input.has("character") and not input.has("story") and not input.has("recent_moves") and not input.has("scene"),"Comprehensive fields excluded")
	expect(ctrl.context_builder.memory_reads==counter and ctrl.scene_reads==scene_counter,"No DM context reads before first response")
	var lookups = [
		{"kind":"rule_record","args":{"category":"spells","id":"cure-wounds"},"limit":1},
		{"kind":"rule_record","args":{"category":"skills","id":"persuasion"},"limit":1},
		{"kind":"actors","args":{"location_id":state["location_id"]},"limit":4}
	]
	var envelope = {"kind":"conversation","args":{"text":original},"queries":lookups}
	var stale = ctrl.inflight.duplicate(true)
	stale["revision"]+=1
	expect(not ctrl.receive_interpreter_envelope(stale,envelope).get("ok",false),"Stale envelope rejected")
	reply(envelope)
	if not await pump("narrate"):
		return
	var packet = ctrl.inspect_dm_packet()
	if not expect(not packet.is_empty(),"Completed packet inspectable during dispatch"):
		return
	var outbound_prompt: String = outbound.back()["prompt"]
	expect(packet["player_text"]==original and packet["binding"]["intent_request_id"]==intent["request_id"],"DM original input and intent binding")
	expect(packet["outbound"]["prompt"]==outbound_prompt and packet["outbound"]["sha256"]==outbound_prompt.sha256_text(),"Inspected instructions and outbound prompt are identical")
	expect(outbound_prompt.contains(NARRATOR.load_prompt()) and outbound_prompt.contains("WORLD UPDATE SCHEMA"),"Existing DM instructions and response contract")
	expect(packet["selected_context"].size()==lookups.size() and outbound_prompt.contains("cure-wounds") and outbound_prompt.contains("persuasion"),"All requested lookup records reach DM")
	expect(packet["rules"].any(func(row): return row["id"]=="time"),"Engine attaches mandatory omitted time rule")
	expect(outbound.size()-calls==2 and outbound[calls]["stage"]=="interpret" and outbound[calls+1]["stage"]=="narrate","Exactly one interpreter and one narration transport call")
	reply(combined("Mara nods quietly."))
	if not await pump("idle"):
		return
	expect(ctrl.inspect_dm_packet().is_empty(),"Settled packet is unavailable as an active attempt")

	for case in [
		{"response":{"status":"clarification","message":"Which item?"},"stage":"clarification"},
		{"response":{"kind":"conversation","args":{"text":"Invented"},"queries":[{"kind":"unknown","args":{},"limit":1}]},"stage":"clarification"},
		{"response":{"kind":"equip","args":{"instance_id":shield,"slot":"ring","grip":"worn"},"queries":[]},"stage":"idle"}
	]:
		var before = session.token(id)
		var attempt = intent.duplicate(true)
		attempt["expected_revision"]=before["revision"]
		attempt["request_id"]=session.make_id()
		calls=outbound.size()
		expect(ctrl.submit(attempt).get("ok",false),"Negative route submitted")
		if not await pump("interpret"):
			return
		reply(case["response"])
		for _i in range(30):
			await process_frame
			if ctrl.active().get("stage","idle")==case["stage"]:
				break
		expect(ctrl.active().get("stage","idle")==case["stage"] and outbound.size()-calls==1 and session.token(id)["revision"]==before["revision"],"Ambiguous, invalid or illegal response does not reach DM or mutate state")
		if not ctrl.active().is_empty():
			expect(ctrl.cancel().get("ok",false),"Cancel unresolved negative test")
			if not await pump("idle"):
				return

	# First action settles, second action starts from the new revision. Reopen
	# in the middle to exercise durable receipt and selected query recovery.
	var sequence = pipeline_intent(id,"I ask Mara about the inn and eat a ration.")
	var ration = ""
	for item in ctrl.view["interaction_extension"]["inventory_instances"]:
		if item["definition_id"]=="rations-1-day":
			ration=item["instance_id"]
	if not expect(not ration.is_empty(),"Ration fixture available"):
		return
	var sequence_calls = outbound.size()
	expect(ctrl.submit(sequence).get("ok",false),"Dependent sequence accepted")
	if not await pump("interpret"):
		return
	reply({"steps":[{"kind":"conversation","args":{"text":"Ask"}},{"kind":"item_use","args":{"instance_id":ration,"quantity":1,"target_id":state["actor_id"]}}],"queries":[lookups[0],{"kind":"item_definition","args":{"definition_id":"rations-1-day"},"limit":1}]})
	if not await pump("narrate"):
		return
	var serial = ctrl.adapter.serial
	reply(combined("Mara gestures toward the hearth."))
	if not await pump("narrate",serial):
		return
	var later = ctrl.inspect_dm_packet()
	if not expect(not later.is_empty() and later["recent_outcomes"].size()==1,"Dependent packet contains one verified predecessor"):
		return
	expect(later["recent_outcomes"][0].has("receipt") and later["selected_context"][0]["revision"]==sequence["expected_revision"],"Earlier receipt and historical enquiry revision retained")
	expect(later.get("settlement",{}).get("result",{}).get("consumed")==1 and later["selected_context"].size()==2 and later["rules"].any(func(row): return row["category"]=="equipment" and row["id"]=="rations-1-day"),"Ration settlement, requested item lookup and pinned item rule reach DM")
	expect(outbound.size()-sequence_calls==3,"Two dependent turns share one interpreter call")
	var before_restart = session.token(id)
	ctrl.close_session()
	workspace.queue_free()
	ctrl.queue_free()
	await process_frame
	if not bind(id) or not await pump("narrate"):
		return
	var rebuilt = ctrl.inspect_dm_packet()
	expect(not rebuilt.is_empty() and rebuilt["binding"]==later["binding"] and session.token(id)["revision"]==before_restart["revision"],"Interrupted narration rebuilds packet from same committed turn")
	expect(outbound.size()-sequence_calls==4 and outbound.back()["stage"]=="narrate","Restart retries narration only")
	reply(combined("The ration tastes of dried grain."))
	if not await pump("idle"):
		return
	await pipeline_inscription_case(id)

func pipeline_intent(id: String,text: String) -> Dictionary:
	var state = session.token(id)
	return {"schema_version":"1","campaign_id":id,"actor_id":state["actor_id"],"request_id":session.make_id(),"expected_revision":state["revision"],"kind":"chat","args":{"text":text}}

func pipeline_inscription_case(id: String) -> void:
	# Insert an owned custom definition and its existing inventory mirror in
	# the disposable fixture. The production inspection transaction stays real.
	var state = session.token(id)
	var actor = state["actor_id"]
	var definition = "custom-pipeline-token"
	var instance = session.make_id()
	var event = state["turn"]
	var seeds = SQL.run(session.path(id),[
		SQL.stmt("INSERT INTO events(turn,game_time,kind,payload) VALUES(?,?,'gameplay_change',?)",[event,"Unspecified",JSON.stringify({"text":"A fixture token is present.","visibility":"player"})]),
		SQL.stmt("INSERT INTO item_definitions(id,origin,name,unit_weight_lb,attributes,source_event_id) VALUES(?,'custom','Amber Token',0,?,last_insert_rowid())",[definition,JSON.stringify({"name":"Amber Token","category":"object","description":"A polished amber token."})]),
		SQL.stmt("INSERT INTO item_instances(id,definition_id,actor_id,quantity,condition,attunement,provenance) VALUES(?,?,?,1,'intact','not_required','{}')",[instance,definition,actor]),
		SQL.stmt("INSERT INTO inventory(actor_id,item_id,quantity,payload) VALUES(?,?,1,?)",[actor,definition,JSON.stringify({"item_id":definition,"quantity":1,"equipped":false})]),
		SQL.stmt("UPDATE world_state SET revision=revision+1 WHERE campaign_id=?",[id])
	])
	if not expect(seeds.get("ok",false),"Custom inscription fixture seed"):
		return
	ctrl.refresh()
	for already_saved in [false,true]:
		var calls = outbound.size()
		var intent = pipeline_intent(id,"Read the inscription on Amber Token")
		expect(ctrl.submit(intent).get("ok",false),"Inscription requested")
		if not await pump("interpret"):
			return
		reply({"items":["Amber Token"],"direct_operation":{"kind":"inspect_inscription","args":{"instance_id":instance}}} if "--dm-first" in OS.get_cmdline_user_args() else {"kind":"inspect_inscription","args":{"instance_id":instance},"queries":[]})
		if not already_saved:
			if not await pump("attribute"):
				return
			reply({"inscription":"Morning tide"})
		if not await pump("idle"):
			return
		expect(outbound.size()-calls==(1 if already_saved else 2) and ctrl.status.contains("Morning tide"),"Inscription uses one bounded proposal only on first read and no narration")

func capture_outcome(name: String) -> void:
	var directory=OS.get_environment("INFINITY_OUTCOME_SCREENSHOTS")
	if directory.is_empty() or DisplayServer.get_name()=="headless":
		return
	await RenderingServer.frame_post_draw
	var frame=root.get_texture().get_image()
	expect(frame.save_png(directory.path_join(name+".png"))==OK,"Save visual comparison "+name)

func portraits_and_loss_case(id: String,npc: String) -> void:
	var art=preload("res://players/portrait_art.gd")
	expect(art.path_for({"race_id":"half-elf","class_id":"druid","sex":"Female"}).ends_with("half_elf_druid_female.webp"),"Specific player artwork resolves")
	expect(art.path_for({"race_id":"halfling","class_id":"warlock","sex":"Female"}).ends_with("/halfling.webp"),"Missing specific artwork falls back to race")
	var grid=preload("res://players/portrait_grid.gd")
	grid.initialize()
	expect(grid.sheets.size()==5 and grid.entries.size()==500,"All five original portrait sheets and 500 classified tiles load")
	for entry in grid.entries:
		var tile=grid.texture_for(entry["ref"])
		expect(tile is AtlasTexture and tile.region.size.x>0 and tile.region.size.y>0 and tile.filter_clip,"Valid clipped atlas portrait "+entry["ref"])
	var chosen=art.path_for({"id":"portrait-test","occupation":"Guard","sex":"Female"})
	expect(chosen.begins_with(grid.PREFIX) and chosen==art.path_for({"id":"portrait-test","occupation":"Guard","sex":"Female"}),"NPC occupation artwork is stable")
	var player_choice=art.path_for({"race_id":"tiefling","class_id":"warlock","sex":"Female"})
	var player_matches=grid.entries.filter(func(entry):return entry["ref"]==player_choice and entry["species"]=="tiefling" and entry["gender"]=="f" and "warlock" in entry["roles"])
	expect(player_matches.size()==1,"Player ancestry/class/gender match")
	var guard_choice=art.path_for({"id":"drow-test","occupation":"Guard","sex":"Male"},{"index":"guard","type":"humanoid","subtype":"drow"})
	var guard_matches=grid.entries.filter(func(entry):return entry["ref"]==guard_choice and entry["species"]=="drow" and entry["gender"] in ["m","x"])
	# A generic race fallback is acceptable when no occupation-specific match exists.
	expect(guard_matches.size()==1 or guard_choice.ends_with("/drow.webp"),"Known NPC ancestry survives template allocation")
	expect(grid.texture_for("portrait-grid:2/10/0")==null and grid.texture_for("portrait-grid:9/0/0")==null,"Invalid atlas references are rejected")
	expect(art.path_for({"portrait":"user://custom.png","race_id":"elf"})=="user://custom.png","Explicit portrait wins")
	var actor=session.token(id)
	var npc_portrait=base.gameplay_view(id)["interaction_extension"]["public_actors"].filter(func(row):return row["actor_id"]==npc)
	expect(npc_portrait.size()==1 and not str(npc_portrait[0]["portrait"]).is_empty() and art.texture_for(npc_portrait[0]["portrait"])!=null,"Reopened projection returns the persisted NPC portrait")
	if npc_portrait.size()==1:
		var reopened=base.gameplay_view(id)["interaction_extension"]["public_actors"].filter(func(row):return row["actor_id"]==npc)
		expect(reopened.size()==1 and reopened[0]["portrait"]==npc_portrait[0]["portrait"],"NPC allocation persists across fresh projections")
	var file="user://crop-input.png"
	var image=Image.create(400,600,false,Image.FORMAT_RGB8)
	image.fill_rect(Rect2i(0,0,200,600),Color.RED)
	image.fill_rect(Rect2i(200,0,200,600),Color.BLUE)
	expect(image.save_png(file)==OK,"Write disposable crop source")
	var editor=preload("res://players/portrait_crop.gd").new()
	var shader=preload("res://players/character_creator.gd").PORTRAIT_SHADER
	if not expect(editor.configure(file,shader),"Source image opens in crop editor"):
		editor.free()
		return
	root.add_child(editor)
	editor.popup_centered(Vector2i(660,510))
	var centered=editor.crop_rect()
	editor.zoom.value=2
	editor.center=Vector2(0.9,0.5)
	editor.refresh_crop()
	var selection=editor.crop_rect()
	expect(selection.size.y<centered.size.y and selection.position.x>centered.position.x and selection.size.x*13==selection.size.y*6,"Zoom and positioning preserve frame proportions")
	var digest=FileAccess.get_sha256(file)
	var stored=PLAYER.new().save_portrait_crop(actor["actor_id"],file,selection,digest)
	var saved=Image.load_from_file(stored)
	expect(not saved.is_empty() and saved.get_pixel(0,0)==Color.BLUE and FileAccess.get_sha256(file)==digest,"Saved crop uses chosen pixels and preserves source")
	var originals=DirAccess.get_files_at(stored.get_base_dir())
	expect(digest+".png" in originals and FileAccess.get_sha256(stored.get_base_dir().path_join(digest+".png"))==digest,"Original image is retained byte for byte")
	editor.custom_action.emit("reset")
	expect(editor.crop_rect()==centered,"Reset restores centered crop")
	editor.canceled.emit()
	await process_frame
	if not OS.get_environment("INFINITY_OUTCOME_SCREENSHOTS").is_empty():
		var example=preload("res://players/portrait_crop.gd").new()
		if example.configure("res://assets/portraits/player/human_cleric_male.webp",shader):
			root.add_child(example)
			example.popup_centered(Vector2i(660,510))
			example.zoom.value=1.15
			await capture_outcome("portrait-crop")
			example.queue_free()
		else:
			example.free()
		await process_frame
	var overlay=preload("res://campaigns/death_screen.gd").new()
	overlay.z_index=100
	overlay.recovery_context={"available":true,"description":"Return to your last confirmed settlement, Oak Inn."}
	root.add_child(overlay)
	await capture_outcome("game-over")
	overlay.recovery_button.pressed.emit()
	expect(overlay.locked,"Approved Game Over choice retains duplicate-click guard")
	overlay.queue_free()

func return_prose(text: String, translation: Dictionary) -> bool:
	if not expect(ctrl.adapter.transport.supplied_schema.is_empty(),"DM receives a plain-prose request"):
		return false
	reply(text)
	if not await pump("inbound"):
		return false
	expect(ctrl.adapter.payload["source"]=="dm" and ctrl.adapter.payload["text"]==text,"Shared translator receives exact source-tagged narration")
	reply(translation)
	return true

func combat_operation(text: String,kind: String,args: Dictionary,continues: bool=false) -> bool:
	var translation={"operations":[{"kind":kind,"args":args,"evidence":text}]}
	if continues:
		translation["continue"]=true
	return await return_prose(text,translation)

func start_shared_encounter(id: String,npc: String,label: String) -> bool:
	var player_text = "I slap her." if label=="first" else "I start a fight with Mara."
	expect(ctrl.submit(pipeline_intent(id,player_text)).get("ok",false),"Adventure may initiate encounter")
	if not await pump("interpret"):
		return false
	reply({})
	if not await pump("narrate"):
		return false
	expect(ctrl.inspect_dm_packet()["player_text"]==player_text and outbound.back()["prompt"].contains("If a fight actually starts, say so plainly"),"Adventure gets the original input and the plain-English fight handover instruction")
	var prose = "Mara lunges with a sudden slash aimed at your ribs. A fight has started between you and Mara."
	if not await combat_operation(prose,"encounter_start",{"participant_ids":[ctrl.actor_id,npc]}):
		return false
	if not await pump("narrate"):
		return false
	var packet: Dictionary=ctrl.inspect_dm_packet()
	expect(packet["combat_entry"] and packet["combat"]["order"].size()==2 and not packet["rules"].is_empty() and packet["combat_circumstances"]==prose,"Entry brief has committed initiative, rules and local trigger")
	expect(packet["recent_moves"].is_empty(),"New encounter starts with its own empty history")
	var prompt: String=outbound.back()["prompt"]
	expect(prompt.contains("Combat steering fixture") and not prompt.contains("Adventure steering fixture") and not prompt.contains("blue ledger"),"Combat gets its editable guidance and scoped context")
	var opening = "Combat opening "+label+"."
	reply(opening)
	if not await pump("inbound"):
		return false
	expect(ctrl.adapter.payload["text"]==opening and not ctrl.adapter.payload["references"].has("recent_narration") and not outbound.back()["prompt"].contains("blue ledger"),"Combat translator receives only the current narration")
	expect(ctrl.adapter.transport.supplied_schema["properties"].is_empty(),"Combat opening has no executable return fields")
	reply({"operations":[{"kind":"roll_dice","args":{"count":1,"sides":20,"modifier":0},"evidence":opening}]} if label=="first" else {})
	var trace: String=workspace.turn_log_for_clipboard()
	expect(trace.contains("Godot -> Combat DM") and trace.contains("Combat DM -> Godot") and trace.contains("Encounter "+str(packet["combat"]["encounter_id"])),"Combat trace has actual role and encounter")
	return true

func combat_player_turn(id: String,npc: String,label: String) -> bool:
	for frame in range(110):
		await process_frame
		var e: Dictionary=session.encounter_read(id).get("encounter",{})
		if e.get("status")!="active":
			continue
		if ctrl.inflight.get("stage")=="narrate" and ctrl.active().get("automatic_combat",false):
			if not await pump("narrate"):
				return false
			expect(ctrl.inspect_dm_packet()["combat"]["active_actor_id"]==npc,"Godot schedules the NPC actor")
			if not await combat_operation("Mara tries to dash past the table "+label+".","encounter_action",{"encounter_id":e["id"],"actor_id":npc,"action":"dash"}):
				return false
			if not await pump("idle"):
				return false
			var latest: Dictionary=session.encounter_read(id)["encounter"]
			expect(latest["active_actor_id"]==ctrl.actor_id and not latest["resources"][npc]["action"],"NPC's typed Dash spends its action and releases its turn")
			return true
		if ctrl.active().is_empty() and e.get("active_actor_id")==ctrl.actor_id:
			var turn=pipeline_intent(id,"I yield my turn.")
			expect(ctrl.submit(turn).get("ok",false),"Player can yield its own turn")
			if not await pump("interpret"):
				return false
			expect(ctrl.adapter.payload["source"]=="player","Player input uses the shared outbound translator")
			reply({"direct_operation":{"kind":"encounter_advance","args":{"encounter_id":e["id"],"active_actor_id":ctrl.actor_id}}})
	return expect(false,"Expected NPC action and return to player")

func shared_combat_case(id: String,npc: String) -> void:
	expect(NARRATOR.save_prompt("Adventure steering fixture").is_empty(),"Save Adventure steering")
	expect(NARRATOR.save_prompt("Combat steering fixture",NARRATOR.COMBAT_KEY).is_empty(),"Save independent Combat steering")
	var player: String=ctrl.actor_id
	expect(ctrl.submit(pipeline_intent(id,"Ask about the ledger.")).get("ok",false),"Adventure establishes story")
	if not await pump("interpret"):
		return
	reply({})
	if not await pump("narrate") or not await return_prose("The blue ledger lies open.",{}) or not await pump("idle"):
		return
	for label in ["first","second"]:
		if not await start_shared_encounter(id,npc,label) or not await combat_player_turn(id,npc,label):
			return
		var e: Dictionary=session.encounter_read(id)["encounter"]
		if label=="first":
			var bad=pipeline_intent(id,"I wait and watch Mara.")
			var before=session.token(id)
			expect(ctrl.submit(bad).get("ok",false),"Player intent reaches translation")
			if not await pump("interpret"):
				return
			reply({"direct_operation":{"kind":"encounter_action","args":{"encounter_id":e["id"],"actor_id":npc,"action":"dash"}}})
			if not await pump("idle"):
				return
			expect(not session.settlement(id,bad["request_id"]).get("found",false) and session.token(id)["revision"]==before["revision"],"Player translation cannot act for the NPC")
			var roll_request=pipeline_intent(id,"Roll a d20 for me.")
			var calls=outbound.size()
			expect(ctrl.submit(roll_request).get("ok",false),"Player direct roll accepted during combat")
			if not await pump("interpret"):
				return
			reply({"direct_operation":{"kind":"roll_dice","args":{"count":1,"sides":20,"modifier":0}}})
			if not await pump("narrate"):
				return
			expect(session.settlement(id,roll_request["request_id"]).get("status")=="committed","Combat roll settles before narration")
			if not await return_prose("The die comes to rest.",{}) or not await pump("idle"):
				return
			expect(outbound.size()-calls==3,"Combat roll has one narration exchange")
			var shove = "I shove Mara away from the table."
			var shove_prose = "Mara stumbles back against a chair and catches her balance."
			var before_shove = session.encounter_read(id)["encounter"]
			calls=outbound.size()
			expect(ctrl.submit(pipeline_intent(id,shove)).get("ok",false),"Player can attempt a contextual shove during combat")
			if not await pump("interpret"):
				return
			expect(not outbound.back()["prompt"].contains("narrative:true"),"The translator prompt distinguishes contextual actions from weapon strikes")
			reply({})
			if not await pump("narrate"):
				return
			expect(ctrl.inspect_dm_packet()["player_text"]==shove,"Shove reaches the Combat DM verbatim")
			expect(outbound.back()["prompt"].contains('"active_combatant"') and not outbound.back()["prompt"].contains('"initiative_order"'),"Routine combat sends the current actor without repeating the initiative table")
			if not await return_prose(shove_prose,{}) or not await pump("idle"):
				return
			expect(outbound.slice(calls).map(func(row): return row["stage"])==["interpret","narrate","inbound"],"A shove uses the normal narration pipeline")
			expect(session.encounter_read(id)["encounter"]==before_shove and ctrl.view["events"].any(func(row): return row.get("text")==shove_prose),"Godot saves the narration and leaves encounter mechanics unchanged")
			var punch=pipeline_intent(id,"I hit Mara.")
			var bare_handed={"encounter_id":e["id"],"attacker_id":player,"target_id":npc,"weapon_instance_id":"equipped"}
			expect(ctrl.submit(punch).get("ok",false),"An unspecified strike enters the shared translator")
			if not await pump("interpret"):
				return
			expect(ctrl.adapter.payload["combat"]["participants"].any(func(person):return person["id"]==npc and person["name"]=="Mara" and person["items"].any(func(item):return item["name"]=="Dagger") and person["weapons"].any(func(weapon):return weapon["name"]=="Dagger")),"Combat translator receives the named combatant, items and equipped weapon")
			expect(not ctrl.submit(pipeline_intent(id,"I punch again.")).get("ok",false),"A second instruction is rejected while the combat move is pending")
			reply({"direct_operation":{"kind":"encounter_attack","args":bare_handed}})
			if not await pump("narrate"):
				return
			var settled_punch: Dictionary=session.settlement(id,punch["request_id"])
			var punch_result: Dictionary=settled_punch.get("result",{})
			var replay=session.encounter_attack(id,settled_punch["request"])
			expect(replay.get("replayed",false) and replay.get("result")==punch_result,"Repeating the same request reuses the stored attack roll")
			var damage: Dictionary=punch_result.get("damage",{})
			var combat_packet: Dictionary=ctrl.inspect_dm_packet()
			expect(not damage.is_empty() and damage["hp_before"]-damage["hp_after"]==(1 if punch_result["attack_result"]["hit"] else 0) and not punch_result["encounter"]["resources"][player]["action"],"Unarmed hit or miss uses the persisted attack roll and one action")
			expect(combat_packet["player_text"]=="I hit Mara." and combat_packet["npc_state"].any(func(person):return person["id"]==npc and person["hp"]==damage["hp_after"]) and combat_packet["concise_outcome"].get("attack_total")!=null and punch_result.get("weapon")=="Unarmed strike","Godot selects unarmed and supplies the exact move and target HP")
			expect(outbound.back()["prompt"].contains('"weapon":"Unarmed strike"') and outbound.back()["prompt"].contains('"target":"Mara"') and not outbound.back()["prompt"].contains("attack_total"),"Actual Combat prompt sends the named result without the attack calculation")
			expect(outbound.back()["prompt"].contains("supplied player move and its confirmed effects") and outbound.back()["prompt"].contains("confirmed rolls, hits, damage, effects and deaths"),"The player brief assigns outcomes to the table and stays with the submitted move")
			var punch_prose="Talan lashes out at Mara with an unarmed strike."
			if not await combat_operation(punch_prose,"encounter_attack",bare_handed) or not await pump("narrate"):
				return
			expect(ctrl.active().get("automatic_combat",false) and ctrl.inspect_dm_packet()["combat"]["active_actor_id"]==npc,"Godot advances to Mara after a resolved move without End Turn")
			expect(ctrl.inspect_dm_packet()["combat_recent_results"].any(func(entry):return entry.get("attacker_id")==player and entry.get("target_hp")==damage["hp_after"]),"The NPC's briefing retains the verified player outcome")
			expect(not ctrl.submit(pipeline_intent(id,"I punch again during Mara's turn.")).get("ok",false),"Player input cannot queue on the NPC's initiative")
			var counter="Mara aims her bare fist at Talan."
			if not await combat_operation(counter,"encounter_attack",{"encounter_id":e["id"],"attacker_id":npc,"target_id":player,"weapon_instance_id":null}) or not await pump("combat_return"):
				return
			var returned=ctrl.inspect_dm_packet()
			expect(returned["handoff_result"].get("attacker_id")==npc and returned["handoff_result"].get("target_hp")==session.token(id)["actor"]["combat"]["hp_current"],"Godot sends the final NPC result before asking the player for another move")
			expect(not ctrl.submit(pipeline_intent(id,"I attack before their result.")).get("ok",false),"The player handoff completes before new input")
			if not await return_prose("Mara draws back her fist. Your turn.",{}) or not await pump("idle"):
				return
			var confirmed_attacks=session.read(session.token(id),[SQL.stmt("SELECT result_payload FROM gameplay_requests WHERE kind='encounter_attack' AND status='committed' ORDER BY event_id",[])])
			expect(confirmed_attacks.get("ok",false) and confirmed_attacks["sets"][0].size()==2,"The player and NPC each settle one attack, with no repeat from narration")
			expect(session.encounter_read(id)["encounter"]["active_actor_id"]==player,"Godot advances back to the player after the NPC acts")
			var wait_text="I stay hidden until Mara gives up looking."
			expect(ctrl.submit(pipeline_intent(id,wait_text)).get("ok",false),"Player can wait through the turn while hiding")
			if not await pump("interpret"):
				return
			reply({"direct_operation":{"kind":"encounter_advance","args":{"encounter_id":e["id"],"active_actor_id":player}}})
			if not await pump("narrate"):
				return
			expect(outbound.back()["prompt"].contains(counter) and not outbound.back()["prompt"].contains("blue ledger") and ctrl.inspect_dm_packet()["player_text"]==wait_text,"Combat receives the wait and its own recent dialogue")
			var pursuit="Mara keeps searching the alley. Talan has not escaped."
			var malformed={"operations":[{"id":"encounter_complete","arguments":{"encounter_id":e["id"],"active_actor_id":player,"reason":"encounter_end"},"evidence":pursuit}]}
			if not await return_prose(pursuit,malformed) or not await pump("narrate"):
				return
			expect(ctrl.inspect_dm_packet()["combat"]["active_actor_id"]==npc and ctrl.active().get("automatic_combat",false),"A deliberate wait hands initiative to the pursuer without closing combat")
			var dagger: Array=ctrl.inspect_dm_packet()["combat_equipment"].filter(func(row):return row["actor_id"]==npc and row["name"]=="Dagger")
			if not expect(dagger.size()==1,"The Combat DM receives Mara's actual off-hand dagger"):
				return
			if not await combat_operation("Mara thrusts her dagger toward Talan.","encounter_attack",{"encounter_id":e["id"],"attacker_id":npc,"target_id":player,"weapon_instance_id":"equipped"}) or not await pump("idle"):
				return
			expect(ctrl.submit(pipeline_intent(id,"I slip out the far end and leave the fight.")).get("ok",false),"Player can attempt to break contact")
			if not await pump("interpret"):
				return
			reply({})
			if not await pump("narrate"):
				return
			var latest: Array=ctrl.inspect_dm_packet()["combat_recent_results"]
			expect(latest.any(func(entry):return entry.get("attacker_id")==npc and entry.get("weapon")=="Dagger" and entry.get("target_hp")==session.token(id)["actor"]["combat"]["hp_current"]),"The next briefing carries the settled armed result and player HP")
			if not await combat_operation("Talan breaks contact and escapes down the open lane.","encounter_complete",{"encounter_id":e["id"],"active_actor_id":player,"reason":"retreat"}) or not await pump("idle"):
				return
			expect(session.pending_outcome(session.token(id))["encounter"]["completion"]["escaped"],"An established escape completes the encounter without victory")
			await process_frame
			if not expect(is_instance_valid(ctrl.outcome_dialog) and ctrl.outcome_dialog.title=="Escaped","The existing Withdraw screen opens"):
				return
			ctrl.outcome_dialog.confirmed.emit()
		else:
			var cast=pipeline_intent(id,"I cast Fireball at Mara.")
			expect(ctrl.submit(cast).get("ok",false),"Contextual spell intent accepted")
			if not await pump("interpret"):
				return
			reply({"spells":["fireball"],"required_spells":["fireball"]})
			if not await pump("narrate"):
				return
			var sent: String=outbound.back()["prompt"]
			expect(sent.contains("Mara tries to dash past the table second") and not sent.contains("Mara tries to dash past the table first"),"Second encounter receives only its own recent initiative exchanges")
			var facts: Array=ctrl.inspect_dm_packet()["lookup_facts"]
			expect(facts.any(func(fact):return fact["category"]=="spells" and 3 in fact["access"]["available_slot_levels"]),"Combat receives written spell and actual slot availability")
			var save_prose="Mara tries to dive clear of the fireball."
			if not await combat_operation(save_prose,"roll_save",{"actor_id":npc,"ability":"dex","dc":14,"advantage":false,"disadvantage":false},true):
				return
			if not await pump("narrate"):
				return
			var saved=session.settlement(id,cast["request_id"])
			expect(saved.get("status")=="committed" and saved["result"]["success"] is bool,"Godot persists the real saving throw")
			# Rebind while waiting for the next Combat DM response.
			ctrl.close_session()
			workspace.queue_free()
			ctrl.queue_free()
			await process_frame
			if not bind(id) or not await pump("narrate"):
				return
			expect(session.settlement(id,cast["request_id"])==saved,"Reopen does not replay the saving throw")
			var timing_prose="The blast is still resolving. Check the written damage and healing rules."
			if not await return_prose(timing_prose,{"lookup":{"rules":["damage-and-healing"]}}) or not await pump("narrate"):
				return
			expect(ctrl.inspect_dm_packet()["lookup_facts"].any(func(fact):return fact["category"]=="rules"),"A translated lookup continues after an already-settled save")
			if not await combat_operation("The fireball blooms around Mara, with the damage still to be resolved.","roll_dice",{"count":8,"sides":6,"modifier":0},true):
				return
			if not await pump("narrate"):
				return
			var roll = session.settlement(id,ctrl.active()["tool"]["request_id"])["result"]["rolls"][0]
			expect(roll["values"].size()==8,"Godot rolled eight damage dice")
			var batch={"actor_id":player,"cost":"action","changes":[{"kind":"cast","spell_id":"fireball","source":"prepared","slot_level":3},{"kind":"damage","target_id":npc,"amount":{"roll":2,"half_on_save":1},"resistant":false,"vulnerable":false,"immune":false,"critical":false,"ordinary_monster":true,"knockout":false}]}
			if not await combat_operation("Fire washes over Mara. Use the resolved saving throw and fireball damage.","apply_mechanics",batch):
				return
			if not await pump("idle"):
				return
			var state=session.token(id)
			expect(state["actor"]["spellcasting"]["slots"]["3"]["spent"]==1 and session.encounter_read(id)["encounter"].is_empty(),"Godot applies one slot debit, real save-adjusted damage and verified victory")
			expect(not session.pending_outcome(state)["encounter"].is_empty(),"Victory uses the existing outcome acknowledgement")
			await process_frame
			var victory: AcceptDialog=workspace.victory_dialog
			if not expect(is_instance_valid(victory) and victory.visible,"Existing Victory selector opens"):
				return
			var selections=victory.find_children("*","SpinBox",true,false)
			var take=outcome_button(victory,"Take selected & continue")
			if not expect(not selections.is_empty() and is_instance_valid(take) and not take.disabled,"Victory still offers guarded corpse-loot selection"):
				return
			selections[0].value=1
			await capture_outcome("victory-loot")
			take.pressed.emit()
		if not await pump("narrate"):
			return
		var aftermath: String=outbound.back()["prompt"]
		expect(aftermath.contains("VERIFIED AFTERMATH") and aftermath.contains("Adventure steering fixture") and aftermath.contains("blue ledger") and not aftermath.contains("Combat opening") and not aftermath.contains("tries to dash"),"Aftermath returns to original Adventure memory without combat transcript")
		if not await return_prose("The inn falls quiet after the "+label+" encounter.",{}) or not await pump("idle"):
			return
		var handoff_trace: String=workspace.turn_log_for_clipboard()
		expect(handoff_trace.contains("Encounter "+str(e["id"])+" | Godot -> Adventure DM") and handoff_trace.contains("Encounter "+str(e["id"])+" | Inbound Translator AI -> Godot"),"Aftermath capture preserves its encounter ID across the return to Adventure")
	expect(ctrl.submit(pipeline_intent(id,"Return to the ledger.")).get("ok",false),"Adventure continues after two encounters")
	if not await pump("interpret"):
		return
	reply({})
	if not await pump("narrate"):
		return
	var resumed: String=outbound.back()["prompt"]
	expect(resumed.contains("first encounter") and resumed.contains("second encounter") and not resumed.contains("Combat opening"),"Routine Adventure prompt retains the recent factual handoffs without the fight transcripts")
	expect(ctrl.inspect_dm_packet()["recent_moves"].any(func(row): return row["text"].contains("blue ledger")),"Older Adventure history remains available to the controller")
	if await return_prose("You are back at the open ledger.",{}):
		await pump("idle")

func clipboard_diagnostics_case(id: String,sibling_id: String) -> void:
	var potion: Array=ctrl.view["interaction_extension"]["inventory_instances"].filter(func(row): return row["definition_id"]=="magic:potion-of-healing-common")
	if not expect(potion.size()==1,"Fixture healing potion exists"):
		return
	var direct=pipeline_intent(id,"I drink my healing potion.")
	expect(ctrl.submit(direct).get("ok",false),"Direct intent accepted")
	if not await pump("interpret"):
		return
	reply({"items":["Potion of Healing"],"required_items":["Potion of Healing"],"direct_operation":{"kind":"item_use","args":{"instance_id":potion[0]["instance_id"],"quantity":1,"target_id":ctrl.actor_id}}})
	if not await pump("idle"):
		return
	var direct_trace: String=workspace.turn_log_for_clipboard()
	expect(direct_trace.contains("Outbound Translator AI -> Godot") and direct_trace.contains("Godot -> SQLite") and direct_trace.contains("SQLite -> Godot") and direct_trace.contains("Skipped stages") and direct_trace.contains("Registry execution result"),"Direct action traces actual request, response, validation, storage and result")
	expect(not direct_trace.contains("Godot -> Adventure DM") and not direct_trace.contains("Inbound Translator AI -> Godot"),"Direct action fabricates no absent AI calls")

	expect(ctrl.submit(pipeline_intent(id,"I drink another healing potion.")).get("ok",false),"Missing potion intent accepted")
	if not await pump("interpret"):
		return
	reply({"items":["Potion of Healing"],"required_items":["Potion of Healing"]})
	if not await pump("idle"):
		return
	expect(workspace.turn_log_for_clipboard().contains("do not have"),"Failed possession check is captured")

	var input="Ask Mara about my reward.
Is it ready?"
	var prose="Mara smiles.

“Two gold pieces, as promised.” Mara hands you both coins."
	expect(ctrl.submit(pipeline_intent(id,input)).get("ok",false),"Dialogue intent accepted")
	if not await pump("interpret"):
		return
	reply({})
	if not await pump("narrate"):
		return
	reply(prose)
	if not await pump("inbound"):
		return
	var serial=ctrl.adapter.serial
	ctrl.adapter.transport.completed.emit(false,"Fixture connection interrupted")
	await process_frame
	await process_frame
	if not expect(ctrl.retry().get("ok",false),"Retry saved inbound transport"):
		return
	if not await pump("inbound",serial):
		return
	var secret="fixture-local-key-not-shared"
	var forbidden="other-campaign-only-clipboard-marker"
	SQL.run(base.path_for(sibling_id),[SQL.stmt("SELECT ? AS marker",[forbidden])],true)
	SQL.run(base.path_for(id),[SQL.stmt("SELECT ? AS marker",[secret+" Authorization: Bearer fake-token-for-clipboard\nAuthorization: Basic Zml4dHVyZTphdXRo"])],true)
	var grant={"kind":"loot_discover","award":true,"evidence":prose,"args":{"location_id":session.token(id)["location_id"],"name":"Mara’s reward","items":[],"coins":money(2)}}
	reply({"discoveries":[grant]})
	if not await pump("idle"):
		return

	var chat: String=workspace.chat_for_clipboard()
	expect(chat.contains("Player · Turn") and chat.contains("DM · Turn") and not chat.contains("System · Turn") and chat.contains(input) and chat.contains(prose),"Chat export preserves visible speakers, original wording, and blank lines")
	var log: String=workspace.turn_log_for_clipboard()
	expect(log.contains("Godot -> Adventure DM") and log.contains("Adventure DM -> Godot") and log.contains("Godot -> Inbound Translator AI") and log.contains("Inbound Translator AI -> Godot"),"Adventure and inbound boundaries have separate directions")
	expect(log.contains(prose) and log.contains("Displayed transcript entry") and log.contains("loot_take_all") and log.contains("Fixture connection interrupted") and log.contains("Retry requested"),"Trace contains original reply, displayed output, awarded gold command and retry")
	expect(not log.contains(forbidden) and not log.contains(secret) and not log.contains("fake-token-for-clipboard") and not log.contains("Zml4dHVyZTphdXRo") and log.contains("[REDACTED]"),"Sibling campaign and credentials are excluded")
	expect(session.token(id)["actor"]["coins"]["gp"]==7,"Tracing adds no duplicate award")

	var popup: PopupMenu=workspace.menu_button.get_popup()
	expect(workspace.MENU_ITEMS.slice(4,7)==["Copy Log","Copy Chat","Copy Turn Log"],"Three adjacent menu actions")
	popup.id_pressed.emit(workspace.MENU_ITEMS.find("Copy Chat"))
	expect(workspace.status.text=="Chat copied.","Copy Chat menu action invokes the clipboard path")
	if DisplayServer.get_name()!="headless":
		expect(DisplayServer.clipboard_get()==chat,"Native clipboard roundtrip preserves the Chat payload")
	popup.id_pressed.emit(workspace.MENU_ITEMS.find("Copy Turn Log"))
	expect(workspace.status.text=="Turn log copied.","Copy Turn Log menu action invokes the clipboard path")
	if DisplayServer.get_name()!="headless":
		expect(DisplayServer.clipboard_get()==log,"Native clipboard roundtrip preserves the Turn Log payload")

	var context=ctrl.trace_identity(direct)
	ctrl.turn_trace.record("Godot","Godot","Size limit fixture","x".repeat(132*1024),context)
	expect(workspace.turn_log_for_clipboard().contains("Entry truncated") and workspace.turn_log_for_clipboard().contains("Oversized entries clipped during this session: 1"),"Truncation is disclosed")

func adventure_schema_recovery(id: String) -> bool:
	var calls = outbound.size()
	var coins = session.token(id)["actor"]["coins"].duplicate()
	var request = pipeline_intent(id,"i go to the bar and get an ale")
	expect(ctrl.submit(request).get("ok",false),"First Adventure action starts")
	if not await pump("interpret"):
		return false
	reply({})
	if not await pump("narrate"):
		return false
	expect(outbound.back()["prompt"].contains("Location briefing"),"First Adventure request includes a location briefing")
	var prose = "Bram slides a tankard across the bar. 'That'll be two coppers,' he says, waiting for payment."
	reply(prose)
	if not await pump("inbound"):
		return false
	var gemini = preload("res://systems/gemini.gd")
	var body = gemini.request_payload(ctrl.adapter.transport.prompt,ctrl.adapter.transport.supplied_schema,4096,0.2,"",ctrl.adapter.transport.json_output)
	var generation: Dictionary = body["generationConfig"]
	expect(generation.get("responseMimeType")=="application/json" and not generation.has("responseJsonSchema"),"Adventure uses JSON mode without provider constraints that produced empty operation objects")
	var geography: Dictionary=ctrl.adapter.payload["geography_fields"]
	expect(geography.size()==7 and geography["place"]["subject"]=="ref" and geography["route"]["distance_miles"]=="number|null" and JSON.stringify(geography).length()<2000 and outbound.back()["prompt"].contains("A player debit must match the current player_transfer"),"Compact geography fields and consent stay in the translator prompt")
	var transport = ctrl.adapter.transport
	transport.diagnostic = {"category":"schema_rejected","http_result":0,"http_status":400}
	transport.completed.emit(false,"Gemini HTTP 400. The specified schema produces a constraint that has too many states for serving.")
	for frame in range(4):
		await process_frame
	if not expect(ctrl.active().get("stage")=="retry" and not session.settlement(id,request["request_id"]).get("found",false),"Schema rejection keeps the turn recoverable without settlement"):
		return false
	if not expect(ctrl.retry().get("ok",false),"Retry active turn resumes after a provider schema rejection") or not await pump("inbound"):
		return false
	expect(ctrl.adapter.payload["text"]==prose and ctrl.adapter.transport.supplied_schema.is_empty() and ctrl.adapter.transport.json_output,"Retry sends the saved DM response in JSON mode")
	reply({})
	if not await pump("idle"):
		return false
	expect(outbound.slice(calls).map(func(row): return row["stage"])==["interpret","narrate","inbound","inbound"],"Recovery only resends inbound translation")
	expect(session.token(id)["actor"]["coins"]==coins and ctrl.view["events"].filter(func(row): return row.get("text")==prose).size()==1,"An unpaid ale offer settles the prose once with no debit")
	return true

func translator_history_case(id: String) -> bool:
	var earlier: Array=[]
	for index in range(7):
		var player_text = "Player says: turn %s." % index
		var dm_text = "Mara answers: turn %s." % index
		if index==4:
			player_text+=" A phrase.".repeat(55)+" Exact player ending."
			dm_text+=" The lantern is lit.".repeat(108)+" Exact DM ending."
		expect(ctrl.submit(pipeline_intent(id,player_text)).get("ok",false),"Dialogue reaches the outbound translator")
		if not await pump("interpret"):
			return false
		var reference: Array=ctrl.adapter.payload["recent_reference"].duplicate(true)
		if index==6:
			expect(reference==earlier.slice(-10),"Outbound has five messages per speaker, verbatim and in order")
			expect(ctrl.adapter.payload["intent"]["args"]["text"]==player_text,"Current outbound player text remains separate")
		reply({})
		if not await pump("narrate"):
			return false
		reply(dm_text)
		if not await pump("inbound"):
			return false
		if index==6:
			expect(ctrl.adapter.payload["recent_reference"]==ctrl.bound_translator_history(reference+[{"speaker":"player","text":player_text}]) and ctrl.adapter.payload["text"]==dm_text,"Inbound puts the current DM reply after five messages per speaker")
		reply({})
		if not await pump("idle"):
			return false
		earlier.append({"speaker":"player","text":player_text})
		earlier.append({"speaker":"dm","text":dm_text})
	return true

func shared_adventure_case(id: String) -> void:
	if not await adventure_schema_recovery(id) or not await translator_history_case(id):
		return
	var state = session.token(id)
	var actor_id = state["actor_id"]
	var potion: Array = ctrl.view["interaction_extension"]["inventory_instances"].filter(func(row): return row["definition_id"]=="magic:potion-of-healing-common")
	if not expect(potion.size()==1,"Fixture healing potion exists"):
		return
	var calls = outbound.size()
	expect(ctrl.submit(pipeline_intent(id,"I drink my healing potion.")).get("ok",false),"Potion intent accepted")
	if not await pump("interpret"):
		return
	expect(outbound.back()["prompt"].contains("item_use"),"Outbound catalogue exposes item use")
	reply({"items":["Potion of Healing"],"required_items":["Potion of Healing"],"direct_operation":{"kind":"item_use","args":{"instance_id":potion[0]["instance_id"],"quantity":1,"target_id":actor_id}}})
	if not await pump("narrate"):
		return
	expect(session.token(id)["actor"]["combat"]["hp_current"]>4,"Potion heals in Godot before narration")
	if not await return_prose("The potion is consumed.",{}) or not await pump("idle"):
		return
	expect(outbound.size()-calls==3,"Potion has one Adventure exchange")
	expect(not ctrl.view["interaction_extension"]["inventory_instances"].any(func(row): return row["instance_id"]==potion[0]["instance_id"]),"GUI projection drops consumed potion")
	for test in [
		["I drink another healing potion.",{"items":["Potion of Healing"],"required_items":["Potion of Healing"]},"do not have"],
		["I cast Fireball.",{"required_spells":["Fireball"]},"cannot cast"]
	]:
		var before = durable_snapshot(id)
		calls=outbound.size()
		expect(ctrl.submit(pipeline_intent(id,test[0])).get("ok",false),"Invalid mechanical attempt reaches translator")
		if not await pump("interpret"):
			return
		reply(test[1])
		if not await pump("idle"):
			return
		expect(outbound.size()-calls==1 and workspace.chat_for_clipboard().contains(test[2]) and durable_snapshot(id)==before,"Unavailable operation terminates without mutation or DM call: "+test[0])

	var before_denial=durable_snapshot(id)
	calls=outbound.size()
	expect(ctrl.submit(pipeline_intent(id,"I drink the missing potion.")).get("ok",false),"An unavailable attempt reaches outbound translation")
	if not await pump("interpret"):
		return
	expect(not ctrl.adapter.payload["references"]["inventory"].any(func(item):return item["name"]=="Potion of Healing"),"Consumed items disappear from the next translation list")
	reply({"required_items":["Potion of Healing"]})
	if not await pump("idle"):
		return
	var chat=workspace.chat_for_clipboard()
	expect(chat.contains("I drink the missing potion.") and chat.contains("You do not have Potion of Healing.") and not chat.contains("System ·") and not chat.contains("Translator ·"),"Refusal shows as DM dialogue which follows the player input")
	expect(outbound.size()-calls==1 and durable_snapshot(id)==before_denial,"Godot refusal leaves the scene unchanged and calls neither DM nor inbound")

	calls=outbound.size()
	expect(ctrl.submit(pipeline_intent(id,"I cast Cure Wounds on myself.")).get("ok",false),"Prepared spell intent accepted")
	if not await pump("interpret"):
		return
	reply({"spells":["Cure Wounds"],"required_spells":["Cure Wounds"],"direct_operation":{"kind":"spell_cast","args":{"spell_id":"cure-wounds","source":"auto","slot_level":null,"target_id":actor_id}}})
	if not await pump("narrate"):
		return
	expect(session.token(id)["actor"]["spellcasting"]["slots"]["1"]["spent"]==1,"Godot spends the slot before narration")
	if not await return_prose("Your wounds close.",{}) or not await pump("idle"):
		return
	expect(outbound.size()-calls==3,"Spell has one Adventure exchange")

	var dice = {"kind":"roll_dice","args":{"count":1,"sides":20,"modifier":0}}
	calls=outbound.size()
	var ordered = pipeline_intent(id,"Roll a d20, then roll two d6.")
	expect(ctrl.submit(ordered).get("ok",false),"Ordered direct intent accepted")
	if not await pump("interpret"):
		return
	reply({"commands":[dice,{"kind":"roll_dice","args":{"count":2,"sides":6,"modifier":0}}]})
	if not await pump("narrate"):
		return
	var ordered_brief = ctrl.inspect_dm_packet()
	expect(session.settlement(id,ordered["request_id"])["status"]=="committed" and ordered_brief["verified_steps"].size()==1 and ordered_brief["concise_outcome"].has("total"),"Both ordered rolls settle before the DM receives their results")
	if not await return_prose("Both rolls are complete.",{}) or not await pump("idle"):
		return
	expect(outbound.size()-calls==3,"Ordered actions have one Adventure exchange")

	var narration = "Mara tells you the watch changes at dusk."
	calls=outbound.size()
	expect(ctrl.submit(pipeline_intent(id,"Roll a d20 and ask Mara about the watch.")).get("ok",false),"Mixed intent accepted")
	if not await pump("interpret"):
		return
	reply({"direct_operation":dice})
	if not await pump("narrate"):
		return
	expect(ctrl.last_dm_packet["concise_outcome"].has("total"),"Mixed DM packet carries verified Godot roll")
	reply(narration)
	if not await pump("inbound"):
		return
	expect(ctrl.adapter.payload["text"]==narration and ctrl.adapter.payload["committed_operation"]["kind"]=="roll_dice","Shared return translator receives exact prose and committed context")
	reply({})
	if not await pump("idle"):
		return
	expect(outbound.size()-calls==3,"Mixed request uses exactly three provider calls")

	for relay in [
		["I pick up 500 gold.",{"unsupported":"missing_loot_source"},"The floorboards hold no loose coins.",{"continue":false,"discoveries":[],"operations":[],"story":[]}],
		["I cast Lanternwake.",{"required_spells":["Lanternwake"]},"Mara sighs. ‘Tell me what you mean by Lanternwake.’",{"operations":[{"kind":"currency_transfer","args":{},"evidence":"invented"}]}],
		["I punch the next empty chair.",{"direct_operation":{"kind":"unregistered","args":{}}},"The old chair creaks under the impact.","unreadable translator reply"]
	]:
		var coins = session.token(id)["actor"]["coins"].duplicate()
		calls=outbound.size()
		expect(ctrl.submit(pipeline_intent(id,relay[0])).get("ok",false),"Unresolved intent reaches translator")
		if not await pump("interpret"):
			return
		expect(ctrl.adapter.payload["intent"]["args"]["text"]==relay[0] and ctrl.adapter.payload["recent_reference"].size()<=5 and outbound.back()["prompt"].contains("Earlier messages are references only"),"Outbound translator separates the current input from bounded historical reference")
		reply(relay[1])
		if not await pump("narrate"):
			return
		expect(ctrl.adapter.payload["player_text"]==relay[0],"Unresolved translation passes on the original input")
		reply(relay[2])
		if not await pump("inbound"):
			return
		expect(ctrl.adapter.payload["text"]==relay[2] and not ctrl.adapter.payload.has("intent") and ctrl.adapter.payload["current_player_action"]==relay[0],"Inbound translator distinguishes current narration from current player intent and historical reference")
		expect(ctrl.adapter.transport.json_output and ctrl.adapter.transport.supplied_schema.is_empty(),"Adventure return translation uses JSON without a provider schema")
		reply(relay[3])
		if not await pump("idle"):
			return
		var rows = session.read(session.token(id),[SQL.stmt("SELECT json_extract(payload,'$.text') AS text FROM events WHERE kind='narration' ORDER BY id DESC LIMIT 1",[])])
		expect(outbound.size()-calls==3 and rows.get("ok",false) and rows["sets"][0][0]["text"]==relay[2] and session.token(id)["actor"]["coins"]==coins,"Unusable translation preserves exact prose without applying a fabricated operation")

	calls=outbound.size()
	var action = pipeline_intent(id,"I ask Mara about the promised reward.")
	expect(ctrl.submit(action).get("ok",false),"Dialogue accepted")
	if not await pump("interpret"):
		return
	reply({})
	if not await pump("narrate"):
		return
	var gift = "Mara awards you one dagger and two gold pieces."
	reply(gift)
	if not await pump("inbound"):
		return
	var stale = ctrl.inflight.duplicate(true)
	var award = {"kind":"loot_discover","award":true,"evidence":gift,"args":{"location_id":state["location_id"],"name":"Mara’s reward","items":[{"definition_id":"dagger","quantity":1,"charges":null,"condition":"intact","attunement":"not_required"}],"coins":money(2)}}
	reply({"discoveries":[award]})
	if not await pump("idle"):
		return
	expect(outbound.size()-calls==3 and session.token(id)["actor"]["coins"]["gp"]==7,"Explicit item and gold award settles with no fourth call")
	var count: int = 0
	for row in ctrl.view["interaction_extension"]["inventory_instances"]:
		if row["definition_id"]=="dagger":
			count+=int(row["quantity"])
	expect(count==3,"Awarded item is owned after pickup")
	expect(not ctrl.receive(stale,{"discoveries":[award]}).get("ok",false),"Old return callback rejected")
	expect(session.token(id)["actor"]["coins"]["gp"]==7,"Callback replay cannot duplicate currency")
	expect(ctrl.view["events"].any(func(row): return row.get("text")==gift),"Exact DM prose is in the committed transcript")
	expect(BASE.new().gameplay_view(id)["actor"]["coins"]["gp"]==7,"Award survives a new campaign store read")

	calls=outbound.size()
	var offered = "Mara offers three gold pieces, still holding the coins."
	expect(ctrl.submit(pipeline_intent(id,"What else do you have for me?")).get("ok",false),"Follow-up dialogue accepted")
	if not await pump("interpret"):
		return
	reply({})
	if not await pump("narrate"):
		return
	reply(offered)
	if not await pump("inbound"):
		return
	expect(ctrl.view["interaction_extension"]["reviewed_preview"]==offered,"Exact DM prose is visible before return translation completes")
	var serial = ctrl.adapter.serial
	ctrl.adapter.transport.completed.emit(false,"Fixture transport unavailable")
	await process_frame
	await process_frame
	if not expect(ctrl.active().get("stage")=="retry" and ctrl.retry().get("ok",false),"Return translation failure can be retried"):
		return
	if not await pump("inbound",serial):
		return
	expect(ctrl.adapter.payload["text"]==offered,"Return retry uses the saved DM reply")
	reply({})
	if not await pump("idle"):
		return
	expect(outbound.slice(calls).map(func(row):return row["stage"])==["interpret","narrate","inbound","inbound"] and session.token(id)["actor"]["coins"]["gp"]==7,"Retry reuses narration and an offer grants nothing")

	calls=outbound.size()
	var check_prose = "The jammed shutter will take a medium Strength check to force open."
	expect(ctrl.submit(pipeline_intent(id,"I try to force the shutter open.")).get("ok",false),"Contextual check intent accepted")
	if not await pump("interpret"):
		return
	reply({"rules":["ability checks"]})
	if not await pump("narrate"):
		return
	reply(check_prose)
	if not await pump("inbound"):
		return
	reply({"check":{"args":{"ability":"str","skill":null,"difficulty":"medium"},"evidence":check_prose}})
	if not await pump("idle"):
		return
	expect(outbound.size()-calls==3 and ctrl.view["events"].any(func(row):return row.get("text")==check_prose),"Contextual check commits without a second DM response")

	var mara: String = ctrl.view["interaction_extension"]["public_actors"][0]["actor_id"]
	var transfer={"kind":"currency_transfer","args":{"from_actor_id":actor_id,"to_actor_id":mara,"coins":money(1)}}
	expect(ctrl.submit(pipeline_intent(id,"I give Mara one gold piece if she accepts.")).get("ok",false),"Player transfer consent intent accepted")
	if not await pump("interpret"):
		return
	reply({"player_transfer":transfer})
	if not await pump("narrate"):
		return
	var consent = "Mara accepts the one gold piece you offered."
	reply(consent)
	if not await pump("inbound"):
		return
	transfer["evidence"]=consent
	reply({"operations":[transfer]})
	if not await pump("idle"):
		return
	expect(session.token(id)["actor"]["coins"]["gp"]==6,"Agreed player debit uses the scoped transfer transaction")

	var challenge = pipeline_intent(id,"I draw my dagger and challenge Mara.")
	expect(ctrl.submit(challenge).get("ok",false),"Hostile player intent accepted")
	if not await pump("interpret"):
		return
	reply({})
	if not await pump("narrate"):
		return
	var hostility = "Mara draws her own dagger and lunges."
	reply(hostility)
	if not await pump("inbound"):
		return
	reply({"operations":[{"kind":"encounter_start","args":{"participant_ids":[actor_id,mara]},"evidence":hostility}]})
	if not await pump("narrate"):
		return
	var encounter: Dictionary=session.encounter_read(id).get("encounter",{})
	expect(encounter.get("order",[]).size()==2 and encounter.get("status")=="active","Shared Adventure return enters the existing Godot encounter scheduler")



func persistent_npc_location(id: String) -> void:
	var before=durable_snapshot(id)
	var calls=outbound.size()
	var input="I say a place called Crown Palace already stands here, then ask Mara about the nearby village and the people here."
	workspace.composer.text=input
	workspace.submit_chat()
	if not await pump("interpret"):
		return
	reply({"world":["Oak Inn"]} if "--dm-map" in OS.get_cmdline_user_args() else {"kind":"conversation","args":{"text":input}})
	if not await pump("narrate"):
		return
	var location_id=session.token(id)["location_id"]
	var place_evidence="Mara describes Willowfen, a village. Willowfen lies north of Oak Inn. The Willow Road connects Oak Inn and Willowfen."
	var npc_evidence="Tessa, the weaver, is here."
	var response=combined(place_evidence+" "+npc_evidence)
	response["geography"]["facts"]=[
		{"kind":"place","subject":{"id":null,"local_key":"willowfen"},"name":"Willowfen","place_kind":"village","parent":null,"region":null,"position":null,"precision":"provisional","uncertainty_miles":null,"elevation_feet":null,"terrain":null,"footprint":[],"population":null,"occupancy":"unknown","asset_id":null,"description":null,"visibility":"player","evidence":place_evidence},
		{"kind":"npc_description","subject":{"id":null,"local_key":"tessa"},"location":{"id":location_id,"local_key":null},"name":"Tessa","occupation":"weaver","visibility":"player","evidence":npc_evidence}
	]
	if "--dm-map" in OS.get_cmdline_user_args():
		expect(ctrl.adapter.transport.supplied_schema.is_empty(),"Adventure narrator uses prose transport")
		var sent_prompt: String = outbound.back()["prompt"]
		expect(sent_prompt.contains(NARRATOR.WORLD_AUTHORITY),"Adventure prompt protects world authority even with editable guidance")
		var body = preload("res://systems/gemini.gd").request_payload(sent_prompt)
		var serialized: Dictionary = JSON.parse_string(JSON.stringify(body))
		var sent_text: String = serialized["contents"][0]["parts"][0]["text"]
		var context_line = sent_text.get_slice("TABLE NOTES:\n",1).get_slice("\n",0)
		var dm: Dictionary = JSON.parse_string(context_line)
		expect(serialized["contents"].size()==1 and sent_text==sent_prompt,"Gemini serializes the actual prompt as one stateless message")
		expect(dm["ACTION THIS TURN"]["original"]==input and dm["SCENE"]["location"]["id"]==location_id,"Serialized DM packet contains literal input and current location")
		expect(not dm.has("CHARACTER") and not sent_text.contains("owned_instances") and not sent_text.contains("slot_assignments"),"Routine bookkeeping omitted from serialized DM packet")
		print("Serialized dialogue DM prompt: %d characters" % sent_text.length())
		var origin = {"id":location_id,"local_key":null}
		var village = {"id":null,"local_key":"willowfen"}
		response["geography"]["facts"].append({"kind":"relationship","from":origin,"to":village,"relation_kind":"relative","direction":"north","distance_miles":null,"precision":"provisional","visibility":"player","evidence":"Willowfen lies north of Oak Inn."})
		response["geography"]["facts"].append({"kind":"route","subject":{"id":null,"local_key":"willow-road"},"from":origin,"to":village,"name":"Willow Road","route_kind":"road","precision":"provisional","distance_miles":null,"points":[],"visibility":"player","evidence":"The Willow Road connects Oak Inn and Willowfen."})
	if "--dm-map" in OS.get_cmdline_user_args():
		var uncertainty = "Willowfen might be south of Oak Inn."
		response["text"]+=" "+uncertainty
		response["geography"]["facts"].append({"kind":"relationship","from":{"id":location_id,"local_key":null},"to":{"id":null,"local_key":"willowfen"},"relation_kind":"relative","direction":"south","distance_miles":null,"precision":"provisional","visibility":"player","evidence":uncertainty})
		reply(response["text"])
		if not await pump("inbound"):
			return
		expect(outbound.back()["prompt"].contains("Map updates belong in geography.facts"),"Return translator receives map contract")
		reply({"geography":{"facts":response["geography"]["facts"]}})
		if not await pump("map"):
			return
		reply({})
	else:
		reply(response)
	if not await pump("idle"):
		return
	expect(outbound.size()-calls==(4 if "--dm-map" in OS.get_cmdline_user_args() else 3),"Persistent world turn uses shared translation, plain DM and mapper only for geographic proposals")
	var after=durable_snapshot(id)
	expect(after["actor"]==before["actor"] and after["owned"]==before["owned"],"Descriptive world creation preserves player mechanics")
	var statements=[
		SQL.stmt("SELECT l.id,l.kind,w.source_event_id FROM locations l JOIN world_places w ON w.location_id=l.id WHERE l.name=?",["Willowfen"]),
		SQL.stmt("SELECT a.id,a.location_id,a.payload,w.source_event_id FROM actors a JOIN world_links w ON w.actor_id=a.id WHERE a.kind='npc' AND json_extract(a.payload,'$.name')=?",["Tessa"])
	]
	var persisted=SQL.run(base.path_for(id),statements,true)
	if not expect(persisted.get("ok",false),"Read campaign-local persisted world records"):
		return
	var results=persisted.get("results",[])
	if not expect(results.size()==2,"World record query results"):
		return
	var places: Array=results[0]
	var npcs: Array=results[1]
	if not expect(places.size()==1 and npcs.size()==1,"Exactly one persisted village and NPC"):
		return
	expect(not str(places[0]["id"]).is_empty() and places[0]["kind"]=="village" and places[0]["source_event_id"]!=null,"Village stable identity and committed source")
	expect(not str(npcs[0]["id"]).is_empty() and npcs[0]["location_id"]==location_id and npcs[0]["source_event_id"]!=null,"NPC stable identity and local campaign source")
	var npc=JSON.parse_string(npcs[0]["payload"])
	expect(npc is Dictionary and npc.get("id")==npcs[0]["id"] and npc.get("occupation")=="weaver","NPC persisted identity and occupation")
	expect(SQL.run(base.path_for(id),statements,true)==persisted,"World identities stable on independent SQLite read")
	if "--dm-map" in OS.get_cmdline_user_args():
		var map = preload("res://world/world_store.gd").new().map_view(id)
		if not expect(map.get("ok",false),"Read committed Godot map"):
			return
		var village_id = places[0]["id"]
		expect(map["locations"].any(func(row): return row["id"]==village_id and row["status"]=="reported" and row["x"]==null),"Reported place appears on map while coordinates remain unresolved")
		expect(map["routes"].any(func(row): return row["name"]=="Willow Road" and row["to_id"]==village_id),"Same-reply route reaches the committed map")
		expect(map["relationships"].any(func(row): return row["to_id"]==village_id and row["direction"]=="north"),"Same-reply relative direction reaches the committed map")
		var audited = session.read(session.token(id),[SQL.stmt("SELECT status FROM geography_audit WHERE json_extract(detail,'$.proposal.evidence')=?",["Willowfen might be south of Oak Inn."])])
		expect(audited.get("ok",false) and audited["sets"][0]==[{"status":"deferred"}],"Uncertain geography is audited without blocking narration")
		expect(not map["relationships"].any(func(row): return row["to_id"]==village_id and row["direction"]=="south") and ctrl.view["events"].any(func(row): return row.get("text")==response["text"]),"Map ignores the conflicting claim and the DM's full reply remains in chat")
		expect(session.token(id)["location_id"]==location_id,"Map update does not move the player")
		expect(not map["locations"].any(func(row): return row["name"]=="Crown Palace"),"Unadjudicated player world declaration does not enter the map")
		var groups = preload("res://cartography/map_model.gd").relative_neighbors(map)
		expect(groups.get(Vector2.UP,[]).any(func(row): return row["id"]==village_id),"Reported location is available north of the party in the unscaled sketch")
		workspace.show_tab("Map")
		for frame in range(60):
			await process_frame
			if not workspace.map_cache.is_empty():
				break
		expect(workspace.map_cache.get("locations",[]).any(func(row): return row["id"]==village_id),"Mounted sidebar loads newly committed location")
		await translated_map_travel(id,location_id,village_id,map["routes"].filter(func(row):return row["name"]=="Willow Road")[0]["id"])

func translated_map_travel(id: String,origin: String,destination: String,route: String) -> void:
	# Supply previously surveyed geometry in the disposable fixture. The
	# discovery translator did not invent coordinates for Willowfen.
	var seeded = SQL.run(base.path_for(id),[
		SQL.stmt("UPDATE locations SET x=0,y=0 WHERE id=?",[origin]),
		SQL.stmt("UPDATE locations SET x=0,y=3 WHERE id=?",[destination]),
		SQL.stmt("UPDATE world_places SET precision='approximate',uncertainty_miles=0.25 WHERE location_id IN (?,?)",[origin,destination]),
		SQL.stmt("UPDATE world_routes SET precision='approximate',distance_miles=3 WHERE id=?",[route]),
		SQL.stmt("INSERT INTO route_points(route_id,seq,x,y) VALUES(?,0,0,0),(?,1,0,3)",[route,route])
	])
	if not expect(seeded.get("ok",false),"Seed established travel survey"):
		return
	var state = session.token(id)
	var args = {"route_id":route,"destination_id":destination,"pace":"normal","fast_travel":false,"text":"Travel to the selected destination."}
	var request = {"schema_version":"2","request_id":session.make_id(),"campaign_id":id,"actor_id":state["actor_id"],"expected_revision":state["revision"],"kind":"travel","args":args}
	var calls = outbound.size()
	expect(ctrl.submit(request).get("ok",false),"Map route intent accepted")
	if not await pump("narrate"):
		return
	expect(ctrl.last_dm_packet["selected_travel"]==args and not ctrl.last_dm_packet["rules"].is_empty(),"Godot travel packet contains the chosen route, pace and written rules")
	var prose = "The Willow Road to Willowfen is clear of hazards, and the terrain is easy to cross."
	reply(prose)
	if not await pump("inbound"):
		return
	var approved = args.duplicate()
	approved.erase("text")
	approved["difficult"]=false
	reply({"travel":{"kind":"travel","args":approved,"evidence":prose}})
	if not await pump("narrate"):
		return
	expect(ctrl.inspect_dm_packet().get("arrival_page",{}).get("location",{}).get("name")=="Willowfen","Typed map travel provides a confirmed arrival briefing")
	if not await return_prose("The lane into Willowfen opens before you.",{}) or not await pump("idle"):
		return
	var reopened = preload("res://world/world_store.gd").new().map_view(id)
	expect(outbound.size()-calls==4 and reopened["party_location"]["id"]==destination and reopened["party_location"]["status"]=="visited","Typed map choice and verified arrival each use DM and shared return translation")
	expect(reopened["travel"].size()==1 and reopened["travel_points"].size()==2,"Committed geometry for the red route survives a new map-store read")



func geography_discovery_case(id: String) -> void:
	var rows=SQL.run(base.path_for(id),[SQL.stmt("SELECT id FROM locations WHERE name=?",["Willowfen"])],true)
	if not expect(rows.get("ok",false) and rows["results"][0].size()==1,"Existing named location"):
		return
	var village=rows["results"][0][0]["id"]
	var location=session.token(id)["location_id"]
	var before=durable_snapshot(id)
	var calls=outbound.size()
	var input="I ask about the road and look at the counter."
	workspace.composer.text=input
	workspace.submit_chat()
	if not await pump("interpret"):
		return
	reply({"kind":"conversation","args":{"text":input}})
	if not await pump("narrate"):
		return
	var evidence="An abandoned carved amber tally lies on the counter, free to take."
	var relation="Willowfen lies north of Oak Inn."
	var road="The Willow Road connects Oak Inn and Willowfen."
	var response=combined(relation+" "+road+" "+evidence)
	var from={"id":location,"local_key":null}
	var to={"id":village,"local_key":null}
	response["geography"]["facts"]=[
		{"kind":"relationship","from":from,"to":to,"relation_kind":"relative","direction":"north","distance_miles":null,"precision":"provisional","visibility":"player","evidence":relation},
		{"kind":"route","subject":{"id":null,"local_key":"willow-road"},"from":from,"to":to,"name":"Willow Road","route_kind":"road","precision":"provisional","distance_miles":null,"points":[],"visibility":"player","evidence":road}
	]
	var definition={"name":"Carved amber tally","category":"gear","description":"A carved amber tally.","unit_weight_lb":0.1,"cost_cp":1,"properties":[],"charges_max":null,"attunement_required":false}
	response["discoveries"]=[
		{"kind":"define_custom","evidence":evidence,"args":{"definition":definition,"official_equivalent_id":null}},
		{"kind":"loot_discover","evidence":evidence,"args":{"location_id":location,"name":"Counter discovery","items":[{"definition_id":"@0","quantity":1,"charges":null,"condition":"intact","attunement":"not_required"}],"coins":money(0)}}
	]
	var identity=ctrl.inflight.duplicate(true)
	reply(response)
	if not await pump("idle"):
		return
	var db=discovery_db_snapshot(id)
	await rejected_response(id,identity,response,false,"Duplicate definition and discovery response")
	expect(discovery_db_snapshot(id)==db,"Duplicate definition/discovery did not change persisted rows")
	ctrl.close_session()
	workspace.queue_free()
	ctrl.queue_free()
	await process_frame
	if not bind(id):
		return
	await wait_frames()
	expect(discovery_db_snapshot(id)==db,"Controller reopening preserves world, loot and event identities")
	expect(outbound.size()-calls==2,"Geography and discovery exactly two provider calls")
	var after=durable_snapshot(id)
	expect(after["actor"]==before["actor"] and after["owned"]==before["owned"],"Discovery does not grant resources")
	var persisted=SQL.run(base.path_for(id),[
		SQL.stmt("SELECT l.id,l.x,l.y,d.status FROM locations l JOIN world_discovery d ON d.location_id=l.id WHERE l.name=?",["Willowfen"]),
		SQL.stmt("SELECT from_id,to_id,direction FROM geographic_relationships WHERE from_id=? AND to_id=?",[location,village]),
		SQL.stmt("SELECT r.from_id,r.to_id,d.status FROM world_routes r JOIN world_discovery d ON d.route_id=r.id WHERE r.name=?",["Willow Road"]),
		SQL.stmt("SELECT request_id,request_payload,result_payload FROM gameplay_requests WHERE kind IN ('define_custom','loot_discover') AND status='committed' ORDER BY settled_revision")
	],true)
	if not expect(persisted.get("ok",false),"Persisted geography and discovery query"):
		return
	var result=persisted["results"]
	if not expect(result[0].size()==1 and result[1].size()==1 and result[2].size()==1 and result[3].size()==2,"Exact persisted world and discovery rows"):
		return
	expect(result[0][0]["id"]==village and result[0][0]["x"]==null and result[0][0]["y"]==null and result[0][0]["status"]=="reported","Stable reported village with unknown coordinates")
	expect(result[1][0]["direction"]=="north" and result[2][0]["from_id"]==location and result[2][0]["to_id"]==village and result[2][0]["status"]=="reported","Persisted relationship and untraveled route")
	var defined=JSON.parse_string(result[3][0]["result_payload"])
	var request=JSON.parse_string(result[3][1]["request_payload"])
	var settlement=session.settlement(id,result[3][1]["request_id"])
	expect(request["args"]["items"][0]["definition_id"]==defined["definition_id"] and request["args"]["location_id"]==location,"Proposal-local definition resolves to persistent ID at current location")
	expect(settlement.get("request")==request and request["campaign_id"]==id and request["request_id"]==result[3][1]["request_id"],"Exact durable transformed request")
	var source=session.source(session.token(id),request["args"]["source_event_id"])
	expect(source.get("kind")=="narration" and str(source.get("data",{}).get("text","")).contains(evidence),"Discovery binds committed narrative evidence")
	var loot=ctrl.view["interaction_extension"]["loot_containers"]
	expect(loot.size()==1 and loot[0]["items"][0]["name"]=="Carved amber tally","Discovered item remains in local loot")

func discovery_db_snapshot(id: String) -> Dictionary:
	return SQL.run(base.path_for(id),[
		SQL.stmt("SELECT * FROM gameplay_requests ORDER BY request_id"),
		SQL.stmt("SELECT * FROM locations ORDER BY id"),
		SQL.stmt("SELECT * FROM world_places ORDER BY location_id"),
		SQL.stmt("SELECT * FROM world_routes ORDER BY id"),
		SQL.stmt("SELECT * FROM actors ORDER BY id"),
		SQL.stmt("SELECT * FROM geographic_relationships ORDER BY id"),
		SQL.stmt("SELECT * FROM world_discovery ORDER BY id"),
		SQL.stmt("SELECT * FROM item_definitions ORDER BY id"),
		SQL.stmt("SELECT * FROM item_instances ORDER BY id"),
		SQL.stmt("SELECT * FROM loot_containers ORDER BY id"),
		SQL.stmt("SELECT * FROM events ORDER BY id"),
		SQL.stmt("SELECT * FROM story_history ORDER BY id")
	],true)

func discovery_negative_cases(id: String,sibling_id: String) -> void:
	var input="I look at the shelf."
	var evidence="A discarded copper token rests on the shelf."
	var location=session.token(id)["location_id"]
	var definition={"name":"Shelf copper token","category":"gear","description":"A copper token.","unit_weight_lb":0.1,"cost_cp":1,"properties":[],"charges_max":null,"attunement_required":false}
	var start=outbound.size()
	workspace.composer.text=input
	workspace.submit_chat()
	if not await pump("interpret"):
		return
	reply({"kind":"conversation","args":{"text":input}})
	if not await pump("narrate"):
		return
	ctrl.pause_discovery=true
	var response=combined(evidence)
	response["discoveries"]=[
		{"kind":"define_custom","evidence":evidence,"args":{"definition":definition,"official_equivalent_id":null}},
		{"kind":"loot_discover","evidence":evidence,"args":{"location_id":location,"name":"Shelf discovery","items":[{"definition_id":"@0","quantity":1,"charges":null,"condition":"intact","attunement":"not_required"}],"coins":money(0)}}
	]
	reply(response)
	await wait_frames()
	if not expect(ctrl.active().get("stage")=="post_story","Pause at committed narration"):
		return
	ctrl.step_discovery()
	await wait_frames()
	var original=ctrl.active().duplicate(true)
	if not expect(original.get("discovery_index")==1 and original.get("discovery_receipts",{}).has("0"),"First definition committed with provenance"):
		return
	var state=session.token(id)
	var rid=session.make_id()
	var args=ctrl.discovery_arguments(original,state,1,rid)
	if not expect(not args.is_empty(),"Legitimate transformed arguments reconstruct"):
		return
	var request=ctrl.tool_for(original["intent"],state,"loot_discover",args)
	request["request_id"]=rid
	original["story_request"]=request
	for label in ["forged provenance","item identifier","quantity","currency","location","source","cross campaign","legacy provenance"]:
		var job=original.duplicate(true)
		var req=job["story_request"]
		match label:
			"forged provenance":
				job["discovery_receipts"]["0"]["request_id"]=session.make_id()
			"item identifier":
				req["args"]["items"][0]["definition_id"]="dagger"
			"quantity":
				req["args"]["items"][0]["quantity"]=2
			"currency":
				req["args"]["coins"]["gp"]=10
			"location":
				req["args"]["location_id"]=session.make_id()
			"source":
				req["args"]["source_event_id"]=0
			"cross campaign":
				job["discovery_receipts"]["0"]["campaign_id"]=sibling_id
			"legacy provenance":
				job.erase("discovery_receipts")
		if not expect(ctrl.update_active(job),label+" persist disposable pending fixture"):
			return
		var before=durable_snapshot(id)
		var db=discovery_db_snapshot(id)
		var calls=outbound.size()
		expect(not ctrl.discovery_request_valid(req,job,session.token(id)),label+" shared validator rejects")
		ctrl.step_discovery()
		await wait_frames()
		var after=durable_snapshot(id)
		expect(after["actor"]==before["actor"] and after["owned"]==before["owned"] and after["revision"]==before["revision"],label+" resources and revision unchanged")
		expect(discovery_db_snapshot(id)==db,label+" no new settlement or world row")
		expect(after["view"].get("interaction_extension",{}).get("loot_containers")==before["view"].get("interaction_extension",{}).get("loot_containers"),label+" loot unchanged")
		expect(ctrl.active().get("discovery_index")==1 and ctrl.active().get("stage")=="retry",label+" cursor retained")
		expect(outbound.size()==calls,label+" no provider request")
	# Even genuine older narration cannot replace the exact action's source.
	var earlier=SQL.run(base.path_for(id),[SQL.stmt("SELECT id,payload FROM events WHERE kind='narration' AND id<>? AND json_extract(payload,'$.text') LIKE '%amber tally%' ORDER BY id DESC LIMIT 1",[original["narration_event_id"]])],true)
	if not expect(earlier.get("ok",false) and earlier["results"][0].size()==1,"Unrelated committed narration fixture"):
		return
	var wrong_source=original.duplicate(true)
	wrong_source["narration_event_id"]=int(earlier["results"][0][0]["id"])
	expect(not ctrl.committed_job_source(wrong_source,state),"Unrelated committed narration cannot authorize deferred work")
	if not expect(ctrl.update_active(wrong_source),"Persist unrelated narration pointer fixture"):
		return
	var source_db=discovery_db_snapshot(id)
	var source_calls=outbound.size()
	ctrl.step_discovery()
	await wait_frames()
	expect(ctrl.active().get("stage")=="retry" and ctrl.active().get("discovery_index")==1 and discovery_db_snapshot(id)==source_db and outbound.size()==source_calls,"Wrong source stopped before deferred writes")
	# A committed SQL row with the right ID but altered request is not a receipt.
	var altered=request.duplicate(true)
	altered["args"]["items"][0]["quantity"]=2
	var forged=SQL.run(base.path_for(id),[SQL.stmt("INSERT INTO gameplay_requests(request_id,actor_id,kind,expected_revision,status,request_payload,result_payload,settled_revision,event_id) VALUES(?,?,?,?,'committed',?,?,?,?)",[rid,request["actor_id"],request["kind"],request["expected_revision"],JSON.stringify(altered),JSON.stringify({}),request["expected_revision"],request["args"]["source_event_id"]])])
	if not expect(forged.get("ok",false),"Inject mismatched SQL settlement"):
		return
	if not expect(ctrl.update_active(original),"Persist pending request against forged settlement"):
		return
	var forged_before=durable_snapshot(id)
	var forged_db=discovery_db_snapshot(id)
	var forged_calls=outbound.size()
	ctrl.step_discovery()
	await wait_frames()
	expect(ctrl.active().get("stage")=="retry" and ctrl.active().get("discovery_index")==1,"Forged settlement cannot advance cursor")
	expect(durable_snapshot(id)==forged_before and discovery_db_snapshot(id)==forged_db,"Forged settlement cannot mutate authoritative state")
	expect(outbound.size()==forged_calls,"Forged settlement triggers no provider call")
	if not expect(SQL.run(base.path_for(id),[SQL.stmt("DELETE FROM gameplay_requests WHERE request_id=?",[rid])]).get("ok",false),"Remove disposable forged settlement"):
		return
	if not expect(ctrl.update_active(original),"Restore exact legitimate pending discovery"):
		return
	ctrl.step_discovery()
	await wait_frames()
	if not expect(ctrl.active().get("discovery_index")==2,"Legitimate discovery advances once"):
		return
	var settled=ctrl.active().duplicate(true)
	var before=durable_snapshot(id)
	var db=discovery_db_snapshot(id)
	# Replaying the exact already committed request must reconcile without a write.
	if not expect(ctrl.update_active(original),"Replay exact committed discovery"):
		return
	ctrl.step_discovery()
	await wait_frames()
	expect(ctrl.active().get("discovery_index")==2,"Duplicate reconciles exact cursor")
	expect(discovery_db_snapshot(id)==db and session.token(id)["revision"]==before["revision"],"Duplicate creates no settlement or world record")
	expect(REG.new().noncombat.read_owned(session.token(id),ctrl.actor_id)==before["owned"],"Duplicate grants no resources")
	expect(outbound.size()-start==2,"All discovery processing uses original two calls")
	ctrl.pause_discovery=false
	ctrl.step_discovery()
	await pump("idle")

func duplicate_world_envelope(id: String) -> void:
	var input="I ask about the nearby hamlets."
	var evidence="Mara describes Ashbrook, a village."
	var npc="Nell, the baker, is here."
	var calls=outbound.size()
	workspace.composer.text=input
	workspace.submit_chat()
	if not await pump("interpret"):
		return
	reply({"kind":"conversation","args":{"text":input}})
	if not await pump("narrate"):
		return
	var identity=ctrl.inflight.duplicate(true)
	var response=combined(evidence+" "+npc)
	response["geography"]["facts"]=[
		{"kind":"place","subject":{"id":null,"local_key":"ashbrook"},"name":"Ashbrook","place_kind":"village","parent":null,"region":null,"position":null,"precision":"provisional","uncertainty_miles":null,"elevation_feet":null,"terrain":null,"footprint":[],"population":null,"occupancy":"unknown","asset_id":null,"description":null,"visibility":"player","evidence":evidence},
		{"kind":"npc_description","subject":{"id":null,"local_key":"nell"},"location":{"id":session.token(id)["location_id"],"local_key":null},"name":"Nell","occupation":"baker","visibility":"player","evidence":npc}
	]
	reply(response)
	if not await pump("idle"):
		return
	var db=discovery_db_snapshot(id)
	var counts=SQL.run(base.path_for(id),[
		SQL.stmt("SELECT id FROM locations WHERE name='Ashbrook'"),
		SQL.stmt("SELECT id FROM actors WHERE kind='npc' AND json_extract(payload,'$.name')='Nell'")
	],true)
	expect(counts.get("ok",false) and counts["results"][0].size()==1 and counts["results"][1].size()==1,"Structured response creates one village and NPC")
	await rejected_response(id,identity,response,false,"Duplicate structured world envelope")
	expect(discovery_db_snapshot(id)==db,"Duplicate structured envelope preserves persisted world rows")
	expect(outbound.size()-calls==2,"Structured duplicate no extra provider calls")

func candidate_reopen(id: String) -> void:
	var input="I ask Mara to describe the bridge again."
	var calls=outbound.size()
	workspace.composer.text=input
	workspace.submit_chat()
	if not await pump("interpret"):
		return
	reply({"kind":"conversation","args":{"text":input}})
	if not await pump("narrate"):
		return
	ctrl.pause_reconcile=true
	var response=combined(TALK)
	reply(response)
	await wait_frames()
	if not expect(ctrl.active().get("stage")=="reconcile","Valid combined candidate persisted before reconciliation"):
		return
	var candidate=ctrl.active().duplicate(true)
	var hash_int=ctrl.canonical_outcome_hash({"roll":17,"nested":[2,{"spent":1}]})
	expect(not hash_int.is_empty() and hash_int==ctrl.canonical_outcome_hash({"roll":17.0,"nested":[2.0,{"spent":1.0}]}),"Outcome hash survives numeric JSON representation")
	expect(hash_int!=ctrl.canonical_outcome_hash({"roll":18,"nested":[2,{"spent":1}]}) and hash_int!=ctrl.canonical_outcome_hash({"roll":"17","nested":[2,{"spent":1}]}),"Outcome hash rejects changed roll and string coercion")
	var before=durable_snapshot(id)
	ctrl.close_session()
	workspace.queue_free()
	ctrl.queue_free()
	await process_frame
	if not bind(id) or not await pump("idle"):
		return
	expect(outbound.size()-calls==2,"Persisted candidate reconciled locally without another AI request")
	expect(session.token(id)["actor"]==before["actor"] and REG.new().noncombat.read_owned(session.token(id),ctrl.actor_id)==before["owned"],"Candidate recovery does not repeat mechanical changes")
	var result=session.settlement(id,candidate["tool"]["request_id"])
	expect(result.get("status")=="committed" and result.get("event_id")!=null,"Candidate recovery settled original receipt")

func actor_generation_reopen(id: String) -> void:
	var input="I look around the inn."
	var evidence="A cooper named Darrin stands beside the hearth."
	var calls=outbound.size()
	workspace.composer.text=input
	workspace.submit_chat()
	if not await pump("interpret"):
		return
	reply({"kind":"conversation","args":{"text":input}})
	if not await pump("narrate"):
		return
	ctrl.pause_discovery=true
	var response=combined(evidence)
	response["discoveries"]=[{"kind":"actor_generate","evidence":evidence,"args":{"template_ids":["commoner"],"existing_actor_id":null,"kind":"npc","name":"Darrin","occupation":"cooper","location_id":session.token(id)["location_id"],"visibility":"player","sheet_visibility":"private","possessions":[],"coins":money(0),"attitude":null}}]
	reply(response)
	await wait_frames()
	if not expect(ctrl.active().get("stage")=="post_story","Actor generation staged after committed narration"):
		return
	var job=ctrl.active().duplicate(true)
	var state=session.token(id)
	var rid=session.make_id()
	var args=ctrl.discovery_arguments(job,state,0,rid)
	if not expect(not args.is_empty(),"Actor generation reconstructs exact request"):
		return
	var req=ctrl.tool_for(job["intent"],state,"actor_generate",args)
	req["request_id"]=rid
	job["story_request"]=req
	if not expect(ctrl.update_active(job) and ctrl.prepare_review(req,"post_story"),"Persist and authorize actor generation"):
		return
	# Real registry transaction, deliberately stop before cursor acknowledgement.
	var created=ctrl.registry.execute(id,req,ctrl.review_tool)
	var settled=session.settlement(id,rid)
	if not expect(created.get("ok",false) and settled.get("status")=="committed","Actor generation committed before interrupted cursor"):
		return
	var db=discovery_db_snapshot(id)
	var actor_id=settled["result"]["actor_id"]
	ctrl.close_session()
	workspace.queue_free()
	ctrl.queue_free()
	await process_frame
	if not bind(id) or not await pump("idle"):
		return
	expect(discovery_db_snapshot(id)==db and session.settlement(id,rid)==settled,"Interrupted actor generation reused exact settlement")
	var rows=SQL.run(base.path_for(id),[SQL.stmt("SELECT actor_id FROM actor_instances WHERE generation_key=?",[rid])],true)
	expect(rows.get("ok",false) and rows["results"][0].size()==1 and rows["results"][0][0]["actor_id"]==actor_id,"Recovered actor has original persistent identity")
	expect(outbound.size()-calls==2,"Actor recovery requires no extra provider requests")

func legacy_unsettled_authorization(id: String) -> void:
	var state=session.token(id)
	var intent={"schema_version":"1","campaign_id":id,"actor_id":state["actor_id"],"expected_revision":state["revision"],"request_id":session.make_id(),"kind":"chat","args":{"text":"I wait one minute."}}
	var req=ctrl.tool_for(intent,state,"wait",{"seconds":60,"text":intent["args"]["text"]})
	var job={"intent":intent,"stage":"execute","tool":req,"attempt":{},"context_review":{"request":req,"revision":state["revision"],"attempt_id":session.make_id(),"report":{"disposition":"supported","intent_evidence":intent["args"]["text"],"context":[],"ruling":{"safe_nonmechanical":true,"seconds":60,"establish_clock":false},"reason":"Legacy assessment fixture."}}}
	expect(ctrl.policy.validate_assessment(req,job["context_review"]["report"],job,state).get("ok",false),"Legacy fixture otherwise has valid ruling shape")
	if not expect(ctrl.update_active(job),"Persist unsettled legacy authorization"):
		return
	var before=durable_snapshot(id)
	var calls=outbound.size()
	ctrl.advance()
	await wait_frames()
	expect(ctrl.active().get("stage")=="clarification" and durable_snapshot(id)==before and outbound.size()==calls,"Unsettled legacy report cannot authorize a write")
	expect(not session.settlement(id,req["request_id"]).get("found",false),"No settlement created from legacy authorization")
	ctrl.cancel()
	await pump("idle")

func context_memory_case(id: String,sibling_id: String) -> void:
	var builder=ctrl.context_builder
	var state=session.token(id)
	var first=builder.memory(state,session)
	if not expect(first.get("ok",false) and first["moves"].size()==10 and not first["recap"].is_empty(),"Ten completed moves and persisted recap"):
		return
	var reads=builder.memory_reads
	var metrics=SQL.metrics()
	expect(builder.memory(state,session)==first and builder.memory_reads==reads and SQL.metrics()==metrics,"Same revision memory cache avoids bridge call")
	var scene=ctrl.scene_context(state)
	var scene_reads=ctrl.scene_reads
	metrics=SQL.metrics()
	expect(scene.get("ok",false) and ctrl.scene_context(state)==scene and ctrl.scene_reads==scene_reads and SQL.metrics()==metrics,"Same revision scene cache avoids bridge calls")
	var original="  I ask Mara about the road, and the merchant.  "
	var calls=outbound.size()
	workspace.composer.text=original
	workspace.submit_chat()
	if not await pump("interpret"):
		return
	expect(ctrl.adapter.payload["intent"]["args"]["text"]==original and ctrl.adapter.payload["recent_moves"].size()==10,"Rules-Check receives original input and ten moves")
	expect(ctrl.adapter.payload["situational_context"]["travel"] and ctrl.adapter.payload["situational_context"]["trade"],"Situational context hints select travel and trade references")
	reply({"kind":"conversation","args":{"text":original}})
	if not await pump("narrate"):
		return
	expect(ctrl.adapter.payload["player_text"]==original and ctrl.adapter.payload["narrative_recap"]==first["recap"],"Storyteller receives unchanged input and durable recap")
	var response=combined("Mara points toward the Willow Road.")
	response["recap"]="Mara knows Willow Road; the party is still at Oak Inn."
	reply(response)
	if not await pump("idle"):
		return
	var latest=builder.memory(session.token(id),session)
	expect(latest.get("recap",{}).get("text")==response["recap"] and latest["moves"].size()==10 and latest["moves"].back()["player_text"]==original and latest!=first,"New revision refreshes ten moves and recap")
	expect(outbound.size()-calls==2,"Memory update adds no provider request")
	ctrl.close_session()
	workspace.queue_free()
	ctrl.queue_free()
	await process_frame
	if not bind(id):
		return
	expect(ctrl.context_builder.memory(session.token(id),session)==latest,"Recap and recent moves survive reopening")
	var before_full=workspace.full_refreshes
	var before_light=workspace.status_refreshes
	var composer_ref=workspace.composer
	ctrl.status="Fixture progress text only."
	ctrl.refresh()
	await wait_frames()
	expect(workspace.full_refreshes==before_full and workspace.status_refreshes>before_light and workspace.composer==composer_ref,"Status-only refresh preserves composer and workspace nodes")
	expect(not ctrl.context_builder.memory(session.token(sibling_id),session).get("ok",false),"Unmigrated sibling context cannot reuse active campaign memory")
	print("v027 metrics: ",JSON.stringify({"sql":SQL.metrics(),"context_reads":builder.memory_reads,"context_hits":builder.memory_hits,"scene_reads":ctrl.scene_reads,"scene_hits":ctrl.scene_hits,"gui_full":workspace.full_refreshes,"gui_status":workspace.status_refreshes,"provider_calls":outbound.size()}))

func wait_frames() -> void:
	for i in range(12):
		await process_frame

func combined(text: String) -> Dictionary:
	return {"text":text,"recap":"Recent narrative: "+text.left(2500),"geography":geography(),"story":[],"discoveries":[]}

func legacy_recovery_cases(id: String) -> void:
	for stage in ["critical","background","adjudicate"]:
		var text="I ask Mara about the old bridge."
		workspace.composer.text=text
		workspace.submit_chat()
		if not await pump("interpret"):
			return
		reply({"kind":"conversation","args":{"text":text}})
		if not await pump("narrate"):
			return
		var job=ctrl.active().duplicate(true)
		var request=job["tool"].duplicate(true)
		var rid=request["request_id"]
		var settled=session.settlement(id,rid)
		var receipt_before=ctrl.registry.resolver.store.receipt_by_id(id,settled["logical_turn_id"])
		var before=durable_snapshot(id)
		var calls=outbound.size()
		job["stage"]=stage
		job["attempt"]={}
		job["candidate"]={}
		job["critical_verified"]=false
		if not expect(ctrl.update_active(job),"Persist legacy "+stage+" fixture"):
			return
		ctrl.close_session()
		workspace.queue_free()
		ctrl.queue_free()
		await process_frame
		if not bind(id):
			return
		if stage=="adjudicate":
			await wait_frames()
			expect(outbound.size()==calls,"Legacy adjudication never dispatches provider")
			expect(session.settlement(id,rid)==settled,"Legacy adjudication preserves settlement")
			expect(session.token(id)["revision"]==before["revision"],"Legacy adjudication does not replay mechanics")
			ctrl.retry()
		if not await pump("narrate"):
			return
		expect(ctrl.active()["tool"]==request,"Legacy "+stage+" exact durable request")
		expect(session.settlement(id,rid)==settled and session.token(id)["revision"]==before["revision"],"Legacy "+stage+" no mechanical replay")
		expect(session.token(id)["actor"]==before["actor"],"Legacy "+stage+" unchanged actor")
		expect(outbound.size()-calls==1 and outbound.back()["stage"]=="narrate","Legacy "+stage+" Storyteller only")
		var identity=ctrl.inflight.duplicate(true)
		var response=combined(TALK)
		reply(response)
		if not await pump("idle"):
			return
		var after=session.settlement(id,rid)
		# A pending mechanical receipt becomes committed with a narration event.
		var receipt_after=ctrl.registry.resolver.store.receipt_by_id(id,settled["logical_turn_id"])
		expect(settled.get("status")=="accepted_pending" and after.get("ok",false) and after.get("status")=="committed" and session.same_request(after.get("request"),settled.get("request")) and session.typed_equal(after.get("logical_turn_id"),settled.get("logical_turn_id")) and after.get("event_id")!=null and receipt_before.get("found",false) and receipt_after.get("found",false) and session.typed_equal(receipt_before["receipt"]["results"],receipt_after["receipt"]["results"]) and session.typed_equal(session.token(id)["actor"],before["actor"]),"Legacy "+stage+" original settlement intact")
		await rejected_response(id,identity,response,false,"Legacy "+stage+" duplicate narration")

func authority_cases(id: String,shield: String) -> void:
	var text="I ask Mara what she knows."
	workspace.composer.text=text
	workspace.submit_chat()
	if not await pump("interpret"):
		return
	reply({"kind":"conversation","args":{"text":text}})
	if not await pump("narrate"):
		return
	var before=durable_snapshot(id)
	var calls=outbound.size()
	var identity=ctrl.inflight.duplicate(true)
	var malicious=combined("You gain 100 gold, ten daggers, full HP and temporary HP, a spell slot, a level and experience. Your shield vanishes and all conditions disappear.")
	malicious["mechanical_patch"]={"hp_current":99,"hp_temp":99,"coins":{"gp":100},"inventory":[{"definition_id":"dagger","quantity":10}],"equipment":{},"spellcasting":{"slots":{"1":{"spent":0}}},"experience":10000,"level":5,"conditions":[]}
	reply(malicious)
	await wait_frames()
	expect(session.token(id)["actor"]==before["actor"] and session.token(id)["revision"]==before["revision"],"Unauthorized structured mechanical patch rejected")
	expect(REG.new().noncombat.read_owned(session.token(id),ctrl.actor_id)==before["owned"],"Unauthorized inventory and ownership unchanged")
	expect(outbound.size()==calls,"Unauthorized patch does not trigger automatic review")
	if not ctrl.active().is_empty():
		ctrl.retry()
		if not await pump("narrate"):
			return
		reply(combined("Mara looks toward the hearth."))
		if not await pump("idle"):
			return
	expect(session.token(id)["actor"]==before["actor"],"Narration recovery leaves mechanical actor unchanged")
	# A valid envelope with unsupported prose claims must not mutate mechanics.
	workspace.composer.text=text
	workspace.submit_chat()
	if not await pump("interpret"):
		return
	reply({"kind":"conversation","args":{"text":text}})
	if not await pump("narrate"):
		return
	before=durable_snapshot(id)
	calls=outbound.size()
	reply(combined(malicious["text"]))
	if not await pump("idle"):
		return
	expect(session.token(id)["actor"]==before["actor"],"Prose claims cannot alter HP, currency, equipment, slots, level or conditions")
	expect(REG.new().noncombat.read_owned(session.token(id),ctrl.actor_id)==before["owned"],"Prose claims cannot grant inventory")
	expect(outbound.size()==calls,"Combined narration has no extra review")
	# Actual workspace intent handler, not a refresh or direct registry call.
	var equipped_before=workspace.equipped(shield)
	var revision=session.token(id)["revision"]
	calls=outbound.size()
	var result=workspace.request_intent("unequip",{"instance_id":shield,"slot":"shield"}) if equipped_before else workspace.request_intent("equip",{"instance_id":shield,"slot":"shield","grip":"one_handed"})
	expect(result.get("ok",false),"Workspace equipment intent accepted")
	if not await pump("idle"):
		return
	expect(outbound.size()==calls,"Deterministic equipment mutation zero transport calls")
	expect(workspace.equipped(shield)!=equipped_before,"Actual equipment assignment changed")
	expect(session.token(id)["revision"]>revision,"Equipment mutation advances revision")
	var owned=REG.new().noncombat.read_owned(session.token(id),ctrl.actor_id)
	expect(REG.new().noncombat.aggregate(owned).get("shield",{}).get("quantity",0)==1,"Shield ownership conserved")
	var persisted=session.token(id)["actor"].duplicate(true)
	ctrl.close_session()
	workspace.queue_free()
	ctrl.queue_free()
	await process_frame
	if not bind(id):
		return
	expect(session.token(id)["actor"]==persisted and workspace.equipped(shield)!=equipped_before,"Equipment persists after reopen")
	expect(outbound.size()==calls,"Equipment reopen no provider calls")

func durable_snapshot(id: String) -> Dictionary:
	var state=session.token(id)
	var owned=REG.new().noncombat.read_owned(state,state["actor_id"])
	return {"revision":state["revision"],"actor":state["actor"],"owned":owned,"view":base.gameplay_view(id)}

func rejected_response(id: String,identity: Dictionary,value: Dictionary,interpret: bool,label: String) -> void:
	var before=durable_snapshot(id)
	var calls=outbound.size()
	var result=ctrl.receive_interpretation(identity,value,[]) if interpret else ctrl.receive(identity,value)
	expect(not result.get("ok",false),label+" rejected")
	await wait_frames()
	expect(durable_snapshot(id)==before,label+" authoritative state and public history unchanged")
	expect(outbound.size()==calls,label+" no additional transport calls")

func duplicate_response_cases(id: String,sibling_id: String) -> void:
	var text="I ask Mara about the bridge."
	workspace.composer.text=text
	workspace.submit_chat()
	if not await pump("interpret"):
		return
	var identity=ctrl.inflight.duplicate(true)
	var action={"kind":"conversation","args":{"text":text}}
	for field in ["request_id","campaign_id","attempt_id","revision"]:
		var wrong=identity.duplicate(true)
		wrong[field]=int(identity[field])-1 if field=="revision" else (sibling_id if field=="campaign_id" else session.make_id())
		await rejected_response(id,wrong,action,true,"Incorrect interpretation "+field)
	reply(action)
	if not await pump("narrate"):
		return
	await rejected_response(id,identity,action,true,"Duplicate settled interpretation")
	var narration_id=ctrl.inflight.duplicate(true)
	var narration=combined(TALK)
	for field in ["request_id","campaign_id","attempt_id","revision"]:
		var wrong=narration_id.duplicate(true)
		wrong[field]=int(narration_id[field])-1 if field=="revision" else (sibling_id if field=="campaign_id" else session.make_id())
		await rejected_response(id,wrong,narration,false,"Incorrect narration "+field)
	reply(narration)
	if not await pump("idle"):
		return
	await rejected_response(id,narration_id,narration,false,"Duplicate persisted narration")
	await rejected_response(id,identity,action,true,"Late settled interpretation")

func ration_quantity(id: String) -> int:
	var owned=REG.new().noncombat.read_owned(session.token(id),ctrl.actor_id)
	if not expect(owned.get("ok",false),"Read authoritative owned inventory"):
		return -1
	return int(REG.new().noncombat.aggregate(owned).get("rations-1-day",{}).get("quantity",0))

func interrupted_consumption(id: String) -> void:
	var instance=""
	for item in ctrl.view["interaction_extension"]["inventory_instances"]:
		if item["definition_id"]=="rations-1-day":
			instance=item["instance_id"]
			break
	var initial=ration_quantity(id)
	if not expect(initial>0 and not instance.is_empty(),"Initial ration available"):
		return
	var initial_revision=session.token(id)["revision"]
	var start=outbound.size()
	var text="I eat one of my daily rations."
	workspace.composer.text=text
	workspace.submit_chat()
	if not await pump("interpret"):
		return
	reply({"kind":"item_use","args":{"instance_id":instance,"quantity":1,"target_id":ctrl.actor_id},"assessment":{"disposition":"supported","intent_evidence":text,"context":[],"ruling":{},"reason":"Explicit self consumption of owned ration."}})
	if not await pump("narrate"):
		return
	var request=ctrl.active()["tool"].duplicate(true)
	var rid=request["request_id"]
	var settlement=session.settlement(id,rid)
	var committed_revision=session.token(id)["revision"]
	if not expect(settlement.get("status")=="committed" and settlement.get("request")==request and ration_quantity(id)==initial-1 and committed_revision>initial_revision,"Ration committed exactly once before narration"):
		return
	var old=ctrl.inflight.duplicate(true)
	ctrl.close_session()
	workspace.queue_free()
	ctrl.queue_free()
	await process_frame
	if not bind(id) or not await pump("narrate"):
		return
	expect(ctrl.active()["tool"]==request and session.settlement(id,rid)==settlement,"Recovery retains exact mechanical settlement")
	expect(ration_quantity(id)==initial-1 and session.token(id)["revision"]==committed_revision,"Recovery does not consume again or advance mechanical revision")
	expect(not ctrl.receive(old,{}).get("ok",false),"Interrupted transport identity rejected")
	reply(combined("You finish your ration."))
	if not await pump("idle"):
		return
	expect(ration_quantity(id)==initial-1,"Final inventory decreased exactly once")
	expect(session.settlement(id,rid)==settlement,"Original mechanical settlement unchanged after narration")
	expect(RECON.new().standalone_event(id,rid).get("found",false),"Recovered narration persisted")
	expect(outbound.size()-start==3,"One interpretation and two narration attempts across interruption")

func request_count_cases(id: String,shield: String) -> void:
	var start=outbound.size()
	workspace.composer.text=TALK
	workspace.submit_chat()
	if not await pump("interpret"):
		return
	reply({"kind":"conversation","args":{"text":TALK}})
	if not await pump("narrate"):
		return
	reply(combined(TALK))
	if not await pump("idle"):
		return
	expect(outbound.size()-start==2,"Conversation exactly two actual generate calls")
	start=outbound.size()
	workspace.composer.text=INPUT
	workspace.submit_chat()
	if not await pump("interpret"):
		return
	var rid=ctrl.inflight["request_id"]
	var equip={"kind":"equip","args":{"instance_id":shield,"slot":"shield","grip":"one_handed"},"assessment":{"disposition":"supported","intent_evidence":INPUT,"context":[],"ruling":{},"reason":"Owned shield and explicit equip intent."}}
	reply(equip)
	if not await pump("narrate"):
		return
	var settled=session.settlement(id,rid)
	expect(settled.get("status")=="committed" and workspace.actor["combat"]["armor_class"]==14,"Equip committed before narration")
	reply(combined("The shield settles against your arm."))
	if not await pump("idle"):
		return
	expect(outbound.size()-start==2 and session.settlement(id,rid)==settled,"Equip two calls and exact unchanged settlement")
	start=outbound.size()
	workspace.composer.text="Equip a shield I do not own."
	workspace.submit_chat()
	if not await pump("interpret"):
		return
	var before=session.token(id)
	var invalid=equip.duplicate(true)
	invalid["args"]["instance_id"]=session.make_id()
	invalid["assessment"]["intent_evidence"]="Equip a shield I do not own."
	reply(invalid)
	await wait_frames()
	expect(outbound.size()-start==1 and session.token(id)["actor"]==before["actor"],"Rejected equip one call and unchanged actor")
	# Clear only the rejected pending request using the production cancellation path.
	if not ctrl.active().is_empty():
		ctrl.cancel()
	await wait_frames()
	start=outbound.size()
	workspace.composer.text="Malformed response fixture"
	workspace.submit_chat()
	if not await pump("interpret"):
		return
	reply("not JSON")
	await wait_frames()
	expect(outbound.size()-start==1,"Malformed response never automatically resubmitted")
	if not ctrl.active().is_empty():
		ctrl.cancel()
	await wait_frames()
	start=outbound.size()
	ctrl.refresh()
	await wait_frames()
	expect(outbound.size()==start,"Deterministic workspace refresh zero provider calls")

# Historical safety scenarios retained for migration in 3b.3b/c.
# This function is not executed: its old provider protocol is obsolete.
func legacy_scenarios(id: String,shield: String,mara: String,master: String,original: Dictionary,b: Dictionary,sibling: Dictionary,players) -> void:
	workspace.composer.text=INPUT
	workspace.submit_chat()
	if not await pump("interpret"):
		finish()
		return
	var rid=ctrl.inflight["request_id"]
	var serial=ctrl.adapter.serial
	reply({"queries":[{"kind":"inventory","args":{"actor_id":ctrl.actor_id},"limit":8}]})
	if not await pump("interpret",serial):
		finish()
		return
	expect(ctrl.adapter.transport.prompt.contains(shield),"Real inventory enquiry feedback")
	serial=ctrl.adapter.serial
	reply({"kind":"equip","args":{"instance_id":shield}})
	if not await pump("interpret",serial):
		finish()
		return
	expect(ctrl.adapter.transport.prompt.contains("validation_error"),"Malformed typed request repaired")
	var equip={"kind":"equip","args":{"instance_id":shield,"slot":"shield","grip":"one_handed"}}
	serial=ctrl.adapter.serial
	reply(equip)
	if not await pump("interpret",serial):
		finish()
		return
	expect(ctrl.adapter.transport.prompt.contains("independent_pass"),"Second independent interpretation")
	reply(equip)
	if not await pump("adjudicate"):
		finish()
		return
	assess(INPUT)
	if not await pump("narrate"):
		finish()
		return
	expect(workspace.actor["combat"]["armor_class"]==14 and session.settlement(id,rid).get("status")=="committed","Real equip and committed GUI refresh")
	expect(ctrl.adapter.transport.prompt.contains(NARRATOR.load_prompt()) and ctrl.adapter.transport.prompt.contains(INPUT),"Existing editable prompt and exact original input")
	reply("You gain ten gold.")
	if not await pump("critical"):
		finish()
		return
	var omitted=ctrl.adapter.serial
	reply(report("You gain ten gold.",[claim("description","You gain ten gold.")]))
	if not await pump("critical",omitted):
		finish()
		return
	reply(report("You gain ten gold.",[claim("contradiction","You gain ten gold.")]))
	if not await pump("narrate"):
		finish()
		return
	expect(workspace.actor["coins"]["gp"]==5,"Invented grant blocked before display")
	reply(PROSE)
	if not await review_twice(PROSE,[claim("description","The shield settles against your arm."),claim("dialogue","That suits you",null,[mara]),claim("description","An abandoned carved amber tally lies on the counter, free to take."),claim("offer","Mara offers two gold pieces for your help.",null,[mara])]):
		finish()
		return
	expect(ctrl.view["interaction_extension"]["reviewed_preview"]==PROSE,"Early standalone preview")
	workspace.composer.text="Ask her about the bridge, then look around."
	workspace.submit_chat()
	await process_frame
	expect(not ctrl.view["interaction_extension"]["queued_text"].is_empty(),"Queued natural action")
	var old=ctrl.inflight.duplicate(true)
	ctrl.close_session()
	workspace.queue_free()
	ctrl.queue_free()
	await process_frame
	if not bind(id) or not await pump("background"):
		finish()
		return
	expect(not ctrl.receive(old,{}).get("ok",false),"Late prior-session output rejected")
	var definition={"name":"Carved amber tally","category":"gear","description":"A carved amber tally.","unit_weight_lb":0.1,"cost_cp":1,"properties":[],"charges_max":null,"attunement_required":false}
	var discovered=[{"kind":"define_custom","evidence":"An abandoned carved amber tally lies on the counter, free to take.","args":{"definition":definition,"official_equivalent_id":null}},{"kind":"loot_discover","evidence":"An abandoned carved amber tally lies on the counter, free to take.","args":{"location_id":session.token(id)["location_id"],"name":"Counter discovery","items":[{"definition_id":"@0","quantity":1,"charges":null,"condition":"intact","attunement":"not_required"}],"coins":money(0)}}]
	reply({"geography":geography(),"story":[],"discoveries":discovered})
	if not await pump("adjudicate"):
		finish()
		return
	var source_id=ctrl.active()["narration_event_id"]
	var pass_serial=ctrl.adapter.serial
	# Inject a valid-looking committed row under the deferred request ID but
	# with different arguments. Only this disposable DB is modified.
	var deferred_req=ctrl.active()["story_request"].duplicate(true)
	var other_req=deferred_req.duplicate(true)
	other_req["args"]["definition"]["name"]="Different fixture item"
	var forged=SQL.run(base.path_for(id),[SQL.stmt("INSERT INTO gameplay_requests(request_id,actor_id,kind,expected_revision,status,request_payload,result_payload,settled_revision,event_id) VALUES(?,?,?,?,'committed',?,?,?,?)",[deferred_req["request_id"],deferred_req["actor_id"],deferred_req["kind"],deferred_req["expected_revision"],JSON.stringify(other_req),JSON.stringify({"definition_id":"wrong-fixture-definition"}),deferred_req["expected_revision"],source_id])])
	if not expect(forged.get("ok",false),"Deferred mismatch fixture"):
		finish()
		return
	assess("An abandoned carved amber tally lies on the counter, free to take.",source_id,"An abandoned carved amber tally lies on the counter, free to take.")
	for frame in range(60):
		await process_frame
		if ctrl.active().get("stage")=="retry":
			break
	if not expect(ctrl.active().get("stage")=="retry" and ctrl.active().get("discovery_index")==0 and ctrl.active().get("story_request")==deferred_req,"Mismatched deferred settlement advanced discovery"):
		finish()
		return
	if not expect(SQL.run(base.path_for(id),[SQL.stmt("DELETE FROM gameplay_requests WHERE request_id=?",[deferred_req["request_id"]])]).get("ok",false) and ctrl.retry().get("ok",false),"Restore disposable fixture and retry"):
		finish()
		return
	if not await pump("adjudicate",pass_serial):
		finish()
		return
	assess("An abandoned carved amber tally lies on the counter, free to take.",source_id,"An abandoned carved amber tally lies on the counter, free to take.")
	if not await pump("interpret"):
		finish()
		return
	expect(ctrl.inflight["revision"]>old["revision"],"Queue uses latest committed state")
	expect(RECON.new().standalone_event(id,rid).get("found",false),"Source-linked standalone narration")
	var loot=ctrl.view["interaction_extension"]["loot_containers"]
	expect(loot.size()==1 and loot[0]["items"][0]["name"]=="Carved amber tally","Actual custom definition/discovery; no auto-pickup")
	var queued=ctrl.active()["intent"]["args"]["text"]
	var root_id=ctrl.inflight["request_id"]
	reply({"steps":[{"kind":"conversation","args":{"text":queued}},{"kind":"observe","args":{"text":queued}}]})
	if not await pump("narrate"):
		finish()
		return
	reply(TALK)
	if not await review_twice(TALK,[claim("dialogue","The bridge? A mason named Orrin built it."),claim("npc_action","She stares into the hearth, as though remembering an old argument.",null,[mara])]):
		finish()
		return
	reply({"geography":geography(),"story":[],"discoveries":[]})
	if not await pump("interpret"):
		finish()
		return
	expect(session.settlement(id,root_id).get("status")=="committed" and ctrl.active().get("completed_steps",[]).size()==1,"Dependent step waits for prior settlement")
	reply({"kind":"observe","args":{"text":queued}})
	if not await pump("narrate"):
		finish()
		return
	var sub_id=ctrl.active()["tool"]["request_id"]
	expect(sub_id!=root_id,"Distinct durable subrequest")
	reply(TALK)
	if not await review_twice(TALK,[claim("dialogue","The bridge? A mason named Orrin built it."),claim("npc_action","She stares into the hearth, as though remembering an old argument.",null,[mara])]):
		finish()
		return
	reply({"geography":geography(),"story":[],"discoveries":[]})
	if not await pump("idle"):
		finish()
		return
	expect(session.settlement(id,sub_id).get("status")=="committed","Dependent action committed once")
	# Real DM-originated accepted transfer. Prior offer had no inventory effect.
	expect(workspace.actor["coins"]["gp"]==5,"Offer/discovery never transferred currency")
	workspace.composer.text=ACCEPT
	workspace.submit_chat()
	if not await pump("interpret"):
		finish()
		return
	var transfer_root=ctrl.inflight["request_id"]
	reply({"kind":"conversation","args":{"text":ACCEPT}})
	if not await pump("narrate"):
		finish()
		return
	reply(PROPOSED)
	if not await pump("critical"):
		finish()
		return
	var proposal={"kind":"currency_transfer","args":{"from_actor_id":mara,"to_actor_id":ctrl.actor_id,"coins":money(2)},"consent":ACCEPT}
	var required=[claim("required_effect",PROPOSED,proposal,[mara,ctrl.actor_id])]
	var first_serial=ctrl.adapter.serial
	reply(report(PROPOSED,required))
	if not await pump("critical",first_serial):
		finish()
		return
	reply(report(PROPOSED,required))
	if not await pump("narrate"):
		finish()
		return
	expect(workspace.actor["coins"]["gp"]==5 and ctrl.view["interaction_extension"]["reviewed_preview"].is_empty(),"New completed claim hidden before settlement")
	reply(PENDING)
	if not await review_twice(PENDING,[claim("offer","Mara holds out two gold pieces.",null,[mara]),claim("dialogue","For your trouble",null,[mara])]):
		finish()
		return
	reply({"geography":geography(),"story":[],"discoveries":[]})
	if not await pump("adjudicate"):
		finish()
		return
	var continuation_id=ctrl.active()["consequence_request"]["request_id"]
	var pending_event=ctrl.active()["narration_event_id"]
	var old_review=ctrl.inflight.duplicate(true)
	expect(session.settlement(id,transfer_root).get("status")=="committed" and workspace.actor["coins"]["gp"]==5,"Original turn settled before transfer")
	ctrl.close_session()
	workspace.queue_free()
	ctrl.queue_free()
	await process_frame
	if not bind(id) or not await pump("adjudicate"):
		finish()
		return
	expect(ctrl.active()["consequence_request"]["request_id"]==continuation_id and not ctrl.receive(old_review,{}).get("ok",false),"Continuation ID and stale review on reopen")
	assess(ACCEPT,pending_event,"Mara holds out two gold pieces.")
	if not await pump("narrate"):
		finish()
		return
	expect(workspace.actor["coins"]["gp"]==7 and session.settlement(id,continuation_id).get("status")=="committed","Actual C3 transfer settles once")
	var npc_pack=REG.new().noncombat.read_owned(session.token(id),mara)
	expect(npc_pack.get("ok",false) and npc_pack["actor"]["coins"]["gp"]==1,"Sender debited exact quantity")
	ctrl.close_session()
	workspace.queue_free()
	ctrl.queue_free()
	await process_frame
	if not bind(id) or not await pump("narrate"):
		finish()
		return
	expect(workspace.actor["coins"]["gp"]==7 and ctrl.active()["tool"]["request_id"]==continuation_id,"Committed transfer not replayed on reopen")
	reply(TRANSFERRED)
	if not await review_twice(TRANSFERRED,[claim("receipt_claim","two gold pieces",{"path":["result","coins","gp"],"value":2},[mara,ctrl.actor_id]),claim("dialogue","A debt paid",null,[mara])]):
		finish()
		return
	reply({"geography":geography(),"story":[],"discoveries":[]})
	if not await pump("idle"):
		finish()
		return
	expect(RECON.new().standalone_event(id,continuation_id).get("found",false),"Verified continuation narration persisted")
	workspace.composer.text=DECLINE
	workspace.submit_chat()
	if not await pump("interpret"):
		finish()
		return
	reply({"kind":"conversation","args":{"text":DECLINE}})
	if not await pump("narrate"):
		finish()
		return
	reply(DECLINED)
	if not await review_twice(DECLINED,[claim("dialogue","Fair enough",null,[mara]),claim("npc_action","She puts her purse away.",null,[mara])]):
		finish()
		return
	reply({"geography":geography(),"story":[],"discoveries":[]})
	if not await pump("idle"):
		finish()
		return
	expect(workspace.actor["coins"]["gp"]==7,"Decline produces no extra transfer")
	# Definition-only reference to an actual NPC possession, never guessed ID.
	workspace.composer.text=ACCEPT_ITEM
	workspace.submit_chat()
	if not await pump("interpret"):
		finish()
		return
	reply({"kind":"conversation","args":{"text":ACCEPT_ITEM}})
	if not await pump("narrate"):
		finish()
		return
	reply(ITEM_PROPOSED)
	if not await pump("critical"):
		finish()
		return
	var item_proposal={"kind":"item_transfer","args":{"from_actor_id":mara,"to_actor_id":ctrl.actor_id,"definition_id":"dagger","quantity":1},"consent":ACCEPT_ITEM}
	var item_claims=[claim("required_effect",ITEM_PROPOSED,item_proposal,[mara,ctrl.actor_id])]
	var item_serial=ctrl.adapter.serial
	reply(report(ITEM_PROPOSED,item_claims))
	if not await pump("critical",item_serial):
		finish()
		return
	reply(report(ITEM_PROPOSED,item_claims))
	if not await pump("narrate"):
		finish()
		return
	reply(ITEM_PENDING)
	if not await review_twice(ITEM_PENDING,[claim("offer",ITEM_PENDING,null,[mara])]):
		finish()
		return
	reply({"geography":geography(),"story":[],"discoveries":[]})
	if not await pump("adjudicate"):
		finish()
		return
	var item_req=ctrl.active()["consequence_request"]
	expect(item_req["args"].has("instance_id") and not item_req["args"].has("definition_id"),"Locally resolved actual NPC instance")
	assess(ACCEPT_ITEM,ctrl.active()["narration_event_id"],ITEM_PENDING)
	if not await pump("narrate"):
		finish()
		return
	var owned=REG.new().noncombat.read_owned(session.token(id),mara)
	var player_pack=REG.new().noncombat.read_owned(session.token(id),ctrl.actor_id)
	var registry=REG.new()
	expect(owned.get("ok",false) and player_pack.get("ok",false) and registry.noncombat.aggregate(owned)["dagger"]["quantity"]==1 and registry.noncombat.aggregate(player_pack)["dagger"]["quantity"]==3,"Actual item quantity conserved")
	reply(ITEM_SETTLED)
	if not await review_twice(ITEM_SETTLED,[claim("receipt_claim","Mara passes the dagger across.",{"path":["result","quantity"],"value":1},[mara,ctrl.actor_id]),claim("dialogue","Keep it sharp",null,[mara])]):
		finish()
		return
	reply({"geography":geography(),"story":[],"discoveries":[]})
	if not await pump("idle"):
		finish()
		return
	expect(session.settlement(id,item_req["request_id"]).get("status")=="committed","Exact item transfer settlement")
	expect(players.load_record(master)==original and base.gameplay_view(b["id"])==sibling,"Master and sibling isolation")
	expect(not ctrl.adapter.metrics.is_empty(),"Mock call timing instrumentation")
	expect(not ctrl.timing_samples.is_empty(),"Controller context timing instrumentation")
	ctrl.close_session()
	workspace.queue_free()
	ctrl.queue_free()
	finish()

func corrective_build_case(id: String, npc_id: String) -> void:
	expect(NARRATOR.save_prompt("Adventure steering fixture").is_empty(),"Save Adventure guidance")
	expect(NARRATOR.save_prompt("Combat steering fixture",NARRATOR.COMBAT_KEY).is_empty(),"Save independent Combat guidance")
	var actor_id: String=ctrl.actor_id
	var adventure = pipeline_intent(id,"I pause beside the fireplace.")
	expect(ctrl.submit(adventure).get("ok",false),"Adventure action accepted")
	if not await pump("interpret"):
		return
	reply({})
	if not await pump("narrate"):
		return
	expect(outbound.back()["prompt"].contains("Adventure steering fixture") and not outbound.back()["prompt"].contains("Combat steering fixture"),"Adventure dispatch uses its own steering")
	reply({"text":"The mantel casts a blue shadow."})
	if not await pump("idle"):
		return
	var original = pipeline_intent(id,"I try to shape the sparks into a ring.")
	expect(ctrl.submit(original).get("ok",false),"Accept a free-form mechanical sequence")
	if not await pump("interpret"):
		return
	reply({})
	if not await pump("narrate"):
		return
	var serial: int=ctrl.adapter.serial
	reply({"mechanics":{"kind":"roll_dice","args":{"count":2,"sides":6,"modifier":0}}})
	if not await pump("narrate",serial):
		return
	var first_request: Dictionary = ctrl.active()["tool"].duplicate(true)
	var first = session.settlement(id,original["request_id"])
	if not expect(first.get("status")=="committed","First roll has a durable verified settlement"):
		return
	var total = first["result"]["rolls"][0]["total"]
	expect(outbound.back()["prompt"].contains('"total":'+str(int(total))),"Actual roll total returned to the DM")
	# Restart the controller after the roll and before the next command.
	ctrl.close_session()
	workspace.queue_free()
	ctrl.queue_free()
	await process_frame
	if not bind(id) or not await pump("narrate"):
		return
	expect(session.settlement(id,original["request_id"])==first and ctrl.active()["tool"]==first_request,"Reopen restores the original operation and roll")
	var current = session.token(id)
	var effect_args = {"actor_id":actor_id,"cost":"none","changes":[
		{"kind":"temporary_hp","target_id":actor_id,"amount":total},
		{"kind":"effect","target_id":actor_id,"effect_id":"spark-ring","description":"Ring of sparks","add":true}
	]}
	var rejected_args = effect_args.duplicate(true)
	rejected_args["changes"].append({"kind":"currency","denomination":"gp","amount":-9999})
	var rejected = {"schema_version":"2","campaign_id":id,"actor_id":actor_id,"expected_revision":current["revision"],"request_id":session.make_id(),"kind":"apply_mechanics","args":rejected_args}
	expect(not ctrl.registry.noncombat.apply_mechanics(id,rejected).get("ok",false) and session.token(id)["actor"]==current["actor"],"Invalid late change aborts the entire batch")
	serial=ctrl.adapter.serial
	reply({"mechanics":{"kind":"apply_mechanics","args":effect_args}})
	if not await pump("narrate",serial):
		return
	var second: Dictionary=ctrl.active()["tool"].duplicate(true)
	var second_settlement=session.settlement(id,second["request_id"])
	expect(second["request_id"]!=first_request["request_id"] and second_settlement.get("status")=="committed","Continuation uses a distinct committed operation ID")
	expect(session.token(id)["actor"]["combat"]["hp_temp"]==total,"Verified effects committed before final narration")
	var replay: Dictionary=ctrl.registry.noncombat.apply_mechanics(id,second)
	expect(replay.get("replayed",false) and session.settlement(id,second["request_id"])==second_settlement,"Identical replay returns the saved result")
	reply({"text":"The sparks settle into a ring."})
	if not await pump("idle"):
		return
	var fight=pipeline_intent(id,"I square up with Mara.")
	expect(ctrl.submit(fight).get("ok",false),"Combat entry accepted")
	if not await pump("interpret"):
		return
	reply({})
	if not await pump("narrate"):
		return
	serial=ctrl.adapter.serial
	reply({"mechanics":{"kind":"encounter_start","args":{"participant_ids":[actor_id,npc_id]}}})
	if not await pump("narrate",serial):
		return
	var initiative: Dictionary=session.encounter_read(id)["encounter"]
	expect(initiative["status"]=="active" and initiative["order"].size()==2 and initiative["active_actor_id"]==initiative["order"][0],"Godot settles initiative before the first Combat DM packet")
	expect_combat_initiative(id)
	var sent: String=outbound.back()["prompt"]
	expect(sent.contains("Combat steering fixture") and not sent.contains("Adventure steering fixture") and not sent.contains("blue shadow") and sent.contains(npc_id) and sent.contains("capabilities"),"Combat entry uses its own steering, participants and capabilities")
	reply({"text":"Mara raises her guard."})
	for frame in range(60):
		await process_frame
		var encounter: Dictionary=session.encounter_read(id).get("encounter",{})
		if encounter.get("status")=="active" and encounter.get("active_actor_id")==actor_id and ctrl.active().is_empty():
			var end_turn=pipeline_intent(id,"I let Mara make the first move.")
			expect(ctrl.submit(end_turn).get("ok",false),"Player can yield the turn through translation")
			if not await pump("interpret"):
				return
			reply({"direct_operation":{"kind":"encounter_advance","args":{"encounter_id":encounter["id"],"active_actor_id":actor_id}}})
			if not await pump("narrate"):
				return
			reply({"text":"Mara watches for an opening."})
			break
		if ctrl.active().get("automatic_combat",false):
			break
	if not await pump("interpret"):
		return
	expect(ctrl.active().get("automatic_actor_id")==npc_id,"Godot schedules the automatic NPC turn")
	reply({})
	if not await pump("narrate"):
		return
	serial=ctrl.adapter.serial
	reply({"mechanics":{"kind":"apply_mechanics","args":{"actor_id":npc_id,"cost":"bonus_action","changes":[{"kind":"effect","target_id":npc_id,"effect_id":"breath","description":"Steady breathing","add":true}]}}})
	if not await pump("narrate",serial):
		return
	reply({"text":"Mara steadies her breathing."})
	if not await pump("idle"):
		return
	expect(session.encounter_read(id).get("encounter",{}).get("active_actor_id")==actor_id,"Godot returns control after a bonus-only NPC action")

	var cast=pipeline_intent(id,"I send a mote of Fireball streaking toward Mara.")
	expect(ctrl.submit(cast).get("ok",false),"Contextual Fireball intent accepted")
	if not await pump("interpret"):
		return
	reply({"spells":["fireball"],"required_spells":["fireball"],"world":["Mara"]})
	if not await pump("narrate"):
		return
	var cast_packet: Dictionary=ctrl.inspect_dm_packet()
	var spell_facts: Array=cast_packet.get("lookup_facts",[]).filter(func(fact): return fact["category"]=="spells")
	expect(spell_facts.size()==1 and spell_facts[0]["records"][0]["desc"].size()>0 and 3 in spell_facts[0]["access"]["available_slot_levels"],"Written Fireball and actor-specific slot availability reach the DM")
	serial=ctrl.adapter.serial
	reply({"mechanics":{"kind":"roll_save","args":{"actor_id":npc_id,"ability":"dex","dc":14,"advantage":false,"disadvantage":false}}})
	if not await pump("narrate",serial):
		return
	expect_combat_initiative(id)
	var save: Dictionary=session.settlement(id,cast["request_id"])["result"]
	expect(save["actor_id"]==npc_id and save["success"] is bool,"Godot resolved the targeted saving throw")
	serial=ctrl.adapter.serial
	reply({"mechanics":{"kind":"roll_dice","args":{"count":8,"sides":6,"modifier":0}}})
	if not await pump("narrate",serial):
		return
	serial=ctrl.adapter.serial
	reply({"mechanics":{"kind":"apply_mechanics","args":{"actor_id":actor_id,"cost":"action","changes":[
		{"kind":"cast","spell_id":"fireball","source":"prepared","slot_level":3},
		{"kind":"damage","target_id":npc_id,"amount":{"roll":2,"half_on_save":1},"resistant":false,"vulnerable":false,"immune":false,"critical":false,"ordinary_monster":true,"knockout":false}
	]}}})
	if not await pump("narrate",serial):
		return
	var after_cast=session.token(id)
	var archive=session.read(after_cast,[SQL.stmt("SELECT location_id,outcome FROM npc_deaths WHERE actor_id=?",[npc_id])])
	expect(after_cast["actor"]["spellcasting"]["slots"]["3"]["spent"]==1 and archive.get("ok",false) and archive["sets"][0].size()==1,"One spell debit and NPC death committed together")
	reply({"text":"The flames fade and Mara lies motionless."})
	if not await pump("idle"):
		return
	for frame in range(60):
		if ctrl.view.get("combat_presentation",{}).has("outcome_id"):
			break
		await process_frame
	await process_frame
	var victory: AcceptDialog = workspace.victory_dialog
	if not expect(is_instance_valid(victory) and victory.visible,"Victory shows the loot selector"):
		return
	victory.canceled.emit()
	await process_frame
	await process_frame
	expect(session.pending_outcome(session.token(id)).get("encounter",{}).has("completion"),"Closing Victory preserves the pending outcome")
	victory=workspace.victory_dialog
	if not expect(is_instance_valid(victory) and victory.visible,"Victory reopens after cancellation"):
		return
	var spinners=victory.find_children("*","SpinBox",true,false)
	var take=outcome_button(victory,"Take selected & continue")
	if not expect(not spinners.is_empty() and is_instance_valid(take) and not take.disabled,"Victory offers enabled corpse loot controls"):
		return
	var before_loot: Array=session.token(id)["actor"]["inventory"]
	spinners[0].value=1
	take.pressed.emit()
	if not await pump("narrate"):
		return
	var after_loot: Array=session.token(id)["actor"]["inventory"]
	var before_units: int=0
	var after_units: int=0
	for row in before_loot:
		before_units+=int(row["quantity"])
	for row in after_loot:
		after_units+=int(row["quantity"])
	expect(after_units==before_units+1 and not is_instance_valid(workspace.victory_dialog),"One selected unit settles before Adventure aftermath")
	var aftermath: String=outbound.back()["prompt"]
	expect(aftermath.contains("Adventure steering fixture") and aftermath.contains("blue shadow") and aftermath.contains("VERIFIED AFTERMATH") and not aftermath.contains("steady breathing") and not aftermath.contains("flames fade"),"Aftermath resumes the Adventure conversation without combat prose")
	reply({"text":"The room falls quiet again."})
	if not await pump("idle"):
		return
	var look=pipeline_intent(id,"I look around the inn.")
	expect(ctrl.submit(look).get("ok",false),"Adventure resumes")
	if not await pump("interpret"):
		return
	reply({})
	if not await pump("narrate"):
		return
	expect(ctrl.inspect_dm_packet().get("npc_state",[]).any(func(row): return row["id"]==npc_id and row.get("status")=="dead"),"Adventure packet retains the retired NPC identity and death")
	reply({"text":"The fireplace still glows."})
	await pump("idle")
	if not failures.is_empty():
		return
	await corrective_location_case(id,npc_id)

func expect_combat_initiative(id: String) -> void:
	var prompt: String=outbound.back()["prompt"]
	var packet: Dictionary=JSON.parse_string(prompt.get_slice("TABLE NOTES:\n",1).get_slice("\n",0))
	var encounter: Dictionary=session.encounter_read(id)["encounter"]
	expect(packet.get("active_actor_id")==encounter["active_actor_id"] and (packet.get("initiative_order")==encounter["order"] if packet.get("turn")=="opening" else not packet.has("initiative_order")),"Serialized Combat DM packet carries the active combatant and only sends initiative on entry")

func corrective_location_case(id: String, retired_id: String) -> void:
	var at: Dictionary=session.token(id)
	var here: String=at["location_id"]
	var village: String=session.make_id()
	var route: String=session.make_id()
	var seed = SQL.run(base.path_for(id),[
		SQL.stmt("INSERT INTO locations(id,kind,name,payload) VALUES(?,'village','Bramblewick','{}')",[village]),
		SQL.stmt("INSERT INTO world_places(location_id,precision,public_description) VALUES(?,'provisional','A quiet village along the old lane.')",[village]),
		SQL.stmt("INSERT INTO world_discovery(id,location_id,status,visibility,first_event_id) VALUES(?,?,'reported','player',1)",[session.make_id(),village]),
		SQL.stmt("INSERT INTO world_routes(id,from_id,to_id,name,kind,precision,distance_miles,source_event_id) VALUES(?,?,?,'The Old Lane','road','provisional',1,1)",[route,here,village]),
		SQL.stmt("INSERT INTO world_discovery(id,route_id,status,visibility,first_event_id) VALUES(?,?,'reported','player',1)",[session.make_id(),route])
	])
	if not expect(seed.get("ok",false),"Seed disclosed location and traversable route in disposable save"):
		return
	var remove_effects = pipeline_intent(id,"I let the ring of sparks go out.")
	expect(ctrl.submit(remove_effects).get("ok",false),"Submit contextual end of effect")
	if not await pump("interpret"):
		return
	reply({})
	if not await pump("narrate"):
		return
	var serial: int=ctrl.adapter.serial
	reply({"mechanics":{"kind":"apply_mechanics","args":{"actor_id":at["actor_id"],"cost":"none","changes":[{"kind":"effect","target_id":at["actor_id"],"effect_id":"spark-ring","description":"Ring of sparks","add":false}]}}})
	if not await pump("narrate",serial):
		return
	reply({"text":"The sparks go out."})
	if not await pump("idle"):
		return
	for destination in [village,here]:
		var walk=pipeline_intent(id,"I follow the Old Lane out." if destination==village else "I return to Oak Inn along the Old Lane.")
		expect(ctrl.submit(walk).get("ok",false),"Submit ordinary travel")
		if not await pump("interpret"):
			return
		reply({})
		if not await pump("narrate"):
			return
		serial=ctrl.adapter.serial
		reply({"mechanics":{"kind":"travel","args":{"route_id":route,"destination_id":destination,"pace":"normal","fast_travel":false,"difficult":false}}})
		if not await pump("narrate",serial):
			return
		var dm: Dictionary=ctrl.inspect_dm_packet()
		expect(session.token(id)["location_id"]==destination and dm["location_brief"]["id"]==destination and ctrl.local_turns==0,"Arrival refreshes the live location memory from the committed destination")
		var has_retired: bool=dm["npc_state"].any(func(row): return row["id"]==retired_id and row.get("status")=="dead")
		expect(has_retired==(destination==here),"Return retrieves the relevant archived NPC without leaking it into another location")
		reply({"text":"The lane opens ahead."})
		if not await pump("idle"):
			return
	var before_refresh: Array=ctrl.local_memory["history"].duplicate(true)
	var calls: int=outbound.size()
	for turn in range(15):
		var wait_intent=pipeline_intent(id,"I look at the rafters again.")
		expect(ctrl.submit(wait_intent).get("ok",false),"Submit a normal Adventure turn")
		if not await pump("interpret"):
			return
		reply({})
		if not await pump("narrate"):
			return
		reply({"text":"An old beam creaks."})
		if not await pump("idle"):
			return
	expect(outbound.size()-calls==30 and ctrl.local_turns==0 and ctrl.local_memory["history"]!=before_refresh,"Fifteen normal requests refresh local history without extra provider calls")
	var hazard=pipeline_intent(id,"I jump down the crumbling well.")
	expect(ctrl.submit(hazard).get("ok",false),"Submit an exploration hazard")
	if not await pump("interpret"):
		return
	reply({})
	if not await pump("narrate"):
		return
	serial=ctrl.adapter.serial
	reply({"mechanics":{"kind":"apply_mechanics","args":{"actor_id":at["actor_id"],"cost":"none","changes":[{"kind":"damage","target_id":at["actor_id"],"amount":50,"resistant":false,"vulnerable":false,"immune":false,"critical":false,"ordinary_monster":false,"knockout":false}]}}})
	if not await pump("narrate",serial):
		return
	expect(SESSION.player_death_state(session.token(id),{})=="dead","Fatal exploration damage commits the same verified death state")
	reply({"text":"You die at the foot of the well."})
	if not await pump("settled"):
		return
	await process_frame
	var overlay=ctrl.death_overlay
	if not expect(is_instance_valid(overlay) and overlay.visible and not overlay.recovery_button.disabled,"Settled loss shows the enabled recovery choice"):
		return
	var final_choice=outcome_button(overlay,"The final chapter")
	if not expect(is_instance_valid(final_choice),"Loss also offers the final chapter"):
		return
	var final_requested: Array = []
	ctrl.death_choice_requested.connect(func(choice): final_requested.append(choice),CONNECT_ONE_SHOT)
	final_choice.pressed.emit()
	expect(final_requested==["final_chapter"],"Final Chapter sends the settled loss choice to campaign management")
	overlay.allow_retry()
	overlay.recovery_button.pressed.emit()
	if not await pump("narrate"):
		return
	var recovered = session.token(id)
	expect(recovered["location_id"]==village and recovered["actor"]["combat"]["hp_current"]==recovered["actor"]["combat"]["hp_max"] and SESSION.player_death_state(recovered,{})=="alive","Existing recovery returns to the last visited settlement and clears off-encounter death")
	reply({"text":"You wake in the village inn."})
	await pump("idle")

func outcome_button(parent: Node, prefix: String) -> Button:
	for node in parent.find_children("*","Button",true,false):
		if node.text.begins_with(prefix):
			return node
	return null

func escape_outcome_case(id: String,npc_id: String) -> void:
	var state=session.token(id)
	var actor_id: String=state["actor_id"]
	var start={"schema_version":"2","campaign_id":id,"actor_id":actor_id,"expected_revision":state["revision"],"request_id":session.make_id(),"kind":"encounter_start","args":{"participant_ids":[actor_id,npc_id]}}
	if not expect(session.encounter_start(id,start).get("ok",false),"Start escape fixture encounter"):
		return
	var e: Dictionary=session.encounter_read(id)["encounter"]
	if e["status"]=="initiative_pending":
		var order: Array=[]
		for group in e["groups"]:
			order.append_array(group["actor_ids"])
		var req={"schema_version":"2","campaign_id":id,"actor_id":actor_id,"expected_revision":session.token(id)["revision"],"request_id":session.make_id(),"kind":"encounter_order","args":{"encounter_id":e["id"],"order":order}}
		if not expect(session.encounter_order(id,req).get("ok",false),"Resolve initiative"):
			return
		e=session.encounter_read(id)["encounter"]
	var before=session.token(id)
	var end={"schema_version":"2","campaign_id":id,"actor_id":actor_id,"expected_revision":before["revision"],"request_id":session.make_id(),"kind":"encounter_complete","args":{"encounter_id":e["id"],"active_actor_id":e["active_actor_id"],"reason":"retreat"}}
	if not expect(session.encounter_complete(id,end).get("ok",false),"Commit escape"):
		return
	ctrl.refresh()
	for frame in range(10):
		await process_frame
		if is_instance_valid(ctrl.outcome_dialog):
			break
	var escape=ctrl.outcome_dialog
	if not expect(is_instance_valid(escape) and escape.visible and escape.title=="Escaped","Escape popup opens"):
		print("Escape fixture projection: ",ctrl.view.get("combat_presentation",{})," dialog=",escape," active=",ctrl.active().get("stage","idle"))
		return
	expect(outcome_button(escape,"Return to a known location")!=null,"Escape offers known location")
	await capture_outcome("retreat")
	escape.custom_action.emit("return")
	if not await pump("narrate"):
		return
	var aftermath: String=outbound.back()["prompt"]
	expect(aftermath.contains("VERIFIED AFTERMATH") and aftermath.contains('"result":"escape"'),"Escape hands a factual brief to Adventure")
	if not await return_prose("The party reaches a quiet stretch of road.",{}) or not await pump("idle"):
		return
	var after=session.token(id)
	expect(session.pending_outcome(after)["encounter"].is_empty() and outbound.size()==2,"Escape settles one Adventure brief plus shared return translation and clears the pending outcome")
	expect(after["location_id"]==before["location_id"] and after["actor"]==before["actor"],"Escape grants no travel, healing or items")
	var maps=workspace.find_children("*","Window",true,false).filter(func(window): return window.has_method("request_travel"))
	if expect(maps.size()==1,"Return button opens the map"):
		var map=maps[0]
		expect(map.intent_revision==int(after["revision"]) and map.intent_handler.is_valid(),"Escape opens the map after the committed Adventure brief with travel enabled")
