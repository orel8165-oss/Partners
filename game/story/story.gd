class_name Story
extends Mission
## Runs every mission except Lost Signal. They are written in data/story/play/*.txt and compiled to ch1.json to ch5.json by tools/play.py.
## A mission is a row of scenes. A scene says where everybody is, so a save is only the mission and the scene.

const FILE := "user://story.json"
const ORDER := ["1.1", "1.2", "1.3", "1.4", "1.5", "1.6", "1.7", "2.1", "2.2", "2.3", "2.4", "2.5", "2.6", "2.7", "3.1", "3.2", "3.3", "3.4", "3.5", "3.6", "3.7", "3.8",
	"4.1", "4.2", "4.3", "4.4", "4.5", "4.6", "4.7", "4.8", "5.1", "5.2", "5.3", "5.4", "5.5", "5.6", "5.7", "5.8"]
const HONEST := ["house", "photo", "victoria", "share", "messages", "car", "file"]
## People who are heard and never seen, or are seen under another name
const SAME := {"queue": "walker_b", "tech": "walker_c", "leader": "guard", "pram": "walker_a", "oldman": "walker_d"}

static var file := FILE
var choices := {}        ## remembered from mission to mission. 0 is always the honest or brave option
var reached := "1.1"
var all: Dictionary = {}
var id := ""
var mission := {}
var scene := {}
var tries := 0           ## how often this scene was lost, to make it kinder
var places := {}
var navs := {}
var cast := {}
var where := {}
var riding: Array[String] = []
var shown := "street"
var guards: Array[Guard] = []
var walks := {}
var left: Array = []     ## what is still to be found in a find step
var puzzle: Puzzle
var target_node: Node3D
var target_path := PackedVector3Array()
var target_s := 0.0
var target_speed := 0.0
var close_t := 0.0
var life := 1.0
var clock_len := 0.0
var ride: Car
var own_resp: Car
var out := false         ## true while the stage is ours
var moth: Node3D
var props: Array[Node3D] = []
var outdoor_t := 0.0
var person_way := {}
var grown: Actor


func _ready() -> void:
	load_progress()
	Controls.action.connect(_action)
	g.hud.picked.connect(_picked)


func load_progress() -> void:
	choices = {}
	reached = "1.1"
	if FileAccess.file_exists(file):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
		if d is Dictionary:
			for k: String in d.get("choices", {}):
				choices[k] = int(d.choices[k])
			reached = d.get("reached", "1.1")


func keep() -> void:
	var f := FileAccess.open(file, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"choices": choices, "reached": reached}))


func _open() -> void:
	if not all.is_empty():
		return
	for n in range(1, 6):
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://story/ch%d.json" % n))
		for m: Dictionary in d.missions:
			all[m.id] = m
		speakers.merge(d.speakers)


func start_over() -> void:
	choices = {}
	keep()
	play("1.1")


## Starts a mission, from a scene that was reached before if there is one.
func play(n: String, at := 0) -> void:
	_open()
	if g.mission != self:
		g.mission.stop()
	_take_stage()
	id = n
	mission = all[n]
	steps = mission.steps
	if ORDER.find(n) > ORDER.find(reached):
		reached = n
		keep()
	tries = 0
	running = true
	queue.clear()
	_end_line()
	_clear_cast()
	_enter(at)


func begin() -> void:
	play(id)


func retry() -> void:
	var n := i
	while n > 0 and steps[n].t != "scene":
		n -= 1
	_drop_puzzle()
	queue.clear()
	_end_line()
	running = true
	_enter(n)


func save() -> void:
	saved_t = 0.0
	if not running or phase == "failed":
		return
	var n := i
	while n > 0 and steps[n].t != "scene":
		n -= 1
	Save.write({"now": {"mission": id, "scene": n, "step": 0}, "checkpoint": {}})


func stop() -> void:
	super.stop()
	_drop_puzzle()
	if out:
		_give_back()


# borrowing the stage from Lost Signal, and giving it back

func _take_stage() -> void:
	_drop_puzzle()
	if out:
		return
	out = true
	g.mission = self
	g.stage_reset()
	g.traffic.clear()
	g.cruise.free = true
	g.cruise.clear()
	own_resp = g.resp
	own_resp.put(Vector3(0, -40, 300), 0.0)
	own_resp.visible = false
	own_resp.set_physics_process(false)
	g.ethan.reparent(g)
	g.ethan.process_mode = Node.PROCESS_MODE_PAUSABLE
	g.teen.visible = false
	g.teen.solid = false
	g.vault.visible = false
	g.vault.process_mode = Node.PROCESS_MODE_DISABLED
	for w in g.walkers:
		w.put(Vector3(0, -30, 0), 0.0)
	g.luis.put(Vector3(0, -30, 0), 0.0)


func _give_back() -> void:
	out = false
	_young(false)
	_clear_cast()
	for p: Place in places.values():
		p.queue_free()
	places.clear()
	navs.clear()
	if ride:
		ride.queue_free()
		ride = null
	g.resp = own_resp
	g.cruise.others = [own_resp, g.amb]
	g.cruise.make_room(Vector3.INF)
	own_resp.visible = true
	own_resp.set_physics_process(true)
	g.cruise.free = false
	g.cruise.dark = false
	g.city.power = 1.0
	g.vault.process_mode = Node.PROCESS_MODE_PAUSABLE
	g.street.process_mode = Node.PROCESS_MODE_PAUSABLE
	g.ethan.reparent(g.street)
	g.ethan.process_mode = Node.PROCESS_MODE_INHERIT
	g.noah.process_mode = Node.PROCESS_MODE_PAUSABLE
	g.hud.map.show()
	g.hud.map_ring.show()
	g.hud.live = g.playing
	g.in_car = false
	g.mission = g.signal_mission


func _clear_cast() -> void:
	for a: Actor in cast.values():
		if is_instance_valid(a):
			a.queue_free()
	cast.clear()
	where.clear()
	walks.clear()
	riding.clear()
	_clear_scene()


func _clear_scene() -> void:
	for x in guards:
		if x.eye:
			x.eye.queue_free()
		elif is_instance_valid(x.cone):
			x.cone.queue_free()
	guards.clear()
	for p in props:
		if is_instance_valid(p):
			p.queue_free()
	props.clear()
	if is_instance_valid(target_node):
		target_node.queue_free()
	target_node = null
	if is_instance_valid(moth):
		moth.queue_free()
	moth = null
	g.hud.life = -1.0


static func glow(c: Color, k := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(c.r * k, c.g * k, c.b * k)
	return m


# who and where

## The night of the pier is played as Ethan at seventeen.
func _young(on: bool) -> void:
	if on == (g.ethan.id == "ethan17"):
		return
	if on:
		grown = g.ethan
		grown.put(Vector3(0, -40, 0), 0.0)
		grown.visible = false
		grown.process_mode = Node.PROCESS_MODE_DISABLED
		g.ethan = Actor.make("ethan17")
		g.ethan.process_mode = Node.PROCESS_MODE_PAUSABLE
		g.add_child(g.ethan)
	else:
		g.ethan.queue_free()
		g.ethan = grown
	g.traffic.people[0] = g.ethan


func _brother(n: String) -> Actor:
	return g.ethan if n == "ethan" else (g.noah if n == "noah" else null)


## Somebody who is in the scene right now, or null.
func person(n: String) -> Actor:
	n = SAME.get(n, n)
	if where.get(n, "") == "":
		return null
	return _brother(n) if _brother(n) else cast.get(n)


func _make(n: String) -> Actor:
	var b := _brother(n)
	if b:
		return b
	if not cast.has(n):
		var a := Actor.make(n.get_slice("#", 0), 0.6)
		a.name = n.replace("#", "_")
		a.process_mode = Node.PROCESS_MODE_PAUSABLE
		g.add_child(a)
		cast[n] = a
	return cast[n]


## Guards and passers-by, who share a face.
func extra(n: String, k: int) -> Actor:
	return _make("%s#%d" % [n, k])


func stage(a: Actor, at: Vector3, yaw: float, place: String) -> void:
	var n := _name(a)
	where[n] = place
	a.remove_meta("film")
	a.scale = Vector3.ONE
	a.solid = true
	a.act("")
	a.hush()
	a.gaze.looking = false
	a.put(at, yaw)
	walks.erase(n)


func _name(a: Actor) -> String:
	if a == g.ethan:
		return "ethan"
	if a == g.noah:
		return "noah"
	return cast.find_key(a)


## A mark of this place ("desk"), of another ("kitchen.desk"), the car, or a point in the city ("-312,40,180").
func spot(s: String) -> Dictionary:
	if s == "car":
		# the nearer door
		var f := g.resp.forward()
		var l := Vector3(f.z, 0, -f.x)
		if (actor().global_position - g.resp.global_position).dot(l) < 0.0:
			l = -l
		return {"at": g.resp.global_position + l * 1.9, "yaw": atan2(-l.x, -l.z)}
	if person(s):
		return {"at": person(s).global_position, "yaw": person(s).yaw}
	if s.contains(","):
		var v := s.split_floats(",")
		var at: Vector3 = City.at(v[0], v[1], 2.6) if scene.place == "street" else places[scene.place].position + Vector3(v[0], 0.0, v[1])
		if scene.place == "street":
			var q := PhysicsRayQueryParameters3D.create(at, at + Vector3(0, -6, 0), 1)
			var r := g.get_world_3d().direct_space_state.intersect_ray(q)
			at.y = r.position.y if r else 0.16
		return {"at": at, "yaw": deg_to_rad(v[2]) if v.size() > 2 else 0.0}
	var p: Place = places[_place_of(s)]
	s = s.get_slice(".", s.get_slice_count(".") - 1)
	return {"at": p.at(s), "yaw": p.yaw(s)}


func _place_of(s: String) -> String:
	return s.get_slice(".", 0) if s.contains(".") and not s.contains(",") else scene.place


func way(from: Vector3, to: Vector3) -> PackedVector3Array:
	for n: String in places:
		if absf(places[n].position.x - from.x) < 145.0:
			var key := "%s:%d" % [n, roundi(from.y)]
			if not navs.has(key):
				navs[key] = Nav.make(places[n], from.y)
			return navs[key].path(from, to)
	return PackedVector3Array([to])


## Walks a person along a path, dropping the points they have passed. True at the end.
func step_along(a: Actor, path: PackedVector3Array, pace := 1.0, run := false) -> bool:
	var p := a.global_position
	while path.size() > 1 and Vector2(p.x - path[0].x, p.z - path[0].z).length() < 0.5:
		path.remove_at(0)
	if path.is_empty():
		return true
	var d := path[0] - p
	d.y = 0.0
	if path.size() == 1 and d.length() < 0.3:
		a.wish = Vector3.ZERO
		path.clear()
		return true
	a.wish = d.normalized() * pace
	a.wish_run = run
	return false


## Draws only the place on screen, and lets only the people in it move.
func show_place(n: String) -> void:
	if n == "":
		n = shown
	shown = n
	g.place = n
	var up := n == "street"
	g.street.visible = up
	g.street.process_mode = Node.PROCESS_MODE_PAUSABLE if up else Node.PROCESS_MODE_DISABLED
	g.vault.visible = false
	g.hud.map.visible = up and scene.get("map", 1) == 1
	g.hud.map_ring.visible = g.hud.map.visible
	for k: String in places:
		places[k].visible = k == n
	if up:
		g.city.world_env.environment = g.city.env
		g.city._apply()
	else:
		g.city.world_env.environment = places[n].env
		places[n].enter()
	for w: String in cast.keys() + ["ethan", "noah"]:
		_see(w)
	if ride:
		ride.visible = n == scene.place
		ride.process_mode = Node.PROCESS_MODE_PAUSABLE if ride.visible else Node.PROCESS_MODE_DISABLED
	if is_instance_valid(moth):
		moth.visible = where.get("noah", "") == n and not "noah" in riding


func _see(w: String) -> void:
	var a: Actor = _brother(w) if _brother(w) else cast[w]
	var on: bool = where.get(w, "") == shown
	a.visible = on and not w in riding
	a.solid = a.visible and not a.has_meta("film")
	a.process_mode = Node.PROCESS_MODE_PAUSABLE if on else Node.PROCESS_MODE_DISABLED


func activate(w: String) -> void:
	g.active = w
	g.hud.active = w
	show_place(where.get(w, shown))


func actor() -> Actor:
	return g.ethan if g.active == "ethan" else g.noah


# going through the steps

func ok(c: String) -> bool:
	if c == "":
		return true
	for part in c.split("&"):
		var no := part.contains("!=")
		var kv := part.split("!=" if no else "=")
		# the gentle ending needs Julian's record and brothers who mostly told each other the truth
		var v := str(honest() >= 4 and choices.get("record", 0) == 0).to_lower() if kv[0] == "open" else str(choices.get(kv[0], 0))
		if (v == kv[1]) == no:
			return false
	return true


func honest() -> int:
	return HONEST.filter(func(k: String) -> bool: return choices.get(k, 0) == 0).size()


func _next() -> void:
	var n := i + 1
	while n < steps.size() and not ok(steps[n].get("if", "")):
		n += 1
	if n < steps.size():
		_enter(n)
	else:
		_over()


func _over() -> void:
	var k := ORDER.find(id)
	running = false
	g.rig.shot = {}
	g.hud.reset()
	if k == ORDER.size() - 1:
		Save.clear()
		finished.emit()
		return
	g.hud.fader.color.a = 1.0
	g.hud.fade(0.0, 1.0)
	g.play(ORDER[k + 1])


func _enter(n: int, _restored := false) -> void:
	i = n
	step = steps[n]
	step.id = "%s#%d" % [id, n]
	step.type = step.t
	t = 0.0
	hold = 0.0
	idle_t = 0.0
	said = 0
	phase = "main"
	clock_len = 0.0
	g.hud.ask([])
	g.hud.set_act("")
	g.hud.life = -1.0
	var talk: bool = step.t in ["say", "choice", "wide", "card"]
	step.cine = talk
	if step.t == "scene":
		_scene()
		return
	if step.t == "fx":
		for e: Array in step.do:
			fx(e)
		_next()
		return
	g.hud.cine_to = 1.0 if talk else 0.0
	if talk:
		g.stand_still()
		for w: String in where:
			if not w in walks and person(w):
				person(w).wish = Vector3.ZERO
		g.shot_actor = ""
		if step.t == "say":
			_turn_to_each_other()
	else:
		release()
		if step.has("who") and where.get(step.who, "") == "":
			push_warning("%s is not in the scene at %s" % [step.who, step.id])
	queue.append_array(_lines_of(step))
	if step.has("obj"):
		objectives[step.get("who", g.active)] = step.obj
	match step.t as String:
		"wide":
			show_place(step.get("place", scene.place))
			var c: Dictionary = spot(step.look)
			var f: Array = step.cam
			var base: Vector3 = c.at
			g.rig.hold(base + Vector3(f[0], f[1], f[2]), base + Vector3(0, step.get("up", 1.2), 0), step.get("fov", 48.0))
		"choice":
			frame(step.who)
			_ask()
		"quiz":
			_ask()
		"find":
			left = step.spots.duplicate(true)
		"puzzle":
			_open_puzzle()
		"chase":
			_start_chase()
		"go":
			if step.has("lead"):
				walks[step.lead] = []
		"card":
			g.hud.show_title(tr(step.title), tr(step.sub), 0.0)
	if step.has("time"):
		clock_len = float(step.time) * (1.0 + 0.3 * mini(tries, 4))
		life = 1.0
	_refresh()


func _lines_of(s: Dictionary) -> Array:
	var q: Array = []
	for l: Variant in s.get("lines", []):
		if l is Dictionary:
			if ok(l["if"]):
				q.append(l.get("fx", l.get("key")))
		else:
			q.append(l)
	return q


func _scene() -> void:
	var s := step
	scene = s
	_clear_scene()
	walks.clear()
	riding.clear()
	left.clear()
	where.clear()
	g.in_car = false
	_young(s.get("young", false))
	for a: Actor in cast.values():
		a.put(Vector3(0, -40, 0), 0.0)
	_load_places()
	g.hud.fader.color.a = 1.0
	g.hud.fade(0.0, 1.3)
	var outside: bool = s.place == "street"
	if outside:
		g.street.process_mode = Node.PROCESS_MODE_PAUSABLE
		g.city.set_weather(s.get("rain", 0.0))
		g.cruise.dark = s.get("dark", false)
		g.signals.all(Signals.OFF if g.cruise.dark else Signals.GO)
		g.city.power = 0.0 if g.cruise.dark else 1.0
		g.cruise.clear()
		if not s.get("empty", false):
			g.cruise.fill.call_deferred()
	else:
		g.city.power = 1.0
		places[s.place].dim(s.get("dim", 1.0))
	_take_car(s.get("car", []))
	for c: Dictionary in s.cast:
		if not ok(c.get("if", "")):
			continue
		var at := spot(c.at)
		var a := _make(c.who)
		stage(a, at.at, at.yaw, _place_of(c.at))
		if c.has("clip"):
			a.act(c.clip)
	for d: Dictionary in s.get("guards", []):
		guards.append(Guard.make(self, d, guards.size()))
	if s.get("moth", false):
		moth = drone(0.8)
	g.active = s.who
	activate(s.who)
	if s.get("ride", false):
		fx(["ride"])
	if s.has("music"):
		Sfx.music(s.music)
	if s.get("title", false):
		g.hud.show_title(tr(mission.title), tr(mission.when), 3.6)
	g._follow()
	objectives = {"ethan": "", "noah": ""}
	save()
	_next()


func _load_places() -> void:
	var need := {}
	for s: Dictionary in steps:
		if s.t == "scene":
			for p: String in s.places:
				need[p] = true
	for p: String in places.keys():
		if not need.has(p):
			places[p].queue_free()
			places.erase(p)
			for k: String in navs.keys():
				if k.begins_with(p + ":"):
					navs.erase(k)
	for p: String in need:
		if not places.has(p):
			var slot := 0
			while places.values().any(func(q: Place) -> bool: return q.position.x == 2000.0 + 320.0 * slot):
				slot += 1
			var q := Place.make(p, Vector3(2000.0 + 320.0 * slot, 0, 0))
			q.process_mode = Node.PROCESS_MODE_PAUSABLE
			g.add_child(q)
			places[p] = q


func _take_car(c: Array) -> void:
	if ride and (c.is_empty() or ride.kind != c[0]):
		ride.queue_free()
		ride = null
	if c.is_empty():
		g.resp = own_resp
		g.cruise.others = [own_resp, g.amb]
		g.cruise.make_room(Vector3.INF)
		return
	if ride == null:
		ride = Car.make(c[0], Color(c[1]))
		ride.process_mode = Node.PROCESS_MODE_PAUSABLE
		g.add_child(ride)
	ride.put(City.at(c[2], c[3], 0.0) if scene.place == "street" else places[scene.place].position + Vector3(c[2], 0, c[3]), deg_to_rad(c[4]))
	ride.top = c[5] if c.size() > 5 else 25.0
	ride.beacon = 1.0 if c[0] in ["responder", "ambulance"] else 0.0
	g.resp = ride
	g.cruise.others = [ride, g.amb]
	g.cruise.make_room(ride.global_position)


## People in the car are heard as if they sit beside the player.
func close_by(w: String) -> bool:
	return w in riding


func _who() -> String:
	return step.get("who", g.active)


func _refresh() -> void:
	if i < 0 or not running:
		return
	g.hud.active = g.active
	var mine := _who() == g.active
	g.hud.can_switch = not step.get("cine", false) and not mine and where.get(_who(), "") != ""
	if step.get("cine", false):
		return
	if mine:
		g.hud.set_objective(_obj_text(objectives.get(g.active, "")))
		if step.has("hint") and t < 0.5:
			_hint(step.hint)
	else:
		g.hud.set_objective(tr("LS_OBJ_SWITCH").format({"name": tr("NAME_" + _who().to_upper())}))
		_switch_hint(_who())


func _obj_text(k: String) -> String:
	if k == "":
		return ""
	if step.t == "find" and step.spots.size() > 1:
		return "%s  %d/%d" % [tr(k), step.spots.size() - left.size(), step.spots.size()]
	return tr(k)


## Everything in the step is done. The last words are heard before a cut.
func _finish() -> void:
	g.hud.set_act("")
	queue.append_array(_after_lines())
	phase = "after"


func _after_lines() -> Array:
	return _lines_of({"lines": step.get("after", [])})


func _cut_next() -> bool:
	var n := i + 1
	while n < steps.size() and (steps[n].t == "fx" or not ok(steps[n].get("if", ""))):
		n += 1
	return n >= steps.size() or steps[n].t in ["scene", "say", "choice", "wide", "card", "puzzle", "quiz"]


func tick(delta: float) -> void:
	if not running:
		return
	t += delta
	while line == "" and not queue.is_empty() and queue[0] is Array:
		fx(queue.pop_front())
	_lines(delta)
	g.hud.mark = Vector3.INF
	g.hud.mark_name = ""
	_moth_fly(delta)
	if phase == "failed":
		if t > 1.9:
			g.fail_reload()
		return
	if phase == "after":
		g.hud.set_act("")
		if quiet() or not _cut_next():
			_next()
		return
	var mine := _who() == g.active
	if clock_len > 0.0:
		life -= delta / clock_len
		g.hud.life = life
		if life <= 0.0:
			fail("STORY_LATE")
			return
	if g.ethan.visible and g.ethan.global_position.y < -12.0 and g.active == "ethan" or g.noah.visible and g.noah.global_position.y < -12.0 and g.active == "noah":
		fail("STORY_AGAIN")
		return
	var a := actor()
	if not step.cine and not guards.is_empty():
		_watch(a, delta)
		if phase == "failed":
			return
	match step.t as String:
		"say":
			if quiet() and t > 0.5:
				_next()
		"wide", "wait":
			if t > step.get("secs", 2.5) and quiet():
				_next()
		"card":
			if t > step.get("secs", 7.0):
				g.hud.show_title("", "", 0.1)
				_next()
		"go":
			if mine:
				_go(a)
		"use":
			if mine:
				_use_at(a, delta)
			else:
				g.hud.set_act("")
		"find":
			if mine:
				_find(a, delta)
			else:
				g.hud.set_act("")
		"drive":
			_drive_to()
		"chase":
			_chase(delta)


func _near(a: Actor, p: Vector3, r: float) -> bool:
	return Vector2(a.global_position.x - p.x, a.global_position.z - p.z).length() < r


func _go(a: Actor) -> void:
	var p: Vector3 = spot(step.at).at
	g.hud.mark = p + Vector3(0, 1.5, 0)
	if step.has("lead"):
		var n := person(step.lead)
		if Vector2(n.global_position.x - p.x, n.global_position.z - p.z).length() > 1.8:
			g.hud.mark = n.head() + Vector3(0, 0.45, 0)
			return
	if _near(a, p, step.get("r", 1.6)):
		if step.has("bring") and not _near(person(step.bring), p, 4.5):
			return
		_finish()


func _use_at(a: Actor, delta: float) -> void:
	var s := spot(step.at)
	var p: Vector3 = s.at
	if phase == "busy":
		hold += delta
		if hold > 0.75:
			a.act("")
			_finish()
		return
	var near := _near(a, p, step.get("r", 1.35))
	var long: float = step.get("hold", 0.0)
	g.hud.mark = Vector3.INF if near else p + Vector3(0, 1.4, 0)
	g.hud.set_act(tr(step.verb) if near else "", hold / long if long > 0.0 else 0.0)
	if long <= 0.0:
		return
	if near and Controls.down("act"):
		if a.held_clip != _clip(a, step.get("clip", "reach")):
			a.act(_clip(a, step.get("clip", "reach")))
			a.turn_to = s.yaw
		hold += delta
		creak -= delta
		if creak < 0.0 and step.has("sfx"):
			creak = 1.3
			Sfx.play(step.sfx, 0.5, randf_range(0.9, 1.1))
		if hold >= long:
			a.act("")
			_finish()
	else:
		if hold > 0.0 and a.held_clip == _clip(a, step.get("clip", "reach")):
			a.act("")
		hold = maxf(hold - delta * 0.5, 0.0)


func _clip(a: Actor, n: String) -> String:
	return n if a.anim.has_animation(n) else "reach"


func _find(a: Actor, delta: float) -> void:
	if phase == "busy":
		hold += delta
		if hold > 0.7:
			a.act("")
			phase = "main"
			hold = 0.0
			if left.is_empty():
				_finish()
		return
	var best: Dictionary = {}
	var d := INF
	for s: Dictionary in left:
		var k := a.global_position.distance_to(spot(s.at).at)
		if k < d:
			d = k
			best = s
	var near: bool = _near(a, spot(best.at).at, 1.35)
	g.hud.mark = Vector3.INF if near else spot(best.at).at + Vector3(0, 1.3, 0)
	g.hud.set_act(tr(step.verb) if near else "")


func _drive_to() -> void:
	var p := spot(step.at).at as Vector3
	g.hud.mark = p + Vector3(0, 2.5, 0)
	if not g.in_car:
		return
	var car := g.resp.global_position
	if Vector2(car.x - p.x, car.z - p.z).length() < step.get("r", 13.0):
		_finish()


func target(who: String) -> Vector3:
	if not running or phase != "main" or _who() != who or step.cine or shown != "street":
		return Vector3.INF
	match step.t as String:
		"go", "use", "drive":
			return spot(step.at).at
		"chase":
			return target_node.global_position
		"find":
			return spot(left[0].at).at if not left.is_empty() else Vector3.INF
	return Vector3.INF


# chases: something runs along a path and must not get away

func _start_chase() -> void:
	var pts := PackedVector3Array()
	for s: String in step.path:
		var p: Vector3 = spot(s).at
		if step.get("roads", false) and not pts.is_empty():
			var r := g.cruise.route(pts[-1], p)
			for k in range(1, r.size() - 1):
				pts.append(r[k])
		pts.append(p)
	# the route runs down the middle of the road, so move over to the right-hand lane
	if step.get("roads", false):
		for k in pts.size():
			var d := (pts[mini(k + 1, pts.size() - 1)] - pts[maxi(k - 1, 0)]).normalized()
			pts[k] += Vector3(-d.z, 0, d.x) * 2.0
	target_path = pts
	target_s = step.get("ahead", 0.0)
	target_speed = 0.0
	close_t = 0.0
	life = 1.0
	if is_instance_valid(target_node):
		target_node.queue_free()
	if step.kind == "drone":
		target_node = drone(2.2)
	elif step.kind == "train":
		target_node = Node3D.new()
		for k in 3:
			var b := City._slab(Vector3(2.7, 2.9, 15.0), Vector3(0, 2.0, -16.0 * k), Color(0.8, 0.84, 0.88), 0.0)
			target_node.add_child(b)
			for side: float in [-1.37, 1.37]:
				target_node.add_child(City._slab(Vector3(0.04, 0.9, 13.6), Vector3(side, 2.4, -16.0 * k), Color(1.0, 0.85, 0.6), 1.2))
	else:
		target_node = Mats.vehicle_node(step.kind, Color(step.get("paint", "8a8f94")))
	g.add_child(target_node)
	_place_target(1.0)


func path_len() -> float:
	var n := 0.0
	for k in range(1, target_path.size()):
		n += target_path[k - 1].distance_to(target_path[k])
	return n


func _place_target(delta: float) -> void:
	var s := target_s
	var k := 1
	while k < target_path.size() - 1 and s > target_path[k - 1].distance_to(target_path[k]):
		s -= target_path[k - 1].distance_to(target_path[k])
		k += 1
	var a := target_path[k - 1]
	var b := target_path[k]
	var p := a.move_toward(b, s)
	if step.kind == "drone":
		p.y += 2.1 + 0.2 * sin(t * 3.0)
	elif shown == "street":
		p.y = City.rise(p.z) if absf(p.x) < 20.0 else 0.0
	target_node.global_position = target_node.global_position.lerp(p, 1.0 - exp(-delta * 12.0)) if t > 0.1 else p
	var d := b - a
	if d.length() > 0.1:
		target_node.rotation.y = lerp_angle(target_node.rotation.y, atan2(d.x, d.z), 1.0 - exp(-delta * 5.0)) if t > 0.1 else atan2(d.x, d.z)


func _chase(delta: float) -> void:
	var me: Node3D = g.resp if g.in_car else actor()
	var d := me.global_position.distance_to(target_node.global_position)
	var foot: bool = not g.in_car
	var far: float = step.get("far", 24.0 if foot else 100.0)
	var soft := 1.0 - 0.1 * mini(tries, 4)
	var want: float
	match step.mode as String:
		"pace":
			want = step.get("speed", 12.0) * soft
		"tail":
			# a car that is followed waits at the corners, so nobody loses it over one red light
			want = step.get("speed", 11.0) * remap(clampf(d, 40.0, 85.0), 40.0, 85.0, 1.0, 0.25)
		_:
			want = remap(clampf(d, far * 0.2, far * 0.8), far * 0.2, far * 0.8, 5.6 if foot else 22.0, 2.0 if foot else 6.0) * soft
	target_speed = move_toward(target_speed, want, delta * (4.0 if foot else 6.0))
	target_s += target_speed * delta
	_place_target(delta)
	g.hud.mark = target_node.global_position + Vector3(0, 0.6 if step.kind == "drone" else 2.6, 0)
	var gone := target_s >= path_len()
	var bad := d > far
	if step.mode == "tail":
		bad = bad or d < 13.0
	life = clampf(life + (-delta / (7.0 + 2.0 * tries) if bad and t > 3.0 else delta / 10.0), 0.0, 1.0)
	g.hud.life = life
	if step.mode == "pace":
		if d < step.get("near", 9.0):
			close_t += delta
		g.hud.set_act("")
		if close_t > step.get("secs", 4.0):
			_caught_up()
			return
		if gone:
			fail("STORY_LATE")
			return
	if life <= 0.0:
		fail("STORY_LOST" if d > far else "STORY_SEEN")
	elif gone and (d < far * 0.6 or step.mode == "tail"):
		_caught_up()


func _caught_up() -> void:
	g.hud.life = -1.0
	_finish()


## A small flying machine: a body, four arms and a lamp.
func drone(size: float) -> Node3D:
	var n := Node3D.new()
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.1, 0.11, 0.13)
	var pale := StandardMaterial3D.new()
	pale.albedo_color = Color(0.8, 0.8, 0.78)
	for p: Array in [[Vector3(0.1, 0.06, 0.16), Vector3.ZERO, pale], [Vector3(0.03, 0.03, 0.02), Vector3(0, 0, 0.08), glow(Color(1, 0.9, 0.7), 2.5)],
			[Vector3(0.22, 0.01, 0.07), Vector3(0.13, 0.04, 0.03), dark], [Vector3(0.22, 0.01, 0.07), Vector3(-0.13, 0.04, 0.03), dark]]:
		var m := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.5
		s.height = 1.0
		s.radial_segments = 12
		s.rings = 6
		m.mesh = s
		m.scale = p[0] * size
		m.position = p[1] * size
		m.material_override = p[2]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(m)
	return n


func _moth_fly(delta: float) -> void:
	if not is_instance_valid(moth):
		return
	if moth.get_parent() == null:
		g.add_child(moth)
	var a := g.noah
	var f := a.facing()
	var want := a.global_position + Vector3(0, 1.8 + sin(t * 1.9) * 0.04, 0) + Vector3(-f.z, 0, f.x) * 0.45 + f * 0.25
	moth.global_position = moth.global_position.lerp(want, 1.0 - exp(-delta * 4.0)) if moth.global_position.distance_to(want) < 8.0 else want
	moth.rotation.y = lerp_angle(moth.rotation.y, a.yaw, 1.0 - exp(-delta * 4.0))


# guards and everybody else who walks by themselves

func _watch(a: Actor, delta: float) -> void:
	var most := 0.0
	for x in guards:
		most = maxf(most, x.sees(a))
	life = clampf(life - most * delta * 0.55, 0.0, 1.0) if most > 0.0 else minf(life + delta * 0.3, 1.0)
	if clock_len <= 0.0 and step.t != "chase":
		g.hud.life = life if life < 0.98 else -1.0
	if life <= 0.0:
		Sfx.play("bad", 0.8)
		fail("STORY_SEEN")


func _physics_process(delta: float) -> void:
	if not running or g.get_tree().paused:
		return
	for x in guards:
		if x.at().is_visible_in_tree() and (not step.get("cine", false) or x.eye):
			x.tick(delta)
		elif x.body:
			x.body.wish = Vector3.ZERO
	for w: String in walks.keys():
		var a := person(w)
		if a == null or not a.visible:
			continue
		if step.t == "go" and step.get("lead", "") == w:
			_lead(a)
		elif (walks[w] as Array).size() > 0 and walks[w][0] is PackedVector3Array:
			var p: PackedVector3Array = walks[w][0]
			var end := step_along(a, p, 1.0, walks[w].size() > 1 and walks[w][1])
			walks[w][0] = p
			if end:
				a.wish = Vector3.ZERO
				a.turn_to = walks[w][2]
				walks.erase(w)
	var tail := ""
	if step.t == "go" and step.has("bring"):
		tail = step.bring
	elif scene.get("together", false) and not step.get("cine", false) and not g.in_car:
		tail = other(g.active)
	if tail != "" and person(tail) and person(tail).visible and not tail in walks:
		_tag_along(person(tail), actor())


func _lead(a: Actor) -> void:
	var goal: Vector3 = spot(step.at).at
	if _near(a, goal, 0.7):
		a.wish = Vector3.ZERO
		return
	if not _near(actor(), a.global_position, 9.0):
		a.wish = Vector3.ZERO
		a.face_to(actor().global_position)
		return
	_path_to(a, goal)


func _tag_along(a: Actor, to: Actor) -> void:
	var d := a.global_position.distance_to(to.global_position)
	if d > 2.6 or (d > 1.8 and a.wish.length() > 0.1):
		_path_to(a, to.global_position, d > 5.0)
	else:
		a.wish = Vector3.ZERO


func _path_to(a: Actor, goal: Vector3, run := false) -> void:
	var w := person_way.get(a, [PackedVector3Array(), Vector3.INF]) as Array
	if (w[1] as Vector3).distance_to(goal) > 0.8 or (w[0] as PackedVector3Array).is_empty():
		w = [way(a.global_position, goal), goal]
	var p: PackedVector3Array = w[0]
	step_along(a, p, 1.0, run)
	w[0] = p
	person_way[a] = w


# what the player presses

func _action(n: String) -> void:
	if not running or g.switching or g.get_tree().paused:
		return
	if n == "act":
		if step.get("cine", false) or phase == "failed":
			if line != "" and line_t > 0.35:
				line_t = line_len + 1.0
			elif step.t == "wide" and t > 0.6:
				t = 99.0
			return
		if puzzle and puzzle.kind == "timing":
			puzzle.stop_needle()
			return
		if _who() != g.active or actor().down or phase != "main":
			return
		var a := actor()
		if step.t == "use" and not step.has("hold") and _near(a, spot(step.at).at, step.get("r", 1.35)):
			_touch(a, spot(step.at).yaw)
		elif step.t == "find":
			for s: Dictionary in left:
				var sp := spot(s.at)
				if _near(a, sp.at, 1.35):
					left.erase(s)
					_touch(a, sp.yaw)
					queue.append_array(_lines_of(s))
					_refresh()
					return
	elif n.begins_with("pick"):
		var k := int(n.substr(4)) - 1
		if g.hud.choices.get_child_count() > k:
			_picked(k)


func _touch(a: Actor, yaw: float) -> void:
	phase = "busy"
	hold = 0.0
	a.act(_clip(a, step.get("clip", "reach")))
	a.turn_to = yaw
	Sfx.play(step.get("sfx", "tap"), 0.7)


func _ask() -> void:
	g.hud.ask(step.options.map(func(o: Dictionary) -> String: return tr(o.key)))
	g.hud.release_all()


func _picked(k: int) -> void:
	if not running or phase != "main" or not step.t in ["choice", "quiz"]:
		return
	Sfx.play("tap")
	var o: Dictionary = step.options[k]
	if step.t == "quiz":
		if k != int(step.right):
			Sfx.play("bad", 0.7)
			say(_lines_of(o), true)
			return
		g.hud.ask([])
		Sfx.play("ok", 0.8)
	else:
		if o.has("open") and not ok(o.open):
			say(_lines_of(o), true)
			return
		g.hud.ask([])
		choices[step.choice] = k
		keep()
	if not o.has("open"):
		queue.append_array(_lines_of(o))
	phase = "after"


func _open_puzzle() -> void:
	_drop_puzzle()
	puzzle = Puzzle.make(step, tr(step.title), step.get("items", []).map(func(k: String) -> String: return tr(k)))
	g.hud.release_all()
	g.hud.live = false
	puzzle.modulate.a = 0.0
	g.hud.root.add_child(puzzle)
	# the work itself, over the shoulder that has more room
	var me := person(g.active)
	if me and not g.in_car:
		var f := me.facing()
		var h := me.global_position + Vector3(0, 1.55, 0)
		var best := [Vector3.ZERO, -1.0]
		for k: float in [1.0, -1.0]:
			var c := _free(h, h - f * 0.9 + Vector3(f.z, 0, -f.x) * k * 1.9 + Vector3(0, 0.35, 0))
			if c[1] > float(best[1]) + 0.05:
				best = c
		if best[1] > 0.4:
			g.rig.hold(best[0], h + f * 0.7 - Vector3(0, 0.25, 0), 50.0)
	if Controls.device != "touch":
		for b in puzzle.find_children("*", "Button", true, false):
			b.grab_focus()
			break
	puzzle.solved.connect(func() -> void:
		g.rig.shot = {}
		_drop_puzzle()
		_finish())
	puzzle.slipped.connect(func() -> void:
		if step.has("slip") and quiet():
			say(_lines_of({"lines": step.slip})))


func _drop_puzzle() -> void:
	if is_instance_valid(puzzle):
		puzzle.queue_free()
		g.hud.live = true
	puzzle = null


func fail(why := "STORY_AGAIN") -> void:
	if phase == "failed":
		return
	phase = "failed"
	t = 0.0
	tries += 1
	queue.clear()
	_end_line()
	_drop_puzzle()
	g.hud.set_act("")
	g.hud.life = -1.0
	g.hud.cine_to = 1.0
	g.hud.show_title(tr(why), "", 1.6)


func hit() -> void:
	fail("LS_HIT_TITLE")


func switched() -> void:
	idle_t = 0.0
	hold = 0.0
	_refresh()


# the camera in a scene

func release() -> void:
	for w: String in where:
		var a := person(w)
		if a:
			a.gaze.looking = false
			if a.held_clip == "talk":
				a.act("")
	show_place(where.get(g.active, scene.place))
	if not g.rig.shot.is_empty() or g.rig.target == null or (g.rig.mode == "car") != g.in_car:
		g._follow()


func _turn_to_each_other() -> void:
	for w: String in ["ethan", "noah"]:
		var a := person(w)
		if a and a.visible and a.held_clip == "":
			var b := _partner(a)
			if b and a.global_position.distance_to(b.global_position) < 5.0:
				a.face_to(b.global_position)


func _partner(a: Actor) -> Actor:
	var best: Actor = null
	var d := 7.0
	for w: String in where:
		var b := person(w)
		if b and b != a and b.visible and not b.has_meta("film") and not w.contains("#") and a.global_position.distance_to(b.global_position) < d:
			d = a.global_position.distance_to(b.global_position)
			best = b
	return best


## Moves a camera point closer when a wall is between it and the person. Returns the point and how much of the way was free.
func _free(from: Vector3, to: Vector3) -> Array:
	var space := g.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, to + (to - from).normalized() * 0.2, 1)
	q.hit_from_inside = true
	var r := space.intersect_ray(q)
	var k := 1.0
	var at := to
	if not r.is_empty():
		k = maxf(from.distance_to(r.position) - 0.25, 0.2) / from.distance_to(to)
		at = from.lerp(to, minf(k, 1.0))
	# nothing underfoot means the camera went out of a window
	if space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at - Vector3(0, 4, 0), 1)).is_empty():
		k *= 0.4
	return [at, k]


func frame(who: String) -> void:
	who = SAME.get(who, who)
	var a := person(who)
	if step.t == "wide":
		return
	if a == null:
		if g.shot_actor != "":
			return
		a = person(g.active)
		if a == null:
			return
		who = g.active
	if where[who] != shown:
		show_place(where[who])
		g.shot_actor = ""
	if g.shot_actor == who:
		return
	var first := g.shot_actor == ""
	g.shot_actor = who
	if who in riding:
		var side := 1.0 if who == "ethan" else -1.0
		g.rig.hold(func() -> Vector3: return g.resp.global_position + g.resp.forward() * 5.2 + Vector3(g.resp.forward().z, 0, -g.resp.forward().x) * 2.6 * side + Vector3(0, 1.5, 0), func() -> Vector3: return g.resp.global_position + Vector3(0, 1.15, 0), 40.0)
		return
	if a.has_meta("film"):
		var me := person(g.active)
		g.rig.hold(me.global_position + Vector3(-1.6, 1.5, 2.6), a.global_position + Vector3(0, 3.1, 0), 50.0)
		return
	var b := _partner(a)
	for w: String in where:
		var x := person(w)
		if x and x != a and x.held_clip == "talk":
			x.act("")
	if a.held_clip == "" and a.anim.has_animation("talk") and person(who):
		a.act("talk")
		# everybody has the same long recording, so each one starts somewhere else in it
		a.anim.seek(randf() * a.anim.current_animation_length * 0.9)
	if b == null:
		var f := a.facing()
		var r := Vector3(-f.z, 0, f.x)
		a.gaze.looking = true
		a.gaze.target = a.head() + f * 5.0 + r * 0.8
		var at := [Vector3.ZERO, -1.0]
		for t: float in [0.35, -0.35, 0.9, -0.9, 1.4, -1.4]:
			var c := _free(g._head_of(a), g._head_of(a) + f.rotated(Vector3.UP, t) * 1.45)
			if c[1] > float(at[1]) + 0.05:
				at = c
			if at[1] > 0.95:
				break
		g.rig.hold(at[0], func() -> Vector3: return g._head_of(a) + r * 0.1 - Vector3(0, 0.05, 0), 36.0)
		return
	for p: Array in [[a, b], [b, a]]:
		p[0].gaze.looking = true
		p[0].gaze.target = g._head_of(p[1])
	var ha := g._head_of(a)
	var hb := g._head_of(b)
	var to := Vector3(hb.x - ha.x, 0, hb.z - ha.z)
	var far := to.length()
	to = to.normalized()
	var s := Vector3(-to.z, 0, to.x)
	if first and far > 0.7:
		# both of them, from the side with more room
		var mid := (ha + hb) * 0.5 - Vector3(0, 0.12, 0)
		var wide := [Vector3.ZERO, -1.0]
		for k: float in [1.0, -1.0]:
			var c := _free(mid, mid + s * k * (far * 0.75 + 1.7) + to * 0.5 * k + Vector3(0, 0.15, 0))
			if c[1] > float(wide[1]) + 0.05:
				wide = c
		if wide[1] > 0.55:
			g.rig.hold(wide[0], mid, 44.0)
			g.shot_actor = "both"
			return
	var best := [Vector3.ZERO, -1.0]
	for k: float in [1.0, -1.0]:
		var c := _free(ha, ha + to * minf(1.25, far * 0.8) + s * k * 0.75 + Vector3(0, 0.05, 0))
		if c[1] > float(best[1]) + 0.05:
			best = c
	g.rig.hold(best[0], func() -> Vector3: return g._head_of(a) + Vector3(0, -0.06, 0), 38.0)


# small changes to the world, asked for in the script

func fx(e: Array) -> void:
	match e[0] as String:
		"dim":
			(places[shown] as Place).dim(float(e[1]))
		"sfx":
			Sfx.play(e[1], float(e[2]) if e.size() > 2 else 0.8)
		"bump":
			g.rig.bump(float(e[1]))
		"music":
			Sfx.music(e[1])
		"rain":
			g.city.turn_weather(float(e[1]), 12.0)
		"signals":
			g.signals.all(Signals.GO if e[1] == "on" else Signals.OFF)
			g.cruise.dark = e[1] != "on"
			g.city.power = 0.0 if g.cruise.dark else 1.0
		"ride":
			riding.clear()
			for w: String in ["ethan", "noah", scene.get("with", "")]:
				if where.get(w, "") == scene.place:
					riding.append(w)
			g.driver = scene.get("driver", "ethan")
			g.in_car = true
			Sfx.play("door", 0.7)
			g.active = g.driver
			g.hud.active = g.driver
			show_place(shown)
			g._follow()
		"out":
			_get_out()
		"put":
			var s := spot(e[2])
			stage(_make(e[1]), s.at, s.yaw, _place_of(e[2]))
			if e.size() > 3:
				person(e[1]).act(e[3])
			_see(e[1])
		"film":
			# their father, as tall as the wall
			var s := spot(e[2])
			var a := _make(e[1])
			stage(a, s.at, s.yaw, scene.place)
			a.set_meta("film", true)
			a.scale = Vector3.ONE * 2.6
			_see(e[1])
		"wait":
			line_t = -1.2
		"clip":
			if person(e[1]):
				person(e[1]).act(e[2] if e.size() > 2 else "")
		"hide":
			if person(e[1]):
				var a := person(e[1])
				where[e[1]] = ""
				a.visible = false
				a.solid = false
				a.put(Vector3(0, -40, 0), 0.0)
				a.process_mode = Node.PROCESS_MODE_DISABLED
				walks.erase(e[1])
		"walk", "run":
			var a := person(e[1])
			if a:
				var s := spot(e[2])
				a.act("")
				walks[e[1]] = [way(a.global_position, s.at), e[0] == "run", s.yaw]
		"lure":
			for x in guards:
				if x.body:
					x.lure = spot(e[1]).at
					x.lure_t = float(e[2])
					x.path.clear()
		"unguard":
			for x in guards:
				x.cone.visible = false
				if x.body:
					fx(["hide", _name(x.body)])
				else:
					x.eye.visible = false
			guards.clear()
		"who":
			activate(e[1])
			g._follow()
		"title":
			g.hud.show_title(tr(e[1]), tr(e[2]) if e.size() > 2 else "", 3.4)
		"lights":
			var n := Node3D.new()
			n.add_child(City._slab(Vector3(0.14, 0.14, 0.14), Vector3.ZERO, Color(e[2]), 3.0))
			g.add_child(n)
			n.global_position = spot(e[1]).at + Vector3(0, float(e[3]) if e.size() > 3 else 1.0, 0)
			if scene.get("dark", false):
				# a candle in a street without electricity
				var l := OmniLight3D.new()
				l.light_color = Color(e[2])
				l.omni_range = 5.0
				l.light_energy = 1.6
				l.position.y = 0.3
				n.add_child(l)
			props.append(n)
		"van", "sedan", "suv", "hatch", "bus", "ambulance", "responder":
			var n := Mats.vehicle_node(e[0], Color(e[2]))
			g.add_child(n)
			var s := spot(e[1])
			n.global_position = s.at
			n.rotation.y = s.yaw
			props.append(n)


func _get_out() -> void:
	if not g.in_car:
		return
	var c := g.resp
	var f := c.forward()
	var l := Vector3(f.z, 0, -f.x)
	c.speed = 0.0
	c.velocity = Vector3.ZERO
	g.in_car = false
	for w in riding.duplicate():
		if _brother(w) == null:
			continue
		var side := l * (1.9 if w == "ethan" else -1.9)
		var free := _free(c.global_position + Vector3(0, 1, 0), c.global_position + side + Vector3(0, 1, 0))
		if free[1] < 0.9:
			side = -f * (3.9 if w == "ethan" else 4.6)
		stage(_brother(w), c.global_position + side + Vector3(0, 0.2, 0), c.yaw, scene.place)
	riding.clear()
	Sfx.play("door", 0.7)
	show_place(scene.place)
	g._follow()
