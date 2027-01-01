class_name Portals
extends Node3D
## Underpass mouths at the ends of the streets. Traffic drives in and out of them, so no car ever appears or vanishes in the open.

const DEEP := 6.0


## Where the black back of each underpass stands: point, and the direction from it towards the street.
static func ends() -> Array:
	var out := [[Vector3(0, 0, 88), Vector3(0, 0, -1)]]
	for i in Signals.Z.size():
		var e := end_x(i)
		for s: float in [-1.0, 1.0]:
			out.append([Vector3(s * e, 0, Signals.Z[i]), Vector3(-s, 0, 0)])
	return out


static func end_x(junction: int) -> float:
	return 109.5 if junction == 0 else 73.5


func _ready() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wall := Color(0.42, 0.4, 0.37)
	# header, pillars and a lip over the opening
	_box(st, Vector3(-12.6, 4.9, 0), Vector3(12.6, 6.6, DEEP), wall)
	_box(st, Vector3(-12.6, 0, 0), Vector3(-7.4, 4.9, DEEP), wall)
	_box(st, Vector3(7.4, 0, 0), Vector3(12.6, 4.9, DEEP), wall)
	_box(st, Vector3(-12.6, 6.6, DEEP - 0.5), Vector3(12.6, 7.3, DEEP + 0.15), wall * 0.8)
	_box(st, Vector3(-7.9, 4.55, DEEP - 0.1), Vector3(7.9, 4.95, DEEP + 0.2), Color(0.5, 0.33, 0.1))
	# the road and the dark inside
	_box(st, Vector3(-7.4, 0.0, 0.0), Vector3(7.4, 0.03, DEEP - 0.3), Color(0.03, 0.03, 0.035))
	_box(st, Vector3(-7.4, 0, -0.1), Vector3(7.4, 4.9, 0.0), Color(0.006, 0.006, 0.008))
	var mesh := st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.85
	mesh.surface_set_material(0, m)
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z: float in [1.2, 3.0, 4.8]:
		for s: float in [-1.0, 1.0]:
			_box(st, Vector3(s * 4.0 - 0.9, 4.78, z - 0.08), Vector3(s * 4.0 + 0.9, 4.88, z + 0.08), Color.WHITE)
	var strips := st.commit()
	var g := StandardMaterial3D.new()
	g.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	g.albedo_color = Color(1.9, 1.35, 0.75)
	strips.surface_set_material(0, g)
	var all := ends()
	for pair: Array in [[mesh, City.LAYER_STATIC], [strips, City.LAYER_DETAIL]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = pair[0]
		mm.instance_count = all.size()
		for i in all.size():
			var d: Vector3 = all[i][1]
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), all[i][0]))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.layers = pair[1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	# people and the player's car stop at the mouth, traffic does not
	var body := StaticBody3D.new()
	for e: Array in all:
		var s := CollisionShape3D.new()
		var x := BoxShape3D.new()
		x.size = Vector3(26, 7, 0.4)
		s.shape = x
		s.transform = Transform3D(Basis(Vector3.UP, atan2(e[1].x, e[1].z)), e[0] + e[1] * (DEEP + 0.9) + Vector3(0, 3.5, 0))
		body.add_child(s)
	add_child(body)


static func _box(st: SurfaceTool, lo: Vector3, hi: Vector3, c: Color) -> void:
	var b := BoxMesh.new()
	b.size = hi - lo
	var a := b.get_mesh_arrays()
	var at := (lo + hi) * 0.5
	for i: int in a[Mesh.ARRAY_INDEX]:
		st.set_color(c)
		st.set_normal(a[Mesh.ARRAY_NORMAL][i])
		st.add_vertex(a[Mesh.ARRAY_VERTEX][i] + at)
