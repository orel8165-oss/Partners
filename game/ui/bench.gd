class_name Bench
extends CanvasLayer
## The speed test in the settings: shows two places of the game, switches one thing off at a time and lists what each costs on this phone.

const SETTLE := 0.7
const MEASURE := 2.3
## place, then what to leave out
const RUNS := [["crossing", "all"], ["crossing", "hud"], ["crossing", "mirror"], ["crossing", "cars"], ["crossing", "people"], ["crossing", "glow"], ["crossing", "msaa"], ["crossing", "half"], ["crossing", "draw"],
	["drive", "all"], ["drive", "hud"], ["drive", "mirror"], ["drive", "rain"], ["drive", "half"]]

signal finished

var g: Game
var label: Label
var box: PanelContainer
var rows: Array[String] = []
var place := ""


static func start(game: Game) -> Bench:
	var b := Bench.new()
	b.g = game
	game.add_child(b)
	return b


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.theme = Hud.theme()
	# the list is numbers and English names, and a right-to-left layout would push it off the screen
	root.layout_direction = Control.LAYOUT_DIRECTION_LTR
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	box = PanelContainer.new()
	box.add_theme_stylebox_override("panel", Hud.box(Color(0.03, 0.045, 0.06, 0.94), 14, 22, 14))
	box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var edge := MarginContainer.new()
	edge.set_anchors_preset(Control.PRESET_FULL_RECT)
	edge.add_theme_constant_override("margin_left", 60)
	edge.add_theme_constant_override("margin_top", 24)
	root.add_child(edge)
	edge.add_child(box)
	label = Label.new()
	label.add_theme_font_size_override("font_size", 19)
	label.text_direction = Control.TEXT_DIRECTION_LTR
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	box.add_child(label)
	_run()


func _run() -> void:
	var save := Save.path
	Save.path = "user://bench.json"
	Pace.held = true
	Pace.restart()
	var n := 0
	for r: Array in RUNS:
		n += 1
		label.text = "%s  %d/%d" % [tr("BENCH_WAIT"), n, RUNS.size()]
		if r[0] != place:
			place = r[0]
			_go(place)
			await get_tree().create_timer(2.5).timeout
		var undo := _off(r[1])
		await get_tree().create_timer(SETTLE).timeout
		var id := get_viewport().get_viewport_rid()
		var frames := 0
		var gpu := 0.0
		var cpu := 0.0
		var code := 0.0
		var from := Time.get_ticks_usec()
		while Time.get_ticks_usec() - from < MEASURE * 1e6:
			await get_tree().process_frame
			frames += 1
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(id)
			cpu += RenderingServer.viewport_get_measured_render_time_cpu(id) + RenderingServer.get_frame_setup_time_cpu()
			code += (Performance.get_monitor(Performance.TIME_PROCESS) + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0
		var fps := frames * 1e6 / (Time.get_ticks_usec() - from)
		rows.append("%-9s %-8s FPS %5.1f   G %5.1f   R %5.1f   C %5.1f" % [r[0], ("- " + r[1]) if r[1] != "all" else "", fps, gpu / frames, cpu / frames, code / frames])
		undo.call()
	Pace.held = false
	Pace.restart()
	Save.clear()
	Save.path = save
	g._title()
	g.menu.close()
	var v := Vector2(get_window().size)
	var head := "PARTNERS %s   %s   %s\n%dx%d -> %dx%d   %s" % [ProjectSettings.get_setting("application/config/version"), OS.get_model_name(), RenderingServer.get_video_adapter_name(), v.x, v.y, v.x * get_viewport().scaling_3d_scale, v.y * get_viewport().scaling_3d_scale, ["low", "medium", "high"][Settings.quality()]]
	label.text = head + "\n" + "\n".join(rows) + "\n" + tr("BENCH_DONE")
	label.add_theme_font_size_override("font_size", 17)
	print(label.text)
	finished.emit()


## A tap or the back button closes the list.
func _input(e: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	var tapped := (e is InputEventScreenTouch or e is InputEventMouseButton or e is InputEventKey or e is InputEventJoypadButton) and e.is_pressed()
	if tapped and rows.size() == RUNS.size() and label.text.contains("PARTNERS"):
		g.menu.open("title")
		queue_free()


func _go(where: String) -> void:
	g._go(func() -> void:
		var m := g.signal_mission
		if where == "crossing":
			m.begin()
			m._enter(m._ix("direct"))
			g.hud.cine_to = 0.0
		else:
			var z := -260.0
			m.restore({"step": m._ix("run"), "active": "ethan", "vars": {"j": 2, "life": 1.0, "called": false, "worse": 0}, "objectives": {"ethan": "", "noah": ""}, "ethan": [0, 0, z, PI], "noah": [400, 0, -25.4, PI], "car": [City.bend(z) + 1.9, 0, z, PI], "weather": 1.0}))


func _off(what: String) -> Callable:
	var c := g.city
	var v := get_viewport()
	match what:
		"hud":
			g.hud.hide()
			return g.hud.show
		"mirror":
			c.mirror_off = true
			return func() -> void: c.mirror_off = false
		"rain":
			c.rain.scale = Vector3.ONE * 0.001
			return func() -> void: c.rain.scale = Vector3.ONE
		"glow":
			c.env.glow_enabled = false
			return func() -> void: c.env.glow_enabled = true
		"msaa":
			var was := v.msaa_3d
			v.msaa_3d = Viewport.MSAA_DISABLED
			return func() -> void: v.msaa_3d = was
		"half":
			Pace.step = 3
			Pace.apply()
			return func() -> void: Pace.restart()
		"draw":
			# nothing of the city at all: what is left is the game's own code
			v.disable_3d = true
			return func() -> void: v.disable_3d = false
		"cars":
			for t: Node3D in [g.traffic, g.cruise]:
				t.hide()
				t.set_physics_process(false)
			return func() -> void:
				for t: Node3D in [g.traffic, g.cruise]:
					t.show()
					t.set_physics_process(true)
		"people":
			var list := g.find_children("*", "CharacterBody3D", true, false).filter(func(n: Node) -> bool: return n is Actor and n.visible)
			for p: Node3D in list:
				p.hide()
			return func() -> void:
				for p: Node3D in list:
					p.show()
	return func() -> void: pass
