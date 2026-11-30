extends Control

## Startup wizard registration screen.
## Prompts for the player's name before entering the castle and persists it
## onto CustomizationManager so the Hogwarts Student Namecard auto-fills it.

const MAIN_CASTLE_SCENE := "res://scenes/main.tscn"
const SoundFX := preload("res://scripts/audio/sound_fx.gd")

@onready var line_name: LineEdit = %LineName
@onready var validation_label: Label = %ValidationLabel
@onready var btn_start: Button = %BtnStart
@onready var btn_skip: Button = %BtnSkip


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	validation_label.text = ""
	if CustomizationManager and not CustomizationManager.current_data.student_name.is_empty():
		line_name.text = CustomizationManager.current_data.student_name
	_setup_styling()
	btn_start.pressed.connect(_on_start_pressed)
	btn_skip.pressed.connect(_on_skip_pressed)
	line_name.text_submitted.connect(_on_name_submitted)
	line_name.text_changed.connect(_on_name_changed)
	line_name.grab_focus()


func _on_name_changed(_text: String) -> void:
	if not validation_label.text.is_empty():
		validation_label.text = ""


func _on_name_submitted(_text: String) -> void:
	_on_start_pressed()


func submit_name() -> bool:
	var entered_name := line_name.text.strip_edges()
	if entered_name.is_empty():
		SoundFX.play_ui(self, &"toast_warn", -7.0)
		validation_label.text = "Please inscribe your wizard name before entering."
		line_name.grab_focus()
		return false
	if CustomizationManager:
		CustomizationManager.current_data.student_name = entered_name
		CustomizationManager.customization_changed.emit(CustomizationManager.current_data)
		CustomizationManager.save_current_character()
	SoundFX.play_ui(self, &"ui_confirm", -6.5)
	return true


func _on_start_pressed() -> void:
	if submit_name():
		get_tree().change_scene_to_file(MAIN_CASTLE_SCENE)


func prepare_skip_mission() -> void:
	if line_name.text.strip_edges().is_empty():
		line_name.text = "Test Wizard"
	submit_name()
	GameManager.queue_skip_mission_on_load()


func _on_skip_pressed() -> void:
	SoundFX.play_ui(self, &"ui_click", -7.0)
	prepare_skip_mission()
	get_tree().change_scene_to_file(MAIN_CASTLE_SCENE)


func _setup_styling() -> void:
	var sb_btn := StyleBoxFlat.new()
	sb_btn.bg_color = Color(0.42, 0.10, 0.08, 1.0)
	sb_btn.set_corner_radius_all(4)
	sb_btn.set_border_width_all(2)
	sb_btn.border_color = Color(0.82, 0.66, 0.28, 1.0)
	sb_btn.content_margin_left = 28
	sb_btn.content_margin_right = 28
	sb_btn.content_margin_top = 12
	sb_btn.content_margin_bottom = 12

	var sb_hover := sb_btn.duplicate() as StyleBoxFlat
	sb_hover.bg_color = Color(0.54, 0.14, 0.11, 1.0)

	btn_start.add_theme_stylebox_override("normal", sb_btn)
	btn_start.add_theme_stylebox_override("hover", sb_hover)
	btn_start.add_theme_stylebox_override("pressed", sb_btn)
	btn_start.add_theme_color_override("font_color", Color(0.96, 0.88, 0.58))
	btn_start.add_theme_color_override("font_hover_color", Color(1.0, 0.94, 0.70))
	btn_start.add_theme_color_override("font_pressed_color", Color(0.96, 0.88, 0.58))

	var sb_skip := StyleBoxFlat.new()
	sb_skip.bg_color = Color(0.90, 0.80, 0.58, 0.65)
	sb_skip.set_corner_radius_all(4)
	sb_skip.set_border_width_all(1)
	sb_skip.border_color = Color(0.42, 0.26, 0.10, 0.75)
	sb_skip.content_margin_left = 22
	sb_skip.content_margin_right = 22
	sb_skip.content_margin_top = 12
	sb_skip.content_margin_bottom = 12

	var sb_skip_hover := sb_skip.duplicate() as StyleBoxFlat
	sb_skip_hover.bg_color = Color(0.94, 0.86, 0.68, 0.85)

	btn_skip.add_theme_stylebox_override("normal", sb_skip)
	btn_skip.add_theme_stylebox_override("hover", sb_skip_hover)
	btn_skip.add_theme_stylebox_override("pressed", sb_skip)
	btn_skip.add_theme_color_override("font_color", Color(0.28, 0.14, 0.06))
	btn_skip.add_theme_color_override("font_hover_color", Color(0.18, 0.08, 0.03))
	btn_skip.add_theme_color_override("font_pressed_color", Color(0.18, 0.08, 0.03))
