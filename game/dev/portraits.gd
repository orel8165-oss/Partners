extends Node3D
## Renders the two switch portraits. Run with a real renderer.
func _ready() -> void:
	DirAccess.make_dir_absolute("res://assets/ui")
	for who: String in ["ethan", "noah"]:
		var v := SubViewport.new()
		v.size = Vector2i(256, 256)
		v.own_world_3d = true
		v.transparent_bg = true
		v.msaa_3d = Viewport.MSAA_4X
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(v)
		var a := Actor.make(who)
		a.solid = false
		v.add_child(a)
		a.rotation.y = 0.35 if who == "ethan" else -0.35
		var e := Environment.new()
		e.background_mode = Environment.BG_COLOR
		e.background_color = Color("24405a") if who == "ethan" else Color("6b3f1d")
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color(0.7, 0.78, 0.95)
		e.ambient_light_energy = 0.55
		e.tonemap_mode = Environment.TONE_MAPPER_AGX
		var w := WorldEnvironment.new()
		w.environment = e
		v.add_child(w)
		for l: Array in [[Vector3(-30, 50, 0), 1.9, Color(1, 0.88, 0.72)], [Vector3(-20, 200, 0), 1.6, Color(0.6, 0.8, 1)]]:
			var d := DirectionalLight3D.new()
			d.rotation_degrees = l[0]
			d.light_energy = l[1]
			d.light_color = l[2]
			v.add_child(d)
		var c := Camera3D.new()
		v.add_child(c)
		c.fov = 20
		c.position = Vector3(0, 1.68 if who == "ethan" else 1.63, 1.15)
		for k in 8:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := v.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		for y in 256:
			for x in 256:
				var r := Vector2(x - 127.5, y - 127.5).length()
				var p := im.get_pixel(x, y)
				p.a = clampf(127.0 - r, 0.0, 1.0)
				im.set_pixel(x, y, p)
		im.save_png("res://assets/ui/%s.png" % who)
	get_tree().quit()
