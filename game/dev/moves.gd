extends Node3D
## Dev: one brother walks, runs, sprints, turns and stops on a marked floor, filmed from the side.
## Args: --who=ethan --out=prefix --every=4 . Saves a picture every few physics steps and reports how far planted feet slide.
func _ready() -> void:
	var a := {"who": "ethan", "out": "/tmp/work/mv", "every": "0", "side": "1"}
	for s in OS.get_cmdline_user_args():
		var k := s.trim_prefix("--").split("=")
		a[k[0]] = k[1]
	var f := StaticBody3D.new()
	var b := CollisionShape3D.new()
	b.shape = WorldBoundaryShape3D.new()
	f.add_child(b)
	f.collision_layer = 1
	add_child(f)
	for i in 60:
		var m := MeshInstance3D.new()
		m.mesh = BoxMesh.new()
		m.mesh.size = Vector3(40, 0.02, 0.5)
		m.position = Vector3(0, -0.01, i - 20)
		add_child(m)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-40, 60, 0)
	l.shadow_enabled = true
	add_child(l)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.4, 0.45, 0.5)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.75, 0.9)
	env.environment.ambient_light_energy = 0.6
	add_child(env)
	var p := Actor.make(a.who)
	add_child(p)
	p.put(Vector3.ZERO, 0.0)
	var cam := Camera3D.new()
	cam.fov = 32
	add_child(cam)
	var plan := [["stand", 1.0, Vector3.ZERO, 0], ["walk", 2.4, Vector3.BACK, 0], ["run", 2.0, Vector3.BACK, 1], ["sprint", 2.0, Vector3.BACK, 2], ["curve", 1.2, Vector3.RIGHT, 2], ["stop", 1.0, Vector3.ZERO, 0], ["round", 1.4, Vector3.LEFT, 0], ["rest", 0.6, Vector3.ZERO, 0], ["face", 1.4, Vector3.ZERO, 3]]
	var n := 0
	var was := {}
	for s: Array in plan:
		p.wish = s[2]
		p.wish_run = s[3] in [1, 2]
		p.wish_sprint = s[3] == 2
		if s[3] == 3:
			p.turn_to = p.yaw + PI * 0.9
		var slid := 0.0
		var held := 0.0
		for i in int(s[1] * 60.0):
			await get_tree().physics_frame
			for t: String in ["toe_L", "toe_R"]:
				var q: Vector3 = p.skeleton.global_transform * p.skeleton.get_bone_global_pose(p.skeleton.find_bone(t)).origin
				if was.has(t) and q.y < 0.036 and was[t].y < 0.036:
					slid += Vector2(q.x - was[t].x, q.z - was[t].z).length()
					held += 1.0 / 60.0
				was[t] = q
			cam.position = p.global_position + (Vector3(-4.6, 1.3, 0) if a.side == "1" else Vector3(0, 1.3, -4.6))
			cam.look_at(p.global_position + Vector3(0, 0.95, 0))
			n += 1
			if int(a.every) > 0 and n % int(a.every) == 0:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("%s_%s_%03d.jpg" % [a.out, s[0], n], 0.9)
		print("%s: clip %s, speed %.2f, planted feet slide %.2f m/s" % [s[0], p.clip, p.shown, slid / maxf(held, 0.01)])
	get_tree().quit()
