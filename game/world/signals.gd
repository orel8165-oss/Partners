class_name Signals
extends Node3D
## Traffic signals at the seven junctions. A disc means go and a bar means stop, so colour is never the only clue.

enum {OFF, STOP, GO}
const Z := [0.0, -115.0, -230.0, -345.0, -460.0, -575.0, -690.0]
var state := [GO, GO, GO, GO, GO, GO, GO]
var mats: Array = []


func _ready() -> void:
	var list: Array = []
	for i in Z.size():
		for dir: float in [-1.0, 1.0]:
			list.append([i, Transform3D(Basis(Vector3.UP, 0.0 if dir < 0.0 else PI), City.at(-dir * 7.6, Z[i] + dir * 8.4, 0.15))])
	var by := build(self, list)
	for i in Z.size():
		mats.append(by[i])
	show_state()


## Puts up masts. Each entry is a junction and a place: the mast stands on the far corner and faces the traffic coming towards it.
## Returns the material of the lights of each junction.
static func build(to: Node3D, list: Array) -> Dictionary:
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
	mm.instance_count = list.size()
	var lens := ArrayMesh.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x: float in [-5.4, -2.2]:
		var q := QuadMesh.new()
		q.size = Vector2(0.44, 1.14)
		st.append_from(q, 0, Transform3D(Basis(), Vector3(x, 5.35, 0.145)))
	st.commit(lens)
	var out := {}
	for i in list.size():
		var key: Variant = list[i][0]
		if not out.has(key):
			var mat := ShaderMaterial.new()
			mat.shader = preload("res://shaders/signal.gdshader")
			out[key] = mat
		mm.set_instance_transform(i, list[i][1])
		var l := MeshInstance3D.new()
		l.mesh = lens
		l.material_override = out[key]
		l.transform = list[i][1]
		l.layers = City.LAYER_STATIC
		l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		l.visibility_range_end = 260.0
		to.add_child(l)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.layers = City.LAYER_STATIC
	to.add_child(mi)
	return out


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
