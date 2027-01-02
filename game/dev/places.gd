extends Node3D
## Pictures of the story's places: --place=kitchen --cam=x,y,z --look=x,y,z --out=file [--who=ethan:mark,...]. Also prints what it costs to draw.
func _v(s: String) -> Vector3:
	var a := s.split(",")
	return Vector3(float(a[0]), float(a[1]), float(a[2]))

func _ready() -> void:
	var a := {"place": "all", "out": "/tmp/p", "cam": "", "look": "", "who": ""}
	for s in OS.get_cmdline_user_args():
		var k := s.trim_prefix("--").split("=")
		a[k[0]] = k[1]
	var list: PackedStringArray = a.place.split("+")
	if a.place == "all":
		list = []
		for f in DirAccess.get_files_at("res://assets/sets"):
			if f.ends_with(".json"):
				list.append(f.get_basename())
	var c := Camera3D.new()
	add_child(c)
	var we := WorldEnvironment.new()
	add_child(we)
	for n in list:
		var p := Place.make(n, Vector3.ZERO)
		add_child(p)
		p.enter()
		we.environment = p.env
		var folk: Array[Node] = []
		for w: String in (a.who as String).split(",", false):
			var q := w.split(":")
			var x := Actor.make(q[0])
			add_child(x)
			x.put(p.at(q[1]), p.yaw(q[1]))
			folk.append(x)
		c.fov = 62
		var from: Vector3 = p.at("in") if p.data.marks.has("in") else (p.at("e_in") if p.data.marks.has("e_in") else Vector3(0, 0, 4))
		c.position = _v(a.cam) if a.cam != "" else from + Vector3(0, 2.0, 0.9)
		c.look_at(_v(a.look) if a.look != "" else from + Vector3(0, 1.1, -6))
		for k in 12:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		print(n, " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		get_viewport().get_texture().get_image().save_jpg(a.out + "_" + n + ".jpg", 0.9)
		for x in folk:
			x.queue_free()
		p.queue_free()
		await get_tree().process_frame
	get_tree().quit()
