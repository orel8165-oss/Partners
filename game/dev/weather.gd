extends Node3D
## Walks the sky from golden hour to rainy night and looks for jumps in brightness between small steps.
func _ready() -> void:
	var c := City.new()
	add_child(c)
	c.rain.queue_free()
	c.rain = Node3D.new()
	add_child(c.rain)
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(1, 1.8, 20)
	cam.look_at(Vector3(0, 3, -30))
	cam.make_current()
	c.train.scale = Vector3.ONE * 0.001
	var old: Image = null
	var worst := 0.0
	var at := 0.0
	var steps := 40
	for i in steps + 1:
		c.set_weather(float(i) / steps)
		for k in 3 if i > 0 else 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(32, 18, Image.INTERPOLATE_LANCZOS)
		if old:
			var d := 0.0
			for y in 18:
				for x in 32:
					d += absf(im.get_pixel(x, y).get_luminance() - old.get_pixel(x, y).get_luminance())
			d /= 576.0
			if d > worst:
				worst = d
				at = float(i) / steps
		old = im
	print("WEATHER worst step %.4f of full brightness at %.2f" % [worst, at])
	get_tree().quit()
