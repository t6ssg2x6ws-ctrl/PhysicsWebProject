class_name ColorSwatchButton
extends Button

## Color swatch button for selecting skin, eye, and hair colors.
## Renders a rounded color chip with selected outline and hover feedback.

signal swatch_selected(color_value: Color, swatch_id: String)

var swatch_color: Color = Color.WHITE
var swatch_id: String = ""
var is_active_selection: bool = false

func setup(p_id: String, p_name: String, p_color: Color) -> void:
	swatch_id = p_id
	swatch_color = p_color
	tooltip_text = p_name
	custom_minimum_size = Vector2(44, 44)
	focus_mode = Control.FOCUS_NONE
	
	_update_style()
	pressed.connect(_on_pressed)

func set_selected(selected: bool) -> void:
	is_active_selection = selected
	_update_style()

func _on_pressed() -> void:
	swatch_selected.emit(swatch_color, swatch_id)

func _update_style() -> void:
	var sb_normal = StyleBoxFlat.new()
	sb_normal.bg_color = swatch_color
	sb_normal.set_corner_radius_all(10)
	sb_normal.border_width_left = 3
	sb_normal.border_width_top = 3
	sb_normal.border_width_right = 3
	sb_normal.border_width_bottom = 3
	
	if is_active_selection:
		sb_normal.border_color = Color(0.35, 0.25, 0.20, 1.0) # Dark rich border
		sb_normal.shadow_size = 4
		sb_normal.shadow_color = Color(0, 0, 0, 0.25)
	else:
		sb_normal.border_color = Color(0.9, 0.85, 0.8, 0.8) # Subtle soft border
		sb_normal.shadow_size = 1
		sb_normal.shadow_color = Color(0, 0, 0, 0.1)
	
	var sb_hover = sb_normal.duplicate() as StyleBoxFlat
	sb_hover.border_color = Color(0.55, 0.40, 0.32, 1.0)
	sb_hover.shadow_size = 3
	
	add_theme_stylebox_override("normal", sb_normal)
	add_theme_stylebox_override("hover", sb_hover)
	add_theme_stylebox_override("pressed", sb_normal)
