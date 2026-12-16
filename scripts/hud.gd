extends CanvasLayer
var guess_rng := RandomNumberGenerator.new()

signal lumos_speaking_changed(speaking: bool)
signal trial_scores_requested

const SoundFX := preload("res://scripts/audio/sound_fx.gd")
const PLAYER_ENTRY_SCENE := "res://scenes/ui/player_entry.tscn"
const INK := Color("38251b")
const WARNING_INK := Color("740001")
const NOTICE_GAP := 36.0
const SCREEN_MARGIN := 24.0
const TRIALS := [
	"Dumbledore's Triple Wand Trial",
	"Snape's Memory Trial",
	"Flitwick's Steady Hand Test",
	"Guess the Number",
]
const HouseInfo := preload("res://scripts/house_info.gd")

@onready var crosshair: Control = $Root/Crosshair
@onready var prompt_panel: PanelContainer = $Root/PromptPanel
@onready var prompt_label: Label = $Root/PromptPanel/PromptText/PromptLabel
@onready var locked_heading: Label = $Root/PromptPanel/PromptText/LockedHeading
@onready var objective_panel: PanelContainer = $Root/MissionPanel
@onready var objective_label: Label = $Root/MissionPanel/Margin/VBox/ObjectiveLabel
@onready var objective_games: VBoxContainer = $Root/MissionPanel/Margin/VBox/ObjectiveGames
@onready var control_rows: VBoxContainer = $Root/ControlsPanel/Margin/VBox/ControlRows
@onready var controls_panel: PanelContainer = $Root/ControlsPanel
@onready var controls_toggle: Button = $Root/ControlsToggle
@onready var controls_intro_timer: Timer = $ControlsIntroTimer
@onready var toast_panel: PanelContainer = $Root/ToastPanel
@onready var toast_title: Label = $Root/ToastPanel/Margin/VBox/ToastTitle
@onready var toast_body: Label = $Root/ToastPanel/Margin/VBox/ToastBody
@onready var toast_action: Label = $Root/ToastPanel/Margin/VBox/ToastAction
@onready var toast_steps: VBoxContainer = $Root/ToastPanel/Margin/VBox/MissionSteps
@onready var mission_modal: Control = $Root/MissionModal
@onready var lumos_reminder: Control = $Root/LumosReminder
@onready var lumos_reminder_text: Label = $Root/LumosReminder/Text/Reminder
@onready var pause_overlay: Control = $Root/PauseOverlay
@onready var pause_menu: PanelContainer = $Root/PauseOverlay/Panel
@onready var pause_title: Label = $Root/PauseOverlay/Panel/Margin/VBox/PauseTitle
@onready var resume_button: Button = $Root/PauseOverlay/Panel/Margin/VBox/ResumeButton
@onready var namecard_button: Button = $Root/PauseOverlay/Panel/Margin/VBox/NamecardButton
@onready var scores_button: Button = $Root/PauseOverlay/Panel/Margin/VBox/ScoresButton
@onready var scores_panel: Control = $Root/PauseOverlay/ScoresPanel
@onready var scores_rows: VBoxContainer = $Root/PauseOverlay/ScoresPanel/Scroll/Content/Rows
@onready var scores_back: Button = $Root/PauseOverlay/ScoresPanel/Scroll/Content/Back
@onready var skip_mission_button: Button = $Root/PauseOverlay/Panel/Margin/VBox/SkipMissionButton
@onready var restart_button: Button = $Root/PauseOverlay/Panel/Margin/VBox/RestartButton
@onready var restart_hint: Label = $Root/PauseOverlay/Panel/Margin/VBox/RestartHint
var toast_tween: Tween = null
var _lumos_text_tween: Tween
var _notice_half_width := 280.0
var _current_prompt := ""
var _current_chamber := -1
var _objective_markers: Array[Label] = []
var _objective_titles: Array[Label] = []
var _lumos_state_pill: Label
var _score_values: Array[Label] = []
var _score_times: Array[Label] = []
var _score_bars: Array[ProgressBar] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	prompt_panel.visible = false
	toast_panel.visible = false
	toast_panel.modulate.a = 0.0
	mission_modal.visible = false
	pause_overlay.visible = false

	GameManager.state_changed.connect(_on_state_changed)
	GameManager.sorting_progress_changed.connect(_refresh_mission_ui)
	GameManager.notification_requested.connect(_on_notification_requested)
	GameManager.chamber_sealed_warning_requested.connect(_show_chamber_sealed_warning)
	GameManager.mission_accepted.connect(_show_mission_accepted)
	GameManager.mission_modal_requested.connect(_on_mission_modal_requested)
	GameManager.wand_trial_visibility_changed.connect(_on_wand_trial_visibility_changed)
	GameManager.namecard_visibility_changed.connect(_on_namecard_visibility_changed)
	GameManager.trial_overlay_visibility_changed.connect(_on_trial_overlay_visibility_changed)
	get_viewport().size_changed.connect(_position_notice)

	var accept_btn := get_node_or_null("Root/MissionModal/Panel/Margin/VBox/Buttons/AcceptButton")
	if accept_btn is Button:
		accept_btn.pressed.connect(_on_accept_button_pressed)
	var decline_btn := get_node_or_null("Root/MissionModal/Panel/Margin/VBox/Buttons/DeclineButton")
	if decline_btn is Button:
		decline_btn.pressed.connect(_on_decline_button_pressed)
	resume_button.pressed.connect(_on_resume_button_pressed)
	namecard_button.pressed.connect(_on_namecard_button_pressed)
	scores_button.pressed.connect(_on_scores_button_pressed)
	scores_back.pressed.connect(_close_trial_scores)
	for house in range(TRIALS.size()):
		_add_trial_score_card(house)
	skip_mission_button.pressed.connect(_on_skip_mission_button_pressed)
	restart_button.pressed.connect(_on_restart_button_pressed)
	_build_trial_list($Root/MissionModal/Panel/Margin/VBox/TrialList)
	_build_objective_games()
	_build_controls()
	controls_toggle.pressed.connect(_toggle_controls)
	controls_intro_timer.timeout.connect(_set_controls_expanded.bind(false))
	_set_controls_expanded(true)
	controls_intro_timer.start()
	_refresh_mission_ui()


func _build_controls() -> void:
	var caps := StyleBoxFlat.new()
	caps.bg_color = Color("4d2730")
	caps.set_corner_radius_all(4)
	caps.content_margin_top = 3.0
	caps.content_margin_bottom = 3.0
	var lumos := _add_control_row("F", "Toggle Lumos", caps, WARNING_INK, 20)
	_lumos_state_pill = _text_label(lumos, "OFF", 14, INK)
	for entry in [
		["E", "Use doors & stations"],
		["WASD", "Walk"],
		["Mouse", "Look around"],
		["Shift", "Hold to sprint"],
		["Space", "Jump"],
		["Esc", "Open the pause menu"],
	]:
		_add_control_row(entry[0], entry[1], caps, INK, 17)


func _add_control_row(key: String, action: String, caps: StyleBoxFlat, ink: Color, size: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	control_rows.add_child(row)
	var badge := PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.custom_minimum_size.x = 73
	badge.add_theme_stylebox_override("panel", caps)
	row.add_child(badge)
	var caption := _text_label(badge, key, 15, Color("fff0d0"))
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var instruction := _text_label(row, action, size, ink)
	instruction.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	instruction.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return row


func _build_trial_list(list: VBoxContainer) -> void:
	for i in range(TRIALS.size()):
		var card := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Color("f6e6c8")
		style.set_corner_radius_all(4)
		style.content_margin_left = 12
		style.content_margin_right = 12
		style.content_margin_top = 6
		style.content_margin_bottom = 6
		card.add_theme_stylebox_override("panel", style)
		list.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)
		var number := _text_label(row, "%02d" % (i + 1), 18, WARNING_INK)
		number.custom_minimum_size.x = 28
		_text_label(row, TRIALS[i], 23, INK)


func _text_label(row: Control, caption: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = caption
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	row.add_child(label)
	return label


func _unhandled_input(event: InputEvent) -> void:
	if scores_panel.is_visible_in_tree():
		if event.is_action_pressed("pause"):
			_close_trial_scores()
			get_viewport().set_input_as_handled()
		return
	if mission_modal.visible:
		if event.is_action_pressed("interact"):
			GameManager.accept_mission()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("pause"):
			GameManager.close_mission_modal()
			get_viewport().set_input_as_handled()
		return

	if GameManager.mission_completed or GameManager.sorting_open or GameManager.namecard_open or GameManager.trial_overlay_open:
		return

	if event.is_action_pressed("pause"):
		_set_paused(not get_tree().paused)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("toggle_controls") and not get_tree().paused and not GameManager.is_modal_open:
		_toggle_controls()
		get_viewport().set_input_as_handled()


func _toggle_controls() -> void:
	if get_tree().paused or GameManager.is_modal_open:
		return
	SoundFX.play_ui(self, &"ui_click", -9.0)
	controls_intro_timer.stop()
	_set_controls_expanded(not controls_panel.visible)


func _set_controls_expanded(expanded: bool) -> void:
	controls_panel.visible = expanded
	controls_toggle.text = "Hide Controls [H]" if expanded else "Show Controls [H]"


func set_interact_prompt(text: String) -> void:
	if text == _current_prompt:
		return
	_current_prompt = text
	prompt_panel.visible = not text.is_empty()
	var locked := text.begins_with("[LOCKED]")
	locked_heading.visible = locked
	prompt_label.add_theme_font_size_override("font_size", 20 if locked else 24)
	prompt_label.text = text.trim_prefix("[LOCKED]").strip_edges() if locked else text
	# Let the panel shrink to one line again when switching away from a lock.
	prompt_panel.offset_bottom = 84.0


func set_lumos_state(enabled: bool) -> void:
	_lumos_state_pill.text = "ON" if enabled else "OFF"
	_lumos_state_pill.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lumos_state_pill.add_theme_color_override("font_color", Color("29523a") if enabled else Color("795548"))


func set_lumos_reminder_visible(show_reminder: bool) -> void:
	show_reminder = show_reminder and not GameManager.is_modal_open
	if lumos_reminder.visible == show_reminder:
		return
	lumos_reminder.visible = show_reminder
	if _lumos_text_tween:
		_lumos_text_tween.kill()
	if not show_reminder:
		lumos_speaking_changed.emit(false)
		return

	lumos_reminder_text.visible_characters = 0
	lumos_speaking_changed.emit(true)
	_lumos_text_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	_lumos_text_tween.tween_property(lumos_reminder_text, "visible_ratio", 1.0, 2.6)
	_lumos_text_tween.tween_callback(func(): lumos_speaking_changed.emit(false))


func _on_state_changed(_new_state: int) -> void:
	_refresh_mission_ui()


func set_current_chamber(chamber: int) -> void:
	if chamber == _current_chamber:
		return
	_current_chamber = chamber
	_update_objective_marker()
	_position_notice()


func _refresh_mission_ui() -> void:
	objective_label.text = GameManager.get_objective_text()
	if GameManager.state == GameManager.MissionState.MISSION_ACTIVE and not GameManager.sorting_unlocked:
		objective_label.text = "Complete the chamber trials.\nThen visit the Sorting Hat."
	objective_games.visible = GameManager.accepted_house < 0 and GameManager.state in [
		GameManager.MissionState.MISSION_ACTIVE, GameManager.MissionState.PARTS_COLLECTED
	]
	_update_objective_marker()
	_position_notice()


func _build_objective_games() -> void:
	for caption in TRIALS + ["The Sorting Hat"]:
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		objective_games.add_child(row)
		var marker := _text_label(row, "▶", 18, WARNING_INK)
		marker.custom_minimum_size.x = 24
		_objective_markers.append(marker)
		_objective_titles.append(_text_label(row, caption, 19, INK))


func _update_objective_marker() -> void:
	var active_row := _current_chamber
	if _current_chamber == TRIALS.size() - 1 and GameManager.sorting_unlocked:
		active_row = TRIALS.size()
	for i in range(_objective_titles.size()):
		var active := i == active_row
		_objective_markers[i].modulate.a = 1.0 if active else 0.0
		_objective_titles[i].add_theme_color_override("font_color", WARNING_INK if active else INK)
		_objective_titles[i].add_theme_font_size_override("font_size", 23 if active else 19)


func _on_notification_requested(title: String, message: String, accent: Color) -> void:
	_show_notice(title, message, accent.darkened(0.58), false)


func _show_chamber_sealed_warning() -> void:
	_show_notice("THE DOOR IS SEALED", "Accept the mission to enter the trial rooms.", WARNING_INK, true)


func _show_mission_accepted() -> void:
	_show_notice("Mission Accepted", "", WARNING_INK, false, true)


func _show_notice(title: String, message: String, color: Color, warning: bool, show_steps := false) -> void:
	if show_steps:
		SoundFX.play_ui(self, &"toast_mission", -5.5)
	elif warning:
		SoundFX.play_ui(self, &"toast_warn", -6.5)
	else:
		SoundFX.play_ui(self, &"toast_info", -8.0)
	_notice_half_width = 365.0 if warning or show_steps else 280.0
	toast_panel.offset_bottom = 70.0
	var title_size := 46 if warning else (38 if show_steps else 26)
	toast_title.add_theme_font_size_override("font_size", title_size)
	toast_title.add_theme_color_override("font_color", color)
	toast_title.text = title
	toast_body.text = message
	toast_body.visible = not show_steps
	toast_action.text = "Read the Trial Guide [E]" if warning else ""
	toast_action.visible = warning
	toast_steps.visible = show_steps
	toast_panel.visible = true
	_position_notice()
	if toast_tween != null and toast_tween.is_running():
		toast_tween.kill()
	toast_panel.modulate.a = 0.0
	toast_tween = create_tween()
	toast_tween.tween_property(toast_panel, "modulate:a", 1.0, 0.14 if warning else 0.25)
	toast_tween.tween_interval(7.0 if show_steps else (6.0 if warning else 4.2))
	toast_tween.tween_property(toast_panel, "modulate:a", 0.0, 0.6)
	toast_tween.tween_callback(_hide_notice)


func _position_notice() -> void:
	objective_panel.visible = not GameManager.mission_completed and _current_chamber >= 0 \
		and GameManager.state >= GameManager.MissionState.MISSION_ACTIVE
	if not toast_panel.visible:
		return
	var screen_width := get_viewport().get_visible_rect().size.x
	var earliest_center := objective_panel.get_rect().end.x + NOTICE_GAP + _notice_half_width
	var latest_center := screen_width - SCREEN_MARGIN - _notice_half_width
	objective_panel.visible = objective_panel.visible and earliest_center <= latest_center
	var center := screen_width * 0.5
	if objective_panel.visible:
		center = clampf(center, earliest_center, latest_center)
	var center_offset := center - screen_width * 0.5
	toast_panel.offset_left = center_offset - _notice_half_width
	toast_panel.offset_right = center_offset + _notice_half_width


func _hide_notice() -> void:
	toast_panel.hide()
	_position_notice()


func _on_mission_modal_requested(show_modal: bool) -> void:
	if show_modal:
		SoundFX.play_ui(self, &"scroll_open", -6.0)
		if toast_tween:
			toast_tween.kill()
			_hide_notice()
	mission_modal.visible = show_modal
	_sync_chrome_visibility()


func _process(_delta: float) -> void:
	_sync_chrome_visibility()


func _sync_chrome_visibility() -> void:
	var hide_exploration := get_tree().paused or GameManager.is_modal_open or mission_modal.visible or GameManager.sorting_open
	crosshair.visible = not hide_exploration
	if hide_exploration:
		prompt_panel.visible = false
	else:
		prompt_panel.visible = not _current_prompt.is_empty()


func _on_accept_button_pressed() -> void:
	SoundFX.play_ui(self, &"ui_confirm", -7.0)
	GameManager.accept_mission()


func _on_decline_button_pressed() -> void:
	SoundFX.play_ui(self, &"ui_back", -8.0)
	GameManager.close_mission_modal()


func _on_resume_button_pressed() -> void:
	if GameManager.mission_completed:
		return
	SoundFX.play_ui(self, &"ui_back", -8.0)
	_set_paused(false)


func _refresh_hud_visibility() -> void:
	visible = not GameManager.namecard_open and (get_tree().paused or (not GameManager.wand_trial_open and not GameManager.trial_overlay_open))


func _on_wand_trial_visibility_changed(_open: bool) -> void:
	_refresh_hud_visibility()


func _on_namecard_visibility_changed(_open: bool) -> void:
	_refresh_hud_visibility()


func _on_trial_overlay_visibility_changed(_open: bool) -> void:
	_refresh_hud_visibility()


func show_completion_menu() -> void:
	scores_panel.hide()
	pause_menu.show()
	pause_title.text = "MISSION COMPLETE"
	restart_button.text = "Restart Full Game"
	resume_button.hide()
	controls_intro_timer.stop()
	controls_panel.hide()
	controls_toggle.hide()
	lumos_reminder.hide()
	_hide_notice()
	_set_paused(true)
	namecard_button.grab_focus()


func _set_paused(paused: bool) -> void:
	if paused:
		SoundFX.play_ui(self, &"ui_modal", -8.0)
		namecard_button.visible = GameManager.mission_completed
		scores_button.visible = GameManager.mission_completed
		skip_mission_button.visible = GameManager.accepted_house < 0 and not GameManager.is_modal_open
		restart_hint.hide()
	elif pause_overlay.visible:
		SoundFX.play_ui(self, &"ui_back", -8.5)
	get_tree().paused = paused
	pause_overlay.visible = paused
	layer = 10 if paused else 1
	_refresh_hud_visibility()
	_sync_chrome_visibility()
	var show_cursor := paused or GameManager.is_modal_open
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE if show_cursor else Input.MOUSE_MODE_CAPTURED)


func _on_namecard_button_pressed() -> void:
	if not GameManager.mission_completed:
		return
	SoundFX.play_ui(self, &"scroll_open", -6.5)
	GameManager.request_namecard_open()


func _on_scores_button_pressed() -> void:
	if GameManager.mission_completed:
		trial_scores_requested.emit()


func _add_trial_score_card(house: int) -> void:
	var accent: Color = HouseInfo.DATA[house]["ink"]
	var card := PanelContainer.new()
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("faf0d8").lerp(accent, 0.05)
	frame.border_color = accent
	frame.border_width_left = 4
	frame.set_corner_radius_all(5)
	frame.content_margin_left = 14
	frame.content_margin_right = 16
	frame.content_margin_top = 9
	frame.content_margin_bottom = 9
	card.add_theme_stylebox_override("panel", frame)
	scores_rows.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	card.add_child(row)
	var crest := TextureRect.new()
	crest.texture = load(HouseInfo.CREST_PATH % GameManager.HOUSE_NAMES[house].to_lower())
	crest.custom_minimum_size = Vector2(46, 46)
	crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(crest)
	var score := VBoxContainer.new()
	score.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	score.add_theme_constant_override("separation", 4)
	row.add_child(score)
	_text_label(score, TRIALS[house], 22, INK)
	_score_values.append(_text_label(score, "", 17, accent))
	var bar := ProgressBar.new()
	bar.custom_minimum_size.y = 7
	bar.show_percentage = false
	var track := StyleBoxFlat.new()
	track.bg_color = Color("d9c8a6")
	track.set_corner_radius_all(3)
	var fill := track.duplicate() as StyleBoxFlat
	fill.bg_color = accent
	bar.add_theme_stylebox_override("background", track)
	bar.add_theme_stylebox_override("fill", fill)
	score.add_child(bar)
	_score_bars.append(bar)
	var time := VBoxContainer.new()
	time.custom_minimum_size.x = 116
	time.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(time)
	_text_label(time, "PLAY TIME", 14, accent).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var duration := _text_label(time, "—", 24, INK)
	duration.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_score_times.append(duration)


func show_trial_scores(wire_touches: int) -> void:
	for house in range(_score_values.size()):
		var result := GameManager.get_trial_result(house)
		var score_text := GameManager.get_trial_score(house)
		if house == GameManager.TrialHouse.RAVENCLAW and not result.is_empty() and wire_touches >= 0:
			score_text += "   ·   %d wire %s" % [wire_touches, "touch" if wire_touches == 1 else "touches"]
		_score_values[house].text = score_text
		_score_bars[house].value = result.get("score", 0.0)
		_score_times[house].text = GameManager.format_trial_duration(result.get("duration", -1.0))
	SoundFX.play_ui(self, &"scroll_open", -6.5)
	pause_menu.hide()
	scores_panel.show()
	scores_back.grab_focus()


func _close_trial_scores() -> void:
	SoundFX.play_ui(self, &"ui_back", -8.0)
	scores_panel.hide()
	pause_menu.show()
	scores_button.grab_focus()


func _on_skip_mission_button_pressed() -> void:
	if GameManager.accepted_house >= 0 or GameManager.is_modal_open:
		return
	SoundFX.play_ui(self, &"ui_confirm", -7.0)
	_set_paused(false)
	GameManager.request_skip_mission()


func _on_restart_button_pressed() -> void:
	SoundFX.play_ui(self, &"ui_click", -7.5)
	if GameManager.mission_completed:
		var entry := (load(PLAYER_ENTRY_SCENE) as PackedScene).instantiate()
		entry.restart_mode = true
		var tree := get_tree()
		if tree.change_scene_to_node(entry) == OK:
			tree.paused = false
		else:
			entry.free()
		return
	_set_paused(false)
	GameManager.reset_game()
	get_tree().reload_current_scene()
