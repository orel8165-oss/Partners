extends Control
## Shown for the few seconds it takes to load the city.
func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.027, 0.04)
	bg.set_anchors_preset(PRESET_FULL_RECT)
	add_child(bg)
	var v := VBoxContainer.new()
	v.set_anchors_preset(PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(v)
	for a: Array in [["GAME_TITLE", 92, 700], ["UI_LOADING", 22, 400]]:
		var l := Label.new()
		l.text = a[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_override("font", Hud.font(a[2]))
		l.add_theme_font_size_override("font_size", a[1])
		v.add_child(l)
	for k in 3:
		await get_tree().process_frame
	get_tree().change_scene_to_file("res://main.tscn")
