extends Control
## Visual-only keypad finish: brass corner ornaments and press-scale feedback.
## Attach to a full-screen Control beside the keypad panel. No game logic.

@export var panel_path: NodePath
@export var animate_buttons := true

const BRASS := Color(0.95, 0.72, 0.28, 0.95)
const BRASS_SHADOW := Color(0.12, 0.06, 0.02, 0.9)
const INNER_LINE := Color(0.67, 0.43, 0.13, 0.28)
const CORNER_LENGTH := 22.0
const CORNER_INSET := 4.0

var _panel: Control
var _tweens: Dictionary = {}


func _ready() -> void:
	_panel = _resolve_panel()
	if _panel == null:
		return
	_panel.resized.connect(queue_redraw)
	get_viewport().size_changed.connect(queue_redraw)
	if animate_buttons:
		_wire_buttons(_panel)
	queue_redraw()


func _resolve_panel() -> Control:
	if not panel_path.is_empty():
		return get_node_or_null(panel_path) as Control
	var parent := get_parent()
	if parent == null:
		return null
	return parent.get_node_or_null("KeypadPanel") as Control


func _draw() -> void:
	if _panel == null:
		return
	var rect := Rect2(_panel.position, _panel.size).grow(-CORNER_INSET)
	_draw_corners(rect, BRASS_SHADOW, CORNER_LENGTH, 5.0)
	_draw_corners(rect, BRASS, CORNER_LENGTH, 2.5)
	draw_rect(rect.grow(-6.0), INNER_LINE, false, 1.0, true)


func _draw_corners(rect: Rect2, color: Color, length: float, width: float) -> void:
	var tl := rect.position
	var tr := Vector2(rect.end.x, rect.position.y)
	var bl := Vector2(rect.position.x, rect.end.y)
	var br := rect.end
	draw_line(tl, tl + Vector2(length, 0), color, width, true)
	draw_line(tl, tl + Vector2(0, length), color, width, true)
	draw_line(tr, tr + Vector2(-length, 0), color, width, true)
	draw_line(tr, tr + Vector2(0, length), color, width, true)
	draw_line(bl, bl + Vector2(length, 0), color, width, true)
	draw_line(bl, bl + Vector2(0, -length), color, width, true)
	draw_line(br, br + Vector2(-length, 0), color, width, true)
	draw_line(br, br + Vector2(0, -length), color, width, true)
	for point in [tl, tr, bl, br]:
		draw_circle(point, 2.2, color)


func _wire_buttons(node: Node) -> void:
	for child in node.get_children():
		if child is Button:
			_wire_button(child)
		_wire_buttons(child)


func _wire_button(button: Button) -> void:
	button.pivot_offset = button.size * 0.5
	button.resized.connect(_update_pivot.bind(button))
	button.mouse_entered.connect(_animate_button.bind(button, 1.035, 0.08))
	button.mouse_exited.connect(_animate_button.bind(button, 1.0, 0.12))
	button.button_down.connect(_animate_button.bind(button, 0.955, 0.05))
	button.button_up.connect(_animate_button.bind(button, 1.035 if button.is_hovered() else 1.0, 0.08))


func _update_pivot(button: Button) -> void:
	button.pivot_offset = button.size * 0.5


func _animate_button(button: Button, target: float, duration: float) -> void:
	if not is_instance_valid(button):
		return
	var key := button.get_instance_id()
	if _tweens.has(key):
		var old: Tween = _tweens[key]
		if old != null and old.is_valid():
			old.kill()
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "scale", Vector2.ONE * target, duration)
	_tweens[key] = tween
