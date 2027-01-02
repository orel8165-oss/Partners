class_name Guard
extends RefCounted
## Somebody, or a camera, that looks for the brothers. The floor shows how far it sees.

const REACH := 8.0
const WIDE := deg_to_rad(34.0)
var s: Story
var body: Actor          ## null for a camera
var eye: Node3D
var stops: Array = []
var i := 0
var wait := 0.0
var cone: MeshInstance3D
var yaw0 := 0.0
var sweep := 0.0
var clock := 0.0
var path := PackedVector3Array()
var lure := Vector3.INF
var lure_t := 0.0
var reach := REACH


static func make(story: Story, d: Dictionary, n: int) -> Guard:
	var g := Guard.new()
	g.s = story
	g.reach = d.get("reach", REACH) * pow(0.78, mini(story.tries, 5))
	for m: String in d.stops:
		g.stops.append(story.spot(m))
	if d.get("eye", false):
		g.eye = Node3D.new()
		var b := MeshInstance3D.new()
		var x := SphereMesh.new()
		x.radius = 0.13
		x.height = 0.26
		x.radial_segments = 12
		x.rings = 6
		b.mesh = x
		b.material_override = Story.glow(Color("35d08a"), 1.6)
		b.position.y = 2.6
		g.eye.add_child(b)
		story.add_child(g.eye)
		g.eye.global_position = g.stops[0].at
		g.yaw0 = g.stops[0].yaw
		g.sweep = deg_to_rad(d.get("sweep", 50.0))
		g.clock = n * 1.7
	else:
		g.body = story.extra(d.get("who", "guard"), n)
		story.stage(g.body, g.stops[0].at, g.stops[0].yaw, story.scene.place)
	g.cone = MeshInstance3D.new()
	var v := PackedVector3Array([Vector3.ZERO])
	for k in 13:
		var t := lerpf(-WIDE, WIDE, k / 12.0)
		v.append(Vector3(sin(t), 0, cos(t)) * g.reach)
	var ix := PackedInt32Array()
	for k in range(1, 13):
		ix.append_array([0, k, k + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	g.cone.mesh = mesh
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.2, 0.9, 0.55, 0.13) if g.eye else Color(1.0, 0.7, 0.3, 0.13)
	g.cone.material_override = m
	g.cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.cone.position.y = 0.05
	g.at().add_child(g.cone)
	return g


func at() -> Node3D:
	return eye if eye else body


func calm() -> bool:
	return lure == Vector3.INF


func tick(delta: float) -> void:
	clock += delta
	if eye:
		eye.rotation.y = yaw0 + sin(clock * 0.7) * sweep
		return
	if lure != Vector3.INF:
		lure_t -= delta
		if lure_t < 0.0:
			lure = Vector3.INF
			path.clear()
	var goal: Vector3 = lure if lure != Vector3.INF else stops[i].at
	var p := body.global_position
	if Vector2(p.x - goal.x, p.z - goal.z).length() < 0.55:
		body.wish = Vector3.ZERO
		path.clear()
		if lure != Vector3.INF:
			return
		if wait <= 0.0:
			body.turn_to = stops[i].yaw
		wait += delta
		if wait > 2.2 and stops.size() > 1:
			wait = 0.0
			i = (i + 1) % stops.size()
		elif stops.size() == 1:
			body.turn_to = stops[0].yaw + sin(clock * 0.6) * 0.7
		return
	if path.is_empty():
		path = s.way(p, goal)
	s.step_along(body, path, 0.8)


## 0 when it does not see the person, and more the closer they stand.
func sees(a: Actor) -> float:
	var n := at()
	if not n.is_visible_in_tree():
		return 0.0
	var d := a.global_position - n.global_position
	d.y = 0.0
	var far := d.length()
	if far > reach:
		return 0.0
	var f := n.global_basis.z
	var inside := absf(Vector2(f.x, f.z).angle_to(Vector2(d.x, d.z))) < WIDE
	var heard := a.shown > 3.0 and far < 4.2 and not eye
	if not inside and not heard:
		return 0.0
	var q := PhysicsRayQueryParameters3D.create(n.global_position + Vector3(0, 1.55, 0), a.global_position + Vector3(0, 1.1, 0), 1)
	if not a.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		return 0.0
	return remap(far, 0.0, reach, 3.2, 0.9)
