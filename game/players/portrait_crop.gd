extends AcceptDialog
## Native image selection in source pixels. Preview uses the creator frame.
signal crop_applied(path: String, area: Rect2i, digest: String)
const PORTRAIT = preload("res://players/portrait_art.gd")
var source_path: String
var digest: String
var source: Image
var center=Vector2(0.5,0.5)
var source_view: TextureRect
var selection: Control
var preview: TextureRect
var zoom: HSlider
var dragging=false

func configure(path: String, frame_shader: String) -> bool:
	source_path=path
	var file=FileAccess.open(path,FileAccess.READ)
	if file==null or file.get_length()>24*1024*1024:
		return false
	source=Image.load_from_file(path)
	if source.is_empty() or source.get_width()<6 or source.get_height()<13 or maxi(source.get_width(),source.get_height())>8192:
		return false
	digest=FileAccess.get_sha256(path)
	if digest.is_empty():
		return false
	title="Add Portrait"
	ok_button_text="Apply"
	add_cancel_button("Cancel")
	add_button("Reset",true,"reset")
	canceled.connect(queue_free)
	confirmed.connect(func():
		crop_applied.emit(source_path,crop_rect(),digest)
		queue_free())
	custom_action.connect(func(action):
		if action=="reset":
			center=Vector2(0.5,0.5)
			zoom.value=1
			refresh_crop())
	var content=VBoxContainer.new()
	content.custom_minimum_size=Vector2(620,430)
	add_child(content)
	var hint=Label.new()
	hint.text="Drag to position the crop. Adjust zoom to frame the portrait."
	content.add_child(hint)
	var row=HBoxContainer.new()
	row.add_theme_constant_override("separation",16)
	row.size_flags_vertical=Control.SIZE_EXPAND_FILL
	content.add_child(row)
	source_view=TextureRect.new()
	source_view.texture=ImageTexture.create_from_image(source)
	source_view.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	source_view.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	source_view.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(source_view)
	selection=Control.new()
	selection.mouse_filter=Control.MOUSE_FILTER_IGNORE
	source_view.add_child(selection)
	selection.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	selection.draw.connect(draw_selection)
	source_view.gui_input.connect(drag_crop)
	preview=TextureRect.new()
	preview.custom_minimum_size=Vector2(180,0)
	preview.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.texture=preload("res://themes/parts/portrait_empty.png")
	var shader=Shader.new()
	shader.code=frame_shader
	var material=ShaderMaterial.new()
	material.shader=shader
	preview.material=material
	row.add_child(preview)
	zoom=HSlider.new()
	zoom.min_value=1
	zoom.max_value=4
	zoom.step=0.01
	zoom.tooltip_text="Zoom"
	content.add_child(zoom)
	zoom.value_changed.connect(func(_value): refresh_crop())
	source_view.resized.connect(selection.queue_redraw)
	refresh_crop()
	return true

func crop_rect() -> Rect2i:
	var extent=Vector2(source.get_size())
	var unit=maxi(1,floori(minf(extent.x/6,extent.y/13)/zoom.value))
	var dimensions=Vector2i(mini(6*unit,source.get_width()),mini(13*unit,source.get_height()))
	var origin=Vector2i((center*extent-Vector2(dimensions)*0.5).round())
	return Rect2i(origin.clamp(Vector2i.ZERO,source.get_size()-dimensions),dimensions)

func refresh_crop() -> void:
	var image=source.get_region(crop_rect())
	if image.get_height()>468:
		image.resize(216,468,Image.INTERPOLATE_BILINEAR)
	var material: ShaderMaterial=preview.material
	material.set_shader_parameter("picture",ImageTexture.create_from_image(image))
	material.set_shader_parameter("photo_size",Vector2(image.get_size()))
	selection.queue_redraw()

func source_bounds() -> Rect2:
	var extent=Vector2(source.get_size())
	var fitted=extent*minf(source_view.size.x/extent.x,source_view.size.y/extent.y)
	return Rect2((source_view.size-fitted)*0.5,fitted)

func draw_selection() -> void:
	var fit=source_bounds()
	var scale=fit.size/Vector2(source.get_size())
	var area=crop_rect()
	var outline=Rect2(fit.position+Vector2(area.position)*scale,Vector2(area.size)*scale)
	selection.draw_rect(outline,Color("#efcd82"),false,2)

func drag_crop(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		dragging=event.pressed
	elif event is InputEventMouseMotion and dragging:
		var fit=source_bounds()
		if fit.size.x>0 and fit.size.y>0:
			var half=Vector2(crop_rect().size)/Vector2(source.get_size())*0.5
			center=(center+event.relative/fit.size).clamp(half,Vector2.ONE-half)
			refresh_crop()
