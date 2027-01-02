extends Node3D
## Flies a camera down a test street at three detail levels and reports speed.
## Counts are fixed and seeded, so results can be compared between devices.

const STREET := 320.0
const WARMUP := 3.0
const MEASURE := 12.0
const HEAT_MINUTES := 15.0

const LEVELS := [
	{"name": "Low", "scale": 0.6, "props": 1000, "lamps": 16, "cars": 12, "rain": 1500, "shadow": 60.0, "msaa": Viewport.MSAA_DISABLED},
	{"name": "Medium", "scale": 0.75, "props": 3000, "lamps": 32, "cars": 24, "rain": 4000, "shadow": 100.0, "msaa": Viewport.MSAA_2X},
	{"name": "High", "scale": 1.0, "props": 8000, "lamps": 64, "cars": 48, "rain": 10000, "shadow": 160.0, "msaa": Viewport.MSAA_4X},
]

var world: Node3D
var cam: Camera3D
var env: Environment
var sun: DirectionalLight3D
var building_mat: ShaderMaterial
var cars: Array[AnimatableBody3D] = []
var ui: VBoxContainer
var hud: Label

var running := false
var heat := false
var step := 0
var clock := 0.0
var frames: PackedFloat32Array = []
var gpu: PackedFloat32Array = []
var triangles := 0
var draws := 0
var results: Array = []
var last_usec := 0
var quick := false
var shot_dir := ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--quick":
			quick = true
			get_window().mode = Window.MODE_WINDOWED
			get_window().size = Vector2i(384, 216)
		elif a.begins_with("--shots="):
			shot_dir = a.trim_prefix("--shots=")
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_make_environment()
	_make_ui()
	_build(LEVELS[1])
	_set_time(true)
	_menu()
	if quick:
		_start(false)


func _make_environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.fog_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	add_child(sun)
	cam = Camera3D.new()
	cam.far = 500.0
	cam.fov = 65.0
	add_child(cam)
	building_mat = ShaderMaterial.new()
	building_mat.shader = preload("res://building.gdshader")


func _set_time(night: bool) -> void:
	var sky: ProceduralSkyMaterial = env.sky.sky_material
	building_mat.set_shader_parameter("night", 1.0 if night else 0.0)
	if night:
		sky.sky_top_color = Color(0.01, 0.015, 0.04)
		sky.sky_horizon_color = Color(0.10, 0.07, 0.20)
		sky.ground_horizon_color = Color(0.10, 0.07, 0.20)
		sky.ground_bottom_color = Color(0.01, 0.01, 0.02)
		sun.rotation_degrees = Vector3(-50, 30, 0)
		sun.light_color = Color(0.5, 0.6, 1.0)
		sun.light_energy = 0.3
		env.fog_light_color = Color(0.12, 0.09, 0.24)
		env.fog_density = 0.004
	else:
		sky.sky_top_color = Color(0.22, 0.38, 0.68)
		sky.sky_horizon_color = Color(1.0, 0.66, 0.40)
		sky.ground_horizon_color = Color(0.9, 0.58, 0.38)
		sky.ground_bottom_color = Color(0.25, 0.2, 0.2)
		sun.rotation_degrees = Vector3(-32, 62, 0)
		sun.light_color = Color(1.0, 0.76, 0.52)
		sun.light_energy = 1.7
		env.fog_light_color = Color(0.95, 0.68, 0.48)
		env.fog_density = 0.0009
	for n in get_tree().get_nodes_in_group("night_only"):
		n.visible = night


func _material(color: Color, rough: float, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m


func _mesh(mesh: Mesh, mat: Material, pos: Vector3, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


func _build(level: Dictionary) -> void:
	if world:
		world.free()
	cars.clear()
	world = Node3D.new()
	add_child(world)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2042
	get_viewport().scaling_3d_scale = level.scale
	get_viewport().msaa_3d = level.msaa
	sun.directional_shadow_max_distance = level.shadow

	# Wet road and pavements.
	_mesh(_box(Vector3(14, 0.2, STREET)), _material(Color(0.05, 0.05, 0.06), 0.18, 0.1), Vector3(0, -0.1, -STREET / 2), world)
	for s: float in [-1.0, 1.0]:
		_mesh(_box(Vector3(6, 0.4, STREET)), _material(Color(0.32, 0.31, 0.30), 0.6), Vector3(s * 10, 0, -STREET / 2), world)

	# Buildings, several rows deep on both sides.
	var spots: Array[Transform3D] = []
	for s: float in [-1.0, 1.0]:
		for row in 3:
			var z := 0.0
			while z < STREET:
				var w := rng.randf_range(12, 20)
				var h := rng.randf_range(14, 34) * (1.0 + row * 0.7)
				spots.append(Transform3D(Basis.from_scale(Vector3(16, h, w - 1.0)), Vector3(s * (21 + row * 20), h / 2, -z - w / 2)))
				z += w
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _box(Vector3.ONE)
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, spots[i])
		mm.set_instance_color(i, Color.from_hsv(rng.randf_range(0.03, 0.12), rng.randf_range(0.1, 0.4), rng.randf_range(0.5, 0.95)))
	var b := MultiMeshInstance3D.new()
	b.multimesh = mm
	b.material_override = building_mat
	world.add_child(b)

	# Street clutter in chunks so off-screen parts are skipped, like a real street.
	var prop := SphereMesh.new()
	prop.radial_segments = 16
	prop.rings = 8
	prop.radius = 0.35
	prop.height = 0.7
	var chunks := 20
	for c in chunks:
		var pm := MultiMesh.new()
		pm.transform_format = MultiMesh.TRANSFORM_3D
		pm.mesh = prop
		pm.instance_count = level.props / chunks
		for i in pm.instance_count:
			var side := -1.0 if rng.randf() < 0.5 else 1.0
			var p := Vector3(side * rng.randf_range(7.6, 12.6), rng.randf_range(0.4, 2.2), -(c + rng.randf()) * STREET / chunks)
			pm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.3, 1.0)), p))
		var pi := MultiMeshInstance3D.new()
		pi.multimesh = pm
		pi.material_override = _material(Color(0.35, 0.42, 0.38), 0.5, 0.2)
		world.add_child(pi)

	# Lamps and neon signs, lit at night.
	for i in int(level.lamps):
		var side := -1.0 if i % 2 == 0 else 1.0
		var z: float = -(i + 0.5) * STREET / level.lamps
		_mesh(_box(Vector3(0.15, 6, 0.15)), _material(Color(0.1, 0.1, 0.12), 0.4, 0.8), Vector3(side * 7.5, 3, z), world)
		var col: Color = [Color(1, 0.75, 0.45), Color(0.2, 0.85, 1), Color(1, 0.25, 0.65)][i % 3]
		var sign_mesh := _mesh(_box(Vector3(0.3, 3, 1.4)), _material(col, 0.3, 0.0, 3.0), Vector3(side * 12.6, 6, z), world)
		sign_mesh.add_to_group("night_only")
		var l := OmniLight3D.new()
		l.light_color = col
		l.light_energy = 5.0
		l.omni_range = 14.0
		l.position = Vector3(side * 7.0, 5.6, z)
		l.distance_fade_enabled = true
		l.distance_fade_begin = 90.0
		l.add_to_group("night_only")
		world.add_child(l)

	# Reflection probes give the wet road something to mirror. Captured once.
	for i in 4:
		var probe := ReflectionProbe.new()
		probe.size = Vector3(40, 30, STREET / 4.0 + 10.0)
		probe.position = Vector3(0, 6, -(i + 0.5) * STREET / 4.0)
		probe.box_projection = true
		probe.update_mode = ReflectionProbe.UPDATE_ONCE
		world.add_child(probe)

	# Cars, moved as physics bodies.
	for i in int(level.cars):
		var car := AnimatableBody3D.new()
		car.sync_to_physics = false
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = Vector3(1.9, 1.3, 4.4)
		car.add_child(shape)
		var dir := -1.0 if i % 2 == 0 else 1.0
		var paint := _material(Color.from_hsv(rng.randf(), 0.6, 0.7), 0.2, 0.6)
		_mesh(_box(Vector3(1.9, 0.7, 4.4)), paint, Vector3(0, 0, 0), car)
		_mesh(_box(Vector3(1.6, 0.6, 2.2)), _material(Color(0.03, 0.04, 0.05), 0.08, 0.5), Vector3(0, 0.6, 0.2), car)
		_mesh(_box(Vector3(1.7, 0.15, 0.1)), _material(Color(1, 0.1, 0.05), 0.3, 0.0, 4.0), Vector3(0, 0.1, -dir * 2.2), car)
		_mesh(_box(Vector3(1.7, 0.15, 0.1)), _material(Color(1, 0.95, 0.8), 0.3, 0.0, 4.0), Vector3(0, 0.1, dir * 2.2), car)
		car.position = Vector3(dir * -4.4, 0.7, -rng.randf() * STREET)
		car.set_meta("speed", dir * rng.randf_range(9, 15))
		world.add_child(car)
		cars.append(car)

	# Rain follows the camera.
	var rain := GPUParticles3D.new()
	rain.name = "Rain"
	rain.amount = level.rain
	rain.lifetime = 0.8
	rain.preprocess = 0.8
	rain.visibility_aabb = AABB(Vector3(-20, -20, -20), Vector3(40, 40, 40))
	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(16, 1, 16)
	pmat.direction = Vector3.DOWN
	pmat.spread = 1.0
	pmat.initial_velocity_min = 18.0
	pmat.initial_velocity_max = 22.0
	rain.process_material = pmat
	var drop := _box(Vector3(0.012, 0.45, 0.012))
	var dm := _material(Color(0.7, 0.8, 1.0, 0.35), 0.1)
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop.material = dm
	rain.draw_pass_1 = drop
	rain.add_to_group("night_only")
	world.add_child(rain)


func _physics_process(delta: float) -> void:
	for car in cars:
		car.position.z = -fposmod(-(car.position.z + car.get_meta("speed") * delta), STREET)


func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var z := -fposmod(t * 9.0, STREET - 110.0) - 2.0
	cam.position = Vector3(sin(t * 0.3) * 1.2, 2.6 + sin(t * 0.21), z)
	cam.look_at(cam.position + Vector3(sin(t * 0.25) * 0.35, 0.02, -1))
	var rain := world.get_node_or_null("Rain") as Node3D
	if rain:
		rain.position = cam.position + Vector3(0, 9, -10)
	var now := Time.get_ticks_usec()
	var ms := (now - last_usec) / 1000.0
	last_usec = now
	if running:
		_measure(delta, ms)


func _start(heat_run: bool) -> void:
	heat = heat_run
	running = true
	step = 0
	results.clear()
	_clear_ui()
	_begin_step()


func _begin_step() -> void:
	# Six steps: each level at golden hour, then on a rainy night.
	_build(LEVELS[1] if heat else LEVELS[step / 2])
	_set_time(true if heat else step % 2 == 1)
	clock = 0.0
	frames.clear()
	gpu.clear()


func _measure(delta: float, ms: float) -> void:
	clock += delta
	var warm := 0.5 if quick else WARMUP
	var length := (HEAT_MINUTES * 60.0) if heat else (1.5 if quick else MEASURE)
	if clock < warm:
		return
	frames.append(ms)
	var vp := get_viewport().get_viewport_rid()
	gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
	triangles = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	draws = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var title := "Heat test" if heat else "%d of 6" % (step + 1)
	hud.text = "%s   %d fps   %ds left   tap to stop" % [title, Engine.get_frames_per_second(), ceili(warm + length - clock)]
	# The heat test reports one row per minute, so slowing down is visible.
	if heat and clock - warm >= (results.size() + 1) * 60.0:
		_record("Minute %d" % (results.size() + 1))
		frames.clear()
		gpu.clear()
	if clock - warm < length:
		return
	if heat:
		_finish()
		return
	_record("%s, %s" % [LEVELS[step / 2].name, "rainy night" if step % 2 == 1 else "golden hour"])
	if shot_dir:
		get_viewport().get_texture().get_image().save_png("%s/step%d.png" % [shot_dir, step])
	step += 1
	if step < 6:
		_begin_step()
	else:
		_finish()


func _record(title: String) -> void:
	var sorted := frames.duplicate()
	sorted.sort()
	var total := 0.0
	for f in frames:
		total += f
	var g := 0.0
	for f in gpu:
		g += f
	var avg := total / maxf(frames.size(), 1)
	results.append({
		"test": title, "fps": 1000.0 / maxf(avg, 0.001),
		"p95_ms": sorted[clampi(int(sorted.size() * 0.95), 0, sorted.size() - 1)],
		"gpu_ms": g / maxf(gpu.size(), 1), "triangles": triangles, "draws": draws,
	})


func _finish() -> void:
	running = false
	hud.text = ""
	var refresh := DisplayServer.screen_get_refresh_rate()
	var report := {
		"version": ProjectSettings.get_setting("application/config/version"),
		"device": OS.get_model_name(), "os": OS.get_name(),
		"gpu": RenderingServer.get_video_adapter_name(),
		"renderer": RenderingServer.get_current_rendering_method(),
		"driver": RenderingServer.get_current_rendering_driver_name(),
		"screen": str(get_window().size), "refresh": refresh if is_finite(refresh) and refresh > 0.0 else 0.0,
		"heat_test": heat, "results": results,
	}
	var file := FileAccess.open("user://report.json", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(report, "  "))
	if quick:
		print(JSON.stringify(report))
		if shot_dir:
			_show_results(report)
			await get_tree().create_timer(0.5).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(shot_dir + "/results.png")
		get_tree().quit()
		return
	_show_results(report)


func _make_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	hud.position = Vector2(48, 20)
	hud.add_theme_font_size_override("font_size", 26)
	hud.add_theme_constant_override("outline_size", 8)
	hud.add_theme_color_override("font_outline_color", Color.BLACK)
	layer.add_child(hud)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(center)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.04, 0.07, 0.86)
	style.set_corner_radius_all(16)
	style.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	ui = VBoxContainer.new()
	ui.add_theme_constant_override("separation", 12)
	panel.add_child(ui)


func _clear_ui() -> void:
	for c in ui.get_children():
		ui.remove_child(c)
		c.queue_free()
	ui.get_parent().visible = false


func _text(s: String, size := 24, parent: Control = ui) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", size)
	parent.add_child(l)
	return l


func _button(s: String, action: Callable) -> void:
	var b := Button.new()
	b.text = s
	b.custom_minimum_size = Vector2(460, 68)
	b.add_theme_font_size_override("font_size", 26)
	b.pressed.connect(action)
	ui.add_child(b)


func _menu() -> void:
	_clear_ui()
	ui.get_parent().visible = true
	_text("PARTNERS speed test", 38)
	_text("Close other apps first. Nothing is sent from this device.", 20)
	_button("Start (90 seconds)", _start.bind(false))
	_button("Heat test (15 minutes)", _start.bind(true))
	_button("Quit", get_tree().quit)


func _show_results(report: Dictionary) -> void:
	_clear_ui()
	ui.get_parent().visible = true
	_text("Results: please take a screenshot", 30)
	_text("%s | %s | %s %s | %s at %d Hz" % [report.device, report.gpu, report.renderer, report.driver, report.screen, report.refresh], 17)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 30)
	ui.add_child(grid)
	for h: String in ["Test", "Average fps", "Slow frames (ms)", "Graphics (ms)", "Triangles"]:
		_text(h, 18, grid)
	for r: Dictionary in results:
		for v: String in [r.test, "%.0f" % r.fps, "%.1f" % r.p95_ms, "%.1f" % r.gpu_ms, "%.2f M" % (r.triangles / 1e6)]:
			_text(v, 20 if results.size() < 8 else 15, grid)
	_button("Back", _menu)


func _unhandled_input(event: InputEvent) -> void:
	var tapped: bool = event is InputEventMouseButton and event.pressed
	if running and not quick and (tapped or event.is_action_pressed("ui_cancel")):
		if results.is_empty():
			running = false
			hud.text = ""
			_menu()
		else:
			_finish()
