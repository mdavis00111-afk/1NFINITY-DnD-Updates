extends RefCounted
## Presentation only. Canonical metadata takes precedence over legacy item IDs.

const CATALOGUE = preload("res://rules/mechanics_catalogue.gd")
const RAW = preload("res://rules/catalog.gd")
const LOOT = preload("res://themes/loot/loot_atlas.jpeg")
const THEME = preload("res://themes/parts/icons.png")
const ROW_EDGES = [0,55,109,163,216,269,321,372,423,474,524,574,624,674,724,774,824,875,914]
static var textures: Dictionary = {}
static var theme_rects: Dictionary = {}

static func reference_for(item: Dictionary) -> String:
	if item.get("origin")=="custom":
		return ""
	if item.has("catalog_revision") or item.has("catalog_category") or item.has("catalog_id"):
		if item.get("origin")!="official" or item.get("catalog_revision")!=RAW.REVISION:
			return ""
		var category = item.get("catalog_category")
		var canonical_id = item.get("catalog_id")
		if not category in ["equipment","magic-items"] or not canonical_id is String:
			return ""
		return CATALOGUE.item_icon_ref(category,canonical_id)
	var id = str(item.get("definition_id",item.get("item_id","")))
	if id.begins_with("magic:"):
		return CATALOGUE.item_icon_ref("magic-items",id.trim_prefix("magic:"))
	var explicit = CATALOGUE.item_icon_ref("equipment",id)
	return CATALOGUE.item_icon_ref("magic-items",id) if explicit.is_empty() else explicit

static func texture(reference_key: String) -> Texture2D:
	if reference_key.is_empty():
		return null
	if textures.has(reference_key):
		return textures[reference_key]
	var result: Texture2D
	if reference_key.begins_with("loot:"):
		var parts = reference_key.split(":")
		if parts.size()!=3 or not parts[1].is_valid_int() or not parts[2].is_valid_int():
			return null
		var row = int(parts[1])
		var col = int(parts[2])
		if row<0 or row+1>=ROW_EDGES.size() or col<0 or col>=34:
			return null
		var x = 184.0+col*38.65
		result=cell(LOOT,Rect2((x+3)*1.024,(ROW_EDGES[row]+3)*1.024,32*1.024,(ROW_EDGES[row+1]-ROW_EDGES[row]-6)*1.024))
	elif reference_key.begins_with("theme:"):
		if theme_rects.is_empty():
			theme_rects=JSON.parse_string(FileAccess.get_file_as_string("res://themes/parts/icons.json"))
		var rect = theme_rects.get(reference_key.trim_prefix("theme:"),[])
		if rect.size()!=4:
			return null
		result=cell(THEME,Rect2(rect[0],rect[1],rect[2],rect[3]))
	elif reference_key.begins_with("texture:res://"):
		var path = reference_key.trim_prefix("texture:")
		if ResourceLoader.exists(path,"Texture2D"):
			result=ResourceLoader.load(path,"Texture2D") as Texture2D
	textures[reference_key]=result
	return result

static func cell(atlas: Texture2D, region: Rect2) -> AtlasTexture:
	if not Rect2(Vector2.ZERO,atlas.get_size()).encloses(region):
		return null
	var result = AtlasTexture.new()
	result.atlas=atlas
	result.region=region
	result.filter_clip=true
	return result
