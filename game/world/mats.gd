class_name Mats
## Shared materials, built once. Blocks and vehicles arrive with plain named materials and get these.

const C := "res://assets/city/"
static var cache := {}


static func city(n: String) -> Material:
	if cache.has(n):
		return cache[n]
	var m: ShaderMaterial = ShaderMaterial.new()
	match n:
		"stone", "brick", "metal", "bark", "cloth", "curb", "roof":
			m.shader = preload("res://shaders/facade.gdshader")
			var t: String = {"bark": "metal", "cloth": "metal", "curb": "paving", "roof": "asphalt"}.get(n, n)
			m.set_shader_parameter("albedo_tex", load(C + t + ".png"))
			m.set_shader_parameter("normal_tex", load(C + ("stone" if t == "metal" else t) + "_n.png"))
			m.set_shader_parameter("scale", {"stone": 0.25, "brick": 0.5, "metal": 0.5, "curb": 0.45, "bark": 0.8}.get(n, 0.3))
			m.set_shader_parameter("rough", {"metal": 0.42, "stone": 0.82, "cloth": 0.95}.get(n, 0.88))
			m.set_shader_parameter("metallic", 0.55 if n == "metal" else 0.0)
			m.set_shader_parameter("bump", 0.12 if t == "metal" else 1.0)
		"glass":
			m.shader = preload("res://shaders/glass.gdshader")
			m.set_shader_parameter("rooms", load(C + "rooms.png"))
		"far":
			m.shader = preload("res://shaders/far.gdshader")
		"road", "walk":
			m.shader = preload("res://shaders/road.gdshader")
			var t := "asphalt" if n == "road" else "paving"
			m.set_shader_parameter("albedo_tex", load(C + t + ".png"))
			m.set_shader_parameter("normal_tex", load(C + t + "_n.png"))
			m.set_shader_parameter("noise_tex", load(C + "noise.png"))
			m.set_shader_parameter("paving", n == "walk")
		"sign":
			m.shader = preload("res://shaders/sign.gdshader")
			m.set_shader_parameter("tex", load(C + "signs.png"))
		"glow":
			m.shader = preload("res://shaders/glow.gdshader")
		"leaf":
			m.shader = preload("res://shaders/leaf.gdshader")
		"lamp", "led", "screen":
			var u := StandardMaterial3D.new()
			u.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			u.vertex_color_use_as_albedo = true
			u.albedo_color = Color(1.6, 1.6, 1.6) if n == "led" else Color(0.05, 0.05, 0.05)
			cache[n] = u
			return u
		_:
			return city("glass")
	cache[n] = m
	return m


## Vehicle parts: colour, roughness, metal, glow, part number for the shader.
const CAR := {
	"paint": [Color(1, 1, 1), 0.25, 0.3, 0.0, 1], "glass": [Color(0.1, 0.12, 0.14), 0.06, 0.5, 0.0, 5], "trim": [Color(0.13, 0.135, 0.14), 0.55, 0.0, 0.0, 0],
	"rim": [Color(0.72, 0.74, 0.77), 0.3, 0.9, 0.0, 5], "rubber": [Color(0.12, 0.12, 0.125), 0.9, 0.0, 0.0, 0], "dark": [Color(0.08, 0.08, 0.085), 0.8, 0.0, 0.0, 0],
	"plate": [Color(0.85, 0.86, 0.84), 0.55, 0.0, 0.0, 0], "white": [Color(0.86, 0.88, 0.9), 0.3, 0.1, 0.0, 0], "stripe_red": [Color(0.82, 0.1, 0.1), 0.35, 0.0, 0.05, 0],
	"stripe_amber": [Color(0.95, 0.55, 0.14), 0.35, 0.0, 0.25, 0], "stripe_silver": [Color(0.75, 0.78, 0.8), 0.25, 0.2, 0.2, 0], "headlight": [Color(1, 0.94, 0.82), 0.2, 0.0, 3.4, 0],
	"taillight": [Color(1, 0.05, 0.03), 0.3, 0.0, 1.3, 4], "indicator": [Color(1, 0.5, 0.08), 0.3, 0.0, 0.5, 0], "buswindow": [Color(1, 0.8, 0.55), 0.2, 0.0, 0.8, 0],
	"busdest": [Color(1, 0.6, 0.15), 0.3, 0.0, 1.5, 0], "beacon_a": [Color(1, 0.08, 0.05), 0.2, 0.0, 0.6, 2], "beacon_b": [Color(0.55, 0.75, 1), 0.2, 0.0, 0.6, 3],
}


static func car_material() -> ShaderMaterial:
	if not cache.has("car"):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/car.gdshader")
		m.set_shader_parameter("noise_tex", load(C + "noise.png"))
		cache["car"] = m
	return cache["car"]


static func dress(root: Node) -> void:
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			m.set_surface_override_material(i, city(m.mesh.surface_get_material(i).resource_name))


## Joins every part of a vehicle, wheels included, into one mesh with one material.
static func vehicle(n: String) -> ArrayMesh:
	var key := "mesh_" + n
	if cache.has(key):
		return cache[key]
	var root: Node3D = load("res://assets/vehicles/%s.glb" % n).instantiate()
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var col := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var cu := PackedFloat32Array()
	var idx := PackedInt32Array()
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var wheel := m.name.begins_with("Wheel")
		var t := m.transform
		for s in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(s)
			var c: Array = CAR.get(m.mesh.surface_get_material(s).resource_name.get_slice(".", 0), CAR.trim)
			var base := v.size()
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			for i in vs.size():
				v.append(t * vs[i])
				nr.append(t.basis * ns[i])
				col.append((c[0] as Color).srgb_to_linear())
				uv.append(Vector2(c[1], c[2]))
				uv2.append(Vector2(c[3], c[4]))
				cu.append_array([t.origin.x, t.origin.y, t.origin.z, 1.0 if wheel else 0.0])
			for i: int in a[Mesh.ARRAY_INDEX]:
				idx.append(base + i)
	root.free()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nr
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_CUSTOM0] = cu
	arr[Mesh.ARRAY_INDEX] = idx
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, null, "", Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	im.generate_lods(50.0, 25.0, [])
	var am := im.get_mesh()
	am.surface_set_material(0, car_material())
	cache[key] = am
	return am


static func vehicle_node(n: String, paint: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = vehicle(n)
	m.layers = City.LAYER_MOVING
	m.visibility_range_end = 230.0
	m.set_instance_shader_parameter("paint", paint)
	return m
