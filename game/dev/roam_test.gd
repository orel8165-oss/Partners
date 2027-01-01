extends Node
## Plays free roam: walks to the car, drives to one place after another along the map's route, gets out, and is run over.
## Run with --fixed-fps 60. --secs=90 is how long it drives. --walk=1 walks to every place from its nearest street. With --shots=prefix it saves pictures instead (needs a screen).
var g: Game
var a := {"secs": "90", "shots": "", "lang": "he", "seed": "1", "walk": ""}
var bad: Array[String] = []
var seen := {}
var watch := false
var popped := 0
var overlaps := 0
var crashes := 0
var way := 0.0
var most_near := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for s in OS.get_cmdline_user_args():
		var k := s.trim_prefix("--").split("=")
		a[k[0]] = k[1]
	# frames are only drawn for pictures. Needs --fixed-fps 60.
	RenderingServer.render_loop_enabled = false
	seed(int(a.seed))
	Save.path = "user://roam_test.json"
	Settings.values.language = a.lang
	Settings.apply()
	Controls.bot = true
	Controls.device = "touch"
	Engine.max_physics_steps_per_frame = 64
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await _wait(0.3)
	g.roam.found = {}
	g.menu.free_roam.emit()
	await _wait(1.5)
	check(g.roam.on and g.playing, "free roam starts")
	check(g.cruise.cars.size() > 5, "there is traffic, %d cars" % g.cruise.cars.size())
	check(not g.hud.can_switch, "no switching")
	if a.walk != "":
		await _reach()
		return
	watch = true
	await _shot("walk")
	g.ethan.put(g.resp.global_position + Vector3(1.9, 0.1, 0), PI)
	await _wait(0.3)
	check(g.hud.act.visible and g.hud.act_label == tr("ACT_ENTER_CAR"), "the button offers the car")
	Controls.tap("act")
	await _wait(0.3)
	check(g.in_car, "in the car")
	await _shot("drive")
	await _drive_about(float(a.secs))
	g.toggle_map()
	await _wait(0.2)
	check(g.hud.big_map.visible, "the map opens")
	await _shot("map")
	var bm := g.hud.big_map
	bm.zoom = 1.0
	bm.c = Vector2(0, -300)
	bm._keep_in()
	await _shot("map_far")
	bm._tap(Vector2(bm.size.x * 0.5, bm.size.y * 0.4))
	check(g.roam.goal != Vector3.INF, "a tap on the map sets a destination")
	bm.zoom = 2.4
	bm._keep_in()
	await _shot("map_near")
	g.toggle_map()
	while absf(g.resp.speed) > 1.0:
		_hands(0.0, 0.0, 1.0)
		await get_tree().physics_frame
	_hands(0.0, 0.0, 0.0)
	await _wait(0.4)
	check(g.hud.act.visible, "the button offers to get out")
	Controls.tap("act")
	await _wait(0.5)
	check(not g.in_car and g.ethan.visible, "out of the car")
	check(g.ethan.global_position.distance_to(g.resp.global_position) < 5.0, "beside the car")
	await _shot("out")
	g._struck(g.ethan, Vector3(0, 0, -1), 7.0)
	await _wait(5.5)
	check(g.roam.on and not g.ethan.down, "on his feet again after being run over")
	g.pause()
	await _wait(0.2)
	await _shot("pause")
	g.menu.resumed.emit()
	await _wait(0.2)
	check(not get_tree().paused, "the game goes on after a pause")
	watch = false
	g.menu.new_game.emit()
	await _wait(1.0)
	check(not g.roam.on and g.mission.i >= 0, "the mission starts after free roam")
	if popped > 0:
		bad.append("%d cars appeared or vanished in the open" % popped)
	if overlaps > 20:
		bad.append("cars overlapped in %d ticks" % overlaps)
	print("RESULT %s roam metres=%d found=%d people_near=%d overlaps=%d crashes=%d cars=%d %s" % ["PASS" if bad.is_empty() else "FAIL", way, g.roam.found.size(), most_near, overlaps, crashes, g.cruise.cars.size(), bad])
	Save.clear()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Roam.FILE))
	get_tree().quit()


## Every place can be reached on foot from the street beside it.
func _reach() -> void:
	g.cruise.clear()
	g.cruise.set_physics_process(false)
	for p: Array in Roam.PLACES:
		g.roam.found = {}
		# a warehouse stands between the street and the pier, so he starts behind it
		g.ethan.put(Vector3(-40, 0.3, 160) if p[0] == "PLACE_PIER" else (g.cruise._snap(p[1])[0] as Vector3) + Vector3(0, 0.3, 0), 0.0)
		var t := 0.0
		while t < 30.0 and not g.roam.found.has(p[0]):
			var d: Vector3 = p[1] - g.ethan.global_position
			g.rig.yaw = atan2(d.x, d.z)
			Controls.bot_move = Vector2(0, -1)
			Controls.bot_sprint = true
			await get_tree().physics_frame
			t += 1.0 / 60.0
		check(g.roam.found.has(p[0]), "%s not reached, stopped at %s" % [p[0], g.ethan.global_position])
		check(g.ethan.global_position.y > -1.5, "%s fell to %s" % [p[0], g.ethan.global_position])
	print("RESULT %s reach %s" % ["PASS" if bad.is_empty() else "FAIL", bad])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Roam.FILE))
	get_tree().quit()


func check(ok: bool, what: String) -> void:
	if not ok:
		bad.append(what)
		print("  FAIL ", what)


func _wait(s: float) -> void:
	await get_tree().create_timer(s, true, true).timeout


func _shot(n: String) -> void:
	if a.shots == "":
		return
	RenderingServer.render_loop_enabled = true
	for k in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s_%s.jpg" % [a.shots, n], 0.9)
	print(n, " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	RenderingServer.render_loop_enabled = false


func _hands(turn: float, gas: float, brake: float) -> void:
	Controls.bot_move = Vector2(turn, 0)
	Controls.bot_gas = gas
	Controls.bot_brake = brake


## Follows the line on the map, as a player would.
func _drive_about(secs: float) -> void:
	var t := 0.0
	var still := 0.0
	var back := 0.0
	var pts := PackedVector3Array()
	while t < secs:
		t += 1.0 / 60.0
		if int(t * 60.0) % 30 == 0 or pts.is_empty():
			pts = g.cruise.route(g.resp.global_position, g.roam.target())
		var at := g.resp.global_position
		# a point 9 metres along the line, a little to the right of the middle
		var left := 9.0 + absf(g.resp.speed) * 0.5
		var aim := pts[-1]
		var corner := 99.0
		for i in range(2, pts.size()):
			var d := pts[i].distance_to(pts[i - 1])
			if left < d:
				aim = pts[i - 1].move_toward(pts[i], left)
				break
			left -= d
			corner = minf(corner, 0.0)
		var f := g.resp.forward()
		var to := aim - at
		to.y = 0.0
		# keep to the right of the line, where the lane is
		to += Vector3(-to.z, 0, to.x).normalized() * 2.4
		to.y = 0.0
		var right := Vector3(-f.z, 0, f.x)
		var err := atan2((to.normalized() * 1.0).dot(right), to.dot(f) / maxf(to.length(), 0.1))
		var top := 13.0 if absf(err) < 0.2 else 5.0
		for c: Dictionary in g.cruise.cars:
			var q: Vector3 = c.node.position - at
			if q.length() < 9.0 + g.resp.speed and q.normalized().dot(f) > 0.93:
				top = minf(top, c.speed)
		still = still + 1.0 / 60.0 if absf(g.resp.speed) < 0.4 else 0.0
		if still > 4.0:
			back = 1.6
			still = 0.0
			crashes += 1
			print("  stuck at ", at, " facing ", f, " aim ", aim, " top ", top)
		back -= 1.0 / 60.0
		if back > 0.0:
			_hands(-signf(err), 0.0, 1.0)
		else:
			_hands(clampf(err * 2.0, -1, 1), 0.7 if g.resp.speed < top else 0.0, 0.7 if g.resp.speed > top + 1.5 else 0.0)
		await get_tree().physics_frame
		way += g.resp.global_position.distance_to(at)
		if g.roam.target() == Vector3.INF:
			break


func _physics_process(_d: float) -> void:
	if not watch:
		return
	var now := {}
	var cars := g.cruise.cars
	for c: Dictionary in cars:
		now[c.node.get_instance_id()] = c.node.position
	if not seen.is_empty():
		for id: int in now:
			if not seen.has(id) and not g.cruise.unseen(now[id]):
				popped += 1
				print("  appeared at ", now[id])
		for id: int in seen:
			if not now.has(id) and not g.cruise.unseen(seen[id]):
				popped += 1
				print("  vanished at ", seen[id])
	seen = now
	for i in cars.size():
		for j in range(i + 1, cars.size()):
			var d: Vector3 = cars[i].node.position - cars[j].node.position
			if d.length_squared() < 40.0 and absf(d.dot(cars[j].node.basis.z)) < (cars[i].len + cars[j].len) * 0.5 - 0.2 and absf(d.dot(cars[j].node.basis.x)) < 1.7 and absf(cars[i].node.basis.z.dot(cars[j].node.basis.z)) > 0.9:
				overlaps += 1
				if overlaps % 200 == 1:
					print("  overlap ", cars[i].node.position, " ", cars[j].node.position)
	var near := 0
	for w in g.walkers:
		near += int(w.visible and w.global_position.distance_to(g._camera_at() if g.has_method("_camera_at") else g.rig.global_position) < 80.0)
	most_near = maxi(most_near, near)
