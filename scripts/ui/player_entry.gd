extends Control

## Startup wizard registration screen.
## Prompts for the player's name before entering the castle and persists it
## onto CustomizationManager so the Hogwarts Student Namecard auto-fills it.

const MAIN_CASTLE_SCENE := "res://scenes/main.tscn"
const SoundFX := preload("res://scripts/audio/sound_fx.gd")
const WELCOME_HAT := preload("res://assets/models/wizard_hat.glb")
const WELCOME_POSITION := Vector3(0.0, 0.001, 3.82)
const WELCOME_FADE_SECONDS := 0.85

var restart_mode := false
var _lobby: Node3D
var _welcome_hat: Node3D
var _player_process_mode: ProcessMode
var _hud_process_mode: ProcessMode
var _entering := false

@onready var line_name: LineEdit = %LineName
@onready var validation_label: Label = %ValidationLabel
@onready var btn_start: Button = %BtnStart
@onready var btn_skip: Button = %BtnSkip


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	validation_label.text = ""
	if restart_mode:
		btn_skip.hide()
	elif CustomizationManager and not CustomizationManager.current_data.student_name.is_empty():
		line_name.text = CustomizationManager.current_data.student_name
	_setup_styling()
	btn_start.pressed.connect(_on_start_pressed)
	btn_skip.pressed.connect(_on_skip_pressed)
	line_name.text_submitted.connect(_on_name_submitted)
	line_name.text_changed.connect(_on_name_changed)
	line_name.grab_focus()
	_show_live_lobby.call_deferred()


func _show_live_lobby() -> void:
	# Keep the fallback artwork for instances embedded outside the startup flow.
	if not is_inside_tree() or get_tree().current_scene != self or is_instance_valid(_lobby):
		return
	_lobby = (load(MAIN_CASTLE_SCENE) as PackedScene).instantiate()
	get_tree().root.add_child(_lobby)
	var player = _lobby.player
	var hud = _lobby.hud
	_player_process_mode = player.process_mode
	_hud_process_mode = hud.process_mode
	player.process_mode = Node.PROCESS_MODE_DISABLED
	hud.process_mode = Node.PROCESS_MODE_DISABLED
	hud.hide()
	hud.controls_intro_timer.stop()
	player.position = WELCOME_POSITION
	player.rotation.y = PI
	player.head.rotation.x = 0.0
	player.wand_pivot.hide()
	player.reset_physics_interpolation()
	player.camera.make_current()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	# The welcome-screen hat sits on the archive bookcase until the handoff.
	_welcome_hat = WELCOME_HAT.instantiate() as Node3D
	_welcome_hat.position = Vector3(3.79, 2.57, 9.45)
	_welcome_hat.rotation.y = PI
	_welcome_hat.scale = Vector3.ONE * 0.78
	_lobby.add_child(_welcome_hat)
	var hat_light := OmniLight3D.new()
	hat_light.position = Vector3(-0.24, 0.64, 1.01)
	hat_light.light_color = Color("ffca87")
	hat_light.light_energy = 1.05
	hat_light.omni_range = 1.35
	_welcome_hat.add_child(hat_light)
	$LobbyBackdrop.hide()
	$LiveLobbyBlur.show()


func _exit_tree() -> void:
	if is_instance_valid(_lobby):
		_lobby.queue_free()


func _on_name_changed(_text: String) -> void:
	if not validation_label.text.is_empty():
		validation_label.text = ""


func _on_name_submitted(_text: String) -> void:
	_on_start_pressed()


func submit_name() -> bool:
	var entered_name := line_name.text.strip_edges()
	if entered_name.is_empty():
		SoundFX.play_ui(self, &"toast_warn", -7.0)
		validation_label.text = "Please enter a name to continue."
		line_name.grab_focus()
		return false
	if CustomizationManager:
		CustomizationManager.current_data.student_name = entered_name
		CustomizationManager.customization_changed.emit(CustomizationManager.current_data)
		CustomizationManager.save_current_character()
	SoundFX.play_ui(self, &"ui_confirm", -6.5)
	return true


func _on_start_pressed() -> void:
	if not _entering and submit_name():
		_enter_lobby(false)


func prepare_skip_mission() -> void:
	if line_name.text.strip_edges().is_empty():
		line_name.text = "Test Wizard"
	submit_name()
	GameManager.queue_skip_mission_on_load()


func _on_skip_pressed() -> void:
	if restart_mode or _entering:
		return
	SoundFX.play_ui(self, &"ui_click", -7.0)
	prepare_skip_mission()
	_enter_lobby(true)


func _enter_lobby(skip_mission: bool) -> void:
	_show_live_lobby()
	if not is_instance_valid(_lobby):
		get_tree().change_scene_to_file(MAIN_CASTLE_SCENE)
		return

	_entering = true
	line_name.editable = false
	line_name.release_focus()
	btn_start.disabled = true
	btn_skip.disabled = true
	var blur := $LiveLobbyBlur.material as ShaderMaterial
	var transition := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	transition.tween_property(self, "modulate:a", 0.0, WELCOME_FADE_SECONDS)
	transition.tween_property(blur, "shader_parameter/radius_px", 0.0, WELCOME_FADE_SECONDS)
	transition.tween_property(_welcome_hat, "scale", Vector3.ONE * 0.001, WELCOME_FADE_SECONDS)
	await transition.finished
	_finish_entry(skip_mission)


func _finish_entry(skip_mission: bool) -> void:
	# Promote the already-visible castle instead of loading a second one.
	var tree := get_tree()
	var lobby := _lobby
	_lobby = null
	_welcome_hat.queue_free()
	hide()
	tree.current_scene = lobby
	var player = lobby.player
	var hud = lobby.hud
	player.wand_pivot.show()
	player.process_mode = _player_process_mode
	hud.process_mode = _hud_process_mode
	hud.show()
	hud.controls_intro_timer.start()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	if skip_mission and GameManager.consume_pending_skip_mission():
		GameManager.request_skip_mission()
	elif not skip_mission:
		lobby.get_node("RoomAntechamber/LobbyRune").activate()
	queue_free()
	tree.scene_changed.emit()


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
