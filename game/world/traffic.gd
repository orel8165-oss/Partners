class_name Traffic
extends Node3D
## Cars that are not driven by the player: stalled ones, the queues Ethan directs, and the ones that block the junctions.

signal cleared(flow: int)
signal near_miss

const KINDS := ["sedan", "suv", "hatch", "sedan", "van", "hatch", "suv", "sedan"]
const PAINT := ["8f3a2e", "2f4a63", "c9c2b4", "7c8a8f", "23272b", "4b5a48", "d8dadc", "5d2b3a", "b0863e"]
const LEN := {"sedan": 4.8, "suv": 4.8, "hatch": 4.3, "van": 5.4, "bus": 11.7}
const WIDE := {"sedan": 1.8, "suv": 1.9, "hatch": 1.75, "van": 2.0, "bus": 2.5}

## Each car: node, kind, flow (0 avenue, 1 cross, -1 none), line, s along it, speed, top
var cars: Array[Dictionary] = []
var go := [false, false]
var directing := false
var ambient := false
var patience := [0.0, 0.0]
var blockers := {}
var rng := RandomNumberGenerator.new()
var n := 0
var stalled: Array[Vector2] = []
var miss_cool := 0.0

## Lines through the crossing: start, direction. s = 0 is the middle of the junction.
const LINES := [
	[Vector3(5.1, 0, 0), Vector3(0, 0, -1), 0], [Vector3(-5.1, 0, 0), Vector3(0, 0, 1), 0],
	[Vector3(0, 0, 3.0), Vector3(1, 0, 0), 1], [Vector3(0, 0, -3.0), Vector3(-1, 0, 0), 1],
]


func _ready() -> void:
	rng.seed = 2042


func _car(kind := "") -> Dictionary:
	var k: String = kind if kind != "" else KINDS[n % KINDS.size()]
	var m := Mats.vehicle_node(k, Color(PAINT[(n * 5 + 2) % PAINT.size()]) if k != "bus" else Color("c3cad0"))
	n += 1
	var b := AnimatableBody3D.new()
	b.sync_to_physics = false
	b.collision_layer = 4
	b.collision_mask = 0
	var s := CollisionShape3D.new()
	var x := BoxShape3D.new()
	x.size = Vector3(WIDE[k], 1.5, LEN[k])
	s.shape = x
	s.position.y = 0.95
	b.add_child(s)
	b.add_child(m)
	add_child(b)
	return {"node": b, "mesh": m, "kind": k, "flow": -1, "speed": 0.0, "top": rng.randf_range(6.5, 8.5), "roll": 0.0, "s": 0.0, "line": -1, "boxed": false, "len": LEN[k], "horn": rng.randf_range(4, 12)}


func park(kind: String, p: Vector3, yaw: float) -> Dictionary:
	var c := _car(kind)
	c.node.position = p
	c.node.rotation.y = yaw
	c.node.reset_physics_interpolation()
	cars.append(c)
	return c


func clear() -> void:
	for c in cars:
		c.node.queue_free()
	cars.clear()
	blockers.clear()
	stalled.clear()
	directing = false
	ambient = false
	go = [false, false]
	n = 0
	rng.seed = 2042


## Cars left along the avenue when the signals died. The ones in the middle have to be driven around.
func stall_avenue() -> void:
	var z := -76.0
	while z > -690.0:
		var near := absf(fposmod(-z + 57.5, 115.0) - 57.5)
		if near > 19.0:
			park("", City.at(5.6, z, 0), PI + _bend_yaw(z))
			if rng.randf() < 0.75:
				park("", City.at(-5.6, z - 5.0, 0), _bend_yaw(z))
			if near > 34.0 and z < -75.0 and rng.randf() < 0.5:
				var x: float = [1.9, -1.9][rng.randi() % 2]
				stalled.append(Vector2(x, z - 9.0))
				park("", City.at(x, z - 9.0), (PI if x > 0 else 0.0) + _bend_yaw(z) + rng.randf_range(-0.2, 0.2))
		z -= rng.randf_range(13.0, 21.0)


static func _bend_yaw(z: float) -> float:
	return atan2(City.bend(z + 1.0) - City.bend(z - 1.0), 2.0)


func queue_crossing() -> void:
	ambient = true
	go = [true, false]
	patience = [0.0, 0.0]
	for l in 4:
		var s := -14.5
		for i in 5:
			_join(l, s)
			s -= rng.randf_range(6.3, 7.4)


func _join(l: int, s: float) -> void:
	var c := _car("" if n % 9 != 4 else "van")
	c.line = l
	c.flow = LINES[l][2]
	c.s = s
	c.boxed = false
	cars.append(c)
	_place(c)
	c.node.reset_physics_interpolation()


func end_queue() -> void:
	directing = false
	ambient = false
	go = [true, false]


func drop_queue() -> void:
	end_queue()
	for i in range(cars.size() - 1, -1, -1):
		if cars[i].line >= 0:
			cars[i].node.queue_free()
			cars.remove_at(i)


func _place(c: Dictionary) -> void:
	var l: Array = LINES[c.line]
	var p: Vector3 = l[0] + l[1] * c.s
	c.node.position = City.at(p.x, p.z) if c.flow == 0 else p
	c.node.rotation.y = atan2(l[1].x, l[1].z)


## Cross traffic stuck across junction j.
func block(j: int) -> void:
	if blockers.has(j):
		return
	var z: float = Signals.Z[j]
	var list := []
	for i in 4:
		var right := i % 2 == 0
		var x: float = [-4.6, 3.4, 2.2, -5.2][i] + rng.randf_range(-0.6, 0.6)
		var c := _car("bus" if (j == 4 and i == 0) else "")
		c.node.position = City.at(x, z + (3.0 if right else -3.0) + (0.0 if i < 2 else (2.9 if right else -2.9) * 0.0))
		if i >= 2:
			c.node.position.x += 8.5 * (1.0 if right else -1.0)
		c.node.rotation.y = PI / 2 if right else -PI / 2
		c.node.reset_physics_interpolation()
		c["leave"] = Vector3(1 if right else -1, 0, 0)
		cars.append(c)
		list.append(c)
	blockers[j] = list


## Lets the stuck cars drive off down the side streets.
func open(j: int, now := false) -> void:
	for c: Dictionary in blockers.get(j, []):
		if now:
			cars.erase(c)
			c.node.queue_free()
		else:
			c["away"] = true
	blockers.erase(j)


func _physics_process(delta: float) -> void:
	miss_cool -= delta
	if directing or go[0] or go[1]:
		_run_queues(delta)
	for i in range(cars.size() - 1, -1, -1):
		var c := cars[i]
		if c.get("away", false):
			# wait for the car ahead on the same side to clear, then pull off
			var gap := 99.0
			for o in cars:
				if o != c and o.get("leave") == c.leave and o.has("leave") and absf(o.node.position.z - c.node.position.z) < 2.0:
					var d: float = (o.node.position.x - c.node.position.x) * c.leave.x
					if d > 0.0:
						gap = minf(gap, d - (o.len + c.len) * 0.5)
			var want := clampf((gap - 1.2) * 1.4, 0.0, 11.0)
			c.speed = move_toward(c.speed, want, delta * (4.5 if want > c.speed else 12.0))
			c.node.position += c.leave * c.speed * delta
			_spin(c, delta)
			if absf(c.node.position.x - City.bend(c.node.position.z)) > 64.0:
				c.node.queue_free()
				cars.remove_at(i)


func _spin(c: Dictionary, delta: float) -> void:
	c.roll = fposmod(c.roll + c.speed * delta / 0.34, TAU)
	c.mesh.set_instance_shader_parameter("roll", c.roll)
	c.mesh.set_instance_shader_parameter("brake", 1.0 if c.speed < 0.3 else 0.0)


func _run_queues(delta: float) -> void:
	var in_box := [false, false]
	for c in cars:
		if c.line >= 0 and absf(c.s) < 9.0 and c.speed > 0.5:
			in_box[c.flow] = true
	if directing and in_box[0] and in_box[1] and miss_cool <= 0.0:
		miss_cool = 4.0
		go = [false, false]
		near_miss.emit()
	for f in 2:
		patience[f] = 0.0 if go[f] else patience[f] + delta
	for l in 4:
		var line: Array = []
		for c in cars:
			if c.line == l:
				line.append(c)
		line.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.s > b.s)
		var ahead := 1e9
		for c: Dictionary in line:
			var gap: float = ahead - c.s - 1.6
			var stop := 1e9
			if not go[c.flow] and c.s + c.len * 0.5 < -12.2:
				stop = -12.4 - c.s - c.len * 0.5
			# after a close call cars that are in the box but not across yet hold still for a moment
			if miss_cool > 3.0 and absf(c.s) < 9.0:
				stop = 0.0
			var room := minf(gap - c.len * 0.5, stop)
			var want := clampf(room * 1.1, 0.0, c.top)
			c.speed = move_toward(c.speed, want, delta * (3.4 if want > c.speed else 13.0))
			c.s += c.speed * delta
			ahead = c.s - c.len * 0.5
			if not c.boxed and c.s > 9.0:
				c.boxed = true
				cleared.emit(c.flow)
			_place(c)
			_spin(c, delta)
			c.horn -= delta
			if c.horn < 0.0:
				c.horn = rng.randf_range(7.0, 16.0)
				if patience[c.flow] > 9.0 and directing and c.node.is_visible_in_tree():
					Sfx.play_at("horn%d" % (rng.randi() % 3), c.node.global_position, 0.5)
		var back: float = ahead
		if (directing or ambient) and back > -46.0:
			_join(l, minf(back - 5.5, -50.0))
		for c: Dictionary in line:
			if c.s > (62.0 if l != 1 else 74.0):
				cars.erase(c)
				c.node.queue_free()


func solid_near(p: Vector3, r: float) -> bool:
	for c in cars:
		if c.node.global_position.distance_to(p) < r:
			return true
	return false
