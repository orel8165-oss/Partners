class_name Cruise
extends Node3D
## Everyday traffic on the whole grid of avenues and streets, the lights at the other junctions, and parked cars.
## Cars live around the camera. They only come and go where nobody can see it, and cars that leave the mission's own routes carry on here.

const GAP := 12.0            ## from the middle of a junction to the stop line
const NEAR := 90.0
const FAR := 260.0
const CYCLE := 26.0

var traffic: Traffic
var city: City
var others: Array[Node3D] = []   ## the player's car and the ambulance
var cars: Array[Dictionary] = []
## False during the mission: Mercy Avenue and the streets that touch it belong to the story.
var free := false
var dark := false
var clock := 0.0
var tick := 0
var spawn_in := 0.0
var rng := RandomNumberGenerator.new()
var avenues: Array = []
var streets: Array = []
var boxes := {}                  ## junction -> cars inside it
var lenses := {}                 ## junction -> material of its lights
var count := 0


func _ready() -> void:
	rng.seed = 77
	avenues = city.layout.avenues
	streets = city.layout.streets
	_masts()
	_parked()


func wanted() -> int:
	if dark:
		return [6, 8, 10][Settings.quality()]
	return [16, 24, 30][Settings.quality()] if free else [8, 12, 16][Settings.quality()]


func clear() -> void:
	for c in cars:
		c.node.queue_free()
	cars.clear()
	boxes.clear()
	clock = 0.0
	spawn_in = 0.0
	count = 0


# the grid

func node_at(n: Vector2i) -> Vector3:
	return City.at(avenues[n.x], streets[n.y])


func _ok(n: Vector2i) -> bool:
	return n.x >= 0 and n.y >= 0 and n.x < avenues.size() and n.y < streets.size()


func _open(a: Vector2i, b: Vector2i) -> bool:
	if not _ok(b):
		return false
	if free:
		return true
	# the middle avenue, the streets into it, and the four corners where the mission's queues turn
	for n: Vector2i in [a, b]:
		if n.x == 2 or (n.y in [1, 2] and n.x in [1, 3]):
			return false
	# and the ways that only lead into those corners
	if b.x in [0, 4] and b.y < a.y and b.y <= 2:
		return false
	return not (b.y == 0 and b.x in [1, 3])


## A point on the way from junction a to junction b, in the right-hand lane. s runs from stop line to stop line.
func lane_point(a: Vector2i, b: Vector2i, s: float) -> Vector3:
	var x0: float = avenues[a.x]
	var z0: float = streets[a.y]
	if a.x == b.x:
		var d := signf(streets[b.y] - z0)
		return City.at(x0 - d * 1.9, z0 + d * (GAP + s))
	var e := signf(avenues[b.x] - x0)
	return City.at(x0 + e * (GAP + s), z0 + e * 3.0)


func edge_len(a: Vector2i, b: Vector2i) -> float:
	return (absf(avenues[a.x] - avenues[b.x]) if a.y == b.y else absf(streets[a.y] - streets[b.y])) - GAP * 2.0


func _turn(c: Dictionary, k: float) -> Vector3:
	var p := lane_point(c.a, c.b, edge_len(c.a, c.b))
	var q := lane_point(c.b, c.n, 0.0)
	var mid := (p + q) * 0.5
	if (c.a.x == c.b.x) != (c.b.x == c.n.x):
		mid = Vector3(p.x, 0, q.z) if c.a.x == c.b.x else Vector3(q.x, 0, p.z)
	return p.lerp(mid, k).lerp(mid.lerp(q, k), k)


func _turn_len(c: Dictionary) -> float:
	var p := lane_point(c.a, c.b, edge_len(c.a, c.b))
	var q := lane_point(c.b, c.n, 0.0)
	return p.distance_to(q) * (1.0 if (c.a.x == c.b.x) == (c.b.x == c.n.x) else 1.15)


## Where the car will be d metres further on.
func _ahead(c: Dictionary, d: float) -> Vector3:
	var s: float = c.s + d
	var p: Vector3
	if s < c.long:
		p = lane_point(c.a, c.b, s)
	elif s < c.long + c.bend:
		p = _turn(c, (s - c.long) / c.bend)
	else:
		p = lane_point(c.b, c.n, s - c.long - c.bend)
	return p + (c.off as Vector3) * clampf(1.0 - d / 12.0, 0.0, 1.0)


func _pick(a: Vector2i, b: Vector2i) -> Vector2i:
	var list: Array[Vector2i] = []
	var on := b + (b - a)
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if b + d != a and _open(b, b + d):
			list.append(b + d)
			if b + d == on:
				list.append(on)
	if list.is_empty():
		# a car that came out of the mission's streets may pass through them once more to get away
		for d: Vector2i in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
			if b + d != a and _ok(b + d) and (b + d).x != 2:
				list.append(b + d)
	return list[rng.randi() % list.size()] if not list.is_empty() else a


func _enter(c: Dictionary, a: Vector2i, b: Vector2i, s: float) -> void:
	c.a = a
	c.b = b
	c.n = _pick(a, b)
	c.s = s
	c.long = edge_len(a, b)
	c.bend = _turn_len(c)


## Takes over a car that is already driving, without moving it.
func adopt(c: Dictionary) -> void:
	var p: Vector3 = c.node.position
	var f: Vector3 = c.node.basis.z
	var along := Vector2i(0, int(signf(f.z))) if absf(f.z) > absf(f.x) else Vector2i(int(signf(f.x)), 0)
	var best := 1e9
	var ea := Vector2i.ZERO
	var eb := Vector2i.ZERO
	for i in avenues.size():
		for j in streets.size():
			var a := Vector2i(i, j)
			var b := a + Vector2i(along.x, -along.y)  # streets are listed from south to north
			if not _ok(b):
				continue
			var m := lane_point(a, b, clampf((p - lane_point(a, b, 0.0)).dot(Vector3(along.x, 0, along.y)), 0.0, edge_len(a, b)))
			if m.distance_to(p) < best:
				best = m.distance_to(p)
				ea = a
				eb = b
	c.line = -1
	c.flow = -1
	c.erase("away")
	c["off"] = Vector3.ZERO
	c["stuck"] = 0.0
	c["in_box"] = false
	c["room"] = 60.0
	c["sign"] = count
	_enter(c, ea, eb, clampf((p - lane_point(ea, eb, 0.0)).dot(Vector3(along.x, 0, along.y)), 0.0, edge_len(ea, eb)))
	c.off = p - _ahead(c, 0.0)
	count += 1
	cars.append(c)


# coming and going

## True when the camera cannot see a car there.
func unseen(p: Vector3, long := 2.6) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null or not is_visible_in_tree():
		return true
	var d := p - cam.global_position
	if d.length() > 236.0:
		return true
	var size := get_viewport().get_visible_rect().size
	var half := atan(tan(deg_to_rad(cam.fov * 0.5)) * size.length() / size.y) + 0.1
	if d.length() > 14.0 and d.angle_to(-cam.global_basis.z) > half + atan(long / d.length()):
		return true
	var space := get_world_3d().direct_space_state
	var side := d.cross(Vector3.UP).normalized() * long
	for o: Vector3 in [Vector3(0, 1.5, 0), side + Vector3(0, 1.5, 0), Vector3(0, 1.5, 0) - side]:
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, p + o, 1)).is_empty():
			return false
	return true


func _clear_of_cars(p: Vector3, r: float) -> bool:
	for list: Array in [cars, traffic.cars]:
		for c: Dictionary in list:
			if c.node.position.distance_squared_to(p) < r * r:
				return false
	for o in others:
		if o.visible and o.global_position.distance_squared_to(p) < r * r:
			return false
	for a in traffic.people:
		if a.visible and a.global_position.distance_squared_to(p) < r * r:
			return false
	return true


func _spawn(anywhere := false) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return false
	var at := cam.global_position
	if not is_visible_in_tree():
		at = others[0].global_position
	for _try in 4:
		var a := Vector2i(rng.randi() % avenues.size(), rng.randi() % streets.size())
		var b: Vector2i = a + [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)][rng.randi() % 4]
		if not _ok(b) or not _open(a, b):
			continue
		var s := rng.randf_range(4.0, edge_len(a, b) - 12.0)
		var p := lane_point(a, b, s)
		var d := p.distance_to(at)
		if d > FAR - 30.0 or (d < (30.0 if anywhere else NEAR)) or not _clear_of_cars(p, 13.0) or not (anywhere or unseen(p)):
			continue
		var c := traffic._car("bus" if free and rng.randf() < 0.06 else "")
		var dir := lane_point(a, b, s + 1.0) - p
		c.node.position = p
		c.node.rotation.y = atan2(dir.x, dir.z)
		c.speed = 6.0
		c.top = rng.randf_range(8.5, 11.5)
		adopt(c)
		c.node.reset_physics_interpolation()
		return true
	return false


## Fills the streets at once, for the moment after a cut.
func fill() -> void:
	for _i in 200:
		if cars.size() >= wanted():
			return
		_spawn(true)


# lights

## 0 when the avenue may go, 1 when the street may go, -1 in between.
func phase(n: Vector2i) -> int:
	var t := fposmod(clock + n.x * 7.0 + n.y * 5.0, CYCLE)
	return 0 if t < 11.0 else (-1 if t < 14.0 else (1 if t < 23.0 else -1))


func _may_go(c: Dictionary) -> bool:
	var axis := 0 if c.a.x == c.b.x else 1
	if phase(c.b) != axis:
		return false
	# turning left crosses the other direction, so the two never share the junction
	var left := _left(c)
	for o: Dictionary in boxes.get(c.b, []):
		if o.a == c.a:
			continue
		if (o.a.x == o.b.x) != (c.a.x == c.b.x) or left or _left(o):
			return false
	# no entering when there is no room on the other side
	for o in cars:
		if o.a == c.b and o.b == c.n and not o.in_box and o.s < c.len + o.len * 0.5 + 3.0 and o.speed < 3.0:
			return false
	return true


func _left(c: Dictionary) -> bool:
	var i: Vector2i = c.b - c.a
	var o: Vector2i = c.n - c.b
	return i.x * o.y - i.y * o.x > 0


func _masts() -> void:
	for i in avenues.size():
		if i == 2:
			continue
		for j in streets.size():
			lenses[Vector2i(i, j)] = null
	var list: Array = []
	for n: Vector2i in lenses:
		for dir: float in [-1.0, 1.0]:
			# no mast for a direction nobody comes from
			if (n.y == 0 and dir > 0.0) or (n.y == streets.size() - 1 and dir < 0.0):
				pass
			list.append([n, Transform3D(Basis(Vector3.UP, 0.0 if dir < 0.0 else PI), Vector3(avenues[n.x] - dir * 7.6, 0.15, streets[n.y] + dir * 8.4))])
	lenses = Signals.build(self, list)
	lenses[Vector2i(2, 0)] = Signals.build(self, [[Vector2i(2, 0), Transform3D(Basis(Vector3.UP, PI), Vector3(-7.6, 0.15, streets[0] + 8.4))]])[Vector2i(2, 0)]


func _show_lights() -> void:
	for n: Vector2i in lenses:
		(lenses[n] as ShaderMaterial).set_shader_parameter("state", float(Signals.OFF if dark else (Signals.GO if phase(n) == 0 else Signals.STOP)))


var parked: Array = []


## Parked cars make room for a car that the story puts there, and come back afterwards.
func make_room(at: Vector3) -> void:
	for p: Array in parked:
		var near: bool = p[0].position.distance_squared_to(at) < 60.0
		p[0].visible = not near
		p[1].set_deferred("disabled", near)


func _parked() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var body := StaticBody3D.new()
	body.collision_layer = 4
	body.collision_mask = 0
	add_child(body)
	# loads the bus now, so the first one does not make the game stutter
	var bus := Mats.vehicle_node("bus", Color.WHITE)
	bus.visible = false
	add_child(bus)
	for p: Array in city.layout.parked:
		var k: String = ["sedan", "hatch", "suv", "sedan", "van"][r.randi() % 5]
		var m := Mats.vehicle_node(k, Color(Traffic.PAINT[r.randi() % Traffic.PAINT.size()]))
		m.position = Vector3(p[0], 0, p[1])
		m.rotation.y = 0.0 if p[2] == 0 else PI
		m.visibility_range_end = 150.0
		add_child(m)
		var s := CollisionShape3D.new()
		var x := BoxShape3D.new()
		x.size = Vector3(Traffic.WIDE[k], 1.5, Traffic.LEN[k])
		s.shape = x
		s.position = m.position + Vector3(0, 0.95, 0)
		body.add_child(s)
		parked.append([m, s])


# driving

## Free metres in front of the bumper before another vehicle.
func _car_ahead(c: Dictionary) -> float:
	var at: Vector3 = c.node.position
	var nose: float = c.len * 0.5
	var reach: float = nose + 7.0 + c.speed * 1.6
	var mine: float = Traffic.WIDE[c.kind] * 0.5
	var best := reach
	var list: Array = []
	for group: Array in [cars, traffic.cars]:
		for o: Dictionary in group:
			if not is_same(o, c) and o.node.position.distance_squared_to(at) < (reach + 7.0) * (reach + 7.0):
				list.append([o.node.position, o.node.basis.z, o.len, Traffic.WIDE[o.kind]])
	for o in others:
		if o.visible and o.global_position.distance_squared_to(at) < (reach + 7.0) * (reach + 7.0):
			list.append([o.global_position, o.global_basis.z, 5.6, 2.0])
	for o: Array in list:
		# somebody behind is not in the way
		if ((o[0] as Vector3) - at).dot(c.node.basis.z) < 0.0:
			continue
		var d := nose - 0.5
		while d < best:
			var q := _ahead(c, d) - (o[0] as Vector3)
			var f := absf(q.dot(o[1]))
			var side := absf(q.dot((o[1] as Vector3).cross(Vector3.UP)))
			if f < o[2] * 0.5 + 0.3 and side < o[3] * 0.5 + mine * 0.85:
				best = d
				break
			d += 1.0
	return 60.0 if best >= reach else best - nose - 1.6


func _physics_process(delta: float) -> void:
	tick += 1
	clock += delta
	if tick % 12 == 0:
		_show_lights()
	spawn_in -= delta
	if spawn_in < 0.0:
		spawn_in = 0.25
		if cars.size() < wanted():
			_spawn()
	var cam := get_viewport().get_camera_3d()
	var eye := cam.global_position if cam and is_visible_in_tree() else others[0].global_position
	for i in range(cars.size() - 1, -1, -1):
		var c := cars[i]
		if (tick + int(c.sign)) % 6 == 0:
			c.room = _car_ahead(c)
		if (tick + int(c.sign)) % 40 == 0:
			c.stuck = c.stuck + 1.0 if c.speed < 0.3 else 0.0
			var d: float = c.node.position.distance_to(eye)
			if (d > FAR or (c.stuck > 60.0 and d > 40.0)) and unseen(c.node.position, c.len * 0.5 + 0.5):
				_leave_box(c)
				c.node.queue_free()
				cars.remove_at(i)
				continue
		traffic._look_round(c, int(c.sign))
		_drive(c, delta)


func _leave_box(c: Dictionary) -> void:
	for n: Vector2i in boxes:
		(boxes[n] as Array).erase(c)


func _drive(c: Dictionary, delta: float) -> void:
	var nose: float = c.len * 0.5
	var want: float = c.top
	var to_line: float = c.long - c.s - nose
	if not c.in_box and to_line < 30.0:
		if to_line < 1.2 + c.speed * 0.25 and c.room > 3.0 and _may_go(c):
			c.in_box = true
			if not boxes.has(c.b):
				boxes[c.b] = []
			(boxes[c.b] as Array).append(c)
		else:
			# roll up to a green light, and brake for a red one
			var stop := maxf(to_line - 0.4, 0.0)
			want = minf(want, sqrt(stop * 2.0 * 2.6))
			if to_line > 1.2 + c.speed * 0.25 and phase(c.b) == (0 if c.a.x == c.b.x else 1):
				want = maxf(want, 4.5)
	if c.in_box or to_line < 10.0:
		if (c.a.x == c.b.x) != (c.b.x == c.n.x):
			want = minf(want, 5.5)
	want = minf(want, sqrt(maxf(c.room, 0.0) * 2.0 * 3.2))
	var from: float = c.s
	want = traffic._mind_people(c, traffic._person_ahead(c, func(d: float) -> Vector3: return _ahead(c, d)), want, delta)
	c.speed = move_toward(c.speed, want, delta * (3.2 if want > c.speed else 11.0))
	c.s = from + c.speed * delta
	c.room -= c.speed * delta
	c.off = (c.off as Vector3) * exp(-delta * clampf(c.speed * 0.4, 0.0, 2.0))
	if c.s > c.long + c.bend:
		# out of the junction, on to the next street
		var rest: float = c.s - c.long - c.bend
		var was: Vector3 = c.off
		_enter(c, c.b, c.n, rest)
		c.off = was
	if c.in_box and c.s > nose + 1.0 and c.s < c.long - nose - 4.0:
		c.in_box = false
		_leave_box(c)
	c.node.position = _ahead(c, 0.0)
	var f := _ahead(c, 1.4) - _ahead(c, 0.0)
	c.node.rotation.y = lerp_angle(c.node.rotation.y, atan2(f.x, f.z), 1.0 - exp(-delta * maxf(c.speed, 0.0) * 1.3))
	traffic._touch(c)
	traffic._spin(c, delta)


# finding the way

## The way along the streets from one place to another, as points on the ground. Used by the map.
func route(from: Vector3, to: Vector3) -> PackedVector3Array:
	var a := _snap(from)
	var b := _snap(to)
	var out := PackedVector3Array([from, a[0]])
	if a[1] == b[1] and a[2] == b[2]:
		out.append_array([b[0], to])
		return out
	var best := 1e9
	var ends := [a[1], b[1]]
	for p: Vector2i in [a[1], a[2]]:
		for q: Vector2i in [b[1], b[2]]:
			var d: float = (a[0] as Vector3).distance_to(node_at(p)) + node_at(p).distance_to(Vector3(node_at(q).x, 0, node_at(p).z)) + absf(node_at(p).z - node_at(q).z) + node_at(q).distance_to(b[0])
			if d < best:
				best = d
				ends = [p, q]
	var n: Vector2i = ends[0]
	var goal: Vector2i = ends[1]
	var pts: Array[Vector2i] = [n]
	# carry on in the direction of travel first, then turn once
	var first_z: bool = (a[1] as Vector2i).x == (a[2] as Vector2i).x
	for turn in 2:
		while (n.y != goal.y) if (turn == 0) == first_z else (n.x != goal.x):
			n += Vector2i(0, signi(goal.y - n.y)) if (turn == 0) == first_z else Vector2i(signi(goal.x - n.x), 0)
			pts.append(n)
	for p in pts:
		_follow(out, node_at(p))
	_follow(out, b[0])
	out.append(to)
	return out


## Adds a point, with more in between where Mercy Avenue bends.
static func _follow(out: PackedVector3Array, p: Vector3) -> void:
	var a := out[-1]
	var n := int(absf(p.z - a.z) / 15.0) if absf(p.x) < 20.0 and absf(a.x) < 20.0 else 0
	for i in range(1, n + 1):
		out.append(City.at(0, lerpf(a.z, p.z, i / float(n + 1))))
	out.append(p)


## The nearest point on a street, and the two junctions it lies between.
func _snap(p: Vector3) -> Array:
	var best := 1e9
	var out := []
	for i in avenues.size():
		var z := clampf(p.z, streets[-1], streets[0])
		if i == 2 and p.z < streets[-1]:
			z = p.z
		var q := City.at(avenues[i], z)
		q.y = 0.0
		var d := Vector2(p.x - q.x, p.z - q.z).length()
		if d < best:
			best = d
			var j := clampi(int((streets[0] - z) / 115.0), 0, streets.size() - 2)
			out = [q, Vector2i(i, j), Vector2i(i, j + 1)]
	for j in streets.size():
		var x := clampf(p.x, avenues[0], avenues[-1])
		var d := Vector2(p.x - x, p.z - streets[j]).length()
		if d < best - 0.5:
			best = d
			var i := 0
			while i < avenues.size() - 2 and x > avenues[i + 1]:
				i += 1
			out = [Vector3(x, 0, streets[j]), Vector2i(i, j), Vector2i(i + 1, j)]
	return out
