extends Node
## What a drawn frame costs at a few heavy places. Prints the median and the best, because a shared machine stalls now and then.
func _ready() -> void:
	Save.path = "user://cost.json"
	Controls.bot = true
	Controls.device = "touch"
	var g: Game = load("res://main.tscn").instantiate()
	add_child(g)
	g.menu.new_game.emit()
	var m := g.mission
	for z: float in [-260.0, -500.0, -700.0]:
		m.restore({"step": m._ix("run"), "active": "ethan", "vars": {"j": 2, "life": 0.8, "called": false, "worse": 0}, "objectives": {"ethan": "", "noah": ""}, "ethan": [0, 0, z, PI], "noah": [400, 0, -25.4, PI], "car": [City.bend(z) + 1.9, 0, z, PI], "weather": 1.0})
		for i in 6:
			await RenderingServer.frame_post_draw
		var all: Array[int] = []
		for i in 11:
			g.steer_along(g.resp, 20.0, -2000.0)
			Controls.bot_move = Vector2(g.resp.turn, 0)
			Controls.bot_gas = 1.0
			var t := Time.get_ticks_msec()
			await RenderingServer.frame_post_draw
			all.append(Time.get_ticks_msec() - t)
		all.sort()
		print("drive at ", z, ": median ", all[5], " ms, best ", all[0], " ms, draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), ", tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
