class_name Menu
extends CanvasLayer
## Title screen, pause and settings. Containers mirror themselves in Hebrew.

signal new_game
signal free_roam
signal resume_save
signal resumed
signal retry
signal restart
signal to_title
signal bench
signal chapter(id: String)

var root: Control
var shade: ColorRect
var box: VBoxContainer
var scroll: ScrollContainer
var page := ""
var from := "title"
var roaming := false
var news: News


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.theme = Hud.theme()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	shade = ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	box = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 7)
	scroll.add_child(box)
	get_viewport().size_changed.connect(_place)
	close()


func close() -> void:
	page = ""
	_drop_news()
	root.hide()


func open(p: String) -> void:
	page = p
	_drop_news()
	root.show()
	root.layout_direction = Control.LAYOUT_DIRECTION_RTL if Settings.rtl() else Control.LAYOUT_DIRECTION_LTR
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	shade.color = Color(0.01, 0.015, 0.025, 0.25 if p == "title" else 0.72)
	match p:
		"title":
			_text("GAME_TITLE", 92, 700)
			_text("GAME_TAGLINE", 21, 400)
			_gap(20)
			if Save.has():
				_button("UI_CONTINUE", resume_save.emit)
			_button("UI_NEW_GAME", new_game.emit)
			_button("UI_CHAPTERS", func() -> void: open("chapters"))
			_button("UI_ROAM", free_roam.emit)
			_button("UI_SETTINGS", func() -> void: _settings("title"))
			_button("UI_NEWS", func() -> void: show_news(News.NEWS))
			if not OS.has_feature("mobile"):
				_button("UI_QUIT", get_tree().quit)
		"chapters":
			_text("UI_CHAPTERS", 40, 700)
			for n in range(1, 6):
				_button("STORY_CHAPTER_%d" % n, func() -> void: open("chapter%d" % n))
			_button("UI_BACK", func() -> void: open("title"))
		"chapter1", "chapter2", "chapter3", "chapter4", "chapter5":
			_text("STORY_CHAPTER_" + p.right(1), 32, 700)
			for m: String in Story.ORDER:
				if m.begins_with(p.right(1)):
					_button("STORY_M_" + m.replace(".", "_"), chapter.emit.bind(m))
			_button("UI_BACK", func() -> void: open("chapters"))
		"pause":
			_text("UI_PAUSE", 48, 700)
			_gap(8)
			_button("UI_RESUME", resumed.emit)
			if not roaming:
				_button("UI_RETRY", retry.emit)
				_button("UI_RESTART_MISSION", restart.emit)
			_button("UI_SETTINGS", func() -> void: _settings("pause"))
			_button("UI_QUIT", to_title.emit)
		"settings":
			_text("UI_SETTINGS", 32, 700)
			_row("SET_LANGUAGE", ["SET_LANG_HE", "SET_LANG_EN"], "language", ["he", "en"])
			_row("SET_GRAPHICS", ["SET_LOW", "SET_MID", "SET_HIGH"], "quality", [0, 1, 2])
			_row("SET_SUB_SIZE", ["SET_SMALL", "SET_MEDIUM", "SET_LARGE"], "subtitle_size", [0, 1, 2])
			_slide("SET_MUSIC", "music", 0.0, 1.0)
			_slide("SET_VOICES", "voices", 0.0, 1.0)
			_slide("SET_EFFECTS", "effects", 0.0, 1.0)
			_slide("SET_CAMERA_SPEED", "camera_speed", 0.3, 2.0)
			_row("SET_INVERT", ["SET_OFF", "SET_ON"], "invert", [false, true])
			_row("SET_LEFT_HANDED", ["SET_OFF", "SET_ON"], "left_handed", [false, true])
			_row("SET_REDUCED_MOTION", ["SET_OFF", "SET_ON"], "reduced_motion", [false, true])
			_row("FPS", ["SET_OFF", "SET_ON"], "show_fps", [false, true])
			if from == "title":
				_button("UI_BENCH", bench.emit)
			_button("UI_BACK", func() -> void: open(from))
			_gap(14)
			_text("UI_CREDITS", 20, 700)
			_credit("The data used in this project was obtained from mocap.cs.cmu.edu. The database was created with funding from NSF EIA-0196217.")
			_credit("Voices: ElevenLabs (elevenlabs.io)")
	_place()
	if p == "title" and not Controls.bot and not News.unseen().is_empty():
		show_news(News.unseen())
	elif Controls.device != "touch":
		for c in box.find_children("*", "Button", true, false):
			c.grab_focus()
			break


## The what's new window, over the title menu.
func show_news(list: Array) -> void:
	_drop_news()
	scroll.hide()
	news = News.new(list)
	root.add_child(news)
	if Controls.device != "touch":
		news.ok.grab_focus()
	news.closed.connect(close_news)


func close_news() -> void:
	News.mark_seen()
	open("title")


func _drop_news() -> void:
	scroll.show()
	if news:
		news.queue_free()
		news = null


func _settings(f: String) -> void:
	from = f
	open("settings")


func _place() -> void:
	var v := root.get_viewport_rect().size
	var w := 620.0 if page == "settings" else 430.0
	var h := minf(box.get_combined_minimum_size().y, v.y - 40)
	scroll.size = Vector2(w + 14, h)
	var side := 84.0
	var x := (v.x - w) * 0.5 if page == "settings" else (v.x - w - side if Settings.rtl() else side)
	scroll.position = Vector2(x, (v.y - h) * 0.5)


func _text(k: String, size: int, weight: int) -> void:
	var l := Label.new()
	l.text = k
	l.add_theme_font_override("font", Hud.font(weight))
	l.add_theme_font_size_override("font_size", size)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if size < 40 else TextServer.AUTOWRAP_OFF
	box.add_child(l)


## Credits keep the wording their owners ask for, so they are not translated.
func _credit(t: String) -> void:
	_text(t, 15, 400)
	var l: Label = box.get_child(-1)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.text_direction = Control.TEXT_DIRECTION_LTR
	l.modulate.a = 0.75


func _gap(h: float) -> void:
	var c := Control.new()
	c.custom_minimum_size.y = h
	box.add_child(c)


func _button(k: String, f: Callable) -> void:
	var b := Button.new()
	b.text = k
	b.custom_minimum_size.y = 56
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(func() -> void:
		Sfx.play("tap")
		f.call())
	box.add_child(b)


func _line(k: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var l := Label.new()
	l.text = k
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	box.add_child(h)
	return h


func _row(k: String, names: Array, key: String, vals: Array) -> void:
	var h := _line(k)
	for i in names.size():
		var b := Button.new()
		b.text = names[i]
		b.custom_minimum_size = Vector2(96, 42)
		b.add_theme_font_size_override("font_size", 19)
		for st: String in ["normal", "hover", "pressed", "focus"]:
			var x: StyleBoxFlat = root.theme.get_stylebox(st, "Button").duplicate()
			x.content_margin_top = 5
			x.content_margin_bottom = 5
			b.add_theme_stylebox_override(st, x)
		if Settings.values[key] == vals[i]:
			b.add_theme_stylebox_override("normal", b.get_theme_stylebox("pressed"))
		b.pressed.connect(func() -> void:
			Sfx.play("tap")
			Settings.put(key, vals[i])
			open.call_deferred("settings"))
		h.add_child(b)


func _slide(k: String, key: String, lo: float, hi: float) -> void:
	var h := _line(k)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 0.05
	s.value = Settings.values[key]
	s.custom_minimum_size = Vector2(305, 42)
	s.value_changed.connect(func(v: float) -> void: Settings.put(key, v))
	h.add_child(s)
