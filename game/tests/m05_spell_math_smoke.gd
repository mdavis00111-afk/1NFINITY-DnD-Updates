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
	check_save_cantrips(rules,save,cover,damage)
	check_conditions()
	check_save_condition_context()
	finish()

func check_save_cantrips(rules: Dictionary, saves: Dictionary, cover: Dictionary, damage: Dictionary) -> void:
	var sacred = PROFILE_CATALOGUE.lookup("spells","sacred-flame").get("profile",{})
	var poison = PROFILE_CATALOGUE.lookup("spells","poison-spray").get("profile",{})
	var context = {"target_id":"a".repeat(32),"target_kind":"creature","distance_feet":60,"visible":true,
		"clear_path":true,"cover":"three_quarters","cantrip_available":true,"verbal_available":true,
		"somatic_available":true,"action_available":true,"character_level":5,"casting_modifier":3,"proficiency":2}
	var cast = EXECUTOR.prepare_save_cantrip(sacred,rules,context)
	expect(cast.get("ok",false) and cast.get("action_cost")==1 and cast.get("slot_cost")==0,"M05-Sacred-Flame-cost")
	if not cast.get("ok",false):
		return
	var facts = {"values":[11],"mode":"normal","modifier":1,"automatic_failure":false}
	var target = {"hp":20,"hp_max":20,"temporary_hp":0,"resistant":false,"vulnerable":false,"immune":false}
	var result = EXECUTOR.resolve_save_cantrip(cast,saves,cover,damage,facts,target,func(_sides: int) -> int: return 4)
	expect(result.get("damage_roll",{}).get("damage_type")=="radiant" and result.get("target",{}).get("hp_after")==12,"M05-Sacred-Flame-failed-save-radiant-damage")
	facts["values"]=[12]
	result=EXECUTOR.resolve_save_cantrip(cast,saves,cover,damage,facts,target,func(_sides: int) -> int: return -1)
	expect(result.get("save",{}).get("success")==true and result.get("damage_roll",{}).is_empty() and result.get("target",{}).get("hp_after")==20,"M05-Sacred-Flame-success-no-damage-roll")
	context["clear_path"]=false
	expect(not EXECUTOR.prepare_save_cantrip(sacred,rules,context).get("ok",false),"M05-cast-rejects-blocked-path")
	context["clear_path"]=true
	context["somatic_available"]=false
	expect(not EXECUTOR.prepare_save_cantrip(sacred,rules,context).get("ok",false),"M05-cast-rejects-unavailable-component")
	context["somatic_available"]=true
	context["action_available"]=false
	expect(not EXECUTOR.prepare_save_cantrip(sacred,rules,context).get("ok",false),"M05-cast-rejects-spent-action")
	context["action_available"]=true
	expect(not EXECUTOR.prepare_save_cantrip(poison,rules,context).get("ok",false),"M05-Poison-Spray-range")
	context["distance_feet"]=10
	cast=EXECUTOR.prepare_save_cantrip(poison,rules,context)
	facts["values"]=[11]
	target["immune"]=true
	result=EXECUTOR.resolve_save_cantrip(cast,saves,cover,damage,facts,target,func(_sides: int) -> int: return 4)
	expect(result.get("damage_roll",{}).get("damage_type")=="poison" and result.get("target",{}).get("damage")==0 and result.get("save",{}).get("ability")=="con","M05-Poison-Spray-respects-immunity")

func check_conditions() -> void:
	var context = {"kind":"ability_check","ability":"wis","requires_sight":true,"requires_hearing":false,"distance_feet":null}
	var result = EXECUTOR.condition_projection(["blinded","poisoned"],context)
	expect(result.get("automatic_failure")==true and result.get("disadvantage")==true,"M05-condition-sight-and-poison")
	context["requires_sight"]=false
	context["requires_hearing"]=true
	result=EXECUTOR.condition_projection(["deafened"],context)
	expect(result.get("automatic_failure")==true,"M05-condition-hearing")
	context.merge({"kind":"saving_throw","ability":"dex","requires_hearing":false},true)
	result=EXECUTOR.condition_projection(["paralyzed","restrained"],context)
	expect(result.get("automatic_failure")==true and result.get("disadvantage")==true and result.get("flags",{}).get("incapacitated")==true,"M05-condition-stacks-save-and-restrictions")
	context["ability"]="wis"
	result=EXECUTOR.condition_projection(["stunned"],context)
	expect(result.get("automatic_failure")==false and result.get("flags",{}).get("speech_faltering")==true,"M05-stunned-does-not-auto-fail-wisdom")
	context["kind"]="defend"
	expect(not EXECUTOR.condition_projection(["prone"],context).get("ok",false),"M05-prone-needs-distance")
	context["distance_feet"]=5
	result=EXECUTOR.condition_projection(["prone","paralyzed"],context)
	expect(result.get("advantage")==true and result.get("critical_on_hit")==true,"M05-close-prone-and-paralyzed")
	context["distance_feet"]=10
	result=EXECUTOR.condition_projection(["prone","restrained"],context)
	expect(result.get("advantage")==true and result.get("disadvantage")==true and result.get("critical_on_hit")==false,"M05-condition-conflicting-attack-modes-projected")
	context["kind"]="attack"
	expect(not EXECUTOR.condition_projection(["frightened"],context).get("ok",false),"M05-fear-missing-source-facts-rejected")
	context["relations"]={"fear_visible":true}
	result=EXECUTOR.condition_projection(["frightened","invisible"],context)
	expect(result.get("advantage")==true and result.get("disadvantage")==true,"M05-fear-and-invisibility-attack-modes")
	context["relations"]={"charmer_counterparty":true}
	expect(EXECUTOR.condition_projection(["charmed"],context).get("blocked")==true,"M05-charm-blocks-attack-on-charmer")
	context["kind"]="social_defend"
	expect(EXECUTOR.condition_projection(["charmed"],context).get("advantage")==true,"M05-charmer-social-advantage")
	context["kind"]="movement"
	context["relations"]={"voluntary_approach":true}
	expect(EXECUTOR.condition_projection(["frightened"],context).get("blocked")==true,"M05-fear-blocks-approach")
	result=EXECUTOR.condition_projection(["grappled"],context)
	expect(result.get("blocked")==true and result.get("flags",{}).get("ends_outside_source_reach")==true,"M05-grapple-reach-cleanup-fact")
	context["kind"]="defend"
	context["distance_feet"]=4
	result=EXECUTOR.condition_projection(["unconscious","petrified"],context)
	expect(result.get("critical_on_hit")==true and result.get("flags",{}).get("drops_held_items_and_falls_prone")==true and result.get("flags",{}).get("all_damage_resistance")==true,"M05-source-relative-and-entry-condition-projection")
	var exhausted = EXECUTOR.exhaustion_projection(4)
	expect(exhausted.get("check_disadvantage")==true and exhausted.get("save_disadvantage")==true and exhausted.get("speed_halved")==true and exhausted.get("hp_max_halved")==true and exhausted.get("speed_zero")==false,"M05-exhaustion-2014-cumulative")
	expect(EXECUTOR.exhaustion_projection(6).get("dead")==true and not EXECUTOR.exhaustion_projection(7).get("ok",false),"M05-exhaustion-death-boundary")

func check_save_condition_context() -> void:
	var stats = {"ability_modifier":2,"proficiency_modifier":3,"effect_modifier":1,"advantage":true,"disadvantage":false}
	var context = EXECUTOR.spell_save_context("dex",["restrained"],0,stats)
	expect(context.get("mode")=="normal" and context.get("modifier")==6 and context.get("record_keys")==["conditions/restrained/1"],"M05-condition-save-cancels-advantage")
	context=EXECUTOR.spell_save_context("con",["poisoned"],3,stats)
	expect(context.get("mode")=="normal" and "conditions/exhaustion/1" in context.get("record_keys",[]),"M05-exhaustion-cancels-save-advantage")
	context=EXECUTOR.spell_save_context("str",["paralyzed"],0,stats)
	expect(context.get("automatic_failure")==true,"M05-shared-spell-save-auto-fails")
	expect(not EXECUTOR.spell_save_context("str",[],6,stats).get("ok",false),"M05-no-save-context-for-dead-target")
