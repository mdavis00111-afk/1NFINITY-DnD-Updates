extends RefCounted
## Shared, presentation-only portrait fallback, cropped from the approved sheet art.
const GRID = preload("res://players/portrait_grid.gd")
const SAMPLE = preload("res://art/sheet_reference.jpg")
const ROOT = "res://assets/portraits/"
const RACES = ["human","elf","dwarf","halfling","gnome","half_elf","half_orc","tiefling","dragonborn"]
const OCCUPATIONS = {"guard":"city_guard","captain":"guard_captain","shopkeeper":"merchant","fisher":"fisherman","stablehand":"stable_master"}
const FRAME_RATIO = 216.0 / 468.0
static var default_texture: Texture2D

static func slug(value: Variant) -> String:
	return str(value).to_lower().strip_edges().replace("-","_").replace(" ","_")

static func path_for(record: Dictionary, template: Dictionary = {}) -> String:
	var data=record.get("draft",record)
	var explicit=str(record.get("portrait",""))
	if explicit.is_empty():
		explicit=str(data.get("portrait",""))
	if not explicit.is_empty():
		return explicit
	var race=slug(data.get("race_id",data.get("race","")))
	var profession=slug(data.get("class_id",""))
	var gender=slug(data.get("sex",data.get("gender","")))
	var occupation=slug(data.get("occupation",""))
	var creature=slug(template.get("index",data.get("creature_id","")))
	var classified=GRID.path_for(data,template)
	if not classified.is_empty():
		return classified
	var known_ancestry=slug(template.get("subtype",""))
	if race.is_empty() and not known_ancestry.is_empty():
		race=known_ancestry
	if not occupation.is_empty() and not race.is_empty() and race!="human":
		var ancestry_art=GRID.path_for(data,template,true)
		if not ancestry_art.is_empty():
			return ancestry_art
	var candidates: Array[String]=[]
	if race in RACES and gender in ["female","male"] and not profession.is_empty():
		candidates.append("player/"+race+"_"+profession+"_"+gender)
	if not creature.is_empty():
		candidates.append(creature)
	if not occupation.is_empty():
		candidates.append(OCCUPATIONS.get(occupation,occupation))
	if race in RACES:
		candidates.append(race)
	var creature_race=slug(template.get("subtype",""))
	if creature_race in RACES:
		candidates.append(creature_race)
	if creature in ["commoner","bandit","guard","veteran"] or slug(template.get("type",""))=="humanoid" and creature_race=="human":
		candidates.append("human")
	for candidate in candidates:
		if candidate.contains("..") or candidate.count("/")>int(candidate.begins_with("player/")):
			continue
		var path=ROOT+candidate+".webp"
		if ResourceLoader.exists(path,"Texture2D"):
			return path
	classified=GRID.path_for(data,template,true)
	if not classified.is_empty():
		return classified
	return "res://themes/parts/portrait_empty.png" if not template.is_empty() else ""

static func texture_for(path: String = "") -> Texture2D:
	if path.begins_with(GRID.PREFIX):
		var atlas=GRID.texture_for(path)
		if atlas!=null:
			return atlas
	if path.begins_with("res://") and ResourceLoader.exists(path,"Texture2D"):
		return load(path)
	if not path.is_empty() and FileAccess.file_exists(path):
		var image = Image.load_from_file(path)
		if not image.is_empty():
			return ImageTexture.create_from_image(image)
	if default_texture == null:
		var source = SAMPLE.get_image()
		if source == null or source.is_empty():
			return preload("res://themes/parts/portrait_empty.png")
		if source.is_compressed() and source.decompress() != OK:
			return preload("res://themes/parts/portrait_empty.png")
		# Coordinates are normalized against the inspected 1088 x 1406 sample artwork.
		var extent = source.get_size()
		var region = Rect2i(roundi(extent.x * 30.0/1088.0),roundi(extent.y * 102.0/1406.0),roundi(extent.x * 232.0/1088.0),roundi(extent.y * 374.0/1406.0))
		default_texture = ImageTexture.create_from_image(source.get_region(region))
	return default_texture


# The central rectangle stays inside the rounded ends of the gold frame.
static func fit_in_frame(image: TextureRect) -> void:
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.anchor_left = 0.17
	image.anchor_right = 0.83
	image.anchor_top = 0.17
	image.anchor_bottom = 0.83
