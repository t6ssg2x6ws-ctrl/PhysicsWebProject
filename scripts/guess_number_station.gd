extends Interactable
## Single-round horror number trial. The existing 3D keypad keys receive
## lightweight Area3D hit targets at runtime; the on-screen keypad and physical
## keyboard call the same press_button() function.

signal game_finished(won: bool)
signal button_pressed(action: String)
signal input_changed(current_input: String, attempts_left: int)
signal guess_submitted(guess: int, was_correct: bool, attempts_left: int)
signal station_completed(station_id: String)

@export var step_number: int = 4
@export var station_id: String = "guess_spell"
@export var station_title: String = "Guess the Number"
@export var house_name: String = "Hufflepuff"
@export var station_hint: String = "Guess the secret number from 1 to 100 in three attempts."
@export var accent_color: Color = Color(0.85, 0.08, 0.12)
@export var press_depth: float = 0.008
@export var press_duration: float = 0.12

const ATTEMPTS_PER_GAME := 3
const NUMBER_MINIMUM := 1
const NUMBER_MAXIMUM := 100
const INTERACTION_RANGE := 3.4
const ACTION_BY_NODE: Dictionary = {
	"K_0": "0", "K_1": "1", "K_2": "2", "K_3": "3", "K_4": "4",
	"K_5": "5", "K_6": "6", "K_7": "7", "K_8": "8", "K_9": "9",
	"K_A": "hint", "K_B": "clear", "K_C": "confirm", "K_D": "restart",
	"K_Star": "clear", "K_Hash": "hint",
}
const ACTION_LABELS: Dictionary = {
	"0": "0", "1": "1", "2": "2", "3": "3", "4": "4",
	"5": "5", "6": "6", "7": "7", "8": "8", "9": "9",
	"clear": "CLEAR", "hint": "HINT", "confirm": "CONFIRM", "restart": "RESTART", "delete": "DELETE",
}
const ACTION_ORDER: Array[String] = [
	"1", "2", "3", "clear", "4", "5", "6", "hint",
	"7", "8", "9", "confirm", "restart", "0",
]
var attempts_left: int = ATTEMPTS_PER_GAME
var secret_number: int = 1
var has_generated_secret: bool = false
var current_input: String = ""
var current_hint: String = "Press H or click HINT to request a clue."
var last_result: String = "WAITING"
var hint_requested: bool = false
var keypad_active: bool = false
var popup_active: bool = false
var game_won: bool = false
var game_lost: bool = false

var oled_text: Label3D
var audio_player: AudioStreamPlayer3D
var click_stream: AudioStream
var correct_stream: AudioStream
var wrong_stream: AudioStream
var button_visuals: Dictionary = {}
var base_positions: Dictionary = {}
var press_tweens: Dictionary = {}

var ui_layer: CanvasLayer
var ui_panel: PanelContainer
var input_display: Label
var round_display: Label
var difficulty_display: Label
var attempts_display: Label
var hint_display: Label
var result_display: Label
var completed_display: Label
var status_display: Label
var popup_overlay: Control
var popup_panel: PanelContainer
var popup_title: Label
var popup_message: Label
var popup_button: Button
var warning_flash: ColorRect
var flicker_tween: Tween


func _ready() -> void:
	randomize()
	add_to_group("guess_number_stations")
	oled_text = get_node_or_null("ConsoleSlope/OledBezel/OledText") as Label3D
	if oled_text:
		oled_text.font_size = 10
		_set_screen_color(Color(1.0, 0.16, 0.2))
	_register_existing_keys()
	_ensure_sounds()
	_build_game_interface()
	_build_alert_interface()
	_generate_secret_number()
	_begin_round()
	_refresh_displays()


func _process(_delta: float) -> void:
	if keypad_active and not popup_active and not game_won and not game_lost:
		if randf() < 0.035:
			_set_screen_color(Color(0.62, 0.035, 0.07))
		else:
			_set_screen_color(Color(1.0, 0.16, 0.2))


func get_prompt() -> String:
	return "PRESS E TO INTERACT"


func interact(player: Node3D) -> void:
	if not is_instance_valid(player) or player.global_position.distance_to(global_position) > INTERACTION_RANGE:
		return
	if GameManager.state == GameManager.MissionState.TRAPPED_IN_ROOM2:
		GameManager.emit_signal(
			"notification_requested",
			"CHAMBER TRIALS SEALED",
			"Inspect the Enchanted Lectern in the center of the chamber to begin the step-by-step trials.",
			Color(0.92, 0.25, 0.28)
		)
		return
	if GameManager.state != GameManager.MissionState.MISSION_ACTIVE:
		GameManager.emit_signal(
			"notification_requested",
			"STEP %d — %s" % [step_number, station_title.to_upper()],
			station_hint,
			accent_color
		)
		return
	if keypad_active:
		return
	keypad_active = true
	GameManager.is_modal_open = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	ui_layer.visible = true
	_refresh_displays()
	GameManager.emit_signal("mission_station_interacted", station_id, step_number, station_title)


func _input(event: InputEvent) -> void:
	if not keypad_active:
		return
	if popup_active:
		if event is InputEventKey:
			if event.pressed and not event.echo and _action_for_key(event as InputEventKey) == "restart":
				restart_game()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var action := _action_for_key(event as InputEventKey)
		if not action.is_empty():
			press_button(action)
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("pause"):
		_close_station()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not keypad_active or popup_active:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		# GUI Buttons get first refusal. Only clicks left unhandled reach the 3D raycast.
		_click_3d_key(event.position)


func _action_for_key(event: InputEventKey) -> String:
	var code := event.physical_keycode
	if code == KEY_NONE:
		code = event.keycode
	match code:
		KEY_0, KEY_KP_0: return "0"
		KEY_1, KEY_KP_1: return "1"
		KEY_2, KEY_KP_2: return "2"
		KEY_3, KEY_KP_3: return "3"
		KEY_4, KEY_KP_4: return "4"
		KEY_5, KEY_KP_5: return "5"
		KEY_6, KEY_KP_6: return "6"
		KEY_7, KEY_KP_7: return "7"
		KEY_8, KEY_KP_8: return "8"
		KEY_9, KEY_KP_9: return "9"
		KEY_C: return "clear"
		KEY_H: return "hint"
		KEY_O: return "confirm"
		KEY_R: return "restart"
		KEY_BACKSPACE, KEY_DELETE: return "delete"
		KEY_ENTER, KEY_KP_ENTER: return "confirm"
	return ""


## Shared entry point for physical keys, mouse UI buttons, and 3D keypad hits.
func press_button(action: String) -> void:
	if not keypad_active or popup_active:
		return
	if action != "restart" and (game_won or game_lost):
		return
	if action == "restart" and game_won:
		return
	if not ACTION_LABELS.has(action) or action == "":
		return
	if OS.is_debug_build():
		print("[GuessNumber] Keypad action: %s" % action)
	button_pressed.emit(action)
	_animate_button(action)
	_play_sound(click_stream)
	match action:
		"clear": _clear_input()
		"delete": _delete_last_digit()
		"hint": _request_hint()
		"confirm": _confirm_guess()
		"restart": restart_game()
		_:
			if action.length() == 1 and action >= "0" and action <= "9":
				_enter_digit(action)


func restart_game() -> void:
	game_won = false
	game_lost = false
	popup_active = false
	popup_overlay.visible = false
	warning_flash.visible = false
	if flicker_tween and flicker_tween.is_running():
		flicker_tween.kill()
	popup_title.modulate.a = 1.0
	_generate_secret_number()
	_begin_round()
	_refresh_displays()
	if keypad_active:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _generate_secret_number() -> void:
	var new_secret := randi_range(NUMBER_MINIMUM, NUMBER_MAXIMUM)
	if has_generated_secret and new_secret == secret_number:
		new_secret = NUMBER_MINIMUM if new_secret == NUMBER_MAXIMUM else new_secret + 1
	secret_number = new_secret
	has_generated_secret = true


func _begin_round() -> void:
	attempts_left = ATTEMPTS_PER_GAME
	current_input = ""
	hint_requested = false
	last_result = "WAITING"
	current_hint = "Press H for a clue."
	status_display.text = "THE KEYPAD IS LISTENING."
	input_changed.emit(current_input, attempts_left)
	_refresh_displays()


func _enter_digit(digit: String) -> void:
	if current_input.length() >= 3:
		status_display.text = "THREE DIGITS MAXIMUM."
		_refresh_displays()
		return
	current_input += digit
	last_result = "WAITING"
	status_display.text = "NUMBER ENTERED."
	input_changed.emit(current_input, attempts_left)
	_refresh_displays()


func _clear_input() -> void:
	current_input = ""
	last_result = "WAITING"
	status_display.text = "INPUT CLEARED."
	input_changed.emit(current_input, attempts_left)
	_refresh_displays()


func _delete_last_digit() -> void:
	if current_input.is_empty():
		return
	current_input = current_input.substr(0, current_input.length() - 1)
	last_result = "WAITING"
	status_display.text = "LAST DIGIT REMOVED."
	input_changed.emit(current_input, attempts_left)
	_refresh_displays()


func _request_hint() -> void:
	if hint_requested:
		status_display.text = "THE CLUE HAS ALREADY BEEN GIVEN."
		_refresh_displays()
		return
	hint_requested = true
	current_hint = "The secret number is %s." % ("EVEN" if secret_number % 2 == 0 else "ODD")
	status_display.text = "A CLUE LEAKS THROUGH THE STATIC."
	_refresh_displays()
	_play_sound(wrong_stream)


func _confirm_guess() -> void:
	if current_input.is_empty():
		status_display.text = "ENTER A NUMBER FIRST."
		_refresh_displays()
		return
	var guess := int(current_input)
	current_input = ""
	if guess == secret_number:
		last_result = "CORRECT! ACCESS GRANTED"
		status_display.text = "CORRECT! ACCESS GRANTED"
		_play_sound(correct_stream)
		game_won = true
		input_changed.emit(current_input, attempts_left)
		guess_submitted.emit(guess, true, attempts_left)
		_refresh_displays()
		station_completed.emit(station_id)
		game_finished.emit(true)
		_show_victory_popup()
		return

	attempts_left -= 1
	input_changed.emit(current_input, attempts_left)
	var direction_result := "TOO HIGH!" if guess > secret_number else "TOO LOW!"
	last_result = direction_result
	status_display.text = "%s THE ROOM TIGHTENS AROUND YOU." % direction_result
	_play_sound(wrong_stream)
	guess_submitted.emit(guess, false, attempts_left)
	_show_warning_effect()
	if attempts_left <= 0:
		game_lost = true
		last_result = "%s FAILED! ACCESS DENIED" % direction_result
		status_display.text = "FAILED! ACCESS DENIED"
	_refresh_displays()
	if attempts_left <= 0:
		_show_game_over_popup()


func _show_warning_effect() -> void:
	warning_flash.visible = true
	warning_flash.modulate.a = 0.0
	var tween := create_tween()
	for _pulse in range(2):
		tween.tween_property(warning_flash, "modulate:a", 0.5, 0.07)
		tween.tween_property(warning_flash, "modulate:a", 0.0, 0.12)
	tween.tween_callback(func(): warning_flash.visible = false)
	GameManager.emit_signal("camera_shake_requested", 0.12, 0.24)


func _show_victory_popup() -> void:
	_show_popup("CONGRATULATIONS!", "YOU HAVE SURVIVED THE TEST.", "CONTINUE", true)


func _show_game_over_popup() -> void:
	game_lost = true
	_show_popup("GAME OVER!", "YOU FAILED!\nTHE DARKNESS HAS CLAIMED YOU.", "RESTART", false)
	GameManager.emit_signal("camera_shake_requested", 0.28, 0.55)
	_play_sound(wrong_stream)


func _show_popup(title_text: String, message_text: String, button_text: String, victory: bool) -> void:
	popup_active = true
	GameManager.is_modal_open = true
	popup_title.text = title_text
	popup_message.text = message_text
	popup_button.text = button_text
	popup_title.modulate.a = 1.0
	popup_panel.add_theme_stylebox_override("panel", _make_panel_style(true))
	popup_title.add_theme_color_override("font_color", Color(1.0, 0.16, 0.2))
	popup_message.add_theme_color_override("font_color", Color(1.0, 0.56, 0.52))
	popup_overlay.visible = true
	popup_overlay.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(popup_overlay, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_start_popup_flicker(victory)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _start_popup_flicker(victory: bool) -> void:
	if flicker_tween and flicker_tween.is_running():
		flicker_tween.kill()
	flicker_tween = create_tween().set_loops()
	flicker_tween.tween_interval(0.11 if victory else 0.07)
	flicker_tween.tween_property(popup_title, "modulate:a", 0.45, 0.035)
	flicker_tween.tween_property(popup_title, "modulate:a", 1.0, 0.06)
	flicker_tween.tween_interval(0.2)


func _on_popup_button_pressed() -> void:
	if not popup_active:
		return
	if popup_button.text == "RESTART":
		restart_game()
	else:
		popup_active = false
		popup_overlay.visible = false
		if flicker_tween and flicker_tween.is_running():
			flicker_tween.kill()
		if game_won:
			_close_station()
		else:
			GameManager.is_modal_open = true
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_refresh_displays()


func _close_station() -> void:
	if popup_active:
		return
	keypad_active = false
	ui_layer.visible = false
	GameManager.is_modal_open = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _refresh_displays() -> void:
	if not is_instance_valid(input_display):
		return
	var shown_input := current_input if not current_input.is_empty() else "[blank]"
	round_display.text = "ROUND: 1 / 1"
	difficulty_display.text = "NUMBER RANGE: %d–%d" % [NUMBER_MINIMUM, NUMBER_MAXIMUM]
	input_display.text = "ENTERED NUMBER: %s" % shown_input
	attempts_display.text = "ATTEMPTS LEFT: %d / %d" % [attempts_left, ATTEMPTS_PER_GAME]
	hint_display.text = "HINT: %s" % current_hint
	result_display.text = "LAST RESULT: %s" % last_result
	var game_status := "ACTIVE"
	if game_won:
		game_status = "WON"
	elif game_lost:
		game_status = "FAILED"
	completed_display.text = "GAME STATUS: %s" % game_status
	if is_instance_valid(oled_text):
		oled_text.text = "GUESS THE NUMBER\nROUND: 1/1 RANGE %d-%d\nINPUT: %s\nATTEMPTS: %d/3\nHINT: %s\nRESULT: %s" % [
			NUMBER_MINIMUM,
			NUMBER_MAXIMUM,
			shown_input,
			attempts_left,
			current_hint,
			last_result,
		]


func _build_game_interface() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.name = "GuessNumberGameUI"
	ui_layer.layer = 20
	ui_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui_layer)
	var dimmer := ColorRect.new()
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.01, 0.005, 0.012, 0.58)
	dimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(dimmer)
	var ui_root := Control.new()
	ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(ui_root)
	ui_panel = PanelContainer.new()
	ui_panel.position = Vector2(24, 24)
	ui_panel.custom_minimum_size = Vector2(760, 480)
	ui_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_panel.add_theme_stylebox_override("panel", _make_panel_style(false))
	ui_root.add_child(ui_panel)
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 22)
	ui_panel.add_child(margin)
	var main_box := VBoxContainer.new()
	main_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_box.add_theme_constant_override("separation", 14)
	margin.add_child(main_box)
	var title := Label.new()
	title.text = "GUESS THE NUMBER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	_apply_text_glow(title, Color(1.0, 0.12, 0.18), 8.0)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_box.add_child(title)
	var content := HBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation", 24)
	main_box.add_child(content)
	var info_box := VBoxContainer.new()
	info_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_box.custom_minimum_size = Vector2(340, 300)
	info_box.add_theme_constant_override("separation", 12)
	content.add_child(info_box)
	round_display = _new_readout_label(20)
	difficulty_display = _new_readout_label(18)
	input_display = _new_readout_label(20)
	attempts_display = _new_readout_label(20)
	hint_display = _new_readout_label(17)
	result_display = _new_readout_label(18)
	completed_display = _new_readout_label(18)
	status_display = _new_readout_label(15)
	for label in [round_display, difficulty_display, input_display, attempts_display, hint_display, result_display, completed_display, status_display]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info_box.add_child(label)
	var shortcuts := Label.new()
	shortcuts.text = "KEYS: 0–9 TYPE   C CLEAR   H HINT\nO / ENTER CONFIRM   BACKSPACE DELETE\nR RESTART   ESC EXIT KEYPAD"
	shortcuts.add_theme_font_size_override("font_size", 14)
	_apply_text_glow(shortcuts, Color(0.88, 0.56, 0.53), 3.0)
	shortcuts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_box.add_child(shortcuts)
	var grid := GridContainer.new()
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.columns = 4
	grid.custom_minimum_size = Vector2(300, 0)
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	content.add_child(grid)
	for action in ACTION_ORDER:
		var button := Button.new()
		button.text = str(ACTION_LABELS[action])
		button.custom_minimum_size = Vector2(68, 58)
		button.add_theme_font_size_override("font_size", 15 if action.length() > 1 else 23)
		button.add_theme_color_override("font_color", Color(1.0, 0.72, 0.7))
		_style_horror_button(button)
		button.pressed.connect(_on_game_button_pressed.bind(action))
		grid.add_child(button)
	var close_row := HBoxContainer.new()
	close_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	close_row.alignment = BoxContainer.ALIGNMENT_CENTER
	main_box.add_child(close_row)
	var close_button := Button.new()
	close_button.text = "LEAVE KEYPAD  [Esc]"
	_style_horror_button(close_button)
	close_button.pressed.connect(_close_station)
	close_row.add_child(close_button)
	ui_layer.visible = false


func _build_alert_interface() -> void:
	popup_overlay = Control.new()
	popup_overlay.name = "HorrorAlert"
	popup_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	popup_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	ui_layer.add_child(popup_overlay)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.005, 0.0, 0.008, 0.9)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	popup_overlay.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	popup_overlay.add_child(center)
	popup_panel = PanelContainer.new()
	popup_panel.custom_minimum_size = Vector2(590, 340)
	popup_panel.add_theme_stylebox_override("panel", _make_panel_style(true))
	center.add_child(popup_panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 34)
	popup_panel.add_child(margin)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 26)
	margin.add_child(box)
	popup_title = Label.new()
	popup_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup_title.add_theme_font_size_override("font_size", 36)
	_apply_text_glow(popup_title, Color(1.0, 0.13, 0.18), 11.0)
	box.add_child(popup_title)
	popup_message = Label.new()
	popup_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup_message.add_theme_font_size_override("font_size", 23)
	popup_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_apply_text_glow(popup_message, Color(1.0, 0.48, 0.48), 6.0)
	box.add_child(popup_message)
	popup_button = Button.new()
	popup_button.custom_minimum_size = Vector2(180, 54)
	_style_horror_button(popup_button)
	popup_button.pressed.connect(_on_popup_button_pressed)
	box.add_child(popup_button)
	popup_overlay.visible = false
	warning_flash = ColorRect.new()
	warning_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	warning_flash.color = Color(0.95, 0.0, 0.04, 0.38)
	warning_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	warning_flash.visible = false
	ui_layer.add_child(warning_flash)


func _new_readout_label(font_size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	_apply_text_glow(label, Color(1.0, 0.25, 0.28), 5.0)
	return label


func _apply_text_glow(label: Label, color: Color, glow_size: float) -> void:
	var settings := LabelSettings.new()
	settings.font_color = color
	settings.shadow_color = Color(0.9, 0.0, 0.035, 0.85)
	settings.shadow_size = int(glow_size)
	settings.shadow_offset = Vector2.ZERO
	settings.outline_color = Color(0.19, 0.0, 0.025, 1.0)
	settings.outline_size = 1
	label.label_settings = settings


func _style_horror_button(button: Button) -> void:
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.11, 0.018, 0.03, 1.0)
	normal.border_color = Color(0.58, 0.025, 0.07, 1.0)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(4)
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(0.25, 0.025, 0.045, 1.0)
	hover.border_color = Color(1.0, 0.07, 0.12, 1.0)
	hover.set_border_width_all(2)
	hover.set_corner_radius_all(4)
	var pressed := StyleBoxFlat.new()
	pressed.bg_color = Color(0.38, 0.015, 0.04, 1.0)
	pressed.border_color = Color(1.0, 0.16, 0.2, 1.0)
	pressed.set_border_width_all(2)
	pressed.set_corner_radius_all(4)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_color_override("font_color", Color(1.0, 0.7, 0.7))
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.9, 0.85))
	button.add_theme_color_override("font_pressed_color", Color(1.0, 0.85, 0.82))


func _make_panel_style(alert: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.018, 0.012, 0.02, 0.97) if alert else Color(0.028, 0.022, 0.03, 0.94)
	style.border_color = Color(0.8, 0.015, 0.055, 1.0) if alert else Color(0.44, 0.025, 0.06, 1.0)
	style.set_border_width_all(3 if alert else 2)
	style.set_corner_radius_all(7)
	style.shadow_color = Color(0.82, 0.0, 0.05, 0.65)
	style.shadow_size = 16 if alert else 8
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	return style


func _on_game_button_pressed(action: String) -> void:
	press_button(action)


func _click_3d_key(screen_position: Vector2) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var ray_from := camera.project_ray_origin(screen_position)
	var ray_to := ray_from + camera.project_ray_normal(screen_position) * 80.0
	var query := PhysicsRayQueryParameters3D.create(ray_from, ray_to)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	if result.is_empty():
		return
	var action := _resolve_action(result.get("collider") as Node)
	if not action.is_empty():
		press_button(action)
		get_viewport().set_input_as_handled()


func _register_existing_keys() -> void:
	for node in find_children("*", "MeshInstance3D", true, false):
		if not ACTION_BY_NODE.has(node.name):
			continue
		var key := node as MeshInstance3D
		var action: String = ACTION_BY_NODE[key.name]
		button_visuals[action] = key
		base_positions[key] = key.position
		_ensure_click_area(key)
		_add_key_label(key, str(ACTION_LABELS[action]))


func _ensure_click_area(key: MeshInstance3D) -> void:
	var area := key.get_node_or_null("ClickArea") as Area3D
	if area == null:
		area = Area3D.new()
		area.name = "ClickArea"
		area.collision_layer = 1
		area.collision_mask = 0
		area.input_ray_pickable = true
		key.add_child(area)
		var shape_node := CollisionShape3D.new()
		shape_node.name = "CollisionShape3D"
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.09, 0.065, 0.09)
		shape_node.shape = shape
		area.add_child(shape_node)


func _add_key_label(key: MeshInstance3D, label_text: String) -> void:
	if key.has_node("KeyLabel"):
		return
	var label := Label3D.new()
	label.name = "KeyLabel"
	label.text = label_text
	label.position = Vector3(0.0, 0.016, 0.0)
	label.font_size = 12 if label_text.length() > 1 else 18
	label.pixel_size = 0.0018
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.modulate = Color(1.0, 0.72, 0.7)
	label.outline_size = 2
	key.add_child(label)


func _resolve_action(node: Node) -> String:
	var current := node
	while current != null and current != self:
		if ACTION_BY_NODE.has(current.name):
			return str(ACTION_BY_NODE[current.name])
		current = current.get_parent()
	return ""


func _animate_button(action: String) -> void:
	var key: Node3D = button_visuals.get(action) as Node3D
	if key == null or not is_instance_valid(key):
		return
	var old_tween: Tween = press_tweens.get(key)
	if old_tween and old_tween.is_running():
		old_tween.kill()
	var base: Vector3 = base_positions.get(key, key.position)
	var tween := create_tween()
	tween.tween_property(key, "position", base + Vector3(0.0, -press_depth, 0.0), press_duration * 0.5)
	tween.tween_property(key, "position", base, press_duration * 0.5)
	press_tweens[key] = tween


func _set_screen_color(color: Color) -> void:
	if not is_instance_valid(oled_text):
		return
	var material := oled_text.material_override as StandardMaterial3D
	if material == null:
		material = StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 2.8
		oled_text.material_override = material
		oled_text.modulate = color
	else:
		material.emission = color
		material.albedo_color = color
		material.emission_enabled = true
		material.emission_energy_multiplier = 2.8
		oled_text.modulate = color


func _ensure_sounds() -> void:
	audio_player = AudioStreamPlayer3D.new()
	audio_player.name = "KeypadSounds"
	var host := get_node_or_null("ConsoleSlope") as Node3D
	if host:
		host.add_child(audio_player)
		audio_player.position = Vector3(0.28, 0.18, 0.0)
	else:
		add_child(audio_player)
	audio_player.max_distance = 16.0
	click_stream = _make_tone([Vector2(980.0, 0.045)], 0.2)
	correct_stream = _make_tone([Vector2(620.0, 0.1), Vector2(880.0, 0.13), Vector2(1180.0, 0.22)], 0.24)
	wrong_stream = _make_tone([Vector2(170.0, 0.28), Vector2(110.0, 0.24)], 0.28)


func _play_sound(stream: AudioStream) -> void:
	if is_instance_valid(audio_player) and stream:
		audio_player.stream = stream
		audio_player.play()


func _make_tone(segments: Array[Vector2], volume: float) -> AudioStreamWAV:
	const sample_rate := 22050
	var sample_count := 0
	for segment in segments:
		sample_count += int(segment.y * sample_rate)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	var index := 0
	for segment in segments:
		var count := int(segment.y * sample_rate)
		for sample_index in range(count):
			var progress := float(sample_index) / float(maxi(count, 1))
			var envelope := (1.0 - progress) * (1.0 - progress)
			var sample := sin(TAU * segment.x * float(sample_index) / sample_rate) * volume * envelope
			data.encode_s16(index * 2, int(clampf(sample, -1.0, 1.0) * 32767.0))
			index += 1
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = data
	return stream
