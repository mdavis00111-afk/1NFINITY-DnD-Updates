extends Control
## Presentation only. Mount after authoritative player death is confirmed.
signal respawn_requested
signal final_chapter_requested
const ART = "res://themes/combat_outcomes/death_scene.jpeg"
const FONT = preload("res://themes/fonts/EBGaramond.ttf")
var locked = false
var recovery_context: Dictionary={}
var recovery_button: Button
var recovery_status: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background = TextureRect.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode=TextureRect.STRETCH_SCALE
	background.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(background)
	if ResourceLoader.exists(ART):
		background.texture=load(ART)
	else:
		var fallback=ColorRect.new()
		fallback.color=Color("#151b26")
		fallback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(fallback)
		var heading=Label.new()
		heading.text="Your adventure has ended… or has it?"
		heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		heading.add_theme_font_override("font",FONT)
		heading.add_theme_font_size_override("font_size",36)
		heading.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		add_child(heading)
	choice("Return to the last settlement", str(recovery_context.get("description","Recovery destination not yet confirmed.")), Vector4(0.60,0.39,0.968,0.586),false)
	choice("The final chapter","Every adventurer's story must eventually come to an end. Discover how your story concludes, how your actions shaped the world and what becomes of those you leave behind.\n\nYour completed story will be preserved, available to revisit and read whenever you wish.",Vector4(0.60,0.635,0.968,0.88),true)

func choice(title: String,description: String,rect: Vector4,final_chapter: bool) -> void:
	var button=Button.new()
	button.set_anchor(SIDE_LEFT,rect.x)
	button.set_anchor(SIDE_TOP,rect.y)
	button.set_anchor(SIDE_RIGHT,rect.z)
	button.set_anchor(SIDE_BOTTOM,rect.w)
	button.text=title if description.is_empty() else title+"\n\n"+description
	button.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	button.add_theme_font_override("font",FONT)
	button.add_theme_font_size_override("font_size",26)
	button.add_theme_color_override("font_color",Color("#f4ce7b"))
	var style=StyleBoxFlat.new()
	style.bg_color=Color("#111820")
	button.add_theme_stylebox_override("normal",style)
	var hover=style.duplicate()
	hover.bg_color=Color("#252b34")
	button.add_theme_stylebox_override("hover",hover)
	button.add_theme_stylebox_override("pressed",hover)
	add_child(button)
	if not final_chapter:
		recovery_button=button
		recovery_button.disabled=not recovery_context.get("available",false)
	button.pressed.connect(func():
		if locked:
			return
		locked=true
		if final_chapter:
			final_chapter_requested.emit()
		else:
			respawn_requested.emit()
	)

func allow_retry() -> void:
	locked=false
