extends Control
## Presentation only. Mount after authoritative player death is confirmed.
signal respawn_requested
signal final_chapter_requested
const ART = preload("res://themes/combat_outcomes/death_scene.jpeg")
const LAYOUT = preload("res://gameplay/outcome_art.gd")
const FONT = preload("res://themes/fonts/EBGaramond.ttf")
var locked = false
var recovery_context: Dictionary={}
var recovery_button: Button
var recovery_status: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var stage=LAYOUT.mount(self,ART)
	recovery_button=stage.action("Return to the village",Vector4(0.386,0.369,0.980,0.602),func(): choose(false))
	stage.action("The final chapter",Vector4(0.386,0.615,0.980,0.897),func(): choose(true))
	recovery_button.disabled=not recovery_context.get("available",false)
	# The approved illustration includes an example destination. Keep the
	# artwork and title, with the actual persisted recovery destination below.
	var panel=ColorRect.new()
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.color=Color("#161818")
	stage.place(panel,Vector4(0.660,0.468,0.966,0.572))
	recovery_status=Label.new()
	recovery_status.text=str(recovery_context.get("description","Recovery destination not yet confirmed."))
	recovery_status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	recovery_status.add_theme_font_override("font",FONT)
	recovery_status.add_theme_font_size_override("font_size",26)
	recovery_status.add_theme_color_override("font_color",Color("#f1dfbe"))
	recovery_status.mouse_filter=Control.MOUSE_FILTER_IGNORE
	stage.place(recovery_status,Vector4(0.662,0.470,0.960,0.572))

func choose(final_chapter: bool) -> void:
	if locked:
		return
	locked=true
	if final_chapter:
		final_chapter_requested.emit()
	else:
		respawn_requested.emit()

func allow_retry() -> void:
	locked=false
