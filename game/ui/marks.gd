class_name Marks
## The small shapes of the HUD and the map, all taken from one picture (tools/marks.py), so that the whole lot is a few draws.
## Anything that is drawn again in every frame has to use these: a shape drawn from code is a new buffer on the graphics card each time, which is slow on phones.

enum { DISC, RING, THICK, DIAMOND, ARROW, STAR, PLAIN, BAR }
const REACH := 0.92
static var tex: Texture2D


static func put(on: CanvasItem, what: int, p: Vector2, r: float, col: Color) -> void:
	if tex == null:
		tex = load("res://assets/ui/marks.png")
	var h := r / REACH
	on.draw_texture_rect_region(tex, Rect2(p.x - h, p.y - h, h * 2.0, h * 2.0), Rect2(what % 4 * 128, what / 4 * 128, 128, 128), col)


static func rect(on: CanvasItem, r: Rect2, col: Color) -> void:
	if tex == null:
		tex = load("res://assets/ui/marks.png")
	on.draw_texture_rect_region(tex, r, Rect2(2 * 128 + 32, 128 + 32, 64, 64), col)


## Leaves the drawing transform at zero.
static func turned(on: CanvasItem, what: int, p: Vector2, r: float, angle: float, col: Color) -> void:
	on.draw_set_transform(p, angle)
	put(on, what, Vector2.ZERO, r, col)
	on.draw_set_transform(Vector2.ZERO)


static func line(on: CanvasItem, a: Vector2, b: Vector2, w: float, col: Color) -> void:
	if tex == null:
		tex = load("res://assets/ui/marks.png")
	var h := w * 0.5 / REACH
	on.draw_set_transform(a, (b - a).angle())
	on.draw_texture_rect_region(tex, Rect2(0, -h, a.distance_to(b), h * 2.0), Rect2(3 * 128 + 32, 128, 64, 128), col)
	on.draw_set_transform(Vector2.ZERO)


## Joined lines with round corners.
static func way(on: CanvasItem, pts: PackedVector2Array, w: float, col: Color) -> void:
	for i in pts.size() - 1:
		line(on, pts[i], pts[i + 1], w, col)
	if col.a >= 1.0:
		for i in range(1, pts.size() - 1):
			put(on, DISC, pts[i], w * 0.5, col)
