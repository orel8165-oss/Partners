class_name Actor
extends CharacterBody3D
## A person: walking, clips, gaze, blinking and lips. The model and the node both face +Z.

## top speed walking, running and sprinting, then the ground speed each of those clips was recorded at (tools/characters prints them)
const PACE := {
	"ethan": [1.6, 3.7, 5.8, 1.71, 3.4, 5.7], "noah": [1.6, 4.1, 6.1, 1.56, 4.15, 5.1],
	"luis": [1.1, 3.2, 3.2, 1.1, 3.05, 3.05], "teen": [1.3, 3.0, 3.0, 1.35, 2.92, 2.92],
	"walker_a": [1.0, 2.8, 2.8, 0.99, 2.52, 2.52], "walker_b": [1.2, 3.2, 3.2, 1.24, 3.2, 3.2],
	"walker_c": [1.15, 2.9, 2.9, 1.21, 2.7, 2.7], "walker_d": [0.95, 2.9, 2.9, 0.99, 3.06, 3.06],
	"adeyemi": [1.18, 3.0, 3.0, 1.18, 2.65, 2.65], "daniel": [1.22, 3.0, 3.0, 1.22, 3.38, 3.38], "ethan17": [1.35, 3.0, 3.0, 1.41, 3.05, 3.05],
	"guard": [1.31, 3.0, 3.0, 1.31, 3.39, 3.39], "isla": [1.07, 3.0, 3.0, 1.07, 2.71, 2.71], "julian": [1.35, 3.0, 3.0, 1.46, 3.16, 3.16],
	"marcus": [1.28, 3.0, 3.0, 1.28, 3.32, 3.32], "maya": [1.04, 3.0, 3.0, 1.04, 2.65, 2.65], "nurse": [1.14, 3.0, 3.0, 1.14, 2.54, 2.54],
	"owen": [1.11, 3.0, 3.0, 1.11, 3.08, 3.08], "oyelaran": [1.24, 3.0, 3.0, 1.24, 3.21, 3.21], "samuel": [1.01, 3.0, 3.0, 1.01, 3.15, 3.15],
	"samuel49": [1.14, 3.0, 3.0, 1.14, 3.17, 3.17], "victoria": [1.25, 3.0, 3.0, 1.29, 2.87, 2.87],
}
const GAITS: Array[String] = ["walk", "run", "sprint"]
## how far the body turns during one round of the turn clips
const TURN_CLIP := deg_to_rad(82.0)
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
var gait := 0
var shown := 0.0  # smoothed ground speed, for choosing and timing clips
var turn_v := 0.0
var lean := Vector2.ZERO
var lift := 0.0  # hides the jump of the capsule at a kerb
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
	turn_v = 0.0
	shown = 0.0
	lean = Vector2.ZERO
	lift = 0.0
	down = false
	model.transform = Transform3D.IDENTITY
	reset_physics_interpolation()


func play(n: String, blend := 0.28, speed := 1.0) -> void:
	if clip == n:
		anim.speed_scale = 1.0
		anim.play(n, -1, speed)
		return
	# walking, running and sprinting all start as the left foot lands, so the legs carry on where they were
	var at := 0.0
	if n in GAITS:
		at = anim.current_animation_position / anim.current_animation_length if clip in GAITS and anim.current_animation == clip else 0.3
	elif n == "idle":
		at = randf()
	clip = n
	anim.play(n, blend, speed)
	if at > 0.0:
		anim.seek(at * anim.current_animation_length)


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
	model.transform = Transform3D.IDENTITY
	lift = 0.0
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
		model.transform = Transform3D.IDENTITY
		return
	if down:
		_lie(delta)
		return
	var pace: Array = PACE[id]
	var moving := wish.length() > 0.08
	var off := 0.0
	if moving:
		held_clip = ""
		turn_to = NAN
		off = angle_difference(yaw, atan2(wish.x, wish.z))
	elif not is_nan(turn_to):
		off = angle_difference(yaw, turn_to)
	var ahead := Vector3(velocity.x, 0, velocity.z).dot(facing())
	# the body swings round smoothly: fast when slow on the feet, in a wider curve at a sprint
	var most := remap(clampf(ahead, 1.5, 6.0), 1.5, 6.0, 10.0, 5.5) if moving else 2.8
	turn_v = move_toward(turn_v, clampf(off * (11.0 if moving else 6.0), -most, most), delta * 70.0)
	if absf(turn_v * delta) > absf(off) and signf(turn_v) == signf(off):
		turn_v = off / delta
	yaw = wrapf(yaw + turn_v * delta, -PI, PI)
	rotation.y = yaw
	# people go where they face, and slow down for a sharp turn
	var slide := Vector3(velocity.x, 0, velocity.z) - facing() * ahead
	var top := 0.0
	if moving:
		top = float(pace[2] if wish_sprint else (pace[1] if wish_run else pace[0])) * clampf(wish.length(), 0.0, 1.0) * clampf(cos(off) * 1.15, 0.0, 1.0)
	var before := ahead
	ahead = move_toward(ahead, top, delta * (7.5 if top > ahead else 11.0))
	slide = slide.move_toward(Vector3.ZERO, delta * 16.0)
	var flat := facing() * ahead + slide
	velocity = Vector3(flat.x, -1.0 if is_on_floor() else velocity.y - 14.0 * delta, flat.z)
	var floor_was := is_on_floor()
	var y_was := global_position.y
	move_and_slide()
	# Kerbs are low, so the capsule is lifted over them instead of stopping.
	if moving and is_on_wall() and is_on_floor():
		var up := Transform3D(global_basis, global_position + Vector3(0, 0.22, 0))
		if not test_move(up, wish.normalized() * 0.12):
			global_position += Vector3(0, 0.18, 0) + wish.normalized() * 0.03
	var rise := global_position.y - y_was
	if floor_was and absf(rise) > 0.03 and absf(rise) < 0.4:
		lift -= rise
	lift *= exp(-delta * 11.0)
	# into a curve, and a little forward when setting off
	lean = lean.lerp(Vector2(clampf((ahead - before) / delta * 0.011, -0.07, 0.08), clampf(-turn_v * ahead * 0.011, -0.16, 0.16)), 1.0 - exp(-delta * 9.0))
	model.transform = Transform3D(Basis.from_euler(Vector3(lean.x, 0, lean.y)), Vector3(0, lift, 0))
	var v := Vector2(get_real_velocity().x, get_real_velocity().z).length()
	shown = lerpf(shown, v, 1.0 - exp(-delta * 16.0))
	if held_clip == "":
		_gait(pace)
	_steps(delta)


## Picks the clip for the speed, and plays it just fast enough for the feet to hold the ground.
func _gait(pace: Array) -> void:
	if shown < 0.25:
		if absf(turn_v) > 0.5:
			play("turn_l" if turn_v > 0.0 else "turn_r", 0.16, minf(absf(turn_v) / TURN_CLIP * 1.2, 3.0))
		elif clip == "idle" or not clip.begins_with("turn") or absf(turn_v) < 0.1:
			play("idle", 0.3)
		return
	if not clip in GAITS:
		gait = 0
	var best := 2 if id in ["ethan", "noah"] else 1
	# a little slack on both sides, so that the clip never flickers between two
	if gait < best and shown > lerpf(pace[gait], pace[gait + 1], 0.5) + 0.12:
		gait += 1
	elif gait > 0 and shown < lerpf(pace[gait - 1], pace[gait], 0.5) - 0.12:
		gait -= 1
	play(GAITS[gait], 0.22, clampf(shown / pace[3 + gait], 0.55, 1.5))


## A sound each time a foot comes down.
func _steps(_delta: float) -> void:
	if not clip in GAITS or anim.current_animation != clip or not is_on_floor() or not is_visible_in_tree():
		step_phase = -1.0
		return
	var now := floorf((anim.current_animation_position / anim.current_animation_length - 0.06) * 2.0)
	if now != step_phase and step_phase != -1.0:
		Sfx.play_at(("splash%d" if randf() < wet_ground * 0.7 else "step%d") % (randi() % 4), global_position, [0.25, 0.42, 0.5][gait] * (1.0 if id in ["ethan", "noah"] else 0.35), randf_range(0.9, 1.1))
	step_phase = now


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
