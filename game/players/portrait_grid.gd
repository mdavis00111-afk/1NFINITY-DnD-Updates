extends RefCounted
## The art catalogue suggests portraits. It never changes actor data.
const ROOT = "res://assets/portraits/grids/"
const PREFIX = "portrait-grid:"
const IDS = ["1", "2", "3", "4", "5"]
const INSET = 9
const ROLE_ALIASES = {
	"city_guard":"guard", "town_guard":"guard", "watchman":"guard", "guardsman":"guard",
	"guard_captain":"captain", "captain_of_the_guard":"captain", "servingmaid":"serving_maid",
	"barmaid":"serving_maid", "tavern_maid":"serving_maid", "shopkeeper":"merchant",
	"trapper":"hunter", "retired_trapper":"hunter", "fisher":"fisherman", "tavern_keeper":"innkeeper",
	"black_smith":"blacksmith", "wizard_apprentice":"wizard", "village_priest":"priest"
}
const CREATURE_ALIASES = {"orc_war_chief":"orc","goblin_boss":"goblin","gnoll_pack_lord":"gnoll","vampire_spawn":"vampire","giant_skeleton":"skeleton","leonin":"lionfolk","owlin":"owlfolk","loxodon":"elephantfolk"}
const KNOWN_SPECIES = ["human","elf","dwarf","halfling","gnome","half_elf","half_orc","tiefling","dragonborn","drow","tabaxi","kenku","goblin","bugbear","hobgoblin","gnoll","orc","ogre","minotaur","satyr","lizardfolk","tortle","triton","aasimar","goliath","aarakocra","genasi","earth_genasi","fire_genasi","water_genasi","skeleton","undead","werewolf","dryad","treant","fire_elemental","stone_golem","vampire","lionfolk","owlfolk","badgerfolk","otterfolk","ratfolk","boarfolk","wolffolk","bearfolk","pandafolk","rhinofolk","elephantfolk","goblinoid","beastfolk","horned_humanoid","ice_genasi"]

static var catalog: Dictionary = {}
static var sheets: Dictionary = {}
static var entries: Array[Dictionary] = []
static var ready = false

static func slug(value: Variant) -> String:
	return str(value).strip_edges().to_lower().replace("-", "_").replace(" ", "_")

static func initialize() -> void:
	if ready:
		return
	ready=true
	var parsed=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"catalogue.json"))
	if not parsed is Dictionary:
		return
	for sheet in IDS:
		var layout=parsed.get(sheet,{})
		if not layout is Dictionary or not layout.get("tags") is Array or not layout.get("columns") is Array or not layout.get("rows") is Array or not layout.get("size") is Array:
			continue
		if layout["tags"].size()!=10 or layout["columns"].size()!=11 or layout["rows"].size()!=11 or layout["size"].size()!=2:
			continue
		var image_path=""
		for suffix in [".png",".webp",".jpg",".jpeg"]:
			var candidate=ROOT+"grid-"+sheet+suffix
			if ResourceLoader.exists(candidate,"Texture2D"):
				image_path=candidate
				break
		if image_path.is_empty():
			continue
		catalog[sheet]=layout
		sheets[sheet]=image_path
		for row in range(10):
			if not layout["tags"][row] is Array or layout["tags"][row].size()!=10:
				continue
			for column in range(10):
				var value=layout["tags"][row][column]
				if not value is String:
					continue
				var tags=value.split(":")
				if tags.size()==3:
					entries.append({"species":tags[0],"gender":tags[1],"roles":tags[2].split(","),"ref":PREFIX+"%s/%d/%d" % [sheet,row,column]})

static func path_for(actor: Dictionary, template: Dictionary, generic: bool = false) -> String:
	initialize()
	if entries.is_empty():
		return ""
	var species=slug(actor.get("race_id",actor.get("race","")))
	species=CREATURE_ALIASES.get(species,species)
	var subrace=slug(actor.get("subrace_id",""))
	if subrace in ["drow","dark_elf"]:
		species="drow"
	var creature=slug(template.get("index",actor.get("creature_id","")))
	creature=CREATURE_ALIASES.get(creature,creature)
	var kind=slug(template.get("type",""))
	var occupation=slug(actor.get("occupation",""))
	var role=slug(actor.get("class_id",""))
	if not occupation.is_empty():
		role=occupation
	role=ROLE_ALIASES.get(role,role)
	var gender=slug(actor.get("sex",actor.get("gender","")))
	gender={"female":"f","male":"m","f":"f","m":"m"}.get(gender,"")
	var is_npc=not occupation.is_empty() or not creature.is_empty() or actor.get("descriptive_only",false)==true or slug(actor.get("kind","")) in ["npc","creature"]
	if species.is_empty() and creature in KNOWN_SPECIES:
		species=creature
	var subtype=slug(template.get("subtype",""))
	subtype=CREATURE_ALIASES.get(subtype,subtype)
	if species.is_empty() and subtype in KNOWN_SPECIES:
		species=subtype
	if species.is_empty() and kind in ["undead","construct","elemental"]:
		species=kind
	if species.is_empty() and is_npc and (kind in ["","humanoid"] or creature in ["guard","bandit","veteran","commoner"]):
		species="human"
	if not species in KNOWN_SPECIES and not species in ["construct","elemental"]:
		return ""
	var matches: Array[String] = []
	var best = -1
	for entry in entries:
		var exact_species: bool=entry["species"]==species
		var variant: bool=entry["species"].begins_with(species+"_") or (species in ["undead","construct","elemental"] and species in entry["roles"])
		if not exact_species and not variant:
			continue
		if not gender.is_empty() and entry["gender"] not in [gender,"x"]:
			continue
		var role_matches: bool=role in entry["roles"] or (not creature.is_empty() and creature in entry["roles"])
		var creature_matches: bool=not creature.is_empty() and (entry["species"]==creature or creature in entry["roles"])
		if not generic and not role_matches and not creature_matches:
			continue
		var score=(20 if exact_species else 0)+(8 if role_matches else 0)+(4 if creature_matches else 0)+(2 if entry["gender"]==gender else 0)
		if score<best:
			continue
		if score>best:
			matches.clear()
			best=score
		matches.append(entry["ref"])
	if matches.is_empty():
		return ""
	var key=str(actor.get("id",actor.get("actor_id",actor.get("name","")))) if is_npc else "%s/%s/%s" % [species,role,gender]
	return matches[key.sha256_text().substr(0,8).hex_to_int()%matches.size()]

static func texture_for(ref: String) -> Texture2D:
	initialize()
	var path=ref.trim_prefix(PREFIX).split("/")
	if path.size()!=3 or not catalog.has(path[0]) or not path[1].is_valid_int() or not path[2].is_valid_int():
		return null
	var row=int(path[1])
	var column=int(path[2])
	if row<0 or row>=10 or column<0 or column>=10:
		return null
	var layout: Dictionary=catalog[path[0]]
	var atlas=load(sheets[path[0]]) as Texture2D
	if atlas==null:
		return null
	var extent=atlas.get_size()
	var scale=extent/Vector2(layout["size"][0],layout["size"][1])
	if scale.x<=0.0 or scale.y<=0.0 or absf(scale.x/scale.y-1.0)>0.02:
		return null
	var leading=Vector2(INSET,INSET)
	var trailing=Vector2(INSET,INSET)
	# The upper corners of framed sheets contain decorative filigree.
	if path[0]!="5" and row==0:
		if column==0:
			leading=Vector2(16,24)
		elif column==9:
			leading.y=24
			trailing.x=16
	var first=(Vector2(layout["columns"][column],layout["rows"][row])+leading)*scale
	var last=(Vector2(layout["columns"][column+1],layout["rows"][row+1])-trailing)*scale
	if last.x<=first.x or last.y<=first.y or not Rect2(Vector2.ZERO,extent).encloses(Rect2(first,last-first)):
		return null
	var texture=AtlasTexture.new()
	texture.atlas=atlas
	texture.region=Rect2(first,last-first)
	texture.filter_clip=true
	return texture
