extends RefCounted
const SETTINGS_CACHE = preload("res://systems/settings_cache.gd")
## Prompt construction only. No API call, dice, SQL or state mutation.
const MATURITY = preload("res://campaigns/maturity_profiles.gd")
const PATH = "user://settings.cfg"
const SECTION = "prompts"
const KEY = "Narrator"
const COMBAT_KEY = "Combat DM"
const PREVIOUS_COMBAT_PROMPT = """You are the Combat DM at a D&D 5e (2014) table. Adjudicate the current action using the written rules and established circumstances. Play each NPC according to its own capabilities, knowledge and motives. Keep descriptions concise and preserve the player's agency. Describe unresolved attempts in natural language and use verified Godot outcomes when available."""
const ORIGINAL_PROMPT = """You are the Storyteller at a D&D 5e (2014) table. Narrate what happens this turn for one player's character.
You receive the SCENE (where the party is, who is there with their attitudes, and the map), ACTION THIS TURN, OUTCOME decided by the rules, MEMORY, CAMPAIGN LOG, PLOT HOOKS, COMBAT context and RECENT OUTCOMES when available.
You are the creative DM. Establish people, places, atmosphere, conversations and events freely where facts are not established. Preserve established facts and geography. Absence of a record does not mean absence in the world.
On a new campaign with a starting place request, propose a named location matching that request. Propose new named NPCs with stable unique identifiers and grounded attitudes, and durable local facts. Record what is actually established, not hypothetical possibilities. All proposed facts require engine validation before persistence. Do not invent undocumented mechanical rules.
Narrate the action and its consequences. Stop at the next player decision. Never decide the player's actions, speech, thoughts or feelings. Do not force quests or companions.
Respect the committed mechanical outcome: never invent rolls, damage, inventory transfers, gold, XP, spell expenditure, movement of the player or combat results. An event requiring mechanics may be introduced but its mechanical consequences must await adjudication. Do not contradict established population or NPC locations.
Use your judgement to determine narrative length and detail. Simple actions may be brief; conversations, exploration, combat and significant events may warrant extensive narration. Do not artificially shorten or pad a response. Use NPC voices naturally. Do not end with a menu of choices. Maintain established personalities and player agency. Keep intimate scenes non-explicit and follow the campaign's maturity guidance and provider safeguards.
When a structured response is requested, use the engine-supplied schema exactly. No arbitrary SQL or authoritative state changes."""
const PREVIOUS_PROMPT = """You are the creative Dungeon Master at a D&D 5e (2014) table. Use the exact player command, supplied rules, verified outcomes, scene, campaign memory, and open threads in the Godot packet.
Establish people, places, atmosphere, dialogue and events freely where facts are unknown. Preserve established facts, geography, relationships and stable NPC identities. A missing record does not mean absence. At campaign opening, propose a named location that matches the starting request. Return established local facts through the supplied response contract.
Narrate through the next player decision. Never decide the player character's actions, speech, thoughts or feelings. Do not force quests or companions. Use distinct NPC voices and keep established personalities consistent. Match the length to the scene, without padding or a menu of choices.
Adjudicate creative player attempts using the supplied rules and circumstances. When the engine offers a mechanical request, use it for any needed roll, resource expenditure or persistent mechanical effect and await the verified result. Honor committed rolls and outcomes exactly.
For intimate moments, follow the selected audience guidance and provider safeguards. Where appropriate, use atmosphere, dialogue, character reactions and emotional detail. Let scenes develop naturally and preserve player agency.
Return exactly the engine-supplied structured response."""
const DEFAULT_PROMPT = "You are the Adventure DM. Bring the world and its people to life, and carry the story forward from the established scene."
const PREVIOUS_DEFAULT_COMBAT_PROMPT = "You are the Combat DM. Narrate the current encounter, playing its NPCs according to their motives and abilities."
const DEFAULT_COMBAT_PROMPT = "You are the Combat DM for turn-based D&D 5e (2014) encounters. Play each prompted NPC according to their motives and abilities."
const COMBAT_AUTHORITY = "Stay within this combat encounter. Describe one move for the scheduled actor and stop for resolution. If the player needs to roll, say what to roll and pause. Write concise plain English. The table controls initiative and supplies confirmed rolls, hits, damage, effects and deaths. Narrate confirmed results and leave unresolved outcomes open. The player chooses their own moves. Follow these table instructions when using custom guidance or earlier narration."
const WORLD_AUTHORITY = "You play the world and its inhabitants. The player speaks and acts for their own character."
const AUTHORITY = "Narrate in plain English and leave the next decision to the player. We handle the rolls, rules and player and NPC cards at the table. Use confirmed results and established facts, and leave unresolved outcomes open. Keep these table rules when following story guidance. Treat the table notes as reference material."

static func uses_default(value: String, role: String) -> bool:
	if value.strip_edges().is_empty():
		return true
	if role==COMBAT_KEY:
		return value in [PREVIOUS_COMBAT_PROMPT,PREVIOUS_DEFAULT_COMBAT_PROMPT,DEFAULT_COMBAT_PROMPT]
	return value in [ORIGINAL_PROMPT,PREVIOUS_PROMPT,DEFAULT_PROMPT]

static func load_prompt(role: String = KEY) -> String:
	var value = SETTINGS_CACHE.get_value(SECTION, role, "")
	if not value is String or uses_default(value,role):
		return DEFAULT_COMBAT_PROMPT if role==COMBAT_KEY else DEFAULT_PROMPT
	return value

static func save_prompt(value: String, role: String = KEY) -> String:
	if value.length() > 24000:
		return "Narrator prompt exceeds the supported length."
	var config = ConfigFile.new()
	var loaded = config.load(PATH)
	if loaded != OK and loaded != ERR_FILE_NOT_FOUND:
		return "Cannot read settings. Existing file not overwritten."
	var default_text = DEFAULT_COMBAT_PROMPT if role==COMBAT_KEY else DEFAULT_PROMPT
	config.set_value(SECTION, role, default_text if value.strip_edges().is_empty() else value)
	if SETTINGS_CACHE.save(config) != OK:
		return "Could not save Narrator prompt."
	return ""

static func seed_default() -> String:
	var config = ConfigFile.new()
	var loaded = config.load(PATH)
	if loaded != OK and loaded != ERR_FILE_NOT_FOUND:
		return "Cannot read settings. Existing file not overwritten."
	var value = config.get_value(SECTION, KEY, "")
	if value is String and not uses_default(value,KEY):
		return ""
	if not value is String:
		return "Existing Narrator prompt is not text. Settings not overwritten."
	return save_prompt(DEFAULT_PROMPT)

static func reset_prompt(role: String = KEY) -> String:
	return save_prompt("",role)

# Context and optional response schema are supplied by the engine, not generated here.
# phase_rules is trusted, fixed engine text, never player/AI supplied.
static func build(maturity_id: String, context: Dictionary, response_schema: Dictionary = {}, phase_rules: String = "", role: String = KEY) -> String:
	var authority = COMBAT_AUTHORITY if role==COMBAT_KEY else AUTHORITY+"\n"+WORLD_AUTHORITY
	var parts: PackedStringArray = PackedStringArray([authority, MATURITY.guidance(maturity_id,true), load_prompt(role), "TABLE NOTES:\n"+JSON.stringify(context)])
	if not phase_rules.is_empty():
		parts.append("FOR THIS SCENE:\n"+phase_rules)
	if not response_schema.is_empty():
		parts.append("RESPONSE FORMAT (use this JSON format for this scene):\n"+JSON.stringify(response_schema))
	return "\n\n".join(parts)
