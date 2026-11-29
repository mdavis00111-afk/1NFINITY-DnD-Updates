extends Control
## Places live controls on the corresponding regions of the approved artwork.
var artwork: Texture2D
var surface: Control

func _ready() -> void:
	surface=Control.new()
	surface.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(surface)
	var picture=TextureRect.new()
	picture.texture=artwork
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode=TextureRect.STRETCH_SCALE
	picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
	surface.add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(fit)
	fit()

func fit() -> void:
	var extent=Vector2(artwork.get_size())
	var factor=minf(size.x/extent.x,size.y/extent.y)
	surface.size=extent
	surface.scale=Vector2.ONE*factor
	surface.position=(size-extent*factor)*0.5

func place(node: Control, region: Vector4) -> void:
	surface.add_child(node)
	var extent=Vector2(artwork.get_size())
	node.position=Vector2(region.x,region.y)*extent
	node.size=Vector2(region.z-region.x,region.w-region.y)*extent

func action(caption: String, region: Vector4, callback: Callable) -> Button:
	var button=Button.new()
	button.name=caption
	button.text=caption
	button.tooltip_text=caption
	button.self_modulate=Color.WHITE
	button.add_theme_color_override("font_color",Color.TRANSPARENT)
	button.add_theme_color_override("font_hover_color",Color.TRANSPARENT)
	button.add_theme_color_override("font_focus_color",Color.TRANSPARENT)
	button.add_theme_color_override("font_pressed_color",Color.TRANSPARENT)
	button.add_theme_color_override("font_disabled_color",Color.TRANSPARENT)
	button.add_theme_color_override("font_outline_color",Color.TRANSPARENT)
	for state in ["normal","hover","pressed","focus","disabled"]:
		var style=StyleBoxFlat.new()
		style.bg_color=Color.TRANSPARENT if state=="normal" else (Color(0,0,0,0.55) if state=="disabled" else Color(1,0.77,0.36,0.14))
		if state=="focus":
			style.border_color=Color("#efcd82")
			style.set_border_width_all(3)
		button.add_theme_stylebox_override(state,style)
	place(button,region)
	button.pressed.connect(callback)
	return button

static func mount(parent: Node, texture: Texture2D) -> Control:
	var stage=load("res://gameplay/outcome_art.gd").new()
	stage.artwork=texture
	if parent is AcceptDialog:
		var background=StyleBoxFlat.new()
		background.bg_color=Color("#161210")
		parent.add_theme_stylebox_override("panel",background)
	parent.add_child(stage)
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return stage
