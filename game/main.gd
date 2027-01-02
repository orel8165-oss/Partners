class_name Game
extends Node3D
## The whole slice: street, vault, both brothers, the cars, the mission and the menus.

var street: Node3D
var city: City
var vault: Vault
var signals: Signals
var traffic: Traffic
var cruise: Cruise
var roam: Roam
var rig: Rig
var ethan: Actor
var noah: Actor
var luis: Actor
var teen: Actor
var walkers: Array[Actor] = []
var resp: Car
var amb: Car
var van: Dictionary = {}
var hud: Hud
var menu: Menu
var mission: Mission           ## what is being played: Lost Signal or the rest of the story
var signal_mission: Mission    ## Lost Signal, which has a stage of its own
var story: Story
var active := "ethan"
var in_car := false
var driver := "ethan"
var playing := false
var switching := false
var place := "street"
var trail: Array[Vector3] = []
var trail_len: Array[float] = []
var amb_s := 0.0
var amb_follow := false
var amb_leave := false
var arms: Array = [[], []]
var title_clock := 0.0
var shot_actor := ""
var sense := 0.0
var steam: GPUParticles3D
var health := 1.0
var drop_later := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit = false
	street = Node3D.new()
	street.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(street)
	city = City.new()
	street.add_child(city)
	signals = Signals.new()
	street.add_child(signals)
	traffic = Traffic.new()
	traffic.signals = signals
	street.add_child(traffic)
	cruise = Cruise.new()
	cruise.city = city
	cruise.traffic = traffic
	traffic.cruise = cruise
	street.add_child(cruise)
	vault = Vault.new()
	vault.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(vault)
	ethan = _person("ethan", street)
	luis = _person("luis", street)
	teen = _person("teen", street)
	noah = _person("noah", self)
	noah.process_mode = Node.PROCESS_MODE_PAUSABLE
	for w: String in ["walker_a", "walker_b", "walker_c", "walker_d"]:
		var a := _person(w, street)
		for m: MeshInstance3D in a.find_children("*", "MeshInstance3D", true, false):
			m.visibility_range_end = 75.0
		walkers.append(a)
	traffic.people = [ethan, teen, luis]
	traffic.people.append_array(walkers)
	traffic.struck.connect(_struck)
	resp = Car.make("responder", Color("2b3036"))
	amb = Car.make("ambulance", Color("e9ecee"))
	street.add_child(resp)
	street.add_child(amb)
	amb.set_physics_process(false)
	cruise.others = [resp, amb]
	_steam()
	rig = Rig.new()
	rig.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(rig)
	hud = Hud.new()
	add_child(hud)
	hud.map.g = self
	hud.big_map.g = self
	menu = Menu.new()
	add_child(menu)
	mission = Mission.new()
	mission.g = self
	mission.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(mission)
	signal_mission = mission
	story = Story.new()
	story.g = self
	story.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(story)
	roam = Roam.new()
	roam.g = self
	roam.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(roam)
	traffic.cleared.connect(mission.car_cleared)
	traffic.near_miss.connect(mission.car_miss)
	Controls.action.connect(_action)
	Controls.device_changed.connect(_mouse)
	menu.new_game.connect(func() -> void: _go(story.start_over))
	menu.chapter.connect(play)
	menu.resume_save.connect(func() -> void: _go(_load))
	menu.free_roam.connect(func() -> void: _go(roam.begin))
	menu.resumed.connect(_unpause)
	menu.retry.connect(func() -> void: _go(mission.retry))
	menu.restart.connect(func() -> void: _go(mission.begin))
	menu.bench.connect(func() -> void: Bench.start(self))
	menu.to_title.connect(func() -> void:
		mission.save()
		_title())
	mission.finished.connect(func() -> void: play("1.5"))
	story.finished.connect(_title)
	_title(true)


func _person(n: String, parent: Node) -> Actor:
	var a := Actor.make(n, 1.0 if n in ["ethan", "noah"] else 0.45)
	parent.add_child(a)
	return a


func _steam() -> void:
	steam = GPUParticles3D.new()
	steam.amount = 26
	steam.lifetime = 2.6
	steam.visibility_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 7, 6))
	var p := ParticleProcessMaterial.new()
	p.direction = Vector3(0.1, 1, 0)
	p.spread = 14.0
	p.initial_velocity_min = 0.9
	p.initial_velocity_max = 1.6
	p.gravity = Vector3(0.15, 0.1, 0)
	p.scale_min = 0.5
	p.scale_max = 1.1
	var gr := Gradient.new()
	gr.set_color(0, Color(0.7, 0.72, 0.76, 0.0))
	gr.add_point(0.2, Color(0.7, 0.72, 0.76, 0.2))
	gr.set_color(1, Color(0.7, 0.72, 0.76, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = gr
	p.color_ramp = gt
	var ct := CurveTexture.new()
	var cv := Curve.new()
	cv.add_point(Vector2(0, 0.35))
	cv.add_point(Vector2(1, 1))
	ct.curve = cv
	p.scale_curve = ct
	steam.process_material = p
	var q := QuadMesh.new()
	q.size = Vector2(1.5, 1.5)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	var sg := Gradient.new()
	sg.set_color(0, Color.WHITE)
	sg.set_color(1, Color(1, 1, 1, 0))
	soft.gradient = sg
	m.albedo_texture = soft
	q.material = m
	steam.draw_pass_1 = q
	steam.layers = City.LAYER_RAIN
	steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	street.add_child(steam)


## Starts any mission of the story by its number.
func play(id: String) -> void:
	_go(_begin_signal if id == "1.4" else story.play.bind(id))


func _begin_signal() -> void:
	if mission != signal_mission:
		mission.stop()
	if Story.ORDER.find(story.reached) < 3:
		story.reached = "1.4"
		story.keep()
	mission.begin()


func person(n: String) -> Actor:
	if mission is Story:
		return story.person(n)
	return {"ethan": ethan, "noah": noah, "luis": luis, "teen": teen}.get(n)


# menus and flow

func _title(first := false) -> void:
	playing = false
	get_tree().paused = false
	mission.stop()
	roam.end()
	hud.reset()
	hud.live = false
	stage_reset()
	ethan.put(City.at(3.0, -11.5), 0.0)
	city.set_weather(1.0)
	signals.all(Signals.OFF)
	traffic.lights = false
	traffic.courtesy = true
	show_place("street")
	Sfx.music("mus_walk")
	title_clock = 0.0
	menu.open("title")
	_mouse()
	if first:
		hud.fader.color.a = 1.0
	hud.fade(0.0, 0.8)


func _go(f: Callable) -> void:
	get_tree().paused = false
	menu.close()
	hud.reset()
	hud.fader.color.a = 1.0
	hud.fade(0.0, 1.0)
	roam.end()
	playing = true
	hud.live = true
	switching = false
	rig.free = true
	f.call()
	_mouse()


func _load() -> void:
	var d := Save.read()
	if d.is_empty():
		story.start_over()
		return
	if d.now.has("mission"):
		story.play(d.now.mission, int(d.now.scene))
		return
	mission.restore(d.now)
	mission.checkpoint = d.checkpoint


func pause() -> void:
	if not playing or get_tree().paused:
		return
	hud.release_all()
	mission.save()
	get_tree().paused = true
	menu.roaming = roam.on
	menu.open("pause")
	_mouse()


func _unpause() -> void:
	get_tree().paused = false
	menu.close()
	_mouse()
	if mission.running:
		mission._refresh()
	hud._layout()


func _mouse() -> void:
	var free: bool = not playing or get_tree().paused or is_instance_valid(story.puzzle) or Controls.device != "keys" or Controls.bot or hud.choices.get_child_count() > 0 or hud.board.visible
	var want := Input.MOUSE_MODE_VISIBLE if free else Input.MOUSE_MODE_CAPTURED
	if Input.mouse_mode != want and not OS.has_feature("mobile"):
		Input.mouse_mode = want


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if playing:
			mission.save()
		get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if playing and not Controls.bot:
			pause()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if menu.news:
			menu.close_news()
		elif hud.big_map.visible:
			toggle_map()
		elif playing and not get_tree().paused:
			pause()
		elif playing:
			_unpause()


## The whole map stops the game while it is open.
func toggle_map() -> void:
	if hud.big_map.visible:
		hud.big_map.hide()
		get_viewport().disable_3d = false
		get_tree().paused = false
	elif playing and not get_tree().paused and not switching and hud.play.visible and hud.map.visible and mission.phase != "failed":
		hud.release_all()
		mission.save()
		get_tree().paused = true
		hud.big_map.show()
		# the map covers everything, so the phone can rest
		get_viewport().disable_3d = true
		Sfx.play("tap")
	_mouse()


func _struck(who: Actor, push: Vector3, speed: float) -> void:
	if who != ethan or ethan.down or not playing or switching or active != "ethan" or mission.phase == "failed" or mission.step.get("cine", false):
		return
	rig.bump(1.0)
	Sfx.play_at("skid", ethan.global_position, 0.6)
	Sfx.play_at("horn1", ethan.global_position, 0.7)
	Sfx.play("clunk", 0.9, 0.6)
	if speed < 3.0 and health > 0.35:
		health -= 0.34
		hud.hurt = maxf(hud.hurt, 0.75)
		ethan.shove(push)
		return
	hud.hurt = 1.6
	hud.release_all()
	ethan.knock(push, speed)
	if roam.on:
		roam.hit()
	else:
		mission.hit()


func _action(n: String) -> void:
	if menu.news:
		if n == "pause":
			menu.close_news()
	elif n == "map" or (n == "pause" and hud.big_map.visible):
		toggle_map()
	elif n == "pause":
		if get_tree().paused and playing:
			_unpause()
		else:
			pause()
	elif n == "switch" and playing and hud.can_switch:
		switch_to(mission.other(active))


# the stage

func stage_reset() -> void:
	health = 1.0
	drop_later = false
	traffic.clear()
	cruise.clear()
	cruise.dark = false
	in_car = false
	amb_follow = false
	amb_leave = false
	trail.clear()
	trail_len.clear()
	arms = [[], []]
	driver = "ethan"
	van = {}
	steam.emitting = false
	steam.visible = false
	signals.all(Signals.GO)
	city.set_weather(0.0)
	vault.set_power(0.0, true)
	for i in 3:
		vault.set_fuse(i, false)
	for i in 8:
		vault.set_bulb(i, 0)
		hud.board_state(i, 1)
	ethan.solid = true
	noah.solid = true
	ethan.visible = true
	ethan.mood = {}
	noah.mood = {}
	for a: Actor in [ethan, noah, luis, teen]:
		a.act("")
		a.hush()
		a.gaze.looking = false
	ethan.put(Vector3(9.3, 0.16, 62), PI)
	noah.put(Vault.AT + Vector3(0.2, 0, 1.2), PI)
	resp.put(City.at(1.9, 19.0), PI)
	resp.beacon = 1.0
	resp.top = 25.0
	amb.put(Vector3(0, 0, 300), PI)
	amb.visible = false
	amb.beacon = 0.0
	luis.visible = false
	luis.solid = false
	luis.put(Vector3(0, -30, 0), 0)
	teen.put(Vector3(10.4, 0.16, 8.3), -PI * 0.75)
	teen.act("phone")
	teen.visible = true
	for i in walkers.size():
		walkers[i].put(Vector3([9.0, -9.2, 10.4, -10.2][i], 0.16, [30.0, 22.0, -20.0, -34.0][i]), [0.0, PI, PI, 0.0][i])
		walkers[i].visible = true
		walkers[i].solid = true
	traffic.stall_avenue()
	traffic.queue_crossing()
	traffic.lights = true
	cruise.fill.call_deferred()


func after_restore() -> void:
	traffic.make_room(ethan.global_position)
	show_place("street" if active == "ethan" else "vault")
	if in_car:
		ethan.visible = false
		ethan.solid = false
	if amb.visible and amb_follow:
		_start_trail()
	if not mission.step.get("cine", false):
		_follow()
	hud.fader.color.a = 1.0
	hud.fade(0.0, 1.2)


## World changes the mission can ask for. now = true puts the end result in place at once.
func fx(e: Array, now: bool) -> void:
	match e[0] as String:
		"title":
			hud.show_title(tr("LS_TITLE"), tr("LS_PLACE"), 4.0)
		"weather":
			if now:
				city.set_weather(e[1])
			else:
				city.turn_weather(e[1], e[2])
		"blackout":
			traffic.ambient = false
			traffic.lights = false
			traffic.go = [false, false]
			cruise.dark = true
			if now:
				signals.all(Signals.OFF)
			else:
				for i in range(6, -1, -1):
					get_tree().create_timer(0.35 + (6 - i) * 0.3, false).timeout.connect(func() -> void:
						signals.put(i, Signals.OFF)
						Sfx.play("clunk", 0.35, 0.8 + i * 0.05))
		"crash":
			van = traffic.park("van", Vector3(7.3, 0.06, -27.3), PI - 0.55)
			van.node.rotation.z = 0.05
			van.mesh.set_instance_shader_parameter("brake", 1.0)
			steam.visible = true
			steam.emitting = true
			steam.position = Vector3(8.5, 1.1, -29.4)
			luis.put(Vector3(7.2, 0.55, -28.2), PI - 0.55)
			if not now:
				Sfx.play_at("skid", Vector3(6, 1, -24), 0.9)
				get_tree().create_timer(0.5, false).timeout.connect(func() -> void:
					Sfx.play_at("crash", Vector3(7, 1, -28), 1.0)
					rig.bump(0.5))
		"queue":
			traffic.directing = true
			traffic.lights = false
			traffic.courtesy = false
			traffic.ambient = true
			traffic.go = [false, false]
		"queue_done":
			traffic.end_queue()
			teen.act("")
			teen.put(Vector3(6.2, 0, 5.4), atan2(-6.2, -5.4))
			if not now:
				ethan.put(Vector3(4.9, 0, 4.2), atan2(1.3, 1.2))
		"drop_queue":
			# nobody disappears while Ethan is looking: the street empties once Noah is on screen
			if now or place == "vault":
				_empty_street()
			else:
				drop_later = true
		"free_luis":
			Sfx.play("door", 0.0 if now else 0.9)
			luis.visible = true
			luis.put(Vector3(8.4, 0.16, -23.6), -PI * 0.5)
			luis.act("sit")
			if not now:
				ethan.put(Vector3(7.1, 0.16, -23.2), atan2(1.3, -0.4))
				ethan.act("kneel")
		"fuse":
			vault.set_fuse(e[1], true)
		"power":
			vault.set_power(1.0, now)
			for i in 8:
				vault.set_bulb(i, 1)
		"arms":
			arms = [[], []]
			for s: Array in [["bus", Vector3(-27, 0, 1.0), 0.35, 0, -1], ["sedan", Vector3(-19, 0, 3.0), PI / 2, 0, -1], ["hatch", Vector3(-36, 0, -3.0), -PI / 2, 0, -1],
					["suv", Vector3(20, 0, -3.0), -PI / 2, 1, 1], ["sedan", Vector3(27, 0, -3.0), -PI / 2, 1, 1], ["van", Vector3(34, 0, 3.0), PI / 2, 1, 1]]:
				var c := traffic.park(s[0], s[1], s[2])
				c["leave"] = Vector3(s[4], 0, 0)
				(arms[s[3]] as Array).append(c)
		"arm_open":
			vault.set_bulb(e[1], 2)
			hud.board_state(e[1], 2)
			for c: Dictionary in arms[e[1]]:
				if now:
					traffic.cars.erase(c)
					c.node.queue_free()
				else:
					c.node.rotation.y = PI / 2 if c.leave.x > 0.0 else -PI / 2
					c["away"] = true
			arms[e[1]] = []
		"ambulance":
			traffic.block(1)
			traffic.block(2)
			amb.visible = true
			amb.beacon = 1.0
			amb.put(City.at(1.9, 36.0), PI)
			resp.put(City.at(1.9, 19.0), PI)
			if not now:
				ethan.put(Vector3(-1.5, 0, 24.5), atan2(3.4, 8.0))
		"enter_car":
			in_car = true
			ethan.visible = false
			ethan.solid = false
			amb_follow = true
			if not now:
				_start_trail()
				_follow()
		"arrive":
			amb_follow = false
			in_car = false
			ethan.visible = true
			ethan.solid = true
			resp.put(City.at(3.4, -786.0), PI)
			ethan.put(City.at(8.0, -788.0, 0.2), PI * 0.62)
			amb.put(City.at(-1.9, -774.0), PI)
			amb_leave = not now
			if now:
				amb.visible = false
		"lights_back":
			cruise.dark = false
			amb_leave = false
			amb.visible = false
			if now:
				signals.all(Signals.GO)
			else:
				for i in range(6, -1, -1):
					get_tree().create_timer(0.8 + (6 - i) * 0.42, false).timeout.connect(func() -> void:
						signals.put(i, Signals.GO)
						Sfx.play("ok", 0.22, 0.7 + i * 0.06))
				get_tree().create_timer(3.9, false).timeout.connect(func() -> void: Sfx.play("halo", 0.6))
			for i in 8:
				vault.set_bulb(i, 2)


func run_setup(j: int) -> void:
	for k in range(1, j + 1):
		traffic.open(k, true)
	for k in range(1, 7):
		signals.put(k, Signals.GO if k <= j else Signals.STOP)
		vault.set_bulb(k + 1, 2 if k <= j else 1)
		hud.board_state(k + 1, 2 if k <= j else 1)
	traffic.block(j + 1 if j < 6 else 6)
	if j + 2 < 7:
		traffic.block(j + 2)
	if j >= 6:
		traffic.open(6, true)
	noah.put(Vault.AT + Vector3(0, 0, -25.45), PI)
	noah.act("board")


func _empty_street() -> void:
	drop_later = false
	traffic.drop_queue()
	for w in walkers:
		w.visible = false
		w.solid = false
	teen.visible = false
	teen.solid = false


func _start_trail() -> void:
	trail.clear()
	trail_len.clear()
	amb.visible = true
	amb.beacon = 1.0
	var z := resp.global_position.z + 18.0
	for k in 19:
		_trail_add(City.at(1.9, z - k).lerp(resp.global_position, float(k) / 18.0))
	amb_s = 1.0


func _trail_add(p: Vector3) -> void:
	trail_len.append(0.0 if trail.is_empty() else trail_len[-1] + trail[-1].distance_to(p))
	trail.append(p)


# place, camera and switching

func show_place(p: String) -> void:
	if mission is Story:
		story.show_place(p)
		return
	place = p
	var up := p == "street"
	street.visible = up
	vault.visible = not up
	noah.visible = not up
	if not up and drop_later:
		_empty_street()
	if up:
		city.world_env.environment = city.env
		city._apply()
	else:
		city.world_env.environment = vault.env
		vault.enter()


func set_active(w: String) -> void:
	if mission is Story:
		story.activate(w)
		return
	active = w
	hud.active = w
	show_place("street" if w == "ethan" else "vault")


func stand_still() -> void:
	ethan.wish = Vector3.ZERO
	noah.wish = Vector3.ZERO


func _follow() -> void:
	rig.shot = {}
	shot_actor = ""
	if active == driver and in_car:
		rig.follow(resp, "car", resp.yaw)
	else:
		var a := person(active)
		rig.follow(a, "walk", a.yaw)
		if story:
			rig.settle()
	hud.driving = active == driver and in_car


func release_shot() -> void:
	if mission is Story:
		story.release()
		return
	ethan.gaze.looking = false
	noah.gaze.looking = false
	teen.gaze.looking = false
	for a: Actor in [ethan, noah]:
		if a.held_clip == "talk" or a.held_clip == "kneel" or a.held_clip == "back":
			a.act("")
	show_place("street" if active == "ethan" else "vault")
	if not rig.shot.is_empty() or rig.target == null or (rig.mode == "car") != (in_car and active == driver):
		_follow()


func switch_to(w: String) -> void:
	if switching or w == active:
		return
	switching = true
	hud.release_all()
	Sfx.play("swap", 0.7)
	stand_still()
	hud.show_board(false)
	# the camera leans in on one brother, his colour sweeps over the screen with the other's face, and the camera pulls back from him
	var calm: bool = Settings.values.reduced_motion
	if calm:
		hud.fade(1.0, 6.0)
	else:
		rig.lean_in()
		hud.sweep(w)
	await get_tree().create_timer(0.3, false).timeout
	if not playing:
		switching = false
		hud.stop_sweep()
		return
	set_active(w)
	_follow()
	mission.switched()
	if not calm:
		rig.hold_close()
		await get_tree().create_timer(0.42, false).timeout
		rig.pull_back()
	hud.fade(0.0, 5.0)
	hud.end_sweep()
	switching = false


## Camera set-ups by name, for scenes.
func shot(n: String) -> void:
	shot_actor = ""
	match n:
		"street":
			show_place("street")
			var t0 := Time.get_ticks_msec()
			rig.hold(func() -> Vector3: return Vector3(3.2, 7.0 - minf((Time.get_ticks_msec() - t0) * 0.0007, 4.6), 74.0), func() -> Vector3: return Vector3(1.5, 5.2 - minf((Time.get_ticks_msec() - t0) * 0.0003, 2.0), 0.0), 50.0)
		"blackout":
			rig.hold(Vector3(6.0, 2.3, 24.0), Vector3(1.5, 3.9, -40.0), 38.0)
		"bridge":
			show_place("street")
			rig.hold(City.at(5.6, -797.0, 1.9), func() -> Vector3: return City.at(3.2, -786.0, 1.5), 50.0)
		"lights":
			show_place("street")
			rig.hold(City.at(3.5, -730.0, 7.5), Vector3(City.bend(-560.0), 4.0, -560.0), 42.0)
		"skyline":
			show_place("street")
			rig.hold(City.at(6.0, -792.0, 3.2), Vector3(-6.0, 15.0, -600.0), 44.0)
		"choice":
			frame("ethan")
		_:
			if mission.step.get("say", []).size() > 0:
				frame(mission.speakers.get(mission.step.say[0], ""))


## Cuts to whoever is speaking. Voices on the radio keep the camera on the listener.
func frame(who: String) -> void:
	if mission is Story:
		story.frame(who)
		return
	if who == "ambulance" and amb.visible:
		show_place("street")
		shot_actor = ""
		rig.hold(City.at(4.6, amb.position.z - 9.0, 1.3), amb.position + Vector3(0, 1.4, -1.0), 40.0)
		return
	if not luis.visible and mission.step.id.begins_with("van_"):
		# Luis is still behind the crushed door, so stay on Ethan at the window
		shot_actor = ""
		ethan.gaze.looking = true
		ethan.gaze.target = Vector3(6.9, 1.35, -28.0)
		rig.hold(Vector3(3.35, 1.35, -28.9), func() -> Vector3: return _head_of(ethan) + Vector3(0.35, 0.05, 0), 36.0)
		return
	var w := who if person(who) else ("noah" if who in ["control", "daniel"] else "ethan")
	if w == shot_actor:
		return
	shot_actor = w
	var a := person(w)
	show_place("vault" if w == "noah" else "street")
	var f := a.facing()
	var right := Vector3(-f.z, 0, f.x)
	var partner: Actor = null
	if w in ["luis", "teen"]:
		partner = ethan
	elif w == "ethan" and teen.visible and mission.step.id == "teen":
		partner = teen
	elif w == "ethan" and luis.visible and ethan.global_position.distance_to(luis.global_position) < 4.0:
		partner = luis
	if partner:
		a.gaze.target = partner.head() - Vector3(0, 0.7 if partner.held_clip == "sit" else 0.0, 0)
		a.gaze.looking = true
		partner.gaze.target = _head_of(a)
		partner.gaze.looking = true
		var to := (partner.global_position - a.global_position).normalized()
		var s := Vector3(-to.z, 0, to.x)
		rig.hold(func() -> Vector3: return _head_of(a) + to * 1.25 + s * 0.75 + Vector3(0, 0.05, 0), func() -> Vector3: return _head_of(a) + Vector3(0, -0.06, 0), 36.0)
		return
	if w == "noah":
		if mission.i > mission._ix("run"):
			a.put(Vault.AT + Vector3(0.9, 0, -25.5), 0.35)
			a.act("back")
			f = a.facing()
			right = Vector3(-f.z, 0, f.x)
		a.gaze.looking = true
		a.gaze.target = a.head() + f * 3.0 + right * 0.5
		rig.hold(func() -> Vector3: return _head_of(a) + f * 1.3 - right * 0.42 + Vector3(0, 0.02, 0), func() -> Vector3: return _head_of(a) + right * 0.12 - Vector3(0, 0.05, 0), 34.0)
	else:
		a.gaze.looking = true
		a.gaze.target = a.head() + f * 6.0 - right * 1.5
		rig.hold(func() -> Vector3: return _head_of(a) + f * 1.3 + right * 0.45 + Vector3(0, 0.0, 0), func() -> Vector3: return _head_of(a) - right * 0.14 - Vector3(0, 0.05, 0), 34.0)


func _head_of(a: Actor) -> Vector3:
	var b := a.skeleton.find_bone("head")
	return a.skeleton.global_transform * a.skeleton.get_bone_global_pose(b).origin + Vector3(0, 0.09, 0)


func fail_reload() -> void:
	if switching:
		return
	switching = true
	hud.fade(1.0, 2.5)
	await get_tree().create_timer(0.5, false).timeout
	switching = false
	if playing:
		hud.reset()
		mission.retry()


# every frame

func _process(delta: float) -> void:
	_mouse()
	if not playing:
		title_clock += delta
		var a := title_clock * 0.05
		rig.hold(City.at(-1.6 + sin(a) * 1.2, -5.2, 1.5), City.at(1.5, -24.0, 2.5), 48.0)
		if menu.page == "settings" and get_tree().paused:
			return
	if get_tree().paused:
		return
	mission.tick(delta)
	var d := rig.forward()
	if place == "vault":
		vault.fly(noah, noah.global_position + (d if active == "noah" and rig.shot.is_empty() else noah.facing()) * 6.0 + Vector3(0, 0.9, 0), delta)
	health = minf(health + delta * 0.06, 1.0)
	sense = move_toward(sense, 1.0 if Controls.down("sense") else 0.0, delta * 3.0)
	vault.sense = sense
	rig.fill_power = clampf(city.weather * 1.6, 0.25, 1.0) if place == "street" else (1.0 if place == "vault" else 0.45)
	if place == "vault":
		noah.wet_ground = 0.5
	ethan.wet_ground = city.wet() if place in ["street", "vault"] else 0.0
	if mission is Story:
		noah.wet_ground = ethan.wet_ground
	for w in walkers:
		w.wet_ground = ethan.wet_ground
	_sounds()


func _sounds() -> void:
	var up := place == "street"
	var w := city.wet()
	var drive := in_car and playing and (up or mission is Story)
	Sfx.loop("rain", (0.55 if up else 0.08) * w)
	Sfx.loop("city", 0.4 if up else 0.05)
	Sfx.loop("vault", 0.55 if place == "vault" else (0.0 if up else 0.12))
	# the engine is as loud as a voice on the radio, so it steps further back while someone speaks
	Sfx.loop("engine", (0.34 + 0.2 * resp.gas) * (0.45 if Sfx.voice.playing else 1.0) if drive else 0.0, 0.7 + absf(resp.speed) * 0.045, 4.0)
	Sfx.loop("tyres", clampf(absf(resp.speed) / 30.0, 0.0, 0.55) if drive else 0.0, 0.9 + resp.speed * 0.01, 4.0)
	var siren := amb.visible and playing and mission == signal_mission and mission.i <= mission._ix("over")
	Sfx.loop("siren", (0.16 if up else 0.03) if siren else 0.0)


func _physics_process(delta: float) -> void:
	if get_tree().paused:
		return
	_walkers()
	if playing and not switching:
		_control()
	_drive(delta)
	_ambulance(delta)


func _control() -> void:
	var cine := hud.cine_to > 0.5
	var m := Controls.move() if not cine else Vector2.ZERO
	var a := person(active)
	var dir := Vector3.ZERO
	if m.length() > 0.05 and not (active == driver and in_car):
		var f := rig.forward()
		dir = Vector3(-f.z, 0, f.x) * m.x - f * m.y
	var busy: bool = mission.phase == "busy" or mission.phase == "failed" or not a.solid
	a.wish = Vector3.ZERO if busy else dir
	a.wish_sprint = Controls.sprinting() and dir.length() > 0.5
	a.wish_run = Controls.running() or a.wish_sprint
	if active == "noah" and hud.board.visible and m.length() < 0.05:
		if noah.held_clip == "":
			noah.face_to(Vault.AT + Vector3(0, 0, -30))
			noah.act("board")
		if rig.shot.is_empty():
			rig.hold(Vault.AT + Vector3(1.15, 2.15, -22.9), Vault.AT + Vector3(-0.1, 1.45, -26.7), 46.0)
	elif active == "noah" and not cine and not rig.shot.is_empty() and noah.solid:
		rig.shot = {}
	var idle := person(mission.other(active))
	if idle and not (mission is Story and story.walks.has(mission.other(active))):
		idle.wish = Vector3.ZERO


func _drive(_delta: float) -> void:
	if not in_car:
		resp.gas = 0.0
		resp.turn = 0.0
		resp.brake = 0.0 if resp.speed < 0.2 else 1.0
		for l in resp.lights:
			l.light_energy = 0.0
		return
	for l in resp.lights:
		l.light_energy = 3.5 * clampf(city.weather * 1.5, 0.0, 1.0)
	resp.wet = city.wet()
	if person(driver):
		person(driver).global_position = resp.global_position
	if mission is Story and (active != driver or mission.phase == "failed" or mission.step.get("cine", false)):
		resp.gas = 0.0
		resp.turn = 0.0
		resp.brake = 1.0 if resp.speed > 0.2 else 0.0
	elif active == driver and mission.phase != "failed":
		resp.gas = Controls.gas()
		resp.brake = Controls.brake()
		resp.turn = Controls.move().x
	elif mission.phase == "failed":
		resp.gas = 0.0
		resp.brake = 1.0
	else:
		steer_along(resp, 12.0, _auto_stop())
	if trail.is_empty() or trail[-1].distance_to(resp.global_position) > 0.5:
		_trail_add(resp.global_position)


## While Noah is on screen Ethan drives himself, but only as far as the next junction that is still shut.
func _auto_stop() -> float:
	if int(mission.vars.j) >= 6:
		return -760.0
	return mission.junction_z() + (19.0 if mission.vars.called else 50.0)


## Keeps a car on the avenue, around stalled cars, and stops it at stop_z.
func steer_along(c: Car, cruise: float, stop_z: float) -> void:
	var z := c.global_position.z
	var ahead := 9.0 + absf(c.speed) * 0.55
	var x := lane(z)
	var goal := City.at(x, z - ahead)
	var to := goal - c.global_position
	var err := angle_difference(c.yaw, atan2(to.x, to.z))
	c.turn = clampf(-err * 2.6, -1.0, 1.0)
	var left := z - stop_z
	var want := minf(cruise, sqrt(maxf(left, 0.0) * 2.0 * 5.0))
	c.gas = clampf((want - c.speed) * 0.6, 0.0, 1.0)
	c.brake = clampf((c.speed - want) * 0.35, 0.0, 1.0) if c.speed > want + 0.4 else 0.0
	if left <= 0.5:
		c.gas = 0.0
		c.brake = 1.0 if c.speed > 0.1 else 0.0


func lane(z: float) -> float:
	for s in traffic.stalled:
		if s.y < z + 7.0 and s.y > z - 34.0:
			return -signf(s.x) * 1.9
	return 1.9


func _ambulance(delta: float) -> void:
	if amb_leave:
		amb.speed = move_toward(amb.speed, 16.0, delta * 5.0)
		amb.position = City.at(-1.9, amb.position.z - amb.speed * delta)
		_roll_amb(delta)
	if not amb_follow or trail.size() < 2:
		return
	var left := trail_len[-1] - 16.0 - amb_s
	amb.speed = move_toward(amb.speed, clampf(left * 1.3, 0.0, 27.0), delta * (11.0 if left > 0.0 else 16.0))
	amb_s = minf(amb_s + amb.speed * delta, trail_len[-1] - 12.5)
	var k := trail_len.bsearch(amb_s)
	k = clampi(k, 1, trail.size() - 1)
	var f := clampf(inverse_lerp(trail_len[k - 1], trail_len[k], amb_s), 0.0, 1.0)
	amb.position = trail[k - 1].lerp(trail[k], f)
	var to := trail[mini(k + 4, trail.size() - 1)] - trail[maxi(k - 4, 0)]
	if to.length() > 0.5:
		amb.yaw = lerp_angle(amb.yaw, atan2(to.x, to.z), 1.0 - exp(-delta * 6.0))
	amb.rotation.y = amb.yaw
	_roll_amb(delta)


func _roll_amb(delta: float) -> void:
	amb.roll = fposmod(amb.roll + amb.speed * delta / 0.4, TAU)
	amb.mesh.set_instance_shader_parameter("roll", amb.roll)
	amb.mesh.set_instance_shader_parameter("beacon", amb.beacon)


func _walkers() -> void:
	if roam.on or mission is Story:
		if place == "street":
			roam.steer_walkers()
		return
	for i in walkers.size():
		var w := walkers[i]
		if not w.visible:
			continue
		var z := w.global_position.z
		var lo := [12.0, 12.0, -52.0, -52.0][i] as float
		var hi := [58.0, 58.0, -12.0, -12.0][i] as float
		var dir := signf(cos(w.yaw))
		if z > hi:
			dir = -1.0
		elif z < lo:
			dir = 1.0
		var x: float = [9.0, -9.2, 10.4, -10.2][i]
		w.wish = Vector3(clampf((x - w.global_position.x) * 0.5, -0.5, 0.5), 0, dir).normalized()
		w.wish_run = city.weather > 0.45 and i % 2 == 0
