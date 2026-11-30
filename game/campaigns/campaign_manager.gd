extends Control
const NOVEL = preload("res://campaigns/novel_store.gd")
const NOVEL_WRITER = preload("res://campaigns/novel_writer.gd")
const SETTINGS_CACHE = preload("res://systems/settings_cache.gd")
## Campaign creation, library and saved opening workspace. No turn adjudication yet.
const BACKGROUND_JOB = preload("res://systems/background_job.gd")
const PERF = preload("res://systems/performance_log.gd")
const STORE = preload("res://campaigns/campaign_store.gd")
const MAP_AI = preload("res://gameplay/semantic_adapter.gd")
const MAP_STORE = preload("res://world/world_store.gd")
const MAP_RECON = preload("res://world/geography_reconciler.gd")
const SESSION = preload("res://persistence/gameplay_session.gd")
const SQL = preload("res://systems/sqlite.gd")
const CONTROLLER = preload("res://gameplay/semantic_controller.gd")
const WORKSPACE = preload("res://gameplay/game_workspace.gd")
const PLAYERS = preload("res://players/character_store.gd")
const STARTS = preload("res://campaigns/campaign_starts.gd")
const MATURITY = preload("res://campaigns/maturity_profiles.gd")
const PORTRAIT = preload("res://players/portrait_art.gd")
const GEMINI = preload("res://systems/gemini.gd")
const FONT = preload("res://themes/fonts/EBGaramond.ttf")
const FRAME = preload("res://themes/parts/panel_gold.png")
const ACTIVE = preload("res://themes/parts/panel_active.png")
const GOLD = Color("#f4ce7b")
const IVORY = Color("#fff0cf")
var store = STORE.new()
var gemini
var opening_mapper: Node
var exit_action: Callable
var add_character_action: Callable
var initial_draft: Dictionary = {}
var settings_action: Callable
var mode = "library"
var active: Dictionary = {}
var rows: Array = []
var players: Array = []
var profiles: Array = []
var selected_player = ""
var selected_start = "tavern"
var title_input: LineEdit
var maturity_choice: OptionButton
var adult_confirmation: CheckBox
var synopsis: TextEdit
var note: Label
var resume_button: Button
var delete_button: Button
var pending_campaign = ""
var pending_metadata = ""
var opening_button: Button
var listing_error = ""
var roster_buttons: Array[Button] = []
var layout: MarginContainer
var workspace: Control
var gameplay_controller: Node
var workspace_settings_action: Callable
var resume_id = ""
var return_error = ""
var resume_in_progress = false
var synopsis_cache: Dictionary = {}
var novel_writer: Node
var novel_dialog: AcceptDialog
var novel_selector: OptionButton
var novel_text: TextEdit
var novel_status: Label
var novel_campaign_id = ""
var novel_title = ""
var novel_chapters: Array = []

func configure(initial_mode: String, on_exit: Callable, on_settings: Callable, on_workspace_settings: Callable = Callable(), campaign_id: String = "", on_add_character: Callable = Callable(), draft: Dictionary = {}) -> void:
	mode = initial_mode
	exit_action = on_exit
	settings_action = on_settings
	workspace_settings_action = on_workspace_settings
	resume_id = campaign_id
	add_character_action = on_add_character
	initial_draft = draft.duplicate(true)
	selected_player = str(initial_draft.get("player", ""))
	selected_start = str(initial_draft.get("start", "tavern"))

func _ready() -> void:
	var local_theme = load("res://themes/master_theme.tres").duplicate() as Theme
	local_theme.default_font = FONT
	local_theme.default_font_size = 19
	theme = local_theme
	ensure_gemini()
	if not resume_id.is_empty():
		active = store.load_campaign(resume_id)
		mode = "workspace" if not active.is_empty() else "library"
		if active.is_empty():
			return_error = store.last_error if not store.last_error.is_empty() else "Requested campaign is no longer available."
	render.call_deferred()

func ensure_gemini() -> void:
	if is_instance_valid(gemini):
		return
	gemini = GEMINI.new()
	add_child(gemini)
	gemini.completed.connect(opening_received.bind(gemini))

# Each request belongs to its originating workspace. Retire its transport on exit
# so an old completion cannot be mistaken for a later request.
func cancel_opening() -> void:
	if is_instance_valid(opening_mapper):
		opening_mapper.cancel_generation()
		opening_mapper.queue_free()
		opening_mapper=null
	if pending_campaign.is_empty():
		return
	pending_campaign=""
	pending_metadata=""
	var retired = gemini
	gemini=null
	if is_instance_valid(retired):
		if retired.active and is_instance_valid(retired.request):
			retired.request.cancel_request()
		retired.queue_free()

func _exit_tree() -> void:
	close_gameplay()
	# The child HTTPRequest is destroyed on screen exit; ignore any late signal.
	pending_campaign=""
	pending_metadata=""

func surface(opacity: float = 0.58) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.035,0.065,0.115,opacity)
	style.border_color = Color(0.82,0.62,0.32,0.88)
	style.set_border_width_all(1)
	style.set_corner_radius_all(7)
	for edge in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
		style.set_content_margin(edge,10)
	return style

func button_style(lit: bool = false) -> StyleBoxTexture:
	var style = StyleBoxTexture.new()
	style.texture = ACTIVE if lit else FRAME
	for edge in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
		style.set_texture_margin(edge,22)
		style.set_content_margin(edge,5)
	return style

func text_label(value: String, px: int = 21, centered: bool = false) -> Label:
	var label = Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size",px)
	label.add_theme_color_override("font_color",GOLD)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if centered:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label

func action(parent: Container, caption: String, callback: Callable) -> Button:
	var button = Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(112,38)
	button.add_theme_font_size_override("font_size",18)
	button.add_theme_stylebox_override("normal",button_style())
	button.add_theme_stylebox_override("hover",button_style(true))
	button.add_theme_stylebox_override("pressed",button_style(true))
	button.add_theme_stylebox_override("focus",button_style(true))
	button.add_theme_stylebox_override("disabled",button_style())
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func column(parent: Container, gap: int = 7) -> VBoxContainer:
	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation",gap)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(box)
	return box

func row(parent: Container, gap: int = 10) -> HBoxContainer:
	var box = HBoxContainer.new()
	box.add_theme_constant_override("separation",gap)
	parent.add_child(box)
	return box

func panel(parent: Container, width: float = 0.0, expand: bool = true) -> VBoxContainer:
	var box = PanelContainer.new()
	box.add_theme_stylebox_override("panel",surface())
	box.custom_minimum_size.x = width
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL if expand else Control.SIZE_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(box)
	return column(box,8)

func scrolled(parent: Container) -> VBoxContainer:
	var scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size.y = 100
	parent.add_child(scroll)
	return column(scroll,7)

func art_entry(parent: Container, caption: String, picture: Texture2D, callback: Callable) -> Button:
	var button = action(parent,caption,callback)
	button.custom_minimum_size = Vector2(0,72)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.icon = picture
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_constant_override("icon_max_width",60)
	button.toggle_mode = true
	return button

func close_gameplay() -> void:
	if is_instance_valid(gameplay_controller):
		gameplay_controller.close_session()
		gameplay_controller.queue_free()
	gameplay_controller=null

func render() -> void:
	close_gameplay()
	if is_instance_valid(layout):
		remove_child(layout)
		layout.queue_free()
	layout = MarginContainer.new()
	add_child(layout)
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left","right","top","bottom"]:
		layout.add_theme_constant_override("margin_"+edge,6 if mode=="workspace" else 12)
	workspace = null
	opening_button = null
	note = null
	resume_button = null
	delete_button = null
	if mode=="workspace":
		build_workspace(layout)
		return
	var host: Node = get_parent()
	while host != null and not host.has_method("set_gameplay_menu_active"):
		host = host.get_parent()
	if host != null:
		host.set_gameplay_menu_active(false)
	var root = column(layout,8)
	var title = "Campaign Manager" if mode=="library" else "New Campaign"
	var title_label = text_label(title,34,true)
	title_label.max_lines_visible=2
	root.add_child(title_label)
	var body = row(root,12)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	match mode:
		"new": build_new(body)
		_: build_library(body)
	note = text_label("",16)
	note.max_lines_visible = 2
	note.visible = false
	root.add_child(note)
	var nav = row(root,8)
	nav.alignment = BoxContainer.ALIGNMENT_BEGIN
	action(nav,"Exit",leave)
	if mode=="library":
		action(nav,"New Campaign",func():
			mode = "new"
			initial_draft = {}
			selected_player = ""
			selected_start = "tavern"
			render())
		resume_button = action(nav,"Resume",resume)
		delete_button = action(nav,"Delete",confirm_delete)
		var read_novel = action(nav,"Read the Novel",open_novel)
		read_novel.disabled = rows.is_empty()
		resume_button.disabled = active.is_empty()
		delete_button.disabled = active.is_empty()
		if not return_error.is_empty():
			show_note(return_error)
			return_error=""
		elif not listing_error.is_empty():
			show_note(listing_error)
	elif mode=="new":
		if add_character_action.is_valid():
			action(nav,"Add Character",add_character_action)
		action(nav,"Content Rules",func(): settings_action.call())
		var begin = action(nav,"Create Campaign",create)
		begin.tooltip_text = "Save the campaign and open its opening workspace. Experimental gameplay follows the opening."
		begin.disabled = profiles.is_empty() or players.is_empty()
		if profiles.is_empty():
			show_note("Configure maturity profiles in Content Rules first.")
		elif players.is_empty():
			show_note("Create and finalize a ready character first.")


func show_note(value: String) -> void:
	if mode=="workspace" and is_instance_valid(workspace):
		workspace.show_status(value)
		return
	if is_instance_valid(note):
		note.text = value
		note.visible = not value.is_empty()

func leave() -> void:
	if mode=="workspace":
		var was_pending = not pending_campaign.is_empty()
		cancel_opening()
		mode="library"
		render()
		if was_pending:
			show_note("Opening request canceled. Your saved campaign is unchanged; resume to retry.")
	elif mode == "new":
		mode = "library"
		initial_draft = {}
		render()
	else:
		exit_action.call()

func can_return_to_main() -> bool:
	return not is_instance_valid(workspace) or workspace.can_leave()

func read_only_text(parent: Container, value: String) -> TextEdit:
	var edit = TextEdit.new()
	edit.editable = false
	edit.text = value
	edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.add_theme_font_size_override("font_size",20)
	edit.add_theme_color_override("font_readonly_color",IVORY)
	var padding = StyleBoxEmpty.new()
	for edge in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
		padding.set_content_margin(edge,8)
	edit.add_theme_stylebox_override("read_only",padding)
	parent.add_child(edit)
	return edit

func build_library(parent: Container) -> void:
	synopsis_cache.clear()
	var left = panel(parent,250,false)
	left.add_child(text_label("Saved Campaigns",24,true))
	var roster = scrolled(left)
	rows = store.list_campaigns()
	listing_error = store.last_error
	var previous_id = str(active.get("id",""))
	active = {}
	roster_buttons.clear()
	for i in range(rows.size()):
		var index = i
		var rec = rows[i]
		var entry = art_entry(roster,str(rec["title"]),STARTS.texture_for(str(rec.get("thumbnail_id","road"))),func(): select_campaign(index))
		roster_buttons.append(entry)
		if rec["id"]==previous_id:
			active=rec
	if active.is_empty() and not rows.is_empty():
		active=rows[0]
	if rows.is_empty():
		roster.add_child(text_label("No saved campaigns",18,true))
	var right = panel(parent)
	synopsis = read_only_text(right,"Choose a saved campaign to view its adventure log.")
	if not active.is_empty():
		update_library()

func select_campaign(index: int) -> void:
	if mode!="library" or index<0 or index>=rows.size():
		return
	active=rows[index]
	update_library()

func update_library() -> void:
	for i in range(roster_buttons.size()):
		roster_buttons[i].set_pressed_no_signal(rows[i]["id"]==active["id"])
	var profile = MATURITY.resolve(str(active.get("maturity_id","")))
	var maturity_name = str(profile.get("name","Standard (fallback: unknown or missing profile)"))
	var heading = str(active["title"]) + "\n\nCharacter: " + str(active.get("player_name", "")) + "\nOpening: " + str(active.get("start_name", "")) + "\nMaturity: " + maturity_name + "\nTurn: " + str(active.get("turn", 0)) + "\n\nWhere You Left Off\n────────────────\n\n"
	var id = str(active["id"])
	if synopsis_cache.has(id):
		synopsis.text = heading + synopsis_cache[id]
	else:
		synopsis.text = heading + "Loading recent adventure history…"
		var novel_store = NOVEL.new()
		BACKGROUND_JOB.start(get_tree(), novel_store.resume_brief.bind(id), novel_store, synopsis_loaded.bind(id, heading, weakref(synopsis), Time.get_ticks_usec()))
	synopsis.scroll_vertical=0
	var completion=NOVEL.new().completion_status(id)
	if completion.get("completed",false):
		synopsis.text="Campaign completed — read the saved novel.\n\n"+synopsis.text
	if is_instance_valid(resume_button): resume_button.disabled=not completion.get("ok",false) or completion.get("completed",false) or not NOVEL.new().final_request_status(id).get("ok",false) or NOVEL.new().final_request_status(id).get("pending",false)
	if is_instance_valid(delete_button): delete_button.disabled=false

func synopsis_loaded(text: String, id: String, heading: String, target: WeakRef, started: int) -> void:
	PERF.record("campaign_history_load", started)
	if is_queued_for_deletion() or not is_inside_tree() or mode != "library" or target.get_ref() != synopsis:
		return
	if not text.is_empty() and synopsis_cache.size() < 16:
		synopsis_cache[id] = text
	if active.get("id") == id:
		synopsis.text = heading + text
		synopsis.scroll_vertical = 0


func ensure_novel_writer(record: Dictionary) -> Node:
	if is_instance_valid(novel_writer) and novel_writer.campaign_id == record["id"]:
		return novel_writer
	if is_instance_valid(novel_writer):
		novel_writer.queue_free()
	novel_writer = NOVEL_WRITER.new()
	novel_writer.configure(record["id"], str(record.get("maturity_id","standard")))
	novel_writer.changed.connect(novel_changed)
	add_child(novel_writer)
	return novel_writer

func novel_changed(id: String) -> void:
	if is_queued_for_deletion():
		return
	synopsis_cache.erase(id)
	if is_instance_valid(novel_dialog) and novel_dialog.visible and novel_campaign_id == id:
		update_novel()
	if mode == "library" and active.get("id") == id and is_instance_valid(synopsis):
		update_library()

func open_novel() -> void:
	if active.is_empty() or mode != "library":
		return
	if is_instance_valid(novel_dialog):
		novel_dialog.queue_free()
	novel_campaign_id = active["id"]
	novel_title = str(active["title"])
	var writer = ensure_novel_writer(active)
	novel_dialog = AcceptDialog.new()
	novel_dialog.title = novel_title + " — Campaign Novel"
	novel_dialog.get_ok_button().text = "Close"
	add_child(novel_dialog)
	var content = VBoxContainer.new()
	content.custom_minimum_size = Vector2(660,440)
	novel_dialog.add_child(content)
	var controls = row(content,8)
	novel_selector = OptionButton.new()
	novel_selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_child(novel_selector)
	novel_selector.item_selected.connect(show_novel_chapter)
	action(controls,"Export Markdown",export_novel)
	action(controls,"Retry Writing",writer.retry)
	if NOVEL.new().final_request_status(novel_campaign_id).get("pending",false):
		action(controls,"Read Final Chapter when ready",func(): request_final_chapter(writer))
	novel_status = text_label("",16)
	content.add_child(novel_status)
	novel_text = read_only_text(content,"")
	novel_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	novel_dialog.popup_centered(Vector2i(710,500))
	update_novel()
	writer.wake()

func update_novel() -> void:
	var result = NOVEL.new().chapters(novel_campaign_id)
	var selected = maxi(0,novel_selector.selected)
	novel_chapters = result.get("chapters",[])
	novel_selector.clear()
	for index in range(novel_chapters.size()):
		novel_selector.add_item(str(index+1)+". "+novel_chapters[index]["title"])
	novel_status.text = novel_writer.status if result.get("ok",false) else "The manuscript could not be read."
	if novel_chapters.is_empty():
		novel_text.text = "The first passage will appear here when it is saved."
	else:
		selected = mini(selected,novel_chapters.size()-1)
		novel_selector.select(selected)
		show_novel_chapter(selected)

func show_novel_chapter(index: int) -> void:
	if index >= 0 and index < novel_chapters.size():
		var chapter: Dictionary = novel_chapters[index]
		novel_text.text = chapter["title"] + "\n\n" + NOVEL.new().chapter_text(novel_campaign_id,chapter["event_id"])
		novel_text.scroll_vertical = 0

func export_novel() -> void:
	if novel_chapters.is_empty():
		novel_status.text = "There are no saved passages to export yet."
		return
	var result = NOVEL.new().chapters(novel_campaign_id,true)
	if not result.get("ok",false):
		novel_status.text = "Could not read the manuscript for export."
		return
	var manuscript: PackedStringArray = ["# "+novel_title]
	for chapter in result["chapters"]:
		manuscript.append("## "+chapter["title"]+"\n\n"+chapter["prose"])
	var picker = FileDialog.new()
	picker.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.filters = PackedStringArray(["*.md ; Markdown manuscript"])
	picker.current_file = "campaign-novel.md"
	novel_dialog.add_child(picker)
	picker.file_selected.connect(save_manuscript.bind("\n\n".join(manuscript)+"\n",picker))
	picker.canceled.connect(picker.queue_free)
	picker.popup_centered_ratio(0.7)

func save_manuscript(path: String, manuscript: String, picker: FileDialog) -> void:
	var file = FileAccess.open(path,FileAccess.WRITE)
	var saved = false
	if file != null:
		file.store_string(manuscript)
		file.flush()
		saved = file.get_error() == OK
		file.close()
	novel_status.text = "Manuscript exported." if saved else "Could not export the manuscript."
	picker.queue_free()

func build_new(parent: Container) -> void:
	var left = panel(parent,250,false)
	left.add_child(text_label("Choose Your Character",23,true))
	var roster = scrolled(left)
	players = []
	for player in PLAYERS.new().list_records():
		if player.get("status")=="ready":
			players.append(player)
	if players.is_empty():
		roster.add_child(text_label("No ready characters",18,true))
	var player_group = ButtonGroup.new()
	var valid_selected = false
	for player in players:
		if player["id"]==selected_player: valid_selected=true
	if not valid_selected: selected_player=""
	for player in players:
		var id = str(player["id"])
		var portrait_path = PORTRAIT.path_for(player)
		var entry = art_entry(roster,str(player.get("name","Unnamed")),PORTRAIT.texture_for(portrait_path),func(): selected_player=id)
		entry.button_group = player_group
		if selected_player.is_empty():
			selected_player=id
		entry.set_pressed_no_signal(id==selected_player)
	var right = panel(parent)
	title_input = LineEdit.new()
	title_input.placeholder_text = "Campaign Name"
	title_input.text = str(initial_draft.get("title", ""))
	title_input.max_length = 100
	title_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_input.custom_minimum_size.y = 38
	title_input.add_theme_stylebox_override("normal",surface(0.84))
	right.add_child(title_input)
	profiles = MATURITY.selectable_profiles()
	maturity_choice = OptionButton.new()
	maturity_choice.custom_minimum_size.y=38
	maturity_choice.add_theme_stylebox_override("normal",surface(0.84))
	for profile in profiles:
		maturity_choice.add_item(str(profile["name"]))
		maturity_choice.set_item_metadata(maturity_choice.item_count-1,profile["id"])
	maturity_choice.select(MATURITY.IDS.find(MATURITY.DEFAULT_ID))
	right.add_child(maturity_choice)
	adult_confirmation = CheckBox.new()
	adult_confirmation.text = "I confirm everyone at this table is an adult (18+)."
	adult_confirmation.visible = false
	right.add_child(adult_confirmation)
	for i in range(maturity_choice.item_count):
		if str(maturity_choice.get_item_metadata(i)) == str(initial_draft.get("profile", "")):
			maturity_choice.select(i)
	if maturity_choice.selected >= 0:
		adult_confirmation.visible = MATURITY.needs_adult_confirmation(str(maturity_choice.get_item_metadata(maturity_choice.selected)))
		adult_confirmation.set_pressed_no_signal(bool(initial_draft.get("adult", false)))
	maturity_choice.item_selected.connect(func(i: int):
		adult_confirmation.set_pressed_no_signal(false)
		adult_confirmation.visible = MATURITY.needs_adult_confirmation(str(maturity_choice.get_item_metadata(i))))
	right.add_child(text_label("Choose Your Opening",23,true))
	var grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",8)
	right.add_child(grid)
	var group = ButtonGroup.new()
	for start in STARTS.STARTS:
		var id = str(start["id"])
		var button = art_entry(grid,str(start["name"]),STARTS.texture_for(id),func(): select_start(id))
		button.button_group=group
		button.set_pressed_no_signal(id==selected_start)
	var preview = STARTS.find_start(selected_start)
	synopsis = read_only_text(right,str(preview.get("description","")))
	synopsis.custom_minimum_size.y=80

func capture_draft() -> Dictionary:
	return {"title": title_input.text, "player": selected_player, "start": selected_start, "profile": str(maturity_choice.get_item_metadata(maturity_choice.selected)) if maturity_choice.selected >= 0 else "", "adult": adult_confirmation.button_pressed}

func select_start(id: String) -> void:
	if mode!="new" or STARTS.find_start(id).is_empty():
		return
	selected_start=id
	var start = STARTS.find_start(id)
	synopsis.text=str(start.get("description",""))

func create() -> void:
	if mode!="new" or not pending_campaign.is_empty():
		return
	if maturity_choice.selected<0:
		show_note("Select a maturity profile.")
		return
	var profile_id = str(maturity_choice.get_item_metadata(maturity_choice.selected))
	if MATURITY.needs_adult_confirmation(profile_id) and not adult_confirmation.button_pressed:
		show_note("Confirm an adult table before creating a Mature campaign.")
		return
	var record = store.create_campaign(title_input.text,selected_player,selected_start,profile_id)
	if record.is_empty():
		show_note(store.last_error)
		return
	active=record
	open_workspace()
	# Save first; provider failure leaves the original opening intact.
	ensure_gemini()
	if gemini.key_valid(str(SETTINGS_CACHE.get_value("gemini","api_key","")).strip_edges()):
		request_opening()

func request_opening() -> void:
	if mode!="workspace" or active.is_empty() or not pending_campaign.is_empty():
		return
	var id = str(active["id"])
	var prepared = store.prepare_opening(id)
	if prepared.is_empty():
		# Another session may have committed the opening or deleted this campaign
		# since rendering the retry button. Refresh instead of keeping a stale UI.
		var failure = store.last_error
		var refreshed = store.load_campaign(id)
		if refreshed.is_empty():
			active={}
			mode="library"
			return_error="Campaign is no longer available. Reopen it from the library."
			render()
		else:
			active=refreshed
			render()
			show_note(failure)
		return
	ensure_gemini()
	pending_campaign=id
	pending_metadata=prepared["previous"]
	if is_instance_valid(opening_button):
		opening_button.disabled=true
	show_note("Generating opening… Saved campaign is safe.")
	gemini.set_campaign_maturity(str(prepared["record"].get("maturity_id","standard")))
	gemini.generate(prepared["prompt"],"","",true,prepared["response_schema"])

func opening_received(ok: bool, message: String, source: Node) -> void:
	if not is_inside_tree() or source!=gemini or pending_campaign.is_empty():
		return
	var id = pending_campaign
	var previous = pending_metadata
	cancel_opening() # Retire completed transport as well; never reuse its signal.
	# No state change if the originating workspace has been left.
	if mode!="workspace" or active.get("id")!=id:
		return
	var error = "Opening generation unavailable. Your saved opening is unchanged."
	if ok:
		error = store.commit_opening(id,previous,message)
	# Refresh even on rejection: another session may have committed or deleted it.
	var refreshed = store.load_campaign(id)
	if refreshed.is_empty():
		return_error = "Campaign is no longer available. Reopen it from the library."
		active={}
		mode="library"
		render()
		return
	active=refreshed
	if error.is_empty() and start_opening_chart(id):
		return
	render()
	if error.is_empty():
		show_note("Opening saved. Experimental gameplay ready.")
	else:
		show_note(error)

func start_opening_chart(id: String) -> bool:
	var state=SESSION.new().token(id)
	if not state.get("ok",false) or state["turn"]!=0 or not state["campaign"].has("map_area_id"):
		return false
	var chart=MAP_STORE.new().known_chart(state)
	var opening=SESSION.new().read(state,[SQL.stmt("SELECT id,json_extract(payload,'$.text') AS text FROM events WHERE kind='narration' AND turn=0 AND json_extract(payload,'$.phase')='opening' ORDER BY id LIMIT 1")])
	if not chart.get("ok",false) or not opening.get("ok",false) or opening["sets"][0].size()!=1:
		return false
	var event: Dictionary=opening["sets"][0][0]
	var mapper=GEMINI.new()
	opening_mapper=mapper
	add_child(mapper)
	show_note("Charting the starting region…")
	mapper.set_campaign_maturity(str(state["campaign"].get("maturity_id","standard")))
	mapper.completed.connect(func(ok: bool,text: String):
		if opening_mapper!=mapper or mode!="workspace" or active.get("id")!=id:
			return
		opening_mapper=null
		mapper.queue_free()
		var result=JSON.parse_string(text) if ok else null
		var saved=false
		if result is Dictionary and result.get("facts") is Array:
			saved=MAP_RECON.new().commit_opening_chart(state,int(event["id"]),event["text"],chart["places"].map(func(row): return row["id"]),result["facts"],MAP_AI.map_geometry(result))
		render()
		show_note("Opening and regional map saved." if saved else "Opening saved. The region can be charted as you explore.")
	)
	mapper.generate(MAP_AI.map_prompt({"current_text":event["text"],"origin":state["campaign"]["map_origin_id"],"map":chart}),"","",true,{},65536,4096,0.2,true)
	return true

func resume() -> void:
	if mode != "library" or active.is_empty() or resume_in_progress:
		return
	var id = str(active["id"])
	var completion=NOVEL.new().completion_status(id)
	if not completion.get("ok",false) or completion.get("completed",false) or not NOVEL.new().final_request_status(str(active["id"])).get("ok",false) or NOVEL.new().final_request_status(str(active["id"])).get("pending",false):
		show_note("Campaign completed or completion status unavailable. Gameplay cannot resume.")
		return
	resume_in_progress = true
	if is_instance_valid(resume_button):
		resume_button.disabled = true
	show_note("Loading campaign…")
	var read_store = STORE.new()
	BACKGROUND_JOB.start(get_tree(), read_store.load_campaign.bind(id), read_store, resume_loaded.bind(id, read_store, Time.get_ticks_usec()))

func resume_loaded(record: Dictionary, id: String, read_store: RefCounted, started: int) -> void:
	resume_in_progress = false
	PERF.record("campaign_metadata_load", started)
	if is_queued_for_deletion() or not is_inside_tree() or mode != "library" or active.get("id") != id:
		if is_instance_valid(resume_button):
			resume_button.disabled = active.is_empty()
		return
	if record.is_empty():
		return_error = read_store.last_error if not read_store.last_error.is_empty() else "Requested campaign is no longer available."
		render()
		return
	active = record
	open_workspace()

func open_workspace() -> void:
	var completion=NOVEL.new().completion_status(str(active["id"]))
	if not completion.get("ok",false) or completion.get("completed",false) or not NOVEL.new().final_request_status(str(active["id"])).get("ok",false) or NOVEL.new().final_request_status(str(active["id"])).get("pending",false):
		mode="library"
		render()
		show_note("Campaign completed or completion status unavailable. Gameplay cannot resume.")
		return
	mode="workspace"
	render()

func build_workspace(parent: Container) -> void:
	var started = Time.get_ticks_usec()
	mount_campaign_workspace(parent)
	PERF.record("campaign_workspace_mount", started)

func mount_campaign_workspace(parent: Container) -> void:
	var error = ""
	var snapshot: Dictionary = {}
	var needs_opening_snapshot = store.opening_eligible(active) or not pending_campaign.is_empty()
	if needs_opening_snapshot:
		snapshot=store.gameplay_view(str(active["id"]))
		if not snapshot.is_empty():
			active=snapshot["campaign"]
	# A resumed campaign already has its metadata. The binding builds the
	# full workspace snapshot, so avoid building an unused one first.
	if pending_campaign.is_empty() and (not needs_opening_snapshot or (not snapshot.is_empty() and not snapshot["opening_available"])):
		gameplay_controller=CONTROLLER.new()
		add_child(gameplay_controller)
		var bound: Dictionary=gameplay_controller.bind_ai(str(active["id"]))
		if bound.get("ok",false):
			workspace=WORKSPACE.new()
			var mounted: Dictionary=gameplay_controller.mount_workspace(workspace,leave,open_workspace_settings)
			if mounted.get("ok",false):
				parent.add_child(workspace)
				var writer = ensure_novel_writer(active)
				gameplay_controller.view_changed.connect(writer.wake, CONNECT_DEFERRED)
				gameplay_controller.death_choice_requested.connect(func(choice):
					if choice=="final_chapter": request_final_chapter(writer))
				writer.wake()
				return
			workspace.free()
			error=str(mounted.get("error","Gameplay mount failed."))
		else:
			error=str(bound.get("error","Gameplay binding failed."))
		close_gameplay()
		snapshot=store.gameplay_view(str(active["id"]))
		if not snapshot.is_empty():
			active=snapshot["campaign"]
	if snapshot.is_empty() and error.is_empty():
		error=store.last_error if not store.last_error.is_empty() else "Campaign workspace unavailable. Return to Campaign and reopen."
	workspace = WORKSPACE.new()
	workspace.configure(snapshot,active,leave,open_workspace_settings,request_opening,not pending_campaign.is_empty(),error)
	parent.add_child(workspace)
	opening_button = workspace.opening_button

func open_workspace_settings() -> void:
	if not pending_campaign.is_empty():
		show_note("Wait for the opening request to finish before opening Settings, or return to Campaign.")
		return
	if workspace_settings_action.is_valid():
		workspace_settings_action.call(str(active["id"]))
	else:
		show_note("Settings are available from the main menu; your campaign is already saved.")

func confirm_delete() -> void:
	if mode!="library" or active.is_empty():
		return
	var id = str(active["id"])
	var dialog = ConfirmationDialog.new()
	dialog.title="Delete campaign?"
	dialog.dialog_text="Delete "+str(active["title"])+" from your campaign list? A recovery copy will remain."
	add_child(dialog)
	dialog.get_ok_button().text="Delete"
	dialog.confirmed.connect(func():
		var error = store.delete_campaign(id)
		dialog.queue_free()
		if error.is_empty():
			active={}
			render()
			show_note("Campaign deleted.")
		else:
			show_note(error))
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered()

func request_final_chapter(writer: Node) -> void:
	if not writer.final_ready.is_connected(show_final_chapter):
		writer.final_ready.connect(show_final_chapter)
	writer.request_final()
	if not NOVEL.new().final_chapter(writer.campaign_id).is_empty(): return
	var progress=AcceptDialog.new()
	progress.title="Final Chapter"
	progress.dialog_text="Writing the conclusion. If generation fails, retry without losing the campaign."
	progress.get_ok_button().text="Retry Writing"
	progress.dialog_hide_on_ok=false
	progress.get_ok_button().disabled=not writer.paused and not writer.pending.is_empty()
	add_child(progress)
	progress.confirmed.connect(func():
		if is_instance_valid(writer): writer.request_final())
	progress.canceled.connect(func(): progress.queue_free())
	writer.changed.connect(func(_id):
		if is_instance_valid(progress):
			progress.dialog_text=writer.status
			progress.get_ok_button().disabled=not writer.paused and not writer.pending.is_empty())
	writer.final_ready.connect(func(_passage):
		if is_instance_valid(progress): progress.queue_free(),CONNECT_ONE_SHOT)
	progress.popup_centered(Vector2i(520,180))

func show_final_chapter(passage: Dictionary) -> void:
	var dialog=AcceptDialog.new()
	dialog.title=str(passage["title"])
	dialog.get_ok_button().text="Exit to Main Menu"
	add_child(dialog)
	var content=VBoxContainer.new()
	content.custom_minimum_size=Vector2(680,480)
	dialog.add_child(content)
	read_only_text(content,str(passage["prose"]))
	dialog.confirmed.connect(func():
		dialog.queue_free()
		close_gameplay()
		exit_action.call())
	dialog.popup_centered(Vector2i(740,550))
