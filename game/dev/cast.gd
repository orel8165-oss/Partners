extends Node3D
## A line-up of people for checking how they look: --who=a,b,c --out=file [--close=1] [--clip=idle]. Needs a real renderer.
func _ready() -> void:
	var a := {"who": "marcus", "out": "/tmp/cast.jpg", "close": "", "clip": "idle", "open": ""}
	for s in OS.get_cmdline_user_args():
		var k := s.trim_prefix("--").split("=")
		a[k[0]] = k[1]
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.2, 0.23, 0.28)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.75, 0.9)
	e.ambient_light_energy = 0.5
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)
	var d := DirectionalLight3D.new()
	d.rotation_degrees = Vector3(-35, 30, 0)
	d.light_energy = 1.8
	add_child(d)
	var who: PackedStringArray = a.who.split(",")
	var gap := 0.5 if a.close != "" else 0.85
	for i in who.size():
		var p := Actor.make(who[i])
		p.solid = false
		add_child(p)
		p.position.x = (i - (who.size() - 1) * 0.5) * gap
		p.play(a.clip)
		if a.open != "":
			p.mood = {"open": 1.0, "smile": 0.5}
	var c := Camera3D.new()
	add_child(c)
	c.fov = 30
	c.position = Vector3(0, 1.6 if a.close != "" else 0.95, who.size() * gap * (1.15 if a.close != "" else 1.15) + 0.5)
	for k in 40:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(a.out, 0.92)
	get_tree().quit()
