## keypad_guess.gd
## Attached to StationGuessSpell in station_guess_spell.tscn.
## Supports both direct first-person key clicking and [E] Focus inspection
## with cursor clicking, physical keyboard digit entry, and live cipher HUD.
extends Interactable

signal result_accepted

# ── tunables ──────────────────────────────────────────────────────────────────
const SoundFX     := preload("res://scripts/audio/sound_fx.gd")
const MAX_TRIES   := 7
const NUM_MIN     := 0
const NUM_MAX     := 100
const CLICK_RANGE := 3.5
const SCROLL_FRAME := preload("res://assets/materials/scroll_frame.tres")
const WIZARD_SERIF := preload("res://assets/materials/wizard_serif.tres")

const INK := Color("38251b")
const MUTED_INK := Color("614736")
const WINE := Color("740001")
const GOLD := Color("d3a625")
const PARCHMENT_BG := Color(0.955, 0.898, 0.776, 0.97)
const DISPLAY_INK := Color("fff5db")
const DISPLAY_MUTED := Color("cbbb9e")
const DISPLAY_GOLD := Color("ffd17b")
const KEY_LABEL_NORMAL := Color(1.03, 0.90, 0.62, 1.0)
const KEY_LABEL_HOVER := Color(1.38, 1.16, 0.72, 1.0)

# ── game state ────────────────────────────────────────────────────────────────
var secret_number : int    = 0
var tries_left    : int    = MAX_TRIES
var current_input : String = ""
var game_active   : bool   = false
var solved        : bool   = false
var _focused      : bool   = false
var _bound_low    : int    = NUM_MIN
var _bound_high   : int    = NUM_MAX
var _decade_hint  : String = ""
var _guess_history: Array[Dictionary] = []
var final_score := -1
var _ruled_out_guesses := 0
var _closest_distance := NUM_MAX + 1
var _result_accepted := false
var _world_input_started := false
var _play_seconds := 0.0

# ── key-name → action ─────────────────────────────────────────────────────────
const KEY_MAP : Dictionary = {
	"K_0": "0", "K_1": "1", "K_2": "2", "K_3": "3",
	"K_4": "4", "K_5": "5", "K_6": "6", "K_7": "7",
	"K_8": "8", "K_9": "9",
	"K_Hash": "ENTER",
	"K_Star": "CLR",
}

# ── 3-D key meshes & cameras ──────────────────────────────────────────────────
var key_nodes : Dictionary = {}
var key_labels : Dictionary = {}
var _hovered_key : String = ""
var camera    : Camera3D   = null
var _focus_camera : Camera3D = null
var _previous_camera : Camera3D = null
var _console_spot : SpotLight3D = null
var _audio_player : AudioStreamPlayer3D = null
var _click_stream : AudioStreamWAV = null
var _correct_stream : AudioStreamWAV = null
var _wrong_stream : AudioStreamWAV = null

# press-dip animation
var pressed_key : MeshInstance3D = null
var press_timer : float          = 0.0
const PRESS_DIP  : float = 0.006
const PRESS_HOLD : float = 0.12

# ── Console display ──────────────────────────────────────────────────────────
@onready var _display_mesh: MeshInstance3D = $ConsoleSlope/OledBezel/CipherDisplay
var _display_viewport: SubViewport
var _ledger_bounds: Label
var _ledger_input: Label
var _ledger_tries: Label
var _ledger_decade: Label
var _ledger_log: Label

# ── UI nodes (built in code inside a CanvasLayer) ─────────────────────────────
var _canvas_layer    : CanvasLayer    = null
var _focus_ui        : Control        = null

var _parch_root      : Control        = null
var _popup_eyebrow   : Label          = null
var _msg_label       : Label          = null
var _crosses_label   : Label          = null
var _tries_label     : Label          = null
var _btn             : Button         = null
var _final_popup        : bool           = false


# ══════════════════════════════════════════════════════════════════════════════
func _ready() -> void:
	_collect_key_nodes()
	_find_camera()
	_setup_focus_rig()
	_setup_audio()
	_build_display()
	_build_focus_ui()
	_build_popup()
	_start_new_game()


func _collect_key_nodes() -> void:
	var pad := get_node_or_null("ConsoleSlope/KeypadPad")
	if pad == null:
		return
	for child in pad.get_children():
		if child is MeshInstance3D and KEY_MAP.has(child.name):
			key_nodes[child.name] = child
			var lbl := child.get_node_or_null("Label") as Label3D
			if lbl:
				key_labels[child.name] = lbl


func _find_camera() -> void:
	var root := get_tree().get_root()
	for pname in ["Player", "PlayerController", "CharacterBody3D"]:
		var p := root.find_child(pname, true, false)
		if p:
			camera = p.find_child("Camera3D", true, false) as Camera3D
			if camera:
				return
	camera = root.find_child("Camera3D", true, false) as Camera3D


func _setup_focus_rig() -> void:
	_focus_camera = Camera3D.new()
	_focus_camera.fov = 48.0
	_focus_camera.near = 0.05
	var cam_pos := Vector3(0.08, 1.92, 0.81)
	var cam_target := Vector3(0.08, 1.00, -0.07)
	_focus_camera.transform = Transform3D(Basis.looking_at((cam_target - cam_pos).normalized(), Vector3.UP), cam_pos)
	add_child(_focus_camera)

	_console_spot = SpotLight3D.new()
	var spot_pos := Vector3(0.08, 2.25, 0.45)
	_console_spot.transform = Transform3D(Basis.looking_at((cam_target - spot_pos).normalized(), Vector3.UP), spot_pos)
	_console_spot.light_color = Color(1.0, 0.88, 0.66)
	_console_spot.light_energy = 1.35
	_console_spot.spot_range = 3.2
	_console_spot.spot_angle = 46.0
	_console_spot.shadow_enabled = true
	_console_spot.visible = false
	add_child(_console_spot)


func _setup_audio() -> void:
	_audio_player = AudioStreamPlayer3D.new()
	_audio_player.position = Vector3(0.35, 1.05, 0.0)
	_audio_player.max_distance = 12.0
	_audio_player.volume_db = -8.0
	add_child(_audio_player)
	_click_stream = _make_tone([Vector2(920.0, 0.035)], 0.22)
	_correct_stream = _make_tone([Vector2(587.33, 0.09), Vector2(783.99, 0.11), Vector2(1046.5, 0.20)], 0.24)
	_wrong_stream = _make_tone([Vector2(165.0, 0.18), Vector2(120.0, 0.22)], 0.25)


func _play_tone(stream: AudioStream) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if is_instance_valid(_audio_player) and stream:
		_audio_player.stream = stream
		_audio_player.play()


func _make_tone(segments: Array[Vector2], volume: float) -> AudioStreamWAV:
	const SAMPLE_RATE := 22050
	var sample_count := 0
	for segment in segments:
		sample_count += int(segment.y * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	var index := 0
	for segment in segments:
		var count := int(segment.y * SAMPLE_RATE)
		for sample_index in range(count):
			var progress := float(sample_index) / float(maxi(count, 1))
			var envelope := (1.0 - progress) * (1.0 - progress)
			var sample := sin(TAU * segment.x * float(sample_index) / SAMPLE_RATE) * volume * envelope
			data.encode_s16(index * 2, int(clampf(sample, -1.0, 1.0) * 32767.0))
			index += 1
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.data = data
	return wav


# ══════════════════════════════════════════════════════════════════════════════
func _build_display() -> void:
	_display_viewport = SubViewport.new()
	_display_viewport.size = Vector2i(520, 560)
	_display_viewport.transparent_bg = true
	_display_viewport.disable_3d = true
	_display_viewport.gui_disable_input = true
	add_child(_display_viewport)

	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.disable_fog = true
	material.albedo_texture = _display_viewport.get_texture()
	_display_mesh.material_override = material

	var panel := PanelContainer.new()
	_display_viewport.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var screen := StyleBoxFlat.new()
	screen.bg_color = Color("181719")
	screen.border_color = Color("ba8d46")
	screen.set_border_width_all(5)
	screen.set_corner_radius_all(30)
	screen.content_margin_left = 38
	screen.content_margin_right = 38
	screen.content_margin_top = 23
	screen.content_margin_bottom = 23
	panel.add_theme_stylebox_override("panel", screen)

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 6)
	panel.add_child(stack)
	stack.add_child(_cipher_label("CIPHER LEDGER", 34, DISPLAY_GOLD))
	stack.add_child(_make_divider(Color("86683c")))
	stack.add_child(_cipher_label("KNOWN RANGE", 24, DISPLAY_MUTED))
	_ledger_bounds = _cipher_label("", 48, DISPLAY_INK)
	stack.add_child(_ledger_bounds)
	stack.add_child(_make_divider(Color("86683c")))
	stack.add_child(_cipher_label("YOUR GUESS", 24, DISPLAY_MUTED))
	_ledger_input = _cipher_label("", 88, DISPLAY_INK)
	stack.add_child(_ledger_input)

	var badge := PanelContainer.new()
	badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = DISPLAY_GOLD
	badge_style.set_corner_radius_all(22)
	badge_style.content_margin_left = 24
	badge_style.content_margin_right = 24
	badge_style.content_margin_top = 4
	badge_style.content_margin_bottom = 4
	badge.add_theme_stylebox_override("panel", badge_style)
	stack.add_child(badge)
	_ledger_tries = _cipher_label("", 25, INK)
	badge.add_child(_ledger_tries)
	_ledger_decade = _cipher_label("", 22, DISPLAY_GOLD)
	stack.add_child(_ledger_decade)
	_ledger_log = _cipher_label("", 21, DISPLAY_MUTED)
	stack.add_child(_ledger_log)


func _build_focus_ui() -> void:
	_canvas_layer = CanvasLayer.new()
	_canvas_layer.layer = 12
	add_child(_canvas_layer)

	_focus_ui = Control.new()
	_focus_ui.name = "CipherFocusUI"
	_canvas_layer.add_child(_focus_ui)
	_focus_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_focus_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_focus_ui.hide()

	var dock := CenterContainer.new()
	_focus_ui.add_child(dock)
	dock.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	dock.offset_top = 12
	dock.offset_bottom = 12
	dock.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var card := PanelContainer.new()
	card.custom_minimum_size.x = 670
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", SCROLL_FRAME)
	dock.add_child(card)

	var instructions := VBoxContainer.new()
	instructions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	instructions.add_theme_constant_override("separation", 3)
	card.add_child(instructions)
	var title := _cipher_label("Tom Riddle’s Cipher", 36, WINE)
	var title_font := FontVariation.new()
	title_font.base_font = WIZARD_SERIF
	title_font.variation_embolden = 0.45
	title.add_theme_font_override("font", title_font)
	instructions.add_child(title)
	var step_center := CenterContainer.new()
	step_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	instructions.add_child(step_center)
	var steps := VBoxContainer.new()
	steps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	steps.add_theme_constant_override("separation", 3)
	step_center.add_child(steps)
	_add_instruction(steps, "1", "Click the keypad or type a number from 0 to 100.")
	_add_instruction(steps, "2", "Press Enter to submit. You have seven guesses.")
	instructions.add_child(_make_divider(Color("af916b")))
	instructions.add_child(_cipher_label("Backspace: erase one digit   •   CLEAR: reset your input", 19, MUTED_INK))

	var back := _make_hogwarts_button("Step Back [Esc]", Vector2(150, 36), 15)
	_focus_ui.add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	back.offset_left = -178
	back.offset_right = -22
	back.offset_top = -59
	back.offset_bottom = -19
	back.pressed.connect(_exit_focus)


func _add_instruction(parent: VBoxContainer, number: String, instruction: String) -> void:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	var marker := _cipher_label(number, 21, Color("fff0cd"))
	marker.custom_minimum_size = Vector2(29, 27)
	var badge := StyleBoxFlat.new()
	badge.bg_color = WINE
	badge.set_corner_radius_all(12)
	marker.add_theme_stylebox_override("normal", badge)
	row.add_child(marker)
	row.add_child(_cipher_label(instruction, 24, INK))


func _cipher_label(caption: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = caption
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", WIZARD_SERIF)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _build_popup() -> void:
	# Parchment result overlay
	_parch_root = Control.new()
	_parch_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_parch_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_parch_root.visible = false
	_canvas_layer.add_child(_parch_root)

	var dimmer := ColorRect.new()
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.03, 0.02, 0.015, 0.72)
	_parch_root.add_child(dimmer)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_parch_root.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 360)
	panel.add_theme_stylebox_override("panel", SCROLL_FRAME)
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left",   36)
	margin.add_theme_constant_override("margin_right",  36)
	margin.add_theme_constant_override("margin_top",    26)
	margin.add_theme_constant_override("margin_bottom", 26)
	panel.add_child(margin)

	var inner := VBoxContainer.new()
	inner.alignment = BoxContainer.ALIGNMENT_CENTER
	inner.add_theme_constant_override("separation", 14)
	margin.add_child(inner)

	_popup_eyebrow = Label.new()
	_popup_eyebrow.text = "TRIAL IV  ·  CIPHER EVALUATION"
	_popup_eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_popup_eyebrow.add_theme_font_override("font", WIZARD_SERIF)
	_popup_eyebrow.add_theme_font_size_override("font_size", 14)
	_popup_eyebrow.add_theme_color_override("font_color", WINE)
	inner.add_child(_popup_eyebrow)

	inner.add_child(_make_divider(Color(0.38, 0.25, 0.14, 0.35)))

	_msg_label = Label.new()
	_msg_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_msg_label.add_theme_font_override("font", WIZARD_SERIF)
	_msg_label.add_theme_font_size_override("font_size", 24)
	_msg_label.add_theme_color_override("font_color", INK)
	inner.add_child(_msg_label)

	_crosses_label = Label.new()
	_crosses_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_crosses_label.add_theme_font_override("font", WIZARD_SERIF)
	_crosses_label.add_theme_font_size_override("font_size", 32)
	_crosses_label.add_theme_color_override("font_color", WINE)
	inner.add_child(_crosses_label)

	_tries_label = Label.new()
	_tries_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tries_label.add_theme_font_override("font", WIZARD_SERIF)
	_tries_label.add_theme_font_size_override("font_size", 17)
	_tries_label.add_theme_color_override("font_color", MUTED_INK)
	inner.add_child(_tries_label)

	_btn = _make_hogwarts_button("TRY AGAIN", Vector2(230, 48), 20)
	_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	inner.add_child(_btn)
	_btn.pressed.connect(_on_popup_btn_pressed)


func _make_hogwarts_button(caption: String, min_size: Vector2, font_sz: int) -> Button:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size = min_size
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", WIZARD_SERIF)
	b.add_theme_font_size_override("font_size", font_sz)
	b.add_theme_color_override("font_color", Color("f7ecd4"))
	b.add_theme_color_override("font_hover_color", Color("fff9ea"))
	b.add_theme_color_override("font_pressed_color", Color("f7ecd4"))

	var btn_n := StyleBoxFlat.new()
	btn_n.bg_color = WINE
	btn_n.set_border_width_all(2)
	btn_n.border_color = GOLD
	btn_n.set_corner_radius_all(5)
	btn_n.content_margin_left = 18
	btn_n.content_margin_right = 18
	btn_n.content_margin_top = 6
	btn_n.content_margin_bottom = 6

	var btn_h := btn_n.duplicate() as StyleBoxFlat
	btn_h.bg_color = Color("990d16")

	var btn_p := btn_n.duplicate() as StyleBoxFlat
	btn_p.bg_color = Color("540206")

	b.add_theme_stylebox_override("normal", btn_n)
	b.add_theme_stylebox_override("hover", btn_h)
	b.add_theme_stylebox_override("pressed", btn_p)
	return b


func _make_divider(color: Color) -> ColorRect:
	var line := ColorRect.new()
	line.custom_minimum_size = Vector2(0, 1.5)
	line.color = color
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


# ══════════════════════════════════════════════════════════════════════════════
# Interactable overrides
# ══════════════════════════════════════════════════════════════════════════════
func get_prompt() -> String:
	if final_score >= 0:
		return "[E] View Cipher Record"
	if game_active:
		return "[LMB] Click keys  •  [E] Focus"
	return "[E] Approach the Cipher Keypad"


func can_interact() -> bool:
	return true


func interact(player: Node3D) -> void:
	if _focused or GameManager.is_modal_open:
		return
	_enter_focus(player)
	if final_score >= 0:
		_show_final_result()


func _enter_focus(player: Node3D) -> void:
	_focused = true
	SoundFX.play_ui(self, &"ui_modal", -7.0)
	_previous_camera = get_viewport().get_camera_3d()
	if is_instance_valid(player):
		player.set("velocity", Vector3.ZERO)
		player.emit_signal("interactable_changed", "")
	_focus_camera.make_current()
	_console_spot.show()
	_focus_ui.show()
	GameManager.set_trial_overlay_open(true, true)
	get_viewport().set_input_as_handled()


func _exit_focus() -> void:
	_focused = false
	SoundFX.play_ui(self, &"ui_back", -8.0)
	_set_hovered_key("")
	_console_spot.hide()
	_focus_ui.hide()
	if is_instance_valid(_previous_camera):
		_previous_camera.make_current()
	else:
		_focus_camera.clear_current()
	GameManager.set_trial_overlay_open(false)


# ══════════════════════════════════════════════════════════════════════════════
func _process(delta: float) -> void:
	if game_active and not _parch_root.visible and not get_tree().paused:
		if _focused or (_world_input_started and is_instance_valid(camera)
				and camera.global_position.distance_to(_display_mesh.global_position) <= CLICK_RANGE):
			_play_seconds += delta
	if pressed_key != null:
		press_timer -= delta
		if press_timer <= 0.0:
			pressed_key.position.y += PRESS_DIP
			pressed_key = null
	_update_key_hover()


func _update_key_hover() -> void:
	if not game_active or solved or (_parch_root != null and _parch_root.visible) or get_tree().paused:
		_set_hovered_key("")
		return
	if _focused:
		var mouse_pos := get_viewport().get_mouse_position()
		_set_hovered_key(_pick_key_from(mouse_pos, _focus_camera))
	elif Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		if camera == null:
			_find_camera()
		var center := get_viewport().get_visible_rect().size * 0.5
		_set_hovered_key(_pick_key_from(center, camera))
	else:
		_set_hovered_key("")


func _set_hovered_key(kname: String) -> void:
	if _hovered_key == kname:
		return
	if _hovered_key != "" and key_labels.has(_hovered_key):
		var old_lbl: Label3D = key_labels[_hovered_key]
		if is_instance_valid(old_lbl):
			old_lbl.modulate = KEY_LABEL_NORMAL
	_hovered_key = kname
	if _hovered_key != "" and key_labels.has(_hovered_key):
		var new_lbl: Label3D = key_labels[_hovered_key]
		if is_instance_valid(new_lbl):
			new_lbl.modulate = KEY_LABEL_HOVER


func _input(event: InputEvent) -> void:
	if _parch_root != null and _parch_root.visible:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE]:
				get_viewport().set_input_as_handled()
				_on_popup_btn_pressed()
		return
	if not _focused or not game_active or solved or get_tree().paused:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_exit_focus()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var code: int = event.physical_keycode
		if code == KEY_NONE:
			code = event.keycode
		match code:
			KEY_0, KEY_KP_0:
				_press_mapped_key("K_0", "0")
			KEY_1, KEY_KP_1:
				_press_mapped_key("K_1", "1")
			KEY_2, KEY_KP_2:
				_press_mapped_key("K_2", "2")
			KEY_3, KEY_KP_3:
				_press_mapped_key("K_3", "3")
			KEY_4, KEY_KP_4:
				_press_mapped_key("K_4", "4")
			KEY_5, KEY_KP_5:
				_press_mapped_key("K_5", "5")
			KEY_6, KEY_KP_6:
				_press_mapped_key("K_6", "6")
			KEY_7, KEY_KP_7:
				_press_mapped_key("K_7", "7")
			KEY_8, KEY_KP_8:
				_press_mapped_key("K_8", "8")
			KEY_9, KEY_KP_9:
				_press_mapped_key("K_9", "9")
			KEY_BACKSPACE:
				if not current_input.is_empty():
					current_input = current_input.substr(0, current_input.length() - 1)
					_play_tone(_click_stream)
					_refresh_display()
			KEY_C, KEY_DELETE:
				_press_mapped_key("K_Star", "CLR")
			KEY_ENTER, KEY_KP_ENTER:
				_press_mapped_key("K_Hash", "ENTER")
			_:
				return
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if _try_click_key_from(event.position, _focus_camera):
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _focused or not game_active or solved:
		return
	if _parch_root != null and _parch_root.visible:
		return
	if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseButton \
			and event.button_index == MOUSE_BUTTON_LEFT \
			and event.pressed:
		_try_click_key()


func _press_mapped_key(kname: String, action: String) -> void:
	_animate_press(kname)
	_handle_key(action)


# ══════════════════════════════════════════════════════════════════════════════
func _try_click_key() -> void:
	if camera == null:
		_find_camera()
		if camera == null:
			return
	var center := get_viewport().get_visible_rect().size * 0.5
	_try_click_key_from(center, camera)


func _pick_key_from(screen_pos: Vector2, active_cam: Camera3D) -> String:
	if active_cam == null:
		return ""
	var ray_org := active_cam.project_ray_origin(screen_pos)
	var ray_dir := active_cam.project_ray_normal(screen_pos)

	var closest_key  : String = ""
	var closest_dist : float  = 0.055

	for kname in key_nodes:
		var km : MeshInstance3D = key_nodes[kname]
		var to_key := km.global_position - ray_org
		var proj   := to_key.dot(ray_dir)
		if proj < 0.0 or proj > CLICK_RANGE:
			continue
		var perp := (to_key - ray_dir * proj).length()
		if perp < closest_dist:
			closest_dist = perp
			closest_key  = kname
	return closest_key


func _try_click_key_from(screen_pos: Vector2, active_cam: Camera3D) -> bool:
	var closest_key := _pick_key_from(screen_pos, active_cam)
	if closest_key != "":
		if not _focused:
			_world_input_started = true
		_animate_press(closest_key)
		_handle_key(KEY_MAP[closest_key])
		return true
	return false


func _animate_press(kname: String) -> void:
	if pressed_key != null:
		pressed_key.position.y += PRESS_DIP
		pressed_key = null
	var km := key_nodes.get(kname) as MeshInstance3D
	if km == null:
		return
	pressed_key = km
	press_timer = PRESS_HOLD
	km.position.y -= PRESS_DIP


# ══════════════════════════════════════════════════════════════════════════════
func _handle_key(value: String) -> void:
	match value:
		"CLR":
			_play_tone(_click_stream)
			current_input = ""
		"ENTER":
			_submit_guess()
			return
		_:
			if current_input.length() < 3:
				_play_tone(_click_stream)
				current_input += value
	_refresh_display()


func _refresh_display() -> void:
	_ledger_bounds.text = "%d–%d" % [_bound_low, _bound_high]
	_ledger_input.text = str(secret_number) if solved else (
		current_input if not current_input.is_empty() else "—"
	)
	_ledger_tries.text = "SCORE %d / 100" % final_score if final_score >= 0 else "%d %s LEFT" % [
		tries_left, "TRY" if tries_left == 1 else "TRIES",
	]
	_ledger_decade.visible = not _decade_hint.is_empty()
	_ledger_decade.text = "Decade clue: %s" % _decade_hint

	var history := PackedStringArray()
	for entry in _guess_history:
		history.append("%s  ·  %s" % [entry["guess"], entry["result"]])
	_ledger_log.text = "No guesses submitted yet." if history.is_empty() else "\n".join(history)
	_display_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


# ══════════════════════════════════════════════════════════════════════════════
func _submit_guess() -> void:
	if not game_active or current_input.is_empty():
		return
	var guess := current_input.to_int()
	current_input = ""

	if guess < NUM_MIN or guess > NUM_MAX:
		_play_tone(_wrong_stream)
		_refresh_display()
		_show_popup(
			"TRIAL IV  ·  INVALID INPUT",
			"%d IS OUT OF RANGE.\nEnter a number from %d to %d." % [guess, NUM_MIN, NUM_MAX],
			_make_crosses(tries_left),
			"NO TRY LOST  ·  %d TRIES LEFT" % tries_left,
			"TRY AGAIN",
			false
		)
		return

	if guess == secret_number:
		_guess_history.append({"guess": guess, "result": "CORRECT!"})
		_play_tone(_correct_stream)
		_refresh_display()
		solved = true
		_finish_trial(100 - _ruled_out_guesses * 10)
	else:
		_play_tone(_wrong_stream)
		tries_left -= 1
		_closest_distance = mini(_closest_distance, absi(guess - secret_number))
		var ruled_out := guess < _bound_low or guess > _bound_high
		if ruled_out:
			_ruled_out_guesses += 1
		if guess < secret_number:
			_bound_low = maxi(_bound_low, guess + 1)
			_guess_history.append({"guess": guess, "result": "Too Low"})
		else:
			_bound_high = mini(_bound_high, guess - 1)
			_guess_history.append({"guess": guess, "result": "Too High"})
		if tries_left == MAX_TRIES - 2:
			var clue := _decade_range(secret_number)
			_decade_hint = "%d–%d" % [clue.x, clue.y]
			_bound_low = maxi(_bound_low, clue.x)
			_bound_high = mini(_bound_high, clue.y)
		_refresh_display()
		if tries_left == 0:
			_finish_trial(maxi(1, 45 - 3 * (_closest_distance - 1)))
		else:
			_show_popup_wrong(guess, ruled_out)


func _show_popup(eyebrow: String, msg: String, crosses: String, tries_txt: String, btn_txt: String, final_result: bool) -> void:
	if _parch_root == null:
		return
	_focus_ui.hide()
	_popup_eyebrow.text = eyebrow
	_msg_label.text     = msg
	_crosses_label.text = crosses
	_tries_label.text   = tries_txt
	_btn.text           = btn_txt
	_final_popup        = final_result
	_parch_root.visible = true
	GameManager.set_trial_overlay_open(true, true)


func _finish_trial(score: int) -> void:
	final_score = score
	game_active = false
	GameManager.record_trial_score(GameManager.TrialHouse.HUFFLEPUFF, final_score, _play_seconds)
	_refresh_display()
	_show_final_result()


func _show_final_result() -> void:
	var message := "The answer was %d. Your closest guess was %d away." % [secret_number, _closest_distance]
	if solved:
		var guesses := MAX_TRIES - tries_left + 1
		message = "Correct. You found %d in %d of %d guesses.\nClue penalty: %d points." % [
			secret_number, guesses, MAX_TRIES, _ruled_out_guesses * 10,
		]
	_show_popup(
		"CIPHER RECORD" if _result_accepted else ("CIPHER BROKEN" if solved else "OUT OF TRIES"),
		message,
		"★  ★  ★" if solved else _make_crosses(0),
		"FINAL SCORE  %d / 100    ·    TIME  %s" % [final_score, GameManager.format_trial_duration(_play_seconds)],
		"BACK TO CHAMBER" if _result_accepted else "CONTINUE",
		true
	)


func _show_popup_wrong(guess: int, ruled_out: bool) -> void:
	var direction := "TOO LOW. TRY HIGHER." if guess < secret_number else "TOO HIGH. TRY LOWER."
	var hint := "%d IS %s" % [guess, direction]
	if not _decade_hint.is_empty():
		hint += "\nDECADE CLUE: %s." % _decade_hint
	if ruled_out:
		hint += "\nTHE CLUES RULED OUT THIS GUESS. −10 IF YOU SOLVE."
	_show_popup(
		"TRIAL IV  ·  CIPHER EVALUATION",
		hint,
		_make_crosses(tries_left),
		"%d TRIES LEFT  ·  RANGE %d–%d" % [tries_left, _bound_low, _bound_high],
		"TRY AGAIN",
		false
	)


func _decade_range(value: int) -> Vector2i:
	if value == NUM_MAX:
		return Vector2i(NUM_MAX - 9, NUM_MAX)
	var low := floori(value / 10.0) * 10
	return Vector2i(low, low + 9)


func _make_crosses(remaining: int) -> String:
	var used  := MAX_TRIES - remaining
	var parts : Array[String] = []
	for i in range(MAX_TRIES):
		parts.append("✗" if i < used else "○")
	return "  ".join(parts)


func _on_popup_btn_pressed() -> void:
	SoundFX.play_ui(self, &"ui_confirm" if _final_popup else &"ui_click", -7.5)
	_parch_root.visible = false
	if _final_popup:
		if _focused:
			_exit_focus()
		else:
			GameManager.set_trial_overlay_open(false)
		if not _result_accepted:
			_result_accepted = true
			result_accepted.emit()
	else:
		_refresh_display()
		if _focused:
			_focus_ui.show()
			GameManager.set_trial_overlay_open(true, true)
		else:
			GameManager.set_trial_overlay_open(false)


# ══════════════════════════════════════════════════════════════════════════════
func _start_new_game() -> void:
	if final_score >= 0 or game_active:
		return
	secret_number = randi_range(NUM_MIN, NUM_MAX)
	tries_left    = MAX_TRIES
	current_input = ""
	_bound_low    = NUM_MIN
	_bound_high   = NUM_MAX
	_decade_hint  = ""
	_guess_history.clear()
	game_active   = true
	solved        = false
	_refresh_display()


func _exit_tree() -> void:
	if _focused or (_parch_root != null and _parch_root.visible):
		GameManager.set_trial_overlay_open(false)
	if _canvas_layer and is_instance_valid(_canvas_layer):
		_canvas_layer.queue_free()
