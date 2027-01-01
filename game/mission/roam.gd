class_name Roam
extends Node
## Free roam: no mission, the whole city is open. Ethan walks or drives anywhere, finds places, and can set a destination on the map.

## Places worth finding: name, where it counts as found, and how close
const PLACES := [
	["PLACE_EXCHANGE", Vector3(-9, 0, -28), 26.0], ["PLACE_PARK", Vector3(-88, 0, -388), 30.0], ["PLACE_TOWER", Vector3(98, 0, -148), 34.0], ["PLACE_WHEEL", Vector3(-398, 0, -230), 24.0],
	["PLACE_PLANET", Vector3(-230, 0, -605), 30.0], ["PLACE_LANTERNS", Vector3(160, 0, -288), 40.0], ["PLACE_CRANES", Vector3(110, 0, 158), 42.0], ["PLACE_PIER", Vector3(-40, 0, 198), 16.0],
	["PLACE_LIGHT", Vector3(-300, 0, 164), 26.0], ["MAP_BRIDGE", Vector3(0, 0, -787), 34.0],
]
const FILE := "user://places.json"

var g: Game
var on := false
var found := {}
var goal := Vector3.INF     ## a destination picked on the map
var sky_t := 0.0
var sky_to := 1.0
var place_t := 0.0


func _ready() -> void:
	if FileAccess.file_exists(FILE):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if d is Dictionary:
			found = d
	Controls.action.connect(_action)


func begin() -> void:
	g.mission.stop()
	g.mission.i = -1
	g.mission.step = {}
	g.mission.phase = ""
	g.stage_reset()
	on = true
	goal = Vector3.INF
	g.active = "ethan"
	g.hud.active = "ethan"
	g.hud.can_switch = false
	g.hud.cine_to = 0.0
	g.hud.roam = true
	g.traffic.clear()
	g.cruise.free = true
	g.cruise.clear()
	g.signals.all(Signals.GO)
	g.teen.visible = false
	g.teen.solid = false
	for w in g.walkers:
		w.put(Vector3(0, -30, 0), 0.0)
	g.ethan.put(Vector3(9.3, 0.16, 24), PI)
	g.resp.put(City.at(5.2, 14.0), PI)
	g.resp.beacon = 0.0
	g.show_place("street")
	g._follow()
	g.city.set_weather(0.0)
	sky_t = 0.0
	sky_to = 1.0
	g.cruise.fill.call_deferred()
	Sfx.music("mus_walk")
	_objective()
	var t := Controls.device == "touch"
	g.hud.set_hint(g.tr("HINT_ROAM" if t else "HINT_KEY_ROAM"), 9.0)


func end() -> void:
	on = false
	g.hud.roam = false
	g.cruise.free = false


func _objective() -> void:
	g.hud.set_objective(tr("ROAM_FOUND").format({"n": found.size(), "total": PLACES.size()}))


func me() -> Node3D:
	return g.resp as Node3D if g.in_car else g.ethan as Node3D


## Where the map and the marker point: the picked destination, or the nearest place that has not been found.
func target() -> Vector3:
	if goal != Vector3.INF:
		return goal
	var best := 1e9
	var out := Vector3.INF
	for p: Array in PLACES:
		var d := me().global_position.distance_to(p[1])
		if not found.has(p[0]) and d < best:
			best = d
			out = p[1]
	return out


func _name_of(t: Vector3) -> String:
	for p: Array in PLACES:
		if p[1] == t:
			return tr(p[0])
	return tr("MAP_PICKED") if t == goal else ""


func _process(delta: float) -> void:
	if not on or not g.playing:
		return
	var at := me().global_position
	# the day goes from gold to a rainy night and back
	sky_t += delta
	if sky_t > 150.0:
		sky_t = 0.0
		g.city.turn_weather(sky_to, 110.0)
		sky_to = 1.0 - sky_to
	place_t -= delta
	if place_t < 0.0:
		place_t = 0.3
		for p: Array in PLACES:
			if not found.has(p[0]) and Vector2(at.x - p[1].x, at.z - p[1].z).length() < p[2]:
				found[p[0]] = true
				var f := FileAccess.open(FILE, FileAccess.WRITE)
				if f:
					f.store_string(JSON.stringify(found))
				Sfx.play("ok", 0.6)
				g.hud.show_title(tr(p[0]), tr("ROAM_FOUND").format({"n": found.size(), "total": PLACES.size()}), 2.6)
				_objective()
		if goal != Vector3.INF and Vector2(at.x - goal.x, at.z - goal.z).length() < 12.0:
			goal = Vector3.INF
			g.hud.toast(tr("ROAM_ARRIVED"))
		_walkers(at)
		if g.trail.size() > 400:
			g.trail.clear()
			g.trail_len.clear()
	var t := target()
	g.hud.mark = t + Vector3(0, 3.0, 0) if t != Vector3.INF else Vector3.INF
	g.hud.mark_name = _name_of(t)
	var act := ""
	if g.in_car:
		act = tr("ACT_EXIT_CAR") if absf(g.resp.speed) < 2.0 else ""
	elif not g.ethan.down and _near_car():
		act = tr("ACT_ENTER_CAR")
	g.hud.set_act(act)


func _near_car() -> bool:
	return g.ethan.global_position.distance_to(g.resp.global_position) < 3.6


func _action(n: String) -> void:
	if not on or n != "act" or not g.playing or get_tree().paused or g.ethan.down:
		return
	if g.in_car:
		if absf(g.resp.speed) < 2.0:
			_get_out()
	elif _near_car():
		g.in_car = true
		g.ethan.visible = false
		g.ethan.solid = false
		Sfx.play("door", 0.8)
		g._follow()


func _get_out() -> void:
	var f := g.resp.forward()
	var left := Vector3(f.z, 0, -f.x)
	var at := g.resp.global_position
	var space := g.ethan.get_world_3d().direct_space_state
	for side: Vector3 in [left * 1.75, -left * 1.75, -f * 3.6, f * 3.6]:
		var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 1, 0), at + side * 1.35 + Vector3(0, 1, 0), 1 | 4, [g.resp.get_rid()])
		if space.intersect_ray(q).is_empty():
			g.resp.speed = 0.0
			g.in_car = false
			g.ethan.visible = true
			g.ethan.solid = true
			g.ethan.put(at + side + Vector3(0, 0.18, 0), g.resp.yaw)
			Sfx.play("door", 0.8)
			g._follow()
			return


## Run over: he wakes up on the nearest pavement.
func hit() -> void:
	g.hud.release_all()
	g.hud.show_title(tr("LS_HIT_TITLE"), "", 2.2)
	await get_tree().create_timer(2.4, false).timeout
	if not on:
		return
	g.hud.fade(1.0, 3.0)
	await get_tree().create_timer(0.45, false).timeout
	if not on:
		return
	var p := g.ethan.global_position
	var n: Array = g.cruise._snap(p)
	var c: Vector3 = n[0]
	var d := p - c
	d.y = 0.0
	if (n[1] as Vector2i).x == (n[2] as Vector2i).x:
		p = c + Vector3(9.6 * (1.0 if d.x >= 0.0 else -1.0), 0.2, 0)
	else:
		p = c + Vector3(0, 0.2, 8.4 * (1.0 if d.z >= 0.0 else -1.0))
	g.health = 1.0
	g.ethan.put(p, g.ethan.yaw)
	g._follow()
	g.hud.fade(0.0, 2.0)


## Keeps the few people of the city on the pavements around the player. They only move where nobody is looking.
func _walkers(at: Vector3) -> void:
	for i in g.walkers.size():
		var w := g.walkers[i]
		if w.global_position.distance_to(at) < 78.0 and w.global_position.y > -5.0:
			continue
		if w.global_position.y > -5.0 and not g.cruise.unseen(w.global_position, 0.6):
			continue
		for _try in 3:
			var a := randf() * TAU
			var n: Array = g.cruise._snap(at + Vector3(cos(a), 0, sin(a)) * randf_range(28.0, 64.0))
			if (n[1] as Vector2i).x != (n[2] as Vector2i).x:
				continue
			var x: float = g.cruise.avenues[(n[1] as Vector2i).x]
			var z: float = clampf(n[0].z, -690.0, 110.0)
			var side := 1.0 if randf() < 0.5 else -1.0
			var p := City.at(x + side * 10.0, z, 0.17)
			if p.distance_to(at) > 20.0 and g.cruise.unseen(p, 0.6):
				w.put(p, 0.0 if randf() < 0.5 else PI)
				w.visible = true
				w.solid = true
				w.set_meta("lane", x + side * 10.0)
				break


func steer_walkers() -> void:
	for w in g.walkers:
		if w.global_position.y < -5.0 or not w.has_meta("lane"):
			continue
		var z := w.global_position.z
		var dir := signf(cos(w.yaw))
		if z > 108.0:
			dir = -1.0
		elif z < -694.0:
			dir = 1.0
		var x := City.at(w.get_meta("lane"), z).x
		w.wish = Vector3(clampf((x - w.global_position.x) * 0.5, -0.5, 0.5), 0, dir).normalized()
		w.wish_run = false
