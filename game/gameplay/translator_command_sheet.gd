extends RefCounted

const SQL = preload("res://systems/sqlite.gd")
const DATABASE = "res://data/translator_catalogue.db"
const SCHEMA_VERSION = 2

static var response_profiles: Dictionary = {}
static var command_profiles: Dictionary = {}
static var mechanical_profiles: Dictionary = {}

static func load_catalogue() -> bool:
	if not response_profiles.is_empty():
		return true
	var result = SQL.run(DATABASE, [
		SQL.stmt("PRAGMA user_version"),
		SQL.stmt("SELECT profile,payload FROM response_profiles"),
		SQL.stmt("SELECT field,kind,payload FROM command_profiles"),
		SQL.stmt("SELECT category,id,payload FROM mechanical_profiles")
	], true)
	var rows: Array = result.get("results",[])
	if not result.get("ok",false) or rows.size()!=4 or rows[0].is_empty() or int(rows[0][0].get("user_version",0))!=SCHEMA_VERSION:
		return false
	var profiles: Dictionary = {}
	var commands: Dictionary = {}
	for row in rows[1]:
		var data = JSON.parse_string(row["payload"])
		if not data is Dictionary:
			return false
		profiles[row["profile"]]=data
	for row in rows[2]:
		var data = JSON.parse_string(row["payload"])
		if not data is Dictionary or data.get("kind")!=row["kind"] or not data.get("args") is Dictionary:
			return false
		if not commands.has(row["field"]):
			commands[row["field"]]={}
		commands[row["field"]][row["kind"]]=data
	var mechanics: Dictionary = {}
	for row in rows[3]:
		var profile=JSON.parse_string(row["payload"])
		if not profile is Dictionary:
			return false
		mechanics[[row["category"],row["id"]]]=profile
	if profiles.is_empty() or commands.is_empty() or mechanics.is_empty():
		return false
	response_profiles=profiles
	command_profiles=commands
	mechanical_profiles=mechanics
	return true

static func mechanical_profile(category: String,id: String) -> Dictionary:
	if not load_catalogue():
		return {}
	return mechanical_profiles.get([category,id],{})

static func project(stage: String, payload: Dictionary) -> Dictionary:
	if not load_catalogue():
		return {}
	var profile = "dm_adventure"
	if stage=="interpret":
		profile="player_combat" if payload.has("combat") else "player_adventure"
	elif payload.get("role")=="aftermath" or payload.get("opening",false):
		profile="dm_briefing"
	elif payload.get("role")=="combat":
		profile="dm_combat"
	if not response_profiles.has(profile):
		return {}
	var context: Dictionary = {}
	for field in ["direct_operations","transfer_operations","operations"]:
		if not payload.has(field):
			continue
		var entries: Array = []
		var available: Dictionary = command_profiles.get(field,{})
		for row in payload[field]:
			var command = available.get(row["id"],{})
			if command.is_empty():
				return {}
			entries.append(command)
		context[field]=entries
	context["response_fields"]=response_profiles[profile]
	return context
