extends "res://persistence/gameplay_session.gd"
## Persistent story records. No generated plot, automatic quest acceptance,
## implicit mechanical relationship effects or private-to-public promotion.
const KINDS = ["overview","situation","quest","objective","relationship","animosity","repeat_offender","faction","debt","promise","unresolved_event","circumstance"]
const TERMINAL = ["completed","failed","abandoned","resolved","closed"]

func update_story(id: String,request: Dictionary,local_review: bool = false) -> Dictionary:
	var ctx = begin(id,request,"story_update",["record_id","identity_key","kind","title","description","status","visibility","certainty","location_id","parent_id","source_event_id","progress_current","progress_max","participants"])
	if not ctx.get("ok",false) or ctx.get("replayed",false):
		return ctx
	if not local_review:
		return fail("Trusted local story reconciliation required.")
	var a: Dictionary = request["args"]
	var state: Dictionary = ctx["state"]
	if (a["record_id"]!=null and not DTO.id_valid(a["record_id"])) or not DTO.bounded_text(a["identity_key"],128) or not a["kind"] in KINDS or not DTO.bounded_text(a["title"],120) or not DTO.bounded_text(a["description"],4000) or not a["visibility"] in ["player","private"] or not a["certainty"] in ["fact","rumour","attitude"] or not a["status"] in ["offered","active","completed","failed","abandoned","resolved","open","closed"] or (a["location_id"]!=null and not DTO.id_valid(a["location_id"])) or (a["parent_id"]!=null and not DTO.id_valid(a["parent_id"])) or not a["participants"] is Array or a["participants"].size()>32:
		return fail("Invalid story record.")
	if (a["kind"]=="overview" and a["identity_key"]!="campaign-overview") or (a["kind"]=="situation" and a["identity_key"]!="campaign-situation"):
		return fail("Overview and situation have fixed campaign identities.")
	if (a["progress_current"]==null)!=(a["progress_max"]==null) or (a["progress_current"]!=null and (not DTO.whole(a["progress_current"]) or not DTO.whole(a["progress_max"],1) or a["progress_current"]>a["progress_max"])):
		return fail("Invalid objective progress.")
	var event = source(state,a["source_event_id"])
	if event.is_empty() or (a["visibility"]=="player" and not public_source(event)):
		return fail("Story provenance or disclosure unavailable.")
	var queried = read(state,[SQL.stmt("SELECT * FROM story_records WHERE identity_key=? OR id=? ORDER BY id",[a["identity_key"],a["record_id"]]),SQL.stmt("SELECT l.id,d.visibility,d.status FROM locations l LEFT JOIN world_discovery d ON d.location_id=l.id WHERE l.id=?",[a["location_id"]]),SQL.stmt("SELECT id,kind,visibility,status FROM story_records WHERE id=?",[a["parent_id"]])])
	if not queried.get("ok",false):
		return queried
	var sets: Array = queried["sets"]
	if sets[0].size()>1 or (a["record_id"]!=null and (sets[0].size()!=1 or sets[0][0]["id"]!=a["record_id"])):
		return fail("Story identity ambiguous or unavailable.")
	if a["location_id"]!=null and (sets[1].size()!=1 or (a["visibility"]=="player" and (sets[1][0]["visibility"]!="player" or sets[1][0]["status"]=="unknown"))):
		return fail("Story location not established/disclosed.")
	if a["parent_id"]!=null and (sets[2].size()!=1 or (a["visibility"]=="player" and sets[2][0]["visibility"]!="player")):
		return fail("Story parent unavailable.")
	if a["kind"]=="objective" and (sets[2].size()!=1 or sets[2][0]["kind"]!="quest"):
		return fail("Objective must belong to a quest.")
	if a["kind"]!="objective" and a["parent_id"]!=null:
		return fail("Only objective-to-quest parent links currently supported.")
	var record_id = make_id()
	var old: Dictionary = {}
	if sets[0].size()==1:
		old=sets[0][0]
		record_id=old["id"]
		if old["identity_key"]!=a["identity_key"] or old["kind"]!=a["kind"] or old["parent_id"]!=a["parent_id"] or old["visibility"]!=a["visibility"] or old["certainty"]!=a["certainty"]:
			return fail("Established identity, disclosure and certainty preserved. Add a separately evidenced record.")
		if a["kind"] in ["quest","objective"] and old["status"] in TERMINAL and old["status"]!=a["status"]:
			return fail("Terminal history cannot be silently reopened.")
		if old["status"]=="active" and a["status"]=="offered":
			return fail("Quest cannot regress to offered.")
		var old_progress = DTO.sql_int(old["progress_current"])
		if old_progress!=null and (a["progress_current"]==null or a["progress_current"]<old_progress or a["progress_max"]!=DTO.sql_int(old["progress_max"])):
			return fail("Established objective progress cannot silently regress.")
		if a["kind"]=="quest" and old["status"]=="offered" and a["status"]=="active" and event["kind"]!="mechanical_receipt" and event["kind"]!="gameplay_change":
			return fail("Quest acceptance requires established player action, not narration alone.")
	elif a["kind"]=="quest" and a["status"]!="offered":
		return fail("New quest must be offered, never forced active.")
	if a["kind"]=="quest" and a["status"]=="completed":
		var incomplete = read(state,[SQL.stmt("SELECT id FROM story_records WHERE parent_id=? AND kind='objective' AND status<>'completed' LIMIT 1",[record_id])])
		if not incomplete.get("ok",false) or not incomplete["sets"][0].is_empty():
			return fail("Quest still has unresolved objectives.")
	if a["kind"]=="objective" and (a["identity_key"].begins_with("retrieve:") or a["identity_key"].begins_with("kill:")):
		if old.is_empty():
			if a["status"]=="completed" or (a["progress_current"]!=null and a["progress_current"]!=0):
				return fail("Bound objective progress must come from Godot.")
		elif a["status"]!=old["status"] or a["progress_current"]!=DTO.sql_int(old["progress_current"]) or a["progress_max"]!=DTO.sql_int(old["progress_max"]):
			return fail("Bound objective progress is mechanically authoritative.")
	if a["kind"]=="objective" and a["status"]=="completed" and a["progress_max"]!=null and a["progress_current"]!=a["progress_max"]:
		return fail("Objective progress incomplete.")
	var participants: Array = []
	for participant in a["participants"]:
		if not DTO.exact_keys(participant,["actor_id","role"]) or not DTO.id_valid(participant["actor_id"]) or not DTO.bounded_text(participant["role"],80) or participants.any(func(p): return p["actor_id"]==participant["actor_id"] and p["role"]==participant["role"]):
			return fail("Invalid participant.")
		var known = read(state,[SQL.stmt("SELECT a.id,a.kind,a.payload,i.visibility FROM actors a LEFT JOIN actor_instances i ON i.actor_id=a.id WHERE a.id=?",[participant["actor_id"]])])
		if not known.get("ok",false) or known["sets"][0].size()!=1:
			return fail("Story participant unavailable.")
		if a["visibility"]=="player":
			var actor = known["sets"][0][0]
			var data = JSON.parse_string(actor["payload"])
			if actor["kind"]!="player" and actor["visibility"]!="player":
				# Original opening NPCs use a committed source link, not public flag.
				var linked = read(state,[SQL.stmt("SELECT e.payload FROM world_links w JOIN events e ON e.id=w.source_event_id WHERE w.actor_id=? AND e.kind='narration' LIMIT 16",[participant["actor_id"]])])
				var disclosed = false
				if linked.get("ok",false) and data is Dictionary and data.get("descriptive_only")==true:
					for row in linked["sets"][0]:
						var e = JSON.parse_string(row["payload"])
						if e is Dictionary and e.get("text") is String and e["text"].contains(str(data.get("name",""))+" — "+str(data.get("occupation",""))) and (e.get("phase")=="opening" or (e.get("b4_reconciled")==true and data.get("public")==true)):
							disclosed=true
				if not disclosed:
					return fail("Participant disclosure unavailable.")
		participants.append(participant.duplicate(true))
	var rid = request["request_id"]
	var commands: Array = []
	if old.is_empty():
		commands.append(SQL.stmt("INSERT INTO story_records(id,kind,identity_key,title,description,status,visibility,certainty,location_id,parent_id,source_event_id,updated_event_id,progress_current,progress_max) VALUES(?,?,?,?,?,?,?,?,?,?,?,"+EVENT+",?,?)",[record_id,a["kind"],a["identity_key"],a["title"],a["description"],a["status"],a["visibility"],a["certainty"],a["location_id"],a["parent_id"],int(a["source_event_id"]),rid,a["progress_current"],a["progress_max"]]))
	else:
		commands.append(SQL.stmt("UPDATE story_records SET title=?,description=?,status=?,location_id=?,updated_event_id="+EVENT+",progress_current=?,progress_max=? WHERE id=?",[a["title"],a["description"],a["status"],a["location_id"],rid,a["progress_current"],a["progress_max"],record_id]))
	# Retain all prior states/participants in immutable history; current
	# participant set is a reviewed snapshot, not an irreversible overwrite.
	commands.append(SQL.stmt("DELETE FROM story_participants WHERE record_id=?",[record_id]))
	for participant in participants:
		commands.append(SQL.stmt("INSERT INTO story_participants(record_id,actor_id,role) VALUES(?,?,?)",[record_id,participant["actor_id"],participant["role"]]))
	commands.append(SQL.stmt("INSERT INTO story_history(record_id,event_id,request_id,snapshot) VALUES(?,"+EVENT+",?,?)",[record_id,rid,rid,JSON.stringify(a)]))
	if a["kind"]=="quest":
		# Keep B4 legacy quest projection compatible without overwriting an
		# unrelated established quest ID. C2 story record is the stable identity.
		var quest_payload = {"title":a["title"],"public":a["visibility"]=="player","public_description":a["description"] if a["visibility"]=="player" else "","story_record_id":record_id}
		if old.is_empty():
			commands.append(SQL.stmt("INSERT INTO quests(id,status,payload) VALUES(?,?,?)",[record_id,a["status"],JSON.stringify(quest_payload)]))
		else:
			commands.append(SQL.stmt("UPDATE quests SET status=?,payload=? WHERE id=?",[a["status"],JSON.stringify(quest_payload),record_id]))
		if a["location_id"]!=null:
			commands.append(SQL.stmt("INSERT INTO world_links(id,location_id,quest_id,source_event_id) VALUES(?,?,?,"+EVENT+")",[make_id(),a["location_id"],record_id,rid]))
	# Bind structured quest authoring keys in the same reviewed story write.
	if old.is_empty() and a["kind"]=="objective":
		var key: String=a["identity_key"]
		if key.begins_with("retrieve:"):
			var target=key.trim_prefix("retrieve:")
			var item=read(state,[SQL.stmt("SELECT id FROM item_instances WHERE id=? AND quantity=1",[target])])
			if not DTO.id_valid(target) or not item.get("ok",false) or item["sets"][0].size()!=1:
				return fail("Retrieval target must be an established unique instance.")
			commands.append(objective_binding_schema())
			commands.append(SQL.stmt("INSERT INTO objective_item_bindings(objective_id,instance_id,actor_id) VALUES(?,?,?)",[record_id,target,state["actor_id"]]))
		elif key.begins_with("kill:"):
			var target=key.trim_prefix("kill:")
			var actor=read(state,[SQL.stmt("SELECT id FROM actors WHERE id=? AND kind IN ('npc','enemy')",[target])])
			if not DTO.id_valid(target) or not actor.get("ok",false) or actor["sets"][0].size()!=1:
				return fail("Kill target must be an established actor.")
			commands.append(kill_binding_schema())
			commands.append(SQL.stmt("INSERT INTO objective_kill_bindings(objective_id,target_actor_id) VALUES(?,?)",[record_id,target]))
	if old.is_empty() and a["kind"]=="quest":
		for participant in participants:
			var role: String=participant["role"]
			if role.begins_with("reward_gp:"):
				var amount=role.trim_prefix("reward_gp:")
				if not amount.is_valid_int() or not DTO.whole(int(amount),1,1000000):
					return fail("Invalid promised gold reward.")
				commands.append(reward_binding_schema())
				commands.append(SQL.stmt("INSERT INTO quest_reward_bindings(quest_id,issuer_id,gp) VALUES(?,?,?)",[record_id,participant["actor_id"],int(amount)]))
	return _commit(ctx,commands,{"record_id":record_id},"Story record updated: "+a["title"]+".",a["visibility"])

# Trusted local binding only. A unique physical item must already exist.
func bind_retrieval_objective(id: String,request: Dictionary,local_review: bool=false) -> Dictionary:
	var ctx=begin(id,request,"objective_bind_item",["objective_id","instance_id"])
	if not ctx.get("ok",false) or ctx.get("replayed",false):
		return ctx
	if not local_review:
		return fail("Trusted objective binding required.")
	var a: Dictionary=request["args"]
	if not DTO.id_valid(a["objective_id"]) or not DTO.id_valid(a["instance_id"]):
		return fail("Invalid objective or item identity.")
	var known=read(ctx["state"],[SQL.stmt("SELECT o.id FROM story_records o JOIN story_records q ON q.id=o.parent_id WHERE o.id=? AND o.kind='objective' AND o.status IN ('offered','active') AND q.status IN ('offered','active') AND (o.progress_max IS NULL OR o.progress_max=1)",[a["objective_id"]]),SQL.stmt("SELECT id FROM item_instances WHERE id=? AND quantity=1",[a["instance_id"]])])
	if not known.get("ok",false) or known["sets"][0].size()!=1 or known["sets"][1].size()!=1:
		return fail("Objective or unique physical item unavailable.")
	return _commit(ctx,[objective_binding_schema(),SQL.stmt("INSERT INTO objective_item_bindings(objective_id,instance_id,actor_id) VALUES(?,?,?)",[a["objective_id"],a["instance_id"],ctx["state"]["actor_id"]])],{"objective_id":a["objective_id"]},"Retrieval objective bound.","private")

# Local quest authoring binds established identities, not prose guesses.
func bind_kill_objective(id: String,request: Dictionary,local_review: bool=false) -> Dictionary:
	var ctx=begin(id,request,"objective_bind_kill",["objective_id","target_actor_id"])
	if not ctx.get("ok",false) or ctx.get("replayed",false):
		return ctx
	if not local_review:
		return fail("Trusted objective binding required.")
	var a: Dictionary=request["args"]
	var known=read(ctx["state"],[SQL.stmt("SELECT o.id FROM story_records o JOIN story_records q ON q.id=o.parent_id WHERE o.id=? AND o.kind='objective' AND o.status IN ('offered','active') AND q.status IN ('offered','active') AND (o.progress_max IS NULL OR o.progress_max=1)",[a["objective_id"]]),SQL.stmt("SELECT id FROM actors WHERE id=? AND kind IN ('npc','enemy')",[a["target_actor_id"]])])
	if not known.get("ok",false) or known["sets"][0].size()!=1 or known["sets"][1].size()!=1:
		return fail("Objective or target unavailable.")
	return _commit(ctx,[kill_binding_schema(),SQL.stmt("INSERT INTO objective_kill_bindings(objective_id,target_actor_id) VALUES(?,?)",[a["objective_id"],a["target_actor_id"]])],{"objective_id":a["objective_id"]},"Kill objective bound.","private")

func bind_quest_reward(id: String,request: Dictionary,local_review: bool=false) -> Dictionary:
	var ctx=begin(id,request,"quest_bind_reward",["quest_id","issuer_id","gp"])
	if not ctx.get("ok",false) or ctx.get("replayed",false):
		return ctx
	if not local_review or not DTO.whole(request["args"]["gp"],1,1000000):
		return fail("Trusted positive gold reward required.")
	var a: Dictionary=request["args"]
	var known=read(ctx["state"],[SQL.stmt("SELECT id FROM story_records WHERE id=? AND kind='quest' AND status IN ('offered','active')",[a["quest_id"]]),SQL.stmt("SELECT id FROM actors WHERE id=? AND kind='npc'",[a["issuer_id"]])])
	if not known.get("ok",false) or known["sets"][0].size()!=1 or known["sets"][1].size()!=1:
		return fail("Quest or reward issuer unavailable.")
	return _commit(ctx,[reward_binding_schema(),SQL.stmt("INSERT INTO quest_reward_bindings(quest_id,issuer_id,gp) VALUES(?,?,?)",[a["quest_id"],a["issuer_id"],int(a["gp"])])],{"quest_id":a["quest_id"]},"Quest reward established.","private")

func claim_quest_reward(id: String,request: Dictionary,local_review: bool=false) -> Dictionary:
	var ctx=begin(id,request,"quest_claim_reward",["quest_id"])
	if not ctx.get("ok",false) or ctx.get("replayed",false):
		return ctx
	if not local_review:
		return fail("Verified player reward request required.")
	var state: Dictionary=ctx["state"]
	var qid=request["args"]["quest_id"]
	var known=read(state,[SQL.stmt("SELECT b.*,a.payload AS issuer_payload FROM quest_reward_bindings b JOIN story_records q ON q.id=b.quest_id JOIN actors a ON a.id=b.issuer_id WHERE b.quest_id=? AND b.claimed_event_id IS NULL AND q.status IN ('active','completed') AND a.kind IN ('npc','enemy') AND a.id<>? AND a.location_id=? AND EXISTS(SELECT 1 FROM story_records o WHERE o.parent_id=q.id AND o.kind='objective') AND NOT EXISTS(SELECT 1 FROM story_records o WHERE o.parent_id=q.id AND o.kind='objective' AND o.status<>'completed')",[qid,state["actor_id"],state["location_id"]])])
	if not known.get("ok",false) or known["sets"][0].size()!=1:
		return fail("Reward unavailable, already claimed or objectives incomplete.")
	var row: Dictionary=known["sets"][0][0]
	var issuer=JSON.parse_string(row["issuer_payload"])
	var player: Dictionary=state["actor"].duplicate(true)
	var gp=DTO.sql_int(row["gp"])
	if not issuer is Dictionary or not issuer.get("coins") is Dictionary or not player.get("coins") is Dictionary or gp==null or not DTO.whole(issuer["coins"].get("gp")) or not DTO.whole(player["coins"].get("gp")) or issuer["coins"]["gp"]<gp or not DTO.whole(int(player["coins"]["gp"])+gp):
		return fail("Reward funds unavailable.")
	var load=read(state,[SQL.stmt("SELECT COALESCE(SUM(i.quantity*d.unit_weight_lb),0) AS weight,COALESCE(SUM(CASE WHEN d.unit_weight_lb IS NULL THEN 1 ELSE 0 END),0) AS unknown FROM item_instances i JOIN item_definitions d ON d.id=i.definition_id WHERE i.actor_id=?",[state["actor_id"]])])
	if not load.get("ok",false) or load["sets"][0].size()!=1 or DTO.sql_int(load["sets"][0][0]["unknown"])!=0:
		return fail("Reward carrying weight unavailable.")
	var weight=DTO.sql_number(load["sets"][0][0]["weight"])
	var capacity=player.get("carrying_capacity_lb")
	if not DTO.number(weight,0,1000000000) or not DTO.number(capacity,0,1000000000):
		return fail("Reward carrying capacity unavailable.")
	for denomination in ["cp","sp","ep","gp","pp"]:
		if not DTO.whole(player["coins"].get(denomination)):
			return fail("Invalid carried currency.")
		weight+=float(player["coins"][denomination])/50.0
	if weight+float(gp)/50.0>float(capacity):
		return fail("Reward exceeds carrying capacity.")
	issuer["coins"]["gp"]-=gp
	player["coins"]["gp"]+=gp
	var rid=request["request_id"]
	var commands=[SQL.stmt("UPDATE actors SET payload=? WHERE id=?",[JSON.stringify(issuer),row["issuer_id"]]),SQL.stmt("UPDATE actors SET payload=? WHERE id=?",[JSON.stringify(player),state["actor_id"]]),SQL.stmt("UPDATE quest_reward_bindings SET claimed_event_id="+EVENT+" WHERE quest_id=? AND claimed_event_id IS NULL",[rid,qid]),SQL.stmt("UPDATE story_records SET status='completed',updated_event_id="+EVENT+" WHERE id=?",[rid,qid]),SQL.stmt("UPDATE quests SET status='completed' WHERE id=?",[qid]),SQL.stmt("INSERT INTO story_history(record_id,event_id,request_id,snapshot) VALUES(?,"+EVENT+",?,?)",[qid,rid,rid,JSON.stringify({"status":"completed","reward_claimed":true,"gp":gp})])]
	return _commit(ctx,commands,{"quest_id":qid,"reward_claimed":true,"gp":gp},"Quest reward collected.")
