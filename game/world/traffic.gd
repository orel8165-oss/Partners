class_name Traffic
extends Node3D
## Cars that are not driven by the player: stalled ones, the queues Ethan directs, and the ones that block the junctions.
## Moving cars follow a path that starts and ends around a corner, and join the rest of the city's traffic there. Each driver looks ahead for people, crosswalks, lights and other cars.

signal cleared(flow: int)
signal near_miss
## A moving car touched somebody. push is the way the car was going.
signal struck(who: Actor, push: Vector3, speed: float)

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
var tick := 0

## The four routes through the crossing, by waypoints across and along the avenue. Flow 0 follows the avenue, flow 1 the cross street.
## Routes 0 and 1 turn at Market, the next junction north. s = 0 is the middle of the crossing.
const ROUTES := [
	[0, [Vector2(62, 112), Vector2(16, 112), Vector2(6.5, 112), Vector2(5.1, 103), Vector2(5.1, 88), Vector2(5.1, -8), Vector2(1.9, -24), Vector2(1.9, -103), Vector2(1.9, -112), Vector2(12, -112), Vector2(144, -112), Vector2(158, -112), Vector2(161.9, -117), Vector2(161.9, -130), Vector2(161.9, -160)]],
	[0, [Vector2(-158.1, -72), Vector2(-158.1, -102), Vector2(-157, -112), Vector2(-144, -112), Vector2(-10, -112), Vector2(-1.9, -112), Vector2(-1.9, -103), Vector2(-1.9, -40), Vector2(-5.1, -22), Vector2(-5.1, 88), Vector2(-5.1, 103), Vector2(-6.5, 112), Vector2(-16, 112), Vector2(-62, 112)]],
	[1, [Vector2(-158.1, 52), Vector2(-158.1, 14), Vector2(-157, 3), Vector2(-144, 3), Vector2(144, 3), Vector2(157, 3), Vector2(158.1, 14), Vector2(158.1, 52)]],
	[1, [Vector2(158.1, -52), Vector2(158.1, -14), Vector2(157, -3), Vector2(144, -3), Vector2(-144, -3), Vector2(-158, -3), Vector2(-161.9, 2), Vector2(-161.9, 14), Vector2(-161.9, 52)]],
]
## Crosswalks: middle, and half its size. Those of the crossing first, then those of Market.
const WALKS := [[Vector2(0, 8.5), Vector2(7, 1.6)], [Vector2(0, -8.5), Vector2(7, 1.6)], [Vector2(9.4, 0), Vector2(1.6, 6)], [Vector2(-9.4, 0), Vector2(1.6, 6)],
	[Vector2(0, -106.5), Vector2(7, 1.6)], [Vector2(9.4, -115), Vector2(1.6, 6)], [Vector2(-9.4, -115), Vector2(1.6, 6)]]
const STEP := 0.5
## Cars further than this from everybody do not look for people. It is more than any car needs to see and stop.
const CARE := 52.0
## Ordinary lights: how long each stage lasts, and who may go
const CYCLE := [[12.0, true, false], [4.5, false, false], [10.0, false, true], [4.5, false, false]]

var paths: Array[PackedVector3Array] = []
var zero: Array[float] = []
var bends: Array[PackedFloat32Array] = []
var walks: Array[Array] = []
var walk_at: Array[Vector2] = []
var spawn_in := [0.0, 0.0, 0.0, 0.0]
var people: Array[Actor] = []
var signals: Signals
var cruise: Cruise
var lights := false
var courtesy := false
var clock := 0.0


func _ready() -> void:
	rng.seed = 2042
	_routes()


func _routes() -> void:
	for w: Array in WALKS:
		var c: Vector3 = City.at(w[0].x, w[0].y)
		walk_at.append(Vector2(c.x, c.z))
	for r: Array in ROUTES:
		var pts := PackedVector3Array()
		for w: Vector2 in r[1]:
			pts.append(City.at(w.x, w.y) if absf(w.x) < 20.0 else Vector3(w.x, 0, w.y))
		# the avenue bends, so long straights get points in between
		var fine := PackedVector3Array()
		for i in pts.size() - 1:
			var a: Vector2 = r[1][i]
			var b: Vector2 = r[1][i + 1]
			var n_mid := int(absf(b.y - a.y) / 12.0)
			fine.append(pts[i])
			for k in range(1, n_mid + 1):
				var w := a.lerp(b, k / float(n_mid + 1))
				fine.append(City.at(w.x, w.y))
		fine.append(pts[-1])
		for _round in 3:
			var q := PackedVector3Array([fine[0]])
			for i in fine.size() - 1:
				q.append(fine[i].lerp(fine[i + 1], 0.25))
				q.append(fine[i].lerp(fine[i + 1], 0.75))
			q.append(fine[-1])
			fine = q
		var out := PackedVector3Array([fine[0]])
		var left := STEP
		for i in fine.size() - 1:
			var a := fine[i]
			var d := a.distance_to(fine[i + 1])
			while d >= left:
				a = a.move_toward(fine[i + 1], left)
				d -= left
				left = STEP
				out.append(a)
			left -= d
		var best := 0
		for i in out.size():
			if out[i].length_squared() < out[best].length_squared():
				best = i
		# how fast each part can be taken
		var top := PackedFloat32Array()
		for i in out.size():
			var a := out[maxi(i - 5, 0)]
			var b := out[mini(i + 5, out.size() - 1)]
			var turn := absf((out[i] - a).signed_angle_to(b - out[i], Vector3.UP)) if i > 4 and i < out.size() - 5 else 0.0
			top.append(clampf(sqrt(3.0 * 2.5 / maxf(turn, 0.01)), 3.2, 20.0))
		var over := []
		for k in WALKS.size():
			for i in out.size():
				var e := (Vector2(out[i].x, out[i].z) - walk_at[k]).abs()
				if e.x < WALKS[k][1].x and e.y < WALKS[k][1].y:
					over.append([k, (i - best) * STEP])
					break
		paths.append(out)
		zero.append(best * STEP)
		bends.append(top)
		walks.append(over)


func at_s(l: int, s: float) -> Vector3:
	var k := clampf((s + zero[l]) / STEP, 0.0, paths[l].size() - 1.001)
	return paths[l][int(k)].lerp(paths[l][int(k) + 1], fposmod(k, 1.0))


func first_s(l: int) -> float:
	return -zero[l]


func last_s(l: int) -> float:
	return (paths[l].size() - 1) * STEP - zero[l]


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
	return {"node": b, "mesh": m, "kind": k, "flow": -1, "speed": 0.0, "top": rng.randf_range(6.5, 8.5), "roll": 0.0, "s": 0.0, "line": -1, "boxed": false, "len": LEN[k], "horn": rng.randf_range(4, 12), "wait": 0.0, "see": 0.0, "near": true, "still": false, "nap": n % 4}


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
	lights = false
	courtesy = false
	clock = 0.0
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
			# the first block stays open, because moving traffic uses it
			if near > 34.0 and z < -75.0 and rng.randf() < 0.5 and z < -125.0:
				var x: float = [1.9, -1.9][rng.randi() % 2]
				stalled.append(Vector2(x, z - 9.0))
				park("", City.at(x, z - 9.0), (PI if x > 0 else 0.0) + _bend_yaw(z) + rng.randf_range(-0.2, 0.2))
		z -= rng.randf_range(13.0, 21.0)


static func _bend_yaw(z: float) -> float:
	return atan2(City.bend(z + 1.0) - City.bend(z - 1.0), 2.0)


## Ordinary traffic. The lights are run from here until the blackout.
func queue_crossing() -> void:
	ambient = true
	go = [true, false]
	clock = 0.0
	patience = [0.0, 0.0]
	for l in 4:
		spawn_in[l] = rng.randf_range(1.0, 6.0)
		var s := -16.5
		for i in 5:
			_join(l, s)
			s -= rng.randf_range(6.3, 7.4)
		s -= 14.0
		while s > first_s(l) + 12.0:
			_join(l, s, 6.0)
			s -= rng.randf_range(22.0, 34.0)
		s = 24.0
		while s < last_s(l) - 10.0:
			_join(l, s, 6.0)
			s += rng.randf_range(28.0, 48.0)
	# the first car of each route comes first in the list, and new ones join at the back, so it never needs sorting again
	cars.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.s > b.s)


func _join(l: int, s: float, speed := 0.0) -> void:
	var c := _car("" if n % 9 != 4 else "van")
	c.line = l
	c.flow = ROUTES[l][0]
	c.s = s
	c.speed = speed
	c.boxed = s > 9.0
	cars.append(c)
	_place(c)
	c.node.reset_physics_interpolation()


## Ethan has sorted it out. The drivers take turns by themselves, and nobody new arrives.
func end_queue() -> void:
	directing = false
	ambient = false
	courtesy = true
	clock = 0.0
	go = [true, false]


func drop_queue() -> void:
	end_queue()
	courtesy = false
	for i in range(cars.size() - 1, -1, -1):
		if cars[i].line >= 0:
			cars[i].node.queue_free()
			cars.remove_at(i)


## Takes away moving cars that would stand on top of somebody after a reload.
func make_room(p: Vector3) -> void:
	for i in range(cars.size() - 1, -1, -1):
		if cars[i].line >= 0 and cars[i].node.position.distance_to(p) < 6.5:
			cars[i].node.queue_free()
			cars.remove_at(i)


func _place(c: Dictionary) -> void:
	c.node.position = at_s(c.line, c.s)
	var d := at_s(c.line, c.s + 1.2) - at_s(c.line, c.s - 1.2)
	c.node.rotation.y = atan2(d.x, d.z)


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


## How far the front of a car may still go before it reaches a person. path gives the point a number of metres ahead.
func _person_ahead(c: Dictionary, path: Callable) -> float:
	if not c.near:
		return 1e9
	var at: Vector3 = c.node.position
	var nose: float = c.len * 0.5
	var reach: float = nose + 4.0 + c.speed * 0.9 + c.speed * c.speed * 0.09
	var best := 1e9
	for a in people:
		if not a.visible or not a.solid or a.global_position.distance_squared_to(at) > (reach + 3.0) * (reach + 3.0):
			continue
		var p := Vector3(a.global_position.x, 0, a.global_position.z)
		# somebody already beside the car is not in its way
		if (p - at).dot(c.node.basis.z) < nose - 0.1:
			continue
		var v := Vector3(a.velocity.x, 0, a.velocity.z)
		var wide: float = WIDE[c.kind] * 0.5 + 0.27 + (0.75 if v.length() > 0.4 else 0.3)
		var d := nose - 0.6
		while d < reach and d < best:
			var q: Vector3 = path.call(d)
			q.y = 0.0
			# where the person is now, and where they will be when the car gets there
			var later := p + v * clampf((d - nose) / maxf(c.speed, 2.5), 0.0, 1.5)
			if q.distance_to(p) < wide or q.distance_to(later) < wide:
				best = d
				break
			d += 0.8
	return best - nose - 1.1


## Whether anybody is close enough to matter to this car. Looked up ten times a second, each car in its own turn.
func _look_round(c: Dictionary, i: int) -> void:
	if (tick + i) % 6 != 0 and c.has("looked"):
		return
	c["looked"] = true
	c.near = false
	for a in people:
		if a.visible and a.solid and a.global_position.distance_squared_to(c.node.position) < CARE * CARE:
			c.near = true
			return


## Somebody on a crosswalk, or about to step on it, and not already clear of this car's lane.
func _walk_busy(k: int, lane: Vector3) -> bool:
	for a in people:
		if not a.visible or not a.solid:
			continue
		var p := Vector2(a.global_position.x, a.global_position.z)
		if p.distance_squared_to(walk_at[k]) > 196.0:
			continue
		var v := Vector2(a.velocity.x, a.velocity.z)
		var half: Vector2 = WALKS[k][1] + Vector2(0.3, 0.3)
		var now := (p - walk_at[k]).abs()
		var soon := (p + v * 0.9 - walk_at[k]).abs()
		if (now.x < half.x and now.y < half.y) or (soon.x < half.x and soon.y < half.y):
			var to := Vector2(lane.x, lane.z) - p
			if to.length() < 2.4 or v.length() < 0.3 or v.dot(to) > 0.0:
				return true
	return false


## Stops for people, sounds the horn when it takes long, and reports it when the car could not stop in time.
func _mind_people(c: Dictionary, room: float, want: float, delta: float) -> float:
	if room > 60.0:
		c.see = 0.0
		c.wait = 0.0
		return want
	c.see += delta
	if c.see < 0.18:
		return want
	if room < 1.0 and c.speed < 0.5:
		c.wait += delta
		if c.wait > 3.5:
			c.wait = -rng.randf_range(2.0, 5.0)
			if c.node.is_visible_in_tree():
				Sfx.play_at("horn%d" % (rng.randi() % 3), c.node.global_position, 0.5)
	return minf(want, sqrt(maxf(room, 0.0) * 2.0 * 5.5))


func _touch(c: Dictionary) -> void:
	if not c.near:
		return
	var fwd: Vector3 = c.node.basis.z
	for a in people:
		if not a.visible or not a.solid:
			continue
		var d: Vector3 = a.global_position - c.node.global_position
		if d.length_squared() > 50.0 or absf(d.y) > 2.0:
			continue
		var f := d.dot(fwd)
		var side := d.dot(fwd.cross(Vector3.UP))
		if f > c.len * 0.5 - 0.8 and f < c.len * 0.5 + 0.28 and absf(side) < WIDE[c.kind] * 0.5 + 0.2:
			if c.speed > 0.8:
				struck.emit(a, fwd, c.speed)
			a.global_position += fwd * (c.len * 0.5 + 0.3 - f)
			c.speed = minf(c.speed, 2.0)


func _lights(delta: float) -> void:
	if not (lights or courtesy):
		return
	clock += delta
	var t := fposmod(clock, 31.0)
	for stage: Array in CYCLE:
		if t < stage[0]:
			go = [stage[1], stage[2]]
			break
		t -= stage[0]
	if lights and signals:
		var want := Signals.GO if go[0] else Signals.STOP
		if signals.state[0] != want:
			signals.put(0, want)


func _physics_process(delta: float) -> void:
	miss_cool -= delta
	tick += 1
	_lights(delta)
	for i in cars.size():
		if cars[i].line >= 0 or cars[i].has("away"):
			_look_round(cars[i], i)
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
			for o in cruise.cars:
				var q: Vector3 = o.node.position - c.node.position
				if absf(q.z) < 2.0 and q.x * c.leave.x > 0.0:
					gap = minf(gap, absf(q.x) - (o.len + c.len) * 0.5)
			var from: Vector3 = c.node.position
			var way: Vector3 = c.leave
			var want := _mind_people(c, _person_ahead(c, func(d: float) -> Vector3: return from + way * d), clampf((gap - 1.2) * 1.4, 0.0, 11.0), delta)
			c.speed = move_toward(c.speed, want, delta * (4.5 if want > c.speed else 12.0))
			c.node.position += c.leave * c.speed * delta
			_spin(c, delta)
			_touch(c)
			if absf(c.node.position.x) > 130.0:
				cars.remove_at(i)
				cruise.adopt(c)


func _spin(c: Dictionary, delta: float) -> void:
	# a car that stands still has nothing new to show
	if c.speed == 0.0 and c.still:
		return
	c.still = c.speed == 0.0
	c.roll = fposmod(c.roll + c.speed * delta / 0.34, TAU)
	c.mesh.set_instance_shader_parameter("roll", c.roll)
	c.mesh.set_instance_shader_parameter("brake", 1.0 if c.speed < 0.3 else 0.0)


## Where the last car that already left route l stands, measured along the route.
func _beyond(l: int) -> float:
	var end := paths[l][-1]
	var way := (end - paths[l][-4]).normalized()
	var best := 1e9
	for o in cruise.cars:
		var q: Vector3 = o.node.position - end
		var f := q.dot(way)
		if f > -8.0 and f < 40.0 and absf(q.dot(way.cross(Vector3.UP))) < 1.6:
			best = minf(best, last_s(l) + f - o.len * 0.5)
	return best


func _run_queues(delta: float) -> void:
	var in_box := [false, false]
	var held := [false, false]
	for c in cars:
		if c.line >= 0 and absf(c.s) < 9.0 and c.speed > 0.5:
			in_box[c.flow] = true
		if c.line >= 0 and absf(c.s) < 11.0 and (not directing or c.speed <= 0.5):
			held[c.flow] = true
	if directing and in_box[0] and in_box[1] and miss_cool <= 0.0:
		miss_cool = 4.0
		go = [false, false]
		near_miss.emit()
	for f in 2:
		patience[f] = 0.0 if go[f] else patience[f] + delta
	for l in 4:
		var waiting := 0
		var line: Array = []
		for c in cars:
			if c.line == l:
				line.append(c)
		var ahead := _beyond(l)
		var slow_ahead := false
		for c: Dictionary in line:
			var gap: float = ahead - c.s - 1.6
			if c.s < 0.0:
				waiting += 1
			# a car that stands in a queue looks up fifteen times a second instead of sixty
			c.nap -= 1
			if c.still and c.nap > 0:
				ahead = c.s - c.len * 0.5
				slow_ahead = true
				continue
			var step := delta * (4.0 if c.still else 1.0)
			var stop := 1e9
			if not go[c.flow] and c.s + c.len * 0.5 < -12.2:
				stop = -12.4 - c.s - c.len * 0.5
			# after a close call cars that are in the box but not across yet hold still for a moment
			if miss_cool > 3.0 and absf(c.s) < 9.0:
				stop = 0.0
			# nobody drives into the crossing while the other street is still clearing it
			# or while there is no room on the far side
			if c.s + c.len * 0.5 < -11.0 and c.s > -30.0 and (held[1 - c.flow] or (ahead < 15.0 and ahead > -9.0 and slow_ahead)):
				stop = minf(stop, -12.4 - c.s - c.len * 0.5)
			for w: Array in walks[l]:
				var far: float = w[1] - 1.4 - c.s - c.len * 0.5
				if far > -0.6 and far < 22.0 and c.near and far > c.speed * c.speed * 0.055 - 0.6 and _walk_busy(w[0], at_s(l, w[1] + 1.5)):
					stop = minf(stop, far)
			var room := minf(gap - c.len * 0.5, stop)
			var easy: float = minf(c.top, bends[l][clampi(int((c.s + zero[l] + 3.0) / STEP), 0, bends[l].size() - 1)])
			var want := clampf(room * 1.1, 0.0, easy)
			var s0: float = c.s
			want = _mind_people(c, _person_ahead(c, func(d: float) -> Vector3: return at_s(l, s0 + d)), want, step)
			c.nap = 4
			c.speed = move_toward(c.speed, want, delta * (3.4 if want > c.speed else (13.0 if c.see <= 0.0 else 9.0)))
			c.s += c.speed * delta
			ahead = c.s - c.len * 0.5
			slow_ahead = c.speed < 2.0
			if not c.boxed and c.s > 9.0:
				c.boxed = true
				cleared.emit(c.flow)
			if c.speed > 0.0 or not c.still:
				_place(c)
			_touch(c)
			_spin(c, delta)
			c.horn -= step
			if c.horn < 0.0:
				c.horn = rng.randf_range(7.0, 16.0)
				if patience[c.flow] > 9.0 and directing and c.node.is_visible_in_tree():
					Sfx.play_at("horn%d" % (rng.randi() % 3), c.node.global_position, 0.5)
		spawn_in[l] -= delta
		if (directing or ambient) and spawn_in[l] < 0.0 and waiting < 8 and ahead > first_s(l) + 6.0 and cruise.unseen(at_s(l, first_s(l))) and cruise._clear_of_cars(at_s(l, first_s(l)), 8.0):
			spawn_in[l] = rng.randf_range(3.0, 7.0)
			_join(l, first_s(l) + 0.1, 6.0)
		for c: Dictionary in line:
			if c.s > last_s(l) - 2.0:
				cars.erase(c)
				cruise.adopt(c)


func solid_near(p: Vector3, r: float) -> bool:
	for c in cars:
		if c.node.global_position.distance_to(p) < r:
			return true
	return false
