extends Node
## Crosses the street in front of traffic and checks what the drivers do. --test=cross|stand|jump|flow --seed=1
## Run with --fixed-fps 60 and no time scale, so every step is the real 1/60 second.
var g: Game
var a := {"test": "cross", "seed": "1", "speed": "1"}
var bad: Array[String] = []
var seen := {}
var hits := 0
var hard := 0
var watch := false
var closest := 99.0
var overlaps := 0
var popped := 0
var born := 0
var worst_jump := 0.0
var cost := 0.0
var ticks := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for s in OS.get_cmdline_user_args():
		var k := s.trim_prefix("--").split("=")
		a[k[0]] = k[1]
	seed(int(a.seed))
	Save.path = "user://traffic_%s_%s.json" % [a.test, a.seed]
	Save.clear()
	Controls.bot = true
	Controls.device = "touch"
	Engine.time_scale = float(a.speed)
	Engine.max_physics_steps_per_frame = 64
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await _wait(0.3)
	g.menu.new_game.emit()
	g.mission._enter(g.mission._ix("walk"))
	g.mission.queue.clear()
	g.traffic.struck.connect(func(w: Actor, _p: Vector3, v: float) -> void:
		if w == g.ethan:
			hits += 1
			hard += int(v >= 3.0)
			print("  struck at %.1f m/s, ethan %s" % [v, g.ethan.global_position]))
	await _wait(1.0)
	watch = true
	await call(a.test)
	watch = false
	if popped > 0:
		bad.append("%d cars appeared or vanished in the open" % popped)
	if overlaps > 0:
		bad.append("cars overlapped in %d ticks" % overlaps)
	if worst_jump > 0.3:
		bad.append("a car jumped %.1f m" % worst_jump)
	print("  physics step %.2f ms" % (cost / maxi(ticks, 1) * 1000.0))
	print("RESULT %s traffic %s seed=%s hits=%d hard=%d new_cars=%d cars=%d closest=%.2f %s" % ["PASS" if bad.is_empty() else "FAIL", a.test, a.seed, hits, hard, born, g.traffic.cars.size(), closest, bad])
	Save.clear()
	get_tree().quit()


func _wait(s: float) -> void:
	await get_tree().create_timer(s, true, true).timeout


func _hidden(p: Vector3) -> bool:
	return g.cruise.unseen(p)


func _all() -> Array:
	return g.traffic.cars + g.cruise.cars


func _physics_process(_d: float) -> void:
	if not watch:
		seen.clear()
		return
	cost += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	ticks += 1
	var now := {}
	for c: Dictionary in _all():
		var id: int = c.node.get_instance_id()
		var p: Vector3 = c.node.position
		now[id] = p
		if not seen.is_empty():
			if not seen.has(id):
				born += 1
				if not _hidden(p):
					popped += 1
					print("  appeared at ", p)
			else:
				worst_jump = maxf(worst_jump, p.distance_to(seen[id]))
				if p.distance_to(seen[id]) > 0.5:
					print("  jumped from ", seen[id], " to ", p)
	for id: int in seen:
		if not now.has(id) and not _hidden(seen[id]):
			popped += 1
			print("  vanished at ", seen[id])
	seen = now
	var cars := _all()
	for i in cars.size():
		for j in range(i + 1, cars.size()):
			if (cars[i].speed > 0.3 or cars[j].speed > 0.3) and _over(cars[i], cars[j]):
				overlaps += 1
				if overlaps < 4:
					print("  overlap ", cars[i].node.position, cars[i].line, " ", cars[j].node.position, cars[j].line)


func _over(x: Dictionary, y: Dictionary) -> bool:
	var d: Vector3 = y.node.position - x.node.position
	if d.length_squared() > 40.0:
		return false
	for pair: Array in [[x, y, d], [y, x, -d]]:
		for f: float in [-0.45, 0.0, 0.45]:
			var q: Vector3 = pair[2] + pair[1].node.basis.z * f * pair[1].len
			if absf(q.dot(pair[0].node.basis.z)) < pair[0].len * 0.5 - 0.05 and absf(q.dot(pair[0].node.basis.x)) < Traffic.WIDE[pair[0].kind] * 0.5 - 0.05:
				return true
	return false


func _go(to: Vector3, run: bool, most := 14.0) -> void:
	var t := 0.0
	var still := 0.0
	var around := 0.0
	while t < most and g.mission.phase != "failed":
		var d := to - g.ethan.global_position
		d.y = 0
		if d.length() < 0.4:
			break
		g.rig.yaw = atan2(d.x, d.z)
		# a person walks around a car that stopped in the way
		still = still + 1.0 / 60.0 if t > 0.5 and g.ethan.get_real_velocity().length() < 0.2 else 0.0
		if still > 0.4:
			around = 1.2
		around -= 1.0 / 60.0
		Controls.bot_move = Vector2(-0.8 if d.x + d.z < 0.0 and absf(d.x) > absf(d.z) else 0.8, -0.5) if around > 0.0 else Vector2(0, -1)
		Controls.bot_run = run
		await get_tree().physics_frame
		t += 1.0 / 60.0
	Controls.bot_move = Vector2.ZERO


## Ten crossings on the painted crosswalks at random moments, half of them running. Nobody may hit him.
func cross() -> void:
	var spots := [[Vector3(7.9, 0.15, 8.5), Vector3(-7.9, 0.15, 8.5)], [Vector3(9.4, 0.15, 7.2), Vector3(9.4, 0.15, -7.2)], [Vector3(-9.4, 0.15, 7.2), Vector3(-9.4, 0.15, -7.2)], [Vector3(7.9, 0.15, -8.5), Vector3(-7.9, 0.15, -8.5)]]
	for i in 10:
		var w: Array = spots[i % 4]
		g.ethan.put(w[0], 0.0)
		await _wait(randf_range(0.5, 5.0))
		await _go(w[1], i % 2 == 1)
		if g.ethan.global_position.distance_to(w[1]) > 1.0:
			for c in g.traffic.cars:
				if c.node.position.distance_to(g.ethan.global_position) < 7.0:
					print("  beside ", c.kind, " ", c.node.position, " s=", c.s, " v=", c.speed, " see=", c.see, " go=", g.traffic.go)
			bad.append("crossing %d did not finish, at %s" % [i, g.ethan.global_position])
	if hits > 0:
		bad.append("hit on a crosswalk")


## Stands in each lane away from the crosswalk. Cars must stop in front of him and go on when he leaves.
func stand() -> void:
	for p: Vector3 in [Vector3(5.1, 0, 30), Vector3(-5.1, 0, 32), Vector3(-36, 0, 3), Vector3(36, 0, -3), City.at(1.9, -60.0)]:
		for i in range(g.traffic.cars.size() - 1, -1, -1):
			var c: Dictionary = g.traffic.cars[i]
			if c.line >= 0 and c.node.position.distance_to(p) < 16.0:
				seen.erase(c.node.get_instance_id())
				c.node.queue_free()
				g.traffic.cars.remove_at(i)
		g.ethan.put(p, 0.0)
		var near := 99.0
		for k in (40 if p.z < -50.0 else 20) * 60:
			await get_tree().physics_frame
			for c in g.traffic.cars:
				if c.line >= 0:
					var d: Vector3 = p - c.node.position
					var f := d.dot(c.node.basis.z)
					if f > 0.0 and absf(d.dot(c.node.basis.x)) < 1.0:
						near = minf(near, f - c.len * 0.5)
		closest = minf(closest, near)
		print("  lane %s: nearest bumper %.2f m" % [p, near])
		if near < 0.5 or near > 6.0:
			bad.append("lane %s nearest %.2f" % [p, near])
	if hits > 0:
		bad.append("hit while standing still")


## Steps out right in front of a fast car. It cannot stop, so he is knocked down and goes back to the checkpoint.
func jump() -> void:
	var t := 0.0
	while t < 60.0 and hard == 0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		for c in g.traffic.cars:
			if c.line >= 0 and c.speed > 6.0 and absf(c.node.position.x) < 60.0 and c.node.position.z > -50.0 and c.node.position.z < 60.0:
				g.ethan.put(c.node.position + c.node.basis.z * (c.len * 0.5 + 1.2), 0.0)
				await _wait(0.8)
				break
	if hard == 0:
		bad.append("never hit")
		return
	await _wait(0.2)
	if not g.ethan.down or g.mission.phase != "failed":
		bad.append("no consequence")
	watch = false
	await _wait(5.0)
	if g.ethan.down or g.mission.phase != "main" or g.mission.step.id != "walk":
		bad.append("did not come back: %s %s" % [g.mission.step.id, g.mission.phase])
	if g.ethan.model.rotation.length() > 0.01:
		bad.append("still tilted")


## Four minutes of ordinary traffic.
func flow() -> void:
	g.ethan.put(Vector3(9.3, 0.16, 50), PI)
	var moved := [0, 0]
	g.traffic.cleared.connect(func(f: int) -> void: moved[f] += 1)
	await _wait(150.0)
	print("  through: avenue %d, cross %d" % moved)
	if moved[0] < 15 or moved[1] < 15:
		bad.append("traffic is stuck %s" % [moved])
