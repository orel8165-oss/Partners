class_name City
extends Node3D
## Mercy Avenue: loads the blocks, and owns the sky, sun, weather, rain and the wet-road mirror.

const A := "res://assets/city/"
const LAYER_STATIC := 1
const LAYER_MOVING := 2
const LAYER_DETAIL := 4
const LAYER_GROUND := 8
const LAYER_RAIN := 16
## Physics layer of lamps and trees. Only cars bump into them.
const LAYER_POSTS := 16

var env: Environment
var world_env: WorldEnvironment
var sky: ShaderMaterial
var sun: DirectionalLight3D
var layout: Dictionary
var mirror: SubViewport
var mirror_off := false
var mirror_cam: Camera3D
## 0 while the whole city has no electricity.
var power := 1.0:
	set(v):
		power = v
		RenderingServer.global_shader_parameter_set("power", v)
		settle = 3
var rain: Node3D
var lamps: Array[OmniLight3D] = []
var lamp_points: PackedVector3Array = []
var weather := 0.0
var settle := 8
var target_weather := 0.0
var weather_speed := 0.03
var sky_clock := 0.0
var flash := 0.0
var train: Node3D
var wheel: Node3D
var lamp_wait := 0

## Golden hour, dusk with cloud coming in, rainy night.
const LOOKS := [
	{"top": Color(0.13, 0.27, 0.55), "hor": Color(1.0, 0.6, 0.33), "lit": Color(1.0, 0.72, 0.5), "dark": Color(0.45, 0.33, 0.42), "cover": 0.46, "sky_e": 1.0, "sun_sky": 1.0,
		"sun": Color(1.0, 0.76, 0.52), "sun_e": 3.0, "pitch": -19.0, "fog": Color(0.95, 0.7, 0.55), "fog_d": 0.0013, "amb": 1.25, "fill": Color(0.62, 0.64, 0.84), "night": 0.0, "wet": 0.0, "rain": 0.0, "exp": 1.15, "sat": 1.25},
	{"top": Color(0.10, 0.13, 0.26), "hor": Color(0.62, 0.36, 0.34), "lit": Color(0.6, 0.38, 0.38), "dark": Color(0.14, 0.13, 0.2), "cover": 0.72, "sky_e": 0.62, "sun_sky": 0.25,
		"sun": Color(0.75, 0.55, 0.6), "sun_e": 0.55, "pitch": -22.0, "fog": Color(0.34, 0.25, 0.32), "fog_d": 0.0034, "amb": 0.95, "fill": Color(0.44, 0.44, 0.64), "night": 0.72, "wet": 0.45, "rain": 0.35, "exp": 1.35, "sat": 1.3},
	{"top": Color(0.05, 0.065, 0.12), "hor": Color(0.2, 0.17, 0.26), "lit": Color(0.2, 0.17, 0.25), "dark": Color(0.07, 0.08, 0.13), "cover": 0.95, "sky_e": 0.75, "sun_sky": 0.0,
		"sun": Color(0.5, 0.62, 0.95), "sun_e": 0.2, "pitch": -50.0, "fog": Color(0.13, 0.13, 0.22), "fog_d": 0.0068, "amb": 1.15, "fill": Color(0.22, 0.28, 0.46), "night": 1.0, "wet": 1.0, "rain": 1.0, "exp": 1.7, "sat": 1.35},
]


func _ready() -> void:
	layout = JSON.parse_string(FileAccess.get_file_as_string(A + "layout.json"))
	var names: Array = ["block0", "block1", "block2", "block3", "block4", "block5", "block6", "bridge", "skyline", "streets"]
	names.append_array(layout.blocks)
	for n: String in names:
		var b: Node3D = load(A + n + ".glb").instantiate()
		b.name = n
		add_child(b)
		Mats.dress(b)
		for m: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
			m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			if m.name.begins_with("detail"):
				m.layers = LAYER_DETAIL
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif m.name.begins_with("ground"):
				m.layers = LAYER_GROUND
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if n == "skyline":
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_collision("collision", 1)
	_collision("posts", LAYER_POSTS)
	_hide_behind()
	_big_wheel()
	_sky()
	_water()
	_lamps()
	_rain()
	_mirror()
	_train()
	Settings.changed.connect(_quality)
	_quality()
	set_weather(0.0)


func _collision(n: String, layer: int) -> void:
	var c: Node3D = load(A + n + ".glb").instantiate()
	var m: MeshInstance3D = c.find_children("*", "MeshInstance3D", true, false)[0]
	var body := StaticBody3D.new()
	var s := CollisionShape3D.new()
	s.shape = m.mesh.create_trimesh_shape()
	body.add_child(s)
	body.collision_layer = layer
	body.collision_mask = 0
	add_child(body)
	c.free()


## Plain boxes inside the buildings. Whatever is completely behind them is not drawn at all.
func _hide_behind() -> void:
	var rows := {}
	for b: Array in layout.hide:
		var key := Vector2i(floori((b[0] + b[1]) * 0.5 / 80.0), floori((b[2] + b[3]) * 0.5 / 115.0))
		if not rows.has(key):
			rows[key] = [PackedVector3Array(), PackedInt32Array()]
		var v: PackedVector3Array = rows[key][0]
		var ix: PackedInt32Array = rows[key][1]
		var n := v.size()
		for y: float in [0.0, b[4] - 1.5]:
			for c: Vector2 in [Vector2(b[0] + 0.8, b[2] + 0.8), Vector2(b[1] - 0.8, b[2] + 0.8), Vector2(b[1] - 0.8, b[3] - 0.8), Vector2(b[0] + 0.8, b[3] - 0.8)]:
				v.append(at(c.x, c.y, y))
		for i in 4:
			var j := (i + 1) % 4
			ix.append_array([n + i, n + j, n + 4 + j, n + i, n + 4 + j, n + 4 + i])
		ix.append_array([n + 4, n + 5, n + 6, n + 4, n + 6, n + 7])
		rows[key] = [v, ix]
	for key: Vector2i in rows:
		var o := ArrayOccluder3D.new()
		o.set_arrays(rows[key][0], rows[key][1])
		var i := OccluderInstance3D.new()
		i.occluder = o
		add_child(i)
	get_viewport().use_occlusion_culling = true


func _big_wheel() -> void:
	wheel = load(A + "wheel.glb").instantiate()
	Mats.dress(wheel)
	wheel.position = Vector3(-414, 25, -230)
	for m: MeshInstance3D in wheel.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wheel)


static func bend(z: float) -> float:
	var t := clampf((z + 60.0) / -600.0, 0.0, 1.0)
	return 16.0 * sin(t * TAU) * sqrt(maxf(sin(t * PI), 0.0))


static func rise(z: float) -> float:
	return 3.2 * sin(clampf((z + 712.0) / -150.0, 0.0, 1.0) * PI)


## A point in the city: x across, z along. Follows the bend of Mercy Avenue, which fades out towards the next avenues, and the bridge.
static func at(x: float, z: float, y := 0.0) -> Vector3:
	return Vector3(x + bend(z) * clampf((140.0 - absf(x)) / 100.0, 0.0, 1.0), y + (rise(z) if absf(x) < 14.0 else 0.0), z)


func _sky() -> void:
	sky = ShaderMaterial.new()
	sky.shader = preload("res://shaders/sky.gdshader")
	sky.set_shader_parameter("noise_tex", load(A + "noise.png"))
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.05
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.fog_enabled = true
	env.fog_sky_affect = 0.25
	env.fog_aerial_perspective = 0.35
	env.adjustment_enabled = true
	world_env = WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 90.0
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 1.6
	sun.light_angular_distance = 0.8
	add_child(sun)


func _water() -> void:
	var w := MeshInstance3D.new()
	var p := PlaneMesh.new()
	# one sheet under the whole city: the sea in the west, the harbour in the south and the river in the north
	p.size = Vector2(2600, 2600)
	w.mesh = p
	w.position = Vector3(0, -3, -400)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/water.gdshader")
	m.set_shader_parameter("noise_tex", load(A + "noise.png"))
	w.material_override = m
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(w)


func _lamps() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(7.5, 6.6)
	q.center_offset = Vector3(0, -3.3, 0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = layout.lamps.size()
	for i in mm.instance_count:
		var l: Array = layout.lamps[i]
		var p := Vector3(l[0], l[1], l[2])
		lamp_points.append(p)
		mm.set_instance_transform(i, Transform3D(Basis(), p + Vector3(0, 0.25, 0)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/beam.gdshader")
	m.set_shader_parameter("noise_tex", load(A + "noise.png"))
	mi.material_override = m
	mi.layers = LAYER_RAIN
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# Real lamp light is only needed on people and cars. The street uses the baked map.
	for i in 5:
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.76, 0.48)
		o.omni_range = 24.0
		o.omni_attenuation = 1.3
		o.light_cull_mask = LAYER_MOVING
		o.light_specular = 1.2
		o.light_size = 0.2
		add_child(o)
		lamps.append(o)


func _rain() -> void:
	rain = Node3D.new()
	add_child(rain)
	for i in 3:
		var c := CylinderMesh.new()
		c.top_radius = [2.4, 5.5, 11.0][i]
		c.bottom_radius = c.top_radius
		c.height = [7.0, 12.0, 20.0][i]
		c.cap_top = false
		c.cap_bottom = false
		c.radial_segments = 24
		c.rings = 1
		var m := MeshInstance3D.new()
		m.mesh = c
		var s := ShaderMaterial.new()
		s.shader = preload("res://shaders/rain.gdshader")
		s.set_shader_parameter("layer", float(i))
		m.material_override = s
		m.layers = LAYER_RAIN
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rain.add_child(m)


func _mirror() -> void:
	mirror = SubViewport.new()
	mirror.render_target_update_mode = SubViewport.UPDATE_DISABLED
	mirror.positional_shadow_atlas_size = 0
	mirror.msaa_3d = Viewport.MSAA_DISABLED
	mirror.mesh_lod_threshold = 6.0
	add_child(mirror)
	mirror_cam = Camera3D.new()
	mirror_cam.cull_mask = LAYER_STATIC | LAYER_MOVING
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = env.sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.fog_enabled = true
	mirror_cam.environment = e
	mirror_cam.far = 170.0
	mirror.add_child(mirror_cam)
	for n: String in ["road", "walk"]:
		(Mats.city(n) as ShaderMaterial).set_shader_parameter("mirror_tex", mirror.get_texture())


func _train() -> void:
	train = Node3D.new()
	for i in 4:
		train.add_child(_slab(Vector3(17.4, 3.0, 2.7), Vector3(i * 18.0, 11.3, -61.5), Color(0.6, 0.64, 0.68), 0.0))
		for s: float in [-1.0, 1.0]:
			train.add_child(_slab(Vector3(15.8, 1.0, 0.02), Vector3(i * 18.0, 11.6, -61.5 + s * 1.36), Color(1, 0.8, 0.55), 1.6))
	train.position.x = 200.0
	add_child(train)


static func _slab(size: Vector3, pos: Vector3, c: Color, glow: float) -> MeshInstance3D:
	var b := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	b.mesh = box
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.35
	m.emission_enabled = glow > 0.0
	m.emission = c
	m.emission_energy_multiplier = glow
	b.material_override = m
	b.position = pos
	return b


func _quality() -> void:
	var q := Settings.quality()
	var v := get_viewport()
	Pace.restart()
	v.mesh_lod_threshold = [4.0, 2.0, 1.0][q]
	v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][q]
	sun.directional_shadow_max_distance = [40.0, 60.0, 130.0][q]
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if q < 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	for m: MeshInstance3D in find_children("detail*", "MeshInstance3D", true, false):
		m.visibility_range_end = [90.0, 170.0, 320.0][q]
	rain.get_child(2).visible = q > 1


## 0 is golden hour, 0.5 is dusk, 1 is rainy night.
func set_weather(w: float) -> void:
	weather = w
	target_weather = w
	_apply()


func turn_weather(w: float, seconds: float) -> void:
	target_weather = w
	weather_speed = absf(w - weather) / maxf(seconds, 0.01)


func _apply() -> void:
	var i := 0 if weather < 0.5 else 1
	var t := clampf((weather - i * 0.5) * 2.0, 0.0, 1.0)
	var a: Dictionary = LOOKS[i]
	var b: Dictionary = LOOKS[i + 1]
	var f := func(k: String) -> Variant: return lerp(a[k], b[k], t)
	var yaw := 203.0
	sun.rotation_degrees = Vector3(f.call("pitch"), yaw, 0)
	sun.light_color = f.call("sun")
	# by full night the sky is too dark to cast shadows, so fade them out and save that whole drawing pass
	sun.shadow_opacity = clampf((0.88 - weather) / 0.15, 0.0, 1.0)
	sun.shadow_enabled = weather < 0.88
	sun.light_energy = f.call("sun_e")
	env.fog_light_color = f.call("fog")
	env.fog_density = f.call("fog_d")
	env.ambient_light_energy = f.call("amb")
	env.ambient_light_color = f.call("fill")
	env.background_energy_multiplier = 1.0
	env.tonemap_exposure = f.call("exp")
	env.adjustment_saturation = f.call("sat")
	env.adjustment_contrast = 1.05
	var e := mirror_cam.environment
	e.fog_light_color = env.fog_light_color
	e.fog_density = env.fog_density
	e.ambient_light_energy = env.ambient_light_energy
	e.ambient_light_color = env.ambient_light_color
	if not is_visible_in_tree():
		return
	RenderingServer.global_shader_parameter_set("night", f.call("night"))
	RenderingServer.global_shader_parameter_set("wetness", f.call("wet"))
	RenderingServer.global_shader_parameter_set("raining", f.call("rain"))
	rain.visible = f.call("rain") > 0.02
	sky.set_shader_parameter("top", f.call("top"))
	sky.set_shader_parameter("horizon", f.call("hor"))
	sky.set_shader_parameter("cloud_lit", f.call("lit"))
	sky.set_shader_parameter("cloud_dark", f.call("dark"))
	sky.set_shader_parameter("cover", f.call("cover"))
	sky.set_shader_parameter("energy", f.call("sky_e"))
	sky.set_shader_parameter("sun_amount", f.call("sun_sky"))
	sky.set_shader_parameter("sun_dir", sun.global_basis.z if is_inside_tree() else Vector3.UP)
	for l in lamps:
		l.light_energy = 2.6 * f.call("night") * power


func _process(delta: float) -> void:
	# values set before the first drawn frame can be lost, so say them again once drawing has started
	if settle > 0:
		settle -= 1
		_apply()
	if absf(weather - target_weather) > 0.0001:
		weather = move_toward(weather, target_weather, weather_speed * delta)
		_apply()
	train.position.x -= 24.0 * delta
	if train.position.x < -560.0:
		train.position.x = 340.0
	if not is_visible_in_tree():
		mirror.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	# it comes out of the towers in the east and ends inside the station hall in the west
	for i in train.get_child_count():
		var x: float = train.position.x + (train.get_child(i) as Node3D).position.x
		(train.get_child(i) as Node3D).visible = x > -215.0 and x < 345.0
	wheel.rotation.x += delta * 0.07
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	rain.global_position = cam.global_position
	lamp_wait -= 1
	if lamp_wait <= 0:
		lamp_wait = 5
		_place_lamps(cam.global_position - cam.global_basis.z * 7.0)
	var q := Settings.quality()
	var on := q > 0 and not mirror_off and is_visible_in_tree() and cam.global_position.y > 0.0 and weather > 0.1
	mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	var k := clampf(weather * 3.0, 0.0, 1.0) if on else 0.0
	for n: String in ["road", "walk"]:
		(Mats.city(n) as ShaderMaterial).set_shader_parameter("mirror", k)
	if on:
		var size := Vector2i(get_viewport().get_visible_rect().size * ([0.3, 0.42, 0.6][q]))
		if mirror.size != size:
			mirror.size = size
		var b := cam.global_basis
		var fl := Vector3(1, -1, 1)
		mirror_cam.global_transform = Transform3D(Basis(b.x * fl, -(b.y * fl), b.z * fl), cam.global_position * fl)
		mirror_cam.fov = cam.fov
		mirror_cam.keep_aspect = cam.keep_aspect


func _place_lamps(p: Vector3) -> void:
	var order: Array = []
	for l in lamp_points:
		var d := l.distance_squared_to(p)
		if d < 1600.0:
			order.append([d, l])
	order.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in lamps.size():
		lamps[i].visible = i < order.size() and weather > 0.15
		if i < order.size():
			lamps[i].global_position = order[i][1]


func wet() -> float:
	return clampf(weather * 1.3 - 0.3, 0.0, 1.0)
