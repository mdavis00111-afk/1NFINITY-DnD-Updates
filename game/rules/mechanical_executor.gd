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
