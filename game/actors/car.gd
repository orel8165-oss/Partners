class_name Car
extends CharacterBody3D
## A vehicle the player drives: a bicycle model with a grip limit, weight shift and a body that leans. It faces +Z.

const SIZE := {"responder": [2.0, 1.5, 5.3, 3.26], "ambulance": [2.1, 2.0, 6.1, 3.76],
	"sedan": [1.8, 1.45, 4.8, 2.8], "hatch": [1.75, 1.5, 4.3, 2.6], "suv": [1.9, 1.7, 4.8, 2.8], "van": [2.0, 2.0, 5.4, 3.3]}
var mesh: MeshInstance3D
var kind := ""
var yaw := 0.0
var speed := 0.0
var slide := 0.0
var steer := 0.0
var gas := 0.0
var brake := 0.0
var turn := 0.0
var top := 25.0
var roll := 0.0
var lean := Vector2.ZERO
var lean_v := Vector2.ZERO
var ground_y := 0.0
var beacon := 0.0
var wet := 0.0
var hit := 0.0
var touching := 0.0
var held := 0.0
var held_at := Vector3.ZERO
var lights: Array[SpotLight3D] = []


static func make(k: String, paint: Color) -> Car:
	var c := Car.new()
	c.kind = k
	c.name = k
	c.mesh = Mats.vehicle_node(k, paint)
	c.add_child(c.mesh)
	var s := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(SIZE[k][0], SIZE[k][1] - 0.35, SIZE[k][2])
	s.shape = b
	s.position.y = 0.42 + b.size.y * 0.5
	c.add_child(s)
	c.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	c.wall_min_slide_angle = 0.0
	c.collision_layer = 4
	c.collision_mask = 1 | 4 | City.LAYER_POSTS
	for x: float in ([-0.7, 0.7] if k != "ambulance" or paint.g < 0.5 else []):
		var l := SpotLight3D.new()
		l.position = Vector3(x, 0.85, SIZE[k][2] * 0.5)
		l.rotation_degrees = Vector3(-4, 180, 0)
		l.spot_range = 34.0
		l.spot_angle = 27.0
		l.light_color = Color(1, 0.93, 0.8)
		l.light_energy = 0.0
		c.add_child(l)
		c.lights.append(l)
	return c


func put(p: Vector3, y: float) -> void:
	position = p
	ground_y = p.y
	yaw = y
	rotation = Vector3(0, y, 0)
	speed = 0.0
	slide = 0.0
	velocity = Vector3.ZERO
	gas = 0.0
	brake = 0.0
	turn = 0.0
	reset_physics_interpolation()


func forward() -> Vector3:
	return Vector3(sin(yaw), 0, cos(yaw))


func _physics_process(delta: float) -> void:
	var was := speed
	var g := clampf(gas, 0.0, 1.0)
	if brake > 0.05 and speed > 0.3:
		speed = maxf(speed - brake * lerpf(12.0, 9.0, wet) * delta, 0.0)
	elif brake > 0.05:
		speed = maxf(speed - brake * 4.0 * delta, -5.0)
	elif speed < 0.0 and g > 0.0:
		speed = minf(speed + 10.0 * delta, 0.0) if speed < -0.1 else 0.1
	speed += g * 7.5 * (1.0 - clampf(speed / top, 0.0, 1.0) ** 1.6) * delta
	if g < 0.05:
		speed = move_toward(speed, 0.0, (0.7 + absf(speed) * 0.07) * delta)
	var s := clampf(absf(speed) / top, 0.0, 1.0)
	steer = move_toward(steer, clampf(turn, -1.0, 1.0) * lerpf(0.56, 0.075, s ** 0.55), delta * lerpf(1.9, 0.75, s))
	var rate := speed * tan(steer) / float(SIZE[kind][3])
	var grip := lerpf(10.5, 8.2, wet)
	var most := grip / maxf(absf(speed), 1.0)
	var over := maxf(absf(rate) - most, 0.0)
	rate = clampf(rate, -most, most)
	yaw = wrapf(yaw - rate * delta, -PI, PI)
	slide = lerpf(slide, rate * speed * 0.055 + signf(rate) * over * 1.2, 1.0 - exp(-delta * 5.0))
	var fwd := forward()
	var right := Vector3(-fwd.z, 0, fwd.x)
	velocity = fwd * speed - right * slide
	var before := velocity
	var start := position
	move_and_slide()
	# a wall may push the car aside, never into the ground
	position.y = start.y
	# against something and getting nowhere: the speed is gone, so reversing works at once
	touching = 0.3 if get_slide_collision_count() > 0 else touching - delta
	held += delta
	if touching <= 0.0 or held > 0.7:
		if touching > 0.0 and position.distance_to(held_at) < 1.5:
			speed = clampf(speed, -2.0, 2.0)
		held = 0.0
		held_at = position
	hit = maxf(hit - delta, 0.0)
	if get_slide_collision_count() > 0:
		# the kerb can be the first thing touched, so look for the one in the way
		var n := Vector3.ZERO
		var into := 0.0
		for i in get_slide_collision_count():
			var c := get_slide_collision(i).get_normal()
			c.y = 0.0
			if c.length() > 0.1 and -before.dot(c.normalized()) > into:
				n = c
				into = -before.dot(c.normalized())
		if into > 0.5:
			speed = clampf(signf(speed) * minf(absf(speed), absf(velocity.dot(fwd))), -5.0, top)
			# nudge the nose along the wall so the car never sticks
			yaw = wrapf(yaw + signf(fwd.cross(n).y) * -minf(into * 0.02, 0.05), -PI, PI)
			if into > 3.0 and hit <= 0.0:
				hit = 0.6
				Sfx.play_at("crash", global_position, clampf(into / 16.0, 0.15, 0.9), 1.15)
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 2.2, 0), global_position + Vector3(0, -4, 0), 1)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r:
		ground_y = r.position.y
	position.y = lerpf(position.y, ground_y, 1.0 - exp(-delta * 14.0))
	rotation = Vector3(0, yaw, 0)
	roll = fposmod(roll + speed * delta / 0.41, TAU)
	# the body is a spring on its wheels
	var pull := Vector2(clampf((speed - was) / delta, -30.0, 30.0) * -0.0042, rate * speed * 0.0062)
	lean_v += ((pull - lean) * 70.0 - lean_v * 9.0) * delta
	lean += lean_v * delta
	mesh.rotation = Vector3(lean.x, 0, lean.y)
	mesh.set_instance_shader_parameter("roll", roll)
	mesh.set_instance_shader_parameter("steer", -steer)
	mesh.set_instance_shader_parameter("brake", brake)
	mesh.set_instance_shader_parameter("beacon", beacon)
