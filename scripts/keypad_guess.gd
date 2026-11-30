## keypad_guess.gd
## Attached to StationGuessSpell in station_guess_spell.tscn.
## Supports both direct first-person key clicking and [E] Focus inspection
## with cursor clicking, physical keyboard digit entry, and live cipher HUD.
extends Interactable

signal result_accepted

# ── tunables ──────────────────────────────────────────────────────────────────
const SoundFX     := preload("res://scripts/audio/sound_fx.gd")
const MAX_TRIES   := 5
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
const LEDGER_BG := Color(0.11, 0.08, 0.06, 0.90)
const PARCHMENT_TEXT := Color("f4e5c8")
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
var _last_clue    : String = ""
var _guess_history: Array[Dictionary] = []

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

# ── OLED node ref (3-D world) ─────────────────────────────────────────────────
@onready var oled_text : Label3D = $ConsoleSlope/OledBezel/OledText

# ── UI nodes (built in code inside a CanvasLayer) ─────────────────────────────
var _canvas_layer    : CanvasLayer    = null
var _focus_ui        : Control        = null
var _focus_hint      : PanelContainer = null
var _hdr_tries_label : Label          = null
var _hdr_pips_label  : Label          = null
var _ledger_bounds   : Label          = null
var _ledger_input    : Label          = null
var _ledger_decade   : Label          = null
var _ledger_log      : VBoxContainer  = null
var _step_back_btn   : Button         = null

var _parch_root      : Control        = null
var _popup_eyebrow   : Label          = null
var _msg_label       : Label          = null
var _crosses_label   : Label          = null
var _tries_label     : Label          = null
var _btn             : Button         = null
var _win_mode        : bool           = false


# ══════════════════════════════════════════════════════════════════════════════
func _ready() -> void:
	_collect_key_nodes()
	_find_camera()
	_setup_focus_rig()
	_setup_audio()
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
	var cam_pos := Vector3(0.08, 1.82, 0.72)
	var cam_target := Vector3(0.08, 1.00, -0.02)
	_focus_camera.transform = Transform3D(Basis.looking_at((cam_target - cam_pos).normalized(), Vector3.UP), cam_pos)
	add_child(_focus_camera)

	_console_spot = SpotLight3D.new()
	var spot_pos := Vector3(0.08, 2.25, 0.45)
	_console_spot.transform = Transform3D(Basis.looking_at((cam_target - spot_pos).normalized(), Vector3.UP), spot_pos)
	_console_spot.light_color = Color(1.0, 0.88, 0.66)
	_console_spot.light_energy = 2.6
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
func _build_focus_ui() -> void:
	_canvas_layer = CanvasLayer.new()
	_canvas_layer.layer = 12
	add_child(_canvas_layer)

	_focus_ui = Control.new()
	_focus_ui.name = "CipherFocusUI"
	_focus_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_focus_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_focus_ui.visible = false
	_canvas_layer.add_child(_focus_ui)

	# ── Top header bar ────────────────────────────────────────────────────────
	var top_margin := MarginContainer.new()
	top_margin.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_margin.add_theme_constant_override("margin_top", 18)
	top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_focus_ui.add_child(top_margin)

	var top_center := CenterContainer.new()
	top_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.add_child(top_center)

	var header_panel := PanelContainer.new()
	header_panel.custom_minimum_size = Vector2(560, 0)
	header_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_panel.add_theme_stylebox_override("panel", SCROLL_FRAME)
	top_center.add_child(header_panel)

	var header_hbox := HBoxContainer.new()
	header_hbox.add_theme_constant_override("separation", 24)
	header_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	header_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_panel.add_child(header_hbox)

	var title_col := VBoxContainer.new()
	title_col.add_theme_constant_override("separation", 2)
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_hbox.add_child(title_col)

	var eyebrow := Label.new()
	eyebrow.text = "TRIAL IV  ·  ARITHMANCY CIPHER"
	eyebrow.add_theme_font_override("font", WIZARD_SERIF)
	eyebrow.add_theme_font_size_override("font_size", 12)
	eyebrow.add_theme_color_override("font_color", WINE)
	eyebrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_col.add_child(eyebrow)

	var main_title := Label.new()
	main_title.text = "Tom Riddle's Cipher"
	main_title.add_theme_font_override("font", WIZARD_SERIF)
	main_title.add_theme_font_size_override("font_size", 22)
	main_title.add_theme_color_override("font_color", INK)
	main_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_col.add_child(main_title)

	var tries_col := VBoxContainer.new()
	tries_col.add_theme_constant_override("separation", 2)
	tries_col.alignment = BoxContainer.ALIGNMENT_CENTER
	tries_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_hbox.add_child(tries_col)

	_hdr_pips_label = Label.new()
	_hdr_pips_label.text = "○  ○  ○  ○  ○"
	_hdr_pips_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hdr_pips_label.add_theme_font_override("font", WIZARD_SERIF)
	_hdr_pips_label.add_theme_font_size_override("font_size", 20)
	_hdr_pips_label.add_theme_color_override("font_color", WINE)
	_hdr_pips_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tries_col.add_child(_hdr_pips_label)

	_hdr_tries_label = Label.new()
	_hdr_tries_label.text = "5 TRIES LEFT"
	_hdr_tries_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hdr_tries_label.add_theme_font_override("font", WIZARD_SERIF)
	_hdr_tries_label.add_theme_font_size_override("font_size", 13)
	_hdr_tries_label.add_theme_color_override("font_color", MUTED_INK)
	_hdr_tries_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tries_col.add_child(_hdr_tries_label)

	# ── Left slim Arithmancy Ledger card (never covers the center 3D desk) ──
	var ledger_anchor := MarginContainer.new()
	ledger_anchor.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	ledger_anchor.offset_left = 24.0
	ledger_anchor.offset_top = -175.0
	ledger_anchor.offset_right = 292.0
	ledger_anchor.offset_bottom = 175.0
	ledger_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_focus_ui.add_child(ledger_anchor)

	var ledger_panel := PanelContainer.new()
	ledger_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ledger_panel.add_theme_stylebox_override("panel", _make_ledger_style())
	ledger_anchor.add_child(ledger_panel)

	var ledger_pad := MarginContainer.new()
	ledger_pad.add_theme_constant_override("margin_left", 16)
	ledger_pad.add_theme_constant_override("margin_right", 16)
	ledger_pad.add_theme_constant_override("margin_top", 14)
	ledger_pad.add_theme_constant_override("margin_bottom", 14)
	ledger_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ledger_panel.add_child(ledger_pad)

	var ledger_vbox := VBoxContainer.new()
	ledger_vbox.add_theme_constant_override("separation", 10)
	ledger_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ledger_pad.add_child(ledger_vbox)

	var ledger_hdr := Label.new()
	ledger_hdr.text = "CIPHER LEDGER"
	ledger_hdr.add_theme_font_override("font", WIZARD_SERIF)
	ledger_hdr.add_theme_font_size_override("font_size", 14)
	ledger_hdr.add_theme_color_override("font_color", GOLD)
	ledger_hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ledger_vbox.add_child(ledger_hdr)

	ledger_vbox.add_child(_make_divider(Color(0.83, 0.65, 0.15, 0.35)))

	_ledger_bounds = Label.new()
	_ledger_bounds.text = "KNOWN RANGE: 0 – 100"
	_ledger_bounds.add_theme_font_override("font", WIZARD_SERIF)
	_ledger_bounds.add_theme_font_size_override("font_size", 16)
	_ledger_bounds.add_theme_color_override("font_color", PARCHMENT_TEXT)
	_ledger_bounds.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ledger_vbox.add_child(_ledger_bounds)

	_ledger_input = Label.new()
	_ledger_input.text = "INPUT:  _"
	_ledger_input.add_theme_font_override("font", WIZARD_SERIF)
	_ledger_input.add_theme_font_size_override("font_size", 20)
	_ledger_input.add_theme_color_override("font_color", Color("ffd97d"))
	_ledger_input.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ledger_vbox.add_child(_ledger_input)

	_ledger_decade = Label.new()
	_ledger_decade.visible = false
	_ledger_decade.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ledger_decade.add_theme_font_override("font", WIZARD_SERIF)
	_ledger_decade.add_theme_font_size_override("font_size", 14)
	_ledger_decade.add_theme_color_override("font_color", Color("8be8a8"))
	_ledger_decade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ledger_vbox.add_child(_ledger_decade)

	ledger_vbox.add_child(_make_divider(Color(0.83, 0.65, 0.15, 0.25)))

	var log_hdr := Label.new()
	log_hdr.text = "PREVIOUS GUESSES"
	log_hdr.add_theme_font_override("font", WIZARD_SERIF)
	log_hdr.add_theme_font_size_override("font_size", 12)
	log_hdr.add_theme_color_override("font_color", Color(0.85, 0.78, 0.65, 0.78))
	log_hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ledger_vbox.add_child(log_hdr)

	_ledger_log = VBoxContainer.new()
	_ledger_log.add_theme_constant_override("separation", 5)
	_ledger_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ledger_vbox.add_child(_ledger_log)

	# ── Bottom centered control bar ───────────────────────────────────────────
	var bot_margin := MarginContainer.new()
	bot_margin.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bot_margin.add_theme_constant_override("margin_bottom", 18)
	bot_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_focus_ui.add_child(bot_margin)

	var bot_center := CenterContainer.new()
	bot_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_margin.add_child(bot_center)

	_focus_hint = PanelContainer.new()
	_focus_hint.mouse_filter = Control.MOUSE_FILTER_STOP
	_focus_hint.add_theme_stylebox_override("panel", SCROLL_FRAME)
	bot_center.add_child(_focus_hint)

	var hint_row := HBoxContainer.new()
	hint_row.add_theme_constant_override("separation", 18)
	hint_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hint_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_focus_hint.add_child(hint_row)

	var hint_lbl := Label.new()
	hint_lbl.text = "Click brass keys or type 0–9  ·  Backspace  ·  C Clear  ·  Enter Submit"
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint_lbl.add_theme_font_override("font", WIZARD_SERIF)
	hint_lbl.add_theme_font_size_override("font_size", 16)
	hint_lbl.add_theme_color_override("font_color", INK)
	hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_row.add_child(hint_lbl)

	_step_back_btn = _make_hogwarts_button("Step Back [Esc]", Vector2(150, 36), 15)
	_step_back_btn.pressed.connect(_exit_focus)
	hint_row.add_child(_step_back_btn)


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


func _make_ledger_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = LEDGER_BG
	s.set_border_width_all(2)
	s.border_color = Color(0.83, 0.65, 0.22, 0.85)
	s.set_corner_radius_all(8)
	s.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	s.shadow_size = 10
	return s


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
	if solved:
		return "✦ Cipher Solved"
	if game_active:
		return "[LMB] Click keys  •  [E] Focus"
	return "[E] Approach the Cipher Keypad"


func can_interact() -> bool:
	return true


func interact(player: Node3D) -> void:
	if solved:
		return
	if not game_active:
		_start_new_game()
	if _focused or GameManager.is_modal_open:
		return
	_enter_focus(player)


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
	_focus_hint.show()
	_refresh_focus_ui()
	GameManager.set_trial_overlay_open(true, true)
	get_viewport().set_input_as_handled()


func _exit_focus() -> void:
	_focused = false
	SoundFX.play_ui(self, &"ui_back", -8.0)
	_set_hovered_key("")
	_console_spot.hide()
	_focus_ui.hide()
	_focus_hint.hide()
	if is_instance_valid(_previous_camera):
		_previous_camera.make_current()
	else:
		_focus_camera.clear_current()
	GameManager.set_trial_overlay_open(false)


# ══════════════════════════════════════════════════════════════════════════════
func _process(delta: float) -> void:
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
					_refresh_oled()
					_refresh_focus_ui()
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
	_refresh_oled()
	_refresh_focus_ui()


func _refresh_oled() -> void:
	if not is_instance_valid(oled_text):
		return
	if solved:
		oled_text.text = "CIPHER BROKEN  ✦\nSECRET: %d\nWell done!" % secret_number
		oled_text.modulate = Color(0.55, 0.98, 0.65, 1.0)
		return
	var display := current_input if current_input != "" else "_"
	var pips := _make_crosses(tries_left)
	var status_line := _last_clue if not _last_clue.is_empty() else "ENTER A NUMBER"
	oled_text.text = "TOM RIDDLE'S CIPHER\nRANGE: %d–%d  ·  INPUT: %s\n%s\n%s" % [
		_bound_low, _bound_high, display, pips, status_line
	]
	if tries_left <= 2:
		oled_text.modulate = Color(1.24, 0.68, 0.40, 1.0)
	else:
		oled_text.modulate = Color(1.22, 0.90, 0.46, 1.0)


func _refresh_focus_ui() -> void:
	if not is_instance_valid(_focus_ui):
		return
	var pips := _make_crosses(tries_left)
	_hdr_pips_label.text = pips
	_hdr_tries_label.text = "%d %s LEFT" % [tries_left, "TRY" if tries_left == 1 else "TRIES"]
	_ledger_bounds.text = "KNOWN RANGE:  %d – %d" % [_bound_low, _bound_high]
	_ledger_input.text = "INPUT:  %s" % (current_input if not current_input.is_empty() else "_")
	if not _decade_hint.is_empty():
		_ledger_decade.text = "DECADE CLUE:  %s" % _decade_hint
		_ledger_decade.visible = true
	else:
		_ledger_decade.visible = false

	for child in _ledger_log.get_children():
		child.queue_free()
	if _guess_history.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "No guesses submitted yet."
		empty_lbl.add_theme_font_override("font", WIZARD_SERIF)
		empty_lbl.add_theme_font_size_override("font_size", 14)
		empty_lbl.add_theme_color_override("font_color", Color(0.82, 0.74, 0.62, 0.62))
		_ledger_log.add_child(empty_lbl)
	else:
		for i in range(_guess_history.size()):
			var entry := _guess_history[i]
			var row := Label.new()
			row.text = "#%d   %s   →   %s" % [i + 1, str(entry["guess"]), str(entry["result"])]
			row.add_theme_font_override("font", WIZARD_SERIF)
			row.add_theme_font_size_override("font_size", 15)
			row.add_theme_color_override("font_color", PARCHMENT_TEXT)
			_ledger_log.add_child(row)


# ══════════════════════════════════════════════════════════════════════════════
func _submit_guess() -> void:
	if current_input == "":
		return
	var guess := current_input.to_int()
	current_input = ""

	if guess < NUM_MIN or guess > NUM_MAX:
		_last_clue = "OUT OF RANGE (%d–%d)" % [NUM_MIN, NUM_MAX]
		_play_tone(_wrong_stream)
		_refresh_oled()
		_refresh_focus_ui()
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
		_last_clue = "SOLVED (%d)" % secret_number
		_guess_history.append({"guess": guess, "result": "CORRECT!"})
		_play_tone(_correct_stream)
		_refresh_oled()
		_refresh_focus_ui()
		_show_popup_win()
	else:
		_play_tone(_wrong_stream)
		tries_left -= 1
		if guess < secret_number:
			_bound_low = maxi(_bound_low, guess + 1)
			_last_clue = "%d  ·  TOO LOW" % guess
			_guess_history.append({"guess": guess, "result": "Too Low"})
		else:
			_bound_high = mini(_bound_high, guess - 1)
			_last_clue = "%d  ·  TOO HIGH" % guess
			_guess_history.append({"guess": guess, "result": "Too High"})
		if tries_left <= 3:
			_decade_hint = _range_hint(secret_number)
		_refresh_oled()
		_refresh_focus_ui()
		_show_popup_wrong(guess, tries_left <= 0)


func _show_popup(eyebrow: String, msg: String, crosses: String, tries_txt: String, btn_txt: String, win: bool) -> void:
	if _parch_root == null:
		return
	if _focus_hint:
		_focus_hint.hide()
	_popup_eyebrow.text = eyebrow
	_msg_label.text     = msg
	_crosses_label.text = crosses
	_tries_label.text   = tries_txt
	_btn.text           = btn_txt
	_win_mode           = win
	_parch_root.visible = true
	GameManager.set_trial_overlay_open(true, true)


func _show_popup_win() -> void:
	var attempts_used := MAX_TRIES - tries_left + 1
	_show_popup(
		"TRIAL IV  ·  CIPHER BROKEN",
		"CORRECT! THE NUMBER WAS %d.\nYOU UNLOCKED THE SORTING SEAL!" % secret_number,
		"★  ★  ★",
		"SOLVED IN %d OF %d TRIES" % [attempts_used, MAX_TRIES],
		"CONTINUE",
		true
	)


func _show_popup_wrong(guess: int, game_over: bool) -> void:
	var direction := "THE NUMBER IS TOO LOW.\nTRY HIGHER." if guess < secret_number \
					else "THE NUMBER IS TOO HIGH.\nTRY LOWER."
	var range_txt := "DECADE CLUE: BETWEEN %s." % _range_hint(secret_number)
	var hint : String
	if tries_left == 3:
		hint = "YOU GUESSED %d.\n%s" % [guess, range_txt]
	elif tries_left <= 2:
		hint = "YOU GUESSED %d.\n%s\n%s" % [guess, range_txt, direction]
	else:
		hint = "YOU GUESSED %d.\n%s" % [guess, direction]
	var crosses := _make_crosses(tries_left)
	var tries_txt := "OUT OF TRIES!" if game_over else "%d %s LEFT  ·  RANGE %d–%d" % [
		tries_left, "TRY" if tries_left == 1 else "TRIES", _bound_low, _bound_high
	]
	var msg := hint if not game_over else "OUT OF TRIES!\nThe number was between %s.\nThe correct answer was %d." % [_range_hint(secret_number), secret_number]
	var eyebrow := "TRIAL IV  ·  CIPHER SEALED" if game_over else "TRIAL IV  ·  CIPHER EVALUATION"
	_show_popup(eyebrow, msg, crosses, tries_txt, "NEW CIPHER" if game_over else "TRY AGAIN", false)


func _range_hint(value: int) -> String:
	var low := (value / 10) * 10
	var high := low + 9
	if value == NUM_MAX:
		low = NUM_MAX - 9
		high = NUM_MAX
	return "%d–%d" % [low, high]


func _make_crosses(remaining: int) -> String:
	var used  := MAX_TRIES - remaining
	var parts : Array[String] = []
	for i in range(MAX_TRIES):
		parts.append("✗" if i < used else "○")
	return "  ".join(parts)


func _on_popup_btn_pressed() -> void:
	SoundFX.play_ui(self, &"ui_confirm" if _win_mode else &"ui_click", -7.5)
	_parch_root.visible = false
	if _win_mode:
		solved      = true
		game_active = false
		_refresh_oled()
		if _focused:
			_exit_focus()
		else:
			GameManager.set_trial_overlay_open(false)
		result_accepted.emit()
	else:
		if tries_left <= 0:
			_start_new_game()
		_refresh_oled()
		_refresh_focus_ui()
		if _focused:
			_focus_hint.show()
			GameManager.set_trial_overlay_open(true, true)
		else:
			GameManager.set_trial_overlay_open(false)


# ══════════════════════════════════════════════════════════════════════════════
func _start_new_game() -> void:
	secret_number = randi_range(NUM_MIN, NUM_MAX)
	tries_left    = MAX_TRIES
	current_input = ""
	_bound_low    = NUM_MIN
	_bound_high   = NUM_MAX
	_decade_hint  = ""
	_last_clue    = ""
	_guess_history.clear()
	game_active   = true
	solved        = false
	_refresh_oled()
	_refresh_focus_ui()


func _exit_tree() -> void:
	if _focused or (_parch_root != null and _parch_root.visible):
		GameManager.set_trial_overlay_open(false)
	if _canvas_layer and is_instance_valid(_canvas_layer):
		_canvas_layer.queue_free()
