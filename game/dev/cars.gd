extends Node3D
func _ready() -> void:
	var i := 0
	for n: String in ["sedan", "suv", "hatch", "van", "responder", "ambulance"]:
		for raw in [false, true]:
			var c: Node3D = load("res://assets/vehicles/%s.glb" % n).instantiate() if raw else Mats.vehicle_node(n, Color("b0863e"))
			add_child(c)
			c.position = Vector3((i % 6) * 3.6 - 9.0, 0, 7.5 if raw else 0.0)
			c.rotation.y = 0.5
		i += 1
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.5, 0.55, 0.62)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.75, 0.9)
	e.ambient_light_energy = 0.7
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)
	var d := DirectionalLight3D.new()
	d.rotation_degrees = Vector3(-45, 30, 0)
	add_child(d)
	var c := Camera3D.new()
	add_child(c)
	c.position = Vector3(0, 7.5, 21)
	c.fov = 50
	c.look_at(Vector3(0, 0, 4))
	for k in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("/tmp/work/cars.jpg")
	get_tree().quit()
