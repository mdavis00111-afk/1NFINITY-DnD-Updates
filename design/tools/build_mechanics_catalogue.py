"""Compile the reviewed M02 subset. Development tool only."""
import argparse
from contextlib import closing
import gzip
import hashlib
import json
import re
import sqlite3
from pathlib import Path
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[2]
DESIGN = ROOT / "design/mechanics"
BUNDLE = ROOT / "game/data/mechanics_catalogue.db"
HASH_PATH = BUNDLE.with_suffix(".sha256")
RULES = ROOT / "game/data/rules.db.gz"
RULESET = "5e-2014-2018"
RAW_REVISION = "srd51-2018-r2"
ASSIGNMENT_INPUTS = {"instance_id": "instance-id", "slot": "equipment-slot",
                     "grip": "equipment-grip", "displaced": "instance-id-list", "remove": "boolean"}
CLASS_HEALING = {
    "second-wind": {"sides": 10, "add_level": True, "max_per_level": 0, "healing_per_point": 0,
                    "bonus_action": True, "seconds": 6},
    "lay-on-hands": {"sides": 0, "add_level": False, "max_per_level": 5, "healing_per_point": 1,
                     "bonus_action": False, "seconds": 6},
}
REST_CLOCK = {"short_seconds": 3600, "long_seconds": 28800, "long_interval": 86400}
REST_RECOVERY = {**REST_CLOCK, "starting_hp_minimum": 1, "maximum_light_seconds": 7200,
                 "strenuous_restart_seconds": 3600, "hit_dice_divisor": 2, "minimum_hit_dice_recovery": 1}
EXCHANGE_RATES = {"cp": 1, "sp": 10, "ep": 50, "gp": 100, "pp": 1000}
TRAVEL_PACE = {"slow_mph": 2, "normal_mph": 3, "fast_mph": 4, "slow_daily": 18, "normal_daily": 24, "fast_daily": 30}
FEATURE_AC = {
    "barbarian-unarmored-defense": (10, True, False, False, True),
    "monk-unarmored-defense": (10, False, True, False, False),
    "draconic-resilience": (13, False, False, False, True),
    "fighting-style-defense": (1, False, False, True, True),
    "ranger-fighting-style-defense": (1, False, False, True, True),
    "fighter-fighting-style-defense": (1, False, False, True, True),
}
FEATURE_AC_PARAMS = {"base": "integer", "con": "boolean", "wis": "boolean",
                     "requires_armor": "boolean", "allows_shield": "boolean"}
EQUIPMENT_INTERACTION = {"free_interactions": 1, "interactions_per_action": 1}
ARMOR_CHANGE = {"light_don": 60, "light_doff": 60, "medium_don": 300, "medium_doff": 60,
                "heavy_don": 600, "heavy_doff": 300, "shield_actions": 1, "assisted_doff_divisor": 2}
SUPPLEMENTAL_RAW = {
    ("rule-sections", "getting-into-and-out-of-armor"): (
        "basic-rules-2014", "https://www.dndbeyond.com/sources/dnd/basic-rules-2014/equipment#GettingIntoandOutofArmor")
}
CARRYING_LIMITS = {"pounds_per_strength": 15, "push_drag_lift_multiplier": 2,
                   "larger_step_multiplier": 2, "tiny_divisor": 2, "heavy_push_drag_speed": 5}
WORN_PROTECTION = {"requires_attunement": True, "requires_worn": True,
                   "armor_class_bonus": 1, "saving_throw_bonus": 1}
ACTION_SURGE_LIMITS = {"action-surge-1-use": (2, 1), "action-surge-2-uses": (17, 2)}
ACTION_SURGE_PARAMS = {"minimum_level": "integer", "uses": "integer", "actions": "integer",
                       "uses_per_turn": "integer", "reset_on_short_rest": "boolean", "reset_on_long_rest": "boolean"}
ATTUNEMENT_LIMITS = {"max_items": 3, "separation_feet": 100, "separation_seconds": 86400}
WAND_CHARGE_PARAMS = {"capacity": "integer", "max_spend": "integer", "dawn_die_sides": "integer",
                      "dawn_bonus": "integer", "last_charge_check": "boolean"}
WAND_CHARGE_RULES = {
    "wand-of-magic-detection": (3, 1, 3, 0, False),
    "wand-of-secrets": (3, 1, 3, 0, False),
    "wand-of-magic-missiles": (7, 7, 6, 1, True),
}
COMBAT_MOVEMENT = {"crawl_extra": 1, "difficult_extra": 1, "stand_speed_divisor": 2,
                   "dash_speed_multiplier": 1, "action_cost": 1}
CONSUMABLE_EFFECT_PARAMS = {"uses": "integer", "duration_seconds": "integer", "effect_kind": "integer"}
CONSUMABLE_EFFECTS = {"healers-kit": (10, 0, 1), "antitoxin-vial": (1, 3600, 2)}
DAILY_SUPPLIES = {"food_lb": 1, "food_days_base": 3, "food_days_minimum": 1, "water_gal": 1, "hot_water_multiplier": 2, "half_divisor": 2, "water_save_dc": 15, "water_exhaustion": 1, "water_exhaustion_if_exhausted": 2}
LAY_ON_HANDS_V2 = {**CLASS_HEALING["lay-on-hands"], "cure_cost": 5, "replenish_on_long_rest": True}
TRAVEL_PACE_V2 = {**TRAVEL_PACE, "normal_hours": 8, "forced_march_base_dc": 10,
                  "forced_march_exhaustion": 1, "fast_passive_perception_penalty": 5}
OBJECT_USE_COST = {"free_per_turn": 1, "action_cost": 1}
FEATURE_RULES = {'dwarven-armor-training': {'grants': ['light-armor', 'medium-armor']},
 'dwarven-combat-training': {'grants': ['battleaxes', 'handaxes', 'light-hammers', 'warhammers']},
 'elf-weapon-training': {'grants': ['longswords', 'shortswords', 'shortbows', 'longbows']},
 'fast-movement': {'armor_rule': 1,
                   'base': 0,
                   'bonus': 10,
                   'minimum_level': 5,
                   'monk_tiers': False},
 'fleet-of-foot': {'armor_rule': 0,
                   'base': 35,
                   'bonus': 0,
                   'minimum_level': 0,
                   'monk_tiers': False},
 'grappler': {'action_cost': 1, 'minimum_strength': 13},
 'jack-of-all-trades': {'jump_bonus': False,
                        'minimum_level': 2,
                        'physical_only': False,
                        'round_up': False},
 'keen-senses': {'grants': ['skill-perception']},
 'menacing': {'grants': ['skill-intimidation']},
 'remarkable-athlete': {'jump_bonus': True,
                        'minimum_level': 7,
                        'physical_only': True,
                        'round_up': True},
 'unarmored-movement-1': {'armor_rule': 2,
                          'base': 0,
                          'bonus': 10,
                          'minimum_level': 2,
                          'monk_tiers': True}}
FEATURE_CAPABILITIES = {
    "feature-check": ("feature_check", {"jack-of-all-trades", "remarkable-athlete"}),
    "feature-speed": ("feature_speed", {"fleet-of-foot", "fast-movement", "unarmored-movement-1"}),
    "feature-proficiency": ("feature_proficiency", {"keen-senses", "menacing", "dwarven-combat-training",
                                                     "elf-weapon-training", "dwarven-armor-training"}),
    "grappler": ("grappler", {"grappler"}),
}
WEAPON_STYLES = {'fighter-fighting-style-archery': {'attack_bonus': 2, 'damage_bonus': 0},
 'fighter-fighting-style-dueling': {'attack_bonus': 0, 'damage_bonus': 2},
 'fighting-style-dueling': {'attack_bonus': 0, 'damage_bonus': 2},
 'ranger-fighting-style-archery': {'attack_bonus': 2, 'damage_bonus': 0},
 'ranger-fighting-style-dueling': {'attack_bonus': 0, 'damage_bonus': 2}}
TRAIT_DEFENSES = {'brave': {'fear_save_advantage': True,
           'fire_resistance': False,
           'poison_resistance': False,
           'poison_save_advantage': False},
 'dwarven-resilience': {'fear_save_advantage': False,
                        'fire_resistance': False,
                        'poison_resistance': True,
                        'poison_save_advantage': True},
 'hellish-resistance': {'fear_save_advantage': False,
                        'fire_resistance': True,
                        'poison_resistance': False,
                        'poison_save_advantage': False}}
HEALING_SPELLS = {"cure-wounds": (8, False, True), "healing-word": (4, True, False)}
SPELL_DAMAGE_SOURCES = ("fire-bolt", "burning-hands", "sacred-flame")
SAVE_CANTRIPS = {"sacred-flame": (60, "dex", True), "poison-spray": (10, "con", False)}
SPELL_RULE_PLANS = {
    "spell-numbers": ("casting-a-spell", "spell_numbers", {"casting_modifier": "integer", "proficiency": "integer"}),
    "spell-cover": ("cover", "spell_cover", {}),
    "saving-throw-outcome": ("saving-throws", "at_least", {"total": "integer", "dc": "integer"}),
    "spell-damage": ("damage-and-healing", "spell_damage", {}),
}
CONDITION_FLAGS = {
    "blinded": ["cannot_see", "outgoing_attack_disadvantage", "incoming_attack_advantage"],
    "deafened": ["cannot_hear"],
    "incapacitated": ["incapacitated"],
    "paralyzed": ["incapacitated", "cannot_move", "cannot_speak", "fail_strength_dexterity_saves",
                  "incoming_attack_advantage", "critical_hit_within_five_feet"],
    "poisoned": ["outgoing_attack_disadvantage", "ability_check_disadvantage"],
    "prone": ["crawl_only", "outgoing_attack_disadvantage", "incoming_attack_depends_on_distance"],
    "restrained": ["speed_zero", "outgoing_attack_disadvantage", "incoming_attack_advantage",
                   "dexterity_save_disadvantage"],
    "stunned": ["incapacitated", "cannot_move", "speech_faltering", "fail_strength_dexterity_saves",
                "incoming_attack_advantage"],
    "charmed": ["cannot_harm_charmer", "charmer_social_advantage"],
    "frightened": ["fear_source_roll_disadvantage", "cannot_approach_fear_source"],
    "grappled": ["speed_zero", "ends_outside_source_reach", "ends_when_grappler_incapacitated"],
    "invisible": ["needs_special_sense_for_sight", "heavily_obscured_for_hiding",
                  "outgoing_attack_advantage", "incoming_attack_disadvantage"],
    "petrified": ["incapacitated", "cannot_move", "cannot_speak", "unaware",
                  "fail_strength_dexterity_saves", "incoming_attack_advantage", "all_damage_resistance",
                  "poison_disease_immune_and_suspended", "petrified_transformation"],
    "unconscious": ["incapacitated", "cannot_move", "cannot_speak", "unaware",
                    "fail_strength_dexterity_saves", "incoming_attack_advantage",
                    "critical_hit_within_five_feet", "drops_held_items_and_falls_prone"],
}
CONDITION_FLAG_NAMES = frozenset(flag for flags in CONDITION_FLAGS.values() for flag in flags)
EXHAUSTION_THRESHOLDS = {
    "check_disadvantage_at": 1, "speed_halved_at": 2, "attack_and_save_disadvantage_at": 3,
    "hp_max_halved_at": 4, "speed_zero_at": 5, "death_at": 6,
}
OPCODES = {
    "exhaustion_thresholds": (dict.fromkeys(EXHAUSTION_THRESHOLDS, "integer"), "condition-projection"),
    "condition_flags": ({"flags": "condition-flags"}, "condition-projection"),
    "reserve_cantrip": (dict.fromkeys(("range_feet", "seconds", "action_cost", "slot_cost"), "integer"), "cast-cost"),
    "force_spell_save": ({"ability": "save-ability", "ignores_cover": "boolean"}, "save"),
    "roll_cantrip_damage": ({"damage": "spell-damage-scales"}, "damage"),
    "spell_numbers": ({"base_dc": "integer", "casting_modifier": "integer", "proficiency": "integer",
                       "damage_dice": "spell-damage-table"}, "spell-stats"),
    "spell_cover": ({"half": "integer", "three_quarters": "integer"}, "integer"),
    "spell_damage": ({"half_divisor": "integer"}, "damage"),
    "reserve_spell_cast": ({"slot_level": "integer", "seconds": "seconds", "bonus_action": "boolean",
                            "life_always_prepared": "boolean"}, "integer"),
    "roll_spell_healing": ({"sides": "sides", "modifier": "integer", "life_bonus": "integer"}, "integer"),
    "weapon_style": ({"attack_bonus": "integer", "damage_bonus": "integer"}, "modifier"),
    "trait_defense": (dict.fromkeys(next(iter(TRAIT_DEFENSES.values())), "boolean"), "modifier"),
    "feature_check": ({"minimum_level": "integer", "round_up": "boolean", "physical_only": "boolean",
                       "jump_bonus": "boolean"}, "modifier"),
    "feature_speed": ({"base": "integer", "minimum_level": "integer", "bonus": "integer",
                       "armor_rule": "integer", "monk_tiers": "boolean"}, "movement"),
    "feature_proficiency": ({"grants": "proficiency-ids"}, "proficiency"),
    "grappler": ({"minimum_strength": "integer", "action_cost": "integer"}, "outcome"),
    "object_use_cost": (dict.fromkeys(OBJECT_USE_COST, "integer"), "object-budget"),
    "daily_supplies": (dict.fromkeys(DAILY_SUPPLIES, "integer"), "supply-outcomes"),
    "consumable_effect": (CONSUMABLE_EFFECT_PARAMS, "effect"),
    "combat_movement": (dict.fromkeys(COMBAT_MOVEMENT, "integer"), "movement"),
    "wand_charges": (WAND_CHARGE_PARAMS, "resources"),
    "attunement_transition": (dict.fromkeys(ATTUNEMENT_LIMITS, "integer"), "attunement-transition"),
    "additional_action": (ACTION_SURGE_PARAMS, "resources"),
    "worn_protection": ({"requires_attunement": "boolean", "requires_worn": "boolean",
                         "armor_class_bonus": "integer", "saving_throw_bonus": "integer"}, "item-modifiers"),
    "carrying_limits": (dict.fromkeys(CARRYING_LIMITS, "integer"), "carrying-limits"),
    "armor_change_cost": (dict.fromkeys(ARMOR_CHANGE, "integer"), "equipment-budget"),
    "equipment_interaction_cost": (dict.fromkeys(EQUIPMENT_INTERACTION, "integer"), "equipment-budget"),
    "ability_modifier": ({"score": "integer", "baseline": "integer", "divisor": "integer"}, "integer"),
    "feature_ac": (FEATURE_AC_PARAMS, "integer"),
    "scale_proficiency": ({"bonus": "integer", "multiplier": "integer"}, "integer"),
    "exchange_rates": (dict.fromkeys(EXCHANGE_RATES, "integer"), "coin-rates"),
    "travel_pace": (dict.fromkeys(TRAVEL_PACE, "integer"), "travel-rate"),
    "class_healing": ({"sides": "integer", "add_level": "boolean", "max_per_level": "integer",
                       "healing_per_point": "integer", "bonus_action": "boolean", "seconds": "seconds"}, "integer"),
    "rest_clock": (dict.fromkeys(REST_CLOCK, "integer"), "integer"),
    "resolve_weapon": ({"rules": "weapon-rules", "two_handed": "boolean"}, "weapon-profile"),
    "assign_equipment": (ASSIGNMENT_INPUTS, "equipment-assignments"),
    "armor_class": ({"base": "integer", "dex_bonus": "boolean", "max_bonus": "integer", "dexterity": "integer"}, "integer"),
    "add_integer": ({"left": "integer", "right": "integer"}, "integer"),
    "roll_dice": ({"count": "count", "sides": "sides", "modifier": "modifier"}, "integer"),
    "consume_item": ({"quantity": "quantity", "seconds": "seconds"}, "integer"),
    "heal_hp": ({"amount": "integer"}, "integer"),
    "at_least": ({"value": "integer", "threshold": "integer"}, "boolean"),
}
RECEIPT_FIELDS = {"rolls", "outcomes", "changes", "resources", "rule_refs"}
REFERENCE = re.compile(r"[a-z0-9][a-z0-9_-]{0,95}\Z")


def require(condition, message):
    if not condition:
        raise ValueError(message)


def fields(obj, names):
    require(type(obj) is dict and set(obj) == set(names.split()), f"Expected fields: {names}")


def identifier(value):
    require(type(value) is str and REFERENCE.fullmatch(value), f"Invalid ID: {value!r}")
    return value


def encoded(value):
    return json.dumps(value, ensure_ascii=False, sort_keys=True, separators=(",", ":"), allow_nan=False)


def unique_object(pairs):
    result = {}
    for key, value in pairs:
        require(key not in result, f"Duplicate JSON key: {key}")
        result[key] = value
    return result


def digest(data):
    return hashlib.sha256(data).hexdigest()


NET_RULES = {"attacks_per_budget": 1, "maximum_target_size": "large", "condition": "restrained",
             "escape_ability": "str", "escape_dc": 10, "net_ac": 10, "destroy_damage": 5,
             "destroy_damage_type": "slashing"}


def weapon_rules(pinned):
    rules = {
        "category": pinned["weapon_category"],
        "attack_kind": pinned["weapon_range"],
        "range": pinned["range"],
        "throw_range": pinned.get("throw_range"),
        "properties": [row["index"] for row in pinned["properties"]],
        "damage": weapon_damage(pinned.get("damage")),
        "two_handed_damage": weapon_damage(pinned.get("two_handed_damage")),
    }
    if pinned["index"] == "net":
        require(bool(pinned.get("special")), "Missing pinned net special rule")
        rules["net"] = NET_RULES
    return rules


def weapon_damage(source):
    if source is None:
        return None
    dice = source["damage_dice"]
    if dice == "1":
        count, sides, fixed = 0, 0, 1
    else:
        count, sides = map(int, dice.split("d"))
        require(1 <= count <= 10 and sides in {4, 6, 8, 10, 12}, "Invalid weapon damage dice")
        fixed = 0
    return {"count": count, "sides": sides, "fixed": fixed, "type": source["damage_type"]["index"]}


def operand(value, expected, inputs, outputs):
    if expected == "proficiency-ids":
        require(type(value) is list and 1 <= len(value) <= 8, "Invalid proficiency grant list")
        require(len({identifier(item) for item in value}) == len(value), "Duplicate proficiency grant")
        return
    if expected == "condition-flags":
        require(type(value) is list and all(type(item) is str and item in CONDITION_FLAG_NAMES for item in value),
                "Unknown condition flag")
        require(len(value) == len(set(value)), "Duplicate condition flag")
        return
    if expected == "save-ability":
        require(value in ("str", "dex", "con", "int", "wis", "cha"), "Invalid saving throw ability")
        return
    if expected == "spell-damage-table":
        fields(value, " ".join(SPELL_DAMAGE_SOURCES))
        for entry in value.values():
            operand(entry, "spell-damage-scales", inputs, outputs)
        return
    if expected == "spell-damage-scales":
        fields(value, "level type dice")
        require(type(value["level"]) is int and 0 <= value["level"] <= 9, "Invalid spell level")
        identifier(value["type"])
        require(type(value["dice"]) is dict and len(value["dice"]) <= 9, "Invalid spell damage tiers")
        for tier, dice in value["dice"].items():
            require(re.fullmatch(r"(?:[1-9]|1[0-9]|20)", tier), "Invalid spell damage tier")
            require(type(dice) is str and re.fullmatch(r"(?:[1-9]|[1-9][0-9]|100)d(?:4|6|8|10|12|20)", dice),
                    "Invalid spell damage dice")
        return
    if expected == "weapon-rules":
        keys = "category attack_kind range throw_range properties damage two_handed_damage"
        fields(value, keys + " net" if type(value) is dict and "net" in value else keys)
        return
    if type(value) is dict:
        require(len(value) == 1, "Selector needs one binding")
        name, key = next(iter(value.items()))
        allowed = {"input": inputs, "output": outputs}
        require(name in allowed
                and allowed[name].get(identifier(key)) == expected,
                f"Unknown, conditional, forward or wrong-type binding: {value}")
        return
    require(expected in {"boolean", "integer", "count", "modifier", "sides", "quantity", "seconds"},
            f"Expected bound {expected}")
    if expected == "boolean":
        require(type(value) is bool, "Expected boolean predicate")
        return
    bounds = {"integer": (-1000000, 1000000), "count": (1, 100), "modifier": (-1000, 1000), "sides": (4, 100), "quantity": (1, 1), "seconds": (0, 600)}
    lo, hi = bounds[expected]
    require(type(value) is int and lo <= value <= hi, f"Expected bounded {expected}")
    require(expected != "sides" or value in {4, 6, 8, 10, 12, 20, 100}, "Unsupported dice sides")


def add_record(db, row, sources):
    fields(row, "category id revision name kind coverage raw rules inputs requires capabilities active operations receipt")
    category, identifier_value = identifier(row["category"]), identifier(row["id"])
    revision = row["revision"]
    require(type(revision) is int and 1 <= revision <= 1000000, "Invalid revision")
    key = f"{category}/{identifier_value}/{revision}"
    require(type(row["name"]) is str and 0 < len(row["name"].strip()) <= 120, "Invalid name")
    require(type(row["active"]) is bool and row["raw"] in sources, "Unbound RAW source or active flag")
    require(sources[row["raw"]] == (category, identifier_value), "Primary RAW does not match record")
    require(type(row["rules"]) is list and len(row["rules"]) <= 16
            and all(ref in sources and ref != row["raw"] for ref in row["rules"]), "Invalid supporting rules")
    inputs, operations, receipt = row["inputs"], row["operations"], row["receipt"]
    require(type(inputs) is dict and len(inputs) <= 16, "Invalid inputs")
    for name, kind in inputs.items():
        identifier(name)
        require(kind in {"integer", "boolean", *ASSIGNMENT_INPUTS.values()}, "Unsupported M02 input type")
    require(type(row["requires"]) is list and len(row["requires"]) <= 16, "Invalid prerequisites")
    for prerequisite in row["requires"]:
        identifier(prerequisite)
    require(row["capabilities"] in ([], ["owned-consumable"], ["attack-modifier"], ["armor-class"], ["check-outcome"], ["equipment-assignment"], ["weapon-profile"], ["owned-ration"], ["class-healing"], ["rest-clock"], ["coin-exchange"], ["travel-pace"], ["feature-ac"], ["scaled-proficiency"], ["ability-modifier"], ["equipment-interaction-cost"], ["armor-change-cost"], ["carrying-limits"], ["worn-protection"], ["additional-action"], ["attunement-transition"], ["wand-charges"], ["combat-movement"], ["consumable-effect"], ["daily-supplies"], ["object-use-cost"], ["weapon-style"], ["trait-defense"], ["first-level-healing-spell"], ["visible-creature-save-cantrip"], ["condition-flags"], ["exhaustion-thresholds"], *([key] for key in (*FEATURE_CAPABILITIES, *SPELL_RULE_PLANS))), "Unknown capability")
    require(row["coverage"] == "blocked" or not row["requires"], "Runnable records need implemented prerequisites")
    require(type(operations) is list and len(operations) <= 32, "Invalid operation count")
    require(type(receipt) is dict and set(receipt) <= RECEIPT_FIELDS, "Unapproved receipt field")
    executable = row["coverage"] == "executable"
    require((executable and row["kind"] == "action" and bool(operations)) or
            (not executable and not operations and not receipt), "Invalid coverage or operation list")
    db.execute("INSERT INTO record VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?)",
               (key, RULESET, category, identifier_value, revision, row["name"], row["kind"],
                row["coverage"], row["raw"], encoded(inputs), encoded(row["requires"]),
                encoded(row["capabilities"]), int(row["active"])))
    db.executemany("INSERT INTO record_rule VALUES (?,?)", [(key, ref) for ref in sorted(row["rules"])])
    unconditional = {}
    last = 0
    for operation in operations:
        fields(operation, "ordinal opcode version params when output")
        opcode, version, ordinal = operation["opcode"], operation["version"], operation["ordinal"]
        require(opcode in OPCODES and type(version) is int and version == 1, f"Unsupported opcode: {opcode}")
        require(type(ordinal) is int and last < ordinal <= 10000, "Operations must be in increasing order")
        last = ordinal
        schema, result = OPCODES[opcode]
        if opcode == "spell_numbers" and revision == 2:
            schema = {**schema, "concentration_dc_floor": "integer", "concentration_dc_divisor": "integer"}
        if opcode == "rest_clock" and row["capabilities"] == ["rest-clock"] and revision == 2:
            schema = dict.fromkeys(REST_RECOVERY, "integer")
        if opcode == "class_healing" and identifier_value == "lay-on-hands" and revision == 2:
            schema = {**schema, "cure_cost": "integer", "replenish_on_long_rest": "boolean"}
        if opcode == "travel_pace" and identifier_value == "movement" and revision == 2:
            schema = dict.fromkeys(TRAVEL_PACE_V2, "integer")
        params, condition = operation["params"], operation["when"]
        fields(params, " ".join(schema))
        operand(condition, "boolean", inputs, unconditional)
        for name, kind in schema.items():
            operand(params[name], kind, inputs, unconditional)
        output = identifier(operation["output"])
        db.execute("INSERT INTO operation VALUES (?,?,?,?,?,?,?)",
                   (key, ordinal, opcode, version, encoded(params), encoded(condition), output))
        if condition is True:
            unconditional[output] = result
    opcodes = [operation["opcode"] for operation in operations]
    if len(row["capabilities"]) == 1 and row["capabilities"][0] in SPELL_RULE_PLANS:
        capability = row["capabilities"][0]
        rule, opcode, bindings = SPELL_RULE_PLANS[capability]
        require(category == "rule-sections" and identifier_value == rule and inputs == bindings
                and opcodes == [opcode] and operations[0]["when"] is True, "Invalid spell rule plan")
        params = operations[0]["params"]
        expected = {
            "spell-numbers": {"base_dc": 8, "casting_modifier": {"input": "casting_modifier"},
                              "proficiency": {"input": "proficiency"}, "damage_dice": params.get("damage_dice")},
            "spell-cover": {"half": 2, "three_quarters": 5},
            "saving-throw-outcome": {"value": {"input": "total"}, "threshold": {"input": "dc"}},
            "spell-damage": {"half_divisor": 2},
        }
        if capability == "spell-numbers" and revision == 2:
            expected[capability].update(concentration_dc_floor=10, concentration_dc_divisor=2)
        require(params == expected[capability], "Invalid spell rule parameters")
        if capability == "spell-numbers":
            require(revision in {1, 2} and set(row["rules"]) == {"proficiency-bonus", *SPELL_DAMAGE_SOURCES},
                    "Invalid spell numbers revision or missing scaling sources")
    elif row["capabilities"] == ["exhaustion-thresholds"]:
        require(category == "conditions" and identifier_value == "exhaustion" and not inputs
                and opcodes == ["exhaustion_thresholds"] and operations[0]["when"] is True
                and operations[0]["params"] == EXHAUSTION_THRESHOLDS,
                "Invalid 2014 exhaustion threshold projection")
    elif row["capabilities"] == ["condition-flags"]:
        require(category == "conditions" and identifier_value in CONDITION_FLAGS and not inputs
                and opcodes == ["condition_flags"] and operations[0]["when"] is True
                and operations[0]["params"] == {"flags": CONDITION_FLAGS[identifier_value]},
                "Invalid reviewed condition projection")
    elif row["capabilities"] == ["visible-creature-save-cantrip"]:
        require(category == "spells" and identifier_value in SAVE_CANTRIPS and not inputs
                and set(row["rules"]) == {"casting-a-spell", "cover", "saving-throws", "damage-and-healing"}
                and opcodes == ["reserve_cantrip", "force_spell_save", "roll_cantrip_damage"]
                and all(op["when"] is True for op in operations), "Invalid save cantrip plan")
        distance, ability, ignores_cover = SAVE_CANTRIPS[identifier_value]
        require(operations[0]["params"] == {"range_feet": distance, "seconds": 6, "action_cost": 1, "slot_cost": 0}
                and operations[1]["params"] == {"ability": ability, "ignores_cover": ignores_cover},
                "Save cantrip requires reviewed range, costs and save")
    elif row["capabilities"] == ["first-level-healing-spell"]:
        require(category == "spells" and identifier_value in HEALING_SPELLS
                and inputs == {"casting_modifier": "integer"}
                and set(row["rules"]) == {"casting-a-spell", "damage-and-healing", "disciple-of-life"}
                and opcodes == ["reserve_spell_cast", "roll_spell_healing", "heal_hp"]
                and all(op["when"] is True for op in operations), "Invalid healing spell plan")
        sides, bonus_action, always_prepared = HEALING_SPELLS[identifier_value]
        require(operations[0]["params"] == dict(slot_level=1, seconds=6, bonus_action=bonus_action,
                                                life_always_prepared=always_prepared)
                and operations[1]["params"] == dict(sides=sides, modifier={"input": "casting_modifier"}, life_bonus=3)
                and operations[2]["params"] == {"amount": {"output": operations[1]["output"]}},
                "Invalid healing spell order, timing or dice")
    elif row["capabilities"] == ["weapon-style"]:
        require(category == "features" and identifier_value in WEAPON_STYLES and not inputs
                and opcodes == ["weapon_style"] and operations[0]["when"] is True
                and operations[0]["params"] == WEAPON_STYLES[identifier_value], "Invalid weapon style plan")
    elif row["capabilities"] == ["trait-defense"]:
        require(category == "traits" and identifier_value in TRAIT_DEFENSES and not inputs
                and opcodes == ["trait_defense"] and operations[0]["when"] is True
                and operations[0]["params"] == TRAIT_DEFENSES[identifier_value], "Invalid defensive trait plan")
    elif len(row["capabilities"]) == 1 and row["capabilities"][0] in FEATURE_CAPABILITIES:
        opcode, ids = FEATURE_CAPABILITIES[row["capabilities"][0]]
        expected_category = ("feats" if opcode == "grappler" else "traits"
                             if opcode == "feature_proficiency" or identifier_value == "fleet-of-foot" else "features")
        require(category == expected_category and identifier_value in ids and not inputs
                and opcodes == [opcode] and operations[0]["when"] is True
                and operations[0]["params"] == FEATURE_RULES[identifier_value], "Invalid reviewed feature plan")
    elif row["capabilities"] == ["object-use-cost"]:
        require(category == "rule-sections" and identifier_value == "actions-in-combat" and not inputs
                and opcodes == ["object_use_cost"] and operations[0]["when"] is True
                and operations[0]["params"] == OBJECT_USE_COST, "Invalid Use an Object plan")
    elif row["capabilities"] == ["daily-supplies"]:
        require(category == "rule-sections" and identifier_value == "the-environment" and not inputs
                and opcodes == ["daily_supplies"] and operations[0]["when"] is True
                and operations[0]["params"] == DAILY_SUPPLIES, "Invalid daily supplies plan")
    elif row["capabilities"] == ["consumable-effect"]:
        require(category == "equipment" and identifier_value in CONSUMABLE_EFFECTS and not inputs
                and opcodes == ["consumable_effect"] and operations[0]["when"] is True
                and operations[0]["params"] == dict(zip(CONSUMABLE_EFFECT_PARAMS, CONSUMABLE_EFFECTS[identifier_value])),
                "Invalid consumable effect plan")
    elif row["capabilities"] == ["combat-movement"]:
        require(category == "rule-sections" and identifier_value == "movement-and-position" and not inputs
                and set(row["rules"]) == {"actions-in-combat", "the-order-of-combat"}
                and opcodes == ["combat_movement"] and operations[0]["when"] is True
                and operations[0]["params"] == COMBAT_MOVEMENT, "Invalid combat movement plan")
    elif row["capabilities"] == ["wand-charges"]:
        require(category == "magic-items" and identifier_value in WAND_CHARGE_RULES and not inputs
                and opcodes == ["wand_charges"] and operations[0]["when"] is True
                and operations[0]["params"] == dict(zip(WAND_CHARGE_PARAMS, WAND_CHARGE_RULES[identifier_value])),
                "Invalid wand charge plan")
    elif row["capabilities"] == ["attunement-transition"]:
        require(category == "rule-sections" and identifier_value == "attunement" and not inputs
                and "resting" in row["rules"] and opcodes == ["attunement_transition"]
                and operations[0]["when"] is True and operations[0]["params"] == ATTUNEMENT_LIMITS,
                "Invalid attunement plan")
    elif row["capabilities"] == ["additional-action"]:
        require(category == "features" and identifier_value in ACTION_SURGE_LIMITS
                and "resting" in row["rules"] and not inputs and opcodes == ["additional_action"]
                and operations[0]["when"] is True, "Invalid Action Surge plan")
        minimum, uses = ACTION_SURGE_LIMITS[identifier_value]
        require(operations[0]["params"] == dict(minimum_level=minimum, uses=uses, actions=1, uses_per_turn=1,
                                                  reset_on_short_rest=True, reset_on_long_rest=True),
                "Action Surge differs from reviewed feature limits")
    elif row["capabilities"] == ["worn-protection"]:
        require(category == "magic-items" and identifier_value in {"ring-of-protection", "cloak-of-protection"}
                and "attunement" in row["rules"] and not inputs and opcodes == ["worn_protection"]
                and operations[0]["when"] is True and operations[0]["params"] == WORN_PROTECTION,
                "Invalid worn protection plan")
    elif row["capabilities"] == ["carrying-limits"]:
        require(category == "rule-sections" and identifier_value == "using-each-ability"
                and not inputs and opcodes == ["carrying_limits"] and operations[0]["when"] is True
                and operations[0]["params"] == CARRYING_LIMITS, "Invalid carrying limit plan")
    elif row["capabilities"] == ["armor-change-cost"]:
        require(category == "rule-sections" and identifier_value == "getting-into-and-out-of-armor"
                and not inputs and opcodes == ["armor_change_cost"] and operations[0]["when"] is True
                and operations[0]["params"] == ARMOR_CHANGE, "Invalid armor change plan")
    elif row["capabilities"] == ["equipment-interaction-cost"]:
        require(category == "rule-sections" and identifier_value == "the-order-of-combat" and not inputs
                and "actions-in-combat" in row["rules"] and opcodes == ["equipment_interaction_cost"]
                and operations[0]["when"] is True and operations[0]["params"] == EQUIPMENT_INTERACTION,
                "Invalid ordinary equipment interaction plan")
    elif row["capabilities"] == ["ability-modifier"]:
        require(category == "rule-sections" and identifier_value == "ability-scores-and-modifiers"
                and inputs == {"score": "integer"} and opcodes == ["ability_modifier"]
                and operations[0]["when"] is True
                and operations[0]["params"] == {"score": {"input": "score"}, "baseline": 10, "divisor": 2},
                "Invalid ability modifier plan")
    elif row["capabilities"] == ["feature-ac"]:
        require(category == "features" and identifier_value in FEATURE_AC and not inputs
                and opcodes == ["feature_ac"] and operations[0]["when"] is True
                and operations[0]["params"] == dict(zip(FEATURE_AC_PARAMS, FEATURE_AC[identifier_value])),
                "Invalid feature AC plan")
    elif row["capabilities"] == ["scaled-proficiency"]:
        require(category == "rule-sections" and identifier_value == "proficiency-bonus"
                and inputs == {"bonus": "integer", "multiplier": "integer"}
                and opcodes == ["scale_proficiency"] and operations[0]["when"] is True
                and operations[0]["params"] == {key: {"input": key} for key in inputs},
                "Invalid proficiency modifier plan")
    elif row["capabilities"] == ["coin-exchange"]:
        require(category == "rule-sections" and identifier_value == "standard-exchange-rates" and not inputs
                and opcodes == ["exchange_rates"] and operations[0]["when"] is True
                and operations[0]["params"] == EXCHANGE_RATES, "Invalid exchange rate plan")
    elif row["capabilities"] == ["travel-pace"]:
        require(category == "rule-sections" and identifier_value == "movement" and not inputs
                and opcodes == ["travel_pace"] and operations[0]["when"] is True
                and operations[0]["params"] == (TRAVEL_PACE_V2 if revision == 2 else TRAVEL_PACE), "Invalid travel pace plan")
    elif row["capabilities"] == ["owned-ration"]:
        require(category == "equipment" and identifier_value == "rations-1-day" and not inputs
                and opcodes == ["consume_item"] and operations[0]["when"] is True
                and operations[0]["params"] == {"quantity": 1, "seconds": 600}, "Invalid daily ration plan")
    elif row["capabilities"] == ["class-healing"]:
        reviewed = LAY_ON_HANDS_V2 if identifier_value == "lay-on-hands" and revision == 2 else CLASS_HEALING.get(identifier_value)
        require(category == "features" and not inputs and opcodes == ["class_healing"]
                and operations[0]["when"] is True and operations[0]["params"] == reviewed,
                "Invalid class healing plan")
    elif row["capabilities"] == ["rest-clock"]:
        require(category == "rule-sections" and identifier_value == "resting" and not inputs
                and opcodes == ["rest_clock"] and operations[0]["when"] is True
                and revision in {1, 2}
                and operations[0]["params"] == (REST_RECOVERY if revision == 2 else REST_CLOCK),
                "Invalid rest clock plan")
    elif row["capabilities"] == ["weapon-profile"]:
        require(category == "equipment" and inputs == {"two_handed": "boolean"}
                and opcodes == ["resolve_weapon"] and operations[0]["when"] is True
                and operations[0]["params"]["two_handed"] == {"input": "two_handed"},
                "Invalid weapon projection plan")
    elif row["capabilities"] == ["equipment-assignment"]:
        require(category == "rule-sections" and identifier_value == "wearing-and-wielding-items"
                and inputs == ASSIGNMENT_INPUTS and opcodes == ["assign_equipment"]
                and operations[0]["when"] is True
                and operations[0]["params"] == {key: {"input": key} for key in ASSIGNMENT_INPUTS},
                "Invalid equipment assignment plan")
    elif row["capabilities"] == ["check-outcome"]:
        require(category == "rule-sections" and identifier_value == "ability-checks"
                and inputs == {"total": "integer", "dc": "integer"}
                and opcodes == ["at_least"] and operations[0]["when"] is True
                and operations[0]["params"] == {"value": {"input": "total"}, "threshold": {"input": "dc"}}, "Invalid check outcome plan")
    elif row["capabilities"] == ["armor-class"]:
        require(category == "equipment" and inputs == {"dexterity_modifier": "integer"}
                and opcodes == ["armor_class"] and operations[0]["when"] is True
                and operations[0]["params"]["dexterity"] == {"input": "dexterity_modifier"}
                and type(operations[0]["params"]["base"]) is int
                and 2 <= operations[0]["params"]["base"] <= 20
                and type(operations[0]["params"]["dex_bonus"]) is bool
                and operations[0]["params"]["max_bonus"] in {2, 10}, "Invalid armor class plan")
    elif row["capabilities"] == ["attack-modifier"]:
        require(category == "rule-sections" and identifier_value == "making-an-attack"
                and inputs == {"ability_modifier": "integer", "proficiency_modifier": "integer"}
                and opcodes == ["add_integer"] and operations[0]["when"] is True
                and operations[0]["params"] == {"left": {"input": "ability_modifier"}, "right": {"input": "proficiency_modifier"}},
                "Invalid attack modifier operation")
    elif "consume_item" in opcodes or "heal_hp" in opcodes or row["capabilities"]:
        require(row["capabilities"] == ["owned-consumable"] and category == "magic-items"
                and not inputs and opcodes == ["consume_item", "roll_dice", "heal_hp"]
                and operations[2]["params"]["amount"] == {"output": operations[1]["output"]}
                and all(operation["when"] is True for operation in operations),
                "Owned consumable must stage consumption, roll and healing in that order")
    for field, visibility in sorted(receipt.items()):
        require(visibility in {"table", "local"}, "Invalid receipt visibility")
        db.execute("INSERT INTO receipt_field VALUES (?,?,?,?)",
                   (key, field, encoded({"field": field}), visibility))


def icon_reference_valid(ref):
    if type(ref) is not str:
        return False
    match = re.fullmatch(r"loot:(0|[1-9][0-9]*):(0|[1-9][0-9]*)", ref)
    if match:
        return int(match[1]) < 18 and int(match[2]) < 34
    if ref.startswith("theme:"):
        rects = json.loads((ROOT / "game/themes/parts/icons.json").read_text())
        return ref.removeprefix("theme:") in rects
    resource = ref.removeprefix("texture:res://")
    if ref == resource or not re.fullmatch(r"[A-Za-z0-9_/-]+\.(?:png|jpg|jpeg|webp|svg)", resource):
        return False
    path = ROOT / "game" / resource
    return path.is_file() and path.resolve().is_relative_to(ROOT / "game")


def compile_catalogue(source, target):
    data = json.loads(source.read_text(encoding="utf-8"), object_pairs_hook=unique_object)
    fields(data, "sources records item_presentation")
    raw_bytes = gzip.decompress(RULES.read_bytes())
    schema = (DESIGN / "schema.sql").read_text(encoding="utf-8")
    with closing(sqlite3.connect(":memory:")) as raw, closing(sqlite3.connect(target)) as db, db:
        raw.deserialize(raw_bytes)
        meta = dict(raw.execute("SELECT key, value FROM metadata"))
        require(meta.get("ruleset") == RULESET and meta.get("revision") == RAW_REVISION, "Written rules version mismatch")
        db.executescript(schema)
        db.executemany("INSERT INTO bundle_meta VALUES (?,?)", sorted({
            "ruleset": RULESET, "raw_revision": RAW_REVISION, "raw_sha256": digest(raw_bytes),
            "format": "mechanics-v1", "compiler": "1", "authoring_sha256": digest(encoded(data).encode()),
            "capability_version": "1",
        }.items()))
        sources = {}
        for row in sorted(data["sources"], key=lambda item: item["key"]):
            supplemental = "locator" in row or "source_revision" in row
            fields(row, "key category id source_revision locator" if supplemental else "key category id")
            key, category, entry = (identifier(row[k]) for k in ("key", "category", "id"))
            revision, locator = RAW_REVISION, f"{category}/{entry}"
            if supplemental:
                revision, locator = row["source_revision"], row["locator"]
                require(SUPPLEMENTAL_RAW.get((category, entry)) == (revision, locator),
                        f"Unknown supplemental RAW: {category}/{entry}")
            else:
                require(raw.execute("SELECT 1 FROM catalog WHERE category=? AND id=?", (category, entry)).fetchone(),
                        f"Unknown pinned RAW: {category}/{entry}")
            db.execute("INSERT INTO rule_source VALUES (?,?,?,?,?,?,?)",
                       (key, RULESET, revision, category, entry, locator, "public-link"))
            sources[key] = (category, entry)
        for row in sorted(data["records"], key=lambda item: (item["category"], item["id"], item["revision"])):
            try:
                if row["capabilities"] == ["weapon-profile"]:
                    payload = raw.execute("SELECT payload FROM catalog WHERE category=? AND id=?",
                                          (row["category"], row["id"])).fetchone()
                    require(payload is not None, "Unknown pinned weapon")
                    require(encoded(row["operations"][0]["params"]["rules"]) == encoded(weapon_rules(json.loads(payload[0]))),
                            "Weapon projection differs from pinned source")
                if row["capabilities"] == ["armor-class"]:
                    pinned = json.loads(raw.execute("SELECT payload FROM catalog WHERE category=? AND id=?", (row["category"], row["id"])).fetchone()[0])["armor_class"]
                    require(row["operations"][0]["params"] == {"base": pinned["base"], "dex_bonus": pinned.get("dex_bonus", False), "max_bonus": pinned.get("max_bonus", 10), "dexterity": {"input": "dexterity_modifier"}}, "Armor parameters differ from pinned source")
                if row["capabilities"] == ["owned-consumable"] and row["id"].startswith("potion-of-healing-"):
                    payload = raw.execute("SELECT payload FROM catalog WHERE category=? AND id=?",
                                          (row["category"], row["id"])).fetchone()
                    require(payload is not None, "Unknown pinned healing potion")
                    description = " ".join(json.loads(payload[0])["desc"])
                    healing = re.search(r"regain (\d+)d(\d+) \+ (\d+) hit points", description)
                    require(healing is not None, "Missing pinned potion healing expression")
                    count, sides, modifier = map(int, healing.groups())
                    require(row["operations"][1]["params"] == {"count": count, "sides": sides, "modifier": modifier},
                            "Healing potion differs from pinned source")
                if row["capabilities"] == ["first-level-healing-spell"]:
                    payload = raw.execute("SELECT payload FROM catalog WHERE category='spells' AND id=?",
                                          (row["id"],)).fetchone()
                    require(payload is not None, "Unknown pinned healing spell")
                    spell = json.loads(payload[0])
                    sides, bonus_action, _ = HEALING_SPELLS[row["id"]]
                    require(spell["level"] == 1 and "M" not in spell["components"]
                            and spell["heal_at_slot_level"].get("1") == f"1d{sides} + MOD"
                            and spell["casting_time"] == ("1 bonus action" if bonus_action else "1 action"),
                            "Healing spell differs from pinned RAW")
                if row["capabilities"] == ["visible-creature-save-cantrip"]:
                    require(row["id"] in SAVE_CANTRIPS, "Unreviewed save cantrip")
                    payload = raw.execute("SELECT payload FROM catalog WHERE category='spells' AND id=?",
                                          (row["id"],)).fetchone()
                    require(payload is not None, "Unknown pinned save cantrip")
                    spell = json.loads(payload[0])
                    distance, ability, ignores_cover = SAVE_CANTRIPS[row["id"]]
                    damage, = spell["damage"]
                    expected_damage = {"level": 0, "type": damage["damage_type"]["index"],
                                       "dice": damage["damage_at_character_level"]}
                    require(spell["level"] == 0 and spell["range"] == f"{distance} feet"
                            and spell["casting_time"] == "1 action" and spell["duration"] == "Instantaneous"
                            and set(spell["components"]) == {"V", "S"}
                            and spell["dc"]["dc_type"]["index"] == ability and spell["dc"]["dc_success"] == "none"
                            and "creature" in spell["desc"][0] and "you can see" in spell["desc"][0]
                            and ("no benefit from cover" in spell["desc"][0]) == ignores_cover
                            and encoded(row["operations"][2]["params"]["damage"]) == encoded(expected_damage),
                            "Save cantrip differs from pinned RAW")
                if row["capabilities"] == ["spell-numbers"]:
                    expected = {}
                    for spell_id in SPELL_DAMAGE_SOURCES:
                        payload = raw.execute("SELECT payload FROM catalog WHERE category='spells' AND id=?",
                                              (spell_id,)).fetchone()
                        require(payload is not None, "Missing pinned spell scaling data")
                        spell = json.loads(payload[0])
                        damage, = spell["damage"]
                        tiers = "damage_at_character_level" if spell["level"] == 0 else "damage_at_slot_level"
                        expected[spell_id] = {"level": spell["level"], "type": damage["damage_type"]["index"],
                                              "dice": damage[tiers]}
                    params = row["operations"][0]["params"]
                    require(encoded(params["damage_dice"]) == encoded(expected), "Spell damage tiers differ from pinned source")
                add_record(db, row, sources)
            except (ValueError, TypeError, sqlite3.IntegrityError) as exc:
                raise ValueError(f"{row['category']}/{row['id']}: {exc}") from exc
        for row in sorted(data["item_presentation"], key=lambda item: (item["category"], item["id"])):
            fields(row, "category id icon_ref")
            category, entry = identifier(row["category"]), identifier(row["id"])
            require(raw.execute("SELECT 1 FROM catalog WHERE category=? AND id=?", (category, entry)).fetchone(),
                    f"Unknown canonical item: {category}/{entry}")
            ref = row["icon_ref"]
            if ref is not None:
                require(icon_reference_valid(ref), f"Invalid existing loot atlas cell or artwork reference for {entry}")
            db.execute("INSERT INTO item_presentation VALUES (?,?,?,?,?)",
                       (RULESET, RAW_REVISION, category, entry, ref))
        require(bool(sources) and bool(data["records"]), "Catalogue is empty")
        require(db.execute("PRAGMA foreign_key_check").fetchone() is None, "Broken catalogue reference")
        require(db.execute("PRAGMA integrity_check").fetchone() == ("ok",), "Catalogue integrity check failed")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Compare the shipped DB and checksum with a rebuild")
    args = parser.parse_args()
    with TemporaryDirectory() as work:
        target = Path(work) / BUNDLE.name
        compile_catalogue(DESIGN / "catalogue.json", target)
        data = target.read_bytes()
    checksum = digest(data) + "\n"
    if args.check:
        require(BUNDLE.read_bytes() == data and HASH_PATH.read_text() == checksum, "Shipped catalogue differs from rebuild")
    else:
        BUNDLE.write_bytes(data)
        HASH_PATH.write_text(checksum, encoding="utf-8")


if __name__ == "__main__":
    main()
