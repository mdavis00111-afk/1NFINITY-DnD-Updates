extends "res://tests/noncombat_smoke.gd"

const DECISIONS = preload("res://persistence/mechanical_decision_store.gd")
const ACTING = "11111111111111111111111111111111"
const CHOOSING = "22222222222222222222222222222222"
const REQUEST = "33333333333333333333333333333333"
const WINDOW = "encounter-1/round-2/target-end"
const DECISION = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"

func verify_in_new_process(db: String, expected: String) -> void:
	if expected=="pending":
		var pending = DECISIONS.pending_for_request(db,REQUEST)
		expect(pending.get("found",false) and not pending.get("settled",true),"M05-decision-pending-recovery")
		var window = pending.get("window",{})
		var continuation = pending.get("continuation",{})
		expect(window.get("acting_actor_id")==ACTING and window.get("choosing_actor_id")==CHOOSING and window.get("window_key")==WINDOW,"M05-decision-persists-actor-window")
		expect(continuation.get("remaining_ordinals")==[20.0,30.0] and continuation.get("effect_ids")==["b".repeat(32)],"M05-decision-persists-remaining-operations")
		expect(continuation.get("action_budget",{}).get("reaction")==true,"M05-decision-persists-action-budget")
	else:
		var window = DECISIONS.read_window(db,DECISION)
		var repeated = DECISIONS.accept_choice(window,CHOOSING,WINDOW,"roll")
		expect(repeated.get("replayed",false) and repeated.get("result",{}).get("face")==16 and repeated.get("revision")==6,"M05-settled-decision-replays-after-restart")
		expect(not DECISIONS.accept_choice(window,CHOOSING,WINDOW,"decline").get("ok",false),"M05-conflicting-replay-rejected")
	finish()

func check_new_process(db: String, expected: String) -> void:
	var output = []
	var arguments = ["--headless","--path",ProjectSettings.globalize_path("res://"),"--script","res://tests/m05_decision_smoke.gd","--",db,expected]
	var result = OS.execute(OS.get_executable_path(),arguments,output,true)
	expect(result==0 and not "\n".join(output).contains("ERROR:"),"M05-%s-in-fresh-process %s" % [expected,"\n".join(output)])

func run() -> void:
	var args = OS.get_cmdline_user_args()
	if args.size()==2:
		verify_in_new_process(args[0],args[1])
		return
	var db = "user://m05-decision-"+Crypto.new().generate_random_bytes(8).hex_encode()+".db"
	var setup = SQL.run(db,[
		SQL.stmt("CREATE TABLE meta(key TEXT PRIMARY KEY,value TEXT NOT NULL)"),
		SQL.stmt("CREATE TABLE world_state(campaign_id TEXT PRIMARY KEY,revision INTEGER,pending_turn_id TEXT)"),
		SQL.stmt("CREATE TABLE actors(id TEXT PRIMARY KEY)"),
		SQL.stmt("CREATE TABLE gameplay_requests(request_id TEXT PRIMARY KEY)"),
		SQL.stmt("CREATE TABLE fixture_effect(id INTEGER PRIMARY KEY)"),
		SQL.stmt("INSERT INTO world_state VALUES('fixture',5,NULL)"),
		SQL.stmt("INSERT INTO actors VALUES(?),(?)",[ACTING,CHOOSING]),
		SQL.stmt("INSERT INTO gameplay_requests VALUES(?)",[REQUEST]),
	])
	expect(setup.get("ok",false) and DECISIONS.ensure(db,"fixture").get("ok",false),"M05-decision-schema")
	var continuation = {"record_key":"spells/fixture/1","remaining_ordinals":[20,30],"effect_ids":["b".repeat(32)],
		"action_budget":{"action":false,"bonus_action":true,"reaction":true,"movement_spent":0},"options":["roll","decline"]}
	var source = {"id":DECISION,"request_id":REQUEST,"command_ordinal":1,"window_key":WINDOW,"kind":"saving_throw",
		"acting_actor_id":ACTING,"choosing_actor_id":CHOOSING,"opened_revision":5,"continuation":continuation}
	var reaction = source.duplicate(true)
	reaction["kind"]="reaction"
	reaction["continuation"]["action_budget"]["reaction"]=false
	expect(not DECISIONS.open_window(reaction).get("ok",false),"M05-exhausted-reaction-rejected")
	reaction["continuation"]["action_budget"]["reaction"]=true
	expect(DECISIONS.open_window(reaction).get("ok",false),"M05-eligible-reaction-window")
	var staged = DECISIONS.open_window(source)
	expect(staged.get("ok",false) and SQL.run(db,[staged["statement"]]).get("ok",false),"M05-open-exact-decision-window")
	check_new_process(db,"pending")
	var snapshot = DECISIONS.pending_for_request(db,REQUEST)
	expect(not DECISIONS.accept_choice(snapshot,ACTING,WINDOW,"roll").get("ok",false),"M05-wrong-choosing-actor")
	expect(not DECISIONS.accept_choice(snapshot,CHOOSING,"wrong","roll").get("ok",false),"M05-wrong-trigger-window")
	expect(not DECISIONS.accept_choice(snapshot,CHOOSING,WINDOW,"invented").get("ok",false),"M05-unlisted-decision")
	expect(not DECISIONS.settle(snapshot,CHOOSING,WINDOW,"roll",4,{}).get("ok",false),"M05-stale-decision-revision")
	var resolution = DECISIONS.settle(snapshot,CHOOSING,WINDOW,"roll",5,{"face":16,"success":true})
	if not resolution.get("ok",false):
		expect(false,"M05-prepare-decision-settlement")
		finish()
		return
	var batch: Array = resolution["statements"]
	var interrupted = batch.duplicate()
	interrupted.append(SQL.stmt("INSERT INTO fixture_effect VALUES(NULL),(1),(1)"))
	expect(not SQL.run(db,interrupted).get("ok",false) and DECISIONS.pending_for_request(db,REQUEST).get("found",false),"M05-interrupted-decision-rolls-back")
	batch.append(SQL.stmt("INSERT INTO fixture_effect VALUES(1)"))
	batch.append(SQL.stmt("UPDATE world_state SET revision=revision+1"))
	expect(SQL.run(db,batch).get("ok",false),"M05-decision-commits-with-verified-effect")
	expect(not SQL.run(db,batch).get("ok",false),"M05-duplicate-decision-batch-rejected")
	check_new_process(db,"settled")
	expect(not DECISIONS.pending_for_request(db,REQUEST).get("found",true),"M05-settled-decision-clears-pending-window")
	var integrity = SQL.run(db,[SQL.stmt("PRAGMA integrity_check"),SQL.stmt("PRAGMA foreign_key_check")],true)
	expect(integrity.get("ok",false) and integrity["results"][0][0]["integrity_check"]=="ok" and integrity["results"][1].is_empty(),"M05-decision-storage-integrity")
	finish()
