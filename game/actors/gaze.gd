class_name Gaze
extends SkeletonModifier3D
## Turns the head and eyes towards a point, on top of whatever clip is playing.

var target := Vector3.ZERO
var looking := false
var yaw := 0.0
var pitch := 0.0
var dart := Vector2.ZERO
var dart_in := 0.0
var head := -1
var neck := -1
var eyes: Array[int] = []


func _process_modification_with_delta(delta: float) -> void:
	var s := get_skeleton()
	if head < 0:
		head = s.find_bone("head")
		neck = s.find_bone("neck")
		eyes = [s.find_bone("eye_L"), s.find_bone("eye_R")]
	dart_in -= delta
	if dart_in < 0.0:
		dart_in = randf_range(0.5, 2.4)
		dart = Vector2(randf_range(-0.07, 0.07), randf_range(-0.03, 0.03))
	var want := Vector2.ZERO
	if looking and head >= 0:
		var l := s.to_local(target) - s.get_bone_global_pose(head).origin
		want = Vector2(atan2(l.x, l.z), atan2(l.y - 0.06, Vector2(l.x, l.z).length()))
		if absf(want.x) > 1.9:
			want = Vector2.ZERO
	yaw = lerpf(yaw, clampf(want.x, -1.1, 1.1), 1.0 - exp(-5.0 * delta))
	pitch = lerpf(pitch, clampf(want.y, -0.5, 0.45), 1.0 - exp(-5.0 * delta))
	if neck >= 0:
		_turn(s, neck, yaw * 0.3, pitch * 0.25)
	if head >= 0:
		_turn(s, head, yaw * 0.45, pitch * 0.45)
	for e in eyes:
		if e >= 0:
			_turn(s, e, clampf(yaw * 0.25 + dart.x, -0.4, 0.4), clampf(pitch * 0.3 + dart.y, -0.25, 0.25))


func _turn(s: Skeleton3D, b: int, y: float, p: float) -> void:
	var g := s.get_bone_global_pose(b)
	g.basis = Basis(Vector3.UP, y) * Basis(Vector3.RIGHT, -p) * g.basis
	s.set_bone_global_pose(b, g)
