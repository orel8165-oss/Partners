extends Node3D
## Dev viewer. Args: --who=a,b --anim=x --at=0.4 --out=file --cam=face|body --morph=open
func _ready() -> void:
	var a := {"who": "ethan,noah", "anim": "idle", "at": "0.5", "out": "/tmp/work/v.png", "cam": "body", "morph": "", "yaw": "0"}
	for s in OS.get_cmdline_user_args():
		var k := s.trim_prefix("--").split("=")
		a[k[0]] = k[1]
	var names: PackedStringArray = a.who.split(",")
	var anims: PackedStringArray = a.anim.split(",")
	var ats: PackedStringArray = a.at.split(",")
	var i := 0
	var total := maxi(maxi(names.size(), anims.size()), ats.size())
	for n in total:
		var c: Node3D = load("res://assets/%s/%s.glb" % ["vehicles" if a.cam == "car" else "characters", names[n % names.size()]]).instantiate()
		add_child(c)
		c.position.x = (i - (total - 1) / 2.0) * (0.95 if a.cam == "body" else (1.5 if a.cam == "side" else 0.5))
		c.rotation_degrees.y = float(a.yaw)
		i += 1
		if a.cam == "car":
			c.position.x = (i - 1 - (total - 1) / 2.0) * 3.4
			continue
		var p: AnimationPlayer = c.find_child("AnimationPlayer")
		p.play(anims[n % anims.size()])
		p.seek(float(ats[n % ats.size()]), true)
		p.pause()
		for m in c.find_children("*", "MeshInstance3D", true, false):
			for b: String in a.morph.split(",", false):
				var ix: int = m.find_blend_shape_by_name(b)
				if ix >= 0:
					m.set_blend_shape_value(ix, 1.0)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.25, 0.28, 0.33)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.7, 0.9)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-35, 40, 0)
	l.light_color = Color(1, 0.9, 0.78)
	l.light_energy = 1.6
	l.shadow_enabled = true
	add_child(l)
	var cam := Camera3D.new()
	add_child(cam)
	if a.cam == "face":
		cam.fov = 24
		cam.position = Vector3(0, 1.72, 2.0)
		cam.look_at(Vector3(0, 1.68, 0))
	elif a.cam == "car":
		cam.fov = 32
		cam.position = Vector3(0, 3.4, 5.0 + total * 3.3)
		cam.look_at(Vector3(0, 0.8, 0))
	elif a.cam == "side":
		cam.fov = 30
		cam.position = Vector3(0, 3.4, 3.0 + total * 1.5)
		cam.look_at(Vector3(0, 0.5, 0))
	elif a.cam == "hand":
		cam.fov = 26
		cam.position = Vector3(0, 1.0, 2.6)
		cam.look_at(Vector3(0, 1.0, 0))
	else:
		cam.fov = 30
		cam.position = Vector3(0.0, 1.3, 2.2 + total * 0.9)
		cam.look_at(Vector3(0, 0.92, 0))
	var f := MeshInstance3D.new()
	f.mesh = PlaneMesh.new()
	f.mesh.size = Vector2(30, 30)
	add_child(f)
	get_viewport().msaa_3d = Viewport.MSAA_4X if a.get("msaa", "1") == "1" else Viewport.MSAA_DISABLED
	for k in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a.out)
	get_tree().quit()
