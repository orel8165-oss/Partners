class_name Vault
extends Node3D
## The signal vault under the crossing. Only drawn while Noah is on screen.

const AT := Vector3(400, 0, 0)
var env := Environment.new()
var data: Dictionary
var lamps: Array[OmniLight3D] = []
var moth: Node3D
var torch: SpotLight3D
var bulbs: Array[MeshInstance3D] = []
var fuse_lights: Array[OmniLight3D] = []
var power := 0.0
var power_to := 0.0
var clock := 0.0
var sense := 0.0
var cable: ShaderMaterial


func _ready() -> void:
	position = AT
	data = JSON.parse_string(FileAccess.get_file_as_string(City.A + "vault.json"))
	var r: Node3D = load(City.A + "vault.glb").instantiate()
	add_child(r)
	Mats.dress(r)
	for m: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
		m.layers = City.LAYER_STATIC
		if m.name.begins_with("lamps") or m.name.begins_with("wires"):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if m.name.begins_with("wires"):
			cable = ShaderMaterial.new()
			cable.shader = preload("res://shaders/cable.gdshader")
			for i in m.mesh.get_surface_count():
				m.set_surface_override_material(i, cable)
	var body := StaticBody3D.new()
	var boxes: Array = data.solid.duplicate()
	boxes.append([[-8, -1, -28], [8, 0, 4]])
	boxes.append([[-8, 4, -28], [8, 5, -13.8]])
	boxes.append([[-2, 2.8, -14], [2, 3.8, 4]])
	for b: Array in boxes:
		var s := CollisionShape3D.new()
		var x := BoxShape3D.new()
		var lo := Vector3(b[0][0], b[0][1], b[0][2])
		var hi := Vector3(b[1][0], b[1][1], b[1][2])
		x.size = (hi - lo).max(Vector3.ONE * 0.05)
		s.shape = x
		s.position = (lo + hi) * 0.5
		body.add_child(s)
	add_child(body)
	for l: Array in data.lamps:
		var o := OmniLight3D.new()
		o.position = Vector3(l[0], l[1] - 0.25, l[2])
		o.omni_range = 9.5
		o.omni_attenuation = 1.1
		o.light_color = Color(1, 0.95, 0.86)
		add_child(o)
		lamps.append(o)
	for f: Array in data.fuses:
		var o := OmniLight3D.new()
		o.position = Vector3(f[0], f[1], f[2])
		o.omni_range = 2.6
		o.light_color = Color(1.0, 0.45, 0.15)
		o.light_energy = 0.7
		add_child(o)
		fuse_lights.append(o)
	for b: Array in data.bulbs:
		var m := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.075
		s.height = 0.15
		s.radial_segments = 16
		s.rings = 8
		m.mesh = s
		m.position = Vector3(b[0], b[1], b[2])
		m.material_override = StandardMaterial3D.new()
		m.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		bulbs.append(m)
	_moth()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.3, 0.42, 0.62)
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.5
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.fog_enabled = true
	env.fog_light_color = Color(0.05, 0.08, 0.12)
	env.fog_density = 0.012
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.25
	env.adjustment_contrast = 1.05
	set_power(0.0, true)


## Noah's small drone. It hovers by his shoulder and carries the light.
func _moth() -> void:
	moth = Node3D.new()
	moth.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var shell := StandardMaterial3D.new()
	shell.albedo_color = Color(0.83, 0.84, 0.82)
	shell.roughness = 0.35
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.06, 0.07, 0.08)
	dark.roughness = 0.3
	var eye := StandardMaterial3D.new()
	eye.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	eye.albedo_color = Color(3, 2.7, 2.2)
	for p: Array in [[Vector3(0.1, 0.055, 0.15), Vector3.ZERO, shell], [Vector3(0.07, 0.03, 0.05), Vector3(0, 0.0, 0.085), dark], [Vector3(0.026, 0.026, 0.01), Vector3(0, 0, 0.112), eye],
			[Vector3(0.2, 0.008, 0.07), Vector3(0.12, 0.03, 0.02), dark], [Vector3(0.2, 0.008, 0.07), Vector3(-0.12, 0.03, 0.02), dark]]:
		var m := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.5
		s.height = 1.0
		s.radial_segments = 20
		s.rings = 10
		m.mesh = s
		m.scale = p[0]
		m.position = p[1]
		m.material_override = p[2]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		moth.add_child(m)
	torch = SpotLight3D.new()
	torch.rotation_degrees.y = 180
	torch.position.z = 0.13
	torch.spot_range = 15.0
	torch.spot_angle = 38.0
	torch.spot_angle_attenuation = 0.9
	torch.light_color = Color(1, 0.95, 0.85)
	torch.light_energy = 5.0
	torch.shadow_enabled = true
	moth.add_child(torch)
	add_child(moth)


func enter() -> void:
	for p: Array in [["night", 1.0], ["wetness", 0.55], ["raining", 0.0]]:
		RenderingServer.global_shader_parameter_set(p[0], p[1])


func set_power(v: float, now := false) -> void:
	power_to = v
	if now:
		power = v


func set_fuse(i: int, done: bool) -> void:
	fuse_lights[i].light_color = Color(0.55, 0.8, 1.0) if done else Color(1.0, 0.45, 0.15)


## 0 dark, 1 stop, 2 go
func set_bulb(i: int, s: int) -> void:
	var c: Color = [Color(0.03, 0.03, 0.035), Color(3.0, 0.5, 0.22), Color(0.2, 3.0, 1.0)][s]
	(bulbs[i].material_override as StandardMaterial3D).albedo_color = c


func fuse_at(i: int) -> Vector3:
	return AT + Vector3(data.fuses[i][0], data.fuses[i][1], data.fuses[i][2])


func fly(noah: Actor, look: Vector3, delta: float) -> void:
	clock += delta
	var at := noah.get_global_transform_interpolated().origin - AT
	var f := noah.facing()
	var side := Vector3(-f.z, 0, f.x)
	var want := at + Vector3(0, 1.78 + sin(clock * 1.9) * 0.03, 0) + side * 0.42 + f * 0.25
	moth.position = moth.position.lerp(want, 1.0 - exp(-delta * 4.0)) if moth.position.distance_to(want) < 6.0 else want
	var d := (look - AT - moth.position)
	if d.length() > 0.2:
		var b := Basis.looking_at(-d.normalized())
		moth.basis = Basis(moth.basis.get_rotation_quaternion().slerp(b.get_rotation_quaternion(), 1.0 - exp(-delta * 5.0)))


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		power = power_to
		return
	power = move_toward(power, power_to, delta * 0.5)
	var flick := 1.0 if power in [0.0, 1.0] else (1.0 if fmod(clock * 11.0, 1.0) > 0.45 else 0.25)
	for i in lamps.size():
		lamps[i].light_energy = 2.3 * power * flick + (0.28 if i % 2 == 0 else 0.0) * (1.0 - power)
		lamps[i].light_color = Color(1, 0.95, 0.86).lerp(Color(1.0, 0.3, 0.12), 1.0 - power)
	torch.light_energy = lerpf(5.0, 1.6, power)
	env.ambient_light_energy = lerpf(0.14, 0.4, power)
	(Mats.city("lamp") as StandardMaterial3D).albedo_color = Color(1, 1, 1) * (0.06 + 2.6 * power * flick)
	(Mats.city("screen") as StandardMaterial3D).albedo_color = Color(1, 1, 1) * (0.02 + 1.1 * power * flick)
	cable.set_shader_parameter("pulse", lerpf(0.25, 1.0, maxf(sense, power)))
