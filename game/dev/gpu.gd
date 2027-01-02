extends Node
## Draws one moment again and again with one thing switched off at a time, to see what the picture costs.
## Times on a computer without a graphics card only show which shaders do the most work, not what a phone needs.
## --at=walk|run|talk|roam  --only=base,mirror,...
var g: Game
var a := {"at": "walk", "only": "", "z": "-260"}
var plain := StandardMaterial3D.new()


func _ready() -> void:
	for s in OS.get_cmdline_user_args():
		var k := s.trim_prefix("--").split("=")
		a[k[0]] = k[1]
	Save.path = "user://gpu.json"
	Controls.bot = true
	Controls.device = "touch"
	# needs --fixed-fps
	RenderingServer.render_loop_enabled = false
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await get_tree().process_frame
	g.menu.new_game.emit()
	var m := g.mission
	var z := float(a.z)
	if a.at == "roam":
		g.menu.free_roam.emit()
	elif a.at == "run":
		m.restore({"step": m._ix("run"), "active": "ethan", "vars": {"j": 2, "life": 0.8, "called": false, "worse": 0}, "objectives": {"ethan": "", "noah": ""}, "ethan": [0, 0, z, PI], "noah": [400, 0, -25.4, PI], "car": [City.bend(z) + 1.9, 0, z, PI], "weather": 1.0})
	else:
		m._enter(m._ix(a.at))
	for i in 90:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	g.process_mode = Node.PROCESS_MODE_DISABLED
	var v := get_viewport()
	RenderingServer.viewport_set_measure_render_time(v.get_viewport_rid(), true)
	print("mirror mode ", g.city.mirror.render_target_update_mode, " size ", g.city.mirror.size, " camera ", v.get_camera_3d().global_position)
	# the first frames also build the shaders
	for i in 6:
		await RenderingServer.frame_post_draw
	for q: Array in [["screen", v], ["mirror", g.city.mirror]]:
		var k: RID = (q[1] as Viewport).get_viewport_rid()
		var out := "%s:" % q[0]
		for t: int in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_CANVAS]:
			out += "  %d draws %d tris" % [RenderingServer.viewport_get_render_info(k, t, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), RenderingServer.viewport_get_render_info(k, t, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)]
		print(out)
	var base := 0.0
	for t: String in ["base", "mirror", "rain", "beam", "glow", "lamps", "front", "road", "car", "people", "sky", "msaa", "half"]:
		if a.only != "" and not t in a.only.split(","):
			continue
		var undo := _off(t)
		for i in 2:
			await RenderingServer.frame_post_draw
		var all: Array[float] = []
		for i in 3:
			var s := Time.get_ticks_usec()
			await RenderingServer.frame_post_draw
			all.append((Time.get_ticks_usec() - s) / 1000.0)
		all.sort()
		if t == "base":
			base = all[1]
		print("%-7s %.0f ms  (%+.0f)  draws %d tris %d" % [t, all[1], all[1] - base, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		undo.call()
	get_tree().quit()


func _off(t: String) -> Callable:
	var c := g.city
	var v := get_viewport()
	match t:
		"mirror":
			c.mirror.render_target_update_mode = SubViewport.UPDATE_DISABLED
			return func() -> void: c.mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		"rain":
			c.rain.visible = false
			return func() -> void: c.rain.visible = true
		"glow":
			c.env.glow_enabled = false
			return func() -> void: c.env.glow_enabled = true
		"lamps":
			for l in c.lamps:
				l.visible = false
			return func() -> void:
				for l in c.lamps:
					l.visible = true
		"msaa":
			v.msaa_3d = Viewport.MSAA_DISABLED
			return func() -> void: v.msaa_3d = Viewport.MSAA_2X
		"half":
			var was := v.scaling_3d_scale
			v.scaling_3d_scale = was * 0.707
			return func() -> void: v.scaling_3d_scale = was
		"sky":
			c.env.background_mode = Environment.BG_COLOR
			return func() -> void: c.env.background_mode = Environment.BG_SKY
		"people":
			var list := g.find_children("*", "CharacterBody3D", true, false).filter(func(n: Node) -> bool: return n is Actor and n.visible)
			for p: Node3D in list:
				p.visible = false
			return func() -> void:
				for p: Node3D in list:
					p.visible = true
		"front", "road", "beam", "car":
			var changed: Array = []
			for m: GeometryInstance3D in g.find_children("*", "GeometryInstance3D", true, false):
				if m.material_override is ShaderMaterial and m.material_override.shader.resource_path.contains(t):
					changed.append([m, -1, m.material_override])
					m.material_override = plain
				elif m is MeshInstance3D and m.mesh:
					for i in m.mesh.get_surface_count():
						var x: Material = m.get_active_material(i)
						if x is ShaderMaterial and x.shader.resource_path.get_file().begins_with(t):
							changed.append([m, i, m.get_surface_override_material(i)])
							m.set_surface_override_material(i, plain)
			if t == "beam":
				for e: Array in changed:
					e[0].visible = false
			return func() -> void:
				for e: Array in changed:
					if t == "beam":
						e[0].visible = true
					if e[1] < 0:
						e[0].material_override = e[2]
					else:
						e[0].set_surface_override_material(e[1], e[2])
	return func() -> void: pass
