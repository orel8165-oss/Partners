class_name MapView
extends Control
## The map: a small one in the corner that turns with the camera, and the whole city when it is opened.
## The ground is a picture of the real city, drawn by tools/city/picture.py. Names, people and the way are drawn here.
## The open map can be dragged, zoomed with two fingers, the wheel or the buttons, and closed with the X.

const PICTURE := Rect2(-470, -940, 860, 1180)    ## the metres the picture covers
const GROUND := Color(0.09, 0.115, 0.14, 0.94)
const ROAD := Color(0.36, 0.4, 0.44)
const GOAL := Color("ffb765")
const ETHAN := Color("8fc1e8")
const DEEP := Color(0.078, 0.196, 0.282)
const AVES := [["AVE_ESPLANADE", -300.0], ["AVE_ALDER", -160.0], ["AVE_MERCY", 0.0], ["AVE_LANTERN", 160.0], ["AVE_TANNERY", 300.0]]
const STS := [["ST_DOCKS", 115.0], ["LS_J_MARKET", -115.0], ["LS_J_STATION", -230.0], ["LS_J_FOUNTAIN", -345.0], ["LS_J_HARBOR", -460.0], ["LS_J_LIBRARY", -575.0], ["LS_J_MERCY", -690.0]]
const DISTS := [["DIST_WEST", Vector3(-230, 0, -290)], ["DIST_DOWN", Vector3(0, 0, -520)], ["DIST_NEON", Vector3(230, 0, -402)], ["DIST_DOCKS", Vector3(20, 0, 150)]]
const MOST := 5.0

var g: Game
var full := false
var c := Vector2.ZERO       ## the world point in the middle
var turn := PI              ## the direction that points up
var k := 1.0                ## pixels for a metre
var mid := Vector2.ZERO
var clock := 0.0
var ly := 0.0              ## the line the map key has reached
var f: Font
var bold: Font
var pic: Texture2D
var zoom := 1.5
var fingers := {}
var moved := 0.0
var way := PackedVector3Array()
var way_t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	f = Hud.font(500)
	bold = Hud.font(700)
	pic = load("res://assets/city/map.png")
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if not full:
		# cut to a circle in the shader: letting a parent cut it makes phones copy the whole screen in every frame
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/disc.gdshader")
		material = m
	visibility_changed.connect(func() -> void:
		if full and visible and g:
			_open_at())


func _process(delta: float) -> void:
	if is_visible_in_tree():
		clock += delta
		way_t -= delta
		if not full:
			var at := get_viewport().get_final_transform() * get_global_transform_with_canvas()
			(material as ShaderMaterial).set_shader_parameter("middle", at * (size * 0.5))
			(material as ShaderMaterial).set_shader_parameter("radius", size.x * 0.5 * at.get_scale().x)
		queue_redraw()


## Shows the player and the goal together when both fit.
func _open_at() -> void:
	fingers.clear()
	var me := _me().global_position
	c = Vector2(me.x, me.z)
	zoom = 1.5
	var t := target()
	if t != Vector3.INF:
		c = c.lerp(Vector2(t.x, t.z), 0.5)
		var d := (Vector2(t.x, t.z) - Vector2(me.x, me.z)).abs()
		zoom = clampf(minf((size.y - 200.0) / maxf(d.y, 1.0), (size.x - 760.0) / maxf(d.x, 1.0)), _least(), 2.0)
	way_t = 0.0
	_keep_in()


func _least() -> float:
	return size.y / PICTURE.size.y


func _keep_in() -> void:
	zoom = clampf(zoom, _least(), MOST)
	var half := size * 0.5 / zoom
	for a in 2:
		var lo := PICTURE.position[a] + half[a]
		var hi := PICTURE.end[a] - half[a]
		c[a] = clampf(c[a], lo, hi) if lo < hi else (lo + hi) * 0.5


func _me() -> Node3D:
	return g.resp as Node3D if g.in_car else g.ethan as Node3D


func target() -> Vector3:
	return g.roam.target() if g.roam.on else g.mission.target(g.active)


# touch

func _button_at(i: int) -> Vector2:
	var s: Rect2 = g.hud.safe()
	var x := s.position.x + 44.0 if Settings.rtl() else s.end.x - 44.0
	return Vector2(x, s.position.y + 44.0 + i * 78.0 + (18.0 if i > 0 else 0.0))


## Takes every touch, click and wheel turn while the map is open. Returns true when it used the event.
func handle(e: InputEvent) -> bool:
	if e is InputEventScreenTouch:
		if e.pressed:
			if fingers.is_empty():
				moved = 0.0
			fingers[e.index] = e.position
		elif fingers.has(e.index):
			fingers.erase(e.index)
			if fingers.is_empty() and moved < 14.0:
				_tap(e.position)
		return true
	if e is InputEventScreenDrag:
		if fingers.has(e.index):
			var others := fingers.keys().filter(func(i: int) -> bool: return i != e.index)
			moved += e.relative.length()
			if others.is_empty():
				c -= e.relative / zoom
			else:
				var o: Vector2 = fingers[others[0]]
				var was: Vector2 = fingers[e.index]
				_zoom(o.distance_to(e.position) / maxf(o.distance_to(was), 1.0), (o + e.position) * 0.5)
				c -= (e.position - was) * 0.5 / zoom
				moved += 20.0
			fingers[e.index] = e.position
			_keep_in()
		return true
	if e is InputEventMouse and e.device == InputEvent.DEVICE_ID_EMULATION:
		return true
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			_zoom(1.15, e.position)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			_zoom(1.0 / 1.15, e.position)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				moved = 0.0
			elif moved < 14.0:
				_tap(e.position)
		return true
	if e is InputEventMouseMotion:
		if e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			moved += e.relative.length()
			c -= e.relative / zoom
			_keep_in()
		return true
	return false


func _zoom(by: float, at: Vector2) -> void:
	var was := zoom
	zoom = clampf(zoom * by, _least(), MOST)
	c += (at - size * 0.5) * (1.0 / was - 1.0 / zoom)
	_keep_in()


func _tap(p: Vector2) -> void:
	for i in 3:
		if p.distance_to(_button_at(i)) < 38.0:
			Sfx.play("tap")
			match i:
				0: Controls.tap("map")
				1: _zoom(1.5, size * 0.5)
				2: _zoom(1.0 / 1.5, size * 0.5)
			return
	if g.roam.on:
		var w := c + (p - size * 0.5) / zoom
		var n: Array = g.cruise._snap(Vector3(w.x, 0, w.y))
		var at: Vector3 = n[0]
		for l: Array in Roam.PLACES:
			if Vector2(l[1].x - w.x, l[1].z - w.y).length() * zoom < 34.0:
				at = l[1]
		g.roam.goal = Vector3.INF if g.roam.goal != Vector3.INF and g.roam.goal.distance_to(at) * zoom < 30.0 else at
		way_t = 0.0
		Sfx.play("tap")


func to_map(p: Vector3) -> Vector2:
	var d := Vector2(p.x, p.z) - c
	var up := Vector2(sin(turn), cos(turn))
	return mid + Vector2(d.dot(Vector2(-up.y, up.x)), -d.dot(up)) * k


## True when the small map should show the vault.
func below() -> bool:
	return g.active == "noah" and g.place == "vault" and not g.hud.board.visible


func _draw() -> void:
	if g == null or (g.mission.i < 0 and not g.roam.on):
		return
	if full:
		_draw_full()
		return
	mid = size * 0.5
	var r := size.x * 0.5
	Marks.put(self, Marks.DISC, mid, r, GROUND)
	turn = g.rig.yaw if g.rig.shot.is_empty() else PI
	if below():
		k = 6.4
		c = Vector2(g.noah.global_position.x, g.noah.global_position.z)
		_vault()
	else:
		k = 0.95 if not g.in_car else 0.7
		var on := _me()
		c = Vector2(on.global_position.x, on.global_position.z)
		_picture()
		_way(4.0)
		_lights(1.0)
		_cars()
		_goal(r - 15.0)
		_people()
		return
	_goal(r - 15.0)


## The ring, the letter for north and nothing else, so they stay above whatever the circle cuts off.
func draw_ring(on: Control) -> void:
	var r := size.x * 0.5
	Marks.put(on, Marks.RING, size * 0.5, r + 1.0, Color(1, 1, 1, 0.5))


func _picture() -> void:
	Marks.rect(self, Rect2(Vector2.ZERO, size), DEEP)
	draw_set_transform(mid, turn + PI, Vector2(k, k))
	draw_texture_rect(pic, Rect2(PICTURE.position - c, PICTURE.size), false)
	draw_set_transform(Vector2.ZERO)


## The way to the goal, along the streets.
func _way(w: float) -> void:
	var t := target()
	if t == Vector3.INF or t.x > 385.0:
		return
	if way_t <= 0.0 or way.is_empty():
		way_t = 0.4
		way = g.cruise.route(_me().global_position, t)
	way[0] = _me().global_position
	var pts := PackedVector2Array()
	for p in way:
		pts.append(to_map(p))
	Marks.way(self, pts, w + 3.5, Color(0.16, 0.13, 0.11))
	Marks.way(self, pts, w, GOAL)


func _lights(s: float) -> void:
	for i in Signals.Z.size():
		var st: int = g.signals.state[i]
		var p := to_map(City.at(0, Signals.Z[i]))
		Marks.put(self, Marks.DISC, p, 6.5 * s, Color(0.04, 0.05, 0.06))
		if st == Signals.GO:
			Marks.put(self, Marks.DISC, p, 4.5 * s, Color("35d08a"))
		else:
			Marks.rect(self, Rect2(p - Vector2(5, 2) * s, Vector2(10, 4) * s), Color("e2603c") if st == Signals.STOP else Color(0.5, 0.53, 0.55))


func _cars() -> void:
	var far := (size.x * 0.5 + 10.0) / k
	for list: Array in [g.traffic.cars, g.cruise.cars]:
		for car: Dictionary in list:
			var p: Vector3 = car.node.global_position
			if Vector2(p.x - c.x, p.z - c.y).length_squared() < far * far:
				Marks.put(self, Marks.DISC, to_map(p), 2.6, Color(0.16, 0.19, 0.24, 0.9))


func _people() -> void:
	if g.amb.visible and not g.amb_leave:
		var p := to_map(g.amb.global_position)
		Marks.put(self, Marks.DISC, p, 8.0, Color(0.95, 0.95, 0.95))
		Marks.rect(self, Rect2(p - Vector2(1.6, 5), Vector2(3.2, 10)), Color("d2402c"))
		Marks.rect(self, Rect2(p - Vector2(5, 1.6), Vector2(10, 3.2)), Color("d2402c"))
	if g.roam.on and not g.in_car:
		_car_mark(to_map(g.resp.global_position))
	if not g.roam.on and (g.active == "noah" or full):
		# Noah is right under the crossing
		_arrow(to_map(Vector3.ZERO) + Vector2(0, 0), NAN, Hud.COLORS.noah, g.active == "noah")
	var on: Node3D = g.resp as Node3D if g.in_car else g.ethan as Node3D
	_arrow(to_map(on.global_position), g.resp.yaw if g.in_car else g.ethan.yaw, ETHAN, g.active == "ethan")


func _car_mark(p: Vector2) -> void:
	Marks.put(self, Marks.DISC, p, 10.0, Color(0, 0, 0, 0.75))
	Marks.put(self, Marks.DISC, p, 8.0, ETHAN)
	Marks.rect(self, Rect2(p - Vector2(5, 0), Vector2(10, 3.5)), Color(0.05, 0.07, 0.1))
	Marks.rect(self, Rect2(p - Vector2(3, 3.5), Vector2(6, 4)), Color(0.05, 0.07, 0.1))


func _arrow(p: Vector2, yaw: float, col: Color, big: bool) -> void:
	var s := 9.0 if big else 6.5
	if is_nan(yaw):
		Marks.put(self, Marks.DISC, p, s + 2.0, Color(0, 0, 0, 0.7))
		Marks.put(self, Marks.DISC, p, s, col)
		return
	# the picture of the arrow is 1.15 long in front of its middle
	for m: Array in [[s + 2.5, Color(0, 0, 0, 0.75)], [s, Color.WHITE if big else col], [s * 0.72, col]]:
		Marks.turned(self, Marks.ARROW, p, m[0] * 1.15, turn - yaw, m[1])


func _vault() -> void:
	var o := Vault.AT
	for room: Array in [[Vector3(-1.6, 0, -14), Vector3(1.6, 0, 3)], [Vector3(-7, 0, -27), Vector3(7, 0, -13.9)]]:
		_box(o + room[0], o + room[1], ROAD * 0.75)
	for b: Array in g.vault.data.solid:
		if b[1][1] > 0.5 and b[0][1] < 2.0:
			_box(o + Vector3(b[0][0], 0, b[0][2]), o + Vector3(b[1][0], 0, b[1][2]), Color(0.62, 0.66, 0.7) if b[1][1] > 2.5 else Color(0.5, 0.53, 0.56))
	_arrow(to_map(g.noah.global_position), g.noah.yaw, Hud.COLORS.noah, true)


func _box(a: Vector3, b: Vector3, col: Color) -> void:
	draw_set_transform(mid, turn + PI, Vector2(k, k))
	Marks.rect(self, Rect2(Vector2(a.x, a.z) - c, Vector2(b.x - a.x, b.z - a.z)), col)
	draw_set_transform(Vector2.ZERO)


## The goal of whoever is on screen. On the small map it waits at the edge when it is further away.
func _goal(edge: float) -> void:
	var t := target()
	if t == Vector3.INF or (t.x > 385.0) != (below() and not full):
		return
	var p := to_map(t)
	if edge > 0.0 and p.distance_to(mid) > edge:
		p = mid + (p - mid).limit_length(edge)
	var s := 9.0 + sin(clock * 4.0) * 1.5
	for m: Array in [[s + 3.0, Color(0, 0, 0, 0.8)], [s, GOAL]]:
		Marks.put(self, Marks.DIAMOND, p, m[0], m[1])
	if edge <= 0.0:
		Marks.put(self, Marks.THICK, p, 20.0 + 5.0 * fposmod(clock, 1.0), Color(GOAL, 1.0 - fposmod(clock, 1.0)))


func _draw_full() -> void:
	var rtl := Settings.rtl()
	turn = PI
	k = zoom
	mid = size * 0.5
	_picture()
	_names()
	_way(6.0)
	_lights(1.25)
	_landmarks()
	_goal(0.0)
	_people()
	_legend(rtl)
	_buttons()


func _label(t: String, p: Vector2, fs: int, font_: Font, col: Color, angle := 0.0) -> void:
	var w := font_.get_string_size(t, 0, -1, fs).x
	draw_set_transform(p, angle)
	draw_string_outline(font_, Vector2(-w * 0.5, fs * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 7, Color(0.04, 0.06, 0.09, 0.85 * col.a))
	draw_string(font_, Vector2(-w * 0.5, fs * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	draw_set_transform(Vector2.ZERO)


func _names() -> void:
	# big district names fade out as the map comes closer, and street names fade in
	var wide := clampf((2.1 - zoom) / 0.5, 0.0, 1.0)
	if wide > 0.0:
		for d: Array in DISTS:
			_label(tr(d[0]), to_map(d[1]), 30, bold, Color(1, 1, 1, 0.95 * wide))
	if zoom < 1.0:
		return
	var fs := 17 if zoom < 2.0 else 20
	for a: Array in AVES:
		for z: float in [-57.0, -402.0, -632.0]:
			_label(tr(a[0]), to_map(City.at(a[1], z)), fs, f, Color.WHITE, -PI * 0.5)
	for s: Array in STS:
		for x: float in [-230.0, -80.0, 80.0, 230.0]:
			_label(tr(s[0]), to_map(Vector3(x, 0, s[1])), fs, f, Color.WHITE)
	_label(tr("LS_J_VESPER"), to_map(Vector3(-80, 0, 0)), fs, f, Color.WHITE)
	_label(tr("LS_J_NINTH"), to_map(Vector3(80, 0, 0)), fs, f, Color.WHITE)


func _landmarks() -> void:
	for p: Array in Roam.PLACES:
		var q := to_map(p[1])
		var known: bool = g.roam.found.has(p[0])
		Marks.put(self, Marks.DISC, q, 12.0, Color(0.04, 0.06, 0.09, 0.9))
		Marks.put(self, Marks.STAR, q, 9.0, GOAL if known else Color(0.82, 0.87, 0.92))
		if zoom > 0.9:
			_label(tr(p[0]), q + Vector2(0, 26), 18, bold, Color.WHITE if not known else Color("ffe0b8"))


func _buttons() -> void:
	for i in 3:
		var p := _button_at(i)
		Marks.put(self, Marks.DISC, p, 31.0, Color(0.03, 0.045, 0.06, 0.88))
		Marks.put(self, Marks.RING, p, 32.0, Color(1, 1, 1, 0.5))
		if i == 0:
			Marks.line(self, p - Vector2(10, 10), p + Vector2(10, 10), 4.0, Color.WHITE)
			Marks.line(self, p + Vector2(-10, 10), p + Vector2(10, -10), 4.0, Color.WHITE)
		else:
			Marks.line(self, p - Vector2(12, 0), p + Vector2(12, 0), 4.0, Color.WHITE)
			if i == 1:
				Marks.line(self, p - Vector2(0, 12), p + Vector2(0, 12), 4.0, Color.WHITE)


## What the marks mean, and where to go now, in a card on the reading side.
func _legend(rtl: bool) -> void:
	var s: Rect2 = g.hud.safe()
	var w := 290.0
	var x := s.end.x - w - 8.0 if rtl else s.position.x + 8.0
	var high := 300.0 if ly <= 0.0 else ly
	draw_style_box(Hud.box(Color(0.03, 0.045, 0.06, 0.88), 14), Rect2(x - 18, s.position.y + 6, w + 36, high - s.position.y + 6))
	var put := func(t: String, size_: int, font_: Font, col: Color, in_: float) -> void:
		for part: String in _wrap(t, font_, size_, w - in_):
			var tw := font_.get_string_size(part, 0, -1, size_).x
			draw_string(font_, Vector2(x + w - in_ - tw if rtl else x + in_, ly), part, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, col)
			ly += size_ * 1.35
	ly = s.position.y + 46.0
	put.call(tr("MAP_TITLE"), 32, bold, Color.WHITE, 0.0)
	ly += 2.0
	var goal: String = g.hud.objective.text
	if goal != "":
		put.call(goal, 21, bold, GOAL, 0.0)
		ly += 8.0
	var dot := func(t: String, draw_: Callable) -> void:
		draw_.call(Vector2(x + w - 12.0 if rtl else x + 12.0, ly - 6.0))
		put.call(t, 18, f, Color(1, 1, 1, 0.9), 32.0)
		ly += 5.0
	dot.call(tr("NAME_ETHAN"), func(p: Vector2) -> void: _arrow(p, turn, ETHAN, true))
	if g.roam.on:
		dot.call(tr("MAP_CAR"), _car_mark)
	else:
		dot.call(tr("MAP_NOAH"), func(p: Vector2) -> void: _arrow(p, NAN, Hud.COLORS.noah, false))
	dot.call(tr("MAP_GOAL"), func(p: Vector2) -> void: Marks.put(self, Marks.DIAMOND, p, 9.0, GOAL))
	put.call(tr("MAP_CLOSE"), 15, f, Color(1, 1, 1, 0.65), 0.0)
	if g.roam.on:
		put.call(tr("MAP_PICK"), 15, f, Color(1, 1, 1, 0.65), 0.0)


static func _wrap(t: String, font_: Font, fs: int, w: float) -> Array:
	var out := []
	var line := ""
	for word in t.split(" "):
		var next := word if line == "" else line + " " + word
		if font_.get_string_size(next, 0, -1, fs).x > w and line != "":
			out.append(line)
			line = word
		else:
			line = next
	out.append(line)
	return out
