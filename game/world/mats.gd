class_name Mats
## Shared materials, built once. Blocks and vehicles arrive with plain named materials and get these.

const C := "res://assets/city/"
static var cache := {}


static func city(n: String) -> Material:
	if cache.has(n):
		return cache[n]
	var m: ShaderMaterial = ShaderMaterial.new()
	match n:
		"stone", "brick", "metal", "bark", "cloth", "curb", "roof", "grass", "sand", "plank", "slab", "ribs":
			m.shader = preload("res://shaders/facade.gdshader")
			var t: String = {"bark": "metal", "cloth": "metal", "curb": "paving", "roof": "asphalt", "grass": "asphalt", "sand": "asphalt", "plank": "brick", "slab": "asphalt", "ribs": "metal"}.get(n, n)
			m.set_shader_parameter("albedo_tex", load(C + t + ".png"))
			m.set_shader_parameter("normal_tex", load(C + ("stone" if t == "metal" else t) + "_n.png"))
			m.set_shader_parameter("scale", {"stone": 0.25, "brick": 0.5, "metal": 0.5, "curb": 0.45, "bark": 0.8}.get(n, 0.3))
			m.set_shader_parameter("rough", {"metal": 0.42, "stone": 0.82, "cloth": 0.95}.get(n, 0.88))
			m.set_shader_parameter("metallic", 0.55 if n == "metal" else 0.0)
			m.set_shader_parameter("bump", 0.12 if t == "metal" else 1.0)
		"wood", "plaster", "tile":
			m.shader = preload("res://shaders/facade.gdshader")
			m.set_shader_parameter("albedo_tex", load("res://assets/sets/%s.png" % n))
			m.set_shader_parameter("normal_tex", load("res://assets/sets/%s_n.png" % n))
			m.set_shader_parameter("scale", {"wood": 0.7, "tile": 0.45}.get(n, 0.4))
			m.set_shader_parameter("rough", {"wood": 0.55, "tile": 0.45}.get(n, 0.95))
			m.set_shader_parameter("bump", 0.6)
		"glass":
			m.shader = preload("res://shaders/glass.gdshader")
			m.set_shader_parameter("rooms", load(C + "rooms.png"))
		"far":
			m.shader = preload("res://shaders/far.gdshader")
		"front":
			m.shader = preload("res://shaders/front.gdshader")
			m.set_shader_parameter("albedo_tex", load(C + "stone.png"))
			m.set_shader_parameter("normal_tex", load(C + "stone_n.png"))
			m.set_shader_parameter("rooms", load(C + "rooms.png"))
		"pool":
			m.shader = preload("res://shaders/water.gdshader")
			m.set_shader_parameter("noise_tex", load(C + "noise.png"))
			m.set_shader_parameter("tint", Color(0.05, 0.16, 0.2))
			m.set_shader_parameter("size", 3.0)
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


## Vehicle parts in the order of PARTS in tools/vehicles/surface.py: colour, roughness, metal, glow, and how the shader treats it.
## 0 plain, 1 body paint, 2 beacon A, 3 beacon B, 4 brake light, 5 metal, 6 window, 7 lamp cover
const CAR := [
	["paint", Color(1, 1, 1), 0.24, 0.25, 0.0, 1], ["glass", Color(0.075, 0.09, 0.105), 0.05, 0.3, 0.0, 6], ["trim", Color(0.1, 0.104, 0.11), 0.55, 0.0, 0.0, 0],
	["rim", Color(0.66, 0.68, 0.71), 0.28, 0.85, 0.0, 5], ["rubber", Color(0.1, 0.1, 0.104), 0.88, 0.0, 0.0, 0], ["dark", Color(0.045, 0.046, 0.05), 0.85, 0.0, 0.0, 0],
	["plate", Color(0.85, 0.86, 0.84), 0.5, 0.0, 0.0, 0], ["white", Color(0.86, 0.88, 0.9), 0.28, 0.1, 0.0, 5], ["stripe_red", Color(0.8, 0.08, 0.08), 0.3, 0.0, 0.05, 0],
	["stripe_amber", Color(0.95, 0.52, 0.12), 0.32, 0.0, 0.2, 0], ["stripe_silver", Color(0.75, 0.78, 0.8), 0.25, 0.2, 0.16, 0], ["headlight", Color(1, 0.95, 0.86), 0.2, 0.0, 3.4, 0],
	["taillight", Color(1, 0.05, 0.03), 0.3, 0.0, 1.5, 4], ["indicator", Color(1, 0.5, 0.08), 0.3, 0.0, 0.35, 0], ["buswindow", Color(1, 0.8, 0.55), 0.12, 0.0, 0.55, 6],
	["busdest", Color(1, 0.6, 0.15), 0.3, 0.0, 1.5, 0], ["beacon_a", Color(1, 0.08, 0.05), 0.15, 0.0, 0.6, 2], ["beacon_b", Color(0.55, 0.75, 1), 0.15, 0.0, 0.6, 3],
	["lens", Color(0.055, 0.06, 0.068), 0.08, 0.2, 0.0, 7], ["redlens", Color(0.3, 0.012, 0.012), 0.1, 0.0, 0.06, 7], ["chrome", Color(0.62, 0.64, 0.66), 0.22, 0.9, 0.0, 5],
	["gap", Color(0.02, 0.02, 0.022), 0.9, 0.0, 0.0, 0], ["disc", Color(0.42, 0.42, 0.43), 0.45, 0.8, 0.0, 0], ["sign", Color(1, 1, 1), 0.3, 0.0, 1.0, 0],
]


static func car_material(n: String) -> ShaderMaterial:
	var key := "car_" + n
	if not cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/car.gdshader")
		m.set_shader_parameter("noise_tex", load(C + "noise.png"))
		m.set_shader_parameter("shade_tex", load("res://assets/vehicles/%s_shade.png" % n))
		cache[key] = m
	return cache[key]


static func dress(root: Node) -> void:
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			m.set_surface_override_material(i, city(m.mesh.surface_get_material(i).resource_name))


## Joins every part of a vehicle, wheels included, into one mesh with one material.
## The far versions are built in tools/vehicles/lods.py, because the ones Godot makes open cracks between materials.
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
	var shade := PackedFloat32Array()
	var idx := PackedInt32Array()
	var far := {}  # the far versions: error in metres, and triangles
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var wheel := m.name.contains("Wheel")
		var level := int(str(m.name).substr(1, 1)) if m.name.begins_with("L") else 0
		if level > 0 and not far.has(level):
			far[level] = [0.0, PackedInt32Array()]
		var t := m.transform
		for s in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(s)
			var base := v.size()
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var ps: PackedColorArray = a[Mesh.ARRAY_COLOR]
			var us: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
			for i in vs.size():
				var c: Array = CAR[clampi(roundi((ps[i].r * 255.0 - 4.0) / 8.0), 0, CAR.size() - 1)]
				v.append(t * vs[i])
				nr.append(t.basis * ns[i])
				col.append((c[1] as Color).srgb_to_linear())
				uv.append(Vector2(c[2], c[3]))
				uv2.append(Vector2(c[4], c[5]))
				shade.append_array([us[i].x, us[i].y])
				cu.append_array([t.origin.x, t.origin.y, t.origin.z, 1.0 if wheel else 0.0])
			var to := PackedInt32Array()
			for i: int in a[Mesh.ARRAY_INDEX]:
				to.append(base + i)
			if level == 0:
				idx.append_array(to)
			else:
				far[level][0] = us[0].y
				far[level][1].append_array(to)
	root.free()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nr
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_CUSTOM0] = cu
	arr[Mesh.ARRAY_CUSTOM1] = shade
	arr[Mesh.ARRAY_INDEX] = idx
	var lods := {}
	for l: int in far:
		lods[far[l][0]] = far[l][1]
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], lods, (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	am.surface_set_material(0, car_material(n))
	cache[key] = am
	return am


static func vehicle_node(n: String, paint: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = vehicle(n)
	m.layers = City.LAYER_MOVING
	m.visibility_range_end = 230.0
	m.set_instance_shader_parameter("paint", paint)
	return m
