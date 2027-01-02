class_name Puzzle
extends PanelContainer
## The small hands-on tasks of the story: turn wires until the power flows, press things in the right order, or stop a needle in time.

signal solved
signal slipped

const INK := Color(0.04, 0.065, 0.08, 0.93)
const ON := Color("ffb765")
var kind := ""
var order: Array = []          ## order: the buttons as they have to be pressed
var at := 0
var tiles: Array[Tile] = []
var cols := 4
var rows := 3
var gauge: Control
var needle := 0.0
var zone := 0.5
var hits := 0
var need := 4
var speed := 0.9
var clock := 0.0
var flash := 0.0
var done := false


class Tile:
	extends Button
	var mask := 0      ## bits: up, right, down, left
	var right := 0     ## the mask when it is solved
	var live := false
	var end := 0

	func _init() -> void:
		custom_minimum_size = Vector2(92, 92)
		focus_mode = Control.FOCUS_ALL

	func turn() -> void:
		mask = ((mask << 1) | (mask >> 3)) & 15
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var col := ON if live else Color(0.55, 0.62, 0.66)
		for b in 4:
			if mask & (1 << b):
				var d: Vector2 = [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT][b]
				Marks.line(self, c, c + d * size.x * 0.48, 9.0, col)
		if mask:
			Marks.put(self, Marks.DISC, c, 9.0, col)
		if end:
			Marks.put(self, Marks.RING, c, 24.0, ON)


static func make(d: Dictionary, title: String, labels: Array) -> Puzzle:
	var p := Puzzle.new()
	p.kind = d.kind
	p.need = d.get("n", 4)
	p.speed = d.get("speed", 0.9)
	p._build(title, labels)
	return p


func _build(title: String, labels: Array) -> void:
	var s := Hud.box(INK, 16, 26, 20)
	s.border_color = Color(0.85, 0.77, 0.54, 0.5)
	s.set_border_width_all(2)
	add_theme_stylebox_override("panel", s)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	add_child(v)
	var l := Label.new()
	l.text = title
	l.add_theme_font_size_override("font_size", 25)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	match kind:
		"wires":
			_wires(v)
		"order":
			var g := GridContainer.new()
			g.columns = 3 if labels.size() > 4 else 2
			g.add_theme_constant_override("h_separation", 12)
			g.add_theme_constant_override("v_separation", 12)
			v.add_child(g)
			var mix := range(labels.size())
			while mix == range(labels.size()):
				mix.shuffle()
			order.resize(labels.size())
			for k: int in mix:
				var b := Button.new()
				b.text = labels[k]
				b.custom_minimum_size = Vector2(210, 70)
				b.pressed.connect(_ordered.bind(k))
				g.add_child(b)
				order[k] = b
		"timing":
			gauge = Control.new()
			gauge.custom_minimum_size = Vector2(560, 74)
			gauge.draw.connect(_draw_gauge)
			v.add_child(gauge)
			var b := Button.new()
			b.text = tr("STORY_NOW")
			b.custom_minimum_size = Vector2(300, 78)
			b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			b.pressed.connect(stop_needle)
			v.add_child(b)
			order = [b]
			_zone()


func _wires(v: Control) -> void:
	var g := GridContainer.new()
	# a circuit is not text, so it runs the same way in both languages
	g.layout_direction = Control.LAYOUT_DIRECTION_LTR
	g.columns = cols
	g.add_theme_constant_override("h_separation", 4)
	g.add_theme_constant_override("v_separation", 4)
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(g)
	for k in cols * rows:
		var t := Tile.new()
		t.pressed.connect(_turned.bind(t))
		g.add_child(t)
		tiles.append(t)
	# one way through, from the left side to the right
	var y := randi() % rows
	tiles[y * cols].right |= 8
	tiles[y * cols].end = 1
	for x in cols:
		var to := randi() % rows if x < cols - 1 else y
		while y != to and x < cols:
			var d := signi(to - y)
			tiles[y * cols + x].right |= 4 if d > 0 else 1
			y += d
			tiles[y * cols + x].right |= 1 if d > 0 else 4
		tiles[y * cols + x].right |= 2
		if x < cols - 1:
			tiles[y * cols + x + 1].right |= 8
		else:
			tiles[y * cols + x].end = 2
	for t in tiles:
		if t.right == 0:
			t.right = [3, 5, 6, 7, 10].pick_random()
		t.mask = t.right
	var tries := 0
	while _flow() and tries < 50:
		tries += 1
		for t in tiles:
			for _k in randi() % 4:
				t.turn()


func _turned(t: Tile) -> void:
	if done:
		return
	t.turn()
	Sfx.play("tap", 0.5)
	if _flow():
		_win()


## Lights whatever the power reaches. True when it gets to the other side.
func _flow() -> bool:
	var open: Array[int] = []
	var out := false
	for k in tiles.size():
		tiles[k].live = false
		if tiles[k].end == 1 and tiles[k].mask & 8:
			open.append(k)
	while not open.is_empty():
		var k: int = open.pop_back()
		if tiles[k].live:
			continue
		tiles[k].live = true
		if tiles[k].end == 2 and tiles[k].mask & 2:
			out = true
		for b in 4:
			if tiles[k].mask & (1 << b):
				var x := k % cols + [0, 1, 0, -1][b] as int
				var y := k / cols + [-1, 0, 1, 0][b] as int
				if x >= 0 and y >= 0 and x < cols and y < rows and tiles[y * cols + x].mask & (1 << ((b + 2) % 4)):
					open.append(y * cols + x)
	for t in tiles:
		t.queue_redraw()
	return out


func _ordered(k: int) -> void:
	if done or order[k].disabled:
		return
	if k == at:
		order[k].disabled = true
		at += 1
		Sfx.play("clunk", 0.6)
		if at == order.size():
			_win()
	else:
		at = 0
		for b: Button in order:
			b.disabled = false
		Sfx.play("bad", 0.7)
		slipped.emit()


func _zone() -> void:
	zone = randf_range(0.2, 0.8)


func stop_needle() -> void:
	if done:
		return
	if absf(needle - zone) < 0.1:
		hits += 1
		flash = 1.0
		Sfx.play("ok", 0.6, 0.9 + hits * 0.06)
		_zone()
		if hits >= need:
			_win()
	else:
		hits = maxi(hits - 1, 0)
		flash = -1.0
		Sfx.play("bad", 0.6)
		slipped.emit()


func _draw_gauge() -> void:
	var w := gauge.size.x
	gauge.draw_style_box(Hud.box(Color(1, 1, 1, 0.1), 10), Rect2(0, 20, w, 30))
	gauge.draw_style_box(Hud.box(Color(ON, 0.55), 6), Rect2((zone - 0.1) * w, 20, 0.2 * w, 30))
	Marks.rect(gauge, Rect2(needle * w - 3, 10, 6, 50), Color.WHITE if flash >= 0.0 else Color("e2603c"))
	for k in need:
		Marks.put(gauge, Marks.DISC, Vector2(w * 0.5 + (k - (need - 1) * 0.5) * 26.0, 68), 6.0, ON if k < hits else Color(1, 1, 1, 0.25))


func _process(delta: float) -> void:
	clock += delta
	modulate.a = 1.0
	position = (get_viewport_rect().size - size) * 0.5
	if kind == "timing" and not done:
		flash = move_toward(flash, 0.0, delta * 3.0)
		needle = 0.5 - 0.5 * cos(clock * speed * PI)
		gauge.queue_redraw()


func _win() -> void:
	done = true
	Sfx.play("power", 0.5)
	await get_tree().create_timer(0.5, false).timeout
	solved.emit()


## One right move through the real buttons, for the automatic player.
func hint_press() -> void:
	if done:
		return
	match kind:
		"wires":
			for t in tiles:
				if t.mask != t.right:
					t.pressed.emit()
					return
		"order":
			order[at].pressed.emit()
		"timing":
			if absf(needle - zone) < 0.06:
				order[0].pressed.emit()
