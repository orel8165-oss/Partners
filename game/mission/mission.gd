class_name Mission
extends Node
## Plays a mission written as a list of steps in JSON. The state of the world always follows from the step number,
## so a save is only: which step, who is active, where everybody stands, and a few counters.

signal finished

const BOARD := ["VESPER", "NINTH", "MARKET", "STATION", "FOUNTAIN", "HARBOR", "LIBRARY", "MERCY"]
const JUNCTION_STEP := 115.0

var g: Game
var steps: Array = []
var speakers: Dictionary = {}
var i := -1
var step: Dictionary = {}
var t := 0.0
var vars := {}
var objectives := {"ethan": "", "noah": ""}
var phase := ""
var queue: Array = []
var line := ""
var line_t := 0.0
var line_len := 0.0
var said := 0
var hold := 0.0
var look_t := 0.0
var idle_t := 0.0
var checkpoint := {}
var retried := false
var running := false
var creak := 0.0
var call_t := 0.0
var saved_t := 0.0


func _ready() -> void:
	steps = JSON.parse_string(FileAccess.get_file_as_string("res://mission/lost_signal.json"))
	speakers = JSON.parse_string(FileAccess.get_file_as_string("res://mission/speakers.json"))
	Controls.action.connect(_action)
	g.hud.picked.connect(_picked)
	g.hud.board_pressed.connect(_board)


func begin() -> void:
	vars = {}
	retried = false
	checkpoint = {}
	g.stage_reset()
	g.active = "ethan"
	running = true
	_enter(0)


## Rebuilds the world for a snapshot made by snapshot().
func restore(s: Dictionary) -> void:
	vars = (s.vars as Dictionary).duplicate(true)
	retried = s.get("retried", false)
	queue.clear()
	_end_line()
	g.stage_reset()
	running = true
	var music := ""
	for k in int(s.step):
		for e: Array in steps[k].get("do", []):
			g.fx(e, true)
		for e: Array in steps[k].get("done", []):
			g.fx(e, true)
		music = steps[k].get("music", music)
	Sfx.music(music)
	objectives = (s.objectives as Dictionary).duplicate()
	g.active = s.active
	g.ethan.put(_v(s.ethan), s.ethan[3])
	g.noah.put(_v(s.noah), s.noah[3])
	g.resp.put(_v(s.car), s.car[3])
	_enter(int(s.step), true)
	if s.step == i and step.has("say"):
		said = mini(int(s.get("said", 0)), step.say.size())
		queue = (step.say as Array).slice(said)
	# the sky goes back to where it was, then carries on towards where it was heading
	var heading := 0.0
	for k in int(s.step) + 1:
		for e: Array in steps[k].get("do", []):
			if e[0] == "weather":
				heading = e[1]
	g.city.set_weather(s.weather)
	g.city.turn_weather(heading, 30.0)
	g.after_restore()


static func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


func snapshot() -> Dictionary:
	var p := func(n: Node3D, y: float) -> Array: return [snappedf(n.global_position.x, 0.001), snappedf(n.global_position.y, 0.001), snappedf(n.global_position.z, 0.001), y]
	return {"step": i, "id": step.get("id", ""), "active": g.active, "vars": vars.duplicate(true), "objectives": objectives.duplicate(), "retried": retried, "said": maxi(said - (1 if line != "" else 0), 0),
		"ethan": p.call(g.ethan, g.ethan.yaw), "noah": p.call(g.noah, g.noah.yaw), "car": p.call(g.resp, g.resp.yaw), "weather": g.city.weather}


func save() -> void:
	if running and i >= 0 and phase != "failed" and step.type != "card":
		Save.write({"now": snapshot(), "checkpoint": checkpoint})
	saved_t = 0.0


func mark_checkpoint(quiet := false) -> void:
	checkpoint = snapshot()
	save()
	if not quiet:
		g.hud.toast(tr("UI_CHECKPOINT"))


func retry() -> void:
	if checkpoint.is_empty():
		begin()
		return
	var c := checkpoint
	restore(c)
	checkpoint = c


func stop() -> void:
	running = false
	queue.clear()
	_end_line()


func other(w: String) -> String:
	return "noah" if w == "ethan" else "ethan"


func actor() -> Actor:
	return g.ethan if g.active == "ethan" else g.noah


func _next() -> void:
	for e: Array in step.get("done", []):
		g.fx(e, false)
	if i + 1 < steps.size():
		_enter(i + 1)


func _enter(n: int, restored := false) -> void:
	i = n
	step = steps[n]
	t = 0.0
	hold = 0.0
	look_t = 0.0
	idle_t = 0.0
	said = 0
	call_t = 0.0
	phase = "main"
	g.hud.ask([])
	g.hud.set_act("")
	g.hud.show_board(false)
	for e: Array in step.get("do", []):
		g.fx(e, restored and not e[0] in ["title"])
	if step.has("music"):
		Sfx.music(step.music)
	if step.has("obj"):
		objectives[step.who] = step.obj
	var cine: bool = step.get("cine", false)
	g.hud.cine_to = 1.0 if cine else 0.0
	if cine:
		g.set_active(step.who)
		g.stand_still()
		g.shot(step.get("shot", "auto"))
	else:
		g.release_shot()
	queue = (step.get("say", []) as Array).duplicate()
	if step.has("call") and g.active != step.who:
		queue.push_front(step.call)
	if step.type == "choice":
		if step.has("clip"):
			actor().act(step.clip)
		g.hud.ask(step.options.map(func(k: String) -> String: return tr(k)))
		g.shot("choice")
	if step.type == "card":
		g.hud.show_title(tr("LS_CARD_010"), tr("LS_CARD_020"), 0.0)
		phase = "card"
		Save.clear()
	if step.get("checkpoint", false) and not restored:
		mark_checkpoint(n < 2)
	if step.type == "run":
		_run_enter()
	_refresh()


## Objective, hint and marker for whoever is on screen.
func _refresh() -> void:
	var a := g.active
	var key: String = objectives[a]
	g.hud.active = a
	var mine: bool = _who() == a
	# switching stays locked, and its button hidden, until the story needs the other brother
	g.hud.can_switch = i >= _ix("orders") and not step.get("cine", false) and not mine
	if mine:
		g.hud.set_objective(_obj_text(key))
	else:
		g.hud.set_objective(tr("LS_OBJ_SWITCH").format({"name": tr("NAME_" + _who().to_upper())}))
		if g.hud.can_switch:
			_switch_hint(_who())
	if mine and step.has("hint") and t < 0.5:
		_hint(step.hint)


func _obj_text(k: String) -> String:
	if k == "":
		return ""
	if k == "LS_OBJ_OPEN_NEXT" and step.type == "run":
		return tr("LS_OBJ_JUNCTIONS").format({"done": vars.j, "total": 6})
	return tr(k)


func _switch_hint(w: String) -> void:
	var n := {"name": tr("NAME_" + w.to_upper())}
	if Controls.device == "touch":
		g.hud.set_hint(tr("HINT_SWITCH").format(n), 5.0)
	else:
		n["key"] = Controls.key_name("switch")
		g.hud.set_hint(tr("HINT_KEY_SWITCH").format(n), 5.0)


func _hint(h: String) -> void:
	var d := Controls.device
	match h:
		"move":
			var left: bool = Settings.values.left_handed
			g.hud.set_hint(tr({"touch": "HINT_MOVE_LEFTY" if left else "HINT_MOVE", "pad": "HINT_PAD_MOVE"}.get(d, "HINT_KEY_MOVE")), 7.0)
		"direct":
			g.hud.set_hint(tr("HINT_DIRECT"), 9.0)
		"sense":
			g.hud.set_hint(tr("HINT_SENSE_NOAH") if d == "touch" else "", 7.0)
		"junction":
			g.hud.set_hint(tr("HINT_JUNCTION"), 8.0)
		"map":
			if d == "touch":
				g.hud.set_hint(tr("HINT_MAP"), 7.0)
			else:
				g.hud.set_hint(tr("HINT_KEY_MAP").format({"key": Controls.key_name("map")}), 7.0)
		"drive":
			g.hud.set_hint(tr({"touch": "HINT_TOUCH_DRIVE", "pad": "HINT_PAD_DRIVE"}.get(d, "HINT_KEY_DRIVE")), 7.0)


func _ix(id: String) -> int:
	for k in steps.size():
		if steps[k].id == id:
			return k
	return 0


## Whose turn it is. During the run that changes at every junction.
func _who() -> String:
	if step.type == "run":
		return "noah" if vars.called else "ethan"
	return step.who


func switched() -> void:
	idle_t = 0.0
	hold = 0.0
	_refresh()


func say(keys: Array, now := false) -> void:
	if now:
		queue.clear()
		_end_line()
	queue.append_array(keys)


func _end_line() -> void:
	if line != "":
		var a := g.person(speakers.get(line, ""))
		if a:
			a.hush()
	line = ""
	Sfx.hush()
	g.hud.subtitle("", "")


func _lines(delta: float) -> void:
	if line != "":
		line_t += delta
		if line_t > line_len:
			_end_line()
			line_t = -0.18
		return
	line_t += delta
	if line_t < 0.0 or queue.is_empty():
		return
	line = queue.pop_front()
	if line == "AMB_END":
		line = "LS_AMB_LATE_170" if retried else "LS_AMB_170"
	said += 1
	var who: String = speakers.get(line, "")
	var text := tr(line)
	var take := line
	if text.contains("{name}"):
		var place: String = BOARD[2 + int(vars.get("j", 0))]
		text = text.format({"name": tr("LS_J_" + place)})
		take += "_" + place
	line_t = 0.0
	line_len = 0.85 + text.length() * (0.066 if Settings.rtl() else 0.052)
	g.hud.subtitle(who, text)
	var a := g.person(who)
	var radio: bool = a and a.is_visible_in_tree() == false and not step.get("cine", false) or a == null
	radio = radio and not close_by(who)
	if radio:
		Sfx.play("radio", 0.5)
	var spoken := Sfx.speak(take, radio)
	if spoken > 0.0:
		line_len = spoken + 0.15
	if a:
		a.speak(text, spoken if spoken > 0.0 else line_len * 0.92)
		if not step.get("cine", false) and a.held_clip == "" and a.clip == "idle" and who != g.active:
			pass
	if step.get("cine", false) and step.get("shot", "auto") == "auto":
		g.frame(who)


func close_by(_w: String) -> bool:
	return false


func quiet() -> bool:
	return line == "" and queue.is_empty()


func tick(delta: float) -> void:
	if not running:
		return
	t += delta
	saved_t += delta
	if saved_t > 8.0 and phase == "main" and not step.get("cine", false):
		save()
	_lines(delta)
	var a := actor()
	var mine := _who() == g.active
	g.hud.mark = Vector3.INF
	g.hud.mark_name = tr(step.place) if step.has("place") else ""
	if phase == "failed":
		if quiet() and t > 1.5:
			g.fail_reload()
		return
	if phase == "after":
		g.hud.set_act("")
		if quiet():
			_next()
		return
	match step.type as String:
		"wait":
			if t > step.secs:
				_next()
		"lines":
			if quiet() and t > 0.8:
				_next()
		"card":
			if t > 7.0 and phase == "card":
				phase = "over"
				finished.emit()
		"goto":
			if mine:
				_mark(step.at)
				if _flat(a, step.at) < step.r and said >= step.get("min_lines", 0) and (line == "" or said > step.get("min_lines", 0)):
					queue.clear()
					_next()
		"use":
			if mine:
				_use(a, delta)
			else:
				g.hud.set_act("")
		"direct":
			_direct(a, mine)
		"look":
			if mine:
				_look(a, delta)
			else:
				_at_board()
		"board":
			if mine:
				_at_board()
			else:
				g.hud.set_act("")
		"run":
			_run(delta)
	_idle(delta, mine)


## Where this brother has to go now, for the map. INF when it is the other one's turn or there is nowhere to go.
func target(who: String) -> Vector3:
	if not running or phase != "main" or _who() != who or step.get("cine", false):
		return Vector3.INF
	match step.type as String:
		"goto", "use", "look":
			return _v(step.at)
		"direct":
			return Vector3.ZERO
		"board":
			return Vector3(400, 0, -25.4)
		"run":
			if who == "noah":
				return Vector3(400, 0, -25.4) if not g.hud.board.visible else City.at(0, junction_z())
			return City.at(0, junction_z()) if int(vars.j) < 6 else City.at(0, -785.0)
	return Vector3.INF


func _mark(p: Array) -> void:
	g.hud.mark = Vector3(p[0], 1.5, p[2])


func _flat(a: Node3D, p: Array) -> float:
	return Vector2(a.global_position.x - p[0], a.global_position.z - p[2]).length()


func _idle(delta: float, mine: bool) -> void:
	if step.get("cine", false) or step.type in ["run", "direct"] or not quiet() or Controls.move().length() > 0.1:
		idle_t = 0.0
		return
	idle_t += delta
	if idle_t > 40.0 and mine:
		idle_t = -30.0
		say([["LS_IDLE_ETHAN_010", "LS_IDLE_ETHAN_020"], ["LS_IDLE_NOAH_010", "LS_IDLE_NOAH_020"]][0 if g.active == "ethan" else 1])


func _after() -> void:
	queue.append_array(step.get("after", []))
	for e: Array in step.get("done", []):
		g.fx(e, false)
	step = step.duplicate()
	step.erase("done")
	g.hud.set_act("")
	if step.get("after_free", false):
		_next_keep()
	else:
		phase = "after"


## Moves on while the last lines are still being said.
func _next_keep() -> void:
	var q := queue.duplicate()
	_enter(i + 1)
	queue = q + queue


func _use(a: Actor, delta: float) -> void:
	_mark(step.at)
	var near: bool = _flat(a, step.at) < step.r
	if phase == "busy":
		hold += delta
		if hold > 0.75:
			a.act("")
			_after()
		return
	var long: float = step.get("hold", 0.0)
	if near:
		g.hud.mark = Vector3.INF
		g.hud.set_act(tr(step.get("verb_key", step.verb)), hold / long if long > 0.0 else 0.0)
	else:
		g.hud.set_act("")
		if long > 0.0 and hold > 0.0 and not step.has("path"):
			hold = 0.0
	if long > 0.0 and (near or step.has("path") and hold > 0.0):
		if Controls.down("act"):
			if a.held_clip != step.clip:
				a.act(step.clip)
				if step.has("face"):
					a.face_to(_v(step.face))
				a.solid = not step.has("path")
				if step.has("path"):
					g.rig.hold(Vault.AT + Vector3(0.75, 1.62, -10.6), Vault.AT + Vector3(1.1, 1.25, -6.5), 44.0)
			hold += delta
			creak -= delta
			if creak < 0.0 and step.has("sfx"):
				creak = 1.5
				Sfx.play(step.sfx, 0.6, randf_range(0.9, 1.1))
		elif a.held_clip == step.clip:
			if not step.has("path"):
				a.act("")
			hold = maxf(hold - delta * 0.5, 0.0) if not step.has("path") else hold
		if step.has("path") and hold > 0.0:
			a.global_position = _v(step.path[0]).lerp(_v(step.path[1]), clampf(hold / long, 0.0, 1.0))
			a.yaw = deg_to_rad(step.yaw)
			a.rotation.y = a.yaw
			a.velocity = Vector3.ZERO
			a.anim.speed_scale = 1.0 if Controls.down("act") else 0.0
			g.hud.set_act(tr(step.get("verb_key", step.verb)), hold / long)
		if hold >= long:
			a.solid = true
			a.anim.speed_scale = 1.0
			if step.has("path"):
				a.yaw = PI
				g.rig.follow(a, "walk", PI)
			a.act("")
			_after()


func _action(n: String) -> void:
	if not running or g.switching:
		return
	if n == "act":
		if step.get("cine", false) or phase == "failed":
			if line != "" and line_t > 0.35:
				line_t = line_len + 1.0
			return
		if _who() != g.active and step.type != "direct" or g.person(g.active).down:
			return
		var a := actor()
		if step.type == "use" and phase == "main" and not step.has("hold") and _flat(a, step.at) < step.r:
			phase = "busy"
			hold = 0.0
			a.act(step.clip)
			a.face_to(_v(step.face))
			if step.has("sfx"):
				Sfx.play(step.sfx, 0.8)
		elif step.type == "direct" and phase == "main" and g.active == "ethan":
			_signal_cars(a)
	elif n.begins_with("pick"):
		var k := int(n.substr(4)) - 1
		if g.hud.choices.get_child_count() > k:
			_picked(k)
		elif g.hud.board.visible:
			_board(k)


func _picked(k: int) -> void:
	if not running or step.get("type", "") != "choice" or phase != "main":
		return
	Sfx.play("tap")
	g.hud.ask([])
	vars[step.id] = k
	queue.append_array(step.then[k])
	phase = "after"


# directing traffic

func _direct(a: Actor, mine: bool) -> void:
	if not mine:
		g.hud.set_act("")
		return
	var d := Vector2(a.global_position.x, a.global_position.z).length()
	if d > 1.9:
		_mark([0, 0, 0])
		g.hud.set_act("")
		return
	var f := _flow()
	g.hud.set_act(tr("ACT_STOP_CARS" if g.traffic.go[f] else "ACT_WAVE_CARS"), float(vars.get("direct", 0)) / float(step.count))


func _flow() -> int:
	var f := g.rig.forward()
	return 0 if absf(f.z) > absf(f.x) else 1


func _signal_cars(a: Actor) -> void:
	if Vector2(a.global_position.x, a.global_position.z).length() > 1.9:
		return
	var f := _flow()
	g.traffic.go[f] = not g.traffic.go[f]
	a.act("wave" if g.traffic.go[f] else "stop")
	var d := g.rig.forward()
	a.face_to(a.global_position + (Vector3(0, 0, signf(d.z)) if f == 0 else Vector3(signf(d.x), 0, 0)))


func car_cleared(_f: int) -> void:
	if step.get("type", "") != "direct" or phase != "main":
		return
	vars["direct"] = int(vars.get("direct", 0)) + 1
	match int(vars.direct):
		2: say(["LS_DIR_GOOD_010"])
		4: say(["LS_STR_040", "LS_STR_060", "LS_STR_070"])
		8: say(["LS_DIR_GOOD_020"])
		11: say(["LS_DIR_GOOD_030"])
	if vars.direct >= step.count:
		queue.clear()
		g.hud.set_act("")
		phase = "after"


func car_miss() -> void:
	if step.get("type", "") != "direct":
		return
	vars["misses"] = int(vars.get("misses", 0)) + 1
	g.rig.bump(0.8)
	Sfx.play_at("skid", Vector3(0, 1, -4), 0.8)
	Sfx.play_at("horn1", Vector3(3, 1, 4), 0.8)
	say([["LS_DIR_MISS_010", "LS_DIR_MISS_020", "LS_DIR_MISS_030"][int(vars.misses) % 3]], true)
	if g.active == "ethan":
		g.ethan.act("stop")


# looking and the board

func _look(a: Actor, delta: float) -> void:
	if _flat(a, step.at) > step.r:
		_mark(step.at)
		return
	var d := _v(step.dir)
	g.hud.mark = a.global_position + d * 40.0 + Vector3(0, 2.0, 0)
	look_t = look_t + delta if g.rig.forward().dot(d) > 0.86 else maxf(look_t - delta, 0.0)
	if look_t > 0.7:
		_after()


func _at_board() -> void:
	var near: bool = _flat(g.noah, [400, 0, -25.4]) < 2.2 and g.active == "noah"
	g.hud.show_board(near)
	g.hud.set_act("")
	if not near and g.active == "noah":
		_mark([400, 0, -25.4])


func _board(k: int) -> void:
	if g.active != "noah" or not running or g.switching or phase == "after" or not g.hud.board.visible:
		return
	g.noah.act("reach")
	get_tree().create_timer(0.9).timeout.connect(func() -> void:
		if g.noah.held_clip == "reach":
			g.noah.act("board"))
	if step.type == "board":
		if k == int(step.pick):
			Sfx.play("clunk")
			Sfx.play("ok")
			_after()
		else:
			_wrong()
	elif step.type == "run":
		if not vars.called:
			_early()
		elif k == int(vars.j) + 2:
			_run_open()
		else:
			vars.life = float(vars.life) - 0.06
			Sfx.play("bad")
			say(["LS_RUN_WRONG_010", "LS_RUN_WRONG_020"], true)
	else:
		_early()


func _wrong() -> void:
	Sfx.play("bad")
	say(["LS_RUN_WRONG_020"], true)


func _early() -> void:
	Sfx.play("bad")
	if quiet():
		vars["early"] = int(vars.get("early", 0)) + 1
		say([["LS_EYES_EARLY_020"], ["LS_EYES_EARLY_010", "LS_EYES_EARLY_030"]][int(vars.early) % 2])


# the escort

func _run_enter() -> void:
	if not vars.has("j"):
		vars.merge({"j": 0, "life": 1.0, "called": false, "worse": 0}, true)
	vars.j = int(vars.j)
	objectives.noah = "LS_OBJ_OPEN_NEXT"
	g.run_setup(vars.j)


func junction_z() -> float:
	return -JUNCTION_STEP * (int(vars.j) + 1)


func _run(delta: float) -> void:
	var car := g.resp
	_at_board()
	if g.active == "ethan":
		g.hud.show_board(false)
	g.hud.life = vars.life
	var left := car.global_position.z - junction_z()
	var blocked := int(vars.j) < 6 and left < 24.0 and car.speed < 1.5
	vars.life = float(vars.life) - delta * (1.0 / 75.0 if blocked else 1.0 / 210.0)
	if int(vars.j) < 6:
		if g.active == "ethan" and not vars.called and left < 88.0:
			vars.called = true
			call_t = 0.0
			say(["LS_RUN_%s_010" % BOARD[int(vars.j) + 2]], not (line.begins_with("LS_AMB") or line.begins_with("LS_RUN_FINE")))
			_refresh()
		if vars.called:
			call_t += delta
			if call_t > 9.0 and quiet():
				call_t = -6.0
				say([["LS_RUN_HURRY_010"], ["LS_AMB_LATE_010"]][1 if blocked else 0])
		if g.active == "ethan":
			g.hud.mark = City.at(0, junction_z(), 3.5)
			g.hud.mark_name = tr("LS_J_" + BOARD[int(vars.j) + 2])
	else:
		if g.active == "ethan":
			g.hud.mark = City.at(0, -785.0, 2.5)
			g.hud.mark_name = tr("MAP_BRIDGE")
		if car.global_position.z < -772.0:
			g.hud.life = -1.0
			_next()
			return
	if vars.life < 0.55 and int(vars.worse) == 0:
		vars.worse = 1
		say(["LS_RUN_WORSE_010"])
	if vars.life < 0.28 and int(vars.worse) == 1:
		vars.worse = 2
		say(["LS_RUN_WORSE_020"])
	if vars.life <= 0.0:
		fail()


func _run_open() -> void:
	var j := int(vars.j)
	Sfx.play("clunk")
	Sfx.play("ok")
	g.hud.board_state(j + 2, 2)
	g.signals.put(j + 1, Signals.GO)
	g.traffic.open(j + 1)
	if j + 3 < 7:
		g.traffic.block(j + 3)
	say(["LS_RUN_%s_020" % BOARD[j + 2]], true)
	if j == 2:
		say(["LS_RUN_HALF_010"])
	if j == 3:
		say(["LS_RUN_FINE_010", "LS_RUN_FINE_020"])
	vars.j = j + 1
	vars.called = false
	vars.life = minf(float(vars.life) + 0.07, 1.0)
	mark_checkpoint()
	_refresh()


## Ethan was run over. Back to the last checkpoint.
func hit() -> void:
	phase = "failed"
	t = -1.2
	g.hud.cine_to = 1.0
	g.hud.set_act("")
	g.hud.show_title(tr("LS_HIT_TITLE"), "", 2.4)
	say(["LS_HIT_010" if i >= _ix("orders") else "LS_HIT_020"], true)


func fail() -> void:
	phase = "failed"
	t = 0.0
	retried = true
	g.hud.cine_to = 1.0
	g.hud.show_board(false)
	checkpoint["retried"] = true
	say(["LS_RUN_BLOCK_010", ["LS_FAIL_010", "LS_FAIL_020", "LS_FAIL_030"][randi() % 3]], true)
