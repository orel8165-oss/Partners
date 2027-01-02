class_name Hud
extends CanvasLayer
## Everything drawn over the game: touch controls, objective, subtitles, choices, the junction board. Mirrors itself in Hebrew.

signal picked(i: int)
signal board_pressed(i: int)

const COLORS := {"ethan": Color("8fc1e8"), "noah": Color("ffb765"), "luis": Color("d9d2c4"), "teen": Color("d9d2c4"), "ambulance": Color("ff9a8d"), "paramedic": Color("ff9a8d"), "control": Color("b9c4cc"), "daniel": Color("c9d3b8"), "marcus": Color("d8c3a0"), "driver": Color("d9d2c4"),
	"samuel": Color("f0cf7a"), "samuel49": Color("f0cf7a"), "victoria": Color("d7a6c8"), "maya": Color("e59a7c"), "julian": Color("a9d6c9")}
const NAMES := {"ethan": "NAME_ETHAN", "noah": "NAME_NOAH", "luis": "NAME_LUIS", "teen": "NAME_TEENAGER", "ambulance": "NAME_AMBULANCE", "paramedic": "NAME_PARAMEDIC", "control": "NAME_CONTROL", "daniel": "NAME_DANIEL", "marcus": "NAME_MARCUS", "driver": "NAME_DRIVER", "samuel49": "NAME_SAMUEL"}
const INK := Color(0.03, 0.045, 0.06, 0.62)
const AMBER := Color("ffb765")

var root: Control
var play: Control
var stick: Pad
var act: Pad
var gas: Pad
var brake: Pad
var portrait: Pad
var swap: Pad
var sprint: Pad
var pause: Pad
var objective: Label
var objective_box: PanelContainer
var sub_box: PanelContainer
var sub: RichTextLabel
var hint: Label
var hint_box: PanelContainer
var choices: VBoxContainer
var board: PanelContainer
var board_btns: Array[Button] = []
var title: VBoxContainer
var title_a: Label
var title_b: Label
var bar: Control
var marker: Control
var fader: ColorRect
var bars: Array[ColorRect] = []
var toast_label: Label
var fps: Label
var fps_box: PanelContainer
var map_disc: Control
var map: MapView
var map_ring: Control
var big_map: MapView
var hurt_rect: TextureRect
var hurt := 0.0
var title_tween: Tween
var mark_name := ""
var faces := {}

var fingers := {}
var stick_at := Vector2.ZERO
var life := -1.0
var mark := Vector3.INF
var cine := 0.0
var cine_to := 0.0
var driving := false
var roam := false           ## free roam: the action button also works in the car
var live := false
var active := "ethan"
var can_switch := false
var swap_t := 0.0
var sprint_t := 0.0
var sprint_idle := 0.0
var sprint_was := false
var sweep_rect: Control
var sweep_at := 0.0        ## 0 to 1 covers the screen, 1 to 2 clears it
var sweep_to := 0.0
var sweep_who := "noah"
var portrait_down := 0.0
var fade_to := 0.0
var fade_speed := 2.5
var toast_left := 0.0
var hint_left := 0.0
var clock := 0.0
var act_label := ""
var act_progress := 0.0


class Pad:
	extends Control
	var text := ""
	var fill := 0.0
	var on := false
	var picture: Texture2D
	var knob := Vector2.ZERO
	var kind := "button"
	var glow := 0.0
	var caption := ""
	var tint := AMBER

	func _init(k: String, r: float) -> void:
		kind = k
		custom_minimum_size = Vector2(r, r) * 2.0
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	## Sets what the button shows, and draws it again only when that is something new.
	func show_as(values: Dictionary) -> void:
		for key: String in values:
			if get(key) != values[key]:
				set(key, values[key])
				queue_redraw()

	func has(p: Vector2) -> bool:
		return is_visible_in_tree() and p.distance_to(global_position + size * 0.5) < size.x * 0.62

	func _draw() -> void:
		var c := size * 0.5
		var r := size.x * 0.5
		if kind == "stick":
			Marks.put(self, Marks.DISC, c, r, Color(0.02, 0.03, 0.04, 0.28))
			Marks.put(self, Marks.RING, c, r + 1.0, Color(1, 1, 1, 0.28))
			Marks.put(self, Marks.DISC, c + knob * r * 0.62, r * 0.42, Color(1, 1, 1, 0.5 if on else 0.3))
			return
		Marks.put(self, Marks.DISC, c, r, Color(0.02, 0.03, 0.04, 0.55) if not on else Color(0.25, 0.2, 0.13, 0.8))
		if picture:
			draw_texture_rect(picture, Rect2(c - Vector2(r, r) * 0.93, Vector2(r, r) * 1.86), false)
		Marks.put(self, Marks.RING if kind != "face" and glow <= 0.0 else Marks.THICK, c, r + 1.5, (Color(1, 1, 1, 0.5) if kind != "face" else tint) if glow <= 0.0 else AMBER.lerp(Color.WHITE, 0.2) * Color(1, 1, 1, 0.5 + 0.5 * glow))
		if fill > 0.0:
			draw_arc(c, r - 5.0, -PI / 2, -PI / 2 + TAU * fill, 64, AMBER, 7.0, true)
		if kind == "pause":
			for x: float in [-6.0, 6.0]:
				Marks.rect(self, Rect2(c + Vector2(x - 2.5, -9), Vector2(5, 18)), Color(1, 1, 1, 0.9))
		if kind == "swap":
			# two arrows, one each way
			for s: float in [-1.0, 1.0]:
				var y := c.y - 9.0 * s - 6.0
				var x := 19.0 * s
				Marks.line(self, Vector2(c.x - x, y), Vector2(c.x + x * 0.7, y), 4.0, Color.WHITE)
				for e: float in [-8.0, 8.0]:
					Marks.line(self, Vector2(c.x + x * 1.15, y), Vector2(c.x + x * 0.6, y + e), 4.0, Color.WHITE)
		if kind == "sprint":
			for i in 3:
				var x := c.x - 15.0 + i * 12.0
				Marks.way(self, PackedVector2Array([Vector2(x - 4, c.y - 19), Vector2(x + 5, c.y - 8), Vector2(x - 4, c.y + 3)]), 4.0, Color.WHITE if on else Color(0.62 + 0.14 * i, 0.62 + 0.14 * i, 0.62 + 0.14 * i))
		if caption != "":
			var cf := get_theme_default_font()
			var low := kind in ["swap", "sprint"]
			var cs := 16 if low else 20
			var cw := cf.get_string_size(caption, 0, -1, cs).x
			if low:
				draw_string(cf, c + Vector2(-cw * 0.5, r * 0.62), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, cs, Color.WHITE)
			else:
				var chip := Rect2(c.x - cw * 0.5 - 12, r * 2.0 - 8, cw + 24, 27)
				draw_style_box(Hud.box(Color(0.03, 0.045, 0.06, 0.88), 13), chip)
				draw_string(cf, Vector2(c.x - cw * 0.5, chip.position.y + 20), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, cs, tint)
		if text != "":
			var f := get_theme_default_font()
			var fs := 22
			while fs > 13 and f.get_string_size(text, 0, -1, fs).x > r * 1.75:
				fs -= 1
			var w := f.get_string_size(text, 0, -1, fs).x
			draw_string(f, c + Vector2(-w * 0.5, fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)


static func font(weight := 500) -> Font:
	var f: FontFile = load("res://assets/fonts/rubik-hebrew-%d-normal.woff2" % weight)
	f.fallbacks = [load("res://assets/fonts/rubik-latin-%d-normal.woff2" % weight)]
	return f


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = font(500)
	t.default_font_size = 22
	var b := box(Color(0.05, 0.07, 0.09, 0.82), 10, 20, 12)
	b.border_color = Color(1, 1, 1, 0.16)
	b.set_border_width_all(1)
	var h: StyleBoxFlat = b.duplicate()
	h.bg_color = Color(0.2, 0.17, 0.13, 0.95)
	h.border_color = AMBER
	h.set_border_width_all(2)
	t.set_stylebox("normal", "Button", b)
	t.set_stylebox("hover", "Button", h)
	t.set_stylebox("pressed", "Button", h)
	t.set_stylebox("focus", "Button", h)
	var d: StyleBoxFlat = b.duplicate()
	d.bg_color.a = 0.4
	t.set_stylebox("disabled", "Button", d)
	t.set_color("font_color", "Button", Color(0.96, 0.95, 0.92))
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_focus_color", "Button", Color.WHITE)
	t.set_color("font_color", "Label", Color(0.96, 0.95, 0.92))
	return t


static func box(c: Color, r := 8, x := 16, y := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.content_margin_left = x
	s.content_margin_right = x
	s.content_margin_top = y
	s.content_margin_bottom = y
	return s


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.theme = theme()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	fader = _rect(Color.BLACK)
	fader.set_anchors_preset(Control.PRESET_FULL_RECT)
	for i in 2:
		bars.append(_rect(Color.BLACK))
	marker = Control.new()
	# full size: with no size, a right-to-left layout puts it at the right edge and draws the mark off the screen
	marker.set_anchors_preset(Control.PRESET_FULL_RECT)
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	marker.draw.connect(_draw_marker)
	root.add_child(marker)
	play = Control.new()
	play.set_anchors_preset(Control.PRESET_FULL_RECT)
	play.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(play)
	stick = _pad("stick", 84)
	act = _pad("button", 58)
	gas = _pad("button", 62)
	brake = _pad("button", 50)
	portrait = _pad("face", 48)
	swap = _pad("swap", 58)
	sprint = _pad("sprint", 46)
	pause = _pad("pause", 27)
	for w: String in ["ethan", "noah"]:
		if ResourceLoader.exists("res://assets/ui/%s.png" % w):
			faces[w] = load("res://assets/ui/%s.png" % w)
	objective_box = PanelContainer.new()
	objective_box.add_theme_stylebox_override("panel", box(INK, 8, 18, 9))
	objective_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	objective = Label.new()
	objective.add_theme_font_size_override("font_size", 21)
	objective_box.add_child(objective)
	play.add_child(objective_box)
	bar = Control.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect(_draw_bar)
	play.add_child(bar)
	map = MapView.new()
	map.size = Vector2(164, 164)
	play.add_child(map)
	map_disc = map
	map_ring = Control.new()
	map_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_ring.size = map.size
	map_ring.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	map_ring.draw.connect(func() -> void: map.draw_ring(map_ring))
	play.add_child(map_ring)
	hint_box = PanelContainer.new()
	hint_box.add_theme_stylebox_override("panel", box(Color(0.16, 0.115, 0.06, 0.82), 20, 22, 9))
	hint_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint = Label.new()
	hint.add_theme_font_size_override("font_size", 20)
	hint_box.add_child(hint)
	root.add_child(hint_box)
	hint_box.hide()
	sub_box = PanelContainer.new()
	sub_box.add_theme_stylebox_override("panel", box(Color(0.02, 0.03, 0.04, 0.66), 8, 20, 8))
	sub_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub = RichTextLabel.new()
	sub.bbcode_enabled = true
	sub.fit_content = true
	sub.scroll_active = false
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_box.add_child(sub)
	root.add_child(sub_box)
	sub_box.hide()
	choices = VBoxContainer.new()
	choices.add_theme_constant_override("separation", 10)
	root.add_child(choices)
	_make_board()
	title = VBoxContainer.new()
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_a = Label.new()
	title_a.add_theme_font_override("font", font(700))
	title_a.add_theme_font_size_override("font_size", 64)
	title_b = Label.new()
	title_b.add_theme_font_size_override("font_size", 24)
	for l: Label in [title_a, title_b]:
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
		l.add_theme_constant_override("shadow_outline_size", 10)
		title.add_child(l)
	title.modulate.a = 0.0
	root.add_child(title)
	toast_label = Label.new()
	toast_label.add_theme_font_size_override("font_size", 18)
	toast_label.modulate.a = 0.0
	root.add_child(toast_label)
	sweep_rect = Control.new()
	sweep_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sweep_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	sweep_rect.draw.connect(_draw_sweep)
	sweep_rect.hide()
	root.add_child(sweep_rect)
	hurt_rect = TextureRect.new()
	hurt_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hurt_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	hurt_rect.stretch_mode = TextureRect.STRETCH_SCALE
	hurt_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var red := GradientTexture2D.new()
	red.fill = GradientTexture2D.FILL_RADIAL
	red.fill_from = Vector2(0.5, 0.5)
	red.fill_to = Vector2(1.0, 0.95)
	red.gradient = Gradient.new()
	red.gradient.set_color(0, Color(0.6, 0.05, 0.02, 0.0))
	red.gradient.add_point(0.55, Color(0.6, 0.05, 0.02, 0.06))
	red.gradient.set_color(red.gradient.get_point_count() - 1, Color(0.55, 0.04, 0.02, 0.85))
	hurt_rect.texture = red
	root.add_child(hurt_rect)
	root.move_child(hurt_rect, 1)
	big_map = MapView.new()
	big_map.full = true
	big_map.set_anchors_preset(Control.PRESET_FULL_RECT)
	big_map.hide()
	root.add_child(big_map)
	# In a container, because a bare label in a right-to-left layout grows out of the left edge of the screen.
	fps_box = PanelContainer.new()
	fps_box.add_theme_stylebox_override("panel", box(INK, 6, 10, 3))
	fps_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fps = Label.new()
	fps.add_theme_font_size_override("font_size", 18)
	fps_box.add_child(fps)
	root.add_child(fps_box)
	Settings.changed.connect(_layout)
	get_viewport().size_changed.connect(_layout)
	Controls.device_changed.connect(_layout)
	_layout()


func _rect(c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(r)
	return r


func _pad(k: String, r: float) -> Pad:
	var p := Pad.new(k, r)
	play.add_child(p)
	return p


func _make_board() -> void:
	board = PanelContainer.new()
	var s := box(Color(0.04, 0.065, 0.08, 0.88), 14, 18, 14)
	s.border_color = Color(0.85, 0.77, 0.54, 0.5)
	s.set_border_width_all(2)
	board.add_theme_stylebox_override("panel", s)
	# the board is a map of the street, so it keeps the same order in both languages
	board.layout_direction = Control.LAYOUT_DIRECTION_LTR
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	board.add_child(g)
	for i in 8:
		var b := Button.new()
		b.custom_minimum_size = Vector2(150, 62)
		b.text = "LS_J_" + Mission.BOARD[i]
		b.pressed.connect(func() -> void: board_pressed.emit(i))
		g.add_child(b)
		board_btns.append(b)
	root.add_child(board)
	board.hide()


## 0 dark, 1 stop, 2 go
func board_state(i: int, s: int) -> void:
	var c: Color = [Color(0.35, 0.38, 0.4), Color("e2603c"), Color("35d08a")][s]
	var st := box(Color(0.06, 0.08, 0.1, 0.95).lerp(c, 0.16), 8, 12, 8)
	st.border_color = c
	st.set_border_width_all(3 if s == 2 else 2)
	board_btns[i].add_theme_stylebox_override("normal", st)
	board_btns[i].disabled = s == 2


func show_board(on: bool) -> void:
	if board.visible != on:
		board.visible = on
		if on and Controls.device == "pad":
			board_btns[2].grab_focus()


func safe() -> Rect2:
	var v := root.get_viewport_rect().size
	var w := Vector2(DisplayServer.window_get_size())
	var s := Rect2(DisplayServer.get_display_safe_area())
	if not OS.has_feature("mobile") or w.x < 1.0 or s.size.x < 10.0:
		return Rect2(Vector2(24, 16), v - Vector2(48, 32))
	var k := v.x / w.x
	var l := maxf(s.position.x * k, 24.0)
	var r := maxf(v.x - s.end.x * k, 24.0)
	return Rect2(l, 16, v.x - l - r, v.y - 32)


func _layout() -> void:
	var v := root.get_viewport_rect().size
	var s := safe()
	var left: bool = Settings.values.left_handed
	var rtl := Settings.rtl()
	root.layout_direction = Control.LAYOUT_DIRECTION_RTL if rtl else Control.LAYOUT_DIRECTION_LTR
	var touch := Controls.device == "touch"
	stick.visible = touch
	var mx := s.end.x - 200 if left else s.position.x + 24
	stick.position = Vector2(mx, s.end.y - 196)
	stick_at = stick.position
	var lx := func(from_edge: float, w: float) -> float: return s.position.x + from_edge if left else s.end.x - from_edge - w
	act.position = Vector2(lx.call(26, 116), s.end.y - 150)
	gas.position = Vector2(lx.call(20, 124), s.end.y - 168)
	brake.position = Vector2(lx.call(172, 100), s.end.y - 118)
	sprint.position = Vector2(lx.call(158, 92), s.end.y - 112)
	swap.caption = tr("ACT_SWITCH")
	sprint.caption = tr("ACT_SPRINT")
	gas.text = tr("ACT_GAS")
	brake.text = tr("ACT_BRAKE")
	portrait.position = Vector2(s.position.x if rtl else s.end.x - 96, s.position.y + 2)
	pause.position = Vector2(s.position.x + 112 if rtl else s.end.x - 166, s.position.y + 20)
	objective_box.reset_size()
	objective_box.position = Vector2(s.end.x - objective_box.size.x if rtl else s.position.x, s.position.y + 4)
	map_disc.position = Vector2(s.end.x - map_disc.size.x if rtl else s.position.x, s.position.y + 62)
	map_ring.position = map_disc.position
	bar.size = Vector2(300, 30)
	bar.position = Vector2(v.x * 0.5 - 150, s.position.y + 10)
	bars[0].size = Vector2(v.x, v.y * 0.1)
	bars[1].size = Vector2(v.x, v.y * 0.1)
	sub.add_theme_font_size_override("normal_font_size", [21, 26, 33][Settings.values.subtitle_size])
	sub.add_theme_font_size_override("bold_font_size", [21, 26, 33][Settings.values.subtitle_size])
	sub.add_theme_font_override("bold_font", font(700))
	for p: Pad in [gas, brake, act, portrait, swap, sprint]:
		p.queue_redraw()
	_place_sub()


func _place_sub() -> void:
	var v := root.get_viewport_rect().size
	sub_box.reset_size()
	var y := v.y - 34 - sub_box.size.y
	if board.visible:
		y = board.position.y - 14 - sub_box.size.y
	elif choices.get_child_count() > 0:
		y = choices.position.y - 14 - sub_box.size.y
	sub_box.position = Vector2((v.x - sub_box.size.x) * 0.5, y)


func set_objective(t: String) -> void:
	if objective.text != t:
		objective.text = t
		objective_box.visible = t != ""
		objective_box.modulate = Color(1.5, 1.35, 1.1)
		create_tween().tween_property(objective_box, "modulate", Color.WHITE, 1.2)
		objective_box.reset_size()
		_layout()


func subtitle(who: String, text: String) -> void:
	if text == "":
		sub_box.hide()
		return
	var n := tr(NAMES.get(who, "NAME_" + who.to_upper()))
	# the mark at the start keeps a line with digits or Latin letters running the right way
	var mark_dir := String.chr(0x200F) if Settings.rtl() else String.chr(0x200E)
	sub.text_direction = Control.TEXT_DIRECTION_RTL if Settings.rtl() else Control.TEXT_DIRECTION_LTR
	sub.text = "[center]%s[b][color=#%s]%s:[/color][/b] %s[/center]" % [mark_dir, (COLORS.get(who, Color.WHITE) as Color).to_html(false), n, text]
	var fs: int = [21, 26, 33][Settings.values.subtitle_size]
	var w := font(500).get_string_size(n + ": " + text, 0, -1, fs).x + 24.0
	sub.custom_minimum_size.x = minf(w, root.get_viewport_rect().size.x * 0.62)
	sub_box.show()
	_place_sub()


func set_hint(t: String, seconds := 6.0) -> void:
	hint.text = t
	hint_left = seconds
	hint_box.visible = t != ""
	hint_box.reset_size()


func toast(t: String) -> void:
	toast_label.text = t
	toast_left = 2.2


func set_act(label: String, progress := 0.0) -> void:
	if act_label != label or absf(progress - act_progress) > 0.001:
		act_label = label
		act_progress = progress
		act.text = label
		act.fill = progress
		act.queue_redraw()


func ask(labels: Array) -> void:
	for c in choices.get_children():
		choices.remove_child(c)
		c.queue_free()
	for i in labels.size():
		var b := Button.new()
		b.text = labels[i]
		b.custom_minimum_size = Vector2(460, 54)
		b.pressed.connect(func() -> void: picked.emit(i))
		choices.add_child(b)
	choices.reset_size()
	if labels.size() > 0:
		if Controls.device != "touch":
			choices.get_child(0).grab_focus()
		var v := root.get_viewport_rect().size
		choices.position = Vector2((v.x - choices.size.x) * 0.5, v.y - choices.size.y - 40)
	_place_sub()


func show_title(a: String, b: String, seconds: float) -> void:
	title_a.text = a
	title_b.text = b
	title.reset_size()
	var v := root.get_viewport_rect().size
	title.position = Vector2(v.x - title.size.x - 90 if Settings.rtl() else 90.0, v.y * 0.6)
	if title_tween:
		title_tween.kill()
	var t := create_tween()
	title_tween = t
	t.tween_property(title, "modulate:a", 1.0, 0.8)
	if seconds > 0.0:
		t.tween_interval(seconds)
		t.tween_property(title, "modulate:a", 0.0, 0.8)


func fade(to: float, speed := 2.5) -> void:
	fade_to = to
	fade_speed = speed


func reset() -> void:
	subtitle("", "")
	ask([])
	show_board(false)
	set_hint("")
	set_act("")
	set_objective("")
	if title_tween:
		title_tween.kill()
	title.modulate.a = 0.0
	life = -1.0
	mark = Vector3.INF
	hurt = 0.0
	cine_to = 0.0
	driving = false
	stop_sweep()


func _process(delta: float) -> void:
	clock += delta
	var v := root.get_viewport_rect().size
	fader.color.a = move_toward(fader.color.a, fade_to, fade_speed * delta)
	fader.visible = fader.color.a > 0.001
	cine = move_toward(cine, cine_to, delta * 2.2)
	bars[0].position.y = -v.y * 0.1 * (1.0 - cine)
	bars[1].position.y = v.y - v.y * 0.1 * cine
	play.visible = live and cine < 0.5
	toast_left -= delta
	toast_label.modulate.a = clampf(toast_left * 2.0, 0.0, 0.85)
	toast_label.reset_size()
	toast_label.position = Vector2((v.x - toast_label.size.x) * 0.5, 58)
	hint_left -= delta
	hint_box.visible = hint.text != "" and hint_left > 0.0 and live and cine < 0.5
	hint_box.position = Vector2((v.x - hint_box.size.x) * 0.5, 96)
	var touch := Controls.device == "touch"
	gas.visible = driving and touch
	brake.visible = driving and touch
	act.visible = act_label != "" and (not driving or roam)
	act.position.y = safe().end.y - (300.0 if driving else 150.0)
	# the picture is always the brother being played
	portrait.show_as({"picture": faces.get(active), "caption": tr(NAMES[active]), "tint": COLORS[active], "glow": 1.0 if portrait_down > 0.35 else 0.0})
	swap_t = swap_t + delta if can_switch else 0.0
	swap.visible = can_switch
	swap.show_as({"glow": snappedf(0.5 + 0.5 * sin(clock * 5.0), 0.05)} if can_switch else {})
	# on foot nothing else uses the corner while the switch is waiting, and in the car it sits above the gas
	var area := safe()
	var edge := 26.0 if not driving else 24.0
	swap.position = Vector2(area.position.x + edge if Settings.values.left_handed else area.end.x - edge - swap.size.x, area.end.y - (150.0 if not driving else 300.0))
	sprint.visible = touch and not driving and not board.visible and choices.get_child_count() == 0
	if Controls.touch_sprint and (not sprint.visible or Controls.touch_move.length() < 0.15 and not _finger("sprint")):
		sprint_idle += delta
		if sprint_idle > 0.35 or not sprint.visible:
			Controls.touch_sprint = false
	else:
		sprint_idle = 0.0
	if sprint.on != Controls.touch_sprint:
		sprint.on = Controls.touch_sprint
		sprint.queue_redraw()
	if sprint_t > 0.0:
		sprint_t += delta
	sweep_at = move_toward(sweep_at, sweep_to, delta * 3.5)
	sweep_rect.visible = sweep_at > 0.0 and sweep_at < 2.0
	if sweep_rect.visible:
		sweep_rect.queue_redraw()
	if portrait_down > 0.0:
		portrait_down += delta
		if portrait_down > 0.35:
			Controls.press("sense", true)
	bar.visible = life >= 0.0
	if bar.visible:
		bar.queue_redraw()
	marker.visible = live and cine < 0.3 and mark != Vector3.INF
	if marker.visible:
		marker.queue_redraw()
	board.reset_size()
	board.position = Vector2((v.x - board.size.x) * 0.5, v.y - board.size.y - 26)
	if board.visible or sub_box.visible:
		_place_sub()
	# a new line is measured one frame late, so it stays hidden until its box has the right height
	sub_box.modulate.a = 1.0 if sub_box.size.y < v.y * 0.36 else 0.0
	fps.visible = Settings.values.show_fps
	fps_box.visible = fps.visible and not big_map.visible
	if fps.visible:
		if fps.text != Pace.report:
			fps.text = Pace.report
			fps_box.reset_size()
		var s := safe()
		# under the portrait, clear of the camera hole and the round corners
		fps_box.position = Vector2(s.position.x + 4 if Settings.rtl() else s.end.x - fps_box.size.x - 4, s.position.y + 128)
	hurt = move_toward(hurt, 0.0, delta * 0.35)
	hurt_rect.visible = hurt > 0.01
	hurt_rect.modulate.a = clampf(hurt, 0.0, 1.0)


func _draw_bar() -> void:
	var w := bar.size.x
	var k := clampf(life, 0.0, 1.0)
	var c := Color("e2603c") if k < 0.35 else Color("f0e9dc")
	bar.draw_style_box(box(INK, 15), Rect2(Vector2.ZERO, bar.size))
	# a heartbeat beside a bar that empties towards the reading side
	var beat := 1.0 + 0.25 * pow(maxf(0.0, sin(clock * (4.0 + 5.0 * (1.0 - k)))), 8.0)
	var rtl := Settings.rtl()
	var hx := w - 20.0 if rtl else 20.0
	for r: Rect2 in [Rect2(-3, -9, 6, 18), Rect2(-9, -3, 18, 6)]:
		Marks.rect(bar, Rect2(Vector2(hx, 15) + r.position * beat, r.size * beat), c)
	var full := w - 58.0
	Marks.rect(bar, Rect2(16.0 if rtl else 42.0, 12, full, 6), Color(1, 1, 1, 0.16))
	Marks.rect(bar, Rect2(16.0 + full * (1.0 - k) if rtl else 42.0, 12, full * k, 6), c)


func _draw_marker() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or mark == Vector3.INF:
		return
	var v := root.get_viewport_rect().size
	var p := cam.unproject_position(mark)
	var behind := cam.is_position_behind(mark)
	if behind:
		p = Vector2(v.x - p.x, v.y * 0.8)
	var lim := Rect2(70, 110, v.x - 140, v.y - 330)
	var q := p.clamp(lim.position, lim.end)
	if behind and q.x > lim.position.x and q.x < lim.end.x:
		q.x = lim.position.x if q.x < v.x * 0.5 else lim.end.x
	var s := 9.0 + sin(clock * 3.0) * 1.2
	Marks.put(marker, Marks.DIAMOND, q, s + 2.0, Color(0, 0, 0, 0.5))
	s -= 2.5
	Marks.put(marker, Marks.DIAMOND, q, s + 2.0, AMBER)
	var d := int(cam.global_position.distance_to(mark))
	if d > 7:
		var far := tr("MAP_METRES").format({"n": d})
		for l: Array in [[far, 33, 18], [mark_name, -19, 20]]:
			if l[0] != "":
				marker.draw_string_outline(theme_font(), q + Vector2(-150, l[1]), l[0], HORIZONTAL_ALIGNMENT_CENTER, 300, l[2], 6, Color(0, 0, 0, 0.7))
				marker.draw_string(theme_font(), q + Vector2(-150, l[1]), l[0], HORIZONTAL_ALIGNMENT_CENTER, 300, l[2], Color.WHITE)


var _f: Font
func theme_font() -> Font:
	if _f == null:
		_f = font(500)
	return _f


func _input(e: InputEvent) -> void:
	if big_map.visible:
		if big_map.handle(e):
			get_viewport().set_input_as_handled()
		return
	if not live or get_tree().paused:
		if not fingers.is_empty():
			release_all()
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			_press(e.index, e.position)
		else:
			_release(e.index)
	elif e is InputEventScreenDrag:
		_drag(e.index, e.position, e.relative)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		if e.pressed:
			_press(-1, e.position)
		else:
			_release(-1)


func _press(id: int, p: Vector2) -> void:
	if not play.visible:
		Controls.tap("act")
		return
	var what := ""
	for k: Array in [[pause, "pause"], [swap, "swap"], [sprint, "sprint"], [portrait, "portrait"], [gas, "gas"], [brake, "brake"], [act, "act"]]:
		if (k[0] as Pad).has(p):
			what = k[1]
			break
	if what == "" and map_disc.is_visible_in_tree() and p.distance_to(map_disc.global_position + map_disc.size * 0.5) < 88.0:
		what = "map"
	if what == "" and (board.visible and board.get_global_rect().grow(10).has_point(p) or choices.get_child_count() > 0):
		return
	if what == "" and id >= 0:
		var left: bool = Settings.values.left_handed
		what = "stick" if (p.x > get_viewport().get_visible_rect().size.x * 0.58 if left else p.x < get_viewport().get_visible_rect().size.x * 0.42) else "look"
	if what == "stick":
		stick.position = p - stick.size * 0.5
		stick.on = true
	fingers[id] = [what, p]
	match what:
		"pause":
			Controls.tap("pause")
		"map":
			Controls.tap("map")
		"portrait":
			portrait_down = 0.001
		"swap":
			# a moment of grace, so a tap meant for the button that was here does not switch
			if swap_t > 0.4:
				swap.on = true
				Controls.tap("switch")
		"sprint":
			# a tap keeps it on until the stick is let go, and holding works too
			sprint_was = Controls.touch_sprint
			sprint_t = 0.001
			Controls.touch_sprint = true
		"gas":
			Controls.touch_gas = 1.0
			gas.on = true
		"brake":
			Controls.touch_brake = 1.0
			brake.on = true
		"act":
			Controls.press("act", true)
			Controls.tap("act")
			act.on = true
	_redraw()


func _drag(id: int, p: Vector2, rel: Vector2) -> void:
	if not fingers.has(id):
		return
	var f: Array = fingers[id]
	if f[0] == "stick":
		var d: Vector2 = (p - f[1]) / 78.0
		stick.knob = d.limit_length(1.0)
		Controls.touch_move = d.limit_length(1.0) if d.length() > 0.14 else Vector2.ZERO
		stick.queue_redraw()
	elif f[0] == "look":
		Controls.touch_look += rel


func _release(id: int) -> void:
	if not fingers.has(id):
		return
	match fingers[id][0]:
		"stick":
			Controls.touch_move = Vector2.ZERO
			stick.knob = Vector2.ZERO
			stick.on = false
			stick.position = stick_at
		"gas":
			Controls.touch_gas = 0.0
			gas.on = false
		"brake":
			Controls.touch_brake = 0.0
			brake.on = false
		"act":
			Controls.press("act", false)
			act.on = false
		"portrait":
			portrait_down = 0.0
			Controls.press("sense", false)
		"swap":
			swap.on = false
		"sprint":
			if sprint_was or sprint_t > 0.4:
				Controls.touch_sprint = false
			sprint_t = 0.0
	fingers.erase(id)
	_redraw()


func release_all() -> void:
	for id: int in fingers.keys():
		_release(id)
	Controls.touch_sprint = false


func _finger(what: String) -> bool:
	for id: int in fingers:
		if fingers[id][0] == what:
			return true
	return false


## The sweep between the brothers. sweep() covers the screen, end_sweep() clears it.
func sweep(to: String) -> void:
	sweep_who = to
	sweep_at = 0.001
	sweep_to = 1.0


func end_sweep() -> void:
	if sweep_at > 0.0:
		sweep_to = 2.0


func stop_sweep() -> void:
	sweep_at = 0.0
	sweep_to = 0.0


func _draw_sweep() -> void:
	var v := sweep_rect.size
	var dir := -1.0 if sweep_who == "ethan" else 1.0
	var tint: Color = COLORS[sweep_who]
	var lean := v.y * 0.35
	var span := v.x + lean
	var ease_in := func(t: float) -> float: return 1.0 - pow(1.0 - clampf(t, 0.0, 1.0), 3.0)
	# three slanted bands, each a little later than the one before
	for n in 3:
		var lag := n * 0.14
		var head: float = span * ease_in.call(sweep_at / (1.0 - 0.28) - lag)
		var tail: float = span * ease_in.call((sweep_at - 1.0) / (1.0 - 0.28) - (0.28 - lag))
		if head - tail < 1.0:
			continue
		var pts := PackedVector2Array()
		for p: Vector2 in [Vector2(tail, 0), Vector2(head, 0), Vector2(head - lean, v.y), Vector2(tail - lean, v.y)]:
			pts.append(Vector2(p.x if dir > 0.0 else v.x - p.x, p.y))
		sweep_rect.draw_colored_polygon(pts, [tint, tint.darkened(0.55), Color(0.03, 0.045, 0.06)][n])
	var a := clampf((sweep_at - 0.55) / 0.35, 0.0, 1.0) * clampf((1.45 - sweep_at) / 0.3, 0.0, 1.0)
	if a <= 0.0:
		return
	var c := v * 0.5 + Vector2((1.0 - a) * -60.0 * dir * (1.0 if sweep_at < 1.0 else -1.0), -34)
	Marks.put(sweep_rect, Marks.DISC, c, 112, Color(tint, a))
	if faces.has(sweep_who):
		sweep_rect.draw_texture_rect(faces[sweep_who], Rect2(c - Vector2(106, 106), Vector2(212, 212)), false, Color(1, 1, 1, a))
	sweep_rect.draw_string(font_bold(), c + Vector2(-300, 172), tr(NAMES[sweep_who]), HORIZONTAL_ALIGNMENT_CENTER, 600, 50, Color(1, 1, 1, a))


var _fb: Font
func font_bold() -> Font:
	if _fb == null:
		_fb = font(700)
	return _fb


func _redraw() -> void:
	for p: Pad in [stick, gas, brake, act]:
		p.queue_redraw()
