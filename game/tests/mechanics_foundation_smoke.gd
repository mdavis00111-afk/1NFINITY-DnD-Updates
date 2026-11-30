extends "res://tests/noncombat_smoke.gd"
## Two-process M02 fixture. Uses the real SQLite stores in isolated user data.
const SHEET = preload("res://rules/mechanics_catalogue.gd")
const RECEIPT = preload("res://turns/mechanical_receipt.gd")
const JOURNAL = preload("res://gameplay/work_journal.gd")
const TRACE = preload("res://systems/turn_trace.gd")
const CHECKPOINT = "user://m02-fixture.json"

func run() -> void:
	var expected=OS.get_environment("INFINITY_TEST_USER_ROOT").trim_suffix("/")
	var actual=ProjectSettings.globalize_path("user://").trim_suffix("/")
	if expected.is_empty() or actual!=expected:
		push_error("M02 fixture requires an explicitly isolated user directory.")
		quit(2)
		return
	if OS.get_environment("INFINITY_QA_BAD_BUNDLE")=="1":
		expect(SHEET.load_bundle().get("code")=="catalogue_integrity","Corrupt bundle was not rejected")
		finish()
	elif OS.get_environment("INFINITY_QA_REOPEN")=="1":
		reopen()
	elif FileAccess.file_exists("user://players.db") or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(BASE.ROOT)):
		push_error("M02 fixture requires an empty isolated user directory.")
		quit(2)
	else:
		create_fixture()

func create_fixture() -> void:
	var first=SHEET.lookup("rule-sections","standard-exchange-rates",1)
	if not first.get("ok",false):
		expect(false,"Read-only catalogue failed: "+str(first))
		finish()
		return
	var profile: Dictionary=first["profile"]
	expect(not first["executable"] and profile["operations"].is_empty(),"Reference must never activate gameplay")
	expect(not SHEET.written_raw(profile["raw"]).is_empty(),"Pinned RAW lookup failed")
	var calls=SQL.metrics()["calls"]
	profile["raw"].clear()
	var exact=SHEET.lookup("rule-sections","standard-exchange-rates",1)
	expect(not exact.get("profile",{}).get("raw",{}).is_empty() and SQL.metrics()["calls"]==calls,"Catalogue cache or immutable copy failed")
	expect(SHEET.lookup("rule-sections","standard-exchange-rates",3).get("code")=="catalogue_missing","Unknown revision did not fail")
	expect(not SQL.run(SHEET.DATABASE,[SQL.stmt("DELETE FROM record")],true).get("ok",false),"Read-only transport accepted a write")
	var players=PLAYER.new()
	var master=players.make_id()
	var sheet=master_record(master)
	var picture=Image.create(8,8,false,Image.FORMAT_RGBA8)
	picture.fill(Color.SEA_GREEN)
	picture.save_png("user://m02-original.png")
	sheet["portrait"]=players.save_portrait(master,"user://m02-original.png")
	expect(not str(sheet["portrait"]).is_empty() and players.save_record(sheet).is_empty(),"Synthetic portrait and master save failed")
	var campaign=base.create_campaign("M02 disposable fixture",master,"tavern","standard")
	var damaged=base.create_campaign("M02 rejected migration fixture",master,"road","standard")
	if campaign.is_empty() or damaged.is_empty():
		expect(false,"Campaign fixtures unavailable")
		finish()
		return
	var id: String=campaign["id"]
	var damaged_path=base.path_for(damaged["id"])
	expect(SQL.run(damaged_path,[SQL.stmt("INSERT INTO meta(key,value) VALUES('gameplay_schema','999')")]).get("ok",false),"Unsupported schema fixture write failed")
	var damaged_hash=FileAccess.get_sha256(damaged_path)
	expect(not MIGRATION.new().ensure(damaged["id"]).get("ok",false) and FileAccess.get_sha256(damaged_path)==damaged_hash,"Failed migration changed unsupported save")
	var original=base.actor_record(id)
	var migration=MIGRATION.new().ensure(id)
	var second=MIGRATION.new().ensure(id)
	if not migration.get("ok",false) or not second.get("ok",false):
		expect(false,"Migration fixture rejected: "+str(migration)+" "+str(second))
		finish()
		return
	expect(migration.get("migrated",false) and not second.get("migrated",true) and base.actor_record(id)==original,"Repeated migration altered actor state")
	expect(not items(id).get("dagger","").is_empty() and players.load_record(master).get("portrait")==sheet["portrait"],"Equipment or custom portrait lost")
	var trace=TRACE.new(base.path_for(id))
	trace.set_context({"turn":1,"request_id":session.make_id()})
	SHEET.lookup("spells","not-packaged",0,base.path_for(id))
	expect(trace.export().contains("Mechanical catalogue coverage"),"Catalogue miss absent from Turn Log")
	trace.close()
	var roll=request(id,"roll_dice",{"count":2,"sides":6,"modifier":1})
	# The disposable worker can exit after COMMIT and before its response frame.
	var starts=SQL.metrics()["worker_starts"]
	var outcome=session.roll_requested_dice(id,roll)
	if OS.get_environment("INFINITY_TEST_DROP_ROLL_ACK")=="1":
		expect(SQL.metrics()["worker_starts"]>starts and outcome.get("replayed",false),"Lost SQLite acknowledgement did not recover by request ID")
	var settled=RECEIPT.read(id,roll["request_id"])
	if settled.get("status")!="committed":
		expect(false,"Standalone receipt unavailable: "+str(settled))
		finish()
		return
	var stale=roll.duplicate(true)
	stale["request_id"]=session.make_id()
	expect(not session.roll_requested_dice(id,stale).get("ok",false),"Stale request unexpectedly rolled")
	var conversation=request(id,"conversation",{"text":"Hello."})
	var pending=registry.execute(id,conversation,review)
	if pending.get("status")!="pending_narration":
		expect(false,"Adopted receipt unavailable: "+str(pending))
		finish()
		return
	var attempt=JOURNAL.new().read(id)
	var work: Dictionary=attempt["work"]
	work["active"]={"intent":conversation,"stage":"narrate","tool":conversation,"attempt":{}}
	expect(JOURNAL.new().write(id,attempt,work).get("ok",false),"Legacy pending journal write failed")
	var file=FileAccess.open(CHECKPOINT,FileAccess.WRITE)
	file.store_string(JSON.stringify({"campaign":id,"standalone":roll,"rolls":settled["rolls"],"adopted":conversation,"revision":session.token(id)["revision"]}))
	file.close()
	finish()

func reopen() -> void:
	var checkpoint = JSON.parse_string(FileAccess.get_file_as_string(CHECKPOINT))
	if not checkpoint is Dictionary:
		expect(false,"Missing M02 fixture checkpoint")
		finish()
		return
	var id: String=checkpoint["campaign"]
	var roll: Dictionary=checkpoint["standalone"]
	var standalone=RECEIPT.read(id,roll["request_id"])
	expect(standalone.get("status")=="committed" and standalone.get("rolls")==checkpoint["rolls"],"Restart lost committed dice")
	var fields=RECEIPT.table_fields(standalone,[{"field":"rolls","visibility":"table","selector":{"field":"rolls"}},{"field":"resources","visibility":"local","selector":{"field":"resources"}}])
	expect(fields.keys()==["rolls"],"Receipt selector leaked an unapproved field")
	var replay=session.roll_requested_dice(id,roll)
	expect(replay.get("replayed",false) and replay.get("result",{}).get("rolls")==checkpoint["rolls"],"Replay rolled twice or lost result")
	var altered=roll.duplicate(true)
	altered["args"]["modifier"]=2
	expect(not session.roll_requested_dice(id,altered).get("ok",false),"Mismatched replay accepted")
	expect(session.token(id)["revision"]==checkpoint["revision"],"Restart or replay moved campaign revision")
	var adopted: Dictionary=checkpoint["adopted"]
	var journal=JOURNAL.new().read(id)
	expect(journal.get("work",{}).get("active",{}).get("intent",{}).get("request_id")==adopted["request_id"],"Legacy pending journal lost")
	var pending=RECEIPT.read(id,adopted["request_id"])
	expect(pending.get("status")=="accepted_pending" and pending.get("table",{}).is_empty(),"Pending receipt exposed unconfirmed narration")
	var outcome=registry.recover(id,adopted["request_id"])
	expect(finish_turn(id,adopted,outcome),"Legacy adopted receipt did not settle")
	var settled=RECEIPT.read(id,adopted["request_id"])
	expect(settled.get("status")=="committed" and settled.get("logical_turn_id")!=null and not settled.get("outcomes",[]).is_empty(),"Adopted receipt projection failed: "+str(settled))
	finish()

func finish() -> void:
	for failure in failures:
		push_error(failure)
	print("M02 foundation failures: ",failures.size())
	quit(0 if failures.is_empty() else 1)
