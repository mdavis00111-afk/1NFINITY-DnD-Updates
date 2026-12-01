extends "res://tests/noncombat_smoke.gd"

const EFFECTS = preload("res://persistence/mechanical_effect_store.gd")
const CASTER = "11111111111111111111111111111111"
const TARGET = "22222222222222222222222222222222"
const REQUEST = "33333333333333333333333333333333"
const ENCOUNTER = "44444444444444444444444444444444"

func effect(key: String, revision: int) -> Dictionary:
	return {"id":key.repeat(32),"source_actor_id":CASTER,"source_request_id":REQUEST,
		"record_key":"spells/fixture/1","started_revision":revision,"concentration":true,"deadline_kind":"world_time",
		"deadline_second":120,"encounter_id":null,"boundary_actor_id":null,"deadline_round":null}

func count_conditions(db: String) -> int:
	var projected = SQL.run(db,[EFFECTS.active_conditions(TARGET)["statement"]],true)
	return projected["results"][0].size() if projected.get("ok",false) else -1

func run() -> void:
	var rules = PROFILE_CATALOGUE.lookup("rule-sections","casting-a-spell").get("profile",{})
	expect(EXECUTOR.concentration_save_dc(rules,3).get("dc")==10,"M05-concentration-minimum")
	expect(EXECUTOR.concentration_save_dc(rules,45).get("dc")==22,"M05-concentration-half-damage")
	expect(EXECUTOR.concentration_save_dc(rules,0).get("requires_save")==false,"M05-no-concentration-save-for-zero-damage")
	var db = "user://effect-storage-"+Crypto.new().generate_random_bytes(8).hex_encode()+".db"
	var initialized = SQL.run(db,[
		SQL.stmt("CREATE TABLE meta(key TEXT PRIMARY KEY,value TEXT NOT NULL)"),
		SQL.stmt("CREATE TABLE world_state(campaign_id TEXT PRIMARY KEY,pending_turn_id TEXT)"),
		SQL.stmt("CREATE TABLE actors(id TEXT PRIMARY KEY)"),
		SQL.stmt("CREATE TABLE encounters(id TEXT PRIMARY KEY)"),
		SQL.stmt("CREATE TABLE gameplay_requests(request_id TEXT PRIMARY KEY)"),
		SQL.stmt("INSERT INTO world_state VALUES('fixture','busy')"),
		SQL.stmt("INSERT INTO actors VALUES(?),(?)",[CASTER,TARGET]),
		SQL.stmt("INSERT INTO encounters VALUES(?)",[ENCOUNTER]),
		SQL.stmt("INSERT INTO gameplay_requests VALUES(?)",[REQUEST]),
	])
	expect(initialized.get("ok",false),"M05-effect-fixture-initialized")
	expect(not EFFECTS.ensure(db,"fixture").get("ok",false),"M05-effect-migration-requires-idle")
	SQL.run(db,[SQL.stmt("UPDATE world_state SET pending_turn_id=NULL")])
	if not EFFECTS.ensure(db,"fixture").get("installed",false):
		expect(false,"M05-effect-schema-install")
		finish()
		return
	expect(EFFECTS.ensure(db,"fixture").get("installed",false),"M05-effect-schema-reopen")
	var prior_db = "user://effect-storage-v1-"+Crypto.new().generate_random_bytes(8).hex_encode()+".db"
	var prior_steps = [
		SQL.stmt("CREATE TABLE meta(key TEXT PRIMARY KEY,value TEXT NOT NULL)"),
		SQL.stmt("CREATE TABLE world_state(campaign_id TEXT PRIMARY KEY,pending_turn_id TEXT)"),
		SQL.stmt("CREATE TABLE actors(id TEXT PRIMARY KEY)"),
		SQL.stmt("CREATE TABLE encounters(id TEXT PRIMARY KEY)"),
		SQL.stmt("CREATE TABLE gameplay_requests(request_id TEXT PRIMARY KEY)"),
		SQL.stmt("INSERT INTO world_state VALUES('fixture',NULL)"),
		SQL.stmt("INSERT INTO actors VALUES(?),(?)",[CASTER,TARGET]),
		SQL.stmt("INSERT INTO gameplay_requests VALUES(?)",[REQUEST]),
		SQL.stmt("INSERT INTO meta VALUES('mechanical_effect_schema','1')"),
	]
	prior_steps.append_array(EFFECTS.schema_statements(EFFECTS.SCHEMA))
	var prior_effect = EFFECTS.apply(effect("e",1),{TARGET:["poisoned"]})
	prior_steps.append_array(prior_effect["statements"])
	expect(SQL.run(prior_db,prior_steps).get("ok",false),"M05-version-one-fixture")
	expect(EFFECTS.ensure(prior_db,"fixture").get("installed",false) and count_conditions(prior_db)==1,"M05-repeat-save-migration-preserves-existing-effect")
	var original = effect("a",1)
	var first = EFFECTS.apply(original,{TARGET:["restrained"]})
	expect(first.get("ok",false) and SQL.run(db,first["statements"]).get("ok",false),"M05-first-concentration-installed")
	var unrelated = effect("b",2)
	unrelated["concentration"]=false
	unrelated["deadline_second"]=150
	var second = EFFECTS.apply(unrelated,{TARGET:["restrained"]})
	expect(SQL.run(db,second.get("statements",[])).get("ok",false) and count_conditions(db)==1,"M05-repeated-condition-projects-once")
	var replacement = effect("c",3)
	var third = EFFECTS.apply(replacement,{TARGET:["blinded"],CASTER:["prone"]})
	var repeat = EFFECTS.repeat_save(replacement["id"],CASTER,"turn_end","wis",13)
	third["statements"].append(repeat["statement"])
	expect(SQL.run(db,third.get("statements",[])).get("ok",false) and count_conditions(db)==2,"M05-concentration-replacement-preserves-unrelated-effect")
	var due = EFFECTS.due_repeat_saves(CASTER,"turn_end")
	var other_phase = EFFECTS.due_repeat_saves(CASTER,"turn_start")
	var triggers = SQL.run(db,[due["statement"],other_phase["statement"]],true)
	expect(triggers.get("ok",false) and triggers["results"][0].size()==1 and triggers["results"][0][0]["effect_id"]==replacement["id"] and triggers["results"][0][0]["dc"]=="13" and triggers["results"][1].is_empty(),"M05-repeat-save-exact-target-phase-dc")
	expect(not SQL.run(db,third.get("statements",[])).get("ok",false) and count_conditions(db)==2,"M05-retried-apply-rolls-back")
	var saved = EFFECTS.end_target(replacement["id"],CASTER,"successful_save",4)
	expect(SQL.run(db,[saved["statement"]]).get("ok",false) and count_conditions(db)==2,"M05-save-settles-only-selected-target")
	var after_save = SQL.run(db,[due["statement"]],true)
	expect(after_save.get("ok",false) and after_save["results"][0].is_empty(),"M05-settled-target-stops-repeat-save")
	var before = EFFECTS.expire_at_world_time(119,5)
	expect(SQL.run(db,[before["statement"]]).get("ok",false) and count_conditions(db)==2,"M05-clock-before-deadline")
	var expiry = EFFECTS.expire_at_world_time(120,6)
	expect(SQL.run(db,[expiry["statement"]]).get("ok",false) and count_conditions(db)==1,"M05-expired-condition-keeps-other-instance")
	var sources = SQL.run(db,[EFFECTS.active_condition_sources(TARGET)["statement"]],true)
	expect(sources.get("ok",false) and sources["results"][0].size()==1 and sources["results"][0][0]["effect_id"]==unrelated["id"] and sources["results"][0][0]["source_actor_id"]==CASTER,"M05-active-condition-exact-source-after-expiry")
	var repeated = EFFECTS.expire_at_world_time(120,7)
	expect(SQL.run(db,[repeated["statement"]]).get("ok",false),"M05-duplicate-tick-safe")
	var initiative = effect("d",8)
	initiative.merge({"deadline_kind":"turn_end","deadline_second":null,"encounter_id":ENCOUNTER,"boundary_actor_id":CASTER,"deadline_round":2},true)
	var timed = EFFECTS.apply(initiative,{TARGET:["frightened"]})
	expect(SQL.run(db,timed.get("statements",[])).get("ok",false) and count_conditions(db)==2,"M05-apply-initiative-deadline")
	var wrong_edge = EFFECTS.expire_at_initiative("turn_start",ENCOUNTER,2,CASTER,9)
	expect(SQL.run(db,[wrong_edge["statement"]]).get("ok",false) and count_conditions(db)==2,"M05-wrong-initiative-edge")
	var turn_end = EFFECTS.expire_at_initiative("turn_end",ENCOUNTER,2,CASTER,10)
	expect(SQL.run(db,[turn_end["statement"]]).get("ok",false) and count_conditions(db)==1,"M05-turn-end-expires-effect")
	var history = SQL.run(db,[
		SQL.stmt("SELECT ended_revision,end_reason FROM mechanical_effects WHERE id=?",[replacement["id"]]),
		SQL.stmt("PRAGMA integrity_check"),SQL.stmt("PRAGMA foreign_key_check"),
	],true)
	expect(history.get("ok",false) and history["results"][0].size()==1 and str(history["results"][0][0]["ended_revision"])=="6" and history["results"][0][0]["end_reason"]=="expired","M05-expiry-exactly-once")
	expect(history.get("ok",false) and history["results"][1][0]["integrity_check"]=="ok" and history["results"][2].is_empty(),"M05-effect-storage-integrity")
	finish()
