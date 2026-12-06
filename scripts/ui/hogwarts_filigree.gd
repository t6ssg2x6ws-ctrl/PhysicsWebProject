extends Control

## Draws the house-specific foil tooling and the school shield.

@export var gold: Color = Color(0.78, 0.62, 0.28, 0.95)
@export var gold_dark: Color = Color(0.42, 0.28, 0.08, 0.85)
var house := "Gryffindor"
var binding := Color("4e1519")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func set_house(house_name: String, primary: Color, foil: Color, dark_foil: Color) -> void:
	house = house_name
	binding = primary.darkened(0.43)
	gold = foil
	gold_dark = dark_foil
	queue_redraw()

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if r.size.x < 8.0 or r.size.y < 8.0:
		return

	var inset := 10.0
	var inner := r.grow(-inset)
	_draw_double_rect(inner, gold, gold_dark)

	var tight := inner.grow(-7.0)
	draw_rect(tight, Color(gold.r, gold.g, gold.b, 0.28), false, 1.0)

	_draw_border_pattern(inner)
	_draw_corner(inner.position, Vector2(1, 1), 1.55)
	_draw_corner(Vector2(inner.end.x, inner.position.y), Vector2(-1, 1), 1.55)
	_draw_corner(Vector2(inner.position.x, inner.end.y), Vector2(1, -1), 1.0)
	_draw_corner(inner.end, Vector2(-1, -1), 1.0)

	_draw_crest(Vector2(size.x * 0.5, 38.0))
	_draw_clasp(Vector2(size.x * 0.5, size.y - 15.0))

func _draw_double_rect(rect: Rect2, outer_col: Color, inner_col: Color) -> void:
	draw_rect(rect, outer_col, false, 3.0)
	draw_rect(rect.grow(-4.0), inner_col, false, 1.25)

func _draw_border_pattern(inner: Rect2) -> void:
	var foil := Color(gold, 0.42)
	for x in range(85, int(inner.size.x) - 80, 15):
		for y in [inner.position.y - 4.0, inner.end.y + 4.0]:
			var center := Vector2(inner.position.x + x, y)
			var mark := PackedVector2Array([Vector2(-5, 0), Vector2(0, -2), Vector2(5, 0), Vector2(0, 2), Vector2(-5, 0)])
			draw_polyline(Transform2D(0.0, center) * mark, foil, 1.0, true)

func _draw_clasp(center: Vector2) -> void:
	for side in [-1.0, 1.0]:
		draw_set_transform(center, 0.0, Vector2(side, 1.0))
		_engrave_curve(Vector2(6, 0), Vector2(25, -18), Vector2(45, 9), Vector2(83, -3))
		_engrave_curve(Vector2(8, 2), Vector2(32, -8), Vector2(43, 12), Vector2(64, 2))
	draw_set_transform(center)
	var gem := PackedVector2Array([Vector2(0, -12), Vector2(9, 0), Vector2(0, 12), Vector2(-9, 0)])
	draw_colored_polygon(gem, binding)
	draw_polyline(gem + PackedVector2Array([gem[0]]), gold, 2.0, true)
	draw_line(Vector2(0, -8), Vector2(-6, 0), gold.lightened(0.3), 1.6, true)
	draw_set_transform(Vector2.ZERO)

func _draw_corner(origin: Vector2, direction: Vector2, width_scale: float) -> void:
	draw_set_transform(origin, 0.0, direction * Vector2(width_scale, 1.0))
	var contour := PackedVector2Array([Vector2(2, 2), Vector2(94, 2)])
	for step in range(1, 17):
		contour.append(Vector2(94, 2).bezier_interpolate(Vector2(40, 12), Vector2(16, 37), Vector2(2, 74), step / 16.0))
	draw_colored_polygon(contour, binding)
	_engrave_curve(Vector2(2, 74), Vector2(16, 37), Vector2(40, 12), Vector2(94, 2))
	_engrave_curve(Vector2(3, 69), Vector2(7, 25), Vector2(25, 7), Vector2(80, 3))
	match house:
		"Gryffindor":
			var sun := Vector2(16, 20)
			draw_circle(sun, 4.0, gold)
			for ray in 8:
				var angle := ray * TAU / 8.0
				var axis := Vector2.from_angle(angle)
				draw_line(sun + axis * 6.0, sun + axis * 11.0, gold, 1.4, true)
			_engrave_curve(Vector2(24, 37), Vector2(21, 22), Vector2(43, 21), Vector2(52, 9))
			_engrave_curve(Vector2(24, 37), Vector2(29, 19), Vector2(49, 24), Vector2(58, 8))
		"Hufflepuff":
			_engrave_curve(Vector2(8, 51), Vector2(20, 33), Vector2(35, 19), Vector2(58, 7))
			for leaf in 5:
				var tip := Vector2(14, 40) + Vector2(8, -7) * leaf
				_engrave_curve(tip, tip + Vector2(-5, -4), tip + Vector2(-5, -6), tip + Vector2(-2, -10))
				_engrave_curve(tip, tip + Vector2(8, 2), tip + Vector2(9, -3), tip + Vector2(12, -6))
		"Ravenclaw":
			var stars := PackedVector2Array([Vector2(9, 44), Vector2(20, 30), Vector2(16, 18), Vector2(43, 15), Vector2(57, 8)])
			draw_polyline(stars, gold, 1.15, true)
			for star in stars:
				draw_circle(star, 2.3, gold)
		"Slytherin":
			_engrave_curve(Vector2(8, 49), Vector2(12, 25), Vector2(22, 38), Vector2(31, 24))
			_engrave_curve(Vector2(31, 24), Vector2(42, 6), Vector2(21, 11), Vector2(21, 20))
			_engrave_curve(Vector2(21, 20), Vector2(24, 26), Vector2(47, 21), Vector2(56, 9))
			draw_circle(Vector2(56, 9), 2.6, gold)
	draw_set_transform(Vector2.ZERO)

func _engrave_curve(start: Vector2, handle_a: Vector2, handle_b: Vector2, end: Vector2) -> void:
	var points := PackedVector2Array()
	for step in 13:
		points.append(start.bezier_interpolate(handle_a, handle_b, end, step / 12.0))
	draw_polyline(points, gold_dark, 3.0, true)
	draw_polyline(points, gold, 1.35, true)

func _draw_crest(center: Vector2) -> void:
	var shield := PackedVector2Array([
		center + Vector2(0, -16),
		center + Vector2(14, -10),
		center + Vector2(16, 6),
		center + Vector2(0, 18),
		center + Vector2(-16, 6),
		center + Vector2(-14, -10),
	])
	draw_colored_polygon(shield, Color(0.28, 0.06, 0.05, 0.92))
	draw_polyline(shield + PackedVector2Array([shield[0]]), gold, 1.6, true)

	# Four house quadrants (scarlet, green, blue, gold)
	var q_size := Vector2(6.5, 6.5)
	draw_rect(Rect2(center + Vector2(-7, -8), q_size), Color(0.55, 0.05, 0.05, 0.95), true)
	draw_rect(Rect2(center + Vector2(0.5, -8), q_size), Color(0.08, 0.32, 0.18, 0.95), true)
	draw_rect(Rect2(center + Vector2(-7, -1), q_size), Color(0.10, 0.16, 0.38, 0.95), true)
	draw_rect(Rect2(center + Vector2(0.5, -1), q_size), Color(0.82, 0.64, 0.18, 0.95), true)
