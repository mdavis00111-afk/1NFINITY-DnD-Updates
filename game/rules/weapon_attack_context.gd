extends RefCounted
## Pure attack-context projection. Inputs must come from verified encounter facts,
## never directly from translator arguments. No rolls or inventory mutation.
const DTO = preload("res://world/world_dto.gd")
const PROFILES = preload("res://rules/mechanics_catalogue.gd")

static func project(weapon_id: String, mode: String, facts: Dictionary, modifiers: Dictionary, ability: String) -> Dictionary:
	var rules = PROFILES.attack_parameters("weapon")
	var weapon = PROFILES.equipment_parameters(weapon_id)
	if rules.is_empty() or weapon.is_empty():
		return {"ok":false,"error":"Reviewed weapon parameters unavailable."}
	if not DTO.whole(facts.get("distance_feet"),0,100000) or not facts.get("close_hostile") is bool or not facts.get("attacker_visible") is bool or not facts.get("target_visible") is bool:
		return {"ok":false,"error":"Verified attack context unavailable."}
	var cover = facts.get("cover")
	if not rules["cover_ac"].has(cover):
		return {"ok":false,"error":"Cover prevents attack or is unresolved."}
	var props: Array = weapon.get("properties",[]).map(func(p): return p.get("index",""))
	if "special" in props:
		return {"ok":false,"error":"Special weapon handler required."}
	var limits: Dictionary = {}
	var allowed_ability = str(rules["melee_ability"])
	match mode:
		"melee":
			if weapon.get("weapon_range")!="Melee":
				return {"ok":false,"error":"Not a melee weapon attack."}
			limits=weapon.get("range",{})
		"ranged":
			if weapon.get("weapon_range")!="Ranged" or "thrown" in props:
				return {"ok":false,"error":"Not an ordinary ranged weapon attack."}
			limits=weapon.get("range",{})
			allowed_ability=str(rules["ranged_ability"])
		"thrown":
			if not "thrown" in props:
				return {"ok":false,"error":"Weapon lacks thrown property."}
			limits=weapon.get("throw_range",{})
			if weapon.get("weapon_range")=="Ranged":
				allowed_ability=str(rules["ranged_ability"])
		_:
			return {"ok":false,"error":"Unknown attack mode."}
	if ability!=allowed_ability and not ("finesse" in props and ability in ["str","dex"]):
		return {"ok":false,"error":"Invalid attack ability."}
	if not DTO.whole(modifiers.get(ability),-5,10) or not DTO.whole(limits.get("normal"),1,100000):
		return {"ok":false,"error":"Invalid attack parameters."}
	var normal = int(limits["normal"])
	if mode=="melee" and "reach" in props:
		normal+=int(rules["reach_bonus_feet"])
	var maximum = int(limits.get("long",normal))
	var distance = int(facts["distance_feet"])
	if distance>maximum:
		return {"ok":false,"error":"Target outside weapon range."}
	var ammo = str(rules["ammunition_by_weapon"].get(weapon_id,""))
	if "ammunition" in props and ammo.is_empty():
		return {"ok":false,"error":"Ammunition identity unavailable."}
	return {"ok":true,"ability_modifier":int(modifiers[ability]),"advantage":not facts["attacker_visible"],"disadvantage":not facts["target_visible"] or (mode!="melee" and (distance>normal or facts["close_hostile"])),"cover_ac":int(rules["cover_ac"][cover]),"ammunition_id":ammo,"ammunition_quantity":1 if not ammo.is_empty() else 0,"loading":"loading" in props,"thrown":mode=="thrown"}
