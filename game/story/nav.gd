class_name Nav
extends RefCounted
## Finds a way round the furniture of one place, on a grid made from its solid boxes.

const CELL := 0.3
var grid := AStarGrid2D.new()
var at: Vector3
var floor_y := 0.0


static func make(p: Place, y: float) -> Nav:
	var n := Nav.new()
	n.at = p.position
	n.floor_y = y
	var lo := Vector2(INF, INF)
	var hi := -lo
	for m: String in p.data.marks:
		var v: Array = p.data.marks[m]
		lo = lo.min(Vector2(v[0], v[2]))
		hi = hi.max(Vector2(v[0], v[2]))
	lo -= Vector2(4, 4)
	hi += Vector2(4, 4)
	n.grid.region = Rect2i(Vector2i((lo / CELL).floor()), Vector2i(((hi - lo) / CELL).ceil()))
	n.grid.cell_size = Vector2(CELL, CELL)
	n.grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	n.grid.update()
	for b: Array in p.data.solid:
		if b[0][1] < y + 1.5 and b[1][1] > y + 0.32:
			n._fill(Vector2(b[0][0], b[0][2]), Vector2(b[1][0], b[1][2]), 0.3)
	return n


func _fill(a: Vector2, b: Vector2, grow: float) -> void:
	var r := Rect2i(Vector2i(((a - Vector2(grow, grow)) / CELL).ceil()), Vector2i.ZERO)
	r.end = Vector2i(((b + Vector2(grow, grow)) / CELL).floor()) + Vector2i.ONE
	r = r.intersection(grid.region)
	if r.has_area():
		grid.fill_solid_region(r)


func _cell(p: Vector3) -> Vector2i:
	var c := Vector2i(((Vector2(p.x - at.x, p.z - at.z)) / CELL).round())
	c = c.clamp(grid.region.position, grid.region.end - Vector2i.ONE)
	if not grid.is_point_solid(c):
		return c
	for r in range(1, 9):
		var best := Vector2i.ZERO
		var near := INF
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				var q := c + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == r and grid.region.has_point(q) and not grid.is_point_solid(q) and Vector2(x, y).length() < near:
					near = Vector2(x, y).length()
					best = q
		if near < INF:
			return best
	return c


func path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	for c in grid.get_id_path(_cell(from), _cell(to), true):
		out.append(Vector3(c.x * CELL + at.x, from.y, c.y * CELL + at.z))
	out.append(to)
	return out
