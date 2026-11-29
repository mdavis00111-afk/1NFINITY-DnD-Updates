extends RefCounted
## PHB 2014 pp. 197–198. Pure death-state transitions.
const DTO=preload("res://world/world_dto.gd")

static func at_zero(overflow: int,hp_max: int,ordinary_monster: bool,knockout: bool) -> Dictionary:
	if overflow<0 or hp_max<1:
		return {"ok":false}
	if knockout:
		return {"ok":true,"state":"stable","successes":0,"failures":0}
	return {"ok":true,"state":"dead" if overflow>=hp_max or ordinary_monster else "dying","successes":0,"failures":0}

static func valid(state: Dictionary) -> bool:
	return state.get("ok")==true and state.get("state") in ["dying","stable","dead","alive"] and DTO.whole(state.get("successes"),0,3) and DTO.whole(state.get("failures"),0,3)

# Called only at the start of a dying creature's turn. Face is a Godot roll.
static func death_save(state: Dictionary,face: int) -> Dictionary:
	if not valid(state) or state["state"]!="dying" or face<1 or face>20:
		return {"ok":false}
	var next=state.duplicate(true)
	next["hp_restored"]=0
	if face==20:
		next["state"]="alive"
		next["hp_restored"]=1
		next["successes"]=0
		next["failures"]=0
	elif face>=10:
		next["successes"]+=1
		if next["successes"]>=3:
			next["state"]="stable"
			next["successes"]=0
			next["failures"]=0
	else:
		next["failures"]=mini(3,int(next["failures"])+(2 if face==1 else 1))
		if next["failures"]>=3:
			next["state"]="dead"
	return next

# Damage remaining after temporary HP, at zero current HP.
static func damage_at_zero(state: Dictionary,amount: int,hp_max: int,critical: bool) -> Dictionary:
	if not valid(state) or not state["state"] in ["dying","stable"] or amount<0 or hp_max<1:
		return {"ok":false}
	var next=state.duplicate(true)
	if amount==0:
		return next
	next["state"]="dying"
	next["failures"]=mini(3,int(next["failures"])+(2 if critical else 1))
	if amount>=hp_max or next["failures"]>=3:
		next["state"]="dead"
	return next
