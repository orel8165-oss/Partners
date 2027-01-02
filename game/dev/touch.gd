extends Node
## Feeds real finger and key events through the HUD and checks that each one does its job.
var g: Game
var bad: Array[String] = []

func _touch(i: int, p: Vector2, on: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = get_viewport().get_screen_transform() * p
	e.pressed = on
	Input.parse_input_event(e)

func _drag(i: int, p: Vector2, r: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = get_viewport().get_screen_transform() * p
	e.relative = r
	Input.parse_input_event(e)

func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _mid(c: Control) -> Vector2:
	return c.get_global_rect().get_center()

func _tap(p: Vector2) -> void:
	_touch(0, p, true)
	await _wait(0.1)
	_touch(0, p, false)
	await _wait(0.1)

func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	if not ok:
		bad.append(what)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# nothing here looks at pixels. Needs --fixed-fps.
	RenderingServer.render_loop_enabled = false
	Save.path = "user://touch.json"
	Save.clear()
	Controls.device = "touch"
	Settings.values.news_seen = "0"
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await _wait(0.6)
	check(g.menu.news != null, "what's new opens by itself after an update")
	await _tap(_mid(g.menu.news.ok))
	check(g.menu.news == null and Settings.values.news_seen == News.NEWS[0].version, "Got it closes what's new")
	g.menu.open("title")
	check(g.menu.news == null, "what's new does not open twice")
	check(News.NEWS[0].version == ProjectSettings.get_setting("application/config/version"), "what's new covers this version")
	await _wait(0.1)
	await _tap(_mid(g.menu.box.find_children("*", "Button", true, false)[0]))
	check(g.playing, "tapping New game starts the game")
	check(g.story.scene != {} and g.mission == g.story, "a new game starts with the first chapter")
	g.play("1.4")
	await _wait(1.0)
	var m := g.mission
	m._enter(m._ix("orders"))
	await _wait(1.2)
	for left in [false, true]:
		Settings.values.left_handed = left
		Settings.changed.emit()
		await _wait(0.1)
		var s := Vector2(1100 if left else 180, 560)
		var z := g.ethan.global_position
		_touch(1, s, true)
		await _wait(0.05)
		_drag(1, s + Vector2(0, -70), Vector2(0, -70))
		await _wait(1.0)
		check(g.ethan.global_position.distance_to(z) > 0.9, "stick walks, left handed %s" % left)
		var y := g.rig.yaw
		var q := Vector2(300 if left else 1000, 300)
		_touch(2, q, true)
		_drag(2, q + Vector2(90, 0), Vector2(90, 0))
		await _wait(0.15)
		check(absf(angle_difference(y, g.rig.yaw)) > 0.2, "second finger turns the camera while walking")
		_touch(1, s, false)
		_touch(2, q, false)
		await _wait(0.5)
		check(g.ethan.wish.length() < 0.01, "letting go stops")
	Settings.values.left_handed = false
	Settings.changed.emit()
	await _wait(0.1)
	check(not g.hud.swap.visible, "no switch button while it is Ethan's turn")
	check(g.hud.portrait.picture == g.hud.faces.ethan and g.hud.portrait.caption == tr("NAME_ETHAN"), "portrait shows Ethan and his name")
	await _tap(_mid(g.hud.portrait))
	Controls.tap("switch")
	await _wait(0.9)
	check(g.active == "ethan", "switching is locked until it is needed")
	_touch(1, Vector2(180, 560), true)
	await _wait(0.05)
	_drag(1, Vector2(180, 470), Vector2(0, -90))
	await _tap(_mid(g.hud.sprint))
	await _wait(0.3)
	check(g.ethan.wish_sprint, "sprint button sprints")
	_touch(1, Vector2(180, 470), false)
	await _wait(0.6)
	check(not Controls.touch_sprint, "letting go of the stick ends the sprint")
	m._enter(m._ix("vault"))
	await _wait(0.6)
	check(g.hud.swap.visible and Rect2(Vector2.ZERO, g.hud.root.get_viewport_rect().size).encloses(g.hud.swap.get_global_rect()), "switch button appears when the story needs Noah")
	check(_mid(g.hud.swap).x > 640 and _mid(g.hud.swap).y > 360, "switch button is at the bottom right")
	await _tap(_mid(g.hud.swap))
	await _wait(1.0)
	check(g.active == "noah", "switch button switches")
	check(g.hud.portrait.picture == g.hud.faces.noah and g.hud.portrait.caption == tr("NAME_NOAH"), "portrait shows Noah and his name")
	check(not g.hud.swap.visible and g.hud.sweep_at >= 2.0 and not g.switching, "the switch is over and locked again")
	_touch(0, _mid(g.hud.portrait), true)
	await _wait(0.6)
	check(Controls.down("sense"), "portrait hold shows systems")
	_touch(0, _mid(g.hud.portrait), false)
	await _wait(0.3)
	check(g.active == "noah" and not Controls.down("sense"), "ending the hold does not switch")
	g.ethan.put(Vector3.ZERO, PI)
	g.set_active("ethan")
	g._follow()
	m._enter(m._ix("direct"))
	g.rig.yaw = PI
	await _wait(0.4)
	check(g.hud.act.visible and g.hud.act.text == tr("ACT_WAVE_CARS"), "the button offers to wave cars")
	await _tap(_mid(g.hud.act))
	check(g.traffic.go[0], "pressing it releases the avenue")
	# the map, the goal and the counter have to be on the screen in both languages
	for lang in ["en", "he"]:
		Settings.values.language = lang
		Settings.values.show_fps = true
		Settings.apply()
		await _wait(0.3)
		var screen := Rect2(Vector2.ZERO, g.hud.root.get_viewport_rect().size)
		for n: Array in [[g.hud.fps_box, "FPS counter"], [g.hud.map_disc, "map"], [g.hud.objective_box, "objective"]]:
			check((n[0] as Control).is_visible_in_tree() and screen.encloses((n[0] as Control).get_global_rect()), "%s is inside the screen, %s" % [n[1], lang])
		check(g.hud.marker.get_global_rect().position.length() < 1.0, "goal mark is drawn from the screen corner, %s" % lang)
		check(not g.hud.fps_box.get_global_rect().intersects(g.hud.portrait.get_global_rect()), "FPS counter is clear of the portrait, %s" % lang)
	await _tap(_mid(g.hud.map_disc))
	check(g.hud.big_map.visible and get_tree().paused, "tapping the map opens it and stops the game")
	await _tap(Vector2(700, 400))
	check(g.hud.big_map.visible, "touching the map itself keeps it open")
	await _tap(g.hud.big_map._button_at(0))
	check(not g.hud.big_map.visible and not get_tree().paused, "the X goes back to the game")
	m._enter(m._ix("open_vesper"))
	g.noah.put(Vault.AT + Vector3(0, 0, -25.4), PI)
	g.set_active("noah")
	await _wait(0.5)
	check(g.hud.board.visible, "board opens at the desk")
	await _tap(_mid(g.hud.board_btns[0]))
	check(m.phase == "after" or m.step.id != "open_vesper", "tapping a junction opens it")
	m._enter(m._ix("run"))
	g.set_active("ethan")
	g.fx(["enter_car"], false)
	await _wait(0.5)
	_touch(3, _mid(g.hud.gas), true)
	await _wait(1.5)
	check(g.resp.speed > 4.0, "gas pedal drives")
	_touch(3, _mid(g.hud.gas), false)
	_touch(3, _mid(g.hud.brake), true)
	await _wait(1.6)
	check(g.resp.speed < 1.0, "brake pedal stops")
	_touch(3, _mid(g.hud.brake), false)
	await _tap(_mid(g.hud.pause))
	check(get_tree().paused and g.menu.page == "pause", "pause button pauses")
	await _wait(0.1)
	await _tap(_mid(g.menu.box.find_children("*", "Button", true, false)[0]))
	check(not get_tree().paused, "resume continues")
	var k := InputEventKey.new()
	k.physical_keycode = KEY_TAB
	k.pressed = true
	m.vars.called = true
	m._refresh()
	Input.parse_input_event(k)
	await _wait(0.9)
	check(g.active == "noah" and Controls.device == "keys", "Tab key switches and the hints change to keys")
	print("RESULT ", "PASS" if bad.is_empty() else "FAIL", " touch ", bad)
	Save.clear()
	get_tree().quit()
