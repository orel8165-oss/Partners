extends Node
## What the game's own code costs at each moment, and which part costs it. Run headless with --fixed-fps 60: every frame is one step of the game and nothing is drawn.
## --at=walk,direct,run,vault,roam picks the moments.
const N := 90
var g: Game
var a := {"at": "walk,direct,talk,run,vault,roam", "parts": "1"}


func _ready() -> void:
	for s in OS.get_cmdline_user_args():
		var k := s.trim_prefix("--").split("=")
		a[k[0]] = k[1]
	RenderingServer.render_loop_enabled = false
	Save.path = "user://cpu_%s.json" % a.at
	Controls.bot = true
	Controls.device = "touch"
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await get_tree().process_frame
	g.menu.new_game.emit()
	for id: String in a.at.split(","):
		var m := g.mission
		if id == "roam":
			g.menu.free_roam.emit()
		elif id == "run":
			m.restore({"step": m._ix("run"), "active": "ethan", "vars": {"j": 2, "life": 0.8, "called": false, "worse": 0}, "objectives": {"ethan": "", "noah": ""}, "ethan": [0, 0, -260, PI], "noah": [400, 0, -25.4, PI], "car": [City.bend(-260) + 1.9, 0, -260, PI], "weather": 1.0})
		else:
			m._enter(m._ix(id))
		await _run(90)
		var all := await _time()
		var line := "%-8s %.2f ms a step" % [id, all]
		if a.parts == "1":
			for p: Array in [["traffic", [g.traffic]], ["cruise", [g.cruise]], ["people", _people()], ["hud", [g.hud]], ["city", [g.city]], ["main", [g]], ["clips", _clips()]]:
				_switch(p[1], false)
				var t := await _time()
				_switch(p[1], true)
				line += "  %s %.2f" % [p[0], all - t]
		print(line, "  cars ", g.traffic.cars.size(), "+", g.cruise.cars.size(), "  nodes ", get_tree().get_node_count())
	get_tree().quit()


func _people() -> Array:
	return g.find_children("*", "CharacterBody3D", true, false).filter(func(n: Node) -> bool: return n is Actor)


func _clips() -> Array:
	return g.find_children("*", "AnimationPlayer", true, false)


func _switch(list: Array, on: bool) -> void:
	for n: Node in list:
		if n is AnimationPlayer:
			n.active = on
		else:
			n.set_process(on)
			n.set_physics_process(on)


func _run(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## The middle of several short runs, because a shared machine stalls now and then.
func _time() -> float:
	var all: Array[float] = []
	for k in 9:
		var t := Time.get_ticks_usec()
		await _run(N / 9)
		all.append((Time.get_ticks_usec() - t) / 1000.0 / (N / 9))
	all.sort()
	return all[4]
