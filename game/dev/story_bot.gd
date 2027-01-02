extends Node
## Plays the story through its real controls. Args: --from=1.1 --to=1.3 --speed=4 --pick=0 (which answer to every choice, or "house=1,final=2") --lazy to hear every line
## --shots=dir keeps a picture of every step. It knows only what a player sees: the marker, the buttons, the choices and the tasks.

var g: Game
var a := {"from": "1.1", "to": "", "speed": "4", "pick": "0", "shots": "", "scene": "0"}
var s: Story
var cool := 0.0
var step_id := ""
var step_t := 0.0
var clock := 0.0
var log_: Array = []
var problems: Array[String] = []
var fails := 0
var was := ""
var still := 0.0
var last := Vector3.ZERO
var side := 0.0
var back := 0.0
var road := PackedVector3Array()
var road_t := 0.0
var mission := ""
var mission_t := 0.0
var shot_in := -1.0
var most := [0, 0]
var patience := 14.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -5
	for x in OS.get_cmdline_user_args():
		var k := x.trim_prefix("--").split("=", true, 1)
		a[k[0]] = k[1] if k.size() > 1 else "1"
	if a.to == "":
		a.to = a.from
	seed(7)
	Save.path = "user://story_%s_%s.json" % [a.from, a.pick.md5_text().left(4)]
	Controls.bot = true
	Controls.device = "touch"
	Engine.time_scale = float(a.speed)
	Engine.max_physics_steps_per_frame = 64
	g = (load("res://main.tscn") as PackedScene).instantiate()
	add_child(g)
	await get_tree().create_timer(0.3).timeout
	s = g.story
	s.file = "user://progress_%s_%s.json" % [a.from, a.pick.md5_text().left(4)]
	s.choices = {}
	for c: String in Story.HONEST + ["hospital", "name", "record", "final"]:
		if a.pick.is_valid_int():
			s.choices[c] = int(a.pick)
	for c: String in a.pick.split(",", false):
		if c.contains("="):
			s.choices[c.get_slice("=", 0)] = int(c.get_slice("=", 1))
	s.finished.connect(func() -> void: _end(true))
	g.play(a.from)
	if a.scene != "0":
		s._enter(int(a.scene))


func _want(c: String, n: int) -> int:
	for p: String in a.pick.split(","):
		if p.begins_with(c + "="):
			return int(p.get_slice("=", 1))
	return mini(int(a.pick), n - 1) if a.pick.is_valid_int() else 0


func _end(good: bool) -> void:
	_mission_done()
	print("RESULT %s %s to %s pick=%s minutes=%.1f fails=%d problems=%s most_draws=%d most_triangles=%d" % ["PASS" if good and problems.is_empty() else "FAIL", a.from, a.to, a.pick, clock / 60.0, fails, problems, most[0], most[1]])
	get_tree().quit(0 if good and problems.is_empty() else 1)


func _mission_done() -> void:
	if mission != "":
		print("MISSION %s %.1f min %s" % [mission, mission_t / 60.0, " ".join(log_)])
	log_.clear()
	mission_t = 0.0


func _physics_process(delta: float) -> void:
	if g == null or s == null or not g.playing:
		return
	if g.mission != s:
		if mission != "1.4":
			_mission_done()
			mission = "1.4"
			if Story.ORDER.find(a.to) < 3:
				_end(true)
			else:
				g.mission.finished.emit()
		return
	clock += delta
	mission_t += delta
	step_t += delta
	cool -= delta
	if s.id != mission:
		_mission_done()
		mission = s.id
		if Story.ORDER.find(mission) > Story.ORDER.find(a.to):
			mission = ""
			_end(true)
			return
	if s.step.id != step_id:
		if step_id != "":
			log_.append("%s:%d" % [step_id.get_slice("#", 1), step_t])
		step_id = s.step.id
		if a.has("v"):
			print("  %s %s %s" % [step_id, s.step.t, s.step.get("at", "")])
		step_t = 0.0
		road.clear()
		shot_in = 1.6 if s.step.t != "chase" else 9.0
	if shot_in > 0.0 and a.shots != "":
		shot_in -= delta
		# without a graphics card, drawing only just before a picture saves most of the time. Needs --fixed-fps, and no GPU particles in the picture
		RenderingServer.render_loop_enabled = shot_in < 0.35
		if shot_in <= 0.0:
			_shot()
	if s.phase == "failed" and was != "failed":
		fails += 1
		print("  failed %s %s at %s life %.2f" % [step_id, s.step.t, _me(), s.life])
		if fails > 12:
			problems.append("fails too often")
			_end(false)
			return
	was = s.phase
	if step_t > 170.0:
		for list: Array in [g.cruise.cars, g.traffic.cars]:
			for o: Dictionary in list:
				if g.in_car and o.node.global_position.distance_to(_me()) < 22.0:
					print("  near: ", o.kind, " ", o.node.global_position, " ", o.speed)
		problems.append("stuck in %s %s who=%s active=%s at=%s to=%s phase=%s place=%s" % [step_id, s.step, s._who(), g.active, _me(), g.hud.mark, s.phase, s.shown])
		_end(false)
		return
	Controls.bot_move = Vector2.ZERO
	Controls.bot_run = false
	Controls.bot_sprint = false
	Controls.bot_gas = 0.0
	Controls.bot_brake = 0.0
	Controls.press("act", false)
	if g.switching or s.phase == "failed":
		return
	if is_instance_valid(s.puzzle):
		if cool < 0.0 and step_t > 1.0:
			cool = 0.05 if s.puzzle.kind == "timing" else 0.15
			s.puzzle.hint_press()
		return
	if g.hud.choices.get_child_count() > 0:
		if step_t > 1.5 and cool < 0.0:
			cool = 1.0
			var n: int = s.step.right if s.step.t == "quiz" else _want(s.step.choice, g.hud.choices.get_child_count())
			(g.hud.choices.get_child(n) as Button).pressed.emit()
		return
	if s.step.get("cine", false):
		if cool < 0.0 and not a.has("lazy") and s.line_t > 0.5 and (a.shots == "" or shot_in <= 0.0):
			cool = 0.3
			Controls.tap("act")
		return
	if s._who() != g.active:
		if cool < 0.0 and g.hud.can_switch:
			cool = 1.5
			Controls.tap("switch")
		return
	if s.phase != "main":
		return
	match s.step.t as String:
		"go", "use", "find":
			_walk(delta)
		"drive":
			_drive(s.spot(s.step.at).at, 21.0, delta)
		"chase":
			if g.in_car:
				var d := g.resp.global_position.distance_to(s.target_node.global_position)
				var v: float = s.target_speed
				_drive(s.target_node.global_position, clampf(v + (d - (22.0 if s.step.mode == "tail" else 7.0)) * 0.5, 0.0, 25.0), delta)
			else:
				_to(s.target_node.global_position, delta, true)


func _me() -> Vector3:
	return g.resp.global_position if g.in_car else s.actor().global_position


func _walk(delta: float) -> void:
	if g.hud.act_label != "":
		if s.step.has("hold"):
			Controls.press("act", true)
		elif cool < 0.0:
			cool = 0.5
			Controls.tap("act")
		return
	var p := g.hud.mark
	if p == Vector3.INF:
		return
	var sneaky := false
	for x in s.guards:
		if x.calm() and x.at().global_position.distance_to(p) < 30.0:
			sneaky = true
	if sneaky:
		_sneak(p, delta)
	else:
		_to(p, delta, s.step.has("time"))


## Waits while somebody looks this way, like a careful player.
func _sneak(p: Vector3, delta: float) -> void:
	patience -= delta
	if patience < 0.0:
		if patience < -7.0:
			patience = 14.0
		_to(p, delta, false)
		return
	var me := s.actor()
	var w := s.way(me.global_position, p)
	var ahead := me.global_position
	for q in w:
		if q.distance_to(me.global_position) > 1.6:
			ahead = q
			break
	for x in s.guards:
		var n := x.at()
		for test: Vector3 in [ahead, me.global_position]:
			var d := test - n.global_position
			d.y = 0.0
			var f := n.global_basis.z
			if d.length() < x.reach + 0.6 and absf(Vector2(f.x, f.z).angle_to(Vector2(d.x, d.z))) < Guard.WIDE + 0.25:
				var ray := PhysicsRayQueryParameters3D.create(n.global_position + Vector3(0, 1.55, 0), test + Vector3(0, 1.1, 0), 1)
				if g.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
					# seen soon: step back out of the light
					var away := (me.global_position - n.global_position).normalized()
					if x.sees(me) > 0.0:
						_push(away.rotated(Vector3.UP, 0.9 if fails % 2 else -0.9), true)
					return
	_to(p, delta, false)


func _push(d: Vector3, run: bool) -> void:
	var f := g.rig.forward()
	var r := Vector3(-f.z, 0, f.x)
	Controls.bot_move = Vector2(d.dot(r), -d.dot(f)).normalized()
	Controls.bot_run = run


func _to(p: Vector3, delta: float, run: bool) -> void:
	var me := s.actor()
	var at := me.global_position
	var w := s.way(at, p) if s.shown != "street" else PackedVector3Array([p])
	var next := w[-1]
	for q in w:
		if Vector2(q.x - at.x, q.z - at.z).length() > 0.45:
			next = q
			break
	var d := next - at
	d.y = 0.0
	if at.distance_to(last) < 0.02 * Engine.time_scale / 4.0:
		still += delta
	else:
		still = maxf(still - delta * 0.5, 0.0)
	last = at
	if still > 1.0:
		side = 0.9 * (1.0 if randf() < 0.5 else -1.0)
		still = 0.0
		back = 0.8
	back -= delta
	d = d.normalized()
	if back > 0.0:
		d = d.rotated(Vector3.UP, side * 1.5)
	_push(d, run or s.shown == "street")
	Controls.bot_sprint = run or at.distance_to(p) > 30.0


func _drive(goal: Vector3, top: float, delta: float) -> void:
	var c := g.resp
	var at := c.global_position
	road_t -= delta
	if road.is_empty() or road_t < 0.0:
		road_t = 1.0
		road = g.cruise.route(at, goal) if s.shown == "street" else PackedVector3Array([at, goal])
	var ahead := 7.0 + absf(c.speed) * 0.55
	var aim := road[-1]
	var left := ahead
	var bend := 1e9
	var gone := 0.0
	for k in range(1, road.size()):
		var l := road[k - 1].distance_to(road[k])
		if left >= 0.0 and l >= left:
			aim = road[k - 1].lerp(road[k], left / l)
			left = -1.0
		elif left >= 0.0:
			left -= l
		gone += l
		if k < road.size() - 1:
			var x := (road[k] - road[k - 1]).normalized().dot((road[k + 1] - road[k]).normalized())
			if x < 0.7:
				bend = minf(bend, gone)
	var dir := (aim - at).normalized()
	if s.shown == "street" and at.distance_to(goal) > 25.0:
		aim += Vector3(-dir.z, 0, dir.x) * 2.4
	# go round whatever stands in the way
	var f := c.forward()
	for list: Array in [g.cruise.cars, g.traffic.cars]:
		for o: Dictionary in list:
			var d: Vector3 = o.node.global_position - at
			if d.length() < 10.0 + c.speed and d.normalized().dot(f) > 0.94:
				var right := Vector3(-f.z, 0, f.x)
				aim = at + d + right * (-3.3 if d.dot(right) > -0.6 else 3.3)
				top = minf(top, 9.0 if d.length() < 12.0 else 14.0)
	var err := angle_difference(c.yaw, atan2(aim.x - at.x, aim.z - at.z))
	if bend < 32.0:
		top = minf(top, 7.0 + bend * 0.25)
	still = still + delta if absf(c.speed) < 0.5 and top > 2.0 else 0.0
	if still > 1.5:
		back = 1.6
		still = 0.0
	back -= delta
	if back > 0.0:
		Controls.bot_brake = 1.0
		Controls.bot_move.x = signf(err)
		return
	Controls.bot_move.x = clampf(-err * 2.4, -1.0, 1.0)
	if c.speed < top:
		Controls.bot_gas = 1.0
	elif c.speed > top + 1.5:
		Controls.bot_brake = 0.7


func _shot() -> void:
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	var i := RenderingServer
	most[0] = maxi(most[0], i.get_rendering_info(i.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	if s.shown != "street":
		most[1] = maxi(most[1], i.get_rendering_info(i.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	print("  %s draws %d triangles %d" % [step_id, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [a.shots, step_id.replace("#", "_").replace(".", "_")], 0.85)
	RenderingServer.render_loop_enabled = false
