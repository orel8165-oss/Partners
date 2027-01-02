extends Node
## Screenshots of any step. --steps=walk@3,direct@4 --out=prefix --lang=he --q=1 --touch=1 . The number is seconds into the step. --map=1 opens the map, --fall=1 has a car hit Ethan, --swap=0.3 stops that far into a switch.
func _ready() -> void:
	var a := {"steps": "walk@3", "out": "/tmp/work/s", "lang": "he", "q": "1", "touch": "1", "j": "2", "yaw": "", "map": "", "fall": "", "swap": ""}
	for s in OS.get_cmdline_user_args():
		var k := s.trim_prefix("--").split("=")
		a[k[0]] = k[1]
	Save.path = "user://shoot.json"
	Save.clear()
	Settings.values.language = a.lang
	Settings.values.quality = int(a.q)
	Settings.values.show_fps = true
	Settings.apply()
	Controls.bot = true
	Controls.device = "touch" if a.touch == "1" else "keys"
	var g: Game = (load("res://main.tscn") as PackedScene).instantiate()
	add_child(g)
	Engine.max_physics_steps_per_frame = 64
	for s: String in a.steps.split(","):
		var id := s.get_slice("@", 0)
		var secs := float(s.get_slice("@", 1))
		g.hud.title.visible = id == "card"
		if id in ["menu", "settings", "pause", "news"]:
			if id == "settings":
				g.menu._settings("title")
			elif id == "news":
				g.menu.show_news(News.NEWS)
			elif id == "pause":
				g.pause()
			elif g.menu.page != "title":
				g._title()
		else:
			g.menu.close()
			get_tree().paused = false
			g.playing = true
			g.hud.live = true
			var m := g.mission
			var ix := m._ix(id)
			var st: Dictionary = m.steps[ix]
			var e := [0.0, 0.0, 9.0, PI]
			var n := [400.0, 0.0, 1.2, PI]
			var at: Array = st.get("at", [0, 0, 0])
			if st.who == "ethan" and st.has("at") and id != "walk":
				e = [at[0], 0.0, at[2] + (4.0 if st.type == "goto" else 0.0), PI]
			if id == "walk":
				e = [9.3, 0.16, 50.0, PI]
			if st.who == "noah" and st.has("at"):
				n = [at[0], 0.0, at[2] + (3.0 if st.type == "goto" else 0.0), PI]
			if ix > m._ix("fuse3"):
				n = [400.0, 0.0, -25.4, PI]
			if id.begins_with("van_"):
				e = [5.0, 0.0, -26.0, atan2(1.6, -1.3)]
			var j := int(a.j)
			var z := -115.0 * j - 30.0
			if ix > m._ix("run"):
				j = 6
				z = -786.0
				e = [City.bend(-788.0) + 8.0, 3.45, -788.0, PI * 0.62]
				n = [400.9, 0.0, -25.5, 0.35]
			var c := [City.bend(z) + 1.9, 0.0, z if ix >= m._ix("run") else 19.0, PI]
			var who: String = st.who
			var w: float = [0.0, 0.5, 0.72, 1.0][0 if ix < 3 else (1 if ix < 5 else (2 if ix < m._ix("vault") else 3))]
			m.restore({"step": ix, "active": who, "vars": {"j": j, "life": 0.8, "called": false, "worse": 0} if ix >= m._ix("run") else {}, "objectives": {"ethan": "", "noah": "LS_OBJ_OPEN_NEXT"}, "ethan": e, "noah": n, "car": c, "weather": w})
			if st.has("do"):
				for f: Array in st.do:
					if f[0] in ["ambulance", "queue_done", "arrive", "free_luis"]:
						g.fx(f, false)
			if id == "van_out":
				g.fx(["free_luis"], false)
			if a.yaw != "":
				g.rig.yaw = float(a.yaw)
		g.hud.title.hide()
		g.hud.fader.color.a = 0.0
		g.hud.fade_to = 0.0
		# nothing is drawn while the step plays, which is many times faster without a graphics card. Needs --fixed-fps.
		RenderingServer.render_loop_enabled = false
		var t := 0.0
		while t < secs:
			await get_tree().process_frame
			t += get_process_delta_time()
			Controls.press("act", id == "rack")
			if id == "run":
				g.steer_along(g.resp, 20.0, -2000.0)
				Controls.bot_move = Vector2(g.resp.turn, 0)
				Controls.bot_gas = g.resp.gas
		RenderingServer.render_loop_enabled = true
		for k in 6:
			await get_tree().process_frame
		var t0 := Time.get_ticks_msec()
		for k in 3:
			await RenderingServer.frame_post_draw
		print(id, " ms per drawn frame: ", (Time.get_ticks_msec() - t0) / 3)
		if a.fall != "":
			g._struck(g.ethan, Vector3(0, 0, -1), 7.0)
			await get_tree().create_timer(float(a.fall)).timeout
		if a.swap != "":
			g.switch_to(m_other(g))
			await get_tree().create_timer(float(a.swap)).timeout
		if a.map != "":
			g.toggle_map()
			for k in 3:
				await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s_%s.jpg" % [a.out, id], 0.88)
		if a.map != "":
			g.toggle_map()
		print(id, " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	get_tree().quit()


func m_other(g: Game) -> String:
	return g.mission.other(g.active)
