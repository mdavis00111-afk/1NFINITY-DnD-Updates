extends RefCounted
## Evaluates trusted catalogue steps against an owned-consumable snapshot.
## Callers retain action eligibility, revision guards, persistence and replay.

static func owned_consumable(profile: Dictionary,hp: int,hp_max: int,quantity: int,roll_healing: Callable) -> Dictionary:
	if profile.get("coverage")!="executable" or not profile.get("capabilities") in [["owned-consumable"],["owned-ration"]] or hp<0 or hp>hp_max or hp_max<1:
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
				var restored=capped_healing(int(result["hp_current"]),hp_max,rolled)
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

static func single_parameters(profile: Dictionary, capability: String, opcode: String) -> Dictionary:
	var operations: Array = profile.get("operations",[])
	if profile.get("coverage")!="executable" or profile.get("capabilities")!=[capability] or operations.size()!=1:
		return {}
	var operation: Dictionary = operations[0]
	if operation.get("opcode")!=opcode or operation.get("version")!=1 or operation.get("when")!=true:
		return {}
	return operation.get("params",{})

static func class_healing(params: Dictionary, level: int, points: int, roll_healing: Callable) -> Dictionary:
	if level<1 or level>20 or points<1 or params.is_empty():
		return {"ok":false}
	if int(params["sides"])>0:
		var rolled: Dictionary=roll_healing.call(1,int(params["sides"]),level if params["add_level"] else 0)
		return {"ok":true,"rolls":[rolled],"total":rolled["total"]}
	return {"ok":true,"rolls":[],"total":points*int(params["healing_per_point"])}

static func travel_seconds(profile: Dictionary, distance: Variant, pace: String, difficult: bool, max_seconds: int) -> Variant:
	var dto = preload("res://world/world_dto.gd")
	var params = single_parameters(profile,"travel-pace","travel_pace")
	if not pace in ["slow","normal","fast"] or params.is_empty() or not dto.number(distance,0.000001,float(params[pace+"_daily"])):
		return null
	var seconds = ceili(float(distance)*3600.0/float(params[pace+"_mph"])*(2.0 if difficult else 1.0))
	return seconds if dto.whole(seconds,1,max_seconds) else null

static func feature_ac(profile: Dictionary, mods: Dictionary, armored: bool, shield: bool) -> Dictionary:
	var params = single_parameters(profile,"feature-ac","feature_ac")
	if params.is_empty():
		return {"ok":false}
	if params["requires_armor"]!=armored or (shield and not params["allows_shield"]):
		return {"ok":true,"applies":false}
	var ac = int(params["base"])
	if not armored:
		ac+=int(mods["dex"])
	if params["con"]:
		ac+=int(mods["con"])
	if params["wis"]:
		ac+=int(mods["wis"])
	return {"ok":true,"applies":true,"armor_class":ac}

static func proficiency_modifier(profile: Dictionary, bonus: int, multiplier: int) -> Variant:
	var params = single_parameters(profile,"scaled-proficiency","scale_proficiency")
	if params!={"bonus":{"input":"bonus"},"multiplier":{"input":"multiplier"}} or bonus<0 or bonus>9 or multiplier<0 or multiplier>2:
		return null
	return bonus*multiplier

static func ability_modifier(profile: Dictionary, score: int) -> Variant:
	var params = single_parameters(profile,"ability-modifier","ability_modifier")
	if params.get("score")!={"input":"score"} or params.get("baseline")!=10 or params.get("divisor")!=2 or score<1 or score>30:
		return null
	return floori(float(score-int(params["baseline"]))/float(params["divisor"]))

# The caller supplies verified ordinary object interactions and the acting
# creature's remaining turn resources. Project costs before committing either.
static func equipment_interaction_cost(profile: Dictionary, interactions: int, free_remaining: int, actions_remaining: int) -> Dictionary:
	var params = single_parameters(profile,"equipment-interaction-cost","equipment_interaction_cost")
	if params.get("free_interactions")!=1 or params.get("interactions_per_action")!=1:
		return {"ok":false,"error":"Invalid equipment interaction plan."}
	if interactions<1 or free_remaining<0 or free_remaining>int(params["free_interactions"]) or actions_remaining<0:
		return {"ok":false,"error":"Invalid equipment interaction budget."}
	var free_spent = mini(interactions,free_remaining)
	var actions_spent = ceili(float(interactions-free_spent)/int(params["interactions_per_action"]))
	if actions_spent>actions_remaining:
		return {"ok":false,"error":"Equipment interaction budget is insufficient."}
	return {"ok":true,"free_interactions_spent":free_spent,"actions_spent":actions_spent}

# The complete build supplies verified assistance and owns turn/time settlement.
static func armor_change_cost(profile: Dictionary, category: String, donning: bool, assisted: bool) -> Dictionary:
	var params = single_parameters(profile,"armor-change-cost","armor_change_cost")
	if params.is_empty() or not category in ["light","medium","heavy","shield"]:
		return {"ok":false,"error":"Invalid armor change context."}
	if category=="shield":
		return {"ok":true,"seconds":0,"actions":int(params["shield_actions"])}
	var seconds = int(params[category+("_don" if donning else "_doff")])
	if assisted and not donning:
		seconds = floori(float(seconds)/int(params["assisted_doff_divisor"]))
	return {"ok":true,"seconds":seconds,"actions":0}

# All positional, proficiency, grip and inventory facts come from verified
# state. This projection does not roll, spend ammunition or change a slot.
static func weapon_attack_context(profile: Dictionary, facts: Dictionary) -> Dictionary:
	var dto = preload("res://world/world_dto.gd")
	if not dto.exact_keys(facts,["two_handed","thrown","distance_feet","melee_reach_feet","small","mounted","use_dexterity","proficient","hostile_within_five","ammunition_count","loading_shot_spent","free_loading_hand","attacks_already_made"]):
		return {"ok":false,"error":"Verified weapon context is incomplete."}
	for flag in ["two_handed","thrown","small","mounted","use_dexterity","proficient","hostile_within_five","loading_shot_spent","free_loading_hand"]:
		if not facts[flag] is bool:
			return {"ok":false,"error":"Invalid weapon context flag."}
	if not dto.number(facts["distance_feet"],0,1000000) or not dto.whole(facts["melee_reach_feet"],0,1000) or not dto.whole(facts["ammunition_count"],0,1000000):
		return {"ok":false,"error":"Invalid distance, reach or ammunition."}
	var projected = weapon_profile(profile,facts["two_handed"])
	if not projected["ok"]:
		return projected
	var weapon: Dictionary = projected["weapon"]
	var properties: Array = weapon["properties"]
	var id = profile.get("canonical_id","")
	if not dto.whole(facts["attacks_already_made"],0,1000):
		return {"ok":false,"error":"Invalid attack count for this budget."}
	if id=="net" and (not weapon.get("net") is Dictionary or int(facts["attacks_already_made"])>=int(weapon["net"]["attacks_per_budget"])):
		return {"ok":false,"error":"The net requires an unused attack budget."}
	var thrown = facts["thrown"] or (weapon["attack_kind"]=="Ranged" and "thrown" in properties)
	var ranged = thrown or weapon["attack_kind"]=="Ranged"
	if thrown and ("thrown" not in properties or not weapon["throw_range"] is Dictionary):
		return {"ok":false,"error":"This weapon has no reviewed thrown range."}
	if "special" in properties and not id in ["lance","net"]:
		return {"ok":false,"error":"This weapon requires its special outcome."}
	if id=="lance" and not facts["mounted"] and not facts["two_handed"]:
		return {"ok":false,"error":"An unmounted lance attack requires two hands."}
	var normal_range = int(facts["melee_reach_feet"])+(5 if "reach" in properties else 0)
	var max_range = normal_range
	if ranged:
		var ranges: Dictionary = weapon["throw_range"] if thrown else weapon["range"]
		normal_range=int(ranges["normal"])
		max_range=int(ranges.get("long",normal_range))
	var distance: float = float(facts["distance_feet"])
	if distance>max_range:
		return {"ok":false,"error":"Target is outside weapon range."}
	var ammunition = 0
	if ranged and "ammunition" in properties:
		if int(facts["ammunition_count"])<1 or (not facts["two_handed"] and not facts["free_loading_hand"]):
			return {"ok":false,"error":"Ammunition or a free loading hand is required."}
		if "loading" in properties and facts["loading_shot_spent"]:
			return {"ok":false,"error":"Loading already used for this action, bonus action or reaction."}
		ammunition=1
	var ability = "dex" if weapon["attack_kind"]=="Ranged" else "str"
	if "finesse" in properties:
		ability="dex" if facts["use_dexterity"] else "str"
	return {"ok":true,"ability":ability,"proficient":facts["proficient"],"damage":weapon["damage"],
		"disadvantage":distance>normal_range or (ranged and facts["hostile_within_five"]) or ("heavy" in properties and facts["small"]) or (id=="lance" and distance<=5.0),
		"ammunition_spent":ammunition,"thrown":thrown,"attacks_per_budget":weapon.get("net",{}).get("attacks_per_budget"),"loading_shot_used":ammunition==1 and "loading" in properties}

static func carrying_limits(profile: Dictionary, strength: int, effective_size: String) -> Dictionary:
	var params = single_parameters(profile,"carrying-limits","carrying_limits")
	var sizes = ["tiny","small","medium","large","huge","gargantuan"]
	var size_index = sizes.find(effective_size)
	if params.is_empty() or strength<1 or strength>30 or size_index<0:
		return {"ok":false,"error":"Verified carrying statistics are missing."}
	var carry = float(strength*int(params["pounds_per_strength"]))
	if effective_size=="tiny":
		carry/=int(params["tiny_divisor"])
	elif size_index>2:
		carry*=pow(int(params["larger_step_multiplier"]),size_index-2)
	return {"ok":true,"carry_lb":carry,"push_drag_lift_lb":carry*int(params["push_drag_lift_multiplier"]),
		"over_capacity_push_drag_speed_feet":int(params["heavy_push_drag_speed"])}

# The returned descriptor is consumed only after the caller verifies a hit
# and binds the target creature and the owned net instance.
static func net_hit_effect(profile: Dictionary, target_size: String, has_form: bool) -> Dictionary:
	var projected = weapon_profile(profile,false)
	if not projected["ok"] or profile.get("canonical_id")!="net":
		return {"ok":false,"error":"Invalid net profile."}
	var rules: Dictionary = projected["weapon"].get("net",{})
	var sizes = ["tiny","small","medium","large","huge","gargantuan"]
	var target_index = sizes.find(target_size)
	if rules.is_empty() or target_index<0:
		return {"ok":false,"error":"Verified net target size is unavailable."}
	if not has_form or target_index>sizes.find(rules["maximum_target_size"]):
		return {"ok":true,"applies":false}
	return {"ok":true,"applies":true,"effect":rules.duplicate(true)}

static func worn_protection(profile: Dictionary, worn: bool, attuned: bool) -> Dictionary:
	var params = single_parameters(profile,"worn-protection","worn_protection")
	if params.is_empty():
		return {"ok":false,"error":"Invalid protective item profile."}
	var applies = (worn or not params["requires_worn"]) and (attuned or not params["requires_attunement"])
	return {"ok":true,"armor_class_bonus":int(params["armor_class_bonus"]) if applies else 0,
		"saving_throw_bonus":int(params["saving_throw_bonus"]) if applies else 0}

# The profile must be the verified granted feature for the fighter class level.
static func additional_action(profile: Dictionary, fighter_level: int, own_turn: bool, spent_since_rest: int, spent_this_turn: int) -> Dictionary:
	var params = single_parameters(profile,"additional-action","additional_action")
	if params.is_empty() or not own_turn or fighter_level<2 or fighter_level>20:
		return {"ok":false,"error":"Action Surge is unavailable."}
	if int(params["minimum_level"])!=(17 if fighter_level>=17 else 2):
		return {"ok":false,"error":"Action Surge does not match the verified fighter level."}
	if spent_since_rest<0 or spent_since_rest>=int(params["uses"]) or spent_this_turn<0 or spent_this_turn>=int(params["uses_per_turn"]):
		return {"ok":false,"error":"Action Surge resource is spent."}
	return {"ok":true,"actions_added":int(params["actions"]),"uses_spent":1,
		"reset_on_short_rest":params["reset_on_short_rest"],"reset_on_long_rest":params["reset_on_long_rest"]}

static func start_attunement(profile: Dictionary, active_count: int, duplicate: bool, eligible: bool, focused_rest_with_contact: bool, same_rest_as_identification: bool) -> Dictionary:
	var params=single_parameters(profile,"attunement-transition","attunement_transition")
	if params.is_empty() or active_count<0 or active_count>=int(params["max_items"]) or duplicate:
		return {"ok":false,"error":"Attunement item limit or duplicate item."}
	if not eligible or not focused_rest_with_contact or same_rest_as_identification:
		return {"ok":false,"error":"Attunement prerequisites or its dedicated rest were not established."}
	return {"ok":true,"transition":"attune"}

static func end_attunement(profile: Dictionary, reason: String, separation_seconds: int = 0, minimum_distance_feet: float = 0.0, cursed: bool = false, focused_rest: bool = false) -> Dictionary:
	var params=single_parameters(profile,"attunement-transition","attunement_transition")
	if params.is_empty():
		return {"ok":false,"error":"Invalid attunement plan."}
	match reason:
		"prerequisite_lost","creature_died","other_creature_attuned":
			return {"ok":true,"ends":true}
		"separation":
			return {"ok":true,"ends":separation_seconds>=int(params["separation_seconds"]) and minimum_distance_feet>float(params["separation_feet"])}
		"voluntary":
			return {"ok":true,"ends":focused_rest and not cursed}
	return {"ok":false,"error":"Unknown attunement ending reason."}

# State settlement must bind the item, verified ability or spell outcome,
# the acting turn and any dawn boundary identity before writing these results.
static func wand_charge_cost(profile: Dictionary, charges: int, requested: int, held: bool, action_available: bool) -> Dictionary:
	var params=single_parameters(profile,"wand-charges","wand_charges")
	if params.is_empty() or not held or not action_available or requested<1 or charges<requested:
		return {"ok":false,"error":"The wand charge or action requirement is unavailable."}
	if charges>int(params["capacity"]) or requested>int(params["max_spend"]):
		return {"ok":false,"error":"Charge request exceeds the wand limits."}
	var remaining=charges-requested
	return {"ok":true,"charges_remaining":remaining,"action_cost":1,
		"last_charge_check":remaining==0 and params["last_charge_check"]}

static func wand_dawn_recharge(profile: Dictionary, charges: int, die: int) -> Dictionary:
	var params=single_parameters(profile,"wand-charges","wand_charges")
	if params.is_empty() or charges<0 or charges>int(params["capacity"]) or die<1 or die>int(params["dawn_die_sides"]):
		return {"ok":false,"error":"Invalid wand recharge state or die."}
	return {"ok":true,"charges_after":mini(int(params["capacity"]),charges+die+int(params["dawn_bonus"]))}

static func wand_last_charge_outcome(profile: Dictionary, die: int) -> Dictionary:
	var params=single_parameters(profile,"wand-charges","wand_charges")
	if params.is_empty() or not params["last_charge_check"] or die<1 or die>20:
		return {"ok":false,"error":"Invalid last-charge check."}
	return {"ok":true,"destroyed":die==1}

# Each call projects one verified ground segment or stance change. Dash uses
# already earned this turn scale with the current modified speed.
static func combat_movement(profile: Dictionary, mode: String, speed: int, dash_uses: int, spent: float, feet: float, prone: bool, difficult: bool) -> Dictionary:
	var dto = preload("res://world/world_dto.gd")
	var params = single_parameters(profile,"combat-movement","combat_movement")
	if params.is_empty() or speed<0 or speed>1000000 or dash_uses<0 or dash_uses>1000:
		return {"ok":false,"error":"Invalid combat movement plan or speed."}
	if not dto.number(spent,0,1000000000) or not dto.number(feet,0,1000000000):
		return {"ok":false,"error":"Invalid verified movement distance."}
	var available = maxf(0.0,speed*(1+dash_uses*int(params["dash_speed_multiplier"]))-spent)
	var cost = 0.0
	var prone_after = prone
	match mode:
		"move","crawl":
			if feet<=0 or prone!=(mode=="crawl"):
				return {"ok":false,"error":"Movement mode is unavailable in this stance."}
			var multiplier = 1 + (int(params["difficult_extra"]) if difficult else 0)
			if mode=="crawl":
				multiplier+=int(params["crawl_extra"])
			cost=feet*multiplier
		"stand":
			if not prone or speed==0 or feet!=0:
				return {"ok":false,"error":"Standing requires a prone actor with positive speed."}
			cost=float(speed)/int(params["stand_speed_divisor"])
			prone_after=false
		"drop-prone":
			if feet!=0:
				return {"ok":false,"error":"Dropping prone does not include a movement segment."}
			prone_after=true
		_:
			return {"ok":false,"error":"Unsupported ground movement mode."}
	if cost>available:
		return {"ok":false,"error":"Insufficient movement remaining."}
	return {"ok":true,"movement_cost":cost,"remaining_feet":available-cost,"prone_after":prone_after}

static func combat_movement_action(profile: Dictionary, action: String, speed: int, action_available: bool) -> Dictionary:
	var params = single_parameters(profile,"combat-movement","combat_movement")
	if params.is_empty() or not action_available or speed<0 or speed>1000000 or not action in ["dash","disengage"]:
		return {"ok":false,"error":"Movement action unavailable."}
	return {"ok":true,"action_cost":int(params["action_cost"]),
		"extra_movement_feet":speed*int(params["dash_speed_multiplier"]) if action=="dash" else 0,
		"suppresses_opportunity_attacks":action=="disengage"}

# The caller verifies the clock window, actor starting HP, rest activity and
# prior benefit. This function projects only the sourced benefits.
static func long_rest_recovery(profile: Dictionary, facts: Dictionary) -> Dictionary:
	var dto = preload("res://world/world_dto.gd")
	var params = single_parameters(profile,"rest-clock","rest_clock")
	if not params.has("minimum_hit_dice_recovery") or not dto.exact_keys(facts,["elapsed","light","strenuous","since_last_benefit","starting_hp","hp","max_hp","hit_dice_total","hit_dice_spent"]):
		return {"ok":false,"error":"Verified long-rest inputs or profile are incomplete."}
	for key in ["elapsed","light","strenuous","starting_hp","hp","max_hp","hit_dice_total","hit_dice_spent"]:
		if not dto.whole(facts[key],0):
			return {"ok":false,"error":"Invalid rest clock or recovery value."}
	if facts["max_hp"]<1 or facts["hp"]>facts["max_hp"] or facts["starting_hp"]>facts["max_hp"] or facts["hit_dice_total"]<1 or facts["hit_dice_spent"]>facts["hit_dice_total"]:
		return {"ok":false,"error":"Invalid verified actor recovery state."}
	if facts["elapsed"]<params["long_seconds"] or facts["light"]>params["maximum_light_seconds"] or facts["strenuous"]>=params["strenuous_restart_seconds"] or facts["starting_hp"]<params["starting_hp_minimum"]:
		return {"ok":false,"error":"The rest did not satisfy the long-rest requirements."}
	var since_last = facts["since_last_benefit"]
	if since_last!=null and not dto.whole(since_last,int(params["long_interval"])):
		return {"ok":false,"error":"The previous long-rest benefit was less than one day ago."}
	var maximum = maxi(int(params["minimum_hit_dice_recovery"]),floori(float(facts["hit_dice_total"])/int(params["hit_dice_divisor"])))
	var recovered = mini(int(facts["hit_dice_spent"]),maximum)
	return {"ok":true,"hp_after":int(facts["max_hp"]),"hp_restored":int(facts["max_hp"])-int(facts["hp"]),
		"hit_dice_restored":recovered,"hit_dice_spent_after":int(facts["hit_dice_spent"])-recovered}

# A player decision supplies one verified available Hit Die per call. The
# scheduler settles each result before accepting another spend decision.
static func short_rest_hit_die(profile: Dictionary, elapsed: int, quiet_rest: bool, hp: int, max_hp: int, dice_available: int, sides: int, face: int, constitution: int) -> Dictionary:
	var params=single_parameters(profile,"rest-clock","rest_clock")
	if params.is_empty() or not quiet_rest or elapsed<int(params["short_seconds"]) or hp<0 or max_hp<1 or hp>max_hp:
		return {"ok":false,"error":"Short-rest recovery requirements are unavailable."}
	if dice_available<1 or not sides in [6,8,10,12] or face<1 or face>sides or constitution < -5 or constitution>10:
		return {"ok":false,"error":"Invalid verified Hit Die, roll or Constitution modifier."}
	var restored=mini(max_hp-hp,maxi(0,face+constitution))
	return {"ok":true,"hp_after":hp+restored,"hp_restored":restored,"hit_dice_spent":1}

static func healers_kit_use(profile: Dictionary, uses_left: int, action_available: bool, target_hp: int, target_alive: bool) -> Dictionary:
	var params=single_parameters(profile,"consumable-effect","consumable_effect")
	if params.get("effect_kind")!=1 or uses_left<1 or uses_left>int(params.get("uses",0)) or not action_available:
		return {"ok":false,"error":"Healer's kit use or action unavailable."}
	if target_hp!=0 or not target_alive:
		return {"ok":false,"error":"The target must be living and have zero hit points."}
	return {"ok":true,"uses_spent":1,"uses_remaining":uses_left-1,"action_cost":1,
		"effect":{"kind":"stabilize"}}

static func antitoxin_use(profile: Dictionary, uses_left: int, creature_type: String) -> Dictionary:
	var params=single_parameters(profile,"consumable-effect","consumable_effect")
	if params.get("effect_kind")!=2 or uses_left!=int(params.get("uses",0)):
		return {"ok":false,"error":"Antitoxin dose unavailable."}
	if not creature_type in ["aberration","beast","celestial","construct","dragon","elemental","fey","fiend","giant","humanoid","monstrosity","ooze","plant","undead"]:
		return {"ok":false,"error":"Verified creature type unavailable."}
	var effect = {}
	if not creature_type in ["construct","undead"]:
		effect={"kind":"saving_throw_advantage","against":"poison","duration_seconds":int(params["duration_seconds"])}
	return {"ok":true,"uses_spent":1,"uses_remaining":0,"effect":effect}

# One verified daily boundary. Half-days are integers to avoid rounding the
# starvation clock. Actual saves, condition ordering and persistence are external.
static func daily_supplies(profile: Dictionary, food_lb: float, water_gal: float, hot: bool, constitution: int, previous_half_days: int, exhaustion: int) -> Dictionary:
	var dto=preload("res://world/world_dto.gd")
	var p=single_parameters(profile,"daily-supplies","daily_supplies")
	if p.is_empty() or not dto.number(food_lb,0,1000000) or not dto.number(water_gal,0,1000000):
		return {"ok":false,"error":"Invalid daily supply inputs."}
	if constitution < -5 or constitution>10 or previous_half_days<0 or previous_half_days>=1000000 or exhaustion<0 or exhaustion>6:
		return {"ok":false,"error":"Invalid verified constitution or exhaustion state."}
	var denominator=int(p["half_divisor"])
	var food_required=float(p["food_lb"])
	var food_full=food_lb>=food_required
	var half_days=previous_half_days
	if food_full:
		half_days=0
	elif food_lb==food_required/denominator:
		half_days+=1
	elif food_lb==0.0:
		half_days+=denominator
	else:
		return {"ok":false,"error":"Food intake is outside the reviewed full, half or no ration cases."}
	var food_limit=maxi(int(p["food_days_minimum"]),int(p["food_days_base"])+constitution)*denominator
	var water_required=float(p["water_gal"])*(int(p["hot_water_multiplier"]) if hot else 1)
	var water_full=water_gal>=water_required
	var water_below_half=water_gal<water_required/denominator
	var needs_save=not water_full and not water_below_half
	var delta=int(p["water_exhaustion_if_exhausted"]) if exhaustion>0 else int(p["water_exhaustion"])
	return {"ok":true,"days_without_food_halves":half_days,"food_exhaustion":1 if half_days>food_limit else 0,
		"water_save_ability":"con" if needs_save else null,"water_save_dc":int(p["water_save_dc"]) if needs_save else null,
		"water_exhaustion":delta if water_below_half else 0,"water_exhaustion_on_failure":delta if needs_save else 0,
		"can_remove_supply_exhaustion":food_full and water_full}

# Afflictions passed here are distinct verified instances on the touched target.
static func lay_on_hands(profile: Dictionary, paladin_level: int, pool: int, action_available: bool, touch_verified: bool, creature_type: String, hp: int, max_hp: int, requested_healing: int, cures: Array) -> Dictionary:
	var p=single_parameters(profile,"class-healing","class_healing")
	if profile.get("canonical_id")!="lay-on-hands" or not p.has("cure_cost") or not action_available or not touch_verified:
		return {"ok":false,"error":"Lay on Hands action or verified touch unavailable."}
	if not creature_type in ["aberration","beast","celestial","dragon","elemental","fey","fiend","giant","humanoid","monstrosity","ooze","plant"]:
		return {"ok":false,"error":"The creature type is ineligible or unavailable."}
	if paladin_level<1 or paladin_level>20 or pool<1 or pool>paladin_level*int(p["max_per_level"]) or hp<0 or hp>max_hp or max_hp<1 or requested_healing<0:
		return {"ok":false,"error":"Invalid Lay on Hands resources or target HP."}
	if (requested_healing>0)==(not cures.is_empty()) or requested_healing>max_hp-hp:
		return {"ok":false,"error":"Choose available healing or verified afflictions."}
	var cost=requested_healing+cures.size()*int(p["cure_cost"])
	if cost>pool:
		return {"ok":false,"error":"Insufficient Lay on Hands pool."}
	var seen={}
	for cure in cures:
		if not cure is Dictionary or not cure.get("id") is String or cure["id"].is_empty() or seen.has(cure["id"]) or not cure.get("kind") in ["disease","poison"]:
			return {"ok":false,"error":"Cure requires distinct verified afflictions."}
		seen[cure["id"]]=true
	return {"ok":true,"action_cost":1,"pool_spent":cost,"pool_remaining":pool-cost,"hp_after":hp+requested_healing,
		"cures":cures.duplicate(true),"replenish_on_long_rest":p["replenish_on_long_rest"]}

# One completed hour, scheduled by the authoritative journey clock.
static func travel_hour(profile: Dictionary, pace: String, completed_hours: int) -> Dictionary:
	var p=single_parameters(profile,"travel-pace","travel_pace")
	if not p.has("normal_hours") or not pace in ["slow","normal","fast"] or completed_hours<1:
		return {"ok":false,"error":"Invalid verified travel hour."}
	var extra=maxi(0,completed_hours-int(p["normal_hours"]))
	return {"ok":true,"miles":int(p[pace+"_mph"]),"passive_perception_modifier":-int(p["fast_passive_perception_penalty"]) if pace=="fast" else 0,
		"forced_march_dc":int(p["forced_march_base_dc"])+extra if extra>0 else null,"save_ability":"con" if extra>0 else null,
		"exhaustion_on_failure":int(p["forced_march_exhaustion"]) if extra>0 else 0}

static func object_use_cost(profile: Dictionary, requires_action: bool, free_remaining: int, actions_remaining: int) -> Dictionary:
	var p=single_parameters(profile,"object-use-cost","object_use_cost")
	if p.is_empty() or free_remaining<0 or free_remaining>int(p["free_per_turn"]) or actions_remaining<0:
		return {"ok":false,"error":"Invalid object interaction budget."}
	if not requires_action and free_remaining>0:
		return {"ok":true,"free_spent":1,"actions_spent":0}
	var cost=int(p["action_cost"])
	if actions_remaining<cost:
		return {"ok":false,"error":"Use an Object action unavailable."}
	return {"ok":true,"free_spent":0,"actions_spent":cost}

# Input level is the class level for the verified feature grant.
static func feature_check(profile: Dictionary, class_level: int, ability: String, proficiency: int, already_proficient: bool, running_long_jump: bool = false, strength_modifier: int = 0) -> Dictionary:
	var p=single_parameters(profile,"feature-check","feature_check")
	if p.is_empty() or not ability in ["str","dex","con","int","wis","cha"] or class_level<1 or class_level>20 or proficiency<2 or proficiency>6 or strength_modifier < -5 or strength_modifier > 10:
		return {"ok":false}
	var eligible=class_level>=int(p["minimum_level"])
	var applies=eligible and not already_proficient and (not p["physical_only"] or ability in ["str","dex","con"])
	var rounded=ceili(proficiency/2.0) if p["round_up"] else floori(proficiency/2.0)
	return {"ok":true,"check_bonus":rounded if applies else 0,
		"running_long_jump_bonus_feet":strength_modifier if eligible and p["jump_bonus"] and running_long_jump else 0}

static func feature_speed(profile: Dictionary, class_level: int, armor: String, shield: bool) -> Dictionary:
	var p=single_parameters(profile,"feature-speed","feature_speed")
	if p.is_empty() or class_level<0 or class_level>20 or not armor in ["none","light","medium","heavy"]:
		return {"ok":false}
	var applies=class_level>=int(p["minimum_level"])
	match int(p["armor_rule"]):
		1: applies=applies and armor!="heavy"
		2: applies=applies and armor=="none" and not shield
	var bonus=int(p["bonus"])
	if p["monk_tiers"]:
		for threshold in [6,10,14,18]:
			if class_level>=threshold:
				bonus+=5
	return {"ok":true,"base_speed":int(p["base"]) if applies and int(p["base"])>0 else null,
		"bonus_feet":bonus if applies else 0,"vertical_or_liquid_on_turn":applies and p["monk_tiers"] and class_level>=9}

static func feature_proficiency(profile: Dictionary, existing: Array) -> Dictionary:
	var p=single_parameters(profile,"feature-proficiency","feature_proficiency")
	if p.is_empty():
		return {"ok":false}
	var grants=existing.duplicate()
	for id in p["grants"]:
		if not id in grants:
			grants.append(id)
	return {"ok":true,"proficiency_ids":grants}

static func grappler(profile: Dictionary, strength: int, own_grapple_verified: bool, pin_requested: bool, action_available: bool, check_succeeded: Variant = null) -> Dictionary:
	var p=single_parameters(profile,"grappler","grappler")
	if p.is_empty() or strength<int(p["minimum_strength"]) or strength>30 or not own_grapple_verified:
		return {"ok":false,"error":"Verified Grappler prerequisites unavailable."}
	if not pin_requested:
		return {"ok":true,"attack_advantage":true}
	if not action_available or (check_succeeded!=null and not check_succeeded is bool):
		return {"ok":false,"error":"Pin action or grapple check unavailable."}
	return {"ok":true,"action_cost":int(p["action_cost"]),"requires_grapple_check":check_succeeded==null,
		"restrain_both_until_grapple_ends":check_succeeded==true}

# Use the weapon's canonical classification, not whether this particular
# attack was thrown. A shield is not a second weapon.
static func weapon_style(profile: Dictionary, classification: String, wielded_in_one_hand: bool, other_weapon_wielded: bool) -> Dictionary:
	var p=single_parameters(profile,"weapon-style","weapon_style")
	if p.is_empty() or not classification in ["melee","ranged"]:
		return {"ok":false}
	var archery=int(p["attack_bonus"])>0
	var dueling=not archery and classification=="melee" and wielded_in_one_hand and not other_weapon_wielded
	return {"ok":true,"attack_bonus":int(p["attack_bonus"]) if archery and classification=="ranged" else 0,
		"damage_bonus":int(p["damage_bonus"]) if dueling else 0,"style_key":"archery" if archery else "dueling"}

static func trait_defense(profile: Dictionary, effect: String) -> Dictionary:
	var p=single_parameters(profile,"trait-defense","trait_defense")
	if p.is_empty() or not effect in ["poison","frightened","fire"]:
		return {"ok":false}
	return {"ok":true,
		"save_advantage":(effect=="poison" and p["poison_save_advantage"]) or (effect=="frightened" and p["fear_save_advantage"]),
		"damage_resistance":(effect=="poison" and p["poison_resistance"]) or (effect=="fire" and p["fire_resistance"])}

static func healing_spell_cost(profile: Dictionary) -> Dictionary:
	var operations: Array = profile.get("operations",[])
	if profile.get("coverage")!="executable" or profile.get("capabilities")!=["first-level-healing-spell"] or operations.size()!=3:
		return {}
	if operations.map(func(op): return op.get("opcode"))!=["reserve_spell_cast","roll_spell_healing","heal_hp"]:
		return {}
	if not operations.all(func(op): return op.get("version")==1 and op.get("when")==true):
		return {}
	return operations[0]["params"]

# Caller proves casting access, components, self-target and available action.
# The executor stages the slot before rolling. The caller settles once.
static func healing_spell(profile: Dictionary, slots_available: int, hp: int, hp_max: int, casting_modifier: int, life_healing: bool, roll_healing: Callable) -> Dictionary:
	var cost=healing_spell_cost(profile)
	if cost.is_empty() or slots_available<1 or hp<0 or hp>hp_max or hp_max<1 or casting_modifier < -5 or casting_modifier > 10:
		return {"ok":false,"error":"Healing spell slot or verified context unavailable."}
	var operations: Array=profile["operations"]
	var params: Dictionary=operations[1]["params"]
	if params["modifier"]!={"input":"casting_modifier"} or operations[2]["params"]!={"amount":{"output":operations[1]["output"]}}:
		return {"ok":false,"error":"Invalid healing spell bindings."}
	var modifier=casting_modifier+(int(params["life_bonus"]) if life_healing else 0)
	var roll: Dictionary=roll_healing.call(1,int(params["sides"]),modifier)
	var restored=capped_healing(hp,hp_max,int(roll["total"]))
	return {"ok":true,"slot_debit":1,"slot_level":int(cost["slot_level"]),"seconds":int(cost["seconds"]),
		"rolls":[roll],"hp_restored":restored,"hp_current":hp+restored}

static func capped_healing(hp: int, hp_max: int, total: int) -> int:
	return mini(hp_max-hp,maxi(0,total))

# M05 projections bind actor facts supplied by the authoritative store.
# Spell-specific eligibility, dice generation and settlement belong to the cast route.
static func spell_numbers(profile: Dictionary, casting_modifier: int, proficiency: int) -> Dictionary:
	var params = single_parameters(profile,"spell-numbers","spell_numbers")
	if params.get("casting_modifier")!={"input":"casting_modifier"} or params.get("proficiency")!={"input":"proficiency"} or params.get("base_dc")!=8:
		return {"ok":false,"error":"Invalid spell statistics plan."}
	if casting_modifier < -5 or casting_modifier > 10 or proficiency < 0 or proficiency > 9:
		return {"ok":false,"error":"Invalid caster statistics."}
	var modifier = casting_modifier+proficiency
	return {"ok":true,"attack_modifier":modifier,"save_dc":int(params["base_dc"])+modifier}

static func spell_damage_dice(profile: Dictionary, spell_id: String, character_level: int, slot_level: int) -> Dictionary:
	var params = single_parameters(profile,"spell-numbers","spell_numbers")
	var spell: Dictionary = params.get("damage_dice",{}).get(spell_id,{})
	return scaled_spell_dice(spell,character_level,slot_level)

static func scaled_spell_dice(spell: Dictionary, character_level: int, slot_level: int) -> Dictionary:
	if spell.is_empty() or character_level<1 or character_level>20 or slot_level<int(spell["level"]) or slot_level>9:
		return {"ok":false,"error":"Missing or invalid spell damage scaling context."}
	var tiers: Dictionary = spell["dice"]
	var expression = ""
	if spell["level"]==0:
		if slot_level!=0:
			return {"ok":false,"error":"A cantrip does not use a spell slot."}
		for level in range(character_level,0,-1):
			if tiers.has(str(level)):
				expression=tiers[str(level)]
				break
	else:
		expression=tiers.get(str(slot_level),"")
	var parts = expression.split("d")
	if parts.size()!=2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return {"ok":false,"error":"Missing pinned dice expression for this level."}
	return {"ok":true,"count":int(parts[0]),"sides":int(parts[1]),"damage_type":spell["type"]}

static func roll_spell_damage(dice: Dictionary, critical: bool, roll_die: Callable = Callable()) -> Dictionary:
	var dto = preload("res://world/world_dto.gd")
	if dice.get("ok")!=true or not dto.whole(dice.get("count"),1,100) or not dice.get("sides") in [4,6,8,10,12,20] or not dice.get("damage_type") is String:
		return {"ok":false,"error":"Invalid spell damage dice."}
	var sides = int(dice["sides"])
	var values: Array[int] = []
	var total = 0
	for _index in range(int(dice["count"])*(2 if critical else 1)):
		var face = roll_die.call(sides) if roll_die.is_valid() else randi_range(1,sides)
		if not dto.whole(face,1,sides):
			return {"ok":false,"error":"Invalid spell damage roll."}
		values.append(int(face))
		total+=int(face)
	return {"ok":true,"values":values,"total":total,"damage_type":dice["damage_type"],"sides":sides}

static func spell_cover_bonus(profile: Dictionary, cover: String, ignores_cover: bool, applies: bool) -> Variant:
	var params = single_parameters(profile,"spell-cover","spell_cover")
	if (params.get("half")!=2 or params.get("three_quarters")!=5) or not cover in ["none","half","three_quarters","total"]:
		return null
	# Total cover blocks direct targeting unless the reviewed rule grants an exception.
	if cover=="total":
		return null
	return int(params.get(cover,0)) if applies and not ignores_cover else 0

static func spell_attack_outcome(cover_profile: Dictionary, values: Array, mode: String, modifier: int, ac: int, cover: String) -> Dictionary:
	var bonus = spell_cover_bonus(cover_profile,cover,false,true)
	if bonus==null or ac<0 or ac>100:
		return {"ok":false,"error":"Invalid attack target or cover."}
	return preload("res://turns/combat_attack.gd").attack_outcome(values,mode,modifier,ac+int(bonus))

static func spell_save_outcome(save_profile: Dictionary, cover_profile: Dictionary, values: Array, mode: String, modifier: int, dc: int, ability: String, cover: String, ignores_cover: bool, automatic_failure: bool) -> Dictionary:
	var raw = preload("res://turns/raw_mechanics.gd")
	var params = single_parameters(save_profile,"saving-throw-outcome","at_least")
	var cover_bonus = spell_cover_bonus(cover_profile,cover,ignores_cover,ability=="dex")
	if params!={"value":{"input":"total"},"threshold":{"input":"dc"}} or cover_bonus==null or not ability in raw.ABILITIES or modifier < -30 or modifier > 100 or dc<0 or dc>100000:
		return {"ok":false,"error":"Invalid saving throw context."}
	if automatic_failure:
		return {"ok":true,"success":false,"automatic_failure":true} if values.is_empty() else {"ok":false,"error":"An automatic failure has no dice."}
	var face = raw.selected_die(values,mode)
	if face==null:
		return {"ok":false,"error":"Invalid saving throw dice."}
	var total = int(face)+modifier+int(cover_bonus)
	return {"ok":true,"selected":face,"total":total,"success":total>=dc,"automatic_failure":false}

static func spell_target_selection(ids: Array, eligible: Dictionary, minimum: int, maximum: int) -> Dictionary:
	var dto = preload("res://world/world_dto.gd")
	if minimum<0 or maximum<minimum or maximum>128 or ids.size()<minimum or ids.size()>maximum:
		return {"ok":false,"error":"Invalid target count."}
	var chosen = {}
	for id in ids:
		if not dto.id_valid(id) or chosen.has(id) or eligible.get(id)!=true:
			return {"ok":false,"error":"Target selection contains an unverified or duplicate identity."}
		chosen[id]=true
	return {"ok":true,"targets":ids.duplicate()}

static func spell_damage_by_target(profile: Dictionary, amount: int, save_outcomes: Dictionary, snapshots: Dictionary, on_success: String) -> Dictionary:
	var dto = preload("res://world/world_dto.gd")
	var attack = preload("res://turns/combat_attack.gd")
	var params = single_parameters(profile,"spell-damage","spell_damage")
	if params.get("half_divisor")!=2 or amount<0 or amount>100000 or not on_success in ["none","half"]:
		return {"ok":false,"error":"Invalid spell damage plan or roll."}
	# Eligibility has already produced the exact set of bound snapshots.
	var eligible = {}
	for id in snapshots:
		eligible[id]=true
	var selection = spell_target_selection(save_outcomes.keys(),eligible,1,128)
	if not selection.get("ok",false) or snapshots.size()!=save_outcomes.size():
		return {"ok":false,"error":"Missing or invalid target snapshots."}
	var targets = {}
	for id in selection["targets"]:
		var succeeded = save_outcomes[id]
		var snap = snapshots[id]
		if not succeeded is bool or not dto.exact_keys(snap,["hp","hp_max","temporary_hp","resistant","vulnerable","immune"]):
			return {"ok":false,"error":"Invalid saving throw outcome or target snapshot."}
		if not dto.whole(snap["hp_max"],1) or not dto.whole(snap["hp"],0,int(snap["hp_max"])) or not dto.whole(snap["temporary_hp"]) or not snap["resistant"] is bool or not snap["vulnerable"] is bool or not snap["immune"] is bool:
			return {"ok":false,"error":"Invalid damage target statistics."}
		var adjusted = amount
		if succeeded:
			adjusted=floori(float(amount)/int(params["half_divisor"])) if on_success=="half" else 0
		var projected = attack.damage_projection(adjusted,int(snap["hp"]),int(snap["hp_max"]),int(snap["temporary_hp"]),snap["resistant"],snap["vulnerable"],snap["immune"])
		if not projected.get("ok",false):
			return projected
		targets[id]=projected
	return {"ok":true,"targets":targets}

# Evaluate once per verified damage source after the damage is applied.
static func concentration_save_dc(profile: Dictionary, damage_taken: int) -> Dictionary:
	var params = single_parameters(profile,"spell-numbers","spell_numbers")
	if params.get("concentration_dc_floor")!=10 or params.get("concentration_dc_divisor")!=2 or damage_taken<0 or damage_taken>200000:
		return {"ok":false,"error":"Invalid concentration damage context."}
	if damage_taken==0:
		return {"ok":true,"requires_save":false}
	var dc = maxi(int(params["concentration_dc_floor"]),floori(float(damage_taken)/int(params["concentration_dc_divisor"])))
	return {"ok":true,"requires_save":true,"ability":"con","dc":dc}

# The caller supplies verified caster access, components and spatial state.
# This reserves a cost in the projection, for the guarded cast settlement.
static func prepare_save_cantrip(profile: Dictionary, stats_rule: Dictionary, context: Dictionary) -> Dictionary:
	var dto = preload("res://world/world_dto.gd")
	var operations: Array = profile.get("operations",[])
	if profile.get("coverage")!="executable" or profile.get("capabilities")!=["visible-creature-save-cantrip"] or operations.map(func(op): return op.get("opcode"))!=["reserve_cantrip","force_spell_save","roll_cantrip_damage"] or not operations.all(func(op): return op.get("version")==1 and op.get("when")==true):
		return {"ok":false,"error":"Invalid save cantrip plan."}
	var cost: Dictionary = operations[0]["params"]
	var save: Dictionary = operations[1]["params"]
	if not dto.exact_keys(context,["target_id","target_kind","distance_feet","visible","clear_path","cover","cantrip_available","verbal_available","somatic_available","action_available","character_level","casting_modifier","proficiency"]):
		return {"ok":false,"error":"Missing verified casting or targeting context."}
	if context["target_kind"]!="creature" or context["visible"]!=true or context["clear_path"]!=true or not context["cover"] in ["none","half","three_quarters"] or not dto.number(context["distance_feet"],0,float(cost["range_feet"])):
		return {"ok":false,"error":"The cast requires a visible creature in range with a clear path."}
	if context["cantrip_available"]!=true or context["verbal_available"]!=true or context["somatic_available"]!=true or context["action_available"]!=true:
		return {"ok":false,"error":"Cantrip access, components or available action could not be verified."}
	if not dto.whole(context["character_level"],1,20) or not dto.whole(context["casting_modifier"],-5,10) or not dto.whole(context["proficiency"],0,9):
		return {"ok":false,"error":"Invalid casting statistics."}
	var target_id = context["target_id"]
	var selection = spell_target_selection([target_id],{target_id:true},1,1)
	if not selection.get("ok",false):
		return selection
	var stats = spell_numbers(stats_rule,int(context["casting_modifier"]),int(context["proficiency"]))
	var dice = scaled_spell_dice(operations[2]["params"]["damage"],int(context["character_level"]),0)
	if not stats.get("ok",false) or not dice.get("ok",false):
		return {"ok":false,"error":"Missing reviewed spell statistics or damage."}
	return {"ok":true,"record_key":profile["record_key"],"target_id":target_id,"cover":context["cover"],
		"ability":save["ability"],"ignores_cover":save["ignores_cover"],"dc":stats["save_dc"],"dice":dice,
		"action_cost":int(cost["action_cost"]),"slot_cost":int(cost["slot_cost"]),"seconds":int(cost["seconds"])}

# The save dice are resolved by Godot or recovered from a settled decision.
# Damage dice are generated only when the target fails the save.
static func resolve_save_cantrip(prepared: Dictionary, save_rule: Dictionary, cover_rule: Dictionary, damage_rule: Dictionary, save_facts: Dictionary, target_hp: Dictionary, roll_die: Callable = Callable()) -> Dictionary:
	var dto = preload("res://world/world_dto.gd")
	if not prepared.get("ok",false) or not dto.exact_keys(save_facts,["values","mode","modifier","automatic_failure"]) or not save_facts["values"] is Array or not save_facts["mode"] is String or not save_facts["automatic_failure"] is bool or not dto.whole(save_facts["modifier"],-30,100):
		return {"ok":false,"error":"Verified saving throw context is required."}
	var save = spell_save_outcome(save_rule,cover_rule,save_facts["values"],save_facts["mode"],int(save_facts["modifier"]),prepared["dc"],prepared["ability"],prepared["cover"],prepared["ignores_cover"],save_facts["automatic_failure"])
	if not save.get("ok",false):
		return save
	var damage: Dictionary = {}
	if not save["success"]:
		damage=roll_spell_damage(prepared["dice"],false,roll_die)
		if not damage.get("ok",false):
			return damage
	var target_id = prepared["target_id"]
	var projection = spell_damage_by_target(damage_rule,int(damage.get("total",0)),{target_id:save["success"]},{target_id:target_hp},"none")
	if not projection.get("ok",false):
		return projection
	var save_receipt: Dictionary = save.duplicate(true)
	save_receipt.merge({"ability":prepared["ability"],"dc":prepared["dc"],"values":save_facts["values"].duplicate(),"mode":save_facts["mode"]})
	return {"ok":true,"record_key":prepared["record_key"],"target_id":target_id,"save":save_receipt,
		"damage_roll":damage,"target":projection["targets"][target_id],"action_cost":prepared["action_cost"],"slot_cost":prepared["slot_cost"],"seconds":prepared["seconds"]}

# An actor's active condition IDs come from the committed effect projection.
# This operation returns restrictions and roll facts without changing state.
static func condition_projection(active_ids: Array, context: Dictionary) -> Dictionary:
	var dto = preload("res://world/world_dto.gd")
	var catalogue = preload("res://rules/mechanics_catalogue.gd")
	var keys = ["kind","ability","requires_sight","requires_hearing","distance_feet"]
	if context.has("relations"):
		keys.append("relations")
	if not dto.exact_keys(context,keys) or active_ids.size()>15 or not context["kind"] in ["ability_check","saving_throw","attack","defend","social_defend","movement","action"]:
		return {"ok":false,"error":"Invalid condition projection context."}
	var kind: String = context["kind"]
	var relations = context.get("relations",{})
	if not relations is Dictionary:
		return {"ok":false,"error":"Invalid condition source facts."}
	for key in relations:
		if not key in ["fear_visible","voluntary_approach","charmer_counterparty","harmful_action"] or not relations[key] is bool:
			return {"ok":false,"error":"Invalid condition source fact."}
	var ability = context["ability"]
	var distance = context["distance_feet"]
	if not context["requires_sight"] is bool or not context["requires_hearing"] is bool or (distance!=null and not dto.number(distance,0,1000000)):
		return {"ok":false,"error":"Invalid sense or distance context."}
	if kind in ["ability_check","saving_throw"] and not ability in preload("res://turns/raw_mechanics.gd").ABILITIES:
		return {"ok":false,"error":"A check or save needs a verified ability."}
	var flags = {}
	var refs = []
	var seen = {}
	for id in active_ids:
		if not id is String or id.is_empty() or seen.has(id):
			return {"ok":false,"error":"Invalid or duplicate active condition identity."}
		seen[id]=true
		var record = catalogue.lookup("conditions",id)
		var params = single_parameters(record.get("profile",{}),"condition-flags","condition_flags")
		if not params.get("flags") is Array:
			return {"ok":false,"error":"Condition requires a reviewed operation: "+id}
		for flag in params["flags"]:
			flags[flag]=true
		refs.append(record["profile"]["record_key"])
	var advantage = false
	var disadvantage = false
	var automatic_failure = false
	var critical_on_hit = false
	var blocked = false
	if kind in ["attack","ability_check"] and flags.has("fear_source_roll_disadvantage") and not relations.has("fear_visible"):
		return {"ok":false,"error":"A fear source requires verified line of sight."}
	match kind:
		"ability_check":
			disadvantage=flags.has("ability_check_disadvantage") or (flags.has("fear_source_roll_disadvantage") and relations["fear_visible"])
			automatic_failure=(context["requires_sight"] and flags.has("cannot_see")) or (context["requires_hearing"] and flags.has("cannot_hear"))
		"saving_throw":
			disadvantage=ability=="dex" and flags.has("dexterity_save_disadvantage")
			automatic_failure=ability in ["str","dex"] and flags.has("fail_strength_dexterity_saves")
		"attack":
			advantage=flags.has("outgoing_attack_advantage")
			disadvantage=flags.has("outgoing_attack_disadvantage") or (flags.has("fear_source_roll_disadvantage") and relations["fear_visible"])
			if flags.has("cannot_harm_charmer") and not relations.has("charmer_counterparty"):
				return {"ok":false,"error":"An attack by a charmed actor requires verified target identity."}
			blocked=flags.has("incapacitated") or (flags.has("cannot_harm_charmer") and relations["charmer_counterparty"])
		"social_defend":
			if flags.has("charmer_social_advantage") and not relations.has("charmer_counterparty"):
				return {"ok":false,"error":"This social check requires verified charmer identity."}
			advantage=flags.has("charmer_social_advantage") and relations["charmer_counterparty"]
		"action":
			if flags.has("cannot_harm_charmer") and (not relations.has("harmful_action") or (relations["harmful_action"] and not relations.has("charmer_counterparty"))):
				return {"ok":false,"error":"Verify whether the action harms the charmer."}
			blocked=flags.has("incapacitated") or (flags.has("cannot_harm_charmer") and relations["harmful_action"] and relations["charmer_counterparty"])
		"movement":
			if flags.has("cannot_approach_fear_source") and not relations.has("voluntary_approach"):
				return {"ok":false,"error":"The movement needs verified direction relative to the fear source."}
			blocked=flags.has("cannot_move") or flags.has("speed_zero") or (flags.has("cannot_approach_fear_source") and relations["voluntary_approach"])
		"defend":
			var prone_rule = flags.has("incoming_attack_depends_on_distance")
			var critical_rule = flags.has("critical_hit_within_five_feet")
			if (prone_rule or critical_rule) and distance==null:
				return {"ok":false,"error":"Defending against this attack requires verified distance."}
			var within_five = distance!=null and float(distance)<=5.0
			advantage=flags.has("incoming_attack_advantage") or (prone_rule and within_five)
			disadvantage=flags.has("incoming_attack_disadvantage") or (prone_rule and not within_five)
			critical_on_hit=critical_rule and within_five
	return {"ok":true,"flags":flags,"advantage":advantage,"disadvantage":disadvantage,
		"automatic_failure":automatic_failure,"critical_on_hit":critical_on_hit,"blocked":blocked,"record_keys":refs}

static func exhaustion_projection(level: int) -> Dictionary:
	var catalogue = preload("res://rules/mechanics_catalogue.gd")
	var record = catalogue.lookup("conditions","exhaustion")
	var params = single_parameters(record.get("profile",{}),"exhaustion-thresholds","exhaustion_thresholds")
	if params.is_empty() or level<0 or level>int(params["death_at"]):
		return {"ok":false,"error":"Invalid 2014 exhaustion level or profile."}
	var attack_and_save = level>=int(params["attack_and_save_disadvantage_at"])
	return {"ok":true,"level":level,"record_key":record["profile"]["record_key"],
		"check_disadvantage":level>=int(params["check_disadvantage_at"]),
		"attack_disadvantage":attack_and_save,"save_disadvantage":attack_and_save,
		"speed_halved":level>=int(params["speed_halved_at"]),
		"hp_max_halved":level>=int(params["hp_max_halved_at"]),
		"speed_zero":level>=int(params["speed_zero_at"]),"dead":level>=int(params["death_at"])}

# Bind save modifiers from a verified actor snapshot and active condition IDs.
# The scheduler may use the result to open a decision before generating dice.
static func spell_save_context(ability: String, active_conditions: Array, exhaustion: int, stats: Dictionary) -> Dictionary:
	var dto = preload("res://world/world_dto.gd")
	var keys = ["ability_modifier","proficiency_modifier","effect_modifier","advantage","disadvantage"]
	if not dto.exact_keys(stats,keys) or not dto.whole(stats["ability_modifier"],-5,10) or not dto.whole(stats["proficiency_modifier"],0,9) or not dto.whole(stats["effect_modifier"],-25,75) or not stats["advantage"] is bool or not stats["disadvantage"] is bool:
		return {"ok":false,"error":"Invalid verified saving throw statistics."}
	var conditions = condition_projection(active_conditions,{"kind":"saving_throw","ability":ability,
		"requires_sight":false,"requires_hearing":false,"distance_feet":null})
	if not conditions.get("ok",false):
		return conditions
	var fatigue = exhaustion_projection(exhaustion)
	if not fatigue.get("ok",false) or fatigue.get("dead",false):
		return {"ok":false,"error":"Invalid or dead saving throw target."}
	var advantage = stats["advantage"] or conditions["advantage"]
	var disadvantage = stats["disadvantage"] or conditions["disadvantage"] or fatigue["save_disadvantage"]
	var mode = "normal" if advantage==disadvantage else ("advantage" if advantage else "disadvantage")
	var modifier = int(stats["ability_modifier"])+int(stats["proficiency_modifier"])+int(stats["effect_modifier"])
	var records: Array = conditions["record_keys"].duplicate()
	if exhaustion>0:
		records.append(fatigue["record_key"])
	return {"ok":true,"mode":mode,"modifier":modifier,"automatic_failure":conditions["automatic_failure"],"record_keys":records}
