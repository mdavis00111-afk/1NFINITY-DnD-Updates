extends RefCounted
## 2014 PHB chapter 9: attack rolls, critical hits and damage.
## Trusted resolved inputs only. No actor mutation or provider authority.
const RAW = preload("res://turns/raw_mechanics.gd")
const DTO = preload("res://world/world_dto.gd")

static func attack_outcome(values: Array, mode: String, modifier: int, ac: int) -> Dictionary:
	if not DTO.whole(modifier,-30,100) or not DTO.whole(ac,0,100):
		return RAW.fail("Invalid attack statistics.")
	var face = RAW.selected_die(values,mode)
	if face==null:
		return RAW.fail("Invalid attack dice.")
	var total = int(face)+modifier
	var critical = face==20
	var hit = critical or (face!=1 and total>=ac)
	return {"ok":true,"selected":face,"total":total,"hit":hit,"critical":critical}

# Caller resolves proficiency, finesse, range, cover, conditions, equipment
# and feature modifiers from authoritative state before calling this helper.
static func resolve(modifier: int, ac: int, advantage: bool, disadvantage: bool, count: int, sides: int, damage_modifier: int, damage_type: String) -> Dictionary:
	var valid_damage = (count==0 and sides==0) or (DTO.whole(count,1,100) and sides in [4,6,8,10,12,20])
	if not DTO.whole(modifier,-30,100) or not DTO.whole(ac,0,100) or not valid_damage or not DTO.whole(damage_modifier,-30,100) or not damage_type in ["acid","bludgeoning","cold","fire","force","lightning","necrotic","piercing","poison","psychic","radiant","slashing","thunder"]:
		return RAW.fail("Unsupported attack or damage specification.")
	var mode = "normal" if advantage==disadvantage else ("advantage" if advantage else "disadvantage")
	var attack = RAW.roll_receipt("attack",mode,modifier,ac)
	var outcome = attack_outcome(attack["values"],mode,modifier,ac)
	attack["result"]="critical" if outcome["critical"] else ("hit" if outcome["hit"] else "miss")
	var damage: Dictionary = {}
	if outcome["hit"]:
		var values: Array = []
		var total = damage_modifier
		for i in range(count*(2 if outcome["critical"] else 1)):
			var face = randi_range(1,sides)
			values.append(face)
			total+=face
		damage={"roll_id":Crypto.new().generate_random_bytes(16).hex_encode(),"kind":"damage","sides":sides,"values":values,"modifier":damage_modifier,"total":maxi(0,total),"damage_type":damage_type}
	return {"ok":true,"attack":attack,"damage":damage,"hit":outcome["hit"],"critical":outcome["critical"]}

# Apply resistance and vulnerability after other damage modifiers.
# Does not decide death, unconsciousness, concentration or massive damage.
static func damage_projection(amount: int, hp: int, hp_max: int, temporary_hp: int, resistant: bool, vulnerable: bool, immune: bool) -> Dictionary:
	if not DTO.whole(amount,0,100000) or not DTO.whole(hp_max,1) or not DTO.whole(hp,0,hp_max) or not DTO.whole(temporary_hp,0):
		return RAW.fail("Invalid damage or hit point state.")
	var adjusted = 0 if immune else amount
	if resistant:
		adjusted=floori(adjusted/2.0)
	if vulnerable:
		adjusted*=2
	var absorbed = mini(temporary_hp,adjusted)
	var remaining = adjusted-absorbed
	return {"ok":true,"damage":adjusted,"temporary_hp_after":temporary_hp-absorbed,"hp_before":hp,"hp_after":maxi(0,hp-remaining),"overflow":maxi(0,remaining-hp)}
