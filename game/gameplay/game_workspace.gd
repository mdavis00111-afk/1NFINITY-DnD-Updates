extends VBoxContainer
## Presentation only: reads committed campaign data. C1 uses ui_intents.gd
## and an explicit trusted callback. Legacy signal retained but never emitted.
signal action_requested(campaign_id: String, actor_id: String, text: String)

const BACKGROUND_JOB = preload("res://systems/background_job.gd")
const PERF = preload("res://systems/performance_log.gd")
const CAT = preload("res://rules/catalog.gd")
const PRESENTATION = preload("res://rules/mechanics_catalogue.gd")
const STARTS = preload("res://campaigns/campaign_starts.gd")
const PORTRAIT = preload("res://players/portrait_art.gd")
const SHEET = preload("res://players/full_character_sheet.gd")
const DICE = preload("res://gameplay/manual_dice.gd")
const DISPLAY = preload("res://gameplay/display_values.gd")
const INTENTS = preload("res://gameplay/ui_intents.gd")
const WORLD = preload("res://world/world_store.gd")
const MAP_WINDOW = preload("res://cartography/map_window.gd")
const FRAME = preload("res://themes/parts/panel_gold.png")
const ACTIVE = preload("res://themes/parts/panel_active.png")
const CORNER = preload("res://themes/parts/corner.png")
const ATLAS = preload("res://themes/parts/icons.png")
const FONT = preload("res://themes/fonts/EBGaramond.ttf")
const DOLL = preload("res://gameplay/paper_doll.svg")
const COMPASS = preload("res://gameplay/reference_compass.png")
const EMPTY_PARTY = preload("res://gameplay/reference_party.png")
const SLOT_ATLAS = preload("res://gameplay/reference_slots.png")
const SLOT_NAMES = ["Head","Cloak","Body","Hands","Feet","Neck","Ring","Accessory","Belt","Shield"]
const SHORTSWORD = preload("res://gameplay/reference_shortsword.png")
const BACKPACK = preload("res://gameplay/reference_backpack.png")
const PORTRAIT_FRAME = preload("res://themes/parts/portrait_empty.png")
const GOLD = Color("#ffd989")
const IVORY = Color("#fff0cf")
const ABILITIES = ["str","dex","con","int","wis","cha"]
const TABS = ["Inventory","Spells","Skills","Features","Character","Quest Log","Map","Notes","Rules"]
const MENU_ITEMS = ["Main Menu","Campaign","Settings","Turn / Retry","Copy Log","Copy Chat","Copy Turn Log","Check for updates","Full Screen / Windowed","Save & Exit"]
const MAP_MODEL = preload("res://cartography/map_model.gd")
const MAP_CANVAS = preload("res://cartography/map_canvas.gd")
const CHAT_LIMIT = 2000
const LIVE_VIEW_FIELDS = ["revision","phase","pending_turn_id","active_turn_id","supported_intents","can_queue","choice_tools","queue_wait","status_text","work_stage","processing","provider_retry_available","encounter_review","pending_player_roll","draft","reviewed_preview","accepted_request_ids","request_history","last_terminal","settled_request_id","settled_status"]
var cat = CAT.new()
var intents = INTENTS.new()
var intent_buttons: Array = []
var popup_status_labels: Array = []
var inventory_actions: HBoxContainer
var last_chat_request_id = ""
var development_controller: Node
var local_pending_id=""
var victory_pickup_request=""
var victory_pickup_waiting=false
var victory_dialog: AcceptDialog
var encounter_review_dialog: CanvasLayer
var encounter_review_id = ""
var combat_panel: VBoxContainer
var combat_panel_key: Array=[]
var combat_art_overlay: CanvasLayer
var combat_art_stage: Control
var combat_art_parents: Dictionary={}
var combat_art_status: VBoxContainer
var combat_art_party: VBoxContainer
var combat_art_roll: VBoxContainer
var combat_art_location: Label
var victory_batch: Array=[]
var local_pending_text=""
var view: Dictionary = {}
var actor: Dictionary = {}
var campaign: Dictionary = {}
var items: Array = []
var leave_action: Callable
var settings_action: Callable
var retry_action: Callable
var pending = false
var data_error = ""
var right_content: VBoxContainer
var right_tabs: Dictionary = {}
var retained_tabs: Dictionary = {}
var current_tab = "Inventory"
var selected_item = ""
var equipped_only = false
var inventory_detail: RichTextLabel
var inventory_cells: Dictionary = {}
var opening_button: Button
var status: Label
var provider_retry_button: Button
var composer: TextEdit
var send_button: Button
var dice_type: OptionButton
var dice_count: SpinBox
var dice_result: Label
var last_roll: Dictionary = {}
var log_scroll: ScrollContainer
var log_list: VBoxContainer
var transcript_events: Array = []
var transcript_nodes: Array[Control] = []
var transcript_extras: VBoxContainer
var left_panel: PanelContainer
var center_panel: PanelContainer
var right_panel: PanelContainer
var nav_bar: HBoxContainer
var menu_button: MenuButton
var location_label: Label
var left_body: VBoxContainer
var hp_value: Label
var hp_bar: ProgressBar
var purse_value: Label
var party_hp_value: Label
var character_sheet_dialog: AcceptDialog
var character_sheet_actor: Dictionary = {}
var party_body: VBoxContainer
var tab_scroll: ScrollContainer
var map_cache: Dictionary = {}
var map_load_serial = 0
var map_page_pending = false
var deferred_map_load: Callable
var icon_rects: Dictionary = {}
var portrait_path = ""
var portrait_texture: Texture2D
var status_refreshes=0
var full_refreshes=0

func configure(snapshot: Dictionary, metadata: Dictionary, on_leave: Callable, on_settings: Callable, on_retry: Callable, is_pending: bool, error: String = "", intent_handler: Callable = Callable()) -> void:
	intents.configure(snapshot,intent_handler)
	view = snapshot
	campaign = view.get("campaign",metadata)
	actor = view.get("actor",{})
	items = view.get("inventory",[])
	leave_action = on_leave
	settings_action = on_settings
	retry_action = on_retry
	pending = is_pending
	data_error = error

func _ready() -> void:
	var local_theme = load("res://themes/master_theme.tres").duplicate() as Theme
	local_theme.default_font = FONT
	local_theme.default_font_size = 16
	theme = local_theme
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://themes/parts/icons.json"))
	if parsed is Dictionary:
		icon_rects = parsed
	cat.initialize()
	add_theme_constant_override("separation",5)
	build_workspace()
	var host = main_host()
	if host != null:
		host.set_gameplay_menu_active(true)
	if is_instance_valid(development_controller):
		composer.text=str(extension().get("draft",""))

func build_workspace() -> void:
	build_header()
	var body = hbox(self,5)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left = frame(body,23.0,true)
	var center = frame(body,49.0,true)
	var right = frame(body,28.0,true)
	left_panel = left.get_parent() as PanelContainer
	center_panel = center.get_parent() as PanelContainer
	right_panel = right.get_parent() as PanelContainer
	left_panel.custom_minimum_size.x = 275
	center_panel.custom_minimum_size.x = 430
	right_panel.custom_minimum_size.x = 345
	left_body = vbox(scroll(left,0),4)
	left_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	build_left(left_body)
	build_center(center)
	build_right(right)
	refresh_intent_controls()

func clear_children(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func main_host() -> Node:
	var node: Node = get_parent()
	while node != null:
		if node.has_method("gameplay_menu_action"):
			return node
		node = node.get_parent()
	return null

func restore_composer(draft: String, line: int, column: int) -> void:
	if composer.text == draft:
		return
	composer.text = draft
	var target_line = clampi(line,0,composer.get_line_count()-1)
	composer.set_caret_line(target_line)
	composer.set_caret_column(clampi(column,0,composer.get_line(target_line).length()))

func _input(event: InputEvent) -> void:
	if not is_instance_valid(composer) or not composer.is_visible_in_tree() or not composer.has_focus():
		return
	if not event is InputEventKey or not event.pressed or event.keycode not in [KEY_ENTER,KEY_KP_ENTER]:
		return
	get_viewport().set_input_as_handled()
	if event.echo or not composer.editable:
		return
	if event.shift_pressed:
		composer.insert_text_at_caret("\n")
	else:
		submit_chat()

func same_actor_except_vitals(previous: Dictionary, next: Dictionary) -> bool:
	if previous.keys().size() != next.keys().size():
		return false
	for key in previous:
		if not next.has(key):
			return false
		if previous[key] == next[key]:
			continue
		var ignored: Array
		match key:
			"combat": ignored = ["hp_current", "hp_max"]
			"coins": ignored = ["pp","gp","ep","sp","cp"]
			_: return false
		if not previous[key] is Dictionary or not next[key] is Dictionary:
			return false
		var old: Dictionary = previous[key].duplicate()
		var fresh: Dictionary = next[key].duplicate()
		for field in ignored:
			old.erase(field)
			fresh.erase(field)
		if old != fresh:
			return false
	return true

func refresh_vitals() -> void:
	var combat = actor.get("combat", {})
	var current = combat.get("hp_current")
	var maximum = combat.get("hp_max")
	var health = number(current) + " / " + number(maximum)
	hp_bar.max_value = maxf(1.0, float(maximum)) if maximum != null else 1.0
	hp_bar.value = float(current) if current != null else 0.0
	hp_value.text = health
	party_hp_value.text = health
	purse_value.text = purse_text()

func purse_text() -> String:
	var coins: Dictionary = actor.get("coins",{})
	var amounts: PackedStringArray = []
	for denomination in ["gp","sp","cp","ep","pp"]:
		amounts.append(number(coins.get(denomination,0))+" "+denomination)
	return "Purse: "+" · ".join(amounts)

func can_refresh_transcript(previous: Dictionary,next: Dictionary) -> bool:
	if previous.is_empty() or previous.keys().size()!=next.keys().size():
		return false
	for child in get_children():
		if child is Window and child.visible and not child is MAP_WINDOW:
			return false
	for key in previous:
		if not next.has(key):
			return false
		if key=="events":
			continue
		if key == "actor" and same_actor_except_vitals(previous[key], next[key]):
			continue
		if key in ["campaign","interaction","interaction_extension"]:
			var old=previous[key]
			var fresh=next[key]
			if not old is Dictionary or not fresh is Dictionary or old.keys().size()!=fresh.keys().size():
				return false
			var live_fields=["turn","updated_at"] if key=="campaign" else LIVE_VIEW_FIELDS
			for field in old:
				if not fresh.has(field):
					return false
				if not field in live_fields and old[field]!=fresh[field]:
					return false
		elif previous[key]!=next[key]:
			return false
	return true

func apply_authoritative_view(snapshot: Dictionary) -> bool:
	if not is_inside_tree() or is_queued_for_deletion():
		return false
	if not intents.accept_view(snapshot):
		show_status(intents.last_error)
		refresh_intent_controls()
		return false
	var draft = composer.text if is_instance_valid(composer) else ""
	var focused=is_instance_valid(composer) and composer.has_focus()
	var caret_line = composer.get_caret_line() if is_instance_valid(composer) else 0
	var caret_column = composer.get_caret_column() if is_instance_valid(composer) else 0
	if is_instance_valid(development_controller):
		var ext=snapshot.get("interaction_extension",{})
		if not local_pending_id.is_empty() and (local_pending_id in ext.get("accepted_request_ids",[]) or ext.get("request_history",[]).any(func(row): return row.get("request_id")==local_pending_id)):
			if not local_pending_text.is_empty() and draft==local_pending_text:
				draft=""
			local_pending_id=""
			local_pending_text=""
	if not last_chat_request_id.is_empty() and intents.interaction.get("settled_request_id")==last_chat_request_id:
		if intents.interaction.get("settled_status")=="committed":
			draft = ""
		if intents.interaction.get("settled_status") in ["committed","rejected","cancelled"]:
			last_chat_request_id = ""
	var lightweight=is_instance_valid(development_controller) and is_instance_valid(composer) and can_refresh_transcript(view,intents.snapshot)
	var transcript_changed=view.get("events")!=intents.snapshot.get("events") or extension().get("reviewed_preview")!=intents.snapshot.get("interaction_extension",{}).get("reviewed_preview")
	var map_revision_changed = extension().get("revision")!=intents.snapshot.get("interaction_extension",{}).get("revision")
	view = intents.snapshot
	if victory_pickup_waiting:
		_check_victory_pickup.call_deferred()
	campaign = view["campaign"]
	actor = view["actor"]
	items = view.get("inventory",[])
	for child in get_children():
		if child is MAP_WINDOW and not child.is_queued_for_deletion():
			var handler = Callable(self,"map_intention") if can_intent("travel") else Callable()
			child.update_campaign_view(handler,int(extension().get("revision",intents.revision)))
	pending = false
	data_error = ""
	if lightweight:
		status_refreshes+=1
		refresh_vitals()
		if transcript_changed:
			refresh_transcript()
		if map_revision_changed:
			map_cache.clear()
			if current_tab=="Map":
				show_tab("Map")
		restore_composer(draft,caret_line,caret_column)
		refresh_intent_controls()
		show_gameplay_status()
		return true
	full_refreshes+=1
	# Preserve mounted workspace, transcript container, composer and dice controls.
	# The selected outcome survives refreshes for the same committed encounter.
	var outcome_id: String = view.get("combat_presentation",{}).get("outcome_id","")
	for child in get_children():
		if child is Window and not child is MAP_WINDOW:
			if not outcome_id.is_empty() and child.get_meta("combat_outcome_id","")==outcome_id:
				continue
			if child == character_sheet_dialog and character_sheet_actor == actor:
				child.hide()
			else:
				remove_child(child)
				child.queue_free()
	popup_status_labels.clear()
	clear_children(left_body)
	build_left(left_body)
	clear_children(party_body)
	build_party(party_body)
	map_cache.clear()
	clear_children(tab_scroll)
	retained_tabs.clear()
	right_content = null
	show_tab(current_tab)
	refresh_location()
	if transcript_changed:
		refresh_transcript()
	restore_composer(draft,caret_line,caret_column)
	refresh_intent_controls()
	if focused and composer.editable:
		focus_composer.call_deferred()
	show_gameplay_status()
	return true

func focus_composer() -> void:
	if is_instance_valid(composer) and composer.is_inside_tree() and composer.is_visible_in_tree() and composer.editable:
		composer.grab_focus()

func box_style(lit: bool = false, margin: int = 6, opacity: float = 0.94) -> StyleBoxTexture:
	var style = StyleBoxTexture.new()
	style.texture = ACTIVE if lit else FRAME
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
		style.set_texture_margin(side,22)
		style.set_content_margin(side,margin)
	style.modulate_color = Color(1,1,1,opacity)
	return style

func hbox(parent: Node, gap: int = 5) -> HBoxContainer:
	var node = HBoxContainer.new()
	node.add_theme_constant_override("separation",gap)
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(node)
	return node

func vbox(parent: Node, gap: int = 4) -> VBoxContainer:
	var node = VBoxContainer.new()
	node.add_theme_constant_override("separation",gap)
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(node)
	return node

func frame(parent: Node, ratio: float = 1.0, ornate: bool = false, lit: bool = false, padding: int = 6) -> VBoxContainer:
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel",box_style(lit,padding,0.80 if ornate else 0.87))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = ratio
	parent.add_child(panel)
	if ornate:
		for i in range(4):
			var corner = TextureRect.new()
			corner.texture = CORNER
			corner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			corner.stretch_mode = TextureRect.STRETCH_SCALE
			corner.flip_h = (i & 1)==1
			corner.flip_v = i>=2
			corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var overlay = Control.new()
			overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
			panel.add_child(overlay)
			overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			overlay.add_child(corner)
			corner.set_anchors_and_offsets_preset([Control.PRESET_TOP_LEFT,Control.PRESET_TOP_RIGHT,Control.PRESET_BOTTOM_LEFT,Control.PRESET_BOTTOM_RIGHT][i])
			corner.offset_left = -24 if corner.flip_h else 0
			corner.offset_right = 0 if corner.flip_h else 24
			corner.offset_top = -24 if corner.flip_v else 0
			corner.offset_bottom = 0 if corner.flip_v else 24
			overlay.z_index = 2
	return vbox(panel)

func label(parent: Node, value: String, px: int = 16, color: Color = IVORY, centered: bool = false) -> Label:
	var out = Label.new()
	out.text = value
	out.add_theme_font_size_override("font_size",px)
	out.add_theme_color_override("font_color",color)
	out.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	out.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if centered:
		out.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(out)
	return out

func one_line(parent: Node, value: String, px: int = 16, color: Color = IVORY, centered: bool = false) -> Label:
	var out = label(parent,value,px,color,centered)
	out.autowrap_mode = TextServer.AUTOWRAP_OFF
	out.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	out.tooltip_text = value
	return out

func glyph(key: String) -> Texture2D:
	if key=="shortsword": return SHORTSWORD
	if key=="backpack": return BACKPACK
	if key=="compass": return COMPASS
	if not icon_rects.has(key):
		return null
	var rect = icon_rects[key]
	var atlas = AtlasTexture.new()
	atlas.atlas = ATLAS
	atlas.region = Rect2(rect[0],rect[1],rect[2],rect[3])
	return atlas

func button(parent: Node, caption: String, callback: Callable, px: int = 16, image_id: String = "") -> Button:
	var b = Button.new()
	b.text = caption
	b.custom_minimum_size.y = 30
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.tooltip_text = caption
	b.add_theme_font_size_override("font_size",px)
	b.add_theme_color_override("font_color",IVORY)
	b.add_theme_color_override("font_hover_color",GOLD)
	for state in ["normal","disabled","hover","pressed","focus"]:
		b.add_theme_stylebox_override(state,box_style(state in ["hover","pressed","focus"],4))
	if not image_id.is_empty():
		b.icon = loot_atlas_texture(image_id) if image_id.begins_with("loot:") else (load(image_id) if image_id.begins_with("res://") else glyph(image_id))
		b.add_theme_constant_override("icon_max_width",18)
	if callback.is_valid():
		b.pressed.connect(callback)
	parent.add_child(b)
	return b

func scroll(parent: Node, minimum: int = 48) -> ScrollContainer:
	var sc = ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.custom_minimum_size.y = minimum
	parent.add_child(sc)
	return sc

func picture(parent: Node, texture: Texture2D, dimensions: Vector2) -> TextureRect:
	var out = TextureRect.new()
	out.texture = texture
	out.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	out.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	out.custom_minimum_size = dimensions
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(out)
	return out

func number(value: Variant, signed_value: bool = false) -> String:
	if value == null:
		return "—"
	if value is int or value is float:
		if not is_finite(float(value)):
			return "—"
		var n = str(int(value)) if float(value)==floor(float(value)) else str(value)
		return "+"+n if signed_value and float(value)>=0 else n
	return str(value)

func title_for(table: String, id: Variant) -> String:
	var key = str(id) if id != null else ""
	return "—" if key.is_empty() else cat.title(table,key)

func actor_portrait() -> Texture2D:
	if actor.is_empty():
		return EMPTY_PARTY
	var path = PORTRAIT.path_for(actor)
	if portrait_texture == null or path != portrait_path:
		portrait_texture = PORTRAIT.texture_for(path)
		portrait_path = path
	return portrait_texture

func build_header() -> void:
	var header = frame(self,1.0,false,false,7)
	var header_style = header.get_parent().get_theme_stylebox("panel")
	header_style.set_content_margin(SIDE_TOP,3)
	header_style.set_content_margin(SIDE_BOTTOM,3)
	var row = hbox(header,6)
	nav_bar = hbox(row,0)
	nav_bar.size_flags_horizontal = Control.SIZE_FILL
	menu_button = MenuButton.new()
	menu_button.text = "Menu"
	menu_button.custom_minimum_size = Vector2(84,29)
	menu_button.add_theme_font_size_override("font_size",17)
	for state in ["normal","disabled","hover","pressed","focus"]:
		menu_button.add_theme_stylebox_override(state,box_style(state in ["hover","pressed","focus"],4))
	nav_bar.add_child(menu_button)
	var popup = menu_button.get_popup()
	popup.add_theme_stylebox_override("panel",box_style(false,8))
	popup.add_theme_stylebox_override("hover",box_style(true,4))
	popup.add_theme_color_override("font_color",IVORY)
	popup.add_theme_color_override("font_hover_color",GOLD)
	for i in range(MENU_ITEMS.size()):
		popup.add_item(MENU_ITEMS[i],i)
	popup.id_pressed.connect(func(id: int): navigate(MENU_ITEMS[id]))
	var mark = picture(row,COMPASS,Vector2(26,26))
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var brand = one_line(row,"1NFINITY D&D",22,GOLD)
	brand.size_flags_horizontal = Control.SIZE_FILL
	brand.custom_minimum_size.x = 158
	location_label = one_line(row,"",16,GOLD)
	location_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	refresh_location()
	if view.get("opening_available",false) and not is_instance_valid(development_controller):
		opening_button = button(row,"Generate Opening",retry_action,15,"wand")
		opening_button.size_flags_horizontal = Control.SIZE_FILL
		opening_button.disabled = pending or not data_error.is_empty()

func refresh_location() -> void:
	var value = str(campaign.get("title","Campaign"))+"  ·  "+str(view.get("location",{}).get("name","Location unavailable"))
	location_label.text = value
	location_label.tooltip_text = value

func navigate(destination: String) -> void:
	match destination:
		"Game": show_tab("Inventory")
		"Character","Inventory","Spells","Skills","Features","Quest Log","Map","Notes","Rules": show_tab(destination)
		"Campaign","Save & Exit": request_leave()
		"Settings": request_settings()
		"Turn / Retry": show_turn_controls()
		"Copy Chat":
			DisplayServer.clipboard_set(chat_for_clipboard())
			show_status("Chat copied.")
		"Copy Turn Log":
			DisplayServer.clipboard_set(turn_log_for_clipboard())
			show_status("Turn log copied.")
		"Main Menu","Copy Log","Check for updates","Full Screen / Windowed":
			var host = main_host()
			if host != null:
				host.gameplay_menu_action(destination,self)
			elif destination=="Main Menu":
				request_leave()
			else:
				show_status("Game menu service unavailable.")

func can_leave(blocked_message: String = "A request needs reconciliation before leaving the workspace.") -> bool:
	if is_instance_valid(development_controller) and not development_controller.save_draft(composer.text if is_instance_valid(composer) else "").get("ok",false):
		show_status("Draft save unconfirmed; retry before leaving.")
		return false
	if not intents.outstanding_id.is_empty() or not local_pending_id.is_empty():
		show_status(blocked_message)
		return false
	return true

func request_leave() -> void:
	if can_leave() and leave_action.is_valid():
		leave_action.call()

func request_settings() -> void:
	if can_leave("A request needs reconciliation before changing settings.") and settings_action.is_valid():
		settings_action.call()

func stat(parent: Node, caption: String, value: String, icon_id: String = "", health: bool = false) -> void:
	var tile = frame(parent,1.0,false,false,3)
	var row: HBoxContainer
	if health:
		var max_hp = actor.get("combat",{}).get("hp_max")
		var current_hp = actor.get("combat",{}).get("hp_current")
		var bar = ProgressBar.new()
		hp_bar = bar
		bar.show_percentage = false
		bar.custom_minimum_size.y = 27
		bar.max_value = maxf(1.0,float(max_hp)) if max_hp!=null else 1.0
		bar.value = float(current_hp) if current_hp!=null else 0.0
		var fill = StyleBoxFlat.new()
		fill.bg_color = Color("#a6262c")
		fill.set_corner_radius_all(4)
		var background = StyleBoxFlat.new()
		background.bg_color = Color("#301a2c")
		background.set_corner_radius_all(4)
		bar.add_theme_stylebox_override("fill",fill)
		bar.add_theme_stylebox_override("background",background)
		tile.add_child(bar)
		row = hbox(bar,4)
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 4
		row.offset_right = -4
	else:
		row = hbox(tile,4)
	if not icon_id.is_empty():
		var symbol = picture(row,glyph(icon_id),Vector2(17,17))
		symbol.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	one_line(row,caption,15,GOLD)
	var val = one_line(row,value,16,IVORY)
	if health:
		hp_value = val
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# Values must retain their natural width; the caption receives remaining space.
	# Equal expanding labels clipped Passive Perception and long HP totals.
	val.size_flags_horizontal = Control.SIZE_SHRINK_END
	val.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING

func build_left(parent: VBoxContainer) -> void:
	var top = hbox(parent,6)
	var portrait = actor_portrait()
	var portrait_size = Vector2(portrait.get_size())
	var frame_height = clampf(104.0 * portrait_size.y / portrait_size.x, 80.0, 132.0)
	var portrait_frame = picture(top,PORTRAIT_FRAME,Vector2(104,frame_height))
	portrait_frame.size_flags_horizontal = Control.SIZE_FILL
	portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	portrait_frame.stretch_mode = TextureRect.STRETCH_SCALE
	PORTRAIT.fit_in_frame(picture(portrait_frame,portrait,Vector2.ZERO))
	var info = vbox(top,2)
	info.size_flags_stretch_ratio = 1.7
	one_line(info,str(actor.get("name","Character unavailable")),22,GOLD,true)
	var race_name = title_for("subraces",actor.get("subrace_id")) if not str(actor.get("subrace_id","")).is_empty() else title_for("races",actor.get("race_id"))
	one_line(info,"Level "+number(actor.get("level"))+" · "+title_for("classes",actor.get("class_id"))+" · "+race_name,14,GOLD,true)
	var combat = actor.get("combat",{})
	stat(info,"HP",number(combat.get("hp_current"))+" / "+number(combat.get("hp_max")),"health",true)
	purse_value = label(info,purse_text(),14,GOLD)
	var sp = actor.get("spellcasting",{})
	var slot_lines: PackedStringArray = []
	for level in range(1,10):
		var slot: Dictionary = sp.get("slots",{}).get(str(level),{})
		if slot.is_empty():
			continue
		if slot.get("maximum",0)!=0 or slot.get("spent",0)!=0:
			slot_lines.append("L"+str(level)+": "+DISPLAY.remaining_text(slot.get("maximum"),slot.get("spent")))
	if not slot_lines.is_empty():
		var magic = frame(parent,1.0,false,false,7)
		one_line(magic,"Pact slots" if sp.get("pact_magic",false) else "Spell slots",15,GOLD)
		for i in range(0,slot_lines.size(),3):
			var line: PackedStringArray = []
			for j in range(i,mini(i+3,slot_lines.size())):
				line.append(slot_lines[j])
			label(magic,"   ·   ".join(line),15,IVORY)
	var equipment = frame(parent,1.0,true,false,8)
	equipment.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
	var slots = hbox(equipment,3)
	slots.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left = vbox(slots,3)
	left.custom_minimum_size.x = 65
	left.size_flags_stretch_ratio = 0.65
	var middle = vbox(slots,2)
	middle.size_flags_stretch_ratio = 1.7
	var right = vbox(slots,3)
	right.custom_minimum_size.x = 65
	right.size_flags_stretch_ratio = 0.65
	var gear = actor.get("equipment",{})
	for slot in ["Head","Cloak","Body","Hands","Feet"]:
		slot_card(left,slot,str(gear.get("armor_id","")) if slot=="Body" else "")
	var doll = picture(middle,DOLL,Vector2(80,124))
	doll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	doll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var weapons: Array = gear.get("weapon_ids",[])
	var weapon_caption: PackedStringArray = []
	for id in weapons:
		weapon_caption.append(title_for("equipment",id))
	if not intents.interaction.is_empty():
		weapon_caption.clear()
		var shown_instances = {}
		for hand in ["main_hand","off_hand"]:
			var hand_item = intents.instance(str(intents.interaction["slot_assignments"].get(hand,"")))
			if not hand_item.is_empty() and not shown_instances.has(hand_item["instance_id"]):
				weapon_caption.append(str(hand_item["name"]))
				shown_instances[hand_item["instance_id"]] = true
	var weapon = button(middle,"Weapon: "+(", ".join(weapon_caption) if not weapon_caption.is_empty() else "Empty"),func(): show_equipped_weapons(),14,item_icon(str(weapons[0])) if weapons.size()==1 else "")
	weapon.tooltip_text = "Inspect or choose main/off hand equipment"
	for slot in ["Neck","Ring","Accessory","Belt","Shield"]:
		slot_card(right,slot,str(gear.get("shield_id","")) if slot=="Shield" else "")
	var warnings = actor.get("display_warnings",[])
	if not warnings.is_empty():
		equipment.tooltip_text = "Stored equipment inconsistencies; statistics not recalculated.\n"+"\n".join(warnings)
		weapon.tooltip_text += "\n"+"\n".join(warnings)

func slot_card(parent: Node, slot: String, id: String) -> void:
	var slot_id = slot.to_lower()
	var caption = title_for("equipment",id) if not id.is_empty() else "Empty"
	var occupied = not id.is_empty()
	if not intents.interaction.is_empty():
		var assigned = intents.instance(str(intents.interaction["slot_assignments"].get(slot_id,"")))
		occupied = not assigned.is_empty()
		caption = str(assigned["name"]) if occupied else "Empty"
	if is_instance_valid(development_controller) and intents.interaction.is_empty():
		caption=current_slot_text(slot_id)
		occupied=caption not in ["Unresolved","Not established"]
	var b = button(parent,caption,func(): show_slot(slot_id),12,"armor" if slot=="Body" and occupied else ("shield" if slot=="Shield" and occupied else ""))
	b.custom_minimum_size.y = 40
	b.tooltip_text = slot+" — "+caption+" · Inspect / choose owned equipment"
	if not occupied:
		var atlas = AtlasTexture.new()
		atlas.atlas = SLOT_ATLAS
		atlas.region = Rect2(SLOT_NAMES.find(slot)*28,0,28,28)
		b.icon = atlas
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.add_theme_constant_override("icon_max_width",20)

func show_equipped_weapons() -> void:
	var popup = popup_base("Hands & equipped weapons")
	var col = vbox(popup,6)
	col.custom_minimum_size = Vector2(560,0)
	if intents.interaction.is_empty():
		var lines: PackedStringArray = []
		for id in actor.get("equipment",{}).get("weapon_ids",[]):
			lines.append(title_for("equipment",id))
		label(col,"Recorded weapons: "+(", ".join(lines) if not lines.is_empty() else "None recorded"))
		label(col,"Legacy equipment has no hand assignment. Inspect compatible owned weapons; changing hands needs the authoritative equipment handler.",15,GOLD)
	else:
		for hand in ["main_hand","off_hand","shield"]:
			var assigned = intents.instance(str(intents.interaction["slot_assignments"].get(hand,"")))
			label(col,hand.replace("_"," ").capitalize()+": "+str(assigned.get("name","Empty")))
	for hand in ["main_hand","off_hand","shield"]:
		var key = hand
		button(col,key.replace("_"," ").capitalize(),func():
			popup.hide()
			popup.queue_free()
			show_slot(key))
	popup.popup_centered(Vector2i(600,260))

func display_items() -> Array:
	# Legacy stacks are for inspection only. C2 supplies actual stable IDs.
	return extension()["inventory_instances"] if is_instance_valid(development_controller) and extension().has("inventory_instances") else (intents.interaction["inventory_instances"] if not intents.interaction.is_empty() else items)

func item_key(row: Dictionary) -> String:
	return str(row.get("instance_id",row.get("item_id","")))

func item_definition(row: Dictionary) -> String:
	return str(row.get("definition_id",row.get("item_id","")))

func item_name(row: Dictionary) -> String:
	return str(row.get("name",title_for("equipment",item_definition(row))))

func display_item(key: String) -> Dictionary:
	for row in display_items():
		if item_key(row)==key:
			return row
	return {}

func item_description(row: Dictionary) -> String:
	if row.is_empty():
		return "No item selected."
	if row.has("description"):
		return str(row["description"])
	return cat.describe("equipment",item_definition(row))

func legacy_slots(row: Dictionary) -> Array:
	var rec = cat.get_record("equipment",item_definition(row))
	if rec.get("armor_category")=="Shield":
		return ["shield"]
	if rec.get("armor_category") in ["Light","Medium","Heavy"]:
		return ["body"]
	if rec.has("weapon_category"):
		# Read catalogue physical property only; no proficiency, attack or
		# offhand legality decision is made by this legacy display.
		for prop in rec.get("properties",[]):
			if prop is Dictionary and prop.get("index")=="two-handed":
				return ["main_hand"]
		return ["main_hand","off_hand"]
	return []

func slot_options(slot: String) -> Array:
	var options: Array = []
	for row in display_items():
		if intents.interaction.is_empty():
			if slot in legacy_slots(row):
				options.append({"row":row,"option":{},"kind":""})
			continue
		for opt in row.get("equip_options",[]):
			if opt.get("slot")==slot:
				options.append({"row":row,"option":opt,"kind":"equip" if opt["replace_instance_ids"].is_empty() else "swap"})
	return options

func current_slot_text(slot: String) -> String:
	if is_instance_valid(development_controller) and intents.interaction.is_empty():
		for assignment in extension().get("known_slot_assignments",[]):
			if assignment["slot"]==slot:
				return item_name(display_item(assignment["instance_id"]))
		return "Unresolved" if not extension().get("equipment_review",[]).is_empty() else "Not established"
	if not intents.interaction.is_empty():
		var row = intents.instance(str(intents.interaction["slot_assignments"].get(slot,"")))
		return str(row.get("name","Empty"))
	var gear = actor.get("equipment",{})
	if slot in ["main_hand","off_hand"]:
		var labels: PackedStringArray = []
		for id in gear.get("weapon_ids",[]):
			labels.append(title_for("equipment",id))
		return "Hand not recorded; weapons: "+(", ".join(labels) if not labels.is_empty() else "None")
	var key = "armor_id" if slot=="body" else ("shield_id" if slot=="shield" else "")
	if key.is_empty():
		return "No slot assignment recorded"
	var id = str(gear.get(key,""))
	return title_for("equipment",id) if not id.is_empty() else "Empty"

func show_slot(slot: String, preferred_id: String = "") -> void:
	if not slot in INTENTS.SLOTS:
		return
	var popup = popup_base(slot.replace("_"," ").capitalize()+" equipment")
	var col = vbox(popup,5)
	col.custom_minimum_size = Vector2(650,0)
	label(col,"Current: "+current_slot_text(slot),19,GOLD)
	label(col,"Owned compatible items · select an item or grip",15,GOLD)
	var row_box = hbox(col,6)
	row_box.custom_minimum_size.y = 270
	var list = ItemList.new()
	list.custom_minimum_size.x = 245
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row_box.add_child(list)
	var detail = TextEdit.new()
	detail.editable = false
	detail.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_box.add_child(detail)
	var options = slot_options(slot)
	var selected = {"index":-1}
	var actions = hbox(col,5)
	var equip_button = button(actions,"Equip / Swap",func():
		var index = int(selected["index"])
		if index<0 or index>=options.size():
			return
		var candidate = options[index]
		var opt = candidate["option"]
		if opt.is_empty():
			return
		var args = {"instance_id":candidate["row"]["instance_id"],"slot":slot,"grip":opt["grip"]}
		if candidate["kind"]=="swap":
			args["replace_instance_ids"] = opt["replace_instance_ids"].duplicate()
		request_intent(candidate["kind"],args)
		if not intents.outstanding_id.is_empty():
			popup.queue_free()
	,16)
	track_intent(equip_button,"equip",false,"Select an offered compatible instance.")
	var current_id = intents.interaction.get("slot_assignments",{}).get(slot)
	var unequip = intent_button(actions,"Unequip","unequip",{"instance_id":current_id,"slot":slot},current_id!=null,"Current instance assignment required.")
	unequip.tooltip_text = "Unequip the current item via the controller. "+unequip.tooltip_text
	var show_option = func(index: int):
		selected["index"] = index
		var candidate = options[index]
		var item = candidate["row"]
		var opt = candidate["option"]
		var lines: PackedStringArray = [item_name(item),"Owned quantity: "+number(item.get("quantity")),item_description(item)]
		if opt.is_empty():
			lines.append("Legacy stack: grip, proficiency, attunement, hand conflicts and action timing require C2/C3. Inspection only.")
			track_intent(equip_button,"equip",false,"Legacy inventory stack; stable instance required.")
			equip_button.text = "Equip / Swap"
		else:
			lines.append("Grip: "+str(opt["grip"]).replace("_"," "))
			var displaced: PackedStringArray = []
			for other in opt["replace_instance_ids"]:
				displaced.append(str(intents.instance(other).get("name","Owned item")))
			if not displaced.is_empty():
				lines.append("Atomic swap displaces: "+", ".join(displaced))
			if not str(opt["warning"]).is_empty():
				lines.append(str(opt["warning"]))
			equip_button.text = "Swap" if candidate["kind"]=="swap" else "Equip"
			track_intent(equip_button,candidate["kind"],opt["available"],str(opt["warning"]))
		detail.text = "\n\n".join(lines)
	for candidate in options:
		var item = candidate["row"]
		var opt = candidate["option"]
		var caption = item_name(item)+" ×"+number(item.get("quantity"))
		if not opt.is_empty():
			caption += " · "+str(opt["grip"]).replace("_"," ")
		list.add_item(caption)
	list.item_selected.connect(show_option)
	if options.is_empty():
		detail.text = "No compatible owned items are recorded for this slot. No item or assignment will be invented."
	else:
		var index = 0
		for i in range(options.size()):
			if item_key(options[i]["row"])==preferred_id:
				index = i
				break
		list.select(index)
		show_option.call(index)
	popup_status(col)
	popup.popup_centered(Vector2i(690,440))

func equip_from_inventory(id: String) -> void:
	var item = display_item(id)
	if item.is_empty():
		return
	var popup = popup_base("Equip "+item_name(item))
	var col = vbox(popup,5)
	col.custom_minimum_size.x = 410
	var slots: Array = []
	if intents.interaction.is_empty():
		slots = legacy_slots(item)
	else:
		for opt in item.get("equip_options",[]):
			if not opt["slot"] in slots:
				slots.append(opt["slot"])
	if slots.is_empty():
		label(col,"No compatible slot is recorded. Equipment compatibility requires an authoritative item definition.")
	for slot in slots:
		var key = str(slot)
		button(col,key.replace("_"," ").capitalize(),func():
			popup.hide()
			popup.queue_free()
			show_slot(key,id))
	label(col,"No equipment changes occur until the controller resolves and commits the selected intent.",14,GOLD)
	popup.popup_centered(Vector2i(450,260))

func build_center(parent: VBoxContainer) -> void:
	var log = frame(parent,1.0,true,false,5)
	log.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_scroll = scroll(log,120)
	log_list = vbox(log_scroll,6)
	transcript_extras = vbox(log_list,6)
	refresh_transcript()
	var dice = frame(parent,1.0,false,false,7)
	var controls = hbox(dice,7)
	var roll_label = one_line(controls,"Roll Dice",16,GOLD)
	roll_label.size_flags_horizontal = Control.SIZE_FILL
	roll_label.custom_minimum_size.x = ceilf(FONT.get_string_size(roll_label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x)
	dice_type = OptionButton.new()
	dice_type.custom_minimum_size.x = 66
	for sides in DICE.SIDES:
		dice_type.add_item("d"+str(sides))
		dice_type.set_item_metadata(dice_type.item_count-1,sides)
	dice_type.select(DICE.SIDES.find(20))
	controls.add_child(dice_type)
	dice_count = SpinBox.new()
	dice_count.min_value = 1
	dice_count.max_value = DICE.MAX_QUANTITY
	dice_count.step = 1
	dice_count.value = 1
	dice_count.custom_minimum_size.x = 58
	controls.add_child(dice_count)
	var roll_button = button(controls,"Roll",roll_dice,16)
	roll_button.size_flags_horizontal = Control.SIZE_FILL
	roll_button.custom_minimum_size.x = 53
	dice_result = one_line(controls,"Result: —",16)
	dice_result.size_flags_stretch_ratio = 2.0
	dice_result.custom_minimum_size.x = 68
	for tool in [["Log","initiative"],["Rules","focus"],["Clear","diamond"]]:
		var target = str(tool[0])
		var icon_button = button(controls,"",func(): dice_tool(target),14,str(tool[1]))
		icon_button.size_flags_horizontal = Control.SIZE_FILL
		icon_button.custom_minimum_size = Vector2(27,30)
		icon_button.tooltip_text = "Scroll to latest log" if target=="Log" else ("Open rules reference" if target=="Rules" else "Clear manual dice result")
	roll_label.tooltip_text = "Manual dice only · not part of campaign resolution"
	var status_text = ""
	if not data_error.is_empty():
		status_text = "Campaign data unavailable. Return to Campaign and reopen."
	var feedback = hbox(parent,6)
	status = label(feedback,status_text,14,GOLD)
	status.max_lines_visible = 2
	status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	status.tooltip_text = status_text
	status.custom_minimum_size.y = 20
	provider_retry_button = button(feedback,"Try again",retry_current_turn,14)
	provider_retry_button.size_flags_horizontal = Control.SIZE_FILL
	provider_retry_button.custom_minimum_size.x = 83
	provider_retry_button.visible = false
	var compose = hbox(parent,4)
	composer = TextEdit.new()
	composer.placeholder_text = "Type your action here…"
	composer.editable = false
	composer.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	composer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	composer.custom_minimum_size.y = 82
	for state in ["normal","read_only","focus"]:
		var composer_style = box_style(state=="focus",9)
		composer_style.set_content_margin(SIDE_LEFT,25)
		composer_style.set_content_margin(SIDE_RIGHT,25)
		composer.add_theme_stylebox_override(state,composer_style)
	composer.add_theme_font_size_override("font_size",17)
	composer.add_theme_constant_override("line_spacing",3)
	compose.add_child(composer)
	send_button = button(compose,"Send",submit_chat,16)
	send_button.size_flags_horizontal = Control.SIZE_FILL
	send_button.custom_minimum_size.x = 72
	send_button.disabled = true
	send_button.tooltip_text = "Enter to send · Shift+Enter for a new line"

var traced_preview=""

func refresh_transcript() -> void:
	var started = Time.get_ticks_usec()
	var visible_kinds=["narration","player_action","table_reply"]
	var events: Array = view.get("events", []).filter(func(event):
		return event.get("kind") in visible_kinds and event.get("text") is String)
	# The committed projection can roll its recent-history window forward.
	# Reuse its overlapping tail, and rebuild only if the projection changes.
	var dropped = 0
	while dropped < transcript_events.size():
		var overlap = transcript_events.size() - dropped
		if overlap <= events.size() and transcript_events.slice(dropped) == events.slice(0, overlap):
			break
		dropped += 1
	for index in range(dropped):
		var obsolete: Control = transcript_nodes.pop_front()
		log_list.remove_child(obsolete)
		obsolete.queue_free()
	for index in range(transcript_nodes.size(), events.size()):
		transcript_nodes.append(append_transcript_entry(events[index]))
	transcript_events = events.duplicate(true)
	log_list.move_child(transcript_extras, -1)
	clear_children(transcript_extras)
	var preview=str(extension().get("reviewed_preview","")) if is_instance_valid(development_controller) else ""
	if not preview.is_empty():
		label(transcript_extras, "DM", 15, GOLD)
		label(transcript_extras, preview, 17, IVORY)
		if preview!=traced_preview:
			trace_display("Displayed DM preview",preview)
	traced_preview=preview
	transcript_extras.visible = transcript_extras.get_child_count() > 0
	log_scroll.set_deferred("scroll_vertical", 2147483647)
	PERF.record("transcript_update", started)

func transcript_role(event: Dictionary) -> String:
	match event.get("kind"):
		"campaign_created","mechanical_summary": return "System"
		"player_action": return "Player"
	return "DM"

func chat_for_clipboard() -> String:
	var lines: PackedStringArray=[]
	for event in transcript_events:
		lines.append(transcript_role(event)+" · Turn "+number(event.get("turn"))+"
"+event["text"])
	if is_instance_valid(transcript_extras):
		for item in transcript_extras.get_children():
			if item is Label:
				lines.append(item.text)
	return "

".join(lines)

func turn_log_for_clipboard() -> String:
	if is_instance_valid(development_controller) and development_controller.turn_trace!=null:
		return development_controller.turn_trace.export()
	return "1NFINITY D&D · Turn Log
Scope: no captured gameplay session is available in this workspace."

func trace_display(stage: String,value: Variant) -> void:
	if is_instance_valid(development_controller):
		development_controller.trace_stage("Godot","Player / GUI",stage,value)

func append_transcript_entry(event: Dictionary) -> VBoxContainer:
	var block = vbox(log_list, 6)
	var role = transcript_role(event)
	var entry = hbox(block,6)
	picture(entry,actor_portrait() if role=="Player" else glyph("diamond" if role=="System" else "initiative"),Vector2(30,30))
	var words = vbox(entry,2)
	one_line(words,role+"  ·  Turn "+number(event.get("turn")),17,GOLD)
	var prose = str(event.get("text","")).replace("\r\n","\n")
	if event.get("kind")=="narration":
		while prose.contains("\n\n"):
			prose=prose.replace("\n\n","\n")
	var event_label=label(words,prose,17,IVORY)
	trace_display("Displayed transcript entry",{"speaker":role,"turn":event.get("turn"),"text":event_label.text})
	event_label.add_theme_constant_override("line_spacing",0)
	var divider = HSeparator.new()
	block.add_child(divider)
	return block

func dice_tool(target: String) -> void:
	match target:
		"Log": log_scroll.set_deferred("scroll_vertical",2147483647)
		"Rules": show_tab("Rules")
		"Clear":
			last_roll = {}
			dice_result.text = "Result: —"
			dice_result.tooltip_text = ""

func show_gameplay_status() -> void:
	var state=extension()
	var details=str(state.get("status_text",""))
	if not details.is_empty():
		trace_display("Gameplay status",details)
	var player_roll: Dictionary = state.get("pending_player_roll",{})
	if not player_roll.is_empty():
		show_status("Waiting for your "+player_roll["label"]+".")
	elif state.get("provider_retry_available",false):
		show_status("Gemini is unavailable. Try again.")
	else:
		show_status("Use Turn to retry." if state.get("phase")=="retryable" else "")

func show_status(message: String) -> void:
	if is_instance_valid(status):
		if status.text!=message:
			trace_display("Displayed status",message)
		status.text = message
		status.tooltip_text = message

func can_intent(kind: String) -> bool:
	if is_instance_valid(development_controller):
		if pending or not data_error.is_empty() or not local_pending_id.is_empty() or not intents.outstanding_id.is_empty():
			return false
		if kind=="chat":
			return extension().get("phase")=="idle" or extension().get("can_queue",false)
		return extension().get("phase")=="idle" and kind in extension().get("supported_intents",[])
	return not pending and data_error.is_empty() and intents.available(kind)

func intent_reason(kind: String) -> String:
	if not data_error.is_empty():
		return data_error
	if pending:
		return "Wait for the campaign opening to finish."
	if is_instance_valid(development_controller):
		if not local_pending_id.is_empty() or not intents.outstanding_id.is_empty():
			return "Previous delivery needs confirmation. Use Turn → Retry / recover current request."
		var ext = extension()
		if ext.get("queue_wait",false):
			return "An action is saved in the queue. Open Turn to resume it or return it to the draft."
		if not str(ext.get("queued_text","")).is_empty():
			return "One action is already queued. Open Turn to manage it."
		if ext.get("phase") in ["retryable","awaiting_decision","blocked"]:
			return str(ext.get("status_text","Current turn needs recovery."))+" Open Turn for recovery options."
		if ext.get("phase")=="busy":
			return "The current turn is still processing."
	return intents.reason(kind)

func track_intent(control: Button,kind: String,local_allowed: bool = true,local_reason: String = "") -> void:
	# A selection may change Equip to Swap, or change cast availability.
	# Replace its previous binding rather than leave a stale enabled button.
	for i in range(intent_buttons.size()-1,-1,-1):
		var previous = intent_buttons[i]["button"]
		if not is_instance_valid(previous) or previous==control:
			intent_buttons.remove_at(i)
	intent_buttons.append({"button":control,"kind":kind,"allowed":local_allowed,"reason":local_reason})
	control.disabled = not local_allowed or not can_intent(kind)
	control.tooltip_text = local_reason if not local_allowed else intent_reason(kind)

func intent_button(parent: Node,caption: String,kind: String,args: Dictionary,local_allowed: bool = true,local_reason: String = "") -> Button:
	var b = button(parent,caption,func(): request_intent(kind,args),15)
	track_intent(b,kind,local_allowed,local_reason)
	return b

func popup_status(parent: Node) -> void:
	var note = label(parent,"Controller not connected — inspection only." if not intents.handler.is_valid() else "Intents are resolved by the controller; no optimistic updates.",14,GOLD)
	popup_status_labels.append(note)

func refresh_intent_controls() -> void:
	sync_combat_art.call_deferred()
	sync_encounter_review.call_deferred()
	var live: Array = []
	for binding in intent_buttons:
		var control = binding["button"]
		if is_instance_valid(control) and not control.is_queued_for_deletion():
			control.disabled = not binding["allowed"] or not can_intent(binding["kind"])
			control.tooltip_text = binding["reason"] if not binding["allowed"] else intent_reason(binding["kind"])
			live.append(binding)
	intent_buttons = live
	if is_instance_valid(provider_retry_button):
		provider_retry_button.visible = is_instance_valid(development_controller) and extension().get("provider_retry_available",false)
	if is_instance_valid(composer):
		composer.editable = is_instance_valid(development_controller) or can_intent("chat")
		composer.placeholder_text = "Type your action here…" if composer.editable else "Type your action here… (controller unavailable)"
	if is_instance_valid(send_button):
		send_button.disabled = not can_intent("chat")
		send_button.text="Queue" if is_instance_valid(development_controller) and extension().get("can_queue",false) else "Send"
		send_button.tooltip_text = "Enter to send · Shift+Enter for a new line" if can_intent("chat") else intent_reason("chat")

const COMBAT_ART = preload("res://themes/combat_outcomes/active_combat.png")
const LINEUP_ART = preload("res://themes/combat_outcomes/fight_lineup.png")
const ART_LAYOUT = preload("res://gameplay/outcome_art.gd")

func combat_art_region(region: Vector4) -> VBoxContainer:
	var panel=PanelContainer.new()
	var texture=AtlasTexture.new()
	texture.atlas=COMBAT_ART
	texture.region=Rect2(575,595,565,141)
	texture.filter_clip=true
	var style=StyleBoxTexture.new()
	style.texture=texture
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		style.set_content_margin(side,10)
	panel.add_theme_stylebox_override("panel",style)
	combat_art_stage.place(panel,region)
	return vbox(panel,7)

func move_to_combat_art(control: Control, parent: Control) -> void:
	combat_art_parents[control]={"parent":control.get_parent(),"index":control.get_index()}
	control.reparent(parent,false)

func sync_combat_art() -> void:
	if not is_inside_tree() or not is_instance_valid(composer):
		return
	var battle: Dictionary=view.get("combat_presentation",{})
	if not battle.get("active",false):
		if is_instance_valid(combat_art_overlay):
			var controls=combat_art_parents.keys()
			controls.reverse()
			for control in controls:
				if is_instance_valid(control) and is_instance_valid(combat_art_parents[control]["parent"]):
					var original=combat_art_parents[control]
					control.reparent(original["parent"],false)
					original["parent"].move_child(control,mini(original["index"],original["parent"].get_child_count()-1))
			combat_art_parents.clear()
			combat_art_overlay.hide()
			combat_art_overlay.queue_free()
			combat_art_overlay=null
		combat_panel_key=[]
		return
	if not is_instance_valid(combat_art_overlay):
		build_combat_art()
	refresh_combat_art(battle)

func build_combat_art() -> void:
	combat_art_overlay=CanvasLayer.new()
	combat_art_overlay.layer=10
	add_child(combat_art_overlay)
	var root=Control.new()
	root.theme=theme
	combat_art_overlay.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var backdrop=ColorRect.new()
	backdrop.color=Color("#090e12")
	root.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	combat_art_stage=ART_LAYOUT.mount(root,COMBAT_ART)
	var campaign_controls=hbox(combat_art_region(Vector4(0.013,0.014,0.354,0.067)),8)
	move_to_combat_art(menu_button,campaign_controls)
	one_line(campaign_controls,str(campaign.get("title","Campaign")),22,GOLD)
	combat_art_location=one_line(combat_art_region(Vector4(0.704,0.013,0.985,0.067)),"",22,GOLD)
	combat_art_location.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	combat_art_status=combat_art_region(Vector4(0.010,0.099,0.263,0.373))
	var tools=combat_art_region(Vector4(0.010,0.380,0.263,0.978))
	var tabs=hbox(tools,4)
	for tab in [["Items","Inventory"],["Spells","Spells"],["Skills","Skills"],["Actions","Rules"]]:
		var key: String=tab[1]
		button(tabs,tab[0],func(): show_tab(key),22)
	move_to_combat_art(tab_scroll,tools)
	var narrative=combat_art_region(Vector4(0.288,0.223,0.720,0.802))
	combat_panel=vbox(narrative,4)
	move_to_combat_art(log_scroll,narrative)
	var actions=combat_art_region(Vector4(0.287,0.810,0.719,0.978))
	move_to_combat_art(composer,actions)
	var footer=hbox(actions,5)
	move_to_combat_art(status,footer)
	move_to_combat_art(provider_retry_button,footer)
	move_to_combat_art(send_button,footer)
	var encounter=combat_art_region(Vector4(0.746,0.165,0.983,0.574))
	combat_art_party=vbox(scroll(encounter,80),7)
	combat_art_roll=combat_art_region(Vector4(0.746,0.657,0.983,0.974))
	show_tab("Spells" if not actor.get("spellcasting",{}).is_empty() else "Inventory")

func refresh_combat_art(battle: Dictionary) -> void:
	var own_turn: bool=battle.get("active_actor_id")==actor.get("id")
	var ready: bool=extension().get("phase")=="idle"
	var player_roll: Dictionary = extension().get("pending_player_roll",{})
	var key=[battle,ready,actor.get("combat"),actor.get("spellcasting"),actor.get("coins"),player_roll]
	if combat_panel_key==key:
		return
	combat_panel_key=key.duplicate(true)
	combat_art_location.text=str(view.get("location",{}).get("name",""))+" · Round "+str(int(battle.get("round",0)))
	clear_children(combat_art_status)
	var hero=hbox(combat_art_status,12)
	picture(hero,actor_portrait(),Vector2(164,194))
	var stats=vbox(hero,5)
	one_line(stats,str(actor.get("name","You")),32,GOLD)
	one_line(stats,title_for("classes",actor.get("class_id"))+" · Level "+number(actor.get("level")),23,GOLD)
	var health: Dictionary=actor.get("combat",{})
	one_line(stats,"HP "+number(health.get("hp_current"))+" / "+number(health.get("hp_max")),23,IVORY)
	combat_health_bar(stats,health.get("hp_current"),health.get("hp_max"))
	label(stats,purse_text(),18,GOLD)
	var slots: Dictionary=actor.get("spellcasting",{}).get("slots",{})
	var amounts: PackedStringArray=[]
	for level in slots:
		var slot: Dictionary=slots[level]
		if slot.get("maximum",0)>0:
			amounts.append("L"+str(level)+": "+DISPLAY.remaining_text(slot.get("maximum"),slot.get("spent")))
	if not amounts.is_empty():
		one_line(stats,"Spell slots",19,IVORY)
		one_line(stats,"  ".join(amounts),17)
	clear_children(combat_panel)
	var header=hbox(combat_panel,8)
	var order: Array=battle.get("order",[])
	var current=order.filter(func(row): return row["id"]==battle.get("active_actor_id"))
	one_line(header,"Rolling initiative…" if current.is_empty() else ("Your turn" if own_turn else str(current[0]["name"])+"’s turn"),23,GOLD)
	var end_turn=button(header,"End Turn",func():
		var result=development_controller.end_player_combat_turn()
		if not result.get("ok",false):
			show_status(str(result.get("error","Turn could not be ended."))),20)
	end_turn.name="EndCombatTurn"
	end_turn.disabled=not (own_turn and ready and is_instance_valid(development_controller) and development_controller.has_method("end_player_combat_turn"))
	if not player_roll.is_empty() and is_instance_valid(development_controller):
		var roll_button = button(combat_panel,"Roll "+player_roll["label"],func():
			var result=development_controller.confirm_player_roll(player_roll["request_id"])
			if not result.get("ok",false):
				show_status(str(result.get("error","Roll unavailable."))),20)
		roll_button.name="ConfirmCombatRoll"
	var chips: PackedStringArray=[]
	for row in order:
		chips.append(str(row["name"])+": "+number(row["initiative"]))
	label(combat_panel,"Initiative · "+"   ".join(chips),19)
	clear_children(combat_art_party)
	for entry in order:
		if entry["id"]==actor.get("id"):
			continue
		var card=hbox(frame(combat_art_party,1.0,false,entry["id"]==battle.get("active_actor_id"),8),10)
		picture(card,PORTRAIT.texture_for(entry.get("portrait","")),Vector2(100,106))
		var details=vbox(card,4)
		one_line(details,entry["name"],27,GOLD)
		var hp=entry.get("hp")
		var maximum=entry.get("hp_max")
		var side="Ally" if entry["ally"] else "Opponent"
		if hp!=null:
			side+=" · HP "+number(hp)+(" / "+number(maximum) if maximum!=null else "")
		one_line(details,side,19,IVORY)
		combat_health_bar(details,hp,maximum)
	clear_children(combat_art_roll)
	var roll: Dictionary=battle.get("latest_roll",{})
	if roll.is_empty() and not order.is_empty():
		roll={"label":"Initiative · "+str(order[0]["name"]),"total":order[0]["initiative"]}
	one_line(combat_art_roll,roll.get("label","Waiting for a combat roll"),25,GOLD)
	if roll.has("total"):
		label(combat_art_roll,number(roll["total"]),62,GOLD,true)
	if roll.has("target_ac"):
		label(combat_art_roll,"Target AC "+number(roll["target_ac"]),22)
		label(combat_art_roll,"Hit" if roll.get("hit",false) else "Miss",23,Color("#75de90") if roll.get("hit",false) else IVORY)
	if roll.has("success"):
		label(combat_art_roll,"Success" if roll["success"] else "Failure",23,Color("#75de90") if roll["success"] else IVORY)
	if roll.has("damage"):
		label(combat_art_roll,number(roll["damage"])+" damage",23)

func combat_health_bar(parent: Node, hp: Variant, maximum: Variant) -> void:
	if hp==null or maximum==null:
		return
	var bar=ProgressBar.new()
	bar.show_percentage=false
	bar.custom_minimum_size.y=17
	bar.max_value=maxf(1.0,float(maximum))
	bar.value=float(hp)
	var fill=StyleBoxFlat.new()
	fill.bg_color=Color("#b23130")
	fill.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("fill",fill)
	parent.add_child(bar)

func sync_encounter_review() -> void:
	if not is_inside_tree() or not is_instance_valid(development_controller) or not development_controller.has_method("resolve_encounter_review"):
		return
	var review: Dictionary=extension().get("encounter_review",{}).duplicate(true)
	var id: String=review.get("id","")
	if is_instance_valid(encounter_review_dialog):
		if id==encounter_review_id:
			return
		encounter_review_dialog.hide()
		encounter_review_dialog.queue_free()
		encounter_review_dialog=null
	if id.is_empty():
		return
	encounter_review_id=id
	encounter_review_dialog=CanvasLayer.new()
	encounter_review_dialog.layer=20
	add_child(encounter_review_dialog)
	var screen=Control.new()
	screen.theme=theme
	encounter_review_dialog.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var surround=ColorRect.new()
	surround.color=Color("#100c09")
	screen.add_child(surround)
	surround.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var stage=ART_LAYOUT.mount(screen,LINEUP_ART)
	var ally_list=lineup_roster(stage,"AllyRoster",Rect2(221,320,581,317),Color("#101a22"))
	var enemy_list=lineup_roster(stage,"EnemyRoster",Rect2(875,320,587,317),Color("#201413"))
	var ally_picker=lineup_picker(stage,"AddAlly",Rect2(313,649,407,69))
	var enemy_picker=lineup_picker(stage,"AddEnemy",Rect2(974,649,408,69))
	var feedback=Label.new()
	feedback.add_theme_font_size_override("font_size",24)
	feedback.add_theme_color_override("font_color",GOLD)
	feedback.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	feedback.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	feedback.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var feedback_style=StyleBoxFlat.new()
	feedback_style.bg_color=Color("#171210")
	feedback.add_theme_stylebox_override("normal",feedback_style)
	stage.place(feedback,lineup_region(Rect2(509,757,658,45)))
	feedback.hide()
	var sides: Dictionary={}
	for actor_key in review["participants"]:
		if actor_key!=actor.get("id"):
			sides[actor_key]="ally" if actor_key in review["allies"] else "enemy"
	var confirm=stage.action("Confirm & Roll Initiative",lineup_region(Rect2(803,814,503,80)),func():
		var result=development_controller.resolve_encounter_review(id,sides)
		if result.get("ok",false):
			encounter_review_dialog.hide()
		else:
			feedback.text=str(result.get("error","Lineup could not be saved."))
			feedback.show())
	confirm.name="ConfirmLineup"
	stage.action("Back to Adventure",lineup_region(Rect2(376,814,393,80)),func():
		var result=development_controller.resolve_encounter_review(id,{},true)
		if result.get("ok",false):
			encounter_review_dialog.hide()
		else:
			feedback.text=str(result.get("error","Lineup could not be cancelled."))
			feedback.show())
	var change=func(actor_key: String, side: String):
		if side.is_empty():
			sides.erase(actor_key)
		else:
			sides[actor_key]=side
		render_lineup_side(ally_list,ally_picker,review,sides,"ally")
		render_lineup_side(enemy_list,enemy_picker,review,sides,"enemy")
		confirm.disabled=not "enemy" in sides.values()
		feedback.hide()
	for pair in [[ally_list,"ally"],[enemy_list,"enemy"]]:
		pair[0].set_meta("lineup_change",change)
	ally_picker.item_selected.connect(func(index): change.call(str(ally_picker.get_item_metadata(index)),"ally"))
	enemy_picker.item_selected.connect(func(index): change.call(str(enemy_picker.get_item_metadata(index)),"enemy"))
	for side in ["ally","enemy"]:
		var roll_new=button(stage.surface,"Roll New",func():
			var result=development_controller.roll_new_encounter_actor(id)
			if not result.get("ok",false):
				feedback.text=str(result.get("error","A new combatant could not be rolled."))
				feedback.show()
				return
			review["actors"].append(result["actor"])
			change.call(result["actor"]["id"],side),19)
		roll_new.name="RollNewAlly" if side=="ally" else "RollNewEnemy"
		roll_new.position=Vector2(724 if side=="ally" else 1386,669)
		roll_new.size=Vector2(81,34)
	render_lineup_side(ally_list,ally_picker,review,sides,"ally")
	render_lineup_side(enemy_list,enemy_picker,review,sides,"enemy")
	confirm.disabled=not "enemy" in sides.values()

# These regions are measured on the original 1672 × 941 artwork.
func lineup_region(rect: Rect2) -> Vector4:
	var extent=Vector2(LINEUP_ART.get_size())
	return Vector4(rect.position.x/extent.x,rect.position.y/extent.y,rect.end.x/extent.x,rect.end.y/extent.y)

func lineup_roster(stage: Control, roster_name: String, region: Rect2, color: Color) -> VBoxContainer:
	var scroller=ScrollContainer.new()
	scroller.name=roster_name
	scroller.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var fill=StyleBoxFlat.new()
	fill.bg_color=color
	scroller.add_theme_stylebox_override("panel",fill)
	stage.place(scroller,lineup_region(region))
	return vbox(scroller,5)

func lineup_picker(stage: Control, key: String, region: Rect2) -> OptionButton:
	var picker=OptionButton.new()
	picker.name=key
	picker.tooltip_text="Add Participant"
	picker.alignment=HORIZONTAL_ALIGNMENT_CENTER
	picker.add_theme_icon_override("arrow",ImageTexture.create_from_image(Image.create_empty(1,1,false,Image.FORMAT_RGBA8)))
	for state in ["font_color","font_hover_color","font_focus_color","font_pressed_color","font_disabled_color","font_outline_color"]:
		picker.add_theme_color_override(state,Color.TRANSPARENT)
	for state in ["normal","hover","pressed","focus","disabled"]:
		var style=StyleBoxFlat.new()
		style.bg_color=Color.TRANSPARENT if state=="normal" else (Color(0,0,0,0.52) if state=="disabled" else Color(1,0.77,0.36,0.14))
		if state=="focus":
			style.border_color=GOLD
			style.set_border_width_all(3)
		picker.add_theme_stylebox_override(state,style)
	stage.place(picker,lineup_region(region))
	return picker

func render_lineup_side(list: VBoxContainer, picker: OptionButton, review: Dictionary, sides: Dictionary, side: String) -> void:
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	if side=="ally":
		var player_card=lineup_row(list,review["player"],"You · "+title_for("classes",actor.get("class_id")),actor_portrait())
		var emblem=AtlasTexture.new()
		emblem.atlas=LINEUP_ART
		emblem.region=Rect2(728,348,43,48)
		var locked=picture(player_card,emblem,Vector2(49,53))
		locked.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		locked.tooltip_text="The player stays on Your Side."
		locked.mouse_filter=Control.MOUSE_FILTER_PASS
	picker.clear()
	picker.add_item("+ Add Participant")
	picker.set_item_disabled(0,true)
	for row in review["actors"]:
		var actor_key: String=row["id"]
		if sides.get(actor_key)==side:
			var card=lineup_row(list,row["name"],row["role"],PORTRAIT.texture_for(str(row.get("portrait",""))))
			var remove=button(card,"−",list.get_meta("lineup_change").bind(actor_key,""),32)
			remove.size_flags_vertical=Control.SIZE_SHRINK_CENTER
			var red_style=StyleBoxFlat.new()
			red_style.bg_color=Color("#4d190e")
			red_style.border_color=Color("#e7b762")
			red_style.set_border_width_all(2)
			red_style.set_corner_radius_all(8)
			remove.add_theme_stylebox_override("normal",red_style)
			remove.tooltip_text="Remove "+str(row["name"])
			remove.set_meta("actor_id",actor_key)
			remove.custom_minimum_size.x=52
			remove.size_flags_horizontal=Control.SIZE_SHRINK_END
		else:
			picker.add_item(row["name"])
			picker.set_item_metadata(picker.item_count-1,actor_key)
	picker.select(0)
	picker.disabled=picker.item_count==1

func lineup_row(parent: VBoxContainer, title: String, role: String, portrait: Texture2D) -> HBoxContainer:
	var card_panel=PanelContainer.new()
	var style=StyleBoxFlat.new()
	style.bg_color=Color("#141517")
	style.border_color=Color("#74502d")
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left=22
	style.content_margin_right=20
	style.content_margin_top=0
	style.content_margin_bottom=0
	card_panel.add_theme_stylebox_override("panel",style)
	parent.add_child(card_panel)
	var card=hbox(card_panel,21)
	picture(card,portrait,Vector2(135,100))
	var names=vbox(card,0)
	names.alignment=BoxContainer.ALIGNMENT_CENTER
	one_line(names,title,34,IVORY)
	one_line(names,role,26,GOLD)
	return card

func request_intent(kind: String,args: Dictionary) -> Dictionary:
	var reply: Dictionary
	if is_instance_valid(development_controller):
		reply=dev_submit(kind,args,"1") if can_intent(kind) else {"ok":false,"message":intent_reason(kind)}
	else:
		reply = intents.request(kind,args) if can_intent(kind) else {"ok":false,"message":intent_reason(kind)}
	var message = str(reply.get("message","Request unavailable."))
	if kind!="chat":
		show_status(message)
	var live: Array = []
	for note in popup_status_labels:
		if is_instance_valid(note) and not note.is_queued_for_deletion():
			note.text = message
			live.append(note)
	popup_status_labels = live
	refresh_intent_controls()
	return reply

func submit_chat() -> void:
	if not is_instance_valid(composer):
		return
	if is_instance_valid(development_controller) and not can_intent("chat"):
		show_status(intent_reason("chat"))
		var ext = extension()
		if not local_pending_id.is_empty() or ext.get("queue_wait",false) or ext.get("phase") in ["retryable","awaiting_decision","blocked"]:
			show_processing()
		return
	if composer.text.length()>CHAT_LIMIT:
		show_status("Input exceeds "+str(CHAT_LIMIT)+" characters. Your draft is unchanged.")
		return
	var sent=request_intent("chat",{"text":composer.text})
	if is_instance_valid(development_controller):
		if sent.get("ok",false):
			composer.clear() # Exact original text already persisted in journal.
		return
	if not intents.outstanding_id.is_empty():
		last_chat_request_id = intents.outstanding_id
	# Preserve original text until matching committed settlement.

func show_turn_controls() -> void:
	if is_instance_valid(development_controller):
		show_processing()
		return
	var popup = popup_base("Turn status")
	var col = vbox(popup,6)
	col.custom_minimum_size.x = 470
	label(col,str(intents.interaction.get("status_text","Turn controller not connected.")),18,GOLD)
	label(col,"Retry uses the same active turn. A committed receipt is never rolled again.",15)
	var active_id = intents.interaction.get("active_turn_id")
	intent_button(col,"Retry active turn","retry",{"turn_id":active_id},active_id!=null,"No active turn recorded.")
	intent_button(col,"Cancel / reconcile active turn","cancel",{"turn_id":active_id},active_id!=null,"No active turn recorded.")
	popup_status(col)
	popup.popup_centered(Vector2i(510,250))

func roll_dice() -> void:
	last_roll = DICE.roll(int(dice_type.get_item_metadata(dice_type.selected)),int(dice_count.value))
	if last_roll.is_empty():
		return
	var values: PackedStringArray = []
	for die in last_roll["values"]:
		values.append(str(die))
	var text = "Total "+str(last_roll["total"])+"  ["+", ".join(values)+"]"
	var font = dice_result.get_theme_font("font")
	var text_width = font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,dice_result.get_theme_font_size("font_size")).x
	var needs_detail = values.size()>4 or text_width>dice_result.size.x
	dice_result.text = "Total "+str(last_roll["total"]) if needs_detail else text
	dice_result.tooltip_text = text
	if needs_detail:
		popup_text("Manual dice — "+str(last_roll["quantity"])+"d"+str(last_roll["sides"]),text)

func build_right(parent: VBoxContainer) -> void:
	var switcher = GridContainer.new()
	switcher.columns = 3
	switcher.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	switcher.add_theme_constant_override("h_separation",2)
	switcher.add_theme_constant_override("v_separation",2)
	parent.add_child(switcher)
	for name_value in TABS:
		var tab = name_value
		var b = button(switcher,tab,func(): show_tab(tab),15)
		b.custom_minimum_size.y = 26
		right_tabs[tab] = b
	var section = frame(parent,1.0,true,false,7)
	section.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
	tab_scroll = scroll(section,64)
	var party = frame(parent,1.0,true,false,7)
	party_body = party
	build_party(party_body)
	show_tab(current_tab if current_tab in TABS else "Inventory")

func build_rules() -> void:
	var references = right_content
	one_line(references,"✧  Quick References (5e)",19,GOLD)
	var grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation",3)
	grid.add_theme_constant_override("v_separation",3)
	references.add_child(grid)
	for item in [["Actions","rule-sections","initiative"],["Conditions","conditions","shield"],["Rules (SRD)","rule-sections","focus"],["Combat","rule-sections","armor"],["Spells","spells","wand"],["Equipment","equipment","pack"]]:
		var caption = str(item[0])
		var table = str(item[1])
		button(grid,caption,func(): show_reference_index(caption,table),14,str(item[2]))

func party_name(card: VBoxContainer, caption: String) -> void:
	var name_label = label(card,caption,14,GOLD,true)
	name_label.max_lines_visible = 2
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.tooltip_text = caption
	name_label.custom_minimum_size.y = ceilf(2*FONT.get_height(14)+name_label.get_theme_constant("line_spacing"))

func build_party(party: VBoxContainer) -> void:
	one_line(party,"✧  Party",20,GOLD)
	var cards = hbox(party,4)
	var card = frame(cards,1.0,false,true,3)
	var avatar = picture(card,actor_portrait(),Vector2(0,52))
	avatar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	party_name(card,str(actor.get("name","Unavailable")))
	one_line(card,"Lv "+number(actor.get("level")),13,IVORY,true)
	var c = actor.get("combat",{})
	var hp_strip = PanelContainer.new()
	var red = StyleBoxFlat.new()
	red.bg_color = Color("#801e24")
	red.border_color = GOLD
	red.set_border_width_all(1)
	red.set_corner_radius_all(3)
	hp_strip.add_theme_stylebox_override("panel",red)
	card.add_child(hp_strip)
	party_hp_value = one_line(hp_strip,number(c.get("hp_current"))+" / "+number(c.get("hp_max")),14,IVORY,true)
	var members: Array = intents.interaction.get("party_members",[])
	for i in range(3):
		var slot = frame(cards,1.0,false,false,3)
		if i<members.size():
			if i==2 and members.size()>3:
				picture(slot,EMPTY_PARTY,Vector2(0,52))
				button(slot,"+"+str(members.size()-2)+" party",show_party_roster,13)
			else:
				var member = members[i]
				var portrait = picture(slot,PORTRAIT.texture_for(str(member.get("portrait",""))),Vector2(0,52))
				portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				party_name(slot,str(member["name"]))
				one_line(slot,"Lv "+number(member.get("level")),13,IVORY,true)
				one_line(slot,number(member.get("hp_current"))+" / "+number(member.get("hp_max")),14,IVORY,true)
		else:
			var silhouette = picture(slot,EMPTY_PARTY,Vector2(0,52))
			silhouette.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var add_slot = button(slot,"+ Add",show_party_picker,14)
			var offered = false
			for candidate in intents.interaction.get("party_candidates",[]):
				if candidate.get("available",false):
					offered = true
			track_intent(add_slot,"party_add",offered,"No authoritative party candidate offered.")

func show_party_roster() -> void:
	var lines: PackedStringArray = [str(actor.get("name","Player"))]
	for member in intents.interaction.get("party_members",[]):
		lines.append(str(member["name"])+" · Level "+number(member.get("level"))+" · HP "+number(member.get("hp_current"))+" / "+number(member.get("hp_max")))
	popup_text("Party roster","\n".join(lines))

func show_party_picker() -> void:
	var popup = popup_base("Known party candidates")
	var col = vbox(popup,5)
	col.custom_minimum_size.x = 470
	var list = vbox(scroll(col,170),4)
	for candidate in intents.interaction.get("party_candidates",[]):
		var row = candidate
		intent_button(list,str(row["name"]),"party_add",{"member_actor_id":row["actor_id"]},row["available"],str(row["warning"]))
	if intents.interaction.get("party_candidates",[]).is_empty():
		label(list,"No disclosed eligible party candidate recorded.")
	label(col,"Adding a party member requires controller validation; no NPC or companion is created here.",15,GOLD)
	popup_status(col)
	popup.popup_centered(Vector2i(510,330))

func show_tab(tab: String) -> void:
	if not is_instance_valid(tab_scroll) or tab not in TABS:
		return
	var started = Time.get_ticks_usec()
	map_load_serial += 1
	deferred_map_load = Callable()
	if is_instance_valid(right_content):
		if current_tab == "Map":
			tab_scroll.remove_child(right_content)
			right_content.queue_free()
		else:
			right_content.hide()
			right_content.process_mode = Node.PROCESS_MODE_DISABLED
	current_tab = tab
	for key in right_tabs:
		right_tabs[key].add_theme_stylebox_override("normal",box_style(key==tab,4))
	tab_scroll.scroll_vertical = 0
	right_content = retained_tabs.get(tab)
	if is_instance_valid(right_content):
		right_content.process_mode = Node.PROCESS_MODE_INHERIT
		right_content.show()
		refresh_intent_controls()
		PERF.record("tab_cache_hit", started)
		return
	right_content = vbox(tab_scroll,4)
	right_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if tab != "Map":
		retained_tabs[tab] = right_content
	match tab:
		"Inventory": build_inventory()
		"Spells": build_spells()
		"Skills": build_skills()
		"Features": build_features()
		"Character": build_character_tab()
		"Quest Log": build_quest_tab()
		"Map": build_map_tab()
		"Notes": build_notes()
		"Rules": build_rules()
	refresh_intent_controls()
	PERF.record("tab_build", started)

func build_character_tab() -> void:
	one_line(right_content,"Character sheet",20,GOLD)
	button(right_content,"Open full character sheet",show_character)
	button(right_content,"Rest & advancement",show_character_actions)
	var combat = actor.get("combat",{})
	for i in range(0,ABILITIES.size(),3):
		var row = hbox(right_content,3)
		for j in range(i,i+3):
			var key = ABILITIES[j]
			var cell = frame(row,1.0,false,false,3)
			one_line(cell,key.to_upper(),14,GOLD,true)
			one_line(cell,number(actor.get("ability_scores",{}).get(key)),20,IVORY,true)
			one_line(cell,"("+number(actor.get("ability_modifiers",{}).get(key),true)+")",14,IVORY,true)
	stat(right_content,"AC",number(combat.get("armor_class")),"shield")
	stat(right_content,"Speed",number(combat.get("speed_feet"))+" ft.","speed")
	stat(right_content,"Initiative",number(combat.get("initiative"),true),"initiative")
	stat(right_content,"Proficiency",number(actor.get("proficiency_bonus"),true))
	stat(right_content,"Passive Perception",number(combat.get("passive_perception")))
	var weight_label = label(right_content,"Weight: "+DISPLAY.load_text(actor),16)
	var missing = actor.get("weight_projection",{}).get("missing",[])
	if not missing.is_empty():
		weight_label.tooltip_text = "Unknown weight/amount: "+", ".join(missing)

func build_quest_tab() -> void:
	one_line(right_content,"Quest Log",20,GOLD)
	button(right_content,"Open quest journal",show_quests)
	var rows: Array = extension().get("public_quests",[]) if is_instance_valid(development_controller) else intents.interaction.get("public_quests",[])
	if rows.is_empty():
		label(right_content,"No disclosed quests in the available projection.",16)
	for quest in rows:
		label(right_content,str(quest.get("title","Quest"))+" · "+str(quest.get("status","")),17,GOLD)
		label(right_content,str(quest.get("description","")),16)

func build_map_tab() -> void:
	one_line(right_content,"Adventurer's Cartography",18,GOLD)
	button(right_content,"Expand campaign map",show_map)
	var canvas = MAP_CANVAS.new()
	canvas.custom_minimum_size = Vector2(0,230)
	canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_content.add_child(canvas)
	var tools = hbox(right_content,3)
	button(tools,"−",func(): canvas.zoom(0.8,canvas.size*0.5))
	button(tools,"+",func(): canvas.zoom(1.25,canvas.size*0.5))
	button(tools,"Fit",func(): canvas.fit())
	var caption = label(right_content,"Loading committed map…",14,GOLD)
	button(right_content,"Refresh map",func(): map_cache.clear(); show_tab("Map"))
	load_map_preview.call_deferred(canvas,caption,map_load_serial)

func load_map_preview(canvas: Control, caption: Label, serial: int) -> void:
	if not is_inside_tree() or serial!=map_load_serial:
		return
	await get_tree().process_frame
	if serial!=map_load_serial or not is_instance_valid(canvas) or not is_instance_valid(caption) or not is_inside_tree():
		return
	if not map_cache.is_empty():
		canvas.set_snapshot(map_cache,true)
		caption.text = "Committed player-visible map · drag to pan"
		return
	if map_page_pending:
		deferred_map_load = load_map_preview.bind(canvas, caption, serial)
		return
	var model = MAP_MODEL.new()
	model.start(str(campaign.get("id", "")))
	load_map_page(model, canvas, caption, serial, Time.get_ticks_usec())

func load_map_page(model: RefCounted, canvas: Control, caption: Label, serial: int, started: int) -> void:
	map_page_pending = true
	BACKGROUND_JOB.start(get_tree(), model.fetch_next, model, map_page_loaded.bind(model, weakref(canvas), weakref(caption), serial, started))

func map_page_loaded(result: String, model: RefCounted, canvas_ref: WeakRef, caption_ref: WeakRef, serial: int, started: int) -> void:
	map_page_pending = false
	var canvas = canvas_ref.get_ref()
	var caption = caption_ref.get_ref()
	if serial != map_load_serial or not is_inside_tree() or not is_instance_valid(canvas) or not is_instance_valid(caption):
		var next_load = deferred_map_load
		deferred_map_load = Callable()
		if next_load.is_valid():
			next_load.call_deferred()
		return
	deferred_map_load = Callable()
	if result == "more":
		load_map_page(model, canvas, caption, serial, started)
		return
	if result == "done":
		map_cache = model.data
		canvas.set_snapshot(map_cache, true)
		caption.text = "Committed player-visible map · drag to pan"
	else:
		caption.text = model.error
	PERF.record("map_preview_load", started)

func equipped(id: String) -> bool:
	if is_instance_valid(development_controller) and intents.interaction.is_empty():
		return extension().get("known_slot_assignments",[]).any(func(row): return row["instance_id"]==id)
	if not intents.interaction.is_empty():
		return id in intents.interaction["slot_assignments"].values()
	for item in items:
		if str(item.get("item_id",""))==id:
			return item.get("equipped")==true
	return false

# Atlas coordinates measured against the 1536 x 1024 owner artwork.
# Explicit representative cells only; never imply rarity or mechanical properties.
func loot_atlas_texture(key: String) -> Texture2D:
	var parts=key.split(":")
	if parts.size()!=3 or not parts[1].is_valid_int() or not parts[2].is_valid_int():
		return null
	var row=int(parts[1])
	var col=int(parts[2])
	var edges=[0,55,109,163,216,269,321,372,423,474,524,574,624,674,724,774,824,875,914]
	if row<0 or row>=18 or col<0 or col>=34:
		return null
	var texture=AtlasTexture.new()
	texture.atlas=preload("res://themes/loot/loot_atlas.jpeg")
	var x=184.0+col*38.65
	texture.region=Rect2((x+3)*1.024,(edges[row]+3)*1.024,32*1.024,(edges[row+1]-edges[row]-6)*1.024)
	texture.filter_clip=true
	return texture

func item_icon(id: String) -> String:
	var canonical = id.trim_prefix("magic:")
	var reference = PRESENTATION.item_icon_ref("equipment",canonical) if canonical==id else ""
	if reference.is_empty():
		reference=PRESENTATION.item_icon_ref("magic-items",canonical)
	if reference.begins_with("loot:") and loot_atlas_texture(reference)!=null:
		return reference
	var path="res://themes/loot/by_id/"+id.replace(":","_")+".png"
	if ResourceLoader.exists(path): return path
	if id=="shortsword": return "shortsword"
	if id=="backpack": return "backpack"
	var rec=cat.get_record("equipment",id)
	var key=id.to_lower()
	if str(rec.get("armor_category",""))=="Shield": return "shield"
	if rec.has("armor_category"): return "armor"
	if key in ["explorers-pack","priests-pack","scholars-pack","dungeoneers-pack","burglars-pack","entertainers-pack","diplomats-pack"]: return "pack"
	if key in ["robes","clothes-common","clothes-fine","clothes-travelers"]: return "robe"
	if "potion" in key: return "loot:10:0"
	if "scroll" in key: return "loot:11:0"
	if "wand" in key or "staff" in key or "rod-" in key: return "loot:2:0"
	if "bow" in key: return "loot:1:0"
	if "axe" in key: return "loot:0:15"
	if "sword" in key or "dagger" in key: return "loot:0:0"
	if "shield" in key: return "loot:4:0"
	if "helmet" in key or "helm-" in key: return "loot:5:0"
	if "gauntlet" in key or "gloves" in key: return "loot:6:0"
	if "boots" in key: return "loot:7:0"
	if "cloak" in key or "robe" in key: return "loot:8:0"
	if key.begins_with("ring-") or key.begins_with("magic:ring-") or "amulet" in key: return "loot:9:0"
	if "rations" in key: return "loot:16:0"
	if "lantern" in key: return "loot:17:0"
	if "gemstone" in key: return "loot:14:0"
	return ""

func build_inventory() -> void:
	inventory_cells.clear()
	var header_inset = MarginContainer.new()
	header_inset.add_theme_constant_override("margin_left",9)
	header_inset.add_theme_constant_override("margin_right",9)
	right_content.add_child(header_inset)
	var header = hbox(header_inset,3)
	one_line(header,"Backpack",20,GOLD)
	var filter = OptionButton.new()
	filter.add_item("All Items")
	filter.add_item("Equipped")
	filter.select(1 if equipped_only else 0)
	filter.custom_minimum_size.x = 100
	for state in ["normal","hover","pressed","focus"]:
		filter.add_theme_stylebox_override(state,box_style(state!="normal",6))
	header.add_child(filter)
	filter.item_selected.connect(func(i: int):
		equipped_only = i == 1
		var old_panel: Control = retained_tabs["Inventory"]
		retained_tabs.erase("Inventory")
		tab_scroll.remove_child(old_panel)
		old_panel.queue_free()
		right_content = null
		show_tab("Inventory")
	)
	var sc = scroll(right_content,136)
	var item_list = VBoxContainer.new()
	item_list.add_theme_constant_override("separation",3)
	item_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(item_list)
	var shown: Array = []
	for item in display_items():
		var id = item_key(item)
		if equipped_only and not equipped(id):
			continue
		shown.append(item)
		var caption = item_name(item)+"  ×"+number(item.get("quantity"))+(" • E" if equipped(id) else "")
		var art_id = item_icon(item_definition(item))
		var cell = button(item_list,caption,func(): select_item(id),14,art_id)
		cell.custom_minimum_size = Vector2(0,32)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.alignment = HORIZONTAL_ALIGNMENT_LEFT
		cell.expand_icon = true
		cell.add_theme_constant_override("icon_max_width",26)
		cell.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		cell.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
		cell.tooltip_text = caption
		for state in ["hover","pressed","focus","disabled"]:
			var style = box_style(state!="disabled",4)
			style.set_content_margin(SIDE_LEFT,10)
			style.set_content_margin(SIDE_RIGHT,10)
			cell.add_theme_stylebox_override(state,style)
		inventory_cells[id] = cell
	var detail = frame(right_content,1.0,false,false,7)
	inventory_detail = RichTextLabel.new()
	inventory_detail.bbcode_enabled = false
	inventory_detail.custom_minimum_size.y = 108
	inventory_detail.scroll_active = true
	inventory_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inventory_detail.add_theme_font_size_override("normal_font_size",15)
	detail.add_child(inventory_detail)
	if not inventory_cells.has(selected_item):
		selected_item = item_key(shown[0]) if not shown.is_empty() else ""
	inventory_actions = hbox(detail,3)
	select_item(selected_item)

func select_item(id: String) -> void:
	selected_item = id
	for key in inventory_cells:
		var style = box_style(key==id,4)
		style.set_content_margin(SIDE_LEFT,10)
		style.set_content_margin(SIDE_RIGHT,10)
		inventory_cells[key].add_theme_stylebox_override("normal",style)
	if is_instance_valid(inventory_actions):
		for child in inventory_actions.get_children():
			inventory_actions.remove_child(child)
			child.queue_free()
	var item = display_item(id)
	if item.is_empty():
		inventory_detail.text = "No items in this view."
		return
	var definition = item_definition(item)
	var rec = cat.get_record("equipment",definition)
	var text: PackedStringArray = [item_name(item)+("  ·  Equipped" if equipped(id) else ""),"Quantity: "+number(item.get("quantity"))]
	if item.has("instance_id"):
		# C2 owns custom definitions, instance modifications and actual weight.
		text.append(item_description(item))
		var unit = item.get("unit_weight_lb")
		if DISPLAY.numeric(unit) and float(unit)>=0:
			text.append("Unit weight: "+DISPLAY.weight_number(unit)+" lb")
			text.append("Stack weight: "+DISPLAY.weight_number(float(unit)*int(item["quantity"]))+" lb")
		else:
			text.append("Unit weight: not recorded")
	elif rec.is_empty():
		text.append("Catalogue details unavailable.")
	else:
		for key in ["equipment_category","weapon_category","armor_category","armor_class","damage","properties","range"]:
			if rec.has(key):
				text.append(str(key).replace("_"," ").capitalize()+": "+readable(rec[key]))
		var unit = DISPLAY.unit_weight(cat,definition)
		text.append("Unit weight: "+DISPLAY.weight_number(unit)+" lb" if unit!=null else "Unit weight: not recorded")
		if unit!=null:
			text.append("Stack weight: "+DISPLAY.weight_number(float(unit)*int(item["quantity"]))+" lb")
		if rec.has("cost") and rec["cost"]!=null:
			var lot = int(DISPLAY.AMMO_LOTS.get(definition,1))
			text.append("Catalogue cost: "+readable(rec["cost"])+(" per "+str(lot) if lot>1 else ""))
	for key in ["charges","attunement_status","public_warning"]:
		if item.has(key):
			text.append(key.replace("_"," ").capitalize()+": "+readable(item[key]))
	inventory_detail.text = "\n".join(text)
	if is_instance_valid(inventory_actions):
		button(inventory_actions,"Equip",func(): equip_from_inventory(id),14)
		var use = button(inventory_actions,"Use",func(): item_quantity_popup(id,"item_use"),14)
		var drop = button(inventory_actions,"Drop",func(): item_quantity_popup(id,"item_drop"),14)
		# Open inspection even when unbound. The confirm button carries the gate.
		use.tooltip_text = "Inspect use intention · "+intent_reason("item_use")
		drop.tooltip_text = "Inspect drop intention · "+intent_reason("item_drop")
		button(inventory_actions,"More",func(): show_item_more(id),14)

func item_quantity_popup(id: String,kind: String) -> void:
	var item = display_item(id)
	if item.is_empty():
		return
	var popup = popup_base(("Use " if kind=="item_use" else "Drop ")+item_name(item))
	var col = vbox(popup,5)
	col.custom_minimum_size.x = 450
	label(col,item_description(item),15)
	var row = hbox(col,5)
	label(row,"Quantity (owned "+number(item.get("quantity"))+")")
	var quantity = SpinBox.new()
	quantity.min_value = 1
	quantity.max_value = maxi(1,int(item.get("quantity",1)))
	quantity.step = 1
	quantity.value = 1
	row.add_child(quantity)
	var target: OptionButton
	if kind=="item_use":
		if is_instance_valid(development_controller):
			target=target_picker(col)
			quantity.max_value=1
		else:
			label(col,"Target not selected. The controller may request an explicit target or other decision.",14,GOLD)
	var confirm = button(col,"Submit "+("use" if kind=="item_use" else "drop")+" intention",func():
		var args = {"instance_id":item.get("instance_id"),"quantity":int(quantity.value)}
		if kind=="item_use":
			args["target_id"] = selected_target(target)
		if kind=="item_use" and is_instance_valid(development_controller) and args["target_id"]==null:
			show_status("Select an explicit supported target.")
			return
		request_intent(kind,args)
	,16)
	var supported=item.has("instance_id")
	if kind=="item_use" and is_instance_valid(development_controller):
		supported=supported and item_definition(item) in ["magic:potion-of-healing-common","magic:potion-of-healing-greater","magic:potion-of-healing-superior","magic:potion-of-healing-supreme","rations-1-day"]
	track_intent(confirm,kind,supported,"Stable owned instance and supported effect required.")
	popup_status(col)
	popup.popup_centered(Vector2i(490,320))

func show_item_more(id: String) -> void:
	var item = display_item(id)
	if item.is_empty():
		return
	var popup = popup_base(item_name(item))
	var col = vbox(popup,5)
	col.custom_minimum_size.x = 530
	var detail = TextEdit.new()
	detail.editable = false
	detail.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	detail.custom_minimum_size.y = 200
	detail.text = item_description(item)
	col.add_child(detail)
	var assignment = str(item.get("attunement_status","unknown"))
	label(col,"Attunement: "+assignment.replace("_"," ").capitalize(),16,GOLD)
	var row = hbox(col,4)
	intent_button(row,"Attune","attune",{"instance_id":item.get("instance_id")},assignment=="unattuned","Attunement eligibility not recorded.")
	intent_button(row,"End attunement","unattune",{"instance_id":item.get("instance_id")},assignment=="attuned","No recorded attunement.")
	button(col,"Choose equipment slot",func(): popup.queue_free(); equip_from_inventory(id))
	popup_status(col)
	popup.popup_centered(Vector2i(570,370))

func readable(value: Variant) -> String:
	if value is Dictionary:
		if value.has("name"): return str(value["name"])
		var parts: PackedStringArray = []
		for key in value:
			if key not in ["index","url"]:
				parts.append(str(key).replace("_"," ").capitalize()+": "+readable(value[key]))
		return ", ".join(parts)
	if value is Array:
		var parts: PackedStringArray = []
		for entry in value: parts.append(readable(entry))
		return ", ".join(parts)
	return number(value)

func list_for_tab(caption: String) -> VBoxContainer:
	one_line(right_content,caption,20,GOLD)
	return vbox(right_content,3)

func reference_row(parent: Node, table: String, id: String, caption: String = "") -> void:
	button(parent,title_for(table,id) if caption.is_empty() else caption,func(): inspect(table,id),15)

func build_spells() -> void:
	var list = list_for_tab("Spellcasting")
	var sp = actor.get("spellcasting",{})
	if sp.get("save_dc")!=null or sp.get("attack_bonus")!=null:
		label(list,"Class Save DC "+number(sp.get("save_dc"))+"  ·  Attack "+number(sp.get("attack_bonus"),true),16,GOLD)
	var racial = DISPLAY.racial_spell_text(actor)
	if not racial.is_empty():
		label(list,racial,15,GOLD)
	var has_spells = false
	for level in sp.get("slots",{}):
		var slot = sp["slots"][level]
		if slot.get("maximum")!=0 or slot.get("spent")!=0:
			has_spells = true
			var slot_kind = " pact slots: " if sp.get("pact_magic",false) else " slots: "
			label(list,"Level "+str(level)+slot_kind+DISPLAY.remaining_text(slot.get("maximum"),slot.get("spent")),16)
	for group in [["cantrip_ids","Cantrips"],["racial_cantrip_ids","Racial cantrips"],["known_ids","Spellbook" if actor.get("class_id")=="wizard" else "Known spells"],["prepared_ids","Prepared spells"],["always_prepared_ids","Always prepared"]]:
		var ids = sp.get(group[0],[])
		if not ids.is_empty():
			has_spells = true
			label(list,str(group[1]),17,GOLD)
			for id in ids:
				var spell_id = str(id)
				button(list,title_for("spells",spell_id),func(): show_spell(spell_id),15)
	var additional: Array = []
	for opt in intents.interaction.get("preparation_options",[])+intents.interaction.get("spell_options",[]):
		var id = str(opt["spell_id"])
		if not intents.owns_spell(id) and not id in additional:
			additional.append(id)
	if not additional.is_empty():
		label(list,"Additional offered spell choices",17,GOLD)
		for id in additional:
			var spell_id = str(id)
			button(list,title_for("spells",spell_id),func(): show_spell(spell_id),15)
	if not has_spells and additional.is_empty():
		label(list,"No spells recorded.",16)

func show_spell(id: String) -> void:
	var popup = popup_base(title_for("spells",id))
	var col = vbox(popup,5)
	col.custom_minimum_size.x = 640
	var detail = TextEdit.new()
	detail.editable = false
	detail.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	detail.custom_minimum_size.y = 230
	detail.text = cat.describe("spells",id)
	col.add_child(detail)
	var sp = actor.get("spellcasting",{})
	var sources: PackedStringArray = []
	for group in [["cantrip_ids","Class cantrip"],["racial_cantrip_ids","Racial cantrip"],["known_ids","Known"],["prepared_ids","Prepared"],["always_prepared_ids","Always prepared"]]:
		if id in sp.get(group[0],[]):
			sources.append(group[1])
	label(col,"Recorded sources: "+(", ".join(sources) if not sources.is_empty() else "Preparation choice"),15,GOLD)
	var prep_row = hbox(col,4)
	for kind in ["spell_prepare","spell_unprepare"]:
		var offer = intents.preparation_option(id,kind)
		if is_instance_valid(development_controller):
			var prep_kind=kind
			var action=button(prep_row,"Prepare" if kind=="spell_prepare" else "Unprepare",func(): popup.queue_free(); show_preparation(prep_kind,id),15)
			action.disabled=not offer.get("available",false) or not can_choice(kind)
		else:
			intent_button(prep_row,"Prepare" if kind=="spell_prepare" else "Unprepare",kind,{"spell_id":id},offer.get("available",false),str(offer.get("warning","Preparation eligibility requires the handler.")))
	var cast_row = hbox(col,4)
	var cast_choices = OptionButton.new()
	cast_choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cast_row.add_child(cast_choices)
	var options: Array = []
	for opt in intents.interaction.get("spell_options",[]):
		if opt.get("spell_id")==id:
			options.append(opt)
			var text = str(opt["source"]).replace("_"," ").capitalize()+" · "+("Slotless" if opt["slot_level"]==0 else "Level "+str(opt["slot_level"]))
			cast_choices.add_item(text)
			cast_choices.set_item_disabled(cast_choices.item_count-1,not opt["available"])
	var target: OptionButton
	if is_instance_valid(development_controller):
		target=target_picker(col)
	var cast_note = label(col,"Select an explicit target; supported self healing only." if is_instance_valid(development_controller) else "Target is unselected; controller resolves or asks for required choices.",14,GOLD)
	var cast = button(cast_row,"Cast",func():
		var index = cast_choices.selected
		if index<0 or index>=options.size():
			return
		var opt = options[index]
		var target_id=selected_target(target)
		if is_instance_valid(development_controller) and target_id==null:
			show_status("Select the supported self target.")
			return
		request_intent("spell_cast",{"spell_id":id,"source":opt["source"],"slot_level":opt["slot_level"],"target_id":target_id})
		if not intents.outstanding_id.is_empty():
			popup.queue_free()
	,16)
	var update = func(index: int):
		if index<0 or index>=options.size():
			track_intent(cast,"spell_cast",false,"No authoritative cast options recorded.")
			cast_note.text = "No authoritative cast options recorded."
			return
		var opt = options[index]
		track_intent(cast,"spell_cast",opt["available"],str(opt["warning"]))
		cast_note.text = str(opt["warning"]) if not str(opt["warning"]).is_empty() else "Target unselected; controller may request explicit targeting."
	cast_choices.item_selected.connect(update)
	if options.is_empty():
		cast_choices.add_item("Cast options unavailable")
		cast_choices.disabled = true
		update.call(-1)
	else:
		var first = 0
		for i in range(options.size()):
			if options[i]["available"]:
				first = i
				break
		cast_choices.select(first)
		update.call(first)
	popup_status(col)
	popup.popup_centered(Vector2i(680,470))

func build_skills() -> void:
	var list = list_for_tab("Skills & Saving Throws")
	var skill_ids = actor.get("skills",{}).keys()
	skill_ids.sort()
	for raw_id in skill_ids:
		var id = str(raw_id)
		var skill = actor.get("skills",{}).get(id,{})
		if skill.is_empty():
			continue
		var marker = "✦ " if skill.get("expertise",false) else ("◆ " if skill.get("proficient",false) else "◇ ")
		button(list,marker+title_for("skills",id)+"   "+number(skill.get("modifier"),true),func(): show_check("skill_check",id),15)
	for key in ABILITIES:
		var marker = "◆ " if "saving-throw-"+key in actor.get("proficiency_ids",[]) else "◇ "
		var ability = key
		button(list,marker+key.to_upper()+" Save  "+number(actor.get("saving_throws",{}).get(key),true),func(): show_check("saving_throw",ability),15)
	label(list,"✦ Expertise · ◆ Proficient · ◇ Not proficient",13,GOLD)
	label(list,"Ability checks",17,GOLD)
	for key in ABILITIES:
		var ability = key
		button(list,key.to_upper()+"  "+number(actor.get("ability_modifiers",{}).get(key),true),func(): show_check("ability_check",ability),15)

func show_check(kind: String,id: String) -> void:
	var caption = title_for("skills",id) if kind=="skill_check" else id.to_upper()+(" saving throw" if kind=="saving_throw" else " ability check")
	var popup = popup_base(caption)
	var col = vbox(popup,6)
	col.custom_minimum_size.x = 480
	if kind=="skill_check":
		label(col,cat.describe("skills",id),15)
		label(col,"Recorded modifier: "+number(actor.get("skills",{}).get(id,{}).get("modifier"),true),16,GOLD)
	else:
		var data = actor.get("saving_throws",{}) if kind=="saving_throw" else actor.get("ability_modifiers",{})
		label(col,"Recorded modifier: "+number(data.get(id),true),16,GOLD)
	label(col,"Submit a check intention. The controller determines whether a roll is called for, the circumstances, DC and outcome. No local mechanical roll.",15)
	var args = {"skill_id":id} if kind=="skill_check" else {"ability":id}
	intent_button(col,"Request "+("saving throw" if kind=="saving_throw" else "check"),kind,args)
	popup_status(col)
	popup.popup_centered(Vector2i(520,300))

func build_features() -> void:
	var list = list_for_tab("Features & Resources")
	for group in [["traits","racial_trait_ids"],["features","class_feature_ids"]]:
		for id in actor.get(group[1],[]):
			reference_row(list,str(group[0]),str(id))
	var bg = actor.get("background_feature",{})
	if bg is Dictionary and not bg.is_empty():
		label(list,cat.human(bg),16)
	for key in actor.get("resources",{}):
		var resource = actor["resources"][key]
		var resource_id = str(key)
		button(list,resource_id.replace("_"," ").capitalize()+": "+DISPLAY.remaining_text(resource.get("max"),resource.get("spent")),func(): show_resource(resource_id),16)
	for id in actor.get("combat",{}).get("conditions",[]):
		reference_row(list,"conditions",str(id))
	button(list,"Rest & advancement",show_character_actions,16)

func show_resource(id: String) -> void:
	var resource = actor.get("resources",{}).get(id,{})
	if resource.is_empty():
		return
	var popup = popup_base(id.replace("_"," ").capitalize())
	var col = vbox(popup,5)
	col.custom_minimum_size.x = 430
	label(col,"Remaining: "+DISPLAY.remaining_text(resource.get("max"),resource.get("spent")),19,GOLD)
	var maximum = resource.get("max")
	var spent = resource.get("spent")
	var known = DISPLAY.nonnegative_integer(maximum) and DISPLAY.nonnegative_integer(spent) and float(spent)<=float(maximum)
	var remaining = int(maximum)-int(spent) if known else 0
	var quantity = SpinBox.new()
	quantity.min_value = 1
	quantity.max_value = maxi(1,remaining)
	quantity.value = 1
	col.add_child(quantity)
	var target: OptionButton
	if is_instance_valid(development_controller):
		target=target_picker(col)
	var use = button(col,"Request resource use",func():
		if is_instance_valid(development_controller):
			var chosen=selected_target(target)
			if chosen==null:
				show_status("Choose self explicitly.")
				return
			dev_submit("resource_use",{"resource_id":id,"quantity":int(quantity.value),"target_id":chosen},"2")
		else:
			request_intent("resource_use",{"resource_id":id,"quantity":int(quantity.value)})
	,16)
	track_intent(use,"resource_use",known and remaining>0 and (not is_instance_valid(development_controller) or id in ["second_wind","lay_on_hands"]),"No available supported resource quantity established.")
	label(col,"No manual counter adjustment; effects, timing and costs require resolution.",14,GOLD)
	popup_status(col)
	popup.popup_centered(Vector2i(470,250))

func show_character_actions() -> void:
	var popup = popup_base("Character actions")
	var col = vbox(popup,5)
	col.custom_minimum_size.x = 460
	label(col,"Rest, recovery and advancement",19,GOLD)
	if is_instance_valid(development_controller):
		button(col,"Short rest · choose hit dice",func(): popup.queue_free(); show_rest("short"))
		button(col,"Long rest · choose preparation",func(): popup.queue_free(); show_rest("long"))
	else:
		intent_button(col,"Request short rest","rest",{"rest_kind":"short"})
		intent_button(col,"Request long rest","rest",{"rest_kind":"long"})
	intent_button(col,"Review level-up eligibility","level_up",{})
	label(col,"The controller validates time, safety, resources, class features and advancement. No manual HP, spell slot, XP or coin changes.",15)
	popup_status(col)
	popup.popup_centered(Vector2i(500,300))

func build_notes() -> void:
	var list = list_for_tab("Established local facts")
	if is_instance_valid(development_controller):
		button(list,"World / campaign records",show_world_menu)
	var facts = view.get("location",{}).get("payload",{}).get("world_facts",[])
	if facts.is_empty():
		label(list,"No additional local facts committed.",16)
	for fact in facts:
		label(list,str(fact),16)
	for key in ["description","personality","ideal","bond","flaw","backstory","notes"]:
		var value = str(actor.get(key,""))
		if not value.is_empty():
			label(list,str(key).capitalize(),16,GOLD)
			label(list,value,16)

func popup_base(caption: String) -> AcceptDialog:
	var popup = AcceptDialog.new()
	popup.title = caption
	popup.get_ok_button().text = "Close"
	popup.confirmed.connect(popup.queue_free)
	popup.canceled.connect(popup.queue_free)
	add_child(popup)
	return popup

func popup_text(caption: String, content: String, portrait: Texture2D=null) -> void:
	var popup = popup_base(caption)
	var text = TextEdit.new()
	text.editable = false
	text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	text.text = content
	text.custom_minimum_size = Vector2(620,350)
	if portrait!=null:
		var row=hbox(popup,10)
		picture(row,portrait,Vector2(120,220))
		row.add_child(text)
	else:
		popup.add_child(text)
	popup.popup_centered(Vector2i(795,420) if portrait!=null else Vector2i(660,420))

func inspect(table: String, id: String) -> void:
	if not id.is_empty():
		popup_text(cat.title(table,id),cat.describe(table,id))

func show_reference_index(caption: String, table: String) -> void:
	var popup = popup_base(caption)
	var root = VBoxContainer.new()
	root.custom_minimum_size = Vector2(680,420)
	popup.add_child(root)
	var search = LineEdit.new()
	search.placeholder_text = "Search "+caption
	root.add_child(search)
	var row = hbox(root,5)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var list = ItemList.new()
	list.custom_minimum_size.x = 235
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(list)
	var detail = TextEdit.new()
	detail.editable = false
	detail.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(detail)
	var populate = func(query: String):
		list.clear()
		for rec in cat.rows(table):
			var name_value = str(rec.get("name",""))
			if not query.strip_edges().is_empty() and not name_value.to_lower().contains(query.to_lower()):
				continue
			list.add_item(name_value)
			list.set_item_metadata(list.item_count-1,str(rec.get("index","")))
		detail.text = "Select a reference entry." if list.item_count>0 else "No matching catalogue entries."
	search.text_changed.connect(populate)
	list.item_selected.connect(func(i: int): detail.text=cat.describe(table,str(list.get_item_metadata(i))))
	if caption in ["Actions","Combat"]:
		search.text = caption
		populate.call(caption)
		if list.item_count==0:
			search.text = ""
			populate.call("")
	else:
		populate.call("")
	popup.popup_centered(Vector2i(720,490))

func show_character() -> void:
	if actor.is_empty():
		popup_text("Character","Campaign character unavailable.")
		return
	if is_instance_valid(character_sheet_dialog) and not character_sheet_dialog.is_queued_for_deletion():
		if character_sheet_actor == actor:
			character_sheet_dialog.popup_centered(Vector2i(1040,610))
			return
		remove_child(character_sheet_dialog)
		character_sheet_dialog.queue_free()
	var popup = AcceptDialog.new()
	popup.title = "Campaign Character"
	popup.get_ok_button().text = "Close"
	popup.confirmed.connect(popup.hide)
	popup.canceled.connect(popup.hide)
	add_child(popup)
	character_sheet_dialog = popup
	character_sheet_actor = actor.duplicate(true)
	var col = vbox(popup,3)
	var sc = ScrollContainer.new()
	sc.custom_minimum_size = Vector2(1000,495)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	col.add_child(sc)
	var sheet = SHEET.new()
	sheet.configure(actor,func(caption: String,detail: String): popup_text(caption,detail),true)
	sheet.custom_minimum_size.x = 960
	sc.add_child(sheet)
	button(col,"Rest & advancement",func(): popup.hide(); show_character_actions())
	popup.popup_centered(Vector2i(1040,610))

func show_quests() -> void:
	var popup = popup_base("Quest Log")
	var col = vbox(popup,5)
	col.custom_minimum_size = Vector2(630,0)
	var rows: Array = []
	if is_instance_valid(development_controller):
		rows=extension().get("public_quests",[])
		label(col,"Disclosed campaign quests",19,GOLD)
	elif not intents.interaction.is_empty():
		rows = intents.interaction["public_quests"]
		label(col,"Disclosed campaign quests",19,GOLD)
	else:
		# The old gameplay_view includes raw quest payloads without a disclosure
		# proof. Do not render them. B4 already offers verified local public rows.
		var public_view = WORLD.new().public_context(str(campaign.get("id","")),[])
		if public_view.get("ok",false) and public_view.get("campaign_id")==campaign.get("id"):
			rows = public_view.get("local_quests",[])
			label(col,"Disclosed local quests · legacy read model (bounded current location)",17,GOLD)
		else:
			label(col,"Public quest projection unavailable. No private quest data displayed.",16,GOLD)
	var row_box = hbox(col,5)
	row_box.custom_minimum_size.y = 260
	var list = ItemList.new()
	list.custom_minimum_size.x = 250
	row_box.add_child(list)
	var detail = TextEdit.new()
	detail.editable = false
	detail.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_box.add_child(detail)
	var selection = {"id":""}
	var pursue = button(col,"Discuss / pursue selected quest",func():
		request_intent("quest_interact",{"quest_id":selection["id"]})
		if not intents.outstanding_id.is_empty():
			popup.queue_free()
	)
	track_intent(pursue,"quest_interact",false,"Select a disclosed quest.")
	var choose = func(index: int):
		var quest = rows[index]
		selection["id"] = str(quest["id"])
		detail.text = str(quest["title"])+"\n"+str(quest["status"]).capitalize()+"\n\n"+str(quest.get("description",""))+"\n\nSource event: "+number(quest.get("source_event_id"))
		track_intent(pursue,"quest_interact",not intents.interaction.is_empty(),"A current authoritative campaign quest view is required.")
	for quest in rows:
		list.add_item(str(quest["title"])+" · "+str(quest["status"]))
	list.item_selected.connect(choose)
	if rows.is_empty():
		detail.text = "No disclosed quests in the available projection."
	else:
		list.select(0)
		choose.call(0)
	if is_instance_valid(development_controller):
		button(col,"Selected quest history",func(): show_story_history(selection["id"]))
	label(col,"Quest intentions never mark a quest complete or invent a reward.",14,GOLD)
	popup_status(col)
	popup.popup_centered(Vector2i(670,430))

func map_intention(packet: Dictionary) -> Dictionary:
	var revision=int(extension().get("revision",intents.revision)) if is_instance_valid(development_controller) else intents.revision
	if not INTENTS.exact_keys(packet,["kind","campaign_id","expected_revision","destination_id"]) or packet.get("kind")!="travel_intention" or packet.get("campaign_id")!=intents.campaign_id or packet.get("expected_revision")!=revision:
		return {"ok":false,"message":"Map and campaign revisions differ. Refresh the authoritative workspace before travel."}
	if is_instance_valid(development_controller):
		for child in get_children():
			if child is Window and child.has_method("request_travel"):
				child.queue_free()
		show_travel.call_deferred(packet["destination_id"],revision)
		return {"ok":false,"locked":false,"message":"Choose a known route and pace; no movement submitted."}
	var result = request_intent("travel",{"destination_id":packet["destination_id"]})
	result["locked"] = not intents.outstanding_id.is_empty()
	return result

func show_map() -> void:
	var popup = MAP_WINDOW.new()
	# No live controller is passed by main. C4 must explicitly bind it.
	var handler = Callable(self,"map_intention") if can_intent("travel") else Callable()
	popup.configure(str(campaign.get("id","")),str(campaign.get("title","Campaign")),handler,int(extension().get("revision",intents.revision)) if is_instance_valid(development_controller) else intents.revision)
	add_child(popup)
	var extent = get_viewport().get_visible_rect().size
	popup.popup_centered(Vector2i(maxf(940,extent.x-36),maxf(610,extent.y-36)))

# C4 development-only interface. No production caller binds this Node.
func bind_development_controller(controller: Node) -> void:
	development_controller=controller

func extension() -> Dictionary:
	return view.get("interaction_extension",{})

func can_choice(kind: String) -> bool:
	return is_instance_valid(development_controller) and extension().get("phase")=="idle" and kind in extension().get("choice_tools",[]) and local_pending_id.is_empty()

func dev_submit(kind: String,args: Dictionary,version: String="2") -> Dictionary:
	if not is_instance_valid(development_controller) or not local_pending_id.is_empty() or (version=="2" and not can_choice(kind)):
		return {"ok":false,"message":"Controller or choice unavailable."}
	var rid=Crypto.new().generate_random_bytes(16).hex_encode()
	var packet={"schema_version":version,"campaign_id":campaign["id"],"actor_id":actor["id"],"expected_revision":extension().get("revision"),"request_id":rid,"kind":kind,"args":args.duplicate(true)}
	local_pending_id=rid
	local_pending_text=str(args.get("text",""))
	var reply=development_controller.submit(packet)
	if not reply is Dictionary or reply.get("request_id")!=rid or not reply.get("ok") is bool:
		show_status("Delivery unconfirmed. Recover in Turn / Retry.")
		return {"ok":false,"message":"Delivery unconfirmed."}
	if not reply["ok"]:
		local_pending_id=""
		local_pending_text=""
	if kind!="chat":
		show_status(reply["message"])
	refresh_intent_controls()
	return reply

func target_picker(parent: Node) -> OptionButton:
	label(parent,"Target",15,GOLD)
	var target=OptionButton.new()
	target.add_item("Choose target…")
	target.set_item_metadata(0,null)
	target.add_item(str(actor.get("name","Character"))+" (self)")
	target.set_item_metadata(1,actor["id"])
	for individual in extension().get("public_actors",[]):
		target.add_item(str(individual["name"])+" — other-target effects unsupported")
		target.set_item_disabled(target.item_count-1,true)
	target.select(0)
	parent.add_child(target)
	return target

func selected_target(target: OptionButton) -> Variant:
	return target.get_item_metadata(target.selected) if is_instance_valid(target) and target.selected>=0 else null

func retry_current_turn() -> void:
	if not is_instance_valid(development_controller):
		return
	if not local_pending_id.is_empty():
		var found=development_controller.request_status(local_pending_id)
		if found.get("ok",false):
			local_pending_id=""
			local_pending_text=""
			development_controller.refresh()
	else:
		var result=development_controller.retry()
		if not result.get("ok",false):
			show_status(str(result.get("error","Retry unavailable.")))

func show_processing() -> void:
	var existing = get_node_or_null("TurnProcessing")
	if is_instance_valid(existing) and not existing.is_queued_for_deletion():
		return
	var popup=popup_base("Turn and processing")
	popup.name="TurnProcessing"
	var col=vbox(popup,6)
	col.custom_minimum_size.x=530
	label(col,str(extension().get("status_text","Controller ready.")),18,GOLD)
	label(col,"Committed effects remain saved. Pending prose and deferred work are separate.",15)
	var queued=str(extension().get("queued_text",""))
	if not queued.is_empty():
		label(col,"Saved next action: "+queued,16,GOLD)
		var resume=button(col,"Resume queued action when settled",func():
			var result=development_controller.resume_queue()
			if not result.get("ok",false): show_status(str(result.get("error","Queue unavailable.")))
			popup.queue_free()
		)
		resume.disabled=not extension().get("queue_wait",false)
		button(col,"Return queued text to draft",func():
			var result=development_controller.discard_queue()
			if result.get("ok",false):
				composer.text=queued
			popup.queue_free()
		)
	var last=extension().get("last_terminal",{})
	if last.get("status") in ["rejected","cancelled"] and not str(last.get("text","")).is_empty():
		button(col,"Restore last unresolved text",func(): composer.text=last["text"]; popup.queue_free())
	button(col,"Retry / recover current request",func():
		retry_current_turn()
		popup.queue_free()
	)
	button(col,"Cancel uncommitted request",func():
		var result=development_controller.cancel()
		if not result.get("ok",false): show_status(str(result.get("error","Cancellation unavailable.")))
		popup.queue_free()
	)
	button(col,"Skip optional deferred story proposals",func():
		var result=development_controller.skip_deferred()
		if not result.get("ok",false): show_status(str(result.get("error","No optional work available.")))
		popup.queue_free()
	)
	if development_controller.has_method("settle_verified_only"):
		button(col,"Continue with verified outcome only",func():
			var result=development_controller.settle_verified_only()
			if not result.get("ok",false): show_status(str(result.get("error","Recovery unavailable.")))
			popup.queue_free())
	popup.popup_centered(Vector2i(580,460))

func show_world_menu() -> void:
	var popup=popup_base("Campaign records")
	var col=vbox(popup,6)
	col.custom_minimum_size.x=400
	button(col,"NPCs and enemies",func(): popup.queue_free(); show_public_actors())
	button(col,"Available loot",func(): popup.queue_free(); show_loot())
	button(col,"Campaign overview and persistent factors",func(): popup.queue_free(); show_overview())
	if not extension().get("equipment_review",[]).is_empty():
		button(col,"Review legacy equipment assignments",func(): popup.queue_free(); show_legacy_review())
	button(col,"Quest journal",func(): popup.queue_free(); show_quests())
	popup.popup_centered(Vector2i(460,330))

func show_public_actors() -> void:
	var popup=popup_base("Disclosed NPCs and enemies")
	var col=vbox(popup,5)
	col.custom_minimum_size.x=590
	var list=vbox(scroll(col,270),4)
	for individual in extension().get("public_actors",[]):
		var row=individual
		var card=hbox(list,8)
		picture(card,PORTRAIT.texture_for(PORTRAIT.path_for(row)),Vector2(38,58))
		button(card,str(row["name"])+" · "+str(row["kind"]).capitalize()+" · "+str(row["occupation"]),func():
			var response=development_controller.enquiry("actor_sheet",{"actor_id":row["actor_id"]})
			if not response.get("ok",false):
				popup_text("Sheet unavailable",str(response.get("error","Not disclosed.")))
				return
			var actors=response.get("data",{}).get("actors",[])
			if actors.size()!=1:
				popup_text("Sheet unavailable","No disclosed sheet.")
				return
			var sheet=actors[0]
			popup_text(str(sheet.get("name","Actor")),str(sheet.get("occupation",""))+"\n"+("Disclosed sheet:\n"+readable(sheet["sheet"]) if sheet.get("sheet") is Dictionary else "Descriptive identity only; mechanics not disclosed."),PORTRAIT.texture_for(PORTRAIT.path_for(row)))
		,16)
	if extension().get("public_actors",[]).is_empty():
		label(list,"No disclosed local actors in this projection.")
	popup.popup_centered(Vector2i(630,360))

# Victory uses the same authoritative pickup service as ordinary loot.
# Each container is a separate transaction; never imply accepted means committed.
func show_victory_loot() -> void:
	if is_instance_valid(victory_dialog) and not victory_dialog.is_queued_for_deletion():
		return
	var popup=popup_base("Victory — collect loot")
	victory_dialog=popup
	popup.set_meta("combat_outcome_id",view.get("combat_presentation",{}).get("outcome_id",""))
	var stage=preload("res://gameplay/outcome_art.gd").mount(popup,preload("res://themes/combat_outcomes/victory_scene.png"))
	popup.get_ok_button().hide()
	# Cover the mock inventory and totals with their authoritative live counterparts.
	var inventory_panel=ColorRect.new()
	inventory_panel.color=Color("#151415")
	stage.place(inventory_panel,Vector4(0.209,0.347,0.694,0.790))
	var list_scroll=ScrollContainer.new()
	stage.place(list_scroll,Vector4(0.216,0.347,0.689,0.790))
	var list=vbox(list_scroll,5)
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var preview_panel=ColorRect.new()
	preview_panel.color=Color("#181514")
	stage.place(preview_panel,Vector4(0.722,0.347,0.956,0.788))
	var preview_scroll=ScrollContainer.new()
	stage.place(preview_scroll,Vector4(0.730,0.350,0.950,0.786))
	var preview=vbox(preview_scroll,8)
	preview.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var item_art=TextureRect.new()
	item_art.custom_minimum_size.y=120
	item_art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	item_art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.add_child(item_art)
	var details=label(preview,"Select an item to inspect it.",25,GOLD)
	details.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var total_panel=ColorRect.new()
	total_panel.color=Color("#171412")
	stage.place(total_panel,Vector4(0.035,0.889,0.506,0.956))
	var selected_summary=Label.new()
	selected_summary.text="Selected: 0  ·  Total value: 0 gp"
	selected_summary.add_theme_font_override("font",preload("res://themes/fonts/EBGaramond.ttf"))
	selected_summary.add_theme_font_size_override("font_size",27)
	stage.place(selected_summary,Vector4(0.040,0.884,0.509,0.962))
	var amounts: Array=[]
	var update_selection=func(_value):
		var total=0
		var cp=0.0
		var unknown=false
		for entry in amounts:
			var qty=int(entry["control"].value)
			total+=qty
			if qty>0:
				if entry["cp"]==null: unknown=true
				else: cp+=qty*float(entry["cp"])
		selected_summary.text="Selected: "+str(total)+"  ·  Total value: "+String.num(cp/100.0,3)+" gp"+(" (partial)" if unknown else "")
		selected_summary.tooltip_text="Catalogue prices are unavailable for some selected items." if unknown else ""
	var groups: Array=[]
	var defeated: Array = view.get("combat_presentation",{}).get("outcome",{}).get("defeated_actor_ids",[])
	for container in extension().get("loot_containers",[]):
		if container.get("source_kind")!="encounter_outcome" or not container.get("source_actor_id") in defeated:
			continue
		label(list,str(container.get("name","Corpse")),22,GOLD)
		var group={"container_id":container["container_id"],"source_event_id":container["source_event_id"],"items":[],"coins":{}}
		for item in container.get("items",[]):
			var row=hbox(list,5)
			row.custom_minimum_size.y=53
			var description=item_name(item)+"\nAvailable: "+number(item["quantity"])+"\n"+item_description(item)
			var icon=item_icon(item_definition(item))
			var entry_button=button(row,item_name(item)+" · "+number(item["quantity"]),func(): details.text=description,26,icon)
			entry_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			entry_button.alignment=HORIZONTAL_ALIGNMENT_LEFT
			entry_button.pressed.connect(func(): item_art.texture=entry_button.icon)
			if item_art.texture==null:
				item_art.texture=entry_button.icon
				details.text=description
			var amount=SpinBox.new()
			amount.custom_minimum_size.x=96
			amount.max_value=int(item["quantity"])
			amount.step=1
			row.add_child(amount)
			amounts.append({"control":amount,"cp":loot_unit_cost(item)})
			amount.value_changed.connect(update_selection)
			group["items"].append({"instance_id":item["instance_id"],"control":amount})
		for denom in ["cp","sp","ep","gp","pp"]:
			var available=int(container.get("coins",{}).get(denom,0))
			if available<=0:
				continue
			var row=hbox(list,5)
			row.custom_minimum_size.y=53
			label(row,denom.to_upper()+" · "+str(available),25,GOLD).size_flags_horizontal=Control.SIZE_EXPAND_FILL
			var amount=SpinBox.new()
			amount.custom_minimum_size.x=96
			amount.max_value=available
			amount.step=1
			row.add_child(amount)
			amounts.append({"control":amount,"cp":{"cp":1,"sp":10,"ep":50,"gp":100,"pp":1000}[denom]})
			amount.value_changed.connect(update_selection)
			group["coins"][denom]=amount
		groups.append(group)
	if groups.is_empty():
		label(list,"No disclosed corpse loot remains.")
	var take=stage.action("Take selected & continue",Vector4(0.708,0.877,0.984,0.978),func():
		var requests: Array=[]
		for group in groups:
			var picks: Array=[]
			var coins={"cp":0,"sp":0,"ep":0,"gp":0,"pp":0}
			for item in group["items"]:
				if item["control"].value>0:
					picks.append({"instance_id":item["instance_id"],"quantity":int(item["control"].value)})
			for denom in group["coins"]:
				coins[denom]=int(group["coins"][denom].value)
			if not picks.is_empty() or coins.values().any(func(n): return n>0):
				requests.append({"container_id":group["container_id"],"source_event_id":group["source_event_id"],"items":picks,"coins":coins})
		if requests.is_empty():
			return
		victory_batch=requests
		_submit_next_victory_pickup(popup)
	)
	take.disabled=not can_choice("loot_pickup") or groups.is_empty()
	take.tooltip_text="Each corpse transfer is committed separately. If one fails, remaining selections stop."
	stage.action("Leave All / Continue",Vector4(0.522,0.877,0.698,0.978),func(): popup.confirmed.emit())
	popup.confirmed.connect(func():
		popup.hide()
		if not development_controller.acknowledge_current_outcome():
			show_victory_loot.call_deferred()
	)
	popup.canceled.connect(func():
		popup.hide()
		show_victory_loot.call_deferred())
	popup.borderless=true
	popup.popup_centered(Vector2i(get_viewport_rect().size))

func _submit_next_victory_pickup(popup: Window=null) -> void:
	if victory_batch.is_empty():
		return
	var args: Dictionary=victory_batch.pop_front()
	_submit_victory_pickup("loot_pickup",args,popup)
	if not victory_pickup_waiting:
		victory_batch.clear()
		if not is_instance_valid(popup):
			show_victory_loot.call_deferred()


func show_loot() -> void:
	var popup=popup_base("Available loot")
	var col=vbox(popup,5)
	col.custom_minimum_size.x=520
	var list=vbox(scroll(col,240),4)
	for container in extension().get("loot_containers",[]):
		var row=container
		button(list,str(row["name"])+" · "+str(row["source_kind"])+" · "+str(row["items"].size())+" item stacks",func(): popup.queue_free(); show_loot_container(row))
	if extension().get("loot_containers",[]).is_empty():
		label(list,"No disclosed eligible loot at the current location.")
	popup.popup_centered(Vector2i(560,320))

func show_loot_container(container: Dictionary,victory: bool=false) -> void:
	var popup=popup_base(str(container["name"]))
	var col=vbox(popup,5)
	col.custom_minimum_size.x=580
	label(col,"Source: "+str(container["source_kind"])+" · event "+number(container["source_event_id"]),15,GOLD)
	var list=vbox(scroll(col,260),4)
	var selected: Array=[]
	for item in container["items"]:
		var row=hbox(list,5)
		label(row,item_name(item)+" · available "+number(item["quantity"]),16)
		var amount=SpinBox.new()
		amount.min_value=0
		amount.max_value=int(item["quantity"])
		amount.step=1
		row.add_child(amount)
		selected.append({"instance_id":item["instance_id"],"control":amount})
	var money: Dictionary={}
	for denom in ["cp","sp","ep","gp","pp"]:
		var row=hbox(list,4)
		label(row,denom.to_upper()+" · available "+number(container["coins"].get(denom)),15)
		var amount=SpinBox.new()
		amount.min_value=0
		amount.max_value=int(container["coins"].get(denom,0))
		amount.step=1
		row.add_child(amount)
		money[denom]=amount
	var actions=hbox(col,4)
	var take=button(actions,"Pick up selected",func():
		var picks: Array=[]
		var coins: Dictionary={}
		for entry in selected:
			if entry["control"].value>0:
				picks.append({"instance_id":entry["instance_id"],"quantity":int(entry["control"].value)})
		for denom in money:
			coins[denom]=int(money[denom].value)
		var args={"container_id":container["container_id"],"source_event_id":container["source_event_id"],"items":picks,"coins":coins}
		if victory:
			_submit_victory_pickup("loot_pickup",args,popup)
		else:
			dev_submit("loot_pickup",args)
	)
	take.disabled=not can_choice("loot_pickup")
	var all=button(actions,"Take all",func():
		var args={"container_id":container["container_id"],"source_event_id":container["source_event_id"]}
		if victory:
			_submit_victory_pickup("loot_take_all",args,popup)
		else:
			dev_submit("loot_take_all",args)
	)
	all.disabled=not can_choice("loot_take_all")
	label(col,"Transfers are atomic; capacity and eligibility are checked by C3.",14,GOLD)
	popup.popup_centered(Vector2i(620,430))

# Acceptance is not settlement. Reopen only after a terminal authoritative result.
func _submit_victory_pickup(kind: String,args: Dictionary,popup: Window) -> void:
	if victory_pickup_waiting:
		return
	var reply=dev_submit(kind,args)
	if not reply.get("ok",false) and local_pending_id.is_empty():
		victory_batch.clear()
		return
	var rid=str(reply.get("request_id",local_pending_id))
	if rid.is_empty():
		return
	victory_pickup_request=rid
	victory_pickup_waiting=true
	if is_instance_valid(popup):
		popup.hide()
		popup.queue_free()
	_check_victory_pickup.call_deferred()

func _check_victory_pickup() -> void:
	if not victory_pickup_waiting or not is_instance_valid(development_controller) or not is_inside_tree():
		return
	if extension().get("phase")!="idle":
		return
	var result=development_controller.request_status(victory_pickup_request)
	if not result.get("ok",false) or not result.get("recorded",false):
		return
	var settled=str(result.get("status",""))
	if not settled in ["committed","rejected","cancelled"]:
		return
	victory_pickup_waiting=false
	victory_pickup_request=""
	if settled=="committed" and not victory_batch.is_empty():
		_submit_next_victory_pickup()
		return
	victory_batch.clear()
	if settled=="committed":
		if development_controller.acknowledge_current_outcome():
			return
		show_status("Loot saved. Outcome acknowledgement not confirmed; retry Continue.")
	show_victory_loot()
	if settled!="committed":
		show_status("Loot transfer "+settled+". Review remaining loot and retry if appropriate.")

func show_overview() -> void:
	var result=development_controller.enquiry("overview",{})
	if not result.get("ok",false):
		popup_text("Campaign overview unavailable",str(result.get("error","Refresh required.")))
		return
	var overview=result["data"]
	var popup=popup_base("Campaign overview")
	var col=vbox(popup,5)
	col.custom_minimum_size.x=660
	label(col,str(overview.get("title","Campaign"))+" · "+str(overview.get("current_location","Unknown")),20,GOLD)
	var list=vbox(scroll(col,380),6)
	for record in overview.get("overview",[]):
		label(list,str(record["title"]),18,GOLD)
		label(list,str(record["description"]),16)
	label(list,"Persistent story factors",18,GOLD)
	for record in overview.get("persistent_factors",[]):
		var selected=record
		button(list,str(record["kind"]).capitalize()+" · "+str(record["title"])+" · "+str(record["status"]),func(): show_story_history(selected["id"]))
	label(list,"Recent committed events",18,GOLD)
	for event in overview.get("recent_events",[]):
		label(list,str(event.get("text","")),15)
	popup.popup_centered(Vector2i(700,500))

func show_story_history(id: String) -> void:
	if id.is_empty():
		return
	var result=development_controller.enquiry("story_history",{"record_id":id})
	if not result.get("ok",false):
		popup_text("History unavailable",str(result.get("error","Not disclosed.")))
		return
	var lines: PackedStringArray=[]
	for record in result["data"].get("history",[]):
		lines.append("Event "+number(record["event_id"])+" · "+str(record["status"])+"\n"+str(record.get("title",""))+"\n"+str(record.get("description","")))
	if result["data"].get("truncated",false):
		lines.append("Older entries outside this bounded view.")
	popup_text("Persistent history","\n\n".join(lines) if not lines.is_empty() else "No disclosed history recorded.")

func preparation_choices(parent: Node,forced_kind: String="",spell_id: String="") -> Array:
	var choices: Array=[]
	var role=str(actor.get("class_id",""))
	var sp=actor.get("spellcasting",{})
	if not role in ["cleric","druid","wizard"]:
		return choices
	var list=vbox(scroll(parent,230),3)
	for spell in cat.rows("spells"):
		var id=str(spell.get("index",""))
		var level=spell.get("level")
		if not INTENTS.integer(level,1,9) or not role in cat.references(spell.get("classes",[])) or int(sp.get("slots",{}).get(str(int(level)),{}).get("maximum",0))<1 or id in sp.get("always_prepared_ids",[]) or (role=="wizard" and not id in sp.get("known_ids",[])):
			continue
		var check=CheckBox.new()
		check.text=title_for("spells",id)+" · level "+str(int(level))
		check.button_pressed=id in sp.get("prepared_ids",[])
		if id==spell_id and not forced_kind.is_empty():
			check.button_pressed=forced_kind=="spell_prepare"
			check.disabled=true
		list.add_child(check)
		choices.append({"id":id,"control":check})
	return choices

func selected_preparation(choices: Array) -> Array:
	var result: Array=[]
	for row in choices:
		if row["control"].button_pressed:
			result.append(row["id"])
	return result

func show_preparation(kind: String,id: String) -> void:
	var popup=popup_base("Complete prepared spell list")
	var col=vbox(popup,4)
	col.custom_minimum_size.x=490
	label(col,"Choose all prepared spells. Requires verified immediate long-rest window.",15,GOLD)
	var choices=preparation_choices(col,kind,id)
	var confirm=button(col,"Submit complete list",func(): dev_submit(kind,{"spell_id":id,"prepared_ids":selected_preparation(choices)}))
	confirm.disabled=choices.is_empty() or not can_choice(kind)
	popup.popup_centered(Vector2i(530,400))

func show_rest(kind: String) -> void:
	var popup=popup_base(kind.capitalize()+" rest")
	var col=vbox(popup,5)
	col.custom_minimum_size.x=490
	var combat=actor.get("combat",{})
	var dice=SpinBox.new()
	dice.min_value=0
	dice.max_value=clampi(int(combat.get("hit_dice_total",0))-int(combat.get("hit_dice_spent",0)),0,1) if kind=="short" else 0
	dice.step=1
	label(col,"Hit dice to spend (supported level-one slice)",15,GOLD)
	col.add_child(dice)
	var prepare=CheckBox.new()
	prepare.text="Choose a new complete prepared list"
	var choices: Array=[]
	col.add_child(prepare)
	prepare.visible=kind=="long" and actor.get("class_id") in ["cleric","druid","wizard"]
	if prepare.visible:
		choices=preparation_choices(col)
	var confirm=button(col,"Submit rest intention",func(): dev_submit("rest",{"rest_kind":kind,"hit_dice":int(dice.value),"prepared_ids":selected_preparation(choices) if prepare.button_pressed else null}))
	confirm.disabled=not can_choice("rest")
	label(col,"Safety, supplies, elapsed time and eligibility require trusted review.",14,GOLD)
	popup.popup_centered(Vector2i(530,410 if not choices.is_empty() else 250))

func show_travel(destination: String,revision: int) -> void:
	if revision!=extension().get("revision"):
		show_status("Map selection stale.")
		return
	var result=development_controller.routes_to(destination,revision)
	if not result.get("ok",false) or result.get("routes",[]).is_empty():
		popup_text("Travel unavailable","No established visible route to this destination. No movement has occurred.")
		return
	var popup=popup_base("Choose travel route")
	var col=vbox(popup,6)
	col.custom_minimum_size.x=480
	var routes=OptionButton.new()
	for route in result["routes"]:
		routes.add_item(str(route["name"])+" · "+number(route.get("distance_miles"))+" miles")
		routes.set_item_metadata(routes.item_count-1,route["id"])
	routes.select(-1)
	col.add_child(routes)
	var pace=OptionButton.new()
	for name_value in ["slow","normal","fast"]:
		pace.add_item(name_value.capitalize())
		pace.set_item_metadata(pace.item_count-1,name_value)
	pace.select(-1)
	col.add_child(pace)
	var fast=CheckBox.new()
	fast.text="Fast travel (requires prior actual traversal)"
	col.add_child(fast)
	var go=button(col,"Submit route intention",func():
		if routes.selected<0 or pace.selected<0:
			show_status("Choose route and pace explicitly.")
			return
		dev_submit("travel",{"route_id":routes.get_item_metadata(routes.selected),"destination_id":destination,"pace":pace.get_item_metadata(pace.selected),"fast_travel":fast.button_pressed,"text":"Travel to the selected destination."})
	)
	go.disabled=not can_choice("travel")
	popup.popup_centered(Vector2i(520,300))

func show_legacy_review() -> void:
	var popup=popup_base("Review existing equipment assignments")
	var col=vbox(popup,5)
	col.custom_minimum_size.x=580
	label(col,"Choose the recorded hand/slot for each already-equipped item. This is not new equipment.",15,GOLD)
	var choices: Array=[]
	for review in extension().get("equipment_review",[]):
		var item=display_item(review["instance_id"])
		label(col,item_name(item)+" · "+str(review.get("reason","")),15)
		var picker=OptionButton.new()
		for opt in item.get("equip_options",[]):
			if opt["slot"] in ["body","shield","main_hand","off_hand"]:
				picker.add_item(str(opt["slot"])+" / "+str(opt["grip"]))
				picker.set_item_metadata(picker.item_count-1,{"instance_id":item["instance_id"],"slot":opt["slot"],"grip":opt["grip"]})
		picker.select(-1)
		col.add_child(picker)
		choices.append(picker)
	var confirm=button(col,"Reconcile all existing assignments",func():
		var rows: Array=[]
		for picker in choices:
			if picker.selected<0:
				show_status("Choose every unresolved assignment.")
				return
			rows.append(picker.get_item_metadata(picker.selected))
		dev_submit("reconcile_legacy_slots",{"assignments":rows})
	)
	confirm.disabled=not can_choice("reconcile_legacy_slots") or choices.is_empty()
	popup.popup_centered(Vector2i(630,390))

# Display only: unknown prices remain unknown; no resale or mechanical value implied.
func loot_unit_cost(item: Dictionary) -> Variant:
	var id=item_definition(item)
	var attrs=item.get("attributes",{})
	if attrs is Dictionary and attrs.get("cost_cp") is int:
		return attrs["cost_cp"]
	var rec=cat.get_record("equipment",id)
	var cost=rec.get("cost")
	if not cost is Dictionary: return null
	var unit=str(cost.get("unit","")).to_lower()
	var factors={"cp":1,"sp":10,"ep":50,"gp":100,"pp":1000}
	var quantity=cost.get("quantity")
	if not factors.has(unit) or not (quantity is int or quantity is float): return null
	return float(quantity)*factors[unit]/float({"arrow":20,"crossbow-bolt":20,"blowgun-needle":50,"sling-bullet":20}.get(id,1))
