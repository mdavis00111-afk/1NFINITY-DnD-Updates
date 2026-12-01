extends "res://persistence/loot_store.gd"
## C3 standalone noncombat mutations. All effects/rolls created locally;
## C2 _commit is the only writer, with durable request/result + revision.
const CAT = preload("res://rules/catalog.gd")
const RAW = preload("res://turns/raw_mechanics.gd")
const PROGRESSION = preload("res://rules/mechanics.gd")
const PROJECTION = preload("res://persistence/interaction_projection.gd")
const PROTECTION = ["ring-of-protection","cloak-of-protection"]
const COMMAND_SHEET = preload("res://gameplay/translator_command_sheet.gd")
const PROFILES = preload("res://rules/mechanics_catalogue.gd")
const EXECUTOR = preload("res://rules/mechanical_executor.gd")
const ARMOR_SECONDS = {"Light":[60,60],"Medium":[300,60],"Heavy":[600,300],"Shield":[6,6]}
const MAX_ITEMS = 512
var prepared: Dictionary = {}
var catalogue = ITEMS.new()

func safe_actor(state: Dictionary) -> bool:
	var a = state["actor"]
	return RAW.actor_ready(a) and a["combat"]["conditions"].is_empty() and a["combat"]["exhaustion"]==0 and a.get("review_required",[]).is_empty()

func can_handle_loot(state: Dictionary) -> bool:
	var actor: Dictionary = state["actor"]
	return RAW.actor_ready(actor,false) and not actor["combat"]["conditions"].any(func(condition):
		return condition in ["incapacitated","paralyzed","petrified","stunned","unconscious"])

func quiet_context(state: Dictionary) -> bool:
	var q = read(state,[SQL.stmt("SELECT count(*) AS n FROM encounters WHERE status NOT IN ('resolved','completed','closed','defeated')")])
	return q.get("ok",false) and DTO.sql_int(q["sets"][0][0]["n"])==0

func allowed(ctx: Dictionary, clearance: Dictionary, scope: String) -> bool:
	return local_clearance(ctx["request"],clearance,scope) and safe_actor(ctx["state"]) and (quiet_context(ctx["state"]) or not shared_combat_budget(ctx).is_empty())

# Shared effects use the same handlers in exploration and encounters.
func shared_combat_budget(ctx: Dictionary) -> Dictionary:
	var req: Dictionary=ctx["request"]
	var args: Dictionary=req["args"]
	var state: Dictionary=ctx["state"]
	var budget="action"
	match req["kind"]:
		"spell_cast":
			var profile=PROFILES.lookup("spells",args["spell_id"]).get("profile",{})
			var cost=EXECUTOR.healing_spell_cost(profile)
			if cost.is_empty():
				return {}
			budget="bonus_action" if cost["bonus_action"] else "action"
		"resource_use":
			var params=class_healing_parameters(str(args["resource_id"]))
			if params.is_empty():
				return {}
			if params["bonus_action"]:
				budget="bonus_action"
		"item_use":
			pass
		"equip","quick_equip","swap","unequip":
			if args.get("slot")!="shield":
				return {}
		_:
			return {}
	var current=_encounter_read(state)
	if not current.get("ok",false) or current["encounter"].is_empty():
		return {}
	var e: Dictionary=current["encounter"].duplicate(true)
	if not encounter_spend_resource(e,state["actor_id"],budget):
		return {}
	return {"encounter":e,"raw":current["raw"],"budget":budget}

func read_owned(state: Dictionary, owner: String) -> Dictionary:
	var q = read(state,[
		SQL.stmt(PROJECTION.INSTANCE_SELECT+" WHERE i.actor_id=? ORDER BY i.id LIMIT ?",[owner,MAX_ITEMS+1]),
		SQL.stmt("SELECT slot,instance_id,grip FROM equipment_assignments WHERE actor_id=? ORDER BY slot",[owner]),
		SQL.stmt("SELECT instance_id FROM equipment_review WHERE actor_id=?",[owner]),
		SQL.stmt("SELECT item_id,quantity,payload FROM inventory WHERE actor_id=? ORDER BY item_id",[owner]),
		SQL.stmt("SELECT id,location_id,payload,kind FROM actors WHERE id=?",[owner])
	])
	if not q.get("ok",false):
		return {"ok":false,"code":"unconfirmed","error":q.get("error","Ownership read failed.")}
	var sets: Array = q["sets"]
	if sets[0].size()>MAX_ITEMS or not sets[2].is_empty() or sets[4].size()!=1:
		return fail("Incomplete ownership or unresolved legacy equipment; review required.")
	var actor = JSON.parse_string(sets[4][0]["payload"])
	if not actor is Dictionary or actor.get("id")!=owner or sets[4][0]["location_id"]!=state["location_id"]:
		return fail("Actor identity or local access unavailable.")
	var items: Dictionary = {}
	var definitions: Dictionary = {}
	for row in sets[0]:
		var qty = DTO.sql_int(row["quantity"])
		var def = {"id":row["definition_id"],"origin":row["origin"],"catalog_id":row["catalog_id"],"catalog_category":row["catalog_category"],"catalog_revision":row["catalog_revision"],"attributes":JSON.parse_string(row["attributes"]),"unit_weight_lb":DTO.sql_number(row["unit_weight_lb"])}
		if row["actor_id"]!=owner or not DTO.id_valid(row["id"]) or not DTO.bounded_text(def["id"],100) or not def["origin"] in ["custom","official","legacy_unresolved"] or qty==null or qty<1 or not def["attributes"] is Dictionary:
			return {"ok":false,"code":"invalid_data","error":"Invalid owned instance or item definition."}
		var item: Dictionary = row.duplicate(true)
		item["quantity"]=qty
		items[row["id"]]=item
		definitions[row["id"]]=def
	var assignments: Dictionary = {}
	for row in sets[1]:
		if not row["slot"] in UI.SLOTS or not row["grip"] in UI.GRIPS or assignments.has(row["slot"]) or not items.has(row["instance_id"]):
			return fail("Equipment assignment inconsistent.")
		assignments[row["slot"]]={"instance_id":row["instance_id"],"grip":row["grip"]}
	var mirror: Dictionary = {}
	for row in sets[3]:
		var qty = DTO.sql_int(row["quantity"])
		var payload = JSON.parse_string(row["payload"])
		if qty==null or qty<1 or not payload is Dictionary:
			return fail("Inventory mirror invalid.")
		payload["item_id"]=row["item_id"]
		payload["quantity"]=qty
		mirror[row["item_id"]]=payload
	var pack = {"ok":true,"owner":owner,"actor":actor,"raw_actor":sets[4][0]["payload"],"items":items,"definitions":definitions,"slots":assignments,"mirror":mirror,"raw_rows":sets[0],"raw_slots":sets[1],"raw_inventory":sets[3]}
	if not mirror_matches(pack):
		return fail("Ownership and normalized inventory mirror disagree.")
	return pack

func aggregate(pack: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for iid in pack["items"]:
		var row = pack["items"][iid]
		var key = row["definition_id"]
		if not result.has(key):
			result[key]={"item_id":key,"quantity":0,"equipped":false}
		result[key]["quantity"]+=int(row["quantity"])
		for slot in pack["slots"]:
			if pack["slots"][slot]["instance_id"]==iid:
				result[key]["equipped"]=true
	return result

func mirror_matches(pack: Dictionary) -> bool:
	var a = aggregate(pack)
	if a.size()!=pack["mirror"].size():
		return false
	for key in a:
		if not DTO.whole(a[key]["quantity"],1) or not pack["mirror"].has(key) or a[key]["quantity"]!=pack["mirror"][key]["quantity"] or a[key]["equipped"]!=pack["mirror"][key].get("equipped",false):
			return false
	return true

func owned_guards(pack: Dictionary) -> Array:
	var owner = pack["owner"]
	var batch: Array = [
		SQL.stmt("INSERT INTO meta(key,value) VALUES('c3_owned_guard',(SELECT 'ok' FROM actors WHERE id=? AND payload=? AND (SELECT count(*) FROM item_instances WHERE actor_id=?)=CAST(? AS INTEGER) AND (SELECT count(*) FROM equipment_assignments WHERE actor_id=?)=CAST(? AS INTEGER) AND (SELECT count(*) FROM inventory WHERE actor_id=?)=CAST(? AS INTEGER) AND NOT EXISTS(SELECT 1 FROM equipment_review WHERE actor_id=?)))",[owner,pack["raw_actor"],owner,pack["raw_rows"].size(),owner,pack["raw_slots"].size(),owner,pack["raw_inventory"].size(),owner]),
		SQL.stmt("DELETE FROM meta WHERE key='c3_owned_guard'")
	]
	for row in pack["raw_rows"]:
		batch.append(SQL.stmt("INSERT INTO meta(key,value) VALUES('c3_owned_guard',(SELECT 'ok' FROM item_instances i JOIN item_definitions d ON d.id=i.definition_id WHERE i.id=? AND i.actor_id=? AND i.definition_id=? AND i.quantity=CAST(? AS INTEGER) AND i.charges IS ? AND i.condition=? AND i.attunement=? AND d.attributes=? AND d.unit_weight_lb IS ?))",[row["id"],owner,row["definition_id"],row["quantity"],row["charges"],row["condition"],row["attunement"],row["attributes"],row["unit_weight_lb"]]))
		batch.append(SQL.stmt("DELETE FROM meta WHERE key='c3_owned_guard'"))
	for row in pack["raw_slots"]:
		batch.append(SQL.stmt("INSERT INTO meta(key,value) VALUES('c3_owned_guard',(SELECT 'ok' FROM equipment_assignments WHERE actor_id=? AND slot=? AND instance_id=? AND grip=?))",[owner,row["slot"],row["instance_id"],row["grip"]]))
		batch.append(SQL.stmt("DELETE FROM meta WHERE key='c3_owned_guard'"))
	for row in pack["raw_inventory"]:
		batch.append(SQL.stmt("INSERT INTO meta(key,value) VALUES('c3_owned_guard',(SELECT 'ok' FROM inventory WHERE actor_id=? AND item_id=? AND quantity=CAST(? AS INTEGER) AND payload=?))",[owner,row["item_id"],row["quantity"],row["payload"]]))
		batch.append(SQL.stmt("DELETE FROM meta WHERE key='c3_owned_guard'"))
	return batch

func weight(pack: Dictionary, actor: Dictionary) -> Variant:
	if not coin_map(actor.get("coins")):
		return null
	var load = 0.0
	for iid in pack["items"]:
		var w = pack["definitions"][iid]["unit_weight_lb"]
		if not DTO.number(w,0,1000000):
			return null
		load+=float(w)*int(pack["items"][iid]["quantity"])
	for denom in DENOMS:
		load+=float(actor["coins"][denom])/50.0
	return load

func mirror_commands(pack: Dictionary, actor: Dictionary) -> Array:
	var rows = aggregate(pack)
	var commands: Array = []
	for key in pack["mirror"]:
		if not rows.has(key):
			commands.append(SQL.stmt("DELETE FROM inventory WHERE actor_id=? AND item_id=?",[pack["owner"],key]))
	var updated: Array = []
	for key in rows:
		var row = pack["mirror"].get(key,{}).duplicate(true)
		row.merge(rows[key],true)
		updated.append(row)
		commands.append(SQL.stmt("INSERT INTO inventory(actor_id,item_id,quantity,payload) VALUES(?,?,?,?) ON CONFLICT(actor_id,item_id) DO UPDATE SET quantity=excluded.quantity,payload=excluded.payload",[pack["owner"],key,row["quantity"],JSON.stringify(row)]))
	actor["inventory"]=updated
	actor["carried_weight_lb"]=weight(pack,actor)
	refresh_owned_profiles(actor)
	commands.append(SQL.stmt("UPDATE actors SET payload=? WHERE id=?",[JSON.stringify(actor),pack["owner"]]))
	return commands

func official(def: Dictionary) -> bool:
	return def.get("origin")=="official" and def.get("catalog_revision")==CAT.REVISION and catalogue.official(def.get("catalog_category",""),def.get("catalog_id",""))==def.get("attributes")

func slotted(pack: Dictionary,slot: String) -> String:
	return str(pack["slots"].get(slot,{}).get("instance_id",""))

func assigned(pack: Dictionary,iid: String) -> bool:
	for slot in pack["slots"]:
		if slotted(pack,slot)==iid:
			return true
	return false

func protection(pack: Dictionary) -> Variant:
	var value = 0
	for iid in pack["items"]:
		var row = pack["items"][iid]
		if row["attunement"]=="attuned":
			var def = pack["definitions"][iid]
			if not official(def) or not def["catalog_id"] in PROTECTION or row["quantity"]!=1:
				return null
			if assigned(pack,iid):
				value+=1
		elif assigned(pack,iid) and pack["definitions"][iid].get("catalog_id") in PROTECTION and row["attunement"]=="unknown":
			return null
	return value if value<=2 else null

# The equipment projection uses verified class, ancestry and proficiency statistics.
func gear_stats(pack: Dictionary,actor: Dictionary) -> Dictionary:
	var mods = actor.get("ability_modifiers")
	var profs = actor.get("proficiency_ids")
	var features = actor.get("class_feature_ids",[])
	if not mods is Dictionary or not profs is Array or not features is Array or actor.get("proficiency_bonus")!=PROGRESSION.proficiency(int(actor.get("level",0))):
		return {}
	for ability in RAW.ABILITIES:
		if not DTO.whole(mods.get(ability),-5,10):
			return {}
	var armor_id = ""
	var shield_id = ""
	var weapons: Array = []
	var armor: Dictionary = {}
	var dex = int(mods["dex"])
	var role = actor.get("class_id","")
	var ac = 10+dex
	var shield = slotted(pack,"shield")
	var body = slotted(pack,"body")
	var bonus = protection(pack)
	if bonus==null:
		return {}
	for slot in pack["slots"]:
		var iid = slotted(pack,slot)
		var def = pack["definitions"][iid]
		if not official(def):
			# Novel objects may be held descriptively, but no custom equipment
			# may silently grant armor, damage or other mechanical effects.
			if def.get("origin")!="custom" or not slot in ["main_hand","off_hand"] or def["attributes"].get("category") not in ITEMS.CUSTOM_HELD_CATEGORIES:
				return {}
		var grip = pack["slots"][slot]["grip"]
		if slot=="off_hand" and grip=="two_handed" and slotted(pack,"main_hand")==iid:
			continue
		if slot in ["main_hand","off_hand"] and (grip=="worn" or (grip=="two_handed" and slot!="main_hand")):
			return {}
		if not catalogue.physical_options(def).any(func(opt): return opt["slot"]==slot and opt["grip"]==grip):
			return {}
		if pack["items"][iid]["condition"] in ["damaged","broken"]:
			return {}
		if grip=="two_handed" and (slotted(pack,"off_hand")!=iid or not slotted(pack,"shield").is_empty()):
			return {}
	if not slotted(pack,"shield").is_empty() and not slotted(pack,"off_hand").is_empty():
		return {}
	if not body.is_empty():
		var def = pack["definitions"][body]
		armor=def["attributes"]
		armor_id=def["id"]
		var spec = armor.get("armor_class")
		if not spec is Dictionary or not DTO.whole(spec.get("base"),10,20) or not armor.get("armor_category") in ["Light","Medium","Heavy"] or not spec.get("dex_bonus") is bool:
			return {}
		var projected = _catalogue_armor_class(def,dex)
		if not projected.get("ok",false):
			return {}
		ac=int(projected["armor_class"])
	else:
		var feature_id = ""
		if role=="barbarian":
			feature_id="barbarian-unarmored-defense"
		elif role=="monk" and shield.is_empty():
			feature_id="monk-unarmored-defense"
		elif actor.get("subclass_id")=="draconic":
			feature_id="draconic-resilience"
		if not feature_id.is_empty():
			var feature=PROFILES.lookup("features",feature_id)
			var result=EXECUTOR.feature_ac(feature.get("profile",{}),mods,false,not shield.is_empty())
			if not result["ok"]:
				return {}
			if result["applies"]:
				ac=result["armor_class"]
	if not shield.is_empty():
		shield_id=pack["definitions"][shield]["id"]
		var projected = _catalogue_armor_class(pack["definitions"][shield],dex)
		if not projected.get("ok",false):
			return {}
		ac+=int(projected["armor_class"])
	if not armor_id.is_empty() and "fighter-fighting-style-defense" in features:
		var feature=PROFILES.lookup("features","fighter-fighting-style-defense")
		var result=EXECUTOR.feature_ac(feature.get("profile",{}),mods,true,not shield.is_empty())
		if not result["ok"]:
			return {}
		if result["applies"]:
			ac+=int(result["armor_class"])
	ac+=int(bonus)
	for hand in ["main_hand","off_hand"]:
		var iid = slotted(pack,hand)
		if not iid.is_empty() and pack["definitions"][iid]["origin"]=="official" and pack["definitions"][iid]["attributes"].has("weapon_category") and not pack["definitions"][iid]["id"] in weapons:
			weapons.append(pack["definitions"][iid]["id"])
	var armor_proficient = armor_id.is_empty() or str(armor.get("armor_category","")).to_lower()+"-armor" in profs
	var shield_proficient = shield_id.is_empty() or "shields" in profs
	var race = catalogue.official("races",str(actor.get("race_id","")))
	var subrace = catalogue.official("subraces",str(actor.get("subrace_id",""))) if not str(actor.get("subrace_id","")).is_empty() else {}
	var speed = subrace.get("speed",race.get("speed"))
	if not DTO.whole(speed,1,60) or not DTO.whole(actor.get("ability_scores",{}).get("str"),1,30):
		return {}
	if not armor_id.is_empty() and actor.get("race_id")!="dwarf" and int(armor.get("str_minimum",0))>int(actor["ability_scores"]["str"]):
		speed=maxi(0,int(speed)-10)
	var saves: Dictionary = {}
	for ability in RAW.ABILITIES:
		saves[ability]=int(mods[ability])+(int(actor["proficiency_bonus"]) if "saving-throw-"+ability in profs else 0)+int(bonus)
	return {"equipment":{"armor_id":armor_id,"shield_id":shield_id,"weapon_ids":weapons,"armor_proficient":armor_proficient,"shield_proficient":shield_proficient,"armor_penalty":not armor_proficient or not shield_proficient,"protection_bonus":bonus},"armor_class":ac,"speed_feet":speed,"saving_throws":saves}

func _catalogue_armor_class(def: Dictionary,dex: int) -> Dictionary:
	if not official(def) or def.get("catalog_category")!="equipment":
		return {"ok":false,"error":"Unverified armor definition."}
	var record = PROFILES.lookup("equipment",def["catalog_id"])
	if not record.get("ok",false) or not record.get("executable",false):
		return {"ok":false,"error":"Armor record unavailable."}
	return EXECUTOR.armor_class(record["profile"],dex)

func same_gear(stats: Dictionary,actor: Dictionary) -> bool:
	if stats.is_empty() or stats["armor_class"]!=actor["combat"].get("armor_class") or stats["speed_feet"]!=actor["combat"].get("speed_feet") or not typed_equal(stats["saving_throws"],actor.get("saving_throws")):
		return false
	var current = actor.get("equipment",{})
	for key in ["armor_id","shield_id","armor_penalty"]:
		if stats["equipment"][key]!=current.get(key):
			return false
	var a: Array = stats["equipment"]["weapon_ids"].duplicate()
	var b: Array = current.get("weapon_ids",[]).duplicate()
	a.sort()
	b.sort()
	return a==b

func apply_gear(actor: Dictionary,stats: Dictionary) -> void:
	actor["equipment"]=stats["equipment"]
	actor["combat"]["armor_class"]=stats["armor_class"]
	actor["combat"]["speed_feet"]=stats["speed_feet"]
	actor["saving_throws"]=stats["saving_throws"]

func wear_duration(pack: Dictionary,iid: String,donning: bool) -> int:
	var def = pack["definitions"][iid]
	var category = def["attributes"].get("armor_category","") if def["origin"]=="official" else ""
	return int(ARMOR_SECONDS[category][0 if donning else 1]) if ARMOR_SECONDS.has(category) else 6

# Structured equip/swap/unequip and attunement. C1's slot names are presentation
# slots; we reject unsupported extra ring/accessory layouts rather than infer.
func equipment_action(id: String,req: Dictionary,clearance: Dictionary) -> Dictionary:
	var kind = str(req.get("kind",""))
	var fields = {"quick_equip":["instance_id","slot","grip"],"equip":["instance_id","slot","grip"],"swap":["instance_id","slot","grip","replace_instance_ids"],"unequip":["instance_id","slot"],"attune":["instance_id"],"unattune":["instance_id"]}
	if not fields.has(kind):
		return fail("Unknown equipment action.")
	var ctx = begin(id,req,kind,fields[kind])
	if not ctx.get("ok",false) or ctx.get("replayed",false):
		return ctx
	if not allowed(ctx,clearance,"equipment"):
		return fail("Verified quiet equipment context and complete actor required.")
	var state = ctx["state"]
	var args = req["args"]
	var pack = read_owned(state,state["actor_id"])
	if not pack.get("ok",false):
		return pack
	var iid = args["instance_id"]
	if not DTO.id_valid(iid) or not pack["items"].has(iid):
		return {"ok":false,"code":"ineligible","error":"Owned instance unavailable."}
	var actor: Dictionary = pack["actor"].duplicate(true)
	if not same_gear(gear_stats(pack,actor),actor):
		return fail("Existing derived equipment stats require review before a change.")
	var commands = owned_guards(pack)
	var def = pack["definitions"][iid]
	var row = pack["items"][iid]
	var seconds = 0
	if kind in ["attune","unattune"]:
		if not official(def) or not def["catalog_id"] in PROTECTION or row["quantity"]!=1 or row["condition"] in ["damaged","broken"]:
			return {"ok":false,"code":"unsupported","error":"Only verified Ring/Cloak of Protection attunement is currently supported."}
		var n = 0
		for item in pack["items"].values():
			if item["attunement"]=="attuned":
				n+=1
				if kind=="attune" and pack["definitions"][item["id"]].get("catalog_id")==def.get("catalog_id"):
					return fail("Cannot attune to multiple copies of the same item.")
		if kind=="attune" and (row["attunement"]!="unattuned" or n>=3):
			return fail("Attunement eligibility or three-item limit not established.")
		if kind=="unattune" and row["attunement"]!="attuned":
			return fail("Item is not attuned.")
		row["attunement"]="attuned" if kind=="attune" else "unattuned"
		seconds=3600
		commands.append(SQL.stmt("UPDATE item_instances SET attunement=? WHERE id=? AND actor_id=?",[row["attunement"],iid,state["actor_id"]]))
	else:
		var removal = kind=="unequip"
		if not removal:
			if not args["slot"] in UI.SLOTS or not args["grip"] in UI.GRIPS or row["condition"] in ["damaged","broken"]:
				return {"ok":false,"code":"ineligible","error":"Item cannot occupy requested slot/grip."}
			if def["origin"]=="custom":
				var category = def["attributes"].get("category")
				if not category in ITEMS.CUSTOM_CATEGORIES or def["catalog_id"]!=null or def["catalog_category"]!=null or def["catalog_revision"]!=null or not DTO.whole(DTO.sql_int(row["definition_source_event_id"]),1):
					return {"ok":false,"code":"invalid_data","error":"Custom item category or definition provenance is invalid."}
				if not category in ITEMS.CUSTOM_HELD_CATEGORIES or not args["slot"] in ["main_hand","off_hand"] or args["grip"]=="worn" or (args["grip"]=="two_handed" and args["slot"]!="main_hand"):
					return {"ok":false,"code":"unsupported","error":"Custom equipment is limited to descriptive held objects."}
			elif not official(def):
				return {"ok":false,"code":"invalid_data","error":"Pinned equipment definition could not be verified."}
			if def["origin"]=="custom":
				match catalogue.custom_physical_state(def["attributes"]):
					ITEMS.AttributeState.ABSENT:
						return {"ok":false,"code":"eligibility_unknown","error":"Persisted physical options are absent. Slot and grip eligibility could not be established."}
					ITEMS.AttributeState.NULLABLE:
						return {"ok":false,"code":"eligibility_unknown","error":"This definition has no mechanical attributes. Slot and grip eligibility could not be established."}
					ITEMS.AttributeState.INVALID:
						return {"ok":false,"code":"invalid_data","error":"Persisted physical options are malformed."}
			if not catalogue.physical_options(def).any(func(opt): return opt["slot"]==args["slot"] and opt["grip"]==args["grip"]):
				return {"ok":false,"code":"ineligible","error":"Item cannot occupy requested slot/grip."}
		var record = PROFILES.lookup("rule-sections","wearing-and-wielding-items")
		if not record.get("executable",false):
			return fail("Equipment assignment record unavailable.")
		var requested = args.get("replace_instance_ids",[]) if kind=="swap" else []
		var projected = EXECUTOR.equipment_assignment(record["profile"],pack["slots"],iid,args["slot"],args.get("grip","worn"),requested,removal)
		if not projected["ok"]:
			return projected
		# Donning or doffing one shield takes one action. A swap, moving
		# held equipment or changing armour needs more than this budget.
		if not quiet_context(state) and not (args["slot"]=="shield" and ((removal and projected["removed"]==[iid]) or (not removal and projected["removed"].is_empty()))):
			return fail("Combat equipment changes require one shield action or a supported interaction budget.")
		for other in projected["removed"]:
			seconds+=wear_duration(pack,other,false)
		if not removal:
			seconds+=wear_duration(pack,iid,true)
		pack["slots"]=projected["slots"]
	var stats = gear_stats(pack,actor)
	if stats.is_empty():
		return fail("Equipment combination requires unsupported mechanical effects.")
	apply_gear(actor,stats)
	commands.append(SQL.stmt("DELETE FROM equipment_assignments WHERE actor_id=?",[state["actor_id"]]))
	for slot in pack["slots"]:
		commands.append(SQL.stmt("INSERT INTO equipment_assignments(actor_id,slot,instance_id,grip) VALUES(?,?,?,?)",[state["actor_id"],slot,slotted(pack,slot),pack["slots"][slot]["grip"]]))
	commands.append_array(mirror_commands(pack,actor))
	if kind in ["attune","unattune"] and not restore_short(actor):
		return fail("Short-rest resource state requires review.")
	# Rebuild the actor mirror after any short-rest reset as part of this batch.
	if kind in ["attune","unattune"]:
		commands.append(SQL.stmt("UPDATE actors SET payload=? WHERE id=?",[JSON.stringify(actor),state["actor_id"]]))
	action_seconds=seconds
	return _commit(ctx,commands,{"kind":kind,"instance_id":iid,"slot_assignments":pack["slots"],"equipment":stats["equipment"],"armor_class":stats["armor_class"],"speed_feet":stats["speed_feet"],"saving_throws":stats["saving_throws"],"rule_refs":["wearing-and-wielding-items","attunement" if kind in ["attune","unattune"] else "movement"]},"Equipment updated.")

# Receipts for healing dice (never supplied by caller) persisted with outcome.
func valid_healing_profile(effect: Dictionary) -> bool:
	return effect.get("effect")=="heal" and DTO.whole(effect.get("dice_count"),1,20) and DTO.whole(effect.get("dice_sides"),2,20) and DTO.whole(effect.get("modifier"),0,100) and DTO.whole(effect.get("seconds"),0,600)

func healing_dice(count: int,sides: int,modifier: int) -> Dictionary:
	var rolls: Array = []
	var total = modifier
	for i in range(count):
		var value = randi_range(1,sides)
		rolls.append(value)
		total+=value
	return {"roll_id":make_id(),"kind":"healing","sides":sides,"values":rolls,"modifier":modifier,"total":total}

func heal(actor: Dictionary,dice: Dictionary) -> int:
	var combat = actor["combat"]
	var actual = mini(int(combat["hp_max"])-int(combat["hp_current"]),maxi(0,int(dice["total"])))
	combat["hp_current"]=int(combat["hp_current"])+actual
	return actual

# Keep an unresolved prepared mutation in this service instance. Do not expose
# rolls until durable readback. Retrying the same ID uses the same batch.
func _commit(context: Dictionary,commands: Array,result_data: Dictionary,message: String,visibility: String = "player") -> Dictionary:
	var rid = context["request"]["request_id"]
	var cid = context["state"]["campaign_id"]
	commands=commands.duplicate(true)
	if quiet_context(context["state"]):
		commands.push_front(SQL.stmt("DELETE FROM meta WHERE key='c3_quiet_guard'"))
		commands.push_front(SQL.stmt("INSERT INTO meta(key,value) VALUES('c3_quiet_guard',(SELECT 'ok' WHERE NOT EXISTS(SELECT 1 FROM encounters WHERE status NOT IN ('resolved','completed','closed','defeated'))))"))
	else:
		var combat=shared_combat_budget(context)
		if combat.is_empty():
			return fail("Combat action budget unavailable.")
		var e: Dictionary=combat["encounter"]
		commands.push_front(SQL.stmt("INSERT INTO meta(key,value) VALUES('combat_guard',(SELECT 'ok' FROM encounters WHERE id=? AND payload=?))",[e["id"],combat["raw"]]))
		commands.append(SQL.stmt("UPDATE encounters SET payload=? WHERE id=?",[JSON.stringify(e),e["id"]]))
		commands.append(SQL.stmt("DELETE FROM meta WHERE key='combat_guard'"))
		result_data["combat_budget"]=combat["budget"]
		result_data["encounter_id"]=e["id"]
		action_seconds=0
	if prepared.has(cid):
		var held = prepared[cid]
		if held["context"]["request"]!=context["request"]:
			return fail("Unconfirmed local mechanical request must be reconciled.")
		return retry_prepared(cid,rid)
	prepared[cid]={"context":context.duplicate(true),"commands":commands.duplicate(true),"result":result_data.duplicate(true),"message":message,"visibility":visibility,"seconds":action_seconds}
	return retry_prepared(cid,rid)

func retry_prepared(id: String,rid: String) -> Dictionary:
	if not prepared.has(id) or prepared[id]["context"]["request"]["request_id"]!=rid:
		return fail("No prepared request in this local instance.")
	var entry = prepared[id]
	var prior = settlement(id,rid)
	if not prior.get("ok",false):
		return prior
	if prior.get("found",false):
		if not same_request(prior["request"],entry["context"]["request"]) or prior["status"]!="committed":
			return fail("Prepared request conflicts with durable settlement.")
		prepared.erase(id)
		return {"ok":true,"replayed":true,"result":prior["result"],"revision":prior["revision"]}
	action_seconds=entry["seconds"]
	var saved = super._commit(entry["context"],entry["commands"],entry["result"],entry["message"],entry["visibility"])
	if saved.get("ok",false):
		prepared.erase(id)
	action_seconds=0
	return saved

func abandon_prepared(id: String,rid: String) -> Dictionary:
	if not prepared.has(id) or prepared[id]["context"]["request"]["request_id"]!=rid:
		return fail("No matching local prepared request.")
	var req=prepared[id]["context"]["request"]
	var prior=settlement(id,rid)
	if not prior.get("ok",false):
		return fail("Cannot abandon an unconfirmed settlement.")
	if prior.get("found",false):
		if prior["status"]=="cancelled" and same_request(prior["request"],req):
			prepared.erase(id)
			return prior
		return fail("Cannot abandon a committed or conflicting settlement.")
	var state=token(id)
	if not state.get("ok",false) or state["actor_id"]!=req["actor_id"] or state["pending_turn_id"]!=null:
		return fail("Campaign or pending narration changed.")
	var batch=[TURN.new().guard(state),SQL.stmt("INSERT INTO meta(key,value) VALUES('c3_cancel_guard',(SELECT 'ok' WHERE NOT EXISTS(SELECT 1 FROM gameplay_requests WHERE request_id=? OR status='accepted_pending')))",[rid]),SQL.stmt("INSERT INTO gameplay_requests(request_id,actor_id,kind,expected_revision,status,request_payload,result_payload,settled_revision) VALUES(?,?,?,?,'cancelled',?,'{}',?)",[rid,req["actor_id"],req["kind"],req["expected_revision"],JSON.stringify(req,"",true,true),state["revision"]]),SQL.stmt("DELETE FROM meta WHERE key='c3_cancel_guard'"),SQL.stmt("DELETE FROM meta WHERE key='turn_write_guard'")]
	SQL.run(path(id),batch)
	var confirmed=settlement(id,rid)
	if not confirmed.get("ok",false) or not confirmed.get("found",false) or confirmed["status"]!="cancelled" or not same_request(confirmed["request"],req):
		return fail("Cancellation not confirmed; retain prepared request.")
	prepared.erase(id)
	return confirmed

func consume(id: String,req: Dictionary,clearance: Dictionary) -> Dictionary:
	var ctx = begin(id,req,"item_use",["instance_id","quantity","target_id"])
	if not ctx.get("ok",false) or ctx.get("replayed",false):
		return ctx
	if not allowed(ctx,clearance,"item_use"):
		return fail("Verified quiet consumable context required.")
	var state=ctx["state"]
	var args=req["args"]
	if args["target_id"]!=state["actor_id"] or not DTO.whole(args["quantity"],1,1) or not DTO.id_valid(args["instance_id"]):
		return {"ok":false,"code":"ineligible","error":"Choose the explicit self target and one consumable."}
	var pack=read_owned(state,state["actor_id"])
	if not pack.get("ok",false):
		return pack
	var iid=args["instance_id"]
	if not pack["items"].has(iid) or assigned(pack,iid):
		return {"ok":false,"code":"ineligible","error":"Consumable unavailable or equipped."}
	var item=pack["items"][iid]
	var def=pack["definitions"][iid]
	var effect=COMMAND_SHEET.mechanical_profile(str(def.get("catalog_category","")),str(def.get("catalog_id","")))
	var ration=false
	if item["condition"] in ["damaged","broken"] or item["charges"]!=null or item["attunement"]=="attuned":
		return {"ok":false,"code":"ineligible","error":"Consumable condition, charges or attunement prevents use."}
	if def["origin"]!="official":
		return {"ok":false,"code":"unsupported","error":"Only supported official consumables can be used."}
	if not official(def):
		return {"ok":false,"code":"invalid_data","error":"Pinned consumable definition could not be verified."}
	var loaded=PROFILES.lookup(def["catalog_category"],def["catalog_id"],0,path(id))
	if not loaded.get("ok",false) and loaded.get("code")!="catalogue_missing":
		return fail("Pinned consumable execution catalogue unavailable.")
	ration=loaded.get("profile",{}).get("capabilities")==["owned-ration"]
	if ration and not quiet_context(state):
		return fail("Daily ration consumption is not a combat action.")
	if not loaded.get("executable",false) and (loaded.get("profile",{}).get("coverage")=="blocked" or not valid_healing_profile(effect)):
		return {"ok":false,"code":"unsupported","error":"Only supported official consumables can be used."}
	var actor=pack["actor"].duplicate(true)
	var compiled = {}
	if loaded.get("executable",false):
		var profile: Dictionary=loaded["profile"]
		var combat: Dictionary=actor["combat"]
		compiled=EXECUTOR.owned_consumable(profile,int(combat["hp_current"]),int(combat["hp_max"]),int(item["quantity"]),healing_dice)
		if not compiled.get("ok",false):
			return compiled
		compiled["profile"]=profile["record_key"]
		compiled["rule_refs"]=[]
		for source in [profile["raw"]]+profile["rules"]:
			compiled["rule_refs"].append({"category":source["category"],"id":source["canonical_id"],"ruleset":source["ruleset"],"revision":source["source_revision"]})
	var consumed=int(compiled.get("consumed",1))
	var original_quantity: int=item["quantity"]
	var commands=owned_guards(pack)
	if item["quantity"]==consumed:
		pack["items"].erase(iid)
		pack["definitions"].erase(iid)
		commands.append(SQL.stmt("DELETE FROM item_instances WHERE id=? AND actor_id=?",[iid,state["actor_id"]]))
	else:
		item["quantity"]-=consumed
		commands.append(SQL.stmt("UPDATE item_instances SET quantity=quantity-? WHERE id=?",[consumed,iid]))
	if ration:
		commands.append_array(mirror_commands(pack,actor))
		action_seconds=compiled["seconds"]
		var changes=[{"kind":"item_quantity","instance_id":iid,"before":original_quantity,"after":original_quantity-consumed}]
		return _commit(ctx,commands,{"kind":"item_use","profile":compiled["profile"],"instance_id":iid,"definition_id":def["id"],"consumed":consumed,"rolls":[],"food_ration":1,"changes":changes,"rule_refs":compiled["rule_refs"]},"One daily ration consumed.")
	if not compiled.is_empty():
		actor["combat"]["hp_current"]=compiled["hp_current"]
		commands.append_array(mirror_commands(pack,actor))
		action_seconds=compiled["seconds"]
		var changes = [
			{"kind":"hp","actor_id":state["actor_id"],"before":compiled["hp_before"],"after":compiled["hp_current"]},
			{"kind":"item_quantity","instance_id":iid,"before":original_quantity,"after":original_quantity-consumed},
		]
		var result = {
			"kind":"item_use","profile":compiled["profile"],"instance_id":iid,"definition_id":def["id"],
			"consumed":consumed,"rolls":compiled["rolls"],"hp_before":compiled["hp_before"],
			"hp_restored":compiled["hp_restored"],"hp_current":compiled["hp_current"],
			"changes":changes,"rule_refs":compiled["rule_refs"],
		}
		return _commit(ctx,commands,result,"Healing potion consumed; restored "+str(compiled["hp_restored"])+" HP.")
	var dice=healing_dice(int(effect["dice_count"]),int(effect["dice_sides"]),int(effect["modifier"]))
	var restored=heal(actor,dice)
	commands.append_array(mirror_commands(pack,actor))
	action_seconds=int(effect["seconds"])
	return _commit(ctx,commands,{"kind":"item_use","instance_id":iid,"definition_id":def["id"],"consumed":1,"rolls":[dice],"hp_restored":restored,"hp_current":actor["combat"]["hp_current"],"rule_refs":[RAW.rule_ref("damage-and-healing"),RAW.rule_ref("activating-an-item"),{"category":"magic-items","id":def["catalog_id"],"ruleset":CAT.RULESET,"revision":CAT.REVISION}]},"Healing potion consumed; restored "+str(restored)+" HP.")

# Known first-level resource reset rules only. Unknown features fail closed.
const SHORT_RESETS = ["second_wind","breath_weapon"]
const LONG_RESETS = ["rage","bardic_inspiration","lay_on_hands","divine_sense","arcane_recovery","relentless_endurance"]

func resource_map_valid(actor: Dictionary) -> bool:
	var resources = actor.get("resources")
	if not resources is Dictionary:
		return false
	for key in resources:
		var entry = resources[key]
		if not key in SHORT_RESETS+LONG_RESETS or not entry is Dictionary or not DTO.whole(entry.get("max")) or not DTO.whole(entry.get("spent"),0,int(entry["max"])):
			return false
	return true

func slots_valid(actor: Dictionary) -> bool:
	var sp = actor.get("spellcasting")
	if not sp is Dictionary or not sp.get("slots") is Dictionary or not sp.get("pact_magic") is bool:
		return false
	var role=actor.get("class_id","")
	var maximum=1 if role=="warlock" else (2 if role in ["bard","cleric","druid","sorcerer","wizard"] else 0)
	if sp["pact_magic"]!=(role=="warlock") or sp["slots"].size()!=9:
		return false
	for key in sp["slots"]:
		var slot = sp["slots"][key]
		if not key is String or not key.is_valid_int() or not DTO.whole(int(key),1,9) or not slot is Dictionary or slot.get("maximum")!=(maximum if key=="1" else 0) or not DTO.whole(slot.get("spent"),0,int(slot["maximum"])):
			return false
	return true

func restore_short(actor: Dictionary) -> bool:
	if not resource_map_valid(actor) or not slots_valid(actor):
		return false
	for key in SHORT_RESETS:
		if actor["resources"].has(key):
			actor["resources"][key]["spent"]=0
	if actor["spellcasting"]["pact_magic"]:
		for slot in actor["spellcasting"]["slots"].values():
			slot["spent"]=0
	return true

func spell_preparation(actor: Dictionary, ids: Variant) -> Dictionary:
	if not ids is Array or ids.is_empty() or ids.size()>32 or not slots_valid(actor):
		return fail("Provide the complete prepared spell list.")
	var role = str(actor.get("class_id",""))
	if not role in ["cleric","druid","wizard"]:
		return fail("Prepared spell list not supported for this class/level.")
	var sp=actor["spellcasting"]
	var ability = "int" if role=="wizard" else "wis"
	var mod=actor.get("ability_modifiers",{}).get(ability)
	if not DTO.whole(mod,-5,10) or not sp.get("known_ids") is Array or not sp.get("always_prepared_ids") is Array:
		return fail("Spell preparation ability or lists unavailable.")
	var limit=maxi(1,int(actor["level"])+int(mod))
	if ids.size()>limit:
		return fail("Prepared spell limit exceeded.")
	var seen: Array = []
	var minutes=0
	for spell_id in ids:
		if not DTO.bounded_text(spell_id,100) or spell_id in seen or spell_id in sp["always_prepared_ids"]:
			return fail("Duplicate, invalid, or always-prepared spell.")
		var spell=catalogue.official("spells",spell_id)
		if spell.is_empty() or not DTO.whole(spell.get("level"),1,9) or not role in catalogue.cat.references(spell.get("classes",[])) or int(sp["slots"].get(str(int(spell["level"])),{}).get("maximum",0))<1 or (role=="wizard" and not spell_id in sp["known_ids"]):
			return fail("Spell is not eligible for the class, available slot level or wizard spellbook.")
		seen.append(spell_id)
		minutes+=int(spell["level"])
	return {"ok":true,"prepared_ids":seen,"limit":limit,"seconds":minutes*60}

func casting_hand_free(pack: Dictionary) -> bool:
	var main=slotted(pack,"main_hand")
	var off=slotted(pack,"off_hand")
	var shield=slotted(pack,"shield")
	# A two-handed weapon only needs two hands to attack. Here require an
	# explicitly released/free hand rather than infer that the actor released it.
	return main.is_empty() or (off.is_empty() and shield.is_empty())

func spell_cast(id: String,req: Dictionary,clearance: Dictionary) -> Dictionary:
	var ctx=begin(id,req,"spell_cast",["spell_id","source","slot_level","target_id"])
	if not ctx.get("ok",false) or ctx.get("replayed",false):
		return ctx
	var state=ctx["state"]
	var args: Dictionary=req["args"].duplicate()
	var loaded=PROFILES.lookup("spells",args["spell_id"],0,path(id))
	var profile: Dictionary=loaded.get("profile",{})
	var cost=EXECUTOR.healing_spell_cost(profile)
	if cost.is_empty():
		if profile.get("coverage")=="blocked":
			return {"ok":false,"code":"unsupported","error":"Verified casting context unavailable: "+", ".join(profile["requires"])}
		return fail("This spell does not have a supported mechanical record.")
	if not allowed(ctx,clearance,"spell_cast"):
		return fail("Verified casting context, components, target and action budget required.")
	if args["slot_level"]==null:
		args["slot_level"]=int(cost["slot_level"])
	if args["target_id"]!=state["actor_id"] or not DTO.whole(args["slot_level"],1,1):
		return fail("Supported casting slice: explicit self-target Cure Wounds or Healing Word using a first-level slot.")
	var pack=read_owned(state,state["actor_id"])
	if not pack.get("ok",false):
		return pack
	var actor=pack["actor"].duplicate(true)
	if not slots_valid(actor) or actor.get("equipment",{}).get("armor_penalty")!=false:
		return fail("Casting slots or armor proficiency unavailable.")
	var sp=actor["spellcasting"]
	if sp.get("concentration")!=null:
		return fail("Existing concentration requires effect handling.")
	var spell=catalogue.official("spells",args["spell_id"])
	var role=str(actor.get("class_id",""))
	if args["source"]=="auto":
		var available=spell_sources(actor,spell)
		if available.is_empty():
			return {"ok":false,"code":"ineligible","error":"The caster does not have that spell available."}
		args["source"]=available[0]
	var source_keys={"known":"known_ids","prepared":"prepared_ids","always_prepared":"always_prepared_ids"}
	if spell.is_empty() or spell.get("level")!=1 or not source_keys.has(args["source"]) or not sp.get(source_keys[args["source"]]) is Array or not args["spell_id"] in sp[source_keys[args["source"]]]:
		return fail("Spell source is not actually available.")
	if role in ["cleric","druid","wizard"] and args["source"]=="known":
		return fail("A spellbook or class list entry is not a prepared spell.")
	if not role in ["bard","cleric","druid","sorcerer","warlock","wizard"] or (not role in catalogue.cat.references(spell.get("classes",[])) and not args["source"]=="always_prepared"):
		return fail("Class/subclass spell access not verified.")
	if args["source"]=="always_prepared" and (actor.get("subclass_id")!="life" or not cost["life_always_prepared"]):
		return fail("Always-prepared source requires verified subclass rule.")
	if "S" in spell.get("components",[]) and not casting_hand_free(pack):
		return fail("Somatic component needs an explicitly free hand.")
	if "M" in spell.get("components",[]):
		return fail("Material component handler not available.")
	var ability=sp.get("ability")
	var expected={"bard":"cha","cleric":"wis","druid":"wis","sorcerer":"cha","warlock":"cha","wizard":"int"}
	var modifier=actor.get("ability_modifiers",{}).get(ability)
	if ability!=expected[role] or not DTO.whole(modifier,-5,10) or sp.get("attack_bonus")!=2+int(modifier) or sp.get("save_dc")!=10+int(modifier):
		return fail("Spellcasting ability and saved modifiers disagree.")
	var slot=sp["slots"].get("1",{})
	if slot.get("maximum")!=(1 if role=="warlock" else 2) or not DTO.whole(slot.get("spent"),0,int(slot["maximum"])-1):
		return fail("No eligible spell slot remaining.")
	var combat: Dictionary=actor["combat"]
	var life_healing=actor.get("subclass_id")=="life"
	var projected=EXECUTOR.healing_spell(profile,int(slot["maximum"])-int(slot["spent"]),int(combat["hp_current"]),int(combat["hp_max"]),int(modifier),life_healing,healing_dice)
	if not projected["ok"]:
		return projected
	var restored: int=projected["hp_restored"]
	combat["hp_current"]=projected["hp_current"]
	slot["spent"]=int(slot["spent"])+int(projected["slot_debit"])
	var commands=owned_guards(pack)
	commands.append(SQL.stmt("UPDATE actors SET payload=? WHERE id=?",[JSON.stringify(actor),state["actor_id"]]))
	action_seconds=int(projected["seconds"])
	var refs=[RAW.rule_ref("casting-a-spell"),RAW.rule_ref("damage-and-healing"),RAW.rule_ref(args["spell_id"],"spells")]
	if life_healing:
		refs.append(RAW.rule_ref("disciple-of-life","features"))
	return _commit(ctx,commands,{"kind":"spell_cast","spell_id":args["spell_id"],"source":args["source"],"attacker_id":state["actor_id"],"target_id":args["target_id"],"slot_level":1,"slot_spent":slot["spent"],"slots_remaining":int(slot["maximum"])-int(slot["spent"]),"profile":profile["record_key"],"rolls":projected["rolls"],"hp_restored":restored,"hp_current":actor["combat"]["hp_current"],"rule_refs":refs},"Spell cast; restored "+str(restored)+" HP.")

func class_healing_parameters(resource_id: String) -> Dictionary:
	var loaded=PROFILES.lookup("features",resource_id.replace("_","-"))
	return EXECUTOR.single_parameters(loaded.get("profile",{}),"class-healing","class_healing")

func use_resource(id: String,req: Dictionary,clearance: Dictionary) -> Dictionary:
	var ctx=begin(id,req,"resource_use",["resource_id","quantity","target_id"])
	if not ctx.get("ok",false) or ctx.get("replayed",false):
		return ctx
	if not allowed(ctx,clearance,"resource_use"):
		return fail("Verified noncombat feature use required.")
	var state=ctx["state"]
	var args=req["args"]
	var actor=state["actor"].duplicate(true)
	if args["target_id"]!=state["actor_id"] or not DTO.whole(args["quantity"],1,5) or not resource_map_valid(actor):
		return fail("Explicit self target, valid resource amount and resource state required.")
	var rid=args["resource_id"]
	if not rid in ["second_wind","lay_on_hands"] or not actor["resources"].has(rid):
		return fail("Resource effect not implemented.")
	var entry=actor["resources"][rid]
	var amount=int(args["quantity"])
	if int(entry["spent"])+amount>int(entry["max"]):
		return fail("Resource already spent or quantity unavailable.")
	var params=class_healing_parameters(rid)
	if params.is_empty():
		return fail("Class resource profile unavailable.")
	if rid=="second_wind":
		if actor.get("class_id")!="fighter" or entry["max"]!=1 or amount!=1:
			return fail("Second Wind eligibility not verified.")
	elif actor.get("class_id")!="paladin" or entry["max"]!=int(params["max_per_level"])*int(actor["level"]) or amount>int(actor["combat"]["hp_max"])-int(actor["combat"]["hp_current"]):
		return fail("Lay on Hands self-healing amount or eligibility invalid.")
	var projected=EXECUTOR.class_healing(params,int(actor["level"]),amount,healing_dice)
	if not projected["ok"]:
		return fail("Class resource projection unavailable.")
	var actual=heal(actor,projected)
	var rolls: Array=projected["rolls"]
	entry["spent"]=int(entry["spent"])+amount
	action_seconds=int(params["seconds"])
	return _commit(ctx,[SQL.stmt("UPDATE actors SET payload=? WHERE id=?",[JSON.stringify(actor),state["actor_id"]])],{"kind":"resource_use","resource_id":rid,"spent":entry["spent"],"rolls":rolls,"hp_restored":actual,"hp_current":actor["combat"]["hp_current"],"rule_refs":[RAW.rule_ref("damage-and-healing")]},"Class resource used; restored "+str(actual)+" HP.")

func rest(id: String,req: Dictionary,clearance: Dictionary) -> Dictionary:
	var ctx=begin(id,req,"rest",["rest_kind","hit_dice","prepared_ids"])
	if not ctx.get("ok",false) or ctx.get("replayed",false):
		return ctx
	if not allowed(ctx,clearance,"rest"):
		return fail("Verified uninterrupted rest, supplies, timing and eligible actor required.")
	var state=ctx["state"]
	var args=req["args"]
	var actor=state["actor"].duplicate(true)
	var combat=actor["combat"]
	if not args["rest_kind"] in ["short","long"] or not DTO.whole(args["hit_dice"],0,1):
		return fail("Rest kind or requested hit dice requires review.")
	if not DTO.whole(combat.get("hit_dice_total"),1,1) or not DTO.whole(combat.get("hit_dice_spent"),0,1):
		return fail("Rest hit dice accounting requires review.")
	if not DTO.whole(combat.get("hit_die"),6,12) or not int(combat["hit_die"]) in [6,8,10,12] or not DTO.whole(actor.get("ability_modifiers",{}).get("con"),-5,10):
		return fail("Rest hit die or Constitution modifier requires review.")
	if not resource_map_valid(actor):
		return fail("Rest resource map requires review.")
	if not slots_valid(actor):
		return fail("Rest spell slot map requires review.")
	if actor["spellcasting"].get("concentration")!=null:
		return fail("Rest concentration state requires review.")
	var rule=PROFILES.lookup("rule-sections","resting")
	var clock=EXECUTOR.single_parameters(rule.get("profile",{}),"rest-clock","rest_clock")
	if clock.is_empty():
		return fail("Rest clock profile unavailable.")
	var commands: Array=[]
	var rolls: Array=[]
	var restored=0
	var preparation: Dictionary={}
	if args["rest_kind"]=="short":
		if args["prepared_ids"]!=null or int(combat["hit_dice_spent"])+int(args["hit_dice"])>int(combat["hit_dice_total"]):
			return fail("Short rest cannot prepare spells or overspend hit dice.")
		if args["hit_dice"]==1:
			var die=healing_dice(1,int(combat["hit_die"]),int(actor["ability_modifiers"]["con"]))
			rolls.append(die)
			restored=heal(actor,die)
			combat["hit_dice_spent"]+=1
		if not restore_short(actor):
			return fail("Short-rest features unavailable.")
		action_seconds=int(clock["short_seconds"])
	else:
		if args["hit_dice"]!=0 or state["elapsed_seconds"]==null:
			return fail("Long rest requires known tracked time and no short-rest hit dice expenditure.")
		var history=read(state,[SQL.stmt("SELECT payload FROM events WHERE kind='c3_long_rest' ORDER BY id DESC LIMIT 1")])
		if not history.get("ok",false):
			return history
		var end_time=int(state["elapsed_seconds"])+int(clock["long_seconds"])
		if not history["sets"][0].is_empty():
			var last=JSON.parse_string(history["sets"][0][0]["payload"])
			if not last is Dictionary or not DTO.whole(last.get("end_elapsed_seconds")) or end_time-int(last["end_elapsed_seconds"])<int(clock["long_interval"]):
				return fail("A long rest benefit is available at most once per 24 hours.")
		if not DTO.whole(end_time):
			return fail("Rest exceeds tracked time range.")
		if args["prepared_ids"]!=null:
			preparation=spell_preparation(actor,args["prepared_ids"])
			if not preparation.get("ok",false):
				return preparation
			actor["spellcasting"]["prepared_ids"]=preparation["prepared_ids"]
		restored=int(combat["hp_max"])-int(combat["hp_current"])
		combat["hp_current"]=combat["hp_max"]
		combat["hp_temp"]=0
		combat["hit_dice_spent"]=maxi(0,int(combat["hit_dice_spent"])-maxi(1,floori(int(combat["hit_dice_total"])/2.0)))
		for entry in actor["resources"].values():
			entry["spent"]=0
		for slot in actor["spellcasting"]["slots"].values():
			slot["spent"]=0
		commands.append(SQL.stmt("INSERT INTO events(turn,game_time,kind,payload) VALUES(?,?,'c3_long_rest',?)",[state["turn"],"Elapsed "+str(end_time)+" seconds (tracked epoch)",JSON.stringify({"request_id":req["request_id"],"actor_id":state["actor_id"],"end_elapsed_seconds":end_time})]))
		action_seconds=int(clock["long_seconds"])+int(preparation.get("seconds",0))
	commands.append(SQL.stmt("UPDATE actors SET payload=? WHERE id=?",[JSON.stringify(actor),state["actor_id"]]))
	return _commit(ctx,commands,{"kind":"rest","rest_kind":args["rest_kind"],"rolls":rolls,"hp_restored":restored,"combat":combat,"resources":actor["resources"],"spellcasting":actor["spellcasting"],"rule_refs":[RAW.rule_ref("resting"),RAW.rule_ref("time")]},"Completed "+args["rest_kind"]+" rest.")

# Quote and balance are in denomination counts, with exact arithmetic in copper.
func payment_purse(purse: Dictionary,price: Dictionary,make_change: bool) -> Dictionary:
	var balance = purse.duplicate()
	var unpaid: Dictionary = {}
	for denomination in DENOMS:
		var paid = mini(int(balance[denomination]),int(price[denomination]))
		balance[denomination] = int(balance[denomination])-paid
		if paid!=int(price[denomination]):
			unpaid[denomination]=int(price[denomination])-paid
	if unpaid.is_empty():
		return balance
	if not make_change:
		return {}
	var record=PROFILES.lookup("rule-sections","standard-exchange-rates")
	var rates=EXECUTOR.single_parameters(record.get("profile",{}),"coin-exchange","exchange_rates")
	if not DTO.exact_keys(rates,DENOMS) or rates["cp"]!=1:
		return {}
	var previous=0
	for denomination in DENOMS:
		if not DTO.whole(rates[denomination],previous+1,100000):
			return {}
		previous=int(rates[denomination])
	var remaining: int = 0
	for denomination in unpaid:
		remaining+=unpaid[denomination]*int(rates[denomination])
	# Spend whole coins at the 2014 exchange rates. Only break the last coin.
	for denomination in ["pp","gp","ep","sp","cp"]:
		var value: int = int(rates[denomination])
		@warning_ignore("integer_division")
		var paid = mini(int(balance[denomination]),remaining/value)
		balance[denomination] -= paid
		remaining -= paid*value
	if remaining==0:
		return balance
	for denomination in DENOMS:
		var value: int = int(rates[denomination])
		if balance[denomination]<=0 or value<=remaining:
			continue
		balance[denomination] -= 1
		var change = value-remaining
		for unit in ["gp","sp","cp"]:
			var unit_value: int = int(rates[unit])
			@warning_ignore("integer_division")
			balance[unit] += change/unit_value
			change %= unit_value
		return balance if coin_map(balance) else {}
	return {}

# Move coins or unequipped possessions between the player and a local NPC.
func transfer(id: String,req: Dictionary,clearance: Dictionary,make_change: bool = false) -> Dictionary:
	var kind=str(req.get("kind",""))
	if not kind in ["item_transfer","currency_transfer"]:
		return fail("Unknown transfer.")
	var fields=["from_actor_id","to_actor_id","instance_id","quantity"] if kind=="item_transfer" else ["from_actor_id","to_actor_id","coins"]
	var ctx=begin(id,req,kind,fields)
	if not ctx.get("ok",false) or ctx.get("replayed",false):
		return ctx
	if not allowed(ctx,clearance,"actor_transfer"):
		return fail("Verified local access, consent and quiet transfer required.")
	var state=ctx["state"]
	var args=req["args"]
	var from_id=args["from_actor_id"]
	var to_id=args["to_actor_id"]
	if not DTO.id_valid(from_id) or not DTO.id_valid(to_id) or from_id==to_id or not state["actor_id"] in [from_id,to_id]:
		return fail("One participant must be the controlled actor.")
	var npc=to_id if from_id==state["actor_id"] else from_id
	var visible=read(state,[SQL.stmt("SELECT a.id,CASE WHEN i.actor_id IS NULL THEN 1 ELSE 0 END AS descriptive FROM actors a LEFT JOIN actor_instances i ON i.actor_id=a.id WHERE a.id=? AND a.kind='npc' AND a.location_id=? AND (i.visibility='player' OR (?='currency_transfer' AND i.actor_id IS NULL AND json_extract(a.payload,'$.descriptive_only')=1 AND EXISTS(SELECT 1 FROM world_links w JOIN events e ON e.id=w.source_event_id WHERE w.actor_id=a.id AND e.kind='narration' AND (json_extract(e.payload,'$.phase')='opening' OR json_extract(e.payload,'$.b4_reconciled')=1) AND COALESCE(json_extract(e.payload,'$.visibility'),'player')='player' AND COALESCE(json_extract(a.payload,'$.public'),1)=1)))",[npc,state["location_id"],kind])])
	if not visible.get("ok",false) or visible["sets"][0].size()!=1:
		return fail("Local disclosed NPC unavailable; no enemy/combat transfers.")
	var sender=read_owned(state,from_id)
	var receiver=read_owned(state,to_id)
	if not sender.get("ok",false):
		return sender
	if not receiver.get("ok",false):
		return receiver
	var a=sender["actor"].duplicate(true)
	var b=receiver["actor"].duplicate(true)
	var commands=owned_guards(sender)
	commands.append_array(owned_guards(receiver))
	var result={"kind":kind,"from_actor_id":from_id,"to_actor_id":to_id}
	var descriptive=DTO.sql_int(visible["sets"][0][0]["descriptive"])==1
	if kind=="currency_transfer":
		if descriptive and to_id==npc and not b.has("coins"):
			b["coins"]={"cp":0,"sp":0,"ep":0,"gp":0,"pp":0}
		if not coin_map(args["coins"]) or not coin_map(a.get("coins")) or not coin_map(b.get("coins")):
			return fail("Currency denominations unavailable.")
		var total=0
		for denom in DENOMS:
			var n=int(args["coins"][denom])
			if not DTO.whole(int(b["coins"][denom])+n):
				return {"ok":false,"code":"invalid_data","error":"The recipient's purse cannot hold that many coins."}
			total+=n
			b["coins"][denom]+=n
		if total==0:
			return fail("No currency selected.")
		var balance = payment_purse(a["coins"],args["coins"],from_id==state["actor_id"] and make_change)
		if balance.is_empty():
			return {"ok":false,"code":"insufficient_resources","error":"The purse cannot cover that payment."}
		a["coins"]=balance
		result["coins"]=args["coins"]
	else:
		var iid=args["instance_id"]
		if not DTO.id_valid(iid) or not sender["items"].has(iid) or assigned(sender,iid) or not DTO.whole(args["quantity"],1):
			return fail("Select an owned, unequipped item.")
		var row=sender["items"][iid]
		var def=sender["definitions"][iid]
		var amount=int(args["quantity"])
		var old=int(row["quantity"])
		if amount>old:
			return {"ok":false,"code":"insufficient_resources","error":"Requested quantity exceeds owned quantity."}
		if row["attunement"]=="attuned" or (amount<old and (row["charges"]!=null or row["origin"]!="official" or not row["attunement"] in ["unknown","not_required"])):
			return fail("Transfer quantity, charges or attunement requires review.")
		var dest=iid if amount==old else make_id()
		if amount==old:
			sender["items"].erase(iid)
			sender["definitions"].erase(iid)
			commands.append(SQL.stmt("UPDATE item_instances SET actor_id=? WHERE id=? AND actor_id=?",[to_id,iid,from_id]))
		else:
			row["quantity"]=old-amount
			commands.append(SQL.stmt("UPDATE item_instances SET quantity=? WHERE id=?",[old-amount,iid]))
			commands.append(SQL.stmt("INSERT INTO item_instances(id,definition_id,actor_id,quantity,charges,condition,attunement,provenance,source_event_id) SELECT ?,definition_id,?,CAST(? AS INTEGER),NULL,condition,attunement,provenance,source_event_id FROM item_instances WHERE id=?",[dest,to_id,amount,iid]))
		var copy=row.duplicate(true)
		copy["id"]=dest
		copy["actor_id"]=to_id
		copy["quantity"]=amount
		receiver["items"][dest]=copy
		receiver["definitions"][dest]=def
		commands.append(SQL.stmt("INSERT INTO item_transfers(id,request_id,source_instance_id,destination_instance_id,definition_id,quantity,destination_actor_id,source_event_id) VALUES(?,?,?,?,?,?,?,"+EVENT+")",[make_id(),req["request_id"],iid,dest,def["id"],amount,to_id,req["request_id"]]))
		result["instance_id"]=dest
		result["quantity"]=amount
	if descriptive and to_id==npc:
		commands.append_array(mirror_commands(sender,a))
		commands.append_array(mirror_commands(receiver,b))
		action_seconds=6
		return _commit(ctx,commands,result,"Payment recorded.")
	if not coin_map(b.get("coins")) or not DTO.number(b.get("carrying_capacity_lb"),0,100000000):
		return {"ok":false,"code":"invalid_data","error":"Recipient currency or carrying capacity is invalid."}
	for item in receiver["items"].values():
		var checked = capacity_weight(item["unit_weight_lb"])
		if not checked["ok"]:
			return checked
	var load=weight(receiver,b)
	if load>float(b["carrying_capacity_lb"]):
		return {"ok":false,"code":"insufficient_resources","error":"Selection exceeds the recipient's carrying capacity."}
	commands.append_array(mirror_commands(sender,a))
	commands.append_array(mirror_commands(receiver,b))
	action_seconds=6
	return _commit(ctx,commands,result,"Payment recorded." if kind=="currency_transfer" else "Selected possessions transferred.")

# Preparation decision immediately after a completed verified long rest.
func prepare_spells(id: String,req: Dictionary,clearance: Dictionary) -> Dictionary:
	var kind=str(req.get("kind",""))
	if not kind in ["spell_prepare","spell_unprepare"]:
		return fail("Invalid preparation action.")
	var ctx=begin(id,req,kind,["spell_id","prepared_ids"])
	if not ctx.get("ok",false) or ctx.get("replayed",false):
		return ctx
	if not allowed(ctx,clearance,"spell_prepare"):
		return fail("Verified long-rest preparation context required.")
	var state=ctx["state"]
	var actor=state["actor"].duplicate(true)
	var args=req["args"]
	var history=read(state,[SQL.stmt("SELECT payload FROM events WHERE kind='c3_long_rest' ORDER BY id DESC LIMIT 1")])
	if not history.get("ok",false) or history["sets"][0].size()!=1:
		return fail("Complete a verified long rest before changing prepared spells.")
	var marker=JSON.parse_string(history["sets"][0][0]["payload"])
	if not marker is Dictionary or marker.get("actor_id")!=state["actor_id"] or marker.get("end_elapsed_seconds")!=state["elapsed_seconds"]:
		return fail("Preparation requires the immediate end of a verified long rest.")
	var previous=settlement(id,str(marker.get("request_id","")))
	if not previous.get("found",false) or previous["status"]!="committed" or previous["revision"]!=state["revision"] or previous["request"]["kind"]!="rest" or previous["request"]["args"]["prepared_ids"]!=null:
		return fail("Rest preparation window has ended; choose the next rest's complete list.")
	var plan=spell_preparation(actor,args["prepared_ids"])
	if not plan.get("ok",false):
		return plan
	var old=actor["spellcasting"].get("prepared_ids",[])
	if not old is Array or not DTO.bounded_text(args["spell_id"],100) or (kind=="spell_prepare" and (args["spell_id"] in old or not args["spell_id"] in plan["prepared_ids"])) or (kind=="spell_unprepare" and (not args["spell_id"] in old or args["spell_id"] in plan["prepared_ids"])):
		return fail("Selected preparation change does not match the explicit final list.")
	actor["spellcasting"]["prepared_ids"]=plan["prepared_ids"]
	action_seconds=plan["seconds"]
	return _commit(ctx,[SQL.stmt("UPDATE actors SET payload=? WHERE id=?",[JSON.stringify(actor),state["actor_id"]])],{"kind":kind,"prepared_ids":plan["prepared_ids"],"rule_refs":[RAW.rule_ref("resting"),RAW.rule_ref("casting-a-spell")]},"Prepared spell list updated.")

# State of a mundane, unlocked/unobstructed door or container, established
# by C2 as a disclosed fact with identity_key beginning "object:". Not a
# lockpick, trap, damage, magical effect or a fabricated encounter outcome.
func object_interact(id: String,req: Dictionary,clearance: Dictionary) -> Dictionary:
	var ctx=begin(id,req,"object_interact",["object_id","operation","source_event_id"])
	if not ctx.get("ok",false) or ctx.get("replayed",false):
		return ctx
	if not allowed(ctx,clearance,"object_interaction"):
		return fail("Verified safe unlocked/unobstructed object access required.")
	var a=req["args"]
	var state=ctx["state"]
	var evidence=source(state,a["source_event_id"])
	if not DTO.id_valid(a["object_id"]) or not a["operation"] in ["open","close"] or not public_source(evidence) or (evidence["data"].get("location_id")!=state["location_id"] and (evidence["kind"]!="campaign_created" or state["turn"]!=0)):
		return fail("Established local object evidence required.")
	var readback=read(state,[SQL.stmt("SELECT * FROM story_records WHERE id=? AND kind='circumstance' AND identity_key LIKE 'object:%' AND certainty='fact' AND visibility='player' AND location_id=? AND status IN ('open','closed') AND parent_id IS NULL AND progress_current IS NULL AND progress_max IS NULL",[a["object_id"],state["location_id"]]),SQL.stmt("SELECT actor_id,role FROM story_participants WHERE record_id=? ORDER BY actor_id,role",[a["object_id"]])])
	if not readback.get("ok",false) or readback["sets"][0].size()!=1:
		return fail("Object identity or physical state not established.")
	var old=readback["sets"][0][0]
	var status="open" if a["operation"]=="open" else "closed"
	if old["status"]==status:
		return _reuse(ctx,{"kind":"object_interact","object_id":a["object_id"],"status":status,"changed":false},DTO.sql_int(old["updated_event_id"]))
	var rid=req["request_id"]
	var snapshot={"record_id":old["id"],"identity_key":old["identity_key"],"kind":"circumstance","title":old["title"],"description":old["description"],"status":status,"visibility":"player","certainty":"fact","location_id":old["location_id"],"parent_id":null,"source_event_id":a["source_event_id"],"progress_current":null,"progress_max":null,"participants":readback["sets"][1]}
	var commands=[
		SQL.stmt("INSERT INTO meta(key,value) VALUES('c3_object_guard',(SELECT 'ok' FROM story_records WHERE id=? AND identity_key=? AND status=? AND updated_event_id=? AND location_id=? AND visibility='player' AND certainty='fact'))",[old["id"],old["identity_key"],old["status"],old["updated_event_id"],state["location_id"]]),
		SQL.stmt("UPDATE story_records SET status=?,updated_event_id="+EVENT+" WHERE id=?",[status,rid,old["id"]]),
		SQL.stmt("INSERT INTO story_history(record_id,event_id,request_id,snapshot) VALUES(?,"+EVENT+",?,?)",[old["id"],rid,rid,JSON.stringify(snapshot)]),
		SQL.stmt("DELETE FROM meta WHERE key='c3_object_guard'")
	]
	action_seconds=6
	return _commit(ctx,commands,{"kind":"object_interact","object_id":old["id"],"status":status,"changed":true,"rolls":[],"rule_refs":[RAW.rule_ref("objects"),RAW.rule_ref("time")]},"Object is now "+status+".")

func inscription_valid(value: Variant) -> bool:
	if not DTO.bounded_text(value,160) or value!=value.strip_edges():
		return false
	for index in range(value.length()):
		var point = value.unicode_at(index)
		if point<32 or (point>=127 and point<=159) or point in [8232,8233]:
			return false
	return true

# Descriptive only. The proposal cannot affect placement, capacity or effects.
func inspect_inscription(id: String,req: Dictionary,permit: Dictionary,attribute: Dictionary) -> Dictionary:
	var ctx = begin(id,req,"inspect_inscription",["instance_id"])
	if not ctx.get("ok",false) or ctx.get("replayed",false):
		return ctx
	if not allowed(ctx,permit,"inspect_inscription"):
		return {"ok":false,"code":"ineligible","error":"Inscription access requires a safe actor and quiet context."}
	var state = ctx["state"]
	var pack = read_owned(state,state["actor_id"])
	if not pack.get("ok",false):
		return pack
	var iid = req["args"]["instance_id"]
	if not pack["items"].has(iid):
		return {"ok":false,"code":"ineligible","error":"Selected item is not owned."}
	var item = pack["items"][iid]
	var definition = pack["definitions"][iid]
	var attrs = definition["attributes"]
	if definition["origin"]!="custom" or not attrs.get("category") in ["gear","object"] or item["condition"] in ["damaged","broken"]:
		return {"ok":false,"code":"unsupported","error":"Only intact custom objects and gear support inscription inspection."}
	var inscription = attrs.get("inscription")
	var commands = owned_guards(pack)
	if not attrs.has("inscription"):
		var details = {"request":req,"instance_id":iid,"definition_id":definition["id"],"origin":"custom","quantity":item["quantity"],"missing_paths":["attributes.inscription"],"context":{"name":str(item["name"]).left(100),"description":str(attrs.get("description","")).left(400),"category":attrs["category"]}}
		if attribute.is_empty():
			return {"ok":false,"code":"missing_custom_attributes","error":"Inscription text is missing.","details":details}
		if not DTO.exact_keys(attribute,["details","inscription"]) or not typed_equal(attribute["details"],details) or not inscription_valid(attribute["inscription"]):
			return {"ok":false,"code":"invalid","error":"Inscription proposal or its request binding is invalid."}
		inscription=attribute["inscription"]
		var updated = attrs.duplicate(true)
		updated["inscription"]=inscription
		commands.append(SQL.stmt("INSERT INTO meta(key,value) VALUES('c3_inscription_guard',(SELECT 'ok' FROM item_definitions WHERE id=? AND origin='custom' AND attributes=?))",[definition["id"],item["attributes"]]))
		commands.append(SQL.stmt("DELETE FROM meta WHERE key='c3_inscription_guard'"))
		commands.append(SQL.stmt("UPDATE item_definitions SET attributes=? WHERE id=? AND origin='custom' AND attributes=?",[JSON.stringify(updated),definition["id"],item["attributes"]]))
	elif not attribute.is_empty() or not inscription_valid(inscription):
		return {"ok":false,"code":"invalid_data","error":"Stored inscription is invalid or already established."}
	return _commit(ctx,commands,{"instance_id":iid,"definition_id":definition["id"],"inscription":inscription},"Inspected a custom item inscription.")

# Generic DM changes share the same revision, event, settlement and actor
# records as existing equipment, spell and encounter operations.
const CHANGE_FIELDS = {
	"damage":["target_id","amount","resistant","vulnerable","immune","critical","ordinary_monster","knockout"],
	"heal":["target_id","amount"],
	"temporary_hp":["target_id","amount"],
	"condition":["target_id","condition","add"],
	"effect":["target_id","effect_id","description","add"],
	"resource":["resource_id","amount"],
	"consume_item":["instance_id","amount"],
	"spend_charges":["instance_id","amount"],
	"end_concentration":[],
	"cast":["spell_id","source","slot_level"],
	"ritual":["spell_id","source"],
	"currency":["denomination","amount"],
	"xp":["amount"],
}
const CAST_SOURCES = {"class_cantrip":"cantrip_ids","racial_cantrip":"racial_cantrip_ids","known":"known_ids","prepared":"prepared_ids","always_prepared":"always_prepared_ids"}

func changes_valid(changes: Variant) -> bool:
	if not changes is Array or changes.is_empty() or changes.size()>32:
		return false
	for change in changes:
		if not change is Dictionary or not change.get("kind") is String or not CHANGE_FIELDS.has(change["kind"]) or not DTO.exact_keys(change,["kind"]+CHANGE_FIELDS[change["kind"]]):
			return false
		if change.has("target_id") and not DTO.id_valid(change["target_id"]):
			return false
		if change.has("amount") and not DTO.whole(change["amount"],-1000000 if change["kind"] in ["resource","currency"] else 0,1000000):
			return false
		match change["kind"]:
			"consume_item","spend_charges":
				if not DTO.id_valid(change["instance_id"]) or int(change["amount"])<1:
					return false
			"damage":
				for key in ["resistant","vulnerable","immune","critical","ordinary_monster","knockout"]:
					if not change[key] is bool:
						return false
			"condition":
				if not change["condition"] in RAW.CONDITIONS or not change["add"] is bool:
					return false
			"effect":
				if not DTO.bounded_text(change["effect_id"],100) or not DTO.bounded_text(change["description"],500) or not change["add"] is bool:
					return false
			"cast","ritual":
				if not DTO.bounded_text(change["spell_id"],100) or not CAST_SOURCES.has(change["source"]) or not DTO.whole(change.get("slot_level",0),0,9):
					return false
			"resource":
				if not DTO.bounded_text(change["resource_id"],100):
					return false
			"currency":
				if not change["denomination"] in DENOMS:
					return false
	return true

func mechanical_actors(state: Dictionary, ids: Array, encounter: Dictionary) -> Dictionary:
	var statements: Array = []
	for actor_id in ids:
		if not DTO.id_valid(actor_id) or (not encounter.is_empty() and not encounter["resources"].has(actor_id)):
			return fail("Actor is outside the current mechanical scope.")
		statements.append(SQL.stmt("SELECT a.id,a.payload,i.sheet FROM actors a LEFT JOIN actor_instances i ON a.id=i.actor_id WHERE a.id=? AND a.location_id=? AND (a.id=? OR i.visibility='player' OR CAST(? AS INTEGER)=1)",[actor_id,state["location_id"],state["actor_id"],0 if encounter.is_empty() else 1]))
	var rows = read(state,statements)
	if not rows.get("ok",false):
		return rows
	var actors = {}
	for result in rows["sets"]:
		if result.size()!=1:
			return fail("Actor identity is missing or not local.")
		var row: Dictionary = result[0]
		var actor = JSON.parse_string(row["payload"])
		if not actor is Dictionary or actor.get("id")!=row["id"] or not actor.get("combat") is Dictionary:
			return fail("Actor has no authoritative mechanical state.")
		var vitals: Dictionary = actor["combat"]
		if not DTO.whole(vitals.get("hp_max"),1) or not DTO.whole(vitals.get("hp_current"),0,int(vitals["hp_max"])) or not DTO.whole(vitals.get("hp_temp",0)) or not vitals.get("conditions") is Array or not vitals.get("active_effects",[]) is Array or not DTO.whole(vitals.get("exhaustion",0),0,6):
			return fail("Actor HP or conditions are invalid.")
		# Older generated NPC sheets omit these zero-valued fields.
		vitals["hp_temp"]=int(vitals.get("hp_temp",0))
		vitals["active_effects"]=vitals.get("active_effects",[])
		vitals["exhaustion"]=int(vitals.get("exhaustion",0))
		actors[row["id"]]={"actor":actor,"raw":row["payload"],"sheet":JSON.parse_string(row["sheet"]) if row["sheet"] is String else {}}
	return {"ok":true,"actors":actors}

func roll_actor_d20(id: String, request: Dictionary) -> Dictionary:
	var save: bool = request["kind"]=="roll_save"
	var kind = "saving_throw" if save else "ability_check"
	var fields = ["actor_id","ability","dc","advantage","disadvantage"]
	if not save:
		fields.append("skill")
	var ctx=begin(id,request,request["kind"],fields)
	if not ctx.get("ok",false) or ctx.get("replayed",false):
		return ctx
	var a: Dictionary=request["args"]
	if not a["ability"] in RAW.ABILITIES or not DTO.whole(a["dc"],1,100) or not a["advantage"] is bool or not a["disadvantage"] is bool:
		return fail("Invalid d20 roll specification.")
	var current = _encounter_read(ctx["state"])
	if not current.get("ok",false):
		return current
	if not save and (current["encounter"].is_empty() or a["actor_id"]!=ctx["state"]["actor_id"]):
		return fail("Only a required player check during combat can be rolled here.")
	var scope = mechanical_actors(ctx["state"],[a["actor_id"]],current["encounter"])
	if not scope.get("ok",false):
		return scope
	var info: Dictionary = scope["actors"][a["actor_id"]]
	var actor: Dictionary = info["actor"]
	var ability: String = a["ability"]
	var modifier = actor.get("saving_throws",{}).get(ability,actor.get("ability_modifiers",{}).get(ability))
	if not save:
		var checked = RAW.modifier_for(actor,kind,ability,a["skill"],catalogue.cat)
		if not checked.get("ok",false):
			return checked
		modifier=checked["modifier"]
	elif info["sheet"] is Dictionary:
		for proficiency in info["sheet"].get("stat_block",{}).get("proficiencies",[]):
			if proficiency.get("proficiency",{}).get("index")=="saving-throw-"+ability:
				modifier=proficiency["value"]
	if not DTO.whole(modifier,-20,100):
		return fail("The roll modifier is unavailable.")
	# Legacy monster equipment has no armor proficiency penalty field.
	actor["equipment"]["armor_penalty"]=actor["equipment"].get("armor_penalty",false)
	var ruling = RAW.roll_context(actor,kind,ability,a["advantage"],a["disadvantage"])
	if not ruling.get("ok",false):
		return ruling
	var roll: Dictionary = {} if ruling["automatic_failure"] else RAW.roll_receipt(kind,ruling["mode"],int(modifier),int(a["dc"]))
	if roll.is_empty() and not ruling["automatic_failure"]:
		return fail("Ability check outcome could not be resolved.")
	action_seconds=0
	var result = {"actor_id":a["actor_id"],"ability":ability,"total":roll.get("total"),"success":roll.get("result")=="success","roll":roll}
	if not current["encounter"].is_empty():
		result["encounter_id"]=current["encounter"]["id"]
	if not save and a["skill"]!=null:
		result["skill"]=a["skill"]
	return super._commit(ctx,[],result,"Saving throw resolved." if save else "Ability check resolved.")

func apply_mechanics(id: String, request: Dictionary) -> Dictionary:
	var ctx=begin(id,request,"apply_mechanics",["actor_id","cost","changes"])
	if not ctx.get("ok",false) or ctx.get("replayed",false):
		return ctx
	var state: Dictionary=ctx["state"]
	var args: Dictionary=request["args"]
	if not changes_valid(args["changes"]) or not args["cost"] in ["none","action","bonus_action"]:
		return fail("Invalid mechanical change batch.")
	var current = _encounter_read(state)
	if not current.get("ok",false):
		return current
	var encounter: Dictionary=current["encounter"]
	var source_id = args["actor_id"]
	if source_id!=(state["actor_id"] if encounter.is_empty() else encounter.get("active_actor_id")):
		return fail("The mechanical source is not the active actor.")
	if not encounter.is_empty() and args["cost"]!="none" and not encounter_spend_resource(encounter,source_id,args["cost"]):
		return fail("Combat action resource unavailable.")
	var ids: Array = [source_id]
	for change in args["changes"]:
		var target = change.get("target_id",source_id)
		if not target in ids:
			ids.append(target)
	var scope = mechanical_actors(state,ids,encounter)
	if not scope.get("ok",false):
		return scope
	var actors: Dictionary=scope["actors"]
	var commands: Array=[]
	var updated: Array=[]
	var impacts: Array=[]
	var casting_seconds=0
	var spell_started=false
	var owned: Dictionary={}
	if args["changes"].any(func(change): return change["kind"] in ["consume_item","spend_charges","currency"]):
		owned=read_owned(state,source_id)
		if not owned.get("ok",false):
			return owned
		commands.append_array(owned_guards(owned))
	var deaths: Dictionary=encounter.get("death_states",{})
	for change in args["changes"]:
		var target_id = change.get("target_id",source_id)
		var actor: Dictionary=actors[target_id]["actor"]
		var vital: Dictionary=actor["combat"]
		var death: Dictionary=deaths.get(target_id,vital.get("death_state",{}))
		if not death.is_empty() and not COMBAT_DEATH.valid(death):
			return fail("Invalid persisted death state.")
		var effect = {"kind":change["kind"],"target_id":target_id}
		if death.get("state")=="dead":
			return fail("Target is already dead.")
		match change["kind"]:
			"damage":
				var damage=COMBAT_ATTACK.damage_projection(int(change["amount"]),int(vital["hp_current"]),int(vital["hp_max"]),int(vital["hp_temp"]),change["resistant"],change["vulnerable"],change["immune"])
				if not damage.get("ok",false):
					return damage
				if damage["hp_after"]==0 and (damage["hp_before"]>0 or damage["overflow"]>0):
					if damage["hp_before"]==0:
						death=COMBAT_DEATH.damage_at_zero(death,int(damage["overflow"]),int(vital["hp_max"]),change["critical"])
					else:
						death=COMBAT_DEATH.at_zero(int(damage["overflow"]),int(vital["hp_max"]),change["ordinary_monster"] and target_id!=state["actor_id"],change["knockout"])
					if not death.get("ok",false):
						return fail("Invalid zero-HP transition.")
					if encounter.is_empty():
						vital["death_state"]=death
					else:
						deaths[target_id]=death
					if death["state"]!="dead" and not "unconscious" in vital["conditions"]:
						vital["conditions"].append("unconscious")
				vital["hp_current"]=damage["hp_after"]
				vital["hp_temp"]=damage["temporary_hp_after"]
				effect.merge({"damage":damage["damage"],"hp":vital["hp_current"],"status":death.get("state","alive")})
			"heal":
				effect["restored"]=heal(actor,{"total":change["amount"]})
				effect["hp"]=vital["hp_current"]
				if effect["restored"]>0 and death.get("state") in ["stable","dying"]:
					deaths.erase(target_id)
					vital.erase("death_state")
					vital["conditions"].erase("unconscious")
			"temporary_hp":
				vital["hp_temp"]=maxi(int(vital["hp_temp"]),int(change["amount"]))
				effect["temporary_hp"]=vital["hp_temp"]
			"condition":
				var condition = change["condition"]
				if not change["add"] and condition=="unconscious" and vital["hp_current"]==0:
					return fail("Zero-HP unconsciousness requires healing or a death-state transition.")
				vital["conditions"].erase(condition)
				if change["add"]:
					vital["conditions"].append(condition)
				effect.merge({"condition":condition,"added":change["add"]})
			"effect":
				vital["active_effects"]=vital["active_effects"].filter(func(entry): return not entry is Dictionary or entry.get("id")!=change["effect_id"])
				if change["add"]:
					if vital["active_effects"].size()>=32:
						return fail("Active effect limit reached.")
					vital["active_effects"].append({"id":change["effect_id"],"description":change["description"],"source_actor_id":source_id})
				effect.merge({"effect_id":change["effect_id"],"added":change["add"]})
			"resource":
				var resource = actor.get("resources",{}).get(change["resource_id"],{})
				if not DTO.whole(resource.get("max")) or not DTO.whole(resource.get("spent"),0,int(resource["max"])) or not DTO.whole(int(resource["spent"])+int(change["amount"]),0,int(resource["max"])):
					return fail("Requested actor resource is unavailable.")
				resource["spent"]=int(resource["spent"])+int(change["amount"])
				effect["resource_id"]=change["resource_id"]
			"consume_item","spend_charges":
				var iid = change["instance_id"]
				var item: Dictionary=owned["items"].get(iid,{})
				var amount: int=int(change["amount"])
				if item.is_empty() or item["condition"] in ["damaged","broken"]:
					return fail("The requested item is not available to this actor.")
				if change["kind"]=="spend_charges":
					var charges=DTO.sql_int(item["charges"]) if item["charges"] is String else item["charges"]
					if not DTO.whole(charges,amount) or (owned["definitions"][iid]["attributes"].get("attunement_required",false)==true and item["attunement"]!="attuned"):
						return fail("The item has insufficient available charges or attunement.")
					item["charges"]=int(charges)-amount
					commands.append(SQL.stmt("UPDATE item_instances SET charges=? WHERE id=? AND actor_id=?",[item["charges"],iid,source_id]))
				else:
					if int(item["quantity"])<amount or assigned(owned,iid) or item["attunement"]=="attuned" or item["charges"]!=null:
						return fail("The requested unequipped consumable quantity is unavailable.")
					item["quantity"]=int(item["quantity"])-amount
					if item["quantity"]==0:
						owned["items"].erase(iid)
						owned["definitions"].erase(iid)
						commands.append(SQL.stmt("DELETE FROM item_instances WHERE id=? AND actor_id=?",[iid,source_id]))
					else:
						commands.append(SQL.stmt("UPDATE item_instances SET quantity=? WHERE id=? AND actor_id=?",[item["quantity"],iid,source_id]))
				effect["instance_id"]=iid
			"end_concentration":
				var casting: Dictionary=actor.get("spellcasting",{})
				if casting.get("concentration")!=null:
					casting["concentration"]=null
			"cast","ritual":
				if spell_started:
					return fail("Each casting operation requires its own casting time and costs.")
				var cast = debit_spell(state,actor,change,encounter,args["cost"])
				if not cast.get("ok",false):
					return cast
				spell_started=true
				casting_seconds=cast["seconds"]
				effect["spell_id"]=change["spell_id"]
				if int(change.get("slot_level",0))>0:
					var slot: Dictionary=actor["spellcasting"]["slots"][str(int(change["slot_level"]))]
					effect["slots_remaining"]=int(slot["maximum"])-int(slot["spent"])
			"currency":
				var coins = actor.get("coins",{})
				var denom = change["denomination"]
				if not coins is Dictionary or not DTO.whole(coins.get(denom)) or not DTO.whole(int(coins[denom])+int(change["amount"])):
					return fail("Actor currency is unavailable or insufficient.")
				coins[denom]=int(coins[denom])+int(change["amount"])
			"xp":
				if target_id!=state["actor_id"] or not DTO.whole(actor.get("xp",0)) or not DTO.whole(int(actor.get("xp",0))+int(change["amount"])):
					return fail("No valid XP recipient or amount.")
				actor["xp"]=int(actor.get("xp",0))+int(change["amount"])
				var level = int(actor.get("level",1))
				effect["level_up_available"]=level<PROGRESSION.XP.size() and actor["xp"]>=PROGRESSION.XP[level]
		if not target_id in updated:
			updated.append(target_id)
		impacts.append(effect)
	for target_id in updated:
		var row: Dictionary=actors[target_id]
		commands.append(SQL.stmt("INSERT INTO meta(key,value) VALUES('combat_guard',(SELECT 'ok' FROM actors WHERE id=? AND location_id=? AND payload=?))",[target_id,state["location_id"],row["raw"]]))
		if target_id==source_id and not owned.is_empty():
			var load = weight(owned,row["actor"])
			if args["changes"].any(func(change): return change["kind"]=="currency" and int(change["amount"])>0) and (load==null or not DTO.number(row["actor"].get("carrying_capacity_lb"),0,100000000) or load>float(row["actor"]["carrying_capacity_lb"])):
				return fail("Currency award exceeds verified carrying capacity.")
			commands.append_array(mirror_commands(owned,row["actor"]))
		else:
			commands.append(SQL.stmt("UPDATE actors SET payload=? WHERE id=?",[JSON.stringify(row["actor"]),target_id]))
		commands.append(SQL.stmt("DELETE FROM meta WHERE key='combat_guard'"))
		var death: Dictionary=deaths.get(target_id,row["actor"]["combat"].get("death_state",{}))
		if death.get("state")=="dead" and target_id!=state["actor_id"]:
			commands.append_array(_retire_dead_npc(target_id,encounter.get("id",request["request_id"]),state["location_id"],death))
			if encounter.is_empty():
				commands.append(SQL.stmt("UPDATE loot_containers SET visibility='player' WHERE source_kind='encounter_outcome' AND source_actor_id=? AND location_id=?",[target_id,state["location_id"]]))
	if not encounter.is_empty():
		encounter["death_states"]=deaths
		commands.append(SQL.stmt("INSERT INTO meta(key,value) VALUES('combat_guard',(SELECT 'ok' FROM encounters WHERE id=? AND payload=?))",[encounter["id"],current["raw"]]))
		commands.append(SQL.stmt("UPDATE encounters SET payload=? WHERE id=?",[JSON.stringify(encounter),encounter["id"]]))
		commands.append(SQL.stmt("DELETE FROM meta WHERE key='combat_guard'"))
	action_seconds=casting_seconds
	return super._commit(ctx,commands,{"changes":impacts,"encounter_id":encounter.get("id")},"Requested mechanical changes resolved.")

func focus_available(pack: Dictionary, spell: Dictionary) -> bool:
	var material = str(spell.get("material","")).to_lower()
	# The catalogue describes the component in prose. Substitute a pouch
	# or focus only when there is no stated price or consumption requirement.
	if material.is_empty() or material.contains("consum") or material.contains("worth") or material.contains(" gp") or material.contains(" sp") or material.contains(" cp"):
		return false
	var actor: Dictionary=pack["actor"]
	for iid in pack["definitions"]:
		var def: Dictionary=pack["definitions"][iid]
		if def["origin"]!="official" or pack["items"][iid]["condition"] in ["damaged","broken"]:
			continue
		if def["catalog_id"]=="component-pouch":
			return true
		var category = def["attributes"].get("gear_category",{}).get("index","")
		var role = actor.get("class_id","")
		if (category=="arcane-foci" and role in ["sorcerer","warlock","wizard"]) or (category=="druidic-foci" and role=="druid") or (category=="holy-symbols" and role in ["cleric","paladin"]):
			return true
	return false

func spell_sources(actor: Dictionary, spell: Dictionary, ritual: bool = false) -> Array:
	var level = int(spell.get("level",-1))
	if level<0 or level>9 or (ritual and not spell.get("ritual",false)):
		return []
	var casting = actor.get("spellcasting",{})
	var role = actor.get("class_id","")
	var sources: Array = []
	for source in CAST_SOURCES:
		if (source in ["class_cantrip","racial_cantrip"])!=(level==0) or not spell["index"] in casting.get(CAST_SOURCES[source],[]):
			continue
		if ritual:
			if role=="wizard" and source in ["known","prepared"] or role=="bard" and source=="known" or role in ["cleric","druid"] and source in ["prepared","always_prepared"]:
				sources.append(source)
		elif source!="known" or not role in ["wizard","cleric","druid"]:
			sources.append(source)
	return sources

func debit_spell(state: Dictionary, actor: Dictionary, change: Dictionary, encounter: Dictionary, cost: String) -> Dictionary:
	var spell = catalogue.official("spells",change["spell_id"])
	var casting: Dictionary=actor.get("spellcasting",{})
	var ritual = change["kind"]=="ritual"
	var source: String=change["source"]
	var level: int=int(spell.get("level",-1))
	var slot_level: int=int(change.get("slot_level",0))
	if not source in spell_sources(actor,spell,ritual) or actor.get("equipment",{}).get("armor_penalty",false) or (not ritual and ((level==0)!=(slot_level==0) or slot_level<level)):
		return fail("Spell access, armor or slot level unavailable.")
	if actor["combat"]["hp_current"]==0 or actor["combat"]["conditions"].any(func(condition): return condition in ["incapacitated","paralyzed","petrified","stunned","unconscious"]):
		return fail("The caster cannot act in their current condition.")
	var casting_time: String=spell.get("casting_time","")
	var seconds=6
	if not encounter.is_empty():
		var budget={"1 action":"action","1 bonus action":"bonus_action"}
		if ritual or cost!=budget.get(casting_time):
			return fail("Spell casting time does not match the current combat budget.")
	else:
		var duration = casting_time.get_slice(" ",0)
		var unit = casting_time.get_slice(" ",1)
		if duration.is_valid_int() and unit in ["minute","minutes","hour","hours"]:
			seconds=int(duration)*(60 if unit.begins_with("minute") else 3600)
		if ritual:
			seconds+=600
	var components: Array=spell.get("components",[])
	if "M" in components or "S" in components:
		var owned = read_owned(state,actor["id"])
		if not owned.get("ok",false) or not casting_hand_free(owned):
			return fail("A hand is required for the spell components.")
		if "M" in components and not focus_available(owned,spell):
			return fail("The required material component is not verified.")
	if not ritual and level>0:
		var slot = casting.get("slots",{}).get(str(slot_level),{})
		if not DTO.whole(slot.get("maximum"),1) or not DTO.whole(slot.get("spent"),0,int(slot["maximum"])-1):
			return fail("Spell slot unavailable.")
		slot["spent"]=int(slot["spent"])+1
	if spell.get("concentration",false):
		if casting.get("concentration")!=null:
			return fail("Resolve the previous concentration effect before replacing it.")
		casting["concentration"]={"spell_id":change["spell_id"]}
	return {"ok":true,"seconds":seconds if encounter.is_empty() else 0}
