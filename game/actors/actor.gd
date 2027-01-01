class_name Actor
extends CharacterBody3D
## A person: walking, clips, gaze, blinking and lips. The model and the node both face +Z.

## walk speed, run speed, and the ground speed each clip was made for
const PACE := {
	"ethan": [1.5, 3.9, 1.12, 3.08], "noah": [1.5, 4.3, 1.09, 3.54], "luis": [1.0, 3.5, 0.94, 3.5], "teen": [1.1, 3.3, 0.86, 3.27],
	"walker_a": [1.0, 3.2, 0.9, 3.0], "walker_b": [1.0, 3.2, 0.95, 3.0], "walker_c": [1.0, 3.2, 0.95, 3.0], "walker_d": [1.0, 3.2, 1.0, 3.2],
}
const SHAPES := ["open", "wide", "round", "closed", "smile", "sad", "blink", "squint", "brow_up", "brow_down", "worry"]

var id := ""
var model: Node3D
var anim: AnimationPlayer
var skeleton: Skeleton3D
var gaze: Gaze
var face: MeshInstance3D
var shape_ix := {}
var weights := {}
var clip := ""
var held_clip := ""
var held_loop := true
var wish := Vector3.ZERO
var wish_run := false
var wish_sprint := false
var yaw := 0.0
var turn_to := NAN
var blink_in := 2.0
var blink_t := 1.0
var track: Array = []
var track_t := 0.0
var track_len := 0.0
var mood := {}
var step_phase := 0.0
var wet_ground := 0.0
var solid := true
var down := false
var down_t := 0.0


static func make(who: String, lod := 1.0) -> Actor:
	var a := Actor.new()
	a.id = who
	a.name = who
	a.model = load("res://assets/characters/%s.glb" % who).instantiate()
	a.add_child(a.model)
	a.anim = a.model.find_child("AnimationPlayer")
	a.skeleton = a.model.find_children("*", "Skeleton3D", true, false)[0]
	a.gaze = Gaze.new()
	a.skeleton.add_child(a.gaze)
	for m: MeshInstance3D in a.model.find_children("*", "MeshInstance3D", true, false):
		m.layers = City.LAYER_MOVING
		m.lod_bias = lod
		if m.get_blend_shape_count() > 0:
			a.face = m
			for s: String in SHAPES:
				a.shape_ix[s] = m.find_blend_shape_by_name(s)
				a.weights[s] = 0.0
	var c := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.27
	cap.height = 1.72
	c.shape = cap
	c.position.y = 0.87
	a.add_child(c)
	a.collision_layer = 2
	a.collision_mask = 1 | 4
	a.floor_snap_length = 0.35
	a.floor_max_angle = deg_to_rad(50)
	a.play("idle")
	return a


func put(p: Vector3, y: float) -> void:
	position = p
	yaw = y
	rotation.y = y
	velocity = Vector3.ZERO
	wish = Vector3.ZERO
	turn_to = NAN
	if down:
		down = false
		model.transform = Transform3D.IDENTITY
	reset_physics_interpolation()


func play(n: String, blend := 0.28, speed := 1.0) -> void:
	if clip != n:
		clip = n
		anim.play(n, blend, speed)
	else:
		anim.speed_scale = 1.0
		anim.play(n, -1, speed)


## Holds a clip until act("") or the person is told to walk.
func act(n: String) -> void:
	held_clip = n
	if n != "":
		play(n)


## A light knock: a step back in the direction of the push.
func shove(push: Vector3) -> void:
	velocity = push * 4.2
	held_clip = ""


## Thrown to the ground by a car. Only put() stands the person up again.
func knock(push: Vector3, speed: float) -> void:
	down = true
	down_t = 0.0
	yaw = atan2(-push.x, -push.z)
	rotation.y = yaw
	wish = Vector3.ZERO
	held_clip = "fall"
	velocity = push * clampf(speed * 0.75, 2.5, 6.5) + Vector3(0, clampf(speed * 0.3, 1.0, 2.6), 0)
	if anim.has_animation("fall"):
		play("fall", 0.08)


func _lie(delta: float) -> void:
	down_t += delta
	velocity = Vector3(move_toward(velocity.x, 0.0, delta * 7.0 * absf(velocity.normalized().x)), velocity.y - 14.0 * delta, move_toward(velocity.z, 0.0, delta * 7.0 * absf(velocity.normalized().z)))
	if is_on_floor() and velocity.y < 0.0:
		velocity.y = -0.5
	move_and_slide()
	if not anim.has_animation("fall"):
		var k := 1.0 - pow(1.0 - clampf(down_t / 0.55, 0.0, 1.0), 2.0)
		model.rotation.x = -PI * 0.5 * k
		model.position.y = 0.13 * k


func facing() -> Vector3:
	return Vector3(sin(yaw), 0, cos(yaw))


func face_to(p: Vector3) -> void:
	turn_to = atan2(p.x - global_position.x, p.z - global_position.z)


func head() -> Vector3:
	return global_position + Vector3(0, 1.64 if id != "noah" else 1.6, 0)


func _physics_process(delta: float) -> void:
	if not solid:
		return
	if down:
		_lie(delta)
		return
	var pace: Array = PACE[id]
	var moving := wish.length() > 0.08
	if moving:
		held_clip = ""
		turn_to = NAN
		var want := atan2(wish.x, wish.z)
		yaw = rotate_toward(yaw, want, delta * lerpf(5.0, 11.0, clampf(absf(angle_difference(yaw, want)), 0.0, 1.0)))
	elif not is_nan(turn_to):
		yaw = rotate_toward(yaw, turn_to, delta * 4.5)
	rotation.y = yaw
	var top: float = (pace[1] if wish_run else pace[0]) * clampf(wish.length(), 0.0, 1.0)
	var flat := Vector3(velocity.x, 0, velocity.z)
	flat = flat.move_toward(wish.normalized() * top if moving else Vector3.ZERO, delta * (9.0 if moving else 13.0))
	velocity = Vector3(flat.x, -1.0 if is_on_floor() else velocity.y - 14.0 * delta, flat.z)
	move_and_slide()
	# Kerbs are low, so the capsule is lifted over them instead of stopping.
	if moving and is_on_wall() and is_on_floor():
		var up := Transform3D(global_basis, global_position + Vector3(0, 0.22, 0))
		if not test_move(up, wish.normalized() * 0.12):
			global_position += Vector3(0, 0.18, 0) + wish.normalized() * 0.03
	var v := Vector2(get_real_velocity().x, get_real_velocity().z).length()
	if held_clip == "":
		if v < 0.25:
			play("idle")
		elif v < (pace[0] + pace[1]) * 0.45:
			play("walk", 0.25, v / pace[2])
		else:
			play("run", 0.25, v / pace[3])
	_steps(v, delta)


func _steps(v: float, delta: float) -> void:
	if v < 0.3 or not is_on_floor() or not is_visible_in_tree():
		return
	step_phase += delta * v / (0.72 if v < 2.5 else 1.15)
	if step_phase > 1.0:
		step_phase = 0.0
		Sfx.play_at(("splash%d" if randf() < wet_ground * 0.7 else "step%d") % (randi() % 4), global_position, (0.25 if v < 2.5 else 0.45) * (1.0 if id in ["ethan", "noah"] else 0.35), randf_range(0.9, 1.1))


## Drives the lips from the written line. Hebrew leaves most vowels out, so they are added between consonants.
func speak(text: String, seconds: float) -> void:
	track.clear()
	track_t = 0.0
	track_len = seconds
	var shapes: Array = []
	var prev_consonant := false
	for ch in text.to_lower():
		if "ומבפאהעחישסצזתנלדטרגכקםןףךץ".contains(ch):
			var vowel := "ואהעי".contains(ch)
			if prev_consonant and not vowel:
				shapes.append({"open": 0.5})
			shapes.append(_shape_he(ch))
			prev_consonant = not vowel
		elif ch >= "a" and ch <= "z":
			shapes.append(_shape_en(ch))
			prev_consonant = false
		else:
			if prev_consonant and ch == " ":
				shapes.append({"open": 0.35})
			prev_consonant = false
			shapes.append({})
			if ".,?!…".contains(ch):
				shapes.append({})
				shapes.append({})
	track = shapes


static func _shape_he(ch: String) -> Dictionary:
	if "מםבפף".contains(ch):
		return {"closed": 1.0}
	if ch == "ו":
		return {"round": 0.9, "open": 0.25}
	if "אהעח".contains(ch):
		return {"open": 0.75}
	if "יזסצשץ".contains(ch):
		return {"wide": 0.75, "open": 0.12}
	return {"open": 0.28, "wide": 0.2}


static func _shape_en(ch: String) -> Dictionary:
	if "mbpfv".contains(ch):
		return {"closed": 1.0}
	if "ouw".contains(ch):
		return {"round": 0.9, "open": 0.3}
	if ch == "a":
		return {"open": 0.8}
	if "eisz".contains(ch):
		return {"wide": 0.7, "open": 0.25}
	return {"open": 0.25, "wide": 0.15}


func hush() -> void:
	track.clear()


func mouth_open() -> float:
	return weights.get("open", 0.0) + weights.get("round", 0.0) + weights.get("wide", 0.0)


func _process(delta: float) -> void:
	if face == null or not is_visible_in_tree():
		return
	var want := {}
	for s: String in SHAPES:
		want[s] = mood.get(s, 0.0)
	if not track.is_empty():
		track_t += delta
		var k := int(track_t / track_len * track.size())
		if k >= track.size():
			track.clear()
		else:
			for s: String in track[k]:
				want[s] += track[k][s] * 0.85
			want.brow_up += 0.25 * maxf(0.0, sin(track_t * 2.1))
	blink_in -= delta
	if blink_in < 0.0:
		blink_in = randf_range(1.8, 5.0)
		blink_t = 0.0
	blink_t += delta / 0.16
	for s: String in SHAPES:
		weights[s] = lerpf(weights[s], want[s], 1.0 - exp(-delta * (22.0 if s in ["open", "wide", "round", "closed"] else 6.0)))
		if shape_ix[s] >= 0:
			face.set_blend_shape_value(shape_ix[s], maxf(weights[s], sin(blink_t * PI) if s == "blink" and blink_t < 1.0 else 0.0))
