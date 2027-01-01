extends Node
## Times one traffic step and its parts. Run headless.
func _ready() -> void:
	Save.path = "user://perf.json"
	Controls.bot = true
	var g: Game = load("res://main.tscn").instantiate()
	add_child(g)
	await get_tree().create_timer(0.3).timeout
	g.menu.new_game.emit()
	g.mission._enter(g.mission._ix("walk"))
	await get_tree().create_timer(2.0).timeout
	var t := g.traffic
	var moving := 0
	for c in t.cars:
		moving += int(c.line >= 0)
	var n := 400
	var a := Time.get_ticks_usec()
	for i in n:
		t._physics_process(1.0 / 60.0)
	print("traffic step %.3f ms, %d cars, %d moving" % [(Time.get_ticks_usec() - a) / 1000.0 / n, t.cars.size(), moving])
	var sum := 0.0
	for i in 120:
		await get_tree().physics_frame
		sum += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	print("whole physics step %.3f ms" % (sum / 120.0 * 1000.0))
	t.set_physics_process(false)
	sum = 0.0
	for i in 120:
		await get_tree().physics_frame
		sum += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	print("without traffic %.3f ms" % (sum / 120.0 * 1000.0))
	get_tree().quit()
