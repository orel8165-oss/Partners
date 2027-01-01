class_name Signals
extends Node3D
## Traffic signals at the seven junctions. A disc means go and a bar means stop, so colour is never the only clue.

enum {OFF, STOP, GO}
const Z := [0.0, -115.0, -230.0, -345.0, -460.0, -575.0, -690.0]
var state := [GO, GO, GO, GO, GO, GO, GO]
var mats: Array = []


func _ready() -> void:
	var pole := ArrayMesh.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b: Array in [[Vector3(0.16, 5.9, 0.16), Vector3(0, 2.95, 0)], [Vector3(6.2, 0.13, 0.13), Vector3(-3.0, 5.75, 0)], [Vector3(0.5, 1.25, 0.28), Vector3(-5.4, 5.35, 0)],
			[Vector3(0.5, 1.25, 0.28), Vector3(-2.2, 5.35, 0)], [Vector3(0.4, 0.5, 0.4), Vector3(0, 0.25, 0)]]:
		var m := BoxMesh.new()
		m.size = b[0]
		st.append_from(m, 0, Transform3D(Basis(), b[1]))
	st.commit(pole)
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.13, 0.14, 0.15)
	metal.metallic = 0.4
	metal.roughness = 0.45
	pole.surface_set_material(0, metal)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = pole
	mm.instance_count = Z.size() * 2
	var lens := ArrayMesh.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x: float in [-5.4, -2.2]:
		var q := QuadMesh.new()
		q.size = Vector2(0.44, 1.14)
		st.append_from(q, 0, Transform3D(Basis(), Vector3(x, 5.35, 0.145)))
	st.commit(lens)
	for i in Z.size():
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/signal.gdshader")
		mats.append(mat)
		for s in 2:
			# the mast stands on the far corner and faces the traffic coming towards it
			var dir := -1.0 if s == 0 else 1.0
			var t := Transform3D(Basis(Vector3.UP, 0.0 if s == 0 else PI), City.at(-dir * 7.6, Z[i] + dir * 8.4, 0.15))
			mm.set_instance_transform(i * 2 + s, t)
			var l := MeshInstance3D.new()
			l.mesh = lens
			l.material_override = mat
			l.transform = t
			l.layers = City.LAYER_STATIC
			l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			l.visibility_range_end = 260.0
			add_child(l)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.layers = City.LAYER_STATIC
	add_child(mi)
	show_state()


func put(i: int, s: int) -> void:
	state[i] = s
	show_state()


func all(s: int) -> void:
	for i in state.size():
		state[i] = s
	show_state()


func show_state() -> void:
	for i in mats.size():
		(mats[i] as ShaderMaterial).set_shader_parameter("state", float(state[i]))
