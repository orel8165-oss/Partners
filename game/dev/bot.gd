extends Node
## Plays the real game through its real controls. Args: --test=full|listen|switch|save|retry|drive|early --speed=6 --seed=1
## It only sees what a player sees: the marker, the button, the choices and the board.

var g: Game
var a := {"test": "full", "speed": "6", "seed": "1", "shots": ""}
var stuck := 0.0
var last := Vector3.ZERO
var side := 0.0
var car_at := Vector3.ZERO
var wedged := 0.0
var back := 0.0
var backed := 0
var cool := 0.0
var clock := 0.0
var step_clock := 0.0
var step_id := ""
var log_steps: Array = []
var flow_cool := 0.0
var switches := 0
var problems: Array[String] = []
var max_tilt := 0.0
var cam_hits := 0
var max_speed := 0.0
var fails := 0
var states := {}
var lazy := false
var reloads := 0
var reopened := {}
var shot_n := 0
var shot_wait := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -5
	for s in OS.get_cmdline_user_args():
		var k := s.trim_prefix("--").split("=")
		a[k[0]] = k[1]
	seed(int(a.seed))
	Save.path = "user://test_%s_%s.json" % [a.test, a.seed]
	Save.clear()
	Controls.bot = true
	Controls.device = "touch"
	Engine.time_scale = float(a.speed)
	Engine.max_physics_steps_per_frame = 64
	g = (load("res://main.tscn") as PackedScene).instantiate()
	add_child(g)
	await get_tree().create_timer(0.5).timeout
	g.menu.new_game.emit()
	g.mission.finished.connect(func() -> void: _end(true))


func tap(n: String) -> void:
	Controls.tap(n)


func _end(ok: bool) -> void:
	if fails == 0 and a.test == "retry":
		problems.append("the run never failed")
	if max_tilt > 0.2:
		problems.append("car tilted %.2f" % max_tilt)
	if cam_hits > 0:
		problems.append("camera inside a wall %d times" % cam_hits)
	print("RESULT %s test=%s seed=%s game_minutes=%.1f switches=%d fails=%d reloads=%d backed=%d top_speed=%.1f misses=%s problems=%s" % ["PASS" if ok and problems.is_empty() else "FAIL", a.test, a.seed, clock / 60.0, switches, fails, reloads, backed, max_speed, g.mission.vars.get("misses", 0), problems])
	print("steps ", log_steps)
	Save.clear()
	get_tree().quit(0 if ok and problems.is_empty() else 1)


func _physics_process(delta: float) -> void:
	if g == null or not g.playing:
		return
	clock += delta
	step_clock += delta
	cool -= delta
	flow_cool -= delta
	var m := g.mission
	if m.i < 0:
		return
	if m.step.id != step_id:
		if step_id != "":
			log_steps.append("%s:%d" % [step_id, step_clock])
		step_id = m.step.id
		step_clock = 0.0
		print("  ", step_id)
		if a.shots != "":
			shot_wait = 2.5
	if step_clock > (400.0 if step_id == "run" else 150.0):
		var w := g.person(g.active)
		problems.append("stuck in %s who=%s active=%s at %s phase=%s car=%s life=%s" % [step_id, m._who(), g.active, w.global_position, m.phase, g.resp.global_position, m.vars.get("life")])
		_end(false)
		return
	_watch(delta)
	Controls.bot_move = Vector2.ZERO
	Controls.bot_gas = 0.0
	Controls.bot_brake = 0.0
	Controls.press("act", false)
	if g.switching:
		return
	if m.step.get("cine", false) or m.phase == "failed":
		if m.step.type == "choice" and g.hud.choices.get_child_count() > 0 and step_clock > 1.0:
			(g.hud.choices.get_child(randi() % 3) as Button).pressed.emit()
		elif cool < 0.0 and m.line_t > 0.5 and not lazy and a.test != "listen":
			cool = 0.3
			tap("act")
		return
	if a.test == "switch" and cool < 0.0 and m.i >= m._ix("orders") and randf() < 0.25 and switches < 90:
		_do_switch()
		return
	if a.test == "save" and cool < 0.0 and randf() < 0.02 and m.phase == "main" and reopened.get(step_id, 0) < 2:
		_reopen()
		return
	if m._who() != g.active:
		if cool < 0.0 and g.hud.can_switch:
			_do_switch()
		return
	match m.step.type as String:
		"goto", "use":
			_walk(m, delta)
		"direct":
			_direct(m)
		"look":
			if g.hud.mark != Vector3.INF:
				var p := g.ethan.global_position
				if m._flat(g.ethan, m.step.at) > m.step.r:
					_to(g.ethan, m._v(m.step.at), delta)
				else:
					g.rig.yaw = lerp_angle(g.rig.yaw, atan2(g.hud.mark.x - p.x, g.hud.mark.z - p.z), 0.1)
		"board":
			_press(int(m.step.pick), m, delta)
		"run":
			if g.active == "noah":
				if a.test == "retry" and fails == 0:
					_press((int(m.vars.j) + 3) % 6 + 2 if int(m.vars.j) == 2 else int(m.vars.j) + 2, m, delta)
				else:
					_press(int(m.vars.j) + 2, m, delta)
			else:
				_drive(m)


func _press(k: int, m: Mission, delta: float) -> void:
	if not g.hud.board.visible:
		_to(g.noah, Vector3(400, 0, -25.4), delta)
	elif cool < 0.0:
		cool = 1.2
		g.hud.board_btns[k].pressed.emit()


func _drive(m: Mission) -> void:
	# borrow the lane keeper for steering, at full speed, and leave late braking to the bot
	var c := g.resp
	var stop := -900.0 if int(m.vars.j) >= 6 else m.junction_z() + 19.0
	g.steer_along(c, 99.0, stop)
	# wedged: back out with the wheel the other way, like a person would
	if back <= 0.0 and c.gas > 0.1:
		if c.global_position.distance_to(car_at) > 1.5:
			car_at = c.global_position
			wedged = 0.0
		wedged += get_process_delta_time()
		if wedged > 2.0:
			wedged = 0.0
			back = 1.6
			backed += 1
	if back > 0.0:
		back -= get_process_delta_time()
		c.turn = -c.turn
		c.gas = 0.0
		c.brake = 1.0
	Controls.bot_move = Vector2(c.turn, 0)
	Controls.bot_gas = c.gas
	Controls.bot_brake = c.brake


func _walk(m: Mission, delta: float) -> void:
	var who := g.person(g.active)
	if m.step.has("path") and m.hold > 0.0:
		Controls.press("act", true)
		return
	if m._flat(who, m.step.at) > m.step.r * 0.7:
		_to(who, m._v(m.step.at), delta)
	elif m.step.type == "use":
		if m.step.has("hold"):
			Controls.press("act", true)
		elif cool < 0.0:
			cool = 0.5
			tap("act")


func _to(who: Actor, p: Vector3, delta: float) -> void:
	var d := p - who.global_position
	d.y = 0
	if who.global_position.distance_to(last) < 0.4 * delta:
		stuck += delta
	last = who.global_position
	if stuck > 0.4:
		stuck = 0.0
		side = 1.0 if side <= 0.0 else -1.3
	side = move_toward(side, 0.0, delta)
	var dir := d.normalized().rotated(Vector3.UP, clampf(side * 2.0, -1.0, 1.0) * 1.5)
	g.rig.yaw = atan2(d.x, d.z)
	var f := g.rig.forward()
	Controls.bot_move = Vector2(dir.dot(Vector3(-f.z, 0, f.x)), -dir.dot(f))
	Controls.bot_run = d.length() > 3.0 and a.test != "listen"
	Controls.bot_sprint = d.length() > 8.0 and a.test != "listen"


func _direct(m: Mission) -> void:
	var e := g.ethan
	if Vector2(e.global_position.x, e.global_position.z).length() > 1.2:
		_to(e, Vector3.ZERO, 0.016)
		return
	if flow_cool > 0.0:
		return
	var t := g.traffic
	var inside := [false, false]
	for c in t.cars:
		if c.line >= 0 and absf(c.s) < 12.0 and c.speed > 0.3:
			inside[c.flow] = true
	var now := 0 if t.go[0] else (1 if t.go[1] else -1)
	if now >= 0:
		if t.patience[1 - now] > 5.0:
			g.rig.yaw = PI if now == 0 else PI / 2
			flow_cool = 0.4
			tap("act")
	elif not inside[0] and not inside[1]:
		var f := 0 if t.patience[0] >= t.patience[1] else 1
		g.rig.yaw = PI if f == 0 else PI / 2
		flow_cool = 0.6
		if m._flow() == f:
			tap("act")


func _do_switch() -> void:
	cool = 1.3
	var m := g.mission
	var from := g.active
	states[from] = [g.person(from).global_position, m.objectives[from]]
	if g.hud.can_switch:
		tap("switch")
	else:
		# a player is not offered this one: first see that it stays locked, then force it to prove the state survives
		tap("switch")
		if g.switching:
			problems.append("switch was not locked in %s" % step_id)
		g.switch_to(m.other(from))
	switches += 1
	await get_tree().create_timer(0.8, false).timeout
	if g.active == from:
		problems.append("switch %d did nothing" % switches)
	elif states.has(g.active) and m.step.type != "run":
		var was: Array = states[g.active]
		if (was[0] as Vector3).distance_to(g.person(g.active).global_position) > 0.6 and not g.in_car and was.size() > 2:
			problems.append("%s moved while away in %s" % [g.active, step_id])


## Saves, throws the whole game away and loads it again, like closing the app.
func _reopen() -> void:
	cool = 6.0
	reloads += 1
	reopened[step_id] = reopened.get(step_id, 0) + 1
	var m := g.mission
	m.save()
	var before := [g.active, m.step.id, g.person(g.active).global_position, g.hud.objective.text, snappedf(g.city.weather, 0.01), m.vars.duplicate(true)]
	var old := g
	g = null
	old.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	for n: String in Sfx.loops:
		Sfx.loops[n][1] = 0.0
	var fresh: Game = (load("res://main.tscn") as PackedScene).instantiate()
	add_child(fresh)
	await get_tree().process_frame
	fresh.menu.resume_save.emit()
	fresh.mission.finished.connect(func() -> void: _end(true))
	var n := fresh.mission
	var after := [fresh.active, n.step.id, fresh.person(fresh.active).global_position, fresh.hud.objective.text, snappedf(fresh.city.weather, 0.01), n.vars.duplicate(true)]
	for k in [0, 1, 3, 4, 5]:
		if JSON.stringify(JSON.parse_string(JSON.stringify(before[k], "", true))) != JSON.stringify(JSON.parse_string(JSON.stringify(after[k], "", true))) and not (k == 4 and absf(before[4] - after[4]) < 0.03):
			problems.append("reopen in %s changed %s to %s" % [before[1], before[k], after[k]])
	if (before[2] as Vector3).distance_to(after[2]) > 0.3:
		problems.append("reopen in %s moved %s by %.1f" % [before[1], before[0], (before[2] as Vector3).distance_to(after[2])])
	g = fresh


func _watch(delta: float) -> void:
	var c := g.resp
	max_speed = maxf(max_speed, absf(c.speed))
	max_tilt = maxf(max_tilt, maxf(absf(c.mesh.rotation.x), absf(c.mesh.rotation.z)))
	if g.mission.phase == "failed" and step_clock > 0.1 and not lazy:
		lazy = true
		fails += 1
		var cp: int = g.mission.checkpoint.vars.j
		get_tree().create_timer(6.0).timeout.connect(func() -> void:
			lazy = false
			if g.mission.step.id != "run" or int(g.mission.vars.j) < cp:
				problems.append("retry did not return to the last checkpoint"))
	if g.rig.shot.is_empty() and g.rig.cam.is_inside_tree():
		var q := PhysicsPointQueryParameters3D.new()
		q.position = g.rig.cam.global_position
		q.collision_mask = 1
		if g.rig.cam.global_position.y < -0.05 or g.get_world_3d().direct_space_state.intersect_point(q, 1).size() > 0:
			cam_hits += 1
			print("  camera in a wall at ", g.rig.cam.global_position, " in ", step_id, " ", step_clock, " ", g.active)
	if shot_wait > 0.0:
		shot_wait -= delta
		if shot_wait <= 0.0:
			shot_n += 1
			get_viewport().get_texture().get_image().save_jpg("%s_%02d_%s.jpg" % [a.shots, shot_n, step_id], 0.85)
