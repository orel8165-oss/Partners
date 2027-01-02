extends Node3D
## Dev: all vehicles in daylight. --who=sedan,suv --yaw=35 --back=1 --out=file --pitch=14
func _ready() -> void:
	var a := {"who": "sedan,hatch,suv,van,responder,ambulance", "yaw": "35", "out": "/tmp/work/cars.png", "pitch": "12", "lod": "0", "dist": "0"}
	for s in OS.get_cmdline_user_args():
		var k := s.trim_prefix("--").split("=")
		a[k[0]] = k[1]
	var who: PackedStringArray = a.who.split(",")
	var col := ["8f3a2e", "2f4a63", "c9c2b4", "d8dadc", "3a4046", "d8dadc", "c3cad0"]
	for i in who.size():
		var c := Mats.vehicle_node(who[i], Color(col[i % 7]))
		add_child(c)
		c.position = Vector3((i % 3 - (mini(who.size(), 3) - 1) / 2.0) * 5.6, 0, -(i / 3) * 7.5)
		c.rotation_degrees.y = float(a.yaw)
		print(who[i], " tris ", (c.mesh as ArrayMesh).surface_get_array_index_len(0) / 3)
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	var ps := ProceduralSkyMaterial.new()
	ps.sky_horizon_color = Color(0.75, 0.78, 0.82)
	ps.ground_horizon_color = Color(0.5, 0.5, 0.5)
	ps.ground_bottom_color = Color(0.18, 0.18, 0.18)
	e.sky.sky_material = ps
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)
	var d := DirectionalLight3D.new()
	d.rotation_degrees = Vector3(-42, 50, 0)
	d.light_energy = 1.3
	d.shadow_enabled = true
	add_child(d)
	var f := MeshInstance3D.new()
	f.mesh = PlaneMesh.new()
	f.mesh.size = Vector2(80, 80)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.3, 0.3, 0.31)
	f.material_override = m
	add_child(f)
	var c := Camera3D.new()
	add_child(c)
	c.fov = 24
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var dist := float(a.dist) if float(a.dist) > 0.0 else (11.5 if who.size() == 1 else (13.0 if who.size() == 2 else (24.0 if who.size() < 4 else 30.0)))
	var mid := Vector3(0, 0.8, -3.5 if who.size() > 3 else 0.0)
	c.position = mid + Vector3(0, sin(deg_to_rad(float(a.pitch))), cos(deg_to_rad(float(a.pitch)))) * dist
	c.look_at(mid)
	for k in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a.out)
	get_tree().quit()
