class_name News
extends Control
## The "what's new" window. It looks like the one in 8165 Connect: a white card with a violet button.
## It opens by itself once after an update, and from the title menu at any time.
## Every release adds an entry on top. An item is [icon in assets/ui/news, title key, text key].

signal closed

const NEWS := [
	{"version": "0.7", "date": "2.1.2027", "items": [
		["star", "NEWS_STORY", "NEWS_STORY_TEXT"],
		["city", "NEWS_PLACES", "NEWS_PLACES_TEXT"],
		["user", "NEWS_CAST", "NEWS_CAST_TEXT"]]},
	{"version": "0.6", "date": "2.1.2027", "items": [
		["run", "NEWS_SMOOTH", "NEWS_SMOOTH_TEXT"],
		["star", "NEWS_BENCH", "NEWS_BENCH_TEXT"]]},
	{"version": "0.5", "date": "2.1.2027", "items": [
		["star", "NEWS_WINDOW", "NEWS_WINDOW_TEXT"],
		["car", "NEWS_DRIVE", "NEWS_DRIVE_TEXT"]]},
	{"version": "0.4", "date": "2.1.2027", "items": [
		["city", "NEWS_CITY", "NEWS_CITY_TEXT"],
		["map", "NEWS_MAP", "NEWS_MAP_TEXT"],
		["user", "NEWS_BROTHERS", "NEWS_BROTHERS_TEXT"],
		["run", "NEWS_MOVE", "NEWS_MOVE_TEXT"],
		["voice", "NEWS_VOICES", "NEWS_VOICES_TEXT"]]},
	{"version": "0.3", "date": "1.1.2027", "items": [
		["car", "NEWS_TRAFFIC", "NEWS_TRAFFIC_TEXT"]]},
]
const INK := Color("141d3b")
const SOFT := Color("59617c")
const LINE := Color("dfe2ec")
const VIOLET := Color("7a35cf")
const WIDTH := 600.0

var card: PanelContainer
var ok: Button


## The updates this device has not shown yet.
static func unseen() -> Array:
	var last: String = Settings.values.news_seen
	return NEWS.filter(func(n: Dictionary) -> bool: return _num(n.version) > _num(last))


static func _num(v: String) -> int:
	return int(v.get_slice(".", 0)) * 1000 + int(v.get_slice(".", 1))


static func mark_seen() -> void:
	if Settings.values.news_seen != NEWS[0].version:
		Settings.put("news_seen", NEWS[0].version)


func _init(list: Array = NEWS) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(INK, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	card = PanelContainer.new()
	card.add_theme_stylebox_override("panel", Hud.box(Color.WHITE, 24, 0, 0))
	add_child(card)
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 0)
	card.add_child(all)
	all.add_child(_pad(_label("UI_NEWS", 26, 700, INK), 24, 16, 12))
	all.add_child(_rule())
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var track := scroll.get_v_scroll_bar()
	track.add_theme_stylebox_override("scroll", Hud.box(Color.TRANSPARENT, 4, 4, 0))
	for st: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		track.add_theme_stylebox_override(st, Hud.box(Color("c3c8d8"), 4, 4, 0))
	all.add_child(scroll)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	var wrap := _pad(body, 24, 16, 20)
	wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(wrap)
	for n: Dictionary in list:
		_section(body, n)
	all.add_child(_rule())
	ok = Button.new()
	ok.text = "UI_GOT_IT"
	ok.custom_minimum_size.y = 54
	ok.add_theme_font_override("font", Hud.font(700))
	for st: String in ["normal", "hover", "pressed", "focus"]:
		var b := Hud.box(VIOLET if st in ["normal", "focus"] else Color("6a2ab8"), 14)
		if st == "focus":
			b.border_color = Color("22c4ee")
			b.set_border_width_all(3)
		ok.add_theme_stylebox_override(st, b)
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		ok.add_theme_color_override(c, Color.WHITE)
	ok.pressed.connect(func() -> void:
		Sfx.play("tap")
		closed.emit())
	all.add_child(_pad(ok, 24, 12, 14))


func _ready() -> void:
	get_viewport().size_changed.connect(_place)
	_place()


func _place() -> void:
	var v := get_viewport_rect().size
	card.size = Vector2(minf(WIDTH, v.x - 24), minf(660.0, v.y - 32))
	card.position = (v - card.size) * 0.5


func _section(body: VBoxContainer, n: Dictionary) -> void:
	if body.get_child_count() > 0:
		var gap := Control.new()
		gap.custom_minimum_size.y = 4
		body.add_child(gap)
	var head := HBoxContainer.new()
	var t := _label(tr("NEWS_VERSION").format({"version": n.version}), 21, 700, INK)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(_label(n.date, 16, 400, SOFT))
	body.add_child(head)
	for i: Array in n["items"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		var p := TextureRect.new()
		p.texture = load("res://assets/ui/news/%s.svg" % i[0])
		p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		p.custom_minimum_size = Vector2(28, 28)
		p.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(p)
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_theme_constant_override("separation", 1)
		for l: Label in [_label(i[1], 19, 500, INK), _label(i[2], 18, 400, SOFT)]:
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			words.add_child(l)
		row.add_child(words)
		body.add_child(row)


func _label(t: String, size_: int, weight: int, c: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", Hud.font(weight))
	l.add_theme_font_size_override("font_size", size_)
	l.add_theme_color_override("font_color", c)
	return l


func _pad(c: Control, x: int, top: int, bottom: int) -> MarginContainer:
	var m := MarginContainer.new()
	for k: Array in [["left", x], ["right", x], ["top", top], ["bottom", bottom]]:
		m.add_theme_constant_override("margin_" + k[0], k[1])
	m.mouse_filter = Control.MOUSE_FILTER_PASS
	m.add_child(c)
	return m


func _rule() -> ColorRect:
	var r := ColorRect.new()
	r.color = LINE
	r.custom_minimum_size.y = 1
	return r
