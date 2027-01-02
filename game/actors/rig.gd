class_name Rig
extends Node3D
## The camera. It follows a brother or the car, or holds a shot in a scene, and never goes through a wall.

var cam: Camera3D
var fill: OmniLight3D
var fill_power := 0.0
var target: Node3D
var mode := "walk"
var yaw := PI
var pitch := -0.08
var dist := 3.3
var shoulder := 0.42
var shake := 0.0
var idle_look := 0.0
var shape := SphereShape3D.new()
var shot := {}
var drift := 0.0
var free := true
## The move between the brothers: 0 is the normal view, 1 is right behind the head and turned to the side.
var near := 0.0
var near_to := 0.0
var near_speed := 1.0
var near_turn := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_priority = 10
	cam = Camera3D.new()
	cam.far = 950.0
	cam.near = 0.06
	cam.fov = 58.0
	add_child(cam)
	cam.make_current()
	# a soft light that only people and cars catch, so faces never sink into the night
	fill = OmniLight3D.new()
	fill.light_cull_mask = City.LAYER_MOVING
	fill.omni_range = 9.0
	fill.omni_attenuation = 0.7
	fill.light_specular = 0.15
	cam.add_child(fill)
	shape.radius = 0.16


func follow(t: Node3D, m: String, y := NAN) -> void:
	target = t
	mode = m
	shot = {}
	if not is_nan(y):
		yaw = y
		pitch = -0.08 if m == "walk" else -0.16
	_update(1.0)


## Holds on a place. look and pos are world points, or a callable that returns them.
func hold(pos: Variant, look: Variant, fov := 40.0) -> void:
	shot = {"pos": pos, "look": look, "fov": fov}
	drift = 0.0


func bump(k: float) -> void:
	if not Settings.values.reduced_motion:
		shake = maxf(shake, k)


func lean_in() -> void:
	near_to = 1.0
	near_speed = 3.6
	near_turn = 0.0


func hold_close() -> void:
	near = 1.0
	near_to = 1.0
	near_turn = 1.15


func pull_back() -> void:
	near_to = 0.0
	near_speed = 1.15


func forward() -> Vector3:
	return Vector3(sin(yaw), 0, cos(yaw))


func _process(delta: float) -> void:
	_update(delta)
	var close := not shot.is_empty() and float(shot.fov) < 39.0
	fill.position = Vector3(-1.1, 0.9, -0.2) if close else Vector3(-1.5, 2.2, 0.5)
	fill.light_color = Color(1.0, 0.86, 0.7) if close else Color(0.78, 0.84, 1.0)
	fill.light_energy = fill_power * (1.25 if close else 0.8)


func _update(delta: float) -> void:
	var turn := Controls.take_look(delta) if is_inside_tree() else Vector2.ZERO
	shake = move_toward(shake, 0.0, delta * 1.4)
	near = move_toward(near, near_to, delta * near_speed)
	if not shot.is_empty():
		drift += delta
		var p: Vector3 = shot.pos.call() if shot.pos is Callable else shot.pos
		var l: Vector3 = shot.look.call() if shot.look is Callable else shot.look
		cam.fov = shot.fov
		var side := (l - p).cross(Vector3.UP).normalized()
		cam.global_position = p + side * (0.0 if Settings.values.reduced_motion else sin(drift * 0.35) * 0.05 * (l - p).length() * 0.35)
		cam.look_at(l)
		return
	if target == null or not free:
		return
	var at := target.get_global_transform_interpolated().origin if target.is_inside_tree() else target.position
	if turn.length() > 0.0005:
		idle_look = 1.6
	idle_look -= delta
	yaw -= turn.x
	pitch = clampf(pitch - turn.y, -1.1, 0.65)
	var d := dist
	var pivot := at + Vector3(0, 1.52, 0)
	var side := shoulder
	var fov := 58.0
	if mode == "car":
		var car: Car = target
		if idle_look < 0.0:
			yaw = lerp_angle(yaw, car.yaw, 1.0 - exp(-delta * 3.4))
			pitch = lerpf(pitch, -0.17, 1.0 - exp(-delta * 2.0))
		d = 6.6 + absf(car.speed) * 0.045
		pivot = at + Vector3(0, 1.75, 0)
		side = 0.0
		fov = 62.0 + (0.0 if Settings.values.reduced_motion else absf(car.speed) * 0.42)
	else:
		var a := target as Actor
		if a and a.wish_sprint and a.shown > 4.4 and not Settings.values.reduced_motion:
			fov = 64.0
			d += 0.35
		if a and a.wish.length() > 0.2 and idle_look < 0.0 and Controls.device != "keys":
			yaw = lerp_angle(yaw, a.yaw, (1.0 - exp(-delta * 0.9)) * clampf(1.0 - a.wish.normalized().dot(-forward()), 0.0, 1.0))
	var e := near * near * (3.0 - 2.0 * near)
	d *= lerpf(1.0, 0.42, e)
	fov *= lerpf(1.0, 0.8, e)
	var b := Basis.from_euler(Vector3(pitch, yaw + PI + near_turn * e, 0))
	var from := pivot
	if side != 0.0:
		from = pivot + b.x * side * _clear(pivot, b.x * side, 0.0)
	var back := b.z * d
	var k := _clear(from, back)
	cam.global_basis = b
	cam.global_position = from + back * k
	# with its back to a wall the camera rises over the shoulder, instead of ending up inside the body
	if mode == "walk" and k * d < 0.95 and near <= 0.0:
		var up := Vector3.UP * (0.95 - k * d) * 0.7
		cam.global_position += up * _clear(cam.global_position, up, 0.0)
	cam.fov = lerpf(cam.fov, fov, 1.0 - exp(-delta * (4.0 if near <= 0.0 else 14.0)))
	if shake > 0.0:
		cam.h_offset = randf_range(-1, 1) * shake * 0.06
		cam.v_offset = randf_range(-1, 1) * shake * 0.06
	else:
		cam.h_offset = 0.0
		cam.v_offset = 0.0


## Turns to the side with the most room, so that a scene does not start with a wall in the lens.
func settle() -> void:
	if mode != "walk" or target == null:
		return
	var at := target.global_position + Vector3(0, 1.52, 0)
	var start := yaw
	var best := -1.0
	for a: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
		var back := Vector3(-sin(start + a), 0.1, -cos(start + a)) * dist
		var k := _clear(at, back)
		if k > best + 0.12:
			best = k
			yaw = start + a
		if best > 0.7:
			break
	_update(0.0)


## How far along a path the camera can move before it touches a wall, 0 to 1.
func _clear(from: Vector3, motion: Vector3, least := 0.03) -> float:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis(), from)
	q.motion = motion
	q.collision_mask = 1
	return maxf(get_world_3d().direct_space_state.cast_motion(q)[0], least)
