extends RefCounted
## Evaluates trusted catalogue steps against an owned-consumable snapshot.
## Callers retain action eligibility, revision guards, persistence and replay.

static func owned_consumable(profile: Dictionary,hp: int,hp_max: int,quantity: int,roll_healing: Callable) -> Dictionary:
	if profile.get("coverage")!="executable" or profile.get("capabilities")!=["owned-consumable"] or hp<0 or hp>hp_max or hp_max<1:
		return {"ok":false,"error":"Invalid owned-consumable context."}
	var result = {"ok":true,"consumed":0,"seconds":0,"hp_before":hp,"hp_current":hp,"hp_restored":0,"rolls":[]}
	var outputs = {}
	for operation in profile["operations"]:
		var params: Dictionary=operation["params"]
		match operation["opcode"]:
			"consume_item":
				if quantity<int(params["quantity"]):
					return {"ok":false,"error":"The owned stack cannot cover the required quantity."}
				result["consumed"]=int(params["quantity"])
				result["seconds"]=int(params["seconds"])
				outputs[operation["output"]]=result["consumed"]
			"roll_dice":
				var roll: Dictionary=roll_healing.call(int(params["count"]),int(params["sides"]),int(params["modifier"]))
				result["rolls"].append(roll)
				outputs[operation["output"]]=roll["total"]
			"heal_hp":
				var binding: String=params["amount"]["output"]
				var rolled: int=int(outputs[binding])
				var restored=mini(hp_max-int(result["hp_current"]),maxi(0,rolled))
				result["hp_current"]+=restored
				result["hp_restored"]+=restored
				outputs[operation["output"]]=restored
			_:
				return {"ok":false,"error":"Unknown consumable step."}
	return result

# Typed attack modifier projection; the caller binds verified actor statistics.
static func attack_modifier(profile: Dictionary, ability_modifier: int, proficiency_modifier: int) -> Dictionary:
	if profile.get("coverage")!="executable" or profile.get("capabilities")!=["attack-modifier"] or ability_modifier < -5 or ability_modifier > 10 or proficiency_modifier < 0 or proficiency_modifier > 9:
		return {"ok":false,"error":"Invalid attack modifier context."}
	var inputs = {"ability_modifier":ability_modifier,"proficiency_modifier":proficiency_modifier}
	var operations: Array = profile.get("operations",[])
	if operations.size()!=1:
		return {"ok":false,"error":"Invalid attack modifier plan."}
	var op: Dictionary = operations[0]
	if op.get("opcode")!="add_integer" or op.get("version")!=1 or op.get("when")!=true or op.get("params")!={"left":{"input":"ability_modifier"},"right":{"input":"proficiency_modifier"}}:
		return {"ok":false,"error":"Invalid attack modifier operation."}
	return {"ok":true,"modifier":inputs[op["params"]["left"]["input"]]+inputs[op["params"]["right"]["input"]]}

static func armor_class(profile: Dictionary, dexterity_modifier: int) -> Dictionary:
	if profile.get("coverage")!="executable" or profile.get("capabilities")!=["armor-class"] or dexterity_modifier < -5 or dexterity_modifier > 10:
		return {"ok":false,"error":"Invalid armor class context."}
	var ops: Array = profile.get("operations",[])
	if ops.size()!=1 or ops[0].get("opcode")!="armor_class" or ops[0].get("version")!=1 or ops[0].get("when")!=true:
		return {"ok":false,"error":"Invalid armor class plan."}
	var p: Dictionary = ops[0]["params"]
	if p.get("dexterity")!={"input":"dexterity_modifier"} or not p.get("dex_bonus") is bool or not int(p.get("max_bonus",0)) in [2,10] or int(p.get("base",0))<2 or int(p.get("base",0))>20:
		return {"ok":false,"error":"Invalid armor class parameters."}
	return {"ok":true,"armor_class":int(p["base"])+(mini(dexterity_modifier,int(p["max_bonus"])) if p["dex_bonus"] else 0)}

static func check_outcome(profile: Dictionary,total: int,dc: int) -> Dictionary:
	if profile.get("coverage")!="executable" or profile.get("capabilities")!=["check-outcome"] or dc<0:
		return {"ok":false,"error":"Invalid check context."}
	var ops: Array=profile.get("operations",[])
	if ops.size()!=1 or ops[0].get("opcode")!="at_least" or ops[0].get("version")!=1 or ops[0].get("when")!=true or ops[0].get("params")!={"value":{"input":"total"},"threshold":{"input":"dc"}}:
		return {"ok":false,"error":"Invalid check operation."}
	return {"ok":true,"success":total>=dc}

# Project assignments against the owned slot snapshot. Eligibility and the
# guarded commit remain with the store that supplied the verified instances.
static func equipment_assignment(profile: Dictionary, slots: Dictionary, iid: String, slot: String, grip: String, requested: Variant, removal: bool) -> Dictionary:
	var ui = preload("res://gameplay/ui_intents.gd")
	var dto = preload("res://world/world_dto.gd")
	var operations: Array = profile.get("operations",[])
	if profile.get("coverage")!="executable" or profile.get("capabilities")!=["equipment-assignment"] or operations.size()!=1:
		return {"ok":false,"error":"Invalid equipment assignment plan."}
	var operation: Dictionary = operations[0]
	var params = {"instance_id":{"input":"instance_id"},"slot":{"input":"slot"},"grip":{"input":"grip"},"displaced":{"input":"displaced"},"remove":{"input":"remove"}}
	if operation.get("opcode")!="assign_equipment" or operation.get("version")!=1 or operation.get("when")!=true or operation.get("params")!=params:
		return {"ok":false,"error":"Invalid equipment assignment operation."}
	if not dto.id_valid(iid) or not slot in ui.SLOTS or not grip in ui.GRIPS or not requested is Array or requested.size()>ui.SLOTS.size() or not requested.all(func(value): return dto.id_valid(value)):
		return {"ok":false,"error":"Invalid equipment assignment inputs."}
	var projected = slots.duplicate(true)
	var removed: Array = []
	if removal:
		if slots.get(slot,{}).get("instance_id")!=iid:
			return {"ok":false,"error":"Selected slot does not contain that item."}
	else:
		var relevant = [slot]
		if grip=="two_handed":
			if slot!="main_hand":
				return {"ok":false,"error":"Two-handed equipment must start in the main hand."}
			relevant=["main_hand","off_hand","shield"]
		elif slot=="off_hand":
			relevant.append("shield")
		elif slot=="shield":
			relevant.append("off_hand")
		for occupied in relevant:
			var other: String = slots.get(occupied,{}).get("instance_id","")
			if not other.is_empty() and other!=iid and not other in removed:
				removed.append(other)
		removed.sort()
		var choices: Array = requested.duplicate()
		choices.sort()
		if removed!=choices:
			return {"ok":false,"error":"Slot conflict changed; choose an exact atomic swap."}
	for occupied in slots:
		var other = slots[occupied]["instance_id"]
		if other==iid:
			if not iid in removed:
				removed.append(iid)
			projected.erase(occupied)
		elif other in removed:
			projected.erase(occupied)
	if not removal:
		projected[slot]={"instance_id":iid,"grip":grip}
		if grip=="two_handed":
			projected["off_hand"]={"instance_id":iid,"grip":grip}
	return {"ok":true,"slots":projected,"removed":removed}

static func weapon_profile(profile: Dictionary, two_handed: bool) -> Dictionary:
	var operations: Array = profile.get("operations",[])
	if profile.get("coverage")!="executable" or profile.get("capabilities")!=["weapon-profile"] or operations.size()!=1:
		return {"ok":false,"error":"Invalid weapon projection plan."}
	var operation: Dictionary = operations[0]
	var params: Dictionary = operation.get("params",{})
	if operation.get("opcode")!="resolve_weapon" or operation.get("version")!=1 or operation.get("when")!=true or params.get("two_handed")!={"input":"two_handed"} or not params.get("rules") is Dictionary:
		return {"ok":false,"error":"Invalid weapon projection operation."}
	var rules: Dictionary = params["rules"].duplicate(true)
	if "two-handed" in rules["properties"] and not two_handed:
		return {"ok":false,"error":"This weapon requires a two-handed grip."}
	if two_handed and rules["two_handed_damage"]!=null:
		rules["damage"]=rules["two_handed_damage"]
	return {"ok":true,"weapon":rules}
