extends "res://tests/noncombat_smoke.gd"

func run() -> void:
	var rules = PROFILE_CATALOGUE.lookup("rule-sections","casting-a-spell").get("profile",{})
	var save = PROFILE_CATALOGUE.lookup("rule-sections","saving-throws").get("profile",{})
	var cover = PROFILE_CATALOGUE.lookup("rule-sections","cover").get("profile",{})
	var damage = PROFILE_CATALOGUE.lookup("rule-sections","damage-and-healing").get("profile",{})
	var stats = EXECUTOR.spell_numbers(rules,3,2)
	expect(stats.get("attack_modifier")==5 and stats.get("save_dc")==13,"M05-verified-caster-statistics")
	for level in [1,4,5,10,11,16,17,20]:
		var expected = 1+int(level>=5)+int(level>=11)+int(level>=17)
		var scaled = EXECUTOR.spell_damage_dice(rules,"fire-bolt",level,0)
		expect(scaled=={"ok":true,"count":expected,"sides":10,"damage_type":"fire"},"M05-cantrip-character-tier-%d" % level)
	var upcast = EXECUTOR.spell_damage_dice(rules,"burning-hands",17,3)
	expect(upcast=={"ok":true,"count":5,"sides":6,"damage_type":"fire"},"M05-upcast-uses-slot-tier")
	var crit = EXECUTOR.roll_spell_damage(upcast,true,func(sides: int) -> int: return sides)
	expect(crit.get("values",[]).size()==10 and crit.get("total")==60,"M05-critical-doubles-damage-dice")
	expect(not EXECUTOR.roll_spell_damage(upcast,false,func(sides: int) -> int: return sides+1).get("ok",false),"M05-reject-invalid-damage-die")
	expect(not EXECUTOR.spell_damage_dice(rules,"burning-hands",17,0).get("ok",false),"M05-reject-unavailable-level")
	expect(not EXECUTOR.spell_damage_dice(rules,"fire-bolt",5,1).get("ok",false),"M05-reject-slot-for-cantrip")
	var near = EXECUTOR.spell_attack_outcome(cover,[12,5],"advantage",5,16,"half")
	expect(near.get("hit")==false and near.get("total")==17,"M05-attack-half-cover")
	expect(EXECUTOR.spell_attack_outcome(cover,[20],"normal",0,25,"none").get("critical")==true,"M05-natural-20-spell-attack")
	expect(EXECUTOR.spell_attack_outcome(cover,[1],"normal",10,1,"none").get("hit")==false,"M05-natural-one-spell-attack")
	expect(not EXECUTOR.spell_attack_outcome(cover,[20],"normal",10,1,"total").get("ok",false),"M05-total-cover-blocks-spell-attack")
	expect(EXECUTOR.spell_save_outcome(save,cover,[1],"normal",1,4,"dex","half",false,false).get("success")==true,"M05-saving-throw-no-natural-one-failure")
	expect(EXECUTOR.spell_save_outcome(save,cover,[20],"normal",0,21,"wis","half",false,false).get("success")==false,"M05-saving-throw-no-natural-20-success")
	expect(EXECUTOR.spell_save_outcome(save,cover,[11],"normal",1,13,"dex","three_quarters",true,false).get("success")==false,"M05-sacred-flame-ignores-cover-bonus")
	expect(EXECUTOR.spell_save_outcome(save,cover,[],"normal",6,1,"dex","none",false,true).get("automatic_failure")==true,"M05-saving-throw-automatic-failure")
	var first = "1".repeat(32)
	var second = "2".repeat(32)
	var third = "3".repeat(32)
	expect(not EXECUTOR.spell_target_selection([first,first],{first:true},1,3).get("ok",false),"M05-reject-repeated-target")
	expect(not EXECUTOR.spell_target_selection([second],{first:true},1,3).get("ok",false),"M05-reject-unverified-target")
	var snapshots = {
		first: {"hp":10,"hp_max":10,"temporary_hp":2,"resistant":true,"vulnerable":true,"immune":false},
		second: {"hp":10,"hp_max":10,"temporary_hp":0,"resistant":false,"vulnerable":false,"immune":false},
		third: {"hp":10,"hp_max":10,"temporary_hp":0,"resistant":false,"vulnerable":true,"immune":true},
	}
	var outcomes = {first:true,second:false,third:false}
	var projected = EXECUTOR.spell_damage_by_target(damage,11,outcomes,snapshots,"half").get("targets",{})
	expect(projected.get(first,{}).get("damage")==4 and projected.get(first,{}).get("hp_after")==8,"M05-half-then-resist-vulnerability-temp-hp")
	expect(projected.get(second,{}).get("damage")==11 and projected.get(second,{}).get("overflow")==1,"M05-failed-save-full-damage")
	expect(projected.get(third,{}).get("damage")==0,"M05-immunity-before-vulnerability")
	var negated = EXECUTOR.spell_damage_by_target(damage,11,outcomes,snapshots,"none").get("targets",{})
	expect(negated.get(first,{}).get("temporary_hp_after")==2,"M05-successful-save-negates")
	finish()
