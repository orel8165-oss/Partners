extends Node3D
## Dev: --w=0|0.5|1 --pos=x,y,z --look=x,y,z --out=file --q=1
func _ready() -> void:
	var a := {"w": "1", "pos": "2,1.7,20", "look": "0,4,-40", "out": "/tmp/work/c.png", "q": "1", "fov": "60"}
	for s in OS.get_cmdline_user_args():
		var k := s.trim_prefix("--").split("=")
		a[k[0]] = k[1]
	Settings.values.quality = int(a.q)
	var c := City.new()
	add_child(c)
	c.set_weather(float(a.w))
	add_child(Portals.new())
	var v := func(s: String) -> Vector3:
		var f := s.split_floats(",")
		return Vector3(f[0], f[1], f[2])
	var cam := Camera3D.new()
	add_child(cam)
	cam.far = 900
	cam.fov = float(a.fov)
	cam.position = v.call(a.pos)
	cam.look_at(v.call(a.look))
	cam.make_current()
	var i := 0
	for n: String in ["sedan", "suv", "hatch", "van", "responder", "ambulance", "bus"]:
		var car := Mats.vehicle_node(n, [Color("8f3a2e"), Color("2f4a63"), Color("c9c2b4"), Color("7c8a8f"), Color("2b3036"), Color("e9ecee"), Color("c8ccce")][i])
		add_child(car)
		car.position = City.at([-5.2, 5.2][i % 2], -14.0 - i * 9.0)
		car.rotation.y = PI
		i += 1
	var e: Node3D = load("res://assets/characters/ethan.glb").instantiate()
	add_child(e)
	e.position = Vector3(1.2, 0, 12)
	e.rotation.y = PI
	for m: MeshInstance3D in e.find_children("*", "MeshInstance3D", true, false):
		m.layers = City.LAYER_MOVING
	(e.find_child("AnimationPlayer") as AnimationPlayer).play("stop")
	for k in 14:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a.out)
	print("tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	get_tree().quit()
