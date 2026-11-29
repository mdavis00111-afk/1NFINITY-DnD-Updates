extends VBoxContainer
## Full saved-character sheet; presentation only. No mechanical values are overwritten.
const CAT = preload("res://rules/catalog.gd")
const DISPLAY = preload("res://gameplay/display_values.gd")
const FRAME = preload("res://themes/parts/panel_gold.png")
const ACTIVE = preload("res://themes/parts/panel_active.png")
const PORTRAIT = preload("res://themes/parts/portrait_empty.png")
const PORTRAIT_ART = preload("res://players/portrait_art.gd")
const ICONS = preload("res://themes/parts/icons.png")
const FLOURISH = preload("res://themes/gold_flourish.svg")
const CORNER = preload("res://themes/parts/corner.png")
const GOLD = Color("#ffd989")
const IVORY = Color("#fff0cf")
const ABILITIES = ["str","dex","con","int","wis","cha"]
const ABILITY_NAMES = ["Strength","Dexterity","Constitution","Intelligence","Wisdom","Charisma"]
const PORTRAIT_MASK = """
shader_type canvas_item;

void fragment() {
	vec2 edge = vec2((UV.x - 0.5) * 2.0, max(abs(UV.y - 0.5) - 0.24, 0.0) / 0.26);
	float border = length(edge);
	COLOR.a *= 1.0 - smoothstep(0.97, 1.0, border);
}
"""
const XP_THRESHOLDS = [0,300,900,2700,6500,14000,23000,34000,48000,64000,85000,100000,120000,140000,165000,195000,225000,265000,305000,355000]
var cat = CAT.new()
var data: Dictionary = {}
var icon_rects: Dictionary = {}
var reference_requested: Callable
var campaign_view = false

func configure(record: Dictionary, on_reference: Callable, is_campaign: bool = false) -> void:
	data = record
	reference_requested = on_reference
	campaign_view = is_campaign

func _ready() -> void:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://themes/parts/icons.json"))
	if parsed is Dictionary:
		icon_rects = parsed
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation",10)
	display()

func number(value: Variant, signed: bool = false) -> String:
	if value == null:
		return "—"
	if value is int or value is float:
		if campaign_view and float(value)!=floor(float(value)):
			return ("+" if signed and float(value)>=0 else "")+str(value)
		return "%+d" % int(value) if signed else str(int(value))
	return str(value)

func frame_style(lit: bool = false, margin: int = 8) -> StyleBoxTexture:
	var s = StyleBoxTexture.new()
	s.texture = ACTIVE if lit else FRAME
	s.modulate_color = Color(1,1,1,0.95)
	for edge in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
		s.set_texture_margin(edge,22)
		s.set_content_margin(edge,margin)
	return s

func label_text(t: String, px: int = 19, color: Color = IVORY, wrap: bool = false) -> Label:
	var l = Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

func centered(t: String, px: int = 19, color: Color = IVORY) -> Label:
	var l = label_text(t,px,color,true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

func row(parent: Container, gap: int = 8) -> HBoxContainer:
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation",gap)
	parent.add_child(h)
	return h

func column(parent: Container, ratio: float = 1.0) -> VBoxContainer:
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation",3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_stretch_ratio = ratio
	parent.add_child(v)
	return v

func icon(id: String, px: int = 25) -> TextureRect:
	var t = TextureRect.new()
	var coords = icon_rects.get(id,icon_rects.get("star",[200,56,13,13]))
	var atlas = AtlasTexture.new()
	atlas.atlas = ICONS
	atlas.region = Rect2(coords[0],coords[1],coords[2],coords[3])
	t.texture = atlas
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(px,px)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

func rule(parent: Container) -> void:
	var line = ColorRect.new()
	line.color = Color(0.77,0.57,0.24,0.48)
	line.custom_minimum_size.y = 1
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)

func ornament(parent: Container) -> void:
	var t = TextureRect.new()
	t.texture = FLOURISH
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size.y = 12
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)

func panel(parent: Container, title_text: String = "", ratio: float = 1.0, icon_id: String = "star", lit: bool = false) -> VBoxContainer:
	var p = PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_stretch_ratio = ratio
	p.add_theme_stylebox_override("panel",frame_style(lit,10))
	parent.add_child(p)
	var v = column(p)
	if not title_text.is_empty():
		var h = row(v,7)
		h.add_child(icon(icon_id,22))
		h.add_child(label_text(title_text,28,GOLD,true))
		ornament(v)
	return v

func ref_button(parent: Container, table: String, id: String, caption: String = "", px: int = 18) -> Button:
	var b = Button.new()
	b.text = caption if not caption.is_empty() else cat.title(table,id)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 23
	b.add_theme_font_size_override("font_size",px)
	b.add_theme_color_override("font_color",IVORY)
	b.add_theme_color_override("font_hover_color",GOLD)
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = "Inspect "+b.text.left(100)
	b.pressed.connect(func():
		if reference_requested.is_valid():
			reference_requested.call(cat.title(table,id),cat.describe(table,id)))
	parent.add_child(b)
	return b

func text_ref(parent: Container, title_text: String, detail: String) -> Button:
	var b = Button.new()
	b.text = title_text
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size",18)
	b.add_theme_color_override("font_color",IVORY)
	b.tooltip_text = "Inspect "+title_text.left(100)
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.pressed.connect(func():
		if reference_requested.is_valid():
			reference_requested.call(title_text,detail))
	parent.add_child(b)
	return b

func field(key: String, default_value: Variant = "") -> Variant:
	return data.get(key,default_value) if campaign_view else data.get(key,data.get("draft",{}).get(key,default_value))

func portrait(parent: Container) -> void:
	var v = VBoxContainer.new()
	v.custom_minimum_size = Vector2(244,316)
	parent.add_child(v)
	var t = TextureRect.new()
	t.texture = PORTRAIT
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.size_flags_vertical = Control.SIZE_EXPAND_FILL
	t.custom_minimum_size = Vector2(244,316)
	v.add_child(t)
	var actual = TextureRect.new()
	actual.texture = PORTRAIT_ART.texture_for(PORTRAIT_ART.path_for(data))
	actual.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	actual.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var mask = Shader.new()
	mask.code = PORTRAIT_MASK
	var art_material = ShaderMaterial.new()
	art_material.shader = mask
	actual.material = art_material
	actual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.add_child(actual)
	actual.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	actual.offset_left = 20
	actual.offset_right = -20
	actual.offset_top = 28
	actual.offset_bottom = -28
	for side in [0,1,2,3]:
		var corner = TextureRect.new()
		corner.texture = CORNER
		corner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		corner.flip_h = (side & 1) == 1
		corner.flip_v = side >= 2
		corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.add_child(corner)
		corner.set_anchors_and_offsets_preset([Control.PRESET_TOP_LEFT,Control.PRESET_TOP_RIGHT,Control.PRESET_BOTTOM_LEFT,Control.PRESET_BOTTOM_RIGHT][side])
		corner.offset_left = -34 if corner.flip_h else 0
		corner.offset_right = 0 if corner.flip_h else 34
		corner.offset_top = -34 if corner.flip_v else 0
		corner.offset_bottom = 0 if corner.flip_v else 34

func stat(parent: Container, caption: String, value: String, icon_id: String) -> void:
	var p = panel(parent,"",1.0,"star",true)
	var t = icon(icon_id,27)
	t.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.add_child(t)
	p.add_child(centered(caption,19,GOLD))
	p.add_child(centered(value,31))

func identity() -> void:
	var h = row(self,12)
	portrait(h)
	var right = column(h)
	var main = panel(right)
	var top = row(main)
	var names = column(top)
	var name_label = label_text(str(field("name","Unnamed")),46,GOLD,true)
	names.add_child(name_label)
	rule(names)
	var details = row(names,12)
	var race_table = "subraces" if not str(field("subrace_id")).is_empty() else "races"
	var race_id = str(field("subrace_id")) if race_table=="subraces" else str(field("race_id"))
	for spec in [["Race",race_table,race_id],["Class","classes",str(field("class_id"))],["Background","backgrounds",str(field("background_id"))]]:
		var c = column(details)
		c.add_child(label_text(spec[0],17,GOLD))
		if not str(spec[2]).is_empty():
			ref_button(c,spec[1],spec[2],"",22)
		else:
			c.add_child(label_text("—"))
		var divider = VSeparator.new()
		divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
		details.add_child(divider)
	var align = column(details)
	align.add_child(label_text("Alignment",17,GOLD))
	align.add_child(label_text(str(field("alignment","—")),21,IVORY,true))
	var level_box = panel(top,"",0.25,"star",true)
	level_box.get_parent().custom_minimum_size.x = 105
	level_box.add_child(centered("Level",19,GOLD))
	level_box.add_child(centered(number(data.get("level")),40))
	var subclass = str(field("subclass_id"))
	if not subclass.is_empty():
		ref_button(main,"subclasses",subclass)
	if not str(field("sex")).is_empty():
		main.add_child(label_text(str(field("sex")),17))
	if not data.has("combat"):
		main.add_child(label_text("Unfinished character — resume creation to complete the sheet.",20,GOLD,true))
		return
	var xp = int(data.get("xp",0))
	var level = clampi(int(data.get("level",1)),1,20)
	var xp_row = row(main)
	var next_xp = XP_THRESHOLDS[level] if level < 20 else XP_THRESHOLDS[19]
	var xp_known = not campaign_view or (DISPLAY.nonnegative_integer(data.get("xp")) and DISPLAY.nonnegative_integer(data.get("level")) and int(data["level"])>=1 and int(data["level"])<=20)
	xp_row.add_child(label_text("Experience   "+(str(xp)+(" / "+str(next_xp) if level<20 else "")+" XP" if xp_known else "—"),19,GOLD))
	var bar = ProgressBar.new()
	bar.min_value = XP_THRESHOLDS[level-1]
	bar.max_value = next_xp if level<20 else XP_THRESHOLDS[19]+1
	bar.value = xp if level<20 else XP_THRESHOLDS[19]+1
	bar.show_percentage = false
	bar.custom_minimum_size.y = 14
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bg = StyleBoxFlat.new()
	bg.bg_color = Color("#08111e")
	bg.border_color = GOLD
	bg.set_border_width_all(1)
	var fill = StyleBoxFlat.new()
	fill.bg_color = Color("#d9a343")
	bar.add_theme_stylebox_override("background",bg)
	bar.add_theme_stylebox_override("fill",fill)
	xp_row.add_child(bar)
	bar.visible = xp_known
	var c = data.get("combat",{})
	var stats = row(right)
	stat(stats,"Armor Class",number(c.get("armor_class")),"armor")
	stat(stats,"Hit Points",number(c.get("hp_current"))+" / "+number(c.get("hp_max")),"health")
	stat(stats,"Initiative",number(c.get("initiative"),true),"initiative")
	stat(stats,"Speed",number(c.get("speed_feet"))+" ft.","speed")

func ability_section() -> void:
	var h = row(self)
	var abilities = panel(h,"Ability Scores",1.05,"star")
	var saves = panel(h,"Saving Throws",0.85,"shield")
	var skills = panel(h,"Skills",1.55,"diamond")
	var scores = data.get("ability_scores",{})
	var modifiers = data.get("ability_modifiers",{})
	var saving = data.get("saving_throws",{})
	var profs = data.get("proficiency_ids",[])
	for i in range(6):
		var id = ABILITIES[i]
		var r = row(abilities,4)
		var tag = centered(id.to_upper(),20,GOLD)
		tag.custom_minimum_size.x = 49
		tag.autowrap_mode = TextServer.AUTOWRAP_OFF
		tag.size_flags_horizontal = Control.SIZE_FILL
		r.add_child(tag)
		ref_button(r,"ability-scores",id,ABILITY_NAMES[i],19)
		var score = label_text(number(scores.get(id)),23,GOLD)
		score.custom_minimum_size.x = 28
		score.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		r.add_child(score)
		var mod_label = label_text(number(modifiers.get(id),true),20)
		mod_label.custom_minimum_size.x = 33
		mod_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		r.add_child(mod_label)
		rule(abilities)
		var sr = row(saves,3)
		ref_button(sr,"ability-scores",id,("◆ " if "saving-throw-"+id in profs else "◇ ")+ABILITY_NAMES[i],18)
		add_number(sr,number(saving.get(id),true),20)
		rule(saves)
	var skill_columns = row(skills,9)
	var left = column(skill_columns)
	var right = column(skill_columns)
	var keys = data.get("skills",{}).keys()
	keys.sort()
	for i in range(keys.size()):
		var id = str(keys[i])
		var s = data["skills"][id]
		var target = left if i < ceili(keys.size()/2.0) else right
		var r = row(target,3)
		var mark = "◆ " if s.get("proficient",false) else "◇ "
		if s.get("expertise",false):
			mark = "✦ "
		ref_button(r,"skills",id,mark+cat.title("skills",id)+" ("+str(s.get("ability","")).capitalize()+")",17)
		add_number(r,number(s.get("modifier"),true),19)
		rule(target)

func add_number(parent: Container, value: String, font_size: int = 19) -> void:
	var result = label_text(value,font_size)
	result.custom_minimum_size.x = 32
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	parent.add_child(result)

func attack_section(parent: Container) -> void:
	var p = panel(parent,"Attacks",1.0,"initiative")
	var grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation",9)
	grid.add_theme_constant_override("v_separation",3)
	p.add_child(grid)
	for title_text in ["Attack","To Hit","Damage","Type"]:
		grid.add_child(label_text(title_text,16,GOLD))
	for a in data.get("attacks",[]):
		var id = str(a.get("item_id",""))
		var attack_name = str(a.get("name",""))
		if id.is_empty():
			grid.add_child(label_text(attack_name if not attack_name.is_empty() else "—",18,IVORY,true))
		else:
			ref_button(grid,"equipment",id,attack_name,18)
		grid.add_child(centered(number(a.get("attack_bonus"),true),18))
		var m = int(a.get("damage_modifier",0))
		var dice = str(a.get("damage_dice",""))
		var damage = str(a.get("damage_type","")).capitalize()
		var damage_text = "—" if dice.is_empty() else dice+(" "+number(m,true) if m!=0 else "")
		if campaign_view and not dice.is_empty() and not DISPLAY.numeric(a.get("damage_modifier")):
			damage_text = dice+" + —"
		grid.add_child(centered(damage_text,18))
		grid.add_child(centered("—" if damage.is_empty() else damage,17))
	if data.get("attacks",[]).is_empty():
		p.add_child(label_text("No recorded weapon attacks.",17))

func feature_line(parent: Container, table: String, id: String) -> void:
	var line = row(parent,6)
	var marker = icon("star",14)
	marker.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	line.add_child(marker)
	var details = column(line)
	var rec = cat.get_record(table,id)
	var description = rec.get("desc",[])
	var synopsis = str(description[0]) if description is Array and not description.is_empty() else (str(description) if description is String else "")
	ref_button(details,table,id,"",20)
	if not synopsis.is_empty():
		details.add_child(label_text(synopsis,17,IVORY,true))

func features_section(parent: Container) -> void:
	var p = panel(parent,"Features & Traits",1.2,"star")
	for id in data.get("class_feature_ids",[]):
		feature_line(p,"features",str(id))
	for id in data.get("racial_trait_ids",[]):
		feature_line(p,"traits",str(id))
	var bg = data.get("background_feature",{})
	if not bg.is_empty():
		text_ref(p,str(bg.get("name","Background feature")),cat.human(bg.get("desc",[])))
	for id in data.get("resources",{}):
		var res = data["resources"][id]
		p.add_child(label_text(str(id).replace("_"," ").capitalize()+"   "+(DISPLAY.remaining_text(res.get("max"),res.get("spent")) if campaign_view else str(int(res.get("max",0))-int(res.get("spent",0)))+" / "+number(res.get("max"))),17,GOLD))

func item_sections(parent: Container) -> void:
	var gear = panel(parent,"Equipment",0.75,"shield")
	var inventory = panel(parent,"Inventory",0.85,"pack")
	for item in data.get("inventory",[]):
		var id = str(item.get("item_id",""))
		var equipped = bool(item.get("equipped",false))
		var target = gear if equipped else inventory
		var r = row(target,3)
		ref_button(r,"equipment",id,"",18)
		add_number(r,number(item.get("quantity")),18)
		rule(target)
	if gear.get_child_count()<=2:
		gear.add_child(label_text("Nothing equipped",17))
	var coins = data.get("coins",{})
	var values: PackedStringArray = []
	for unit in ["cp","sp","ep","gp","pp"]:
		values.append(number(coins.get(unit) if campaign_view else coins.get(unit,0))+" "+unit.to_upper())
	inventory.add_child(label_text("  ·  ".join(values),17,GOLD,true))
	if campaign_view:
		var load_label = label_text("Load: "+DISPLAY.load_text(data),17,IVORY,true)
		var missing = data.get("weight_projection",{}).get("missing",[])
		if not missing.is_empty():
			load_label.tooltip_text = "Unknown weight/amount: "+", ".join(missing)
		inventory.add_child(load_label)
		for warning in data.get("display_warnings",[]):
			gear.add_child(label_text(str(warning),15,GOLD,true))
	elif data.has("carried_weight_lb"):
		inventory.add_child(label_text("Load: "+str(data["carried_weight_lb"])+" / "+number(data.get("carrying_capacity_lb"))+" lb.",17,IVORY,true))

func spell_section(parent: Container) -> void:
	var p = panel(parent,"Spells",1.5,"wand")
	var sp = data.get("spellcasting",{})
	if sp.get("save_dc") != null or (campaign_view and sp.get("attack_bonus")!=null):
		p.add_child(label_text(("Class Save DC " if campaign_view else "Spell Save DC ")+number(sp.get("save_dc"))+"   |   Spell Attack "+number(sp.get("attack_bonus"),true),18,GOLD,true))
	if campaign_view:
		var racial = DISPLAY.racial_spell_text(data)
		if not racial.is_empty():
			p.add_child(label_text(racial,17,GOLD,true))
	var any_spell = false
	for key in ["cantrip_ids","racial_cantrip_ids","known_ids","prepared_ids","always_prepared_ids"]:
		var ids = sp.get(key,[])
		if ids.is_empty():
			continue
		any_spell = true
		var caption = {"cantrip_ids":"Cantrips","racial_cantrip_ids":"Racial Cantrips","known_ids":"Spellbook" if data.get("class_id")=="wizard" else "Known Spells","prepared_ids":"Prepared Spells","always_prepared_ids":"Always Prepared"}.get(key,key)
		p.add_child(label_text(str(caption)+"  ("+str(ids.size())+")",19,GOLD))
		var group = HFlowContainer.new()
		group.add_theme_constant_override("h_separation",8)
		p.add_child(group)
		for id in ids:
			var b = ref_button(group,"spells",str(id),"",18)
			b.size_flags_horizontal = Control.SIZE_FILL
			b.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		rule(p)
	for level in sp.get("slots",{}):
		var slot = sp["slots"][level]
		if (campaign_view and (slot.get("maximum")!=0 or slot.get("spent")!=0)) or (not campaign_view and int(slot.get("maximum",0))>0):
			any_spell = true
			var remaining = DISPLAY.remaining_text(slot.get("maximum"),slot.get("spent")) if campaign_view else str(int(slot["maximum"])-int(slot.get("spent",0)))+" / "+number(slot["maximum"])
			var kind = " Pact Slots   " if campaign_view and sp.get("pact_magic",false) else " Slots   "
			p.add_child(label_text("Level "+str(level)+kind+remaining,18))
	if not any_spell:
		p.add_child(label_text("No spells recorded.",17))

func extra_section() -> void:
	var h = row(self)
	var p = panel(h,"Languages & Proficiencies",1.0,"shield")
	for group in [["languages","language_ids"],["proficiencies","proficiency_ids"]]:
		var flow = HFlowContainer.new()
		p.add_child(flow)
		for id in data.get(group[1],[]):
			var b = ref_button(flow,group[0],str(id),"",17)
			b.size_flags_horizontal = Control.SIZE_FILL
			b.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	var survival = panel(h,"Adventuring",0.85,"health")
	var c = data.get("combat",{})
	for entry in [["Proficiency",number(data.get("proficiency_bonus"),true)],["Passive Perception",number(c.get("passive_perception"))],["Hit Dice",(DISPLAY.remaining_text(c.get("hit_dice_total"),c.get("hit_dice_spent")) if campaign_view else str(int(c.get("hit_dice_total",0))-int(c.get("hit_dice_spent",0)))+" / "+number(c.get("hit_dice_total")))+"  d"+number(c.get("hit_die"))],["Temporary HP",number(c.get("hp_temp"))],["Inspiration",("—" if campaign_view and not c.has("inspiration") else ("Yes" if c.get("inspiration",false) else "No"))],["Death Saves",number(c.get("death_save_successes"))+" successes · "+number(c.get("death_save_failures"))+" failures"],["Exhaustion",number(c.get("exhaustion"))]]:
		var r = row(survival)
		r.add_child(label_text(entry[0],17,GOLD,true))
		r.add_child(label_text(entry[1],17))
	for id in c.get("conditions",[]):
		if id is String:
			ref_button(survival,"conditions",id)
	var notes = panel(self,"Notes & Background",1.0,"star")
	for key in ["description","personality","ideal","bond","flaw","backstory","notes"]:
		var value = str(field(key))
		if not value.is_empty():
			notes.add_child(label_text(str(key).capitalize()+"  ·  "+value,19,IVORY,true))
	for warning in data.get("review_required",[]):
		notes.add_child(label_text("Needs review: "+str(warning),18,GOLD,true))

func display() -> void:
	identity()
	if not data.has("combat"):
		return
	ability_section()
	var middle = row(self)
	attack_section(middle)
	features_section(middle)
	var bottom = row(self)
	item_sections(bottom)
	spell_section(bottom)
	extra_section()
