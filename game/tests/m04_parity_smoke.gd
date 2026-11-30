extends "res://tests/noncombat_smoke.gd"

# Independent M04 arithmetic cases use the production catalogue and executor.
func run() -> void:
	var ability=PROFILE_CATALOGUE.lookup("rule-sections","ability-scores-and-modifiers").get("profile",{})
	expect(EXECUTOR.ability_modifier(ability,9)==-1,"M04-ability-odd-negative")
	expect(EXECUTOR.ability_modifier(ability,21)==5,"M04-ability-odd-positive")
	expect(EXECUTOR.ability_modifier(ability,31)==null,"M04-ability-score-out-of-range")
	var interaction=PROFILE_CATALOGUE.lookup("rule-sections","the-order-of-combat").get("profile",{})
	expect(EXECUTOR.equipment_interaction_cost(interaction,1,1,0).get("actions_spent")==0,"M04-equipment-first-interaction")
	var exchange=EXECUTOR.equipment_interaction_cost(interaction,2,1,1)
	expect(exchange.get("free_interactions_spent")==1 and exchange.get("actions_spent")==1,"M04-equipment-stow-and-draw")
	expect(not EXECUTOR.equipment_interaction_cost(interaction,1,0,0).get("ok",false),"M04-equipment-spent-budget")
	var timing=PROFILE_CATALOGUE.lookup("rule-sections","getting-into-and-out-of-armor").get("profile",{})
	expect(EXECUTOR.armor_change_cost(timing,"heavy",true,true).get("seconds")==600,"M04-heavy-don-duration")
	expect(EXECUTOR.armor_change_cost(timing,"heavy",false,true).get("seconds")==150,"M04-heavy-assisted-doffing")
	expect(EXECUTOR.armor_change_cost(timing,"shield",false,true).get("actions")==1,"M04-shield-doff-action")
	var attack_facts={"two_handed":true,"thrown":false,"distance_feet":81,"melee_reach_feet":5,"small":false,"mounted":false,"use_dexterity":false,"proficient":true,"hostile_within_five":false,"ammunition_count":1,"loading_shot_spent":false,"free_loading_hand":false,"attacks_already_made":0}
	var bow=PROFILE_CATALOGUE.lookup("equipment","shortbow").get("profile",{})
	var shot=EXECUTOR.weapon_attack_context(bow,attack_facts)
	expect(shot.get("ammunition_spent")==1 and shot.get("disadvantage")==true,"M04-shortbow-long-range-cost")
	attack_facts["distance_feet"]=321
	expect(not EXECUTOR.weapon_attack_context(bow,attack_facts).get("ok",false),"M04-shortbow-beyond-long-range")
	attack_facts["distance_feet"]=10
	var polearm=PROFILE_CATALOGUE.lookup("equipment","glaive").get("profile",{})
	expect(EXECUTOR.weapon_attack_context(polearm,attack_facts).get("ok",false),"M04-glaive-extended-reach")
	var carrying=PROFILE_CATALOGUE.lookup("rule-sections","using-each-ability").get("profile",{})
	expect(EXECUTOR.carrying_limits(carrying,9,"tiny").get("carry_lb")==67.5,"M04-carry-tiny-fraction")
	expect(EXECUTOR.carrying_limits(carrying,10,"huge").get("push_drag_lift_lb")==1200,"M04-carry-huge-lift")
	var net=PROFILE_CATALOGUE.lookup("equipment","net").get("profile",{})
	expect(EXECUTOR.net_hit_effect(net,"large",true).get("effect",{}).get("escape_dc")==10,"M04-net-escape-dc")
	expect(EXECUTOR.net_hit_effect(net,"huge",true).get("applies")==false,"M04-net-huge-ineligible")
	expect(EXECUTOR.net_hit_effect(net,"medium",false).get("applies")==false,"M04-net-formless-ineligible")
	for tier in ["greater","superior","supreme"]:
		var potion=PROFILE_CATALOGUE.lookup("magic-items","potion-of-healing-"+tier).get("profile",{})
		var result=EXECUTOR.owned_consumable(potion,5,10,1,func(count,sides,modifier): return {"total":count*sides+modifier})
		expect(result.get("hp_current")==10 and result.get("consumed")==1,"M04-healing-potion-"+tier)
	for name in ["ring-of-protection","cloak-of-protection"]:
		var item=PROFILE_CATALOGUE.lookup("magic-items",name).get("profile",{})
		expect(EXECUTOR.worn_protection(item,true,true).get("armor_class_bonus")==1,"M04-worn-attuned-"+name)
		expect(EXECUTOR.worn_protection(item,true,false).get("saving_throw_bonus")==0,"M04-unattuned-"+name)
		expect(EXECUTOR.worn_protection(item,false,true).get("armor_class_bonus")==0,"M04-unworn-"+name)
	var surge=PROFILE_CATALOGUE.lookup("features","action-surge-2-uses").get("profile",{})
	expect(EXECUTOR.additional_action(surge,17,true,1,0).get("actions_added")==1,"M04-action-surge-second-use")
	expect(not EXECUTOR.additional_action(surge,17,true,1,1).get("ok",false),"M04-action-surge-once-per-turn")
	expect(not EXECUTOR.additional_action(surge,16,true,0,0).get("ok",false),"M04-action-surge-level-gate")
	var attunement=PROFILE_CATALOGUE.lookup("rule-sections","attunement").get("profile",{})
	expect(EXECUTOR.start_attunement(attunement,2,false,true,true,false).get("ok",false),"M04-attunement-third-item")
	expect(not EXECUTOR.start_attunement(attunement,3,false,true,true,false).get("ok",false),"M04-attunement-fourth-item")
	expect(not EXECUTOR.start_attunement(attunement,1,false,true,true,true).get("ok",false),"M04-attunement-dedicated-rest")
	expect(EXECUTOR.end_attunement(attunement,"separation",86400,101.0).get("ends")==true,"M04-attunement-separated")
	expect(EXECUTOR.end_attunement(attunement,"separation",86400,100.0).get("ends")==false,"M04-attunement-distance-boundary")
	expect(EXECUTOR.end_attunement(attunement,"voluntary",0,0.0,true,true).get("ends")==false,"M04-attunement-curse")
	var armors = {
		"padded-armor":[9,15],"leather-armor":[9,15],"studded-leather-armor":[10,16],
		"hide-armor":[10,14],"chain-shirt":[11,15],"scale-mail":[12,16],
		"breastplate":[12,16],"half-plate-armor":[13,17],"ring-mail":[14,14],
		"chain-mail":[16,16],"splint-armor":[17,17],"plate-armor":[18,18],"shield":[2,2],
	}
	for canonical_id in armors:
		var record=PROFILE_CATALOGUE.lookup("equipment",canonical_id).get("profile",{})
		var low=EXECUTOR.armor_class(record,-2)
		var high=EXECUTOR.armor_class(record,4)
		expect(low.get("armor_class")==armors[canonical_id][0] and high.get("armor_class")==armors[canonical_id][1],"M04-AC-"+canonical_id)
	var attack=PROFILE_CATALOGUE.lookup("rule-sections","making-an-attack").get("profile",{})
	expect(EXECUTOR.attack_modifier(attack,-2,3).get("modifier")==1,"M04-attack-modifier")
	expect(not EXECUTOR.attack_modifier(attack,-2,10).get("ok",false),"M04-attack-unbounded-proficiency")
	var check=PROFILE_CATALOGUE.lookup("rule-sections","ability-checks").get("profile",{})
	expect(EXECUTOR.check_outcome(check,15,15).get("success")==true,"M04-check-equal-DC")
	expect(EXECUTOR.check_outcome(check,14,15).get("success")==false,"M04-check-below-DC")
	var proficiency=PROFILE_CATALOGUE.lookup("rule-sections","proficiency-bonus").get("profile",{})
	expect(EXECUTOR.proficiency_modifier(proficiency,3,2)==6,"M04-skill-expertise")
	expect(EXECUTOR.proficiency_modifier(proficiency,3,3)==null,"M04-skill-unbounded-multiplier")
	var monk=PROFILE_CATALOGUE.lookup("features","monk-unarmored-defense").get("profile",{})
	var mods={"dex":3,"con":2,"wis":4}
	expect(EXECUTOR.feature_ac(monk,mods,false,false).get("armor_class")==17,"M04-monk-unarmored-AC")
	expect(EXECUTOR.feature_ac(monk,mods,false,true).get("applies")==false,"M04-monk-shield-exclusion")
	var barbarian=PROFILE_CATALOGUE.lookup("features","barbarian-unarmored-defense").get("profile",{})
	expect(EXECUTOR.feature_ac(barbarian,mods,false,true).get("armor_class")==15,"M04-barbarian-allows-shield")
	var defense=PROFILE_CATALOGUE.lookup("features","fighter-fighting-style-defense").get("profile",{})
	expect(EXECUTOR.feature_ac(defense,mods,true,true).get("armor_class")==1,"M04-defense-armored-bonus")
	expect(EXECUTOR.feature_ac(defense,mods,false,true).get("applies")==false,"M04-defense-requires-armor")
	weapon_projection_fixture()
	var art = preload("res://gameplay/item_art.gd")
	var loaded=PROFILE_CATALOGUE.load_bundle()
	expect(loaded.get("ok",false),"M04-art-catalogue-loaded")
	for identity in PROFILE_CATALOGUE.bundle.get("icons",{}):
		var ref = art.reference_for({"origin":"official","catalog_revision":CAT.REVISION,"catalog_category":identity[0],"catalog_id":identity[1]})
		expect(art.texture(ref)!=null,"M04-art-"+str(identity))
	finish()
