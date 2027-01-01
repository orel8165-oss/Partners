class_name MapView
extends Control
## The map: a small one in the corner that turns with the camera, and the whole avenue when it is opened.
## Above ground it shows the street. Under it, the small one shows the signal vault.

const EDGE := 90.0
const NAMES := ["", "MARKET", "STATION", "FOUNTAIN", "HARBOR", "LIBRARY", "MERCY"]
const GROUND := Color(0.09, 0.115, 0.14, 0.94)
const ROAD := Color(0.36, 0.4, 0.44)
const WATER := Color(0.12, 0.25, 0.34)
const GOAL := Color("ffb765")
const ETHAN := Color("8fc1e8")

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


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	f = Hud.font(500)
	bold = Hud.font(700)


func _process(delta: float) -> void:
	if is_visible_in_tree():
		clock += delta
		queue_redraw()


func to_map(p: Vector3) -> Vector2:
	var d := Vector2(p.x, p.z) - c
	var up := Vector2(sin(turn), cos(turn))
	return mid + Vector2(d.dot(Vector2(-up.y, up.x)), -d.dot(up)) * k


## True when the small map should show the vault.
func below() -> bool:
	return g.active == "noah" and g.place == "vault" and not g.hud.board.visible


func _draw() -> void:
	if g == null or g.mission.i < 0:
		return
	if full:
		_draw_full()
		return
	mid = size * 0.5
	var r := size.x * 0.5
	draw_circle(mid, r, GROUND, true, -1, true)
	turn = g.rig.yaw if g.rig.shot.is_empty() else PI
	if below():
		k = 6.4
		c = Vector2(g.noah.global_position.x, g.noah.global_position.z)
		_vault()
	else:
		k = 1.0
		var on: Node3D = g.resp as Node3D if g.in_car else g.ethan as Node3D
		c = Vector2(on.global_position.x, on.global_position.z)
		_street()
		_cars()
		_goal(r - 15.0)
		_people()
		return
	_goal(r - 15.0)


## The ring, the letter for north and nothing else, so they stay above whatever the circle cuts off.
func draw_ring(on: Control) -> void:
	var r := size.x * 0.5
	on.draw_arc(size * 0.5, r, 0, TAU, 72, Color(1, 1, 1, 0.5), 2.5, true)


func _line(a: Vector3, b: Vector3, w: float, col: Color) -> void:
	draw_line(to_map(a), to_map(b), col, w * k, true)


func _street() -> void:
	var sea := PackedVector2Array([to_map(Vector3(-400, 0, -722)), to_map(Vector3(400, 0, -722)), to_map(Vector3(400, 0, -852)), to_map(Vector3(-400, 0, -852))])
	draw_colored_polygon(sea, WATER)
	for i in Signals.Z.size():
		var e := Portals.end_x(i)
		_line(Vector3(-e, 0, Signals.Z[i]), Vector3(e, 0, Signals.Z[i]), 12.0, ROAD)
	var z := 84.0
	var pts := PackedVector2Array()
	while z > -890.0:
		pts.append(to_map(City.at(0, z)))
		z -= 24.0 if z > -40.0 or z < -670.0 else 15.0
	draw_polyline(pts, ROAD, 14.0 * k, true)
	# the way to the goal
	var t := g.mission.target(g.active)
	if t != Vector3.INF and t.x < 200.0:
		var me: Vector3 = (g.resp as Node3D if g.in_car else g.ethan as Node3D).global_position
		var way := PackedVector2Array([to_map(me)])
		var n := int(absf(t.z - me.z) / 12.0)
		for i in range(1, n + 1):
			way.append(to_map(City.at(0, lerpf(me.z, t.z, i / float(n + 1)))))
		way.append(to_map(t))
		draw_polyline(way, Color(GOAL, 0.75), 4.0, true)
	for i in Signals.Z.size():
		var s: int = g.signals.state[i]
		var p := to_map(City.at(0, Signals.Z[i]))
		var col: Color = [Color(0.45, 0.48, 0.5), Color("e2603c"), Color("35d08a")][s]
		draw_circle(p, 6.5, Color(0.04, 0.05, 0.06), true, -1, true)
		if s == Signals.GO:
			draw_circle(p, 4.5, col, true, -1, true)
		else:
			draw_rect(Rect2(p - Vector2(5, 2), Vector2(10, 4)), col)


func _cars() -> void:
	var far := (size.x * 0.5 + 10.0) / k
	for car in g.traffic.cars:
		var p: Vector3 = car.node.global_position
		if Vector2(p.x - c.x, p.z - c.y).length_squared() < far * far:
			draw_circle(to_map(p), 2.2, Color(0.85, 0.87, 0.9, 0.55))


func _people() -> void:
	if g.amb.visible and not g.amb_leave:
		var p := to_map(g.amb.global_position)
		draw_circle(p, 8.0, Color(0.95, 0.95, 0.95), true, -1, true)
		draw_rect(Rect2(p - Vector2(1.6, 5), Vector2(3.2, 10)), Color("d2402c"))
		draw_rect(Rect2(p - Vector2(5, 1.6), Vector2(10, 3.2)), Color("d2402c"))
	if g.active == "noah" or full:
		# Noah is right under the crossing
		_arrow(to_map(Vector3.ZERO) + Vector2(0, 0), NAN, Hud.COLORS.noah, g.active == "noah")
	var on: Node3D = g.resp as Node3D if g.in_car else g.ethan as Node3D
	_arrow(to_map(on.global_position), g.resp.yaw if g.in_car else g.ethan.yaw, ETHAN, g.active == "ethan")


func _arrow(p: Vector2, yaw: float, col: Color, big: bool) -> void:
	var s := 9.0 if big else 6.5
	if is_nan(yaw):
		draw_circle(p, s + 2.0, Color(0, 0, 0, 0.7), true, -1, true)
		draw_circle(p, s, col, true, -1, true)
		return
	var a := turn - yaw
	var tip := func(x: float, y: float, m: float) -> Vector2: return p + Vector2(x, y).rotated(a) * m
	for m: Array in [[s + 2.5, Color(0, 0, 0, 0.75)], [s, Color.WHITE if big else col], [s * 0.72, col]]:
		draw_colored_polygon(PackedVector2Array([tip.call(0.0, -1.15, m[0]), tip.call(0.85, 0.9, m[0]), tip.call(0.0, 0.5, m[0]), tip.call(-0.85, 0.9, m[0])]), m[1])


func _vault() -> void:
	var o := Vault.AT
	for room: Array in [[Vector3(-1.6, 0, -14), Vector3(1.6, 0, 3)], [Vector3(-7, 0, -27), Vector3(7, 0, -13.9)]]:
		_box(o + room[0], o + room[1], ROAD * 0.75)
	for b: Array in g.vault.data.solid:
		if b[1][1] > 0.5 and b[0][1] < 2.0:
			_box(o + Vector3(b[0][0], 0, b[0][2]), o + Vector3(b[1][0], 0, b[1][2]), Color(0.62, 0.66, 0.7) if b[1][1] > 2.5 else Color(0.5, 0.53, 0.56))
	_arrow(to_map(g.noah.global_position), g.noah.yaw, Hud.COLORS.noah, true)


func _box(a: Vector3, b: Vector3, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([to_map(a), to_map(Vector3(b.x, 0, a.z)), to_map(b), to_map(Vector3(a.x, 0, b.z))]), col)


## The goal of whoever is on screen. On the small map it waits at the edge when it is further away.
func _goal(edge: float) -> void:
	var t := g.mission.target(g.active)
	if t == Vector3.INF or (t.x > 200.0) != (below() and not full):
		return
	var p := to_map(t)
	if edge > 0.0 and p.distance_to(mid) > edge:
		p = mid + (p - mid).limit_length(edge)
	var s := 9.0 + sin(clock * 4.0) * 1.5
	for m: Array in [[s + 3.0, Color(0, 0, 0, 0.8)], [s, GOAL]]:
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -m[0]), p + Vector2(m[0], 0), p + Vector2(0, m[0]), p + Vector2(-m[0], 0)]), m[1])
	if edge <= 0.0:
		draw_arc(p, 19.0 + 5.0 * fposmod(clock, 1.0), 0, TAU, 40, Color(GOAL, 1.0 - fposmod(clock, 1.0)), 2.5, true)


func _draw_full() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.015, 0.022, 0.03, 0.93))
	var rtl := Settings.rtl()
	turn = PI
	k = (size.y - 44.0) / 900.0
	mid = Vector2(size.x * 0.5, size.y * 0.5)
	c = Vector2(4, -385)
	var land := Rect2(mid.x - 190, 12, 380, size.y - 24)
	draw_style_box(Hud.box(GROUND, 12), land)
	_street_clipped(land)
	_goal(0.0)
	_people()
	# names of the junctions, all on the reading side
	for i in Signals.Z.size():
		var p := to_map(City.at(0, Signals.Z[i]))
		var t := tr("MAP_CENTRAL") if i == 0 else tr("LS_J_" + NAMES[i])
		_name(t, p.y, i == 0, rtl)
	_name(tr("MAP_BRIDGE"), to_map(City.at(0, -787)).y, true, rtl)
	_side(tr("LS_J_VESPER"), to_map(Vector3(-109, 0, 0)), true)
	_side(tr("LS_J_NINTH"), to_map(Vector3(109, 0, 0)), false)
	_legend(rtl)


func _street_clipped(land: Rect2) -> void:
	# the sea is drawn to the edges of the card only
	draw_rect(Rect2(land.position.x, to_map(Vector3(0, 0, -852)).y, land.size.x, 130.0 * k), WATER)
	for i in Signals.Z.size():
		var e := Portals.end_x(i)
		_line(Vector3(-e, 0, Signals.Z[i]), Vector3(e, 0, Signals.Z[i]), 16.0, ROAD)
	var pts := PackedVector2Array()
	var z := 84.0
	while z > -860.0:
		pts.append(to_map(City.at(0, z)))
		z -= 15.0
	draw_polyline(pts, ROAD, 18.0 * k, true)
	var goal := g.mission.target(g.active)
	if goal != Vector3.INF and goal.x < 200.0:
		var me: Vector3 = (g.resp as Node3D if g.in_car else g.ethan as Node3D).global_position
		if me.distance_to(goal) > 20.0:
			var way := PackedVector2Array()
			for i in 31:
				way.append(to_map(City.at(0, lerpf(me.z, goal.z, i / 30.0))))
			draw_polyline(way, Color(GOAL, 0.8), 4.5, true)
	for i in Signals.Z.size():
		var s: int = g.signals.state[i]
		var p := to_map(City.at(0, Signals.Z[i]))
		draw_circle(p, 8.0, Color(0.04, 0.05, 0.06), true, -1, true)
		if s == Signals.GO:
			draw_circle(p, 5.5, Color("35d08a"), true, -1, true)
		else:
			draw_rect(Rect2(p - Vector2(6, 2.2), Vector2(12, 4.4)), Color("e2603c") if s == Signals.STOP else Color(0.5, 0.53, 0.55))


func _name(t: String, y: float, strong: bool, rtl: bool) -> void:
	var fs := 23 if strong else 20
	var font_ := bold if strong else f
	var w := font_.get_string_size(t, 0, -1, fs).x
	var x := mid.x - 205.0 - w if not rtl else mid.x + 205.0
	draw_string(font_, Vector2(x, y + fs * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 1.0 if strong else 0.82))


func _side(t: String, p: Vector2, left: bool) -> void:
	var w := f.get_string_size(t, 0, -1, 17).x
	draw_string(f, p + Vector2(0.0 if left else -w, -12), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 1, 1, 0.8))


## What the marks mean, and where to go now, on the side that has no names.
func _legend(rtl: bool) -> void:
	var s: Rect2 = g.hud.safe()
	var x := s.position.x + 16.0 if rtl else mid.x + 225.0
	var w := mid.x - 225.0 - s.position.x - 16.0 if rtl else s.end.x - mid.x - 240.0
	var put := func(t: String, size_: int, font_: Font, col: Color, in_: float) -> void:
		for part: String in _wrap(t, font_, size_, w - in_):
			var tw := font_.get_string_size(part, 0, -1, size_).x
			draw_string(font_, Vector2(x + w - in_ - tw if rtl else x + in_, ly), part, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, col)
			ly += size_ * 1.35
	draw_string(bold, Vector2(x + w - bold.get_string_size(tr("MAP_TITLE"), 0, -1, 40).x if rtl else x, 60), tr("MAP_TITLE"), HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color.WHITE)
	ly = 118.0
	var goal: String = g.hud.objective.text
	if goal != "":
		put.call(tr("MAP_GOAL"), 19, f, GOAL, 0.0)
		put.call(goal, 25, bold, Color.WHITE, 0.0)
		ly += 18.0
	var dot := func(t: String, draw_: Callable) -> void:
		draw_.call(Vector2(x + w - 12.0 if rtl else x + 12.0, ly - 7.0))
		put.call(t, 20, f, Color(1, 1, 1, 0.88), 34.0)
		ly += 9.0
	dot.call(tr("NAME_ETHAN"), func(p: Vector2) -> void: _arrow(p, turn, ETHAN, true))
	dot.call(tr("MAP_NOAH"), func(p: Vector2) -> void: _arrow(p, NAN, Hud.COLORS.noah, false))
	dot.call(tr("MAP_GOAL"), func(p: Vector2) -> void: draw_colored_polygon(PackedVector2Array([p + Vector2(0, -9), p + Vector2(9, 0), p + Vector2(0, 9), p + Vector2(-9, 0)]), GOAL))
	draw_string(f, Vector2(x + w - f.get_string_size(tr("MAP_CLOSE"), 0, -1, 18).x if rtl else x, size.y - 36), tr("MAP_CLOSE"), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.65))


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
