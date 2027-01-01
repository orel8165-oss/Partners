extends Node3D
## Pictures of the districts. --views=all or a list, --w=0|0.5|1 --q=1 --out=prefix --occ=0 turns hiding off
const VIEWS := {
	"side": [Vector3(-14, 1.9, -226), Vector3(-200, 9, -231)], "esplanade": [Vector3(-309, 2.0, -150), Vector3(-325, 8, -250)], "beach": [Vector3(-334, 1.6, -190), Vector3(-414, 18, -232)],
	"west": [Vector3(-157, 2, -250), Vector3(-168, 7, -330)], "neon": [Vector3(163, 2, -130), Vector3(155, 8, -220)], "neon2": [Vector3(240, 2, -341), Vector3(150, 7, -347)],
	"park": [Vector3(-106, 2.2, -386), Vector3(-92, 2.5, -404)], "tower": [Vector3(150, 2, -215), Vector3(85, 45, -165)], "docks": [Vector3(30, 2, 158), Vector3(110, 10, 165)], "light": [Vector3(-180, 2, 165), Vector3(-306, 10, 214)],
	"planet": [Vector3(-230, 2, -592), Vector3(-230, 9, -640)], "river": [Vector3(-120, 2, -706), Vector3(60, 9, -770)], "mercy": [Vector3(2, 2, 40), Vector3(1, 5, -60)], "cross": [Vector3(10, 2, 2), Vector3(200, 6, -1)], "over": [Vector3(-420, 210, 260), Vector3(0, 0, -250)],
}


func _ready() -> void:
	var a := {"views": "all", "w": "0", "q": "1", "out": "/tmp/work/t", "occ": "1"}
	for s in OS.get_cmdline_user_args():
		var k := s.trim_prefix("--").split("=")
		a[k[0]] = k[1]
	Settings.values.quality = int(a.q)
	var c := City.new()
	add_child(c)
	c.set_weather(float(a.w))
	get_viewport().use_occlusion_culling = a.occ == "1"
	var cam := Camera3D.new()
	add_child(cam)
	cam.far = 950
	cam.fov = 62
	cam.make_current()
	for n: String in (VIEWS.keys() if a.views == "all" else Array(a.views.split(","))):
		cam.position = VIEWS[n][0]
		cam.look_at(VIEWS[n][1])
		for k in 5:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s_%s.jpg" % [a.out, n], 0.85)
		print(n, " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	get_tree().quit()
