extends Control

## Ornate gold filigree overlay for the Hogwarts student card.
## Draws corner flourishes, inner gilt lines, and a crest shield.

@export var gold: Color = Color(0.78, 0.62, 0.28, 0.95)
@export var gold_dark: Color = Color(0.42, 0.28, 0.08, 0.85)
@export var ink: Color = Color(0.28, 0.16, 0.08, 0.55)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if r.size.x < 8.0 or r.size.y < 8.0:
		return

	var inset := 10.0
	var inner := r.grow(-inset)
	_draw_double_rect(inner, gold, gold_dark)

	var tight := inner.grow(-7.0)
	draw_rect(tight, Color(gold.r, gold.g, gold.b, 0.28), false, 1.0)

	_draw_corner(inner.position, 0)
	_draw_corner(Vector2(inner.end.x, inner.position.y), 1)
	_draw_corner(Vector2(inner.position.x, inner.end.y), 2)
	_draw_corner(inner.end, 3)

	_draw_crest(Vector2(size.x * 0.5, 38.0))

func _draw_double_rect(rect: Rect2, outer_col: Color, inner_col: Color) -> void:
	draw_rect(rect, outer_col, false, 3.0)
	draw_rect(rect.grow(-4.0), inner_col, false, 1.25)

func _draw_corner(origin: Vector2, corner: int) -> void:
	var sx := 1.0 if corner == 0 or corner == 2 else -1.0
	var sy := 1.0 if corner == 0 or corner == 1 else -1.0
	var arm := 46.0
	var thick := 2.0

	draw_line(origin, origin + Vector2(arm * sx, 0), gold, thick)
	draw_line(origin, origin + Vector2(0, arm * sy), gold, thick)

	var mid := origin + Vector2(18.0 * sx, 18.0 * sy)
	draw_circle(mid, 3.2, gold)
	draw_circle(mid, 1.4, gold_dark)

	var petal_a := origin + Vector2(28.0 * sx, 8.0 * sy)
	var petal_b := origin + Vector2(8.0 * sx, 28.0 * sy)
	draw_line(mid, petal_a, gold, 1.4)
	draw_line(mid, petal_b, gold, 1.4)
	draw_circle(petal_a, 2.0, gold)
	draw_circle(petal_b, 2.0, gold)

	var diamond := PackedVector2Array([
		origin + Vector2(12.0 * sx, 0),
		origin + Vector2(18.0 * sx, 6.0 * sy),
		origin + Vector2(12.0 * sx, 12.0 * sy),
		origin + Vector2(6.0 * sx, 6.0 * sy),
	])
	draw_colored_polygon(diamond, Color(gold.r, gold.g, gold.b, 0.55))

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
