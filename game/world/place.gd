class_name Place
extends Node3D
## An indoor place (or a small open one) of the story, built by tools/city/sets.py. Only the one on screen is drawn or moves.

const A := "res://assets/sets/"
const LIGHT := 2.7
const FILL := 3.2
var id := ""
var data: Dictionary
var env: Environment
var sky := -1.0
var lights: Array[OmniLight3D] = []
var extra := {}          ## things the story puts here, by name
var dimmed := 1.0


static func make(n: String, at: Vector3) -> Place:
	var p := Place.new()
	p.id = n
	p.name = "place_" + n
	p.position = at
	return p


func _ready() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string(A + id + ".json"))
	var r: Node3D = load(A + id + ".glb").instantiate()
	add_child(r)
	Mats.dress(r)
	for m: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
		m.layers = City.LAYER_STATIC
		m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		if m.name.begins_with("far"):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var body := StaticBody3D.new()
	for b: Array in data.solid:
		add_box(body, Vector3(b[0][0], b[0][1], b[0][2]), Vector3(b[1][0], b[1][1], b[1][2]))
	add_child(body)
	for l: Array in data.lights:
		var o := OmniLight3D.new()
		o.position = Vector3(l[0], l[1], l[2])
		o.light_color = Color(l[3], l[4], l[5])
		o.light_energy = l[6] * LIGHT
		o.omni_range = l[7]
		o.omni_attenuation = 1.15
		o.light_specular = 0.35
		o.shadow_enabled = l[8] > 0
		o.shadow_blur = 1.6
		o.set_meta("e", l[6] * LIGHT)
		add_child(o)
		lights.append(o)
	var e: Dictionary = data.env
	sky = e.sky
	env = Environment.new()
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = e.exp
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(e.amb as String)
	# the darkest rooms get more, because a phone is played in daylight too
	var fill: float = e.amb_e * FILL * (1.75 if e.exp > 1.55 and sky < 0.0 else 1.0)
	env.ambient_light_energy = fill
	env.set_meta("amb_e", fill)
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.2
	env.adjustment_contrast = 1.05
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(e.bg as String)
	if sky >= 0.0:
		_open_sky(sky)
	if e.fog > 0.0:
		env.fog_enabled = true
		env.fog_light_color = Color(e.amb as String) * 0.32 if sky < 0.0 else env.sky.sky_material.sky_horizon_color * 0.55
		env.fog_density = e.fog


## A dusk or night sky of its own, so the city can sleep while an open place is on screen.
func _open_sky(w: float) -> void:
	var m := ProceduralSkyMaterial.new()
	m.sky_top_color = Color(0.09, 0.14, 0.32).lerp(Color(0.02, 0.03, 0.07), w)
	m.sky_horizon_color = Color(0.72, 0.42, 0.36).lerp(Color(0.13, 0.13, 0.24), w)
	m.ground_bottom_color = m.sky_horizon_color * 0.35
	m.ground_horizon_color = m.sky_horizon_color
	m.sky_curve = 0.12
	m.sun_angle_max = 8.0
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = m
	env.sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.sky.process_mode = Sky.PROCESS_MODE_QUALITY
	var d := DirectionalLight3D.new()
	d.rotation_degrees = Vector3(-24 - 20 * w, 38, 0)
	d.light_color = Color(1.0, 0.72, 0.55).lerp(Color(0.5, 0.62, 1.0), w)
	d.light_energy = lerpf(1.3, 1.1, w)
	d.light_specular = 0.3
	d.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(d)


static func add_box(body: Node, lo: Vector3, hi: Vector3) -> CollisionShape3D:
	var s := CollisionShape3D.new()
	var x := BoxShape3D.new()
	x.size = (hi - lo).max(Vector3.ONE * 0.05)
	s.shape = x
	s.position = (lo + hi) * 0.5
	body.add_child(s)
	return s


func enter() -> void:
	for p: Array in [["night", 1.0], ["wetness", data.env.wet], ["raining", 0.0]]:
		RenderingServer.global_shader_parameter_set(p[0], p[1])


## 1 is the normal light of the room, 0 is a power cut.
func dim(k: float) -> void:
	dimmed = k
	for l in lights:
		l.light_energy = float(l.get_meta("e")) * lerpf(0.13, 1.0, k)
	env.ambient_light_energy = float(env.get_meta("amb_e")) * lerpf(0.55, 1.0, k)


func at(n: String) -> Vector3:
	var m: Array = data.marks[n]
	return position + Vector3(m[0], m[1], m[2])


func yaw(n: String) -> float:
	return data.marks[n][3]
