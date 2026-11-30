extends "res://scripts/mission_station.gd"

signal attempt_recorded
## All gameplay, presentation and session records belong to this station only.
const SoundFX := preload("res://scripts/audio/sound_fx.gd")
const LEVELS := 5
const MAX_ATTEMPTS := 3
const GREEN := Color(0.45, 0.92, 0.64)
const SILVER := Color(0.84, 0.9, 0.87)
const RED := Color(1.0, 0.28, 0.3)
const GOLD := Color("d3a625")
const INK := Color("38251b")
const WINE := Color("740001")
const SLYTHERIN_INK := Color("0f3b26")
const LIGHT_PARCHMENT := Color("f4e5c8")
const PARCHMENT_EDGE := Color("cbb286")
const MUTED_INK := Color("614736")
const POTION_NAMES := ["Ruby", "Sapphire", "Emerald"]
const POTION_COLORS := [
	Color(0.95, 0.24, 0.28),
	Color(0.24, 0.56, 1.0),
	Color(0.22, 0.90, 0.50),
]
const WIZARD_SERIF := preload("res://assets/materials/wizard_serif.tres")
const SCROLL_FRAME := preload("res://assets/materials/scroll_frame.tres")

enum Phase { CLOSED, INTRO, WATCH, INPUT, FEEDBACK, RETRY, LOST, WON }
var phase := Phase.CLOSED
var sequence: Array[int] = []
var entered_sequence: Array[int] = []
var level := 1
var cursor := 0
var score := 0
var highest := 0
var last_attempt_score := -1
var _attempt_has_input := false
var trial_won := false
var won_attempts_left := MAX_ATTEMPTS
var mistakes := 0
var attempts_left := MAX_ATTEMPTS
var generation := 0

# SLYTHERIN VISUAL ENHANCEMENT
var sly_room: Node3D
var sly_decor: Node3D

var sly_stone: StandardMaterial3D
var sly_silver: StandardMaterial3D
var sly_eye: StandardMaterial3D
var sly_crest: StandardMaterial3D

var sly_heads: Array[Node3D] = []
var sly_lights: Array[OmniLight3D] = []
var sly_torches: Array[OmniLight3D] = []
var sly_torch_energy: Array[float] = []

var sly_dust: CPUParticles3D
var sly_burst: CPUParticles3D

var sly_cinematic_camera: Camera3D
var sly_tween: Tween
var sly_awakened := false

var sly_audio_enabled := true
var sly_audio: AudioStreamPlayer
var potion_player: AudioStreamPlayer
var console_light: SpotLight3D
var _hovered_cap := -1
var opened := false
var previous_camera: Camera3D
var previous_mouse: int
var trial_camera: Camera3D

# UI nodes
var overlay: CanvasLayer
var dialogue: Label
var stats: Label
var action: Button
var close_button: Button

var _ui_root: Control
var _modal_backdrop: ColorRect
var _modal_center: CenterContainer
var _modal_eyebrow: Label
var _modal_title: Label
var _intro_steps_box: VBoxContainer
var _summary_metrics_row: HBoxContainer
var _metric_rounds: Label
var _metric_chances: Label
var _metric_score: Label
var _modal_stats_slot: VBoxContainer
var _modal_dialogue_slot: VBoxContainer
var _modal_controls_slot: HBoxContainer

var _top_bar: MarginContainer
var _round_label: Label
var _round_pips: Array[Panel] = []
var _phase_pill: Label
var _phase_pill_panel: PanelContainer
var _score_label: Label
var _chance_pips: Array[Label] = []

var _victory_banner: PanelContainer
var _victory_banner_sub: Label

var _bottom_panel: PanelContainer
var _step_pips_box: HBoxContainer
var _step_caption: Label
var _step_pips: Array[Panel] = []
var _key_badges: Array[Button] = []
var _bottom_stats_slot: VBoxContainer
var _bottom_dialogue_slot: VBoxContainer
var _bottom_controls_slot: HBoxContainer
var _controls_row: HBoxContainer
var _cinematic_active := false

var particles: CPUParticles3D
var sparks: CPUParticles3D
var feedback_light: OmniLight3D
var potion_materials: Array[StandardMaterial3D] = []
var button_materials: Array[StandardMaterial3D] = []
var potion_lights: Array[OmniLight3D] = []
var button_positions: Array[Vector3] = []
var button_tweens: Array[Tween] = []
var glow_tweens: Array[Tween] = []
@onready var potions: Array[MeshInstance3D] = [$PotionLeft, $PotionTop, $PotionRight]
@onready var caps: Array[MeshInstance3D] = [$BtnCap1, $BtnCap2, $BtnCap3]


func _ready() -> void:
	super._ready()
	for i in range(3):
		var pm := potions[i].get_surface_override_material(0).duplicate() as StandardMaterial3D
		var bm := caps[i].get_surface_override_material(0).duplicate() as StandardMaterial3D
		potions[i].set_surface_override_material(0, pm)
		caps[i].set_surface_override_material(0, bm)
		pm.emission_energy_multiplier = 0.22
		bm.emission_energy_multiplier = 0.38
		potion_materials.append(pm)
		button_materials.append(bm)
		button_positions.append(caps[i].position)
		var lamp := OmniLight3D.new()
		lamp.light_color = pm.emission
		lamp.light_energy = 0.0
		lamp.omni_range = 0.85
		potions[i].add_child(lamp)
		potion_lights.append(lamp)
		button_tweens.append(null)
		glow_tweens.append(null)
	trial_camera = Camera3D.new()
	add_child(trial_camera)
	trial_camera.position = Vector3(0, 2.08, 1.58)
	trial_camera.look_at(to_global(Vector3(0, 0.96, 0.03)))
	trial_camera.fov = 52.0
	feedback_light = OmniLight3D.new()
	add_child(feedback_light)
	feedback_light.position = Vector3(0, 1.45, 0.15)
	feedback_light.omni_range = 2.0
	feedback_light.light_energy = 0.0
	console_light = SpotLight3D.new()
	console_light.position = Vector3(0, 2.40, 0.08)
	console_light.rotation_degrees = Vector3(-86, 0, 0)
	console_light.light_color = Color(0.86, 0.96, 0.90)
	console_light.light_energy = 2.4
	console_light.spot_range = 2.9
	console_light.spot_angle = 46.0
	console_light.shadow_enabled = true
	console_light.visible = false
	add_child(console_light)
	potion_player = AudioStreamPlayer.new()
	potion_player.volume_db = -14.0
	add_child(potion_player)
	particles = _make_particles(22, false, GREEN)
	particles.position = $CauldronBrew.position + Vector3(0, 0.08, 0)
	particles.emitting = true
	sparks = _make_particles(36, true, GREEN)
	sparks.emitting = false
	_build_ui()
	call_deferred("_sly_build_chamber")


func _make_particles(count: int, burst: bool, color: Color) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.amount = count
	p.lifetime = 0.85 if burst else 1.8
	p.one_shot = burst
	p.explosiveness = 0.9 if burst else 0.0
	p.direction = Vector3.UP
	p.spread = 75.0 if burst else 24.0
	p.gravity = Vector3(0, -0.25 if burst else 0.08, 0)
	p.initial_velocity_min = 0.18
	p.initial_velocity_max = 0.85 if burst else 0.35
	p.scale_amount_min = 0.45
	p.scale_amount_max = 1.0
	var mesh := SphereMesh.new()
	mesh.radius = 0.018
	mesh.height = 0.036
	mesh.radial_segments = 6
	mesh.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mesh.material = mat
	p.mesh = mesh
	p.color = color
	add_child(p)
	return p


func get_prompt() -> String:
	if GameManager.state == GameManager.MissionState.TRAPPED_IN_ROOM2:
		return super.get_prompt()
	if trial_won:
		return "[E] View Snape's Trial Record"
	return super.get_prompt()


func interact(player: Node3D) -> void:
	if GameManager.state == GameManager.MissionState.TRAPPED_IN_ROOM2:
		super.interact(player)
		return
	if opened or GameManager.is_modal_open:
		return
	# Preserve the original interaction signal, without changing mission state or relics.
	GameManager.emit_signal("mission_station_interacted", station_id, step_number, station_title)
	previous_camera = get_viewport().get_camera_3d()
	previous_mouse = Input.get_mouse_mode()
	opened = true
	GameManager.set_trial_overlay_open(true, true)
	SoundFX.play_ui(self, &"ui_modal", -7.0)
	console_light.show()
	trial_camera.make_current()
	overlay.show()
	if trial_won:
		_show_completed_record()
	else:
		_new_attempt()


func _show_completed_record() -> void:
	generation += 1
	phase = Phase.WON
	_cinematic_active = false
	score = maxi(0, last_attempt_score)
	attempts_left = won_attempts_left
	_say("You have already mastered Snape's Memory Trial. Recorded score: %d points. Proceed to Flitwick's chamber." % score)
	_set_action("")
	close_button.text = "Back to Chamber [Esc]"
	_refresh()


func _new_attempt() -> void:
	if trial_won:
		_show_completed_record()
		return
	generation += 1
	_cinematic_active = false
	_reset_glows()
	sequence.clear()
	entered_sequence.clear()
	level = 1
	cursor = 0
	score = 0
	_attempt_has_input = false
	mistakes = 0
	attempts_left = MAX_ATTEMPTS
	phase = Phase.INTRO
	close_button.text = "Leave [Esc]"
	var instructions := "Observe the potions, then repeat their order using the rune keys. Five rounds, each with a fresh, longer and faster sequence. Three mistakes end the trial. Try not to embarrass yourself."
	if last_attempt_score >= 0:
		instructions += " Last attempt: %d points." % last_attempt_score
	_say(instructions)
	_set_action("Begin Trial")
	_refresh()


func _generate_sequence() -> void:
	# Fresh patterns, not an extension of the previous round or retry.
	var previous: Array[int] = sequence.duplicate()
	var length := level + 2
	while true:
		sequence.clear()
		for i in range(length):
			sequence.append(randi_range(0, 2))
		# Require at least two distinct potions and reject the old prefix.
		var varied := false
		for i in range(1, length):
			if sequence[i] != sequence[0]:
				varied = true
				break
		if varied and (previous.is_empty() or sequence.slice(0, previous.size()) != previous):
			return


func _start_round() -> void:
	phase = Phase.WATCH
	cursor = 0
	entered_sequence.clear()
	_generate_sequence()
	_rebuild_step_pips(sequence.size())
	_refresh()
	_set_action("")
	_say("Round %d. %s" % [level, ["Observe carefully.", "A little concentration, if you please.", "Now, without hesitation.", "The brew grows impatient.", "Your final examination."][level - 1]])
	var token := generation
	await get_tree().create_timer(1.15, false).timeout
	if not _valid(token):
		return
	var duration := maxf(0.28, 0.72 - (level - 1) * 0.11)
	for step_i in range(sequence.size()):
		var index := sequence[step_i]
		_glow(index, true, 0.10)
		_highlight_badge(index, true)
		_set_watch_pip(step_i)
		_play_potion_tone(index)
		await get_tree().create_timer(duration, false).timeout
		if not _valid(token):
			return
		_glow(index, false, 0.12)
		_highlight_badge(index, false)
		await get_tree().create_timer(maxf(0.18, duration * 0.42), false).timeout
		if not _valid(token):
			return
	phase = Phase.INPUT
	_clear_step_pips()
	_say("Your turn. Click the rune keys, use the potion badges, or press 1, 2, 3.")
	_refresh()


func _valid(token: int) -> bool:
	return opened and token == generation and is_inside_tree()


func _input(event: InputEvent) -> void:
	if not opened or get_tree().paused:
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_close()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var index := -1
		match event.physical_keycode:
			KEY_1, KEY_KP_1: index = 0
			KEY_2, KEY_KP_2: index = 1
			KEY_3, KEY_KP_3: index = 2
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				if phase in [Phase.INTRO, Phase.RETRY, Phase.LOST]:
					get_viewport().set_input_as_handled()
					_action_pressed()
					return
				elif phase == Phase.WON:
					get_viewport().set_input_as_handled()
					_close()
					return
		if index >= 0:
			get_viewport().set_input_as_handled()
			_choose(index)


func _unhandled_input(event: InputEvent) -> void:
	if not opened or phase != Phase.INPUT:
		return
	if event is InputEventMouseMotion:
		_update_cap_hover(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		# Pick the existing 3D caps in screen space; no replacement buttons or shared collision edits.
		var closest := _cap_at(event.position)
		if closest >= 0:
			get_viewport().set_input_as_handled()
			_choose(closest)


func _cap_at(screen_pos: Vector2) -> int:
	var closest := -1
	var distance := 48.0
	for i in range(3):
		var d := trial_camera.unproject_position(caps[i].global_position).distance_to(screen_pos)
		if d < distance:
			distance = d
			closest = i
	return closest


func _set_hover_cursor(pointing: bool) -> void:
	if DisplayServer.get_name() != "headless":
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if pointing else Input.CURSOR_ARROW)


func _update_cap_hover(screen_pos: Vector2) -> void:
	var hovered := _cap_at(screen_pos)
	if hovered == _hovered_cap:
		return
	_hovered_cap = hovered
	_set_hover_cursor(_hovered_cap >= 0)
	for i in range(3):
		if button_tweens[i] == null or not button_tweens[i].is_running():
			button_materials[i].emission_energy_multiplier = 1.85 if i == _hovered_cap else 0.38
		_highlight_badge(i, i == _hovered_cap)


func _choose(index: int) -> void:
	if phase != Phase.INPUT:
		return
	_hovered_cap = -1
	_set_hover_cursor(false)
	_attempt_has_input = true
	phase = Phase.FEEDBACK
	_press(index)
	var token := generation
	if index != sequence[cursor]:
		_play_potion_tone(-1)
		mistakes += 1
		attempts_left -= 1
		_mark_step_pip_wrong(cursor)
		_say("Wrong. A remarkable talent for remembering absolutely nothing. Chances remaining: %d." % attempts_left)
		_flash(RED, 1.7)
		_burst(caps[index].position, RED)
		_refresh()
		await get_tree().create_timer(0.65, false).timeout
		if not _valid(token):
			return
		if attempts_left > 0:
			phase = Phase.RETRY
			_say("Again. A different sequence awaits. You have %d chances left; do not squander them." % attempts_left)
			_set_action("Retry Round")
		else:
			phase = Phase.LOST
			_record_attempt()
			_say("Three mistakes. Class dismissed. Final score: %d. Levels completed: %d/%d. You may leave for Flitwick's chamber or try again." % [score, level - 1, LEVELS])
			_set_action("Try Again")
		_refresh()
		return
	_play_potion_tone(index)
	entered_sequence.append(index)
	cursor += 1
	var round_completed := cursor == sequence.size()
	var bonus := 50 if mistakes == 0 else 0
	if round_completed:
		score += level * 100 + bonus
		highest = maxi(highest, level)
	_glow(index, true, 0.08)
	_highlight_badge(index, true)
	_burst(caps[index].position, GREEN)
	_say("Correct. Even a stopped clock is right twice a day.")
	_refresh()
	await get_tree().create_timer(0.24, false).timeout
	if not _valid(token):
		return
	_glow(index, false, 0.13)
	_highlight_badge(index, false)
	if not round_completed:
		phase = Phase.INPUT
		_refresh()
		return
	if level == LEVELS:
		trial_won = true
		won_attempts_left = attempts_left
		phase = Phase.WON
		_cinematic_active = true
		_record_attempt()
		_say("Impressive. Five rounds, and not a single cauldron exploded. Final score: %d. Proceed to Flitwick's chamber." % score)
		_set_action("")
		close_button.text = "Continue [Esc]"
		_refresh()
		_victory(token)
	else:
		_say("Adequate. Round complete: +%d points. Prepare for a longer sequence." % (level * 100 + bonus))
		_refresh()
		await get_tree().create_timer(1.25, false).timeout
		if not _valid(token):
			return
		level += 1
		mistakes = 0
		_start_round()


func _retry() -> void:
	if phase != Phase.RETRY or attempts_left <= 0:
		return
	generation += 1
	_reset_glows()
	_start_round()


func _glow(index: int, active: bool, duration: float) -> void:
	if glow_tweens[index] != null:
		glow_tweens[index].kill()
	var t := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	glow_tweens[index] = t
	t.tween_property(potion_materials[index], "emission_energy_multiplier", 5.0 if active else 0.22, duration)
	t.tween_property(potion_lights[index], "light_energy", 0.95 if active else 0.0, duration)


func _press(index: int) -> void:
	if button_tweens[index] != null:
		button_tweens[index].kill()
	var t := create_tween()
	button_tweens[index] = t
	t.tween_property(caps[index], "position", button_positions[index] - Vector3(0, 0.015, 0), 0.07)
	t.parallel().tween_property(button_materials[index], "emission_energy_multiplier", 4.0, 0.07)
	t.tween_property(caps[index], "position", button_positions[index], 0.15)
	t.parallel().tween_property(button_materials[index], "emission_energy_multiplier", 0.38, 0.15)


var flash_tween: Tween
func _flash(color: Color, energy: float) -> void:
	if flash_tween != null:
		flash_tween.kill()
	feedback_light.light_color = color
	feedback_light.light_energy = energy
	flash_tween = create_tween()
	flash_tween.tween_property(feedback_light, "light_energy", 0.0, 0.65)


func _burst(at: Vector3, color: Color) -> void:
	sparks.position = at + Vector3(0, 0.12, 0)
	sparks.color = color
	sparks.restart()
	sparks.emitting = true


func _victory(token: int) -> void:
	# ORIGINAL VICTORY EFFECTS — PRESERVED
	for i in range(3):
		if not _valid(token):
			return
		_glow(i, true, 0.2)
		_flash(GREEN if i % 2 == 0 else SILVER, 2.0)
		_burst(potions[i].position, SILVER if i % 2 == 0 else GREEN)
		await get_tree().create_timer(0.32, false).timeout

	if _valid(token):
		for i in range(3):
			_glow(i, false, 0.5)
		await _sly_victory(token)
		if _valid(token):
			_cinematic_active = false
			_refresh()


func _reset_glows() -> void:
	for i in range(3):
		if glow_tweens[i] != null:
			glow_tweens[i].kill()
		if button_tweens[i] != null:
			button_tweens[i].kill()
		potion_materials[i].emission_energy_multiplier = 0.22
		potion_lights[i].light_energy = 0.0
		button_materials[i].emission_energy_multiplier = 0.38
		caps[i].position = button_positions[i]
		_highlight_badge(i, false)
	if flash_tween != null:
		flash_tween.kill()
	feedback_light.light_energy = 0.0
	sparks.emitting = false
	_hovered_cap = -1
	_set_hover_cursor(false)
	if not trial_won:
		_sly_reset_visuals()


func _record_attempt() -> void:
	if not _attempt_has_input:
		return
	_attempt_has_input = false
	last_attempt_score = score
	attempt_recorded.emit()


func _close() -> void:
	_record_attempt()
	generation += 1
	opened = false
	_cinematic_active = false
	phase = Phase.CLOSED
	SoundFX.play_ui(self, &"ui_back", -8.0)
	_reset_glows()
	if trial_won and is_instance_valid(sly_decor):
		if sly_tween != null and sly_tween.is_valid():
			sly_tween.kill()
		for i in range(sly_torches.size()):
			_sly_set_torch_energy(sly_torches[i], sly_torch_energy[i])
		for head in sly_heads:
			head.scale = Vector3.ONE
		for lamp in sly_lights:
			lamp.light_energy = 1.6
		if not sly_lights.is_empty():
			sly_lights.back().light_energy = 2.4
		if is_instance_valid(sly_eye):
			sly_eye.emission_energy_multiplier = 2.2
		if is_instance_valid(sly_crest):
			sly_crest.emission_energy_multiplier = 2.5
	console_light.hide()
	overlay.hide()
	if is_instance_valid(previous_camera):
		previous_camera.make_current()
	GameManager.set_trial_overlay_open(false)
	Input.set_mouse_mode(previous_mouse)


func _exit_tree() -> void:
	if opened:
		_set_hover_cursor(false)
		GameManager.set_trial_overlay_open(false)
		Input.set_mouse_mode(previous_mouse)


func _say(line: String) -> void:
	dialogue.text = line


func _refresh() -> void:
	if phase == Phase.WON:
		stats.text = "Trial Mastered   ·   All %d Rounds Cleared   ·   Score: %d" % [LEVELS, score]
	elif phase == Phase.LOST:
		stats.text = "Trial Ended   ·   Rounds Cleared: %d/%d   ·   Score: %d" % [level - 1, LEVELS, score]
	else:
		stats.text = "Round %d of %d   ·   Chances: %d/%d   ·   Score: %d" % [level, LEVELS, attempts_left, MAX_ATTEMPTS, score]
	_sync_ui_layout()


func _set_action(label: String) -> void:
	action.text = label
	action.visible = not label.is_empty()


func _action_pressed() -> void:
	SoundFX.play_ui(self, &"ui_confirm", -7.5)
	match phase:
		Phase.INTRO: _start_round()
		Phase.RETRY: _retry()
		Phase.LOST: _new_attempt()


func _sync_ui_layout() -> void:
	var use_centered := phase == Phase.INTRO or phase == Phase.LOST or (phase == Phase.WON and not _cinematic_active)
	_modal_backdrop.visible = use_centered
	_modal_center.visible = use_centered
	_modal_center.mouse_filter = Control.MOUSE_FILTER_STOP if use_centered else Control.MOUSE_FILTER_IGNORE
	_top_bar.visible = not use_centered and not (phase == Phase.WON and _cinematic_active)
	_victory_banner.visible = phase == Phase.WON and _cinematic_active
	_bottom_panel.visible = not use_centered

	if use_centered:
		_reparent_if_needed(stats, _modal_stats_slot)
		_reparent_if_needed(dialogue, _modal_dialogue_slot)
		_reparent_if_needed(_controls_row, _modal_controls_slot)
		_intro_steps_box.visible = phase == Phase.INTRO
		_summary_metrics_row.visible = phase == Phase.LOST or phase == Phase.WON
		stats.visible = phase == Phase.INTRO
		dialogue.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dialogue.add_theme_color_override("font_color", INK)
		stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stats.modulate = Color.WHITE
		stats.add_theme_color_override("font_color", SLYTHERIN_INK)
		if phase == Phase.INTRO:
			_modal_eyebrow.text = "SLYTHERIN CHAMBER · TRIAL OF CUNNING"
			_modal_eyebrow.add_theme_color_override("font_color", SLYTHERIN_INK)
			_modal_title.text = "Snape's Memory Trial"
			_modal_title.add_theme_color_override("font_color", SLYTHERIN_INK)
		elif phase == Phase.LOST:
			_modal_eyebrow.text = "TRIAL CONCLUDED"
			_modal_eyebrow.add_theme_color_override("font_color", WINE)
			_modal_title.text = "Class Dismissed"
			_modal_title.add_theme_color_override("font_color", WINE)
			_metric_rounds.text = "%d / %d" % [level - 1, LEVELS]
			_metric_chances.text = "0 / %d" % MAX_ATTEMPTS
			_metric_score.text = "%d" % score
		else:
			var is_record := last_attempt_score >= 0 and close_button.text.begins_with("Back")
			_modal_eyebrow.text = "SLYTHERIN TRIAL RECORD" if is_record else "SLYTHERIN CHAMBER AWAKENED"
			_modal_eyebrow.add_theme_color_override("font_color", SLYTHERIN_INK)
			_modal_title.text = "Trial Record" if is_record else "Trial Mastered"
			_modal_title.add_theme_color_override("font_color", SLYTHERIN_INK)
			_metric_rounds.text = "%d / %d" % [LEVELS, LEVELS]
			_metric_chances.text = "%d / %d" % [attempts_left, MAX_ATTEMPTS]
			_metric_score.text = "%d" % score
	else:
		_reparent_if_needed(stats, _bottom_stats_slot)
		_reparent_if_needed(dialogue, _bottom_dialogue_slot)
		_reparent_if_needed(_controls_row, _bottom_controls_slot)
		stats.visible = phase != Phase.WON
		dialogue.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		dialogue.add_theme_color_override("font_color", Color("efe7d4"))
		stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		stats.add_theme_color_override("font_color", Color.WHITE)
		stats.modulate = RED if phase == Phase.RETRY else GREEN if phase == Phase.WON else SILVER

		_round_label.text = "ROUND %d / %d" % [level, LEVELS]
		for i in range(_round_pips.size()):
			var pip_style := _round_pips[i].get_theme_stylebox("panel") as StyleBoxFlat
			if i < level - 1:
				pip_style.bg_color = GREEN
				pip_style.border_color = GREEN.lightened(0.25)
			elif i == level - 1:
				pip_style.bg_color = GOLD
				pip_style.border_color = Color("fff2c4")
			else:
				pip_style.bg_color = Color(0.10, 0.16, 0.13, 0.85)
				pip_style.border_color = Color(0.38, 0.50, 0.44, 0.8)

		_score_label.text = "SCORE: %d" % score
		for i in range(_chance_pips.size()):
			var active := i < attempts_left
			_chance_pips[i].text = "◆" if active else "◇"
			_chance_pips[i].add_theme_color_override("font_color", GREEN if active else RED.darkened(0.15))

		var pill_text := "OBSERVE SEQUENCE"
		var pill_bg := Color(0.08, 0.18, 0.13, 0.95)
		var pill_border := Color(0.55, 0.74, 0.65)
		var pill_fg := SILVER
		match phase:
			Phase.INPUT:
				pill_text = "YOUR TURN · REPEAT ORDER"
				pill_bg = Color(0.09, 0.30, 0.19, 0.98)
				pill_border = GREEN
				pill_fg = Color("e8fff0")
			Phase.FEEDBACK:
				pill_text = "VERIFYING BREW..."
				pill_bg = Color(0.12, 0.22, 0.17, 0.95)
				pill_border = GOLD
				pill_fg = Color("fff2cc")
			Phase.RETRY:
				pill_text = "MISTAKE · RETRY ROUND"
				pill_bg = Color(0.32, 0.06, 0.08, 0.96)
				pill_border = RED
				pill_fg = Color("ffd9d9")
		_phase_pill.text = pill_text
		_phase_pill.add_theme_color_override("font_color", pill_fg)
		var pill_style := _phase_pill_panel.get_theme_stylebox("panel") as StyleBoxFlat
		pill_style.bg_color = pill_bg
		pill_style.border_color = pill_border

		if phase == Phase.WON and _cinematic_active:
			_victory_banner_sub.text = "Five rounds mastered   ·   Final Score: %d   ·   Flitwick's chamber is open" % score

		var show_gameplay_helpers := phase != Phase.WON
		_step_pips_box.get_parent().visible = show_gameplay_helpers
		if show_gameplay_helpers:
			_step_caption.text = "Sequence (%d/%d):" % [entered_sequence.size(), sequence.size()]
			for i in range(_step_pips.size()):
				var s_style := _step_pips[i].get_theme_stylebox("panel") as StyleBoxFlat
				if i < entered_sequence.size():
					var p_idx := entered_sequence[i]
					s_style.bg_color = POTION_COLORS[p_idx]
					s_style.border_color = Color.WHITE
				else:
					s_style.bg_color = Color(0.09, 0.15, 0.12, 0.9)
					s_style.border_color = Color(0.45, 0.60, 0.52, 0.85)
		for i in range(_key_badges.size()):
			_key_badges[i].disabled = phase != Phase.INPUT


func _reparent_if_needed(node: Control, target: Control) -> void:
	if node.get_parent() != target:
		node.reparent(target, false)


func _rebuild_step_pips(count: int) -> void:
	for pip in _step_pips:
		pip.queue_free()
	_step_pips.clear()
	for _i in range(count):
		var pip := Panel.new()
		pip.custom_minimum_size = Vector2(18, 18)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.09, 0.15, 0.12, 0.9)
		style.border_color = Color(0.45, 0.60, 0.52, 0.85)
		style.set_border_width_all(2)
		style.set_corner_radius_all(9)
		pip.add_theme_stylebox_override("panel", style)
		_step_pips_box.add_child(pip)
		_step_pips.append(pip)


func _set_watch_pip(step_idx: int) -> void:
	for i in range(_step_pips.size()):
		var style := _step_pips[i].get_theme_stylebox("panel") as StyleBoxFlat
		if i == step_idx:
			style.bg_color = SILVER
			style.border_color = Color.WHITE
		elif i < step_idx:
			style.bg_color = Color(0.32, 0.54, 0.42, 0.9)
			style.border_color = Color(0.60, 0.80, 0.68)
		else:
			style.bg_color = Color(0.09, 0.15, 0.12, 0.9)
			style.border_color = Color(0.45, 0.60, 0.52, 0.85)
	_step_caption.text = "Observing (%d/%d):" % [step_idx + 1, sequence.size()]


func _clear_step_pips() -> void:
	for pip in _step_pips:
		var style := pip.get_theme_stylebox("panel") as StyleBoxFlat
		style.bg_color = Color(0.09, 0.15, 0.12, 0.9)
		style.border_color = Color(0.45, 0.60, 0.52, 0.85)


func _mark_step_pip_wrong(step_idx: int) -> void:
	if step_idx >= 0 and step_idx < _step_pips.size():
		var style := _step_pips[step_idx].get_theme_stylebox("panel") as StyleBoxFlat
		style.bg_color = RED
		style.border_color = Color("ffd0d0")


func _highlight_badge(index: int, active: bool) -> void:
	if index < 0 or index >= _key_badges.size():
		return
	var btn := _key_badges[index]
	var normal := btn.get_theme_stylebox("normal") as StyleBoxFlat
	var col: Color = POTION_COLORS[index]
	if active:
		normal.bg_color = col.darkened(0.45)
		normal.border_color = col.lightened(0.35)
		normal.set_border_width_all(2)
	else:
		normal.bg_color = Color(0.04, 0.09, 0.065, 0.94)
		normal.border_color = col.lerp(SILVER, 0.25)
		normal.set_border_width_all(2)


func _style_trial_button(btn: Button, primary: bool) -> void:
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.custom_minimum_size = Vector2(142, 42)
	btn.add_theme_font_override("font", WIZARD_SERIF)
	btn.add_theme_font_size_override("font_size", 20 if primary else 18)
	btn.add_theme_color_override("font_color", Color("efe3c4"))
	btn.add_theme_color_override("font_hover_color", Color("fff8e5"))
	btn.add_theme_color_override("font_pressed_color", Color("efe3c4"))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.08, 0.28, 0.17, 1.0) if primary else Color(0.14, 0.18, 0.16, 1.0)
	normal.border_color = Color(0.62, 0.84, 0.68, 1.0) if primary else Color(0.48, 0.60, 0.54, 1.0)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(5)
	normal.content_margin_left = 18
	normal.content_margin_right = 18
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.12, 0.38, 0.24, 1.0) if primary else Color(0.20, 0.26, 0.23, 1.0)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.05, 0.18, 0.11, 1.0)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)


func _hud_card_style(padding_v := 10.0, padding_h := 18.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.025, 0.068, 0.048, 0.93)
	s.border_color = Color(0.56, 0.78, 0.66)
	s.set_border_width_all(2)
	s.set_corner_radius_all(8)
	s.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	s.shadow_size = 10
	s.content_margin_left = padding_h
	s.content_margin_right = padding_h
	s.content_margin_top = padding_v
	s.content_margin_bottom = padding_v
	return s


func _make_label(text_val: String, size: int, color: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var lbl := Label.new()
	lbl.text = text_val
	lbl.horizontal_alignment = align
	lbl.add_theme_font_override("font", WIZARD_SERIF)
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return lbl


func _build_ui() -> void:
	overlay = CanvasLayer.new()
	overlay.layer = 20
	add_child(overlay)

	_ui_root = Control.new()
	_ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(_ui_root)

	# 1. Centered Parchment Briefing / Summary Modal
	_modal_backdrop = ColorRect.new()
	_modal_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.color = Color(0.015, 0.032, 0.024, 0.58)
	_modal_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_root.add_child(_modal_backdrop)

	_modal_center = CenterContainer.new()
	_modal_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_root.add_child(_modal_center)

	var modal_panel := PanelContainer.new()
	modal_panel.custom_minimum_size = Vector2(640, 0)
	modal_panel.add_theme_stylebox_override("panel", SCROLL_FRAME)
	_modal_center.add_child(modal_panel)

	var modal_box := VBoxContainer.new()
	modal_box.add_theme_constant_override("separation", 10)
	modal_panel.add_child(modal_box)

	_modal_eyebrow = _make_label("SLYTHERIN CHAMBER · TRIAL OF CUNNING", 14, SLYTHERIN_INK)
	modal_box.add_child(_modal_eyebrow)
	_modal_title = _make_label("Snape's Memory Trial", 36, SLYTHERIN_INK)
	modal_box.add_child(_modal_title)

	_intro_steps_box = VBoxContainer.new()
	_intro_steps_box.add_theme_constant_override("separation", 6)
	modal_box.add_child(_intro_steps_box)
	_add_briefing_step(_intro_steps_box, "1", "Watch the potion sequence", "Ruby (left), Sapphire (top), and Emerald (right) flasks ignite in order across 5 rounds.")
	_add_briefing_step(_intro_steps_box, "2", "Repeat on the rune keys", "Click the glowing 3D keys, click the potion badges, or press keys 1, 2, 3.")
	_add_briefing_step(_intro_steps_box, "3", "Guard your three chances", "Error-free rounds earn a +50 bonus. Three mistakes end the attempt.")

	_summary_metrics_row = HBoxContainer.new()
	_summary_metrics_row.add_theme_constant_override("separation", 10)
	modal_box.add_child(_summary_metrics_row)
	_metric_rounds = _add_metric_card(_summary_metrics_row, "ROUNDS CLEARED", "0 / 5", false)
	_metric_chances = _add_metric_card(_summary_metrics_row, "CHANCES LEFT", "3 / 3", false)
	_metric_score = _add_metric_card(_summary_metrics_row, "FINAL SCORE", "0", true)

	_modal_stats_slot = VBoxContainer.new()
	modal_box.add_child(_modal_stats_slot)
	_modal_dialogue_slot = VBoxContainer.new()
	modal_box.add_child(_modal_dialogue_slot)
	_modal_controls_slot = HBoxContainer.new()
	_modal_controls_slot.alignment = BoxContainer.ALIGNMENT_CENTER
	modal_box.add_child(_modal_controls_slot)

	# 2. Top Gameplay Status Bar
	_top_bar = MarginContainer.new()
	_top_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top"]:
		_top_bar.add_theme_constant_override("margin_" + side, 22)
	_ui_root.add_child(_top_bar)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 14)
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.add_child(top_row)

	var round_card := PanelContainer.new()
	round_card.custom_minimum_size = Vector2(180, 0)
	round_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	round_card.add_theme_stylebox_override("panel", _hud_card_style(9.0, 16.0))
	top_row.add_child(round_card)
	var round_box := VBoxContainer.new()
	round_box.add_theme_constant_override("separation", 5)
	round_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	round_card.add_child(round_box)
	_round_label = _make_label("ROUND 1 / 5", 16, SILVER)
	round_box.add_child(_round_label)
	var round_pips_row := HBoxContainer.new()
	round_pips_row.alignment = BoxContainer.ALIGNMENT_CENTER
	round_pips_row.add_theme_constant_override("separation", 7)
	round_pips_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	round_box.add_child(round_pips_row)
	for _i in range(LEVELS):
		var rp := Panel.new()
		rp.custom_minimum_size = Vector2(14, 14)
		rp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rps := StyleBoxFlat.new()
		rps.set_border_width_all(2)
		rps.set_corner_radius_all(7)
		rp.add_theme_stylebox_override("panel", rps)
		round_pips_row.add_child(rp)
		_round_pips.append(rp)

	var center_card := PanelContainer.new()
	center_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_card.add_theme_stylebox_override("panel", _hud_card_style(9.0, 20.0))
	top_row.add_child(center_card)
	var center_box := VBoxContainer.new()
	center_box.add_theme_constant_override("separation", 4)
	center_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_card.add_child(center_box)
	center_box.add_child(_make_label("Professor Snape  ·  The Memory Trial", 24, SILVER))
	_phase_pill_panel = PanelContainer.new()
	_phase_pill_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_phase_pill_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pill_style := StyleBoxFlat.new()
	pill_style.set_border_width_all(1)
	pill_style.set_corner_radius_all(4)
	pill_style.content_margin_left = 12
	pill_style.content_margin_right = 12
	pill_style.content_margin_top = 2
	pill_style.content_margin_bottom = 2
	_phase_pill_panel.add_theme_stylebox_override("panel", pill_style)
	center_box.add_child(_phase_pill_panel)
	_phase_pill = _make_label("OBSERVE SEQUENCE", 14, SILVER)
	_phase_pill_panel.add_child(_phase_pill)

	var chance_card := PanelContainer.new()
	chance_card.custom_minimum_size = Vector2(180, 0)
	chance_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chance_card.add_theme_stylebox_override("panel", _hud_card_style(9.0, 16.0))
	top_row.add_child(chance_card)
	var chance_box := VBoxContainer.new()
	chance_box.add_theme_constant_override("separation", 2)
	chance_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chance_card.add_child(chance_box)
	_score_label = _make_label("SCORE: 0", 16, GOLD)
	chance_box.add_child(_score_label)
	var chances_row := HBoxContainer.new()
	chances_row.alignment = BoxContainer.ALIGNMENT_CENTER
	chances_row.add_theme_constant_override("separation", 8)
	chances_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chance_box.add_child(chances_row)
	for _i in range(MAX_ATTEMPTS):
		var orb := _make_label("◆", 22, GREEN)
		chances_row.add_child(orb)
		_chance_pips.append(orb)

	# 3. Sleek Victory Celebration Banner (shown during the 3D cinematic only)
	_victory_banner = PanelContainer.new()
	_victory_banner.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_victory_banner.offset_left = 260
	_victory_banner.offset_right = -260
	_victory_banner.offset_top = 22
	_victory_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_victory_banner.add_theme_stylebox_override("panel", _hud_card_style(12.0, 24.0))
	_ui_root.add_child(_victory_banner)
	var v_box := VBoxContainer.new()
	v_box.add_theme_constant_override("separation", 4)
	v_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_victory_banner.add_child(v_box)
	v_box.add_child(_make_label("THE CHAMBER HAS AWAKENED", 26, GREEN))
	_victory_banner_sub = _make_label("", 17, SILVER)
	v_box.add_child(_victory_banner_sub)

	# 4. Bottom Gameplay Bar (grows upward cleanly, never clips)
	_bottom_panel = PanelContainer.new()
	_bottom_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_bottom_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bottom_panel.offset_left = 180
	_bottom_panel.offset_right = -180
	_bottom_panel.offset_top = -96
	_bottom_panel.offset_bottom = -16
	_bottom_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom_panel.add_theme_stylebox_override("panel", _hud_card_style(12.0, 20.0))
	_ui_root.add_child(_bottom_panel)

	var bottom_box := VBoxContainer.new()
	bottom_box.add_theme_constant_override("separation", 8)
	bottom_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom_panel.add_child(bottom_box)

	var helper_row := HBoxContainer.new()
	helper_row.add_theme_constant_override("separation", 16)
	helper_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_box.add_child(helper_row)

	var steps_wrap := HBoxContainer.new()
	steps_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	steps_wrap.add_theme_constant_override("separation", 8)
	steps_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	helper_row.add_child(steps_wrap)
	_step_caption = _make_label("Sequence:", 16, SILVER, HORIZONTAL_ALIGNMENT_LEFT)
	steps_wrap.add_child(_step_caption)
	_step_pips_box = HBoxContainer.new()
	_step_pips_box.add_theme_constant_override("separation", 6)
	_step_pips_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	steps_wrap.add_child(_step_pips_box)

	var badges_row := HBoxContainer.new()
	badges_row.add_theme_constant_override("separation", 8)
	badges_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	helper_row.add_child(badges_row)
	for i in range(3):
		var badge := Button.new()
		badge.text = "[%d] %s" % [i + 1, POTION_NAMES[i]]
		badge.focus_mode = Control.FOCUS_NONE
		badge.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		badge.add_theme_font_override("font", WIZARD_SERIF)
		badge.add_theme_font_size_override("font_size", 15)
		badge.add_theme_color_override("font_color", Color("f4ede0"))
		badge.add_theme_color_override("font_hover_color", Color.WHITE)
		badge.add_theme_color_override("font_disabled_color", Color(0.75, 0.80, 0.77, 0.72))
		var b_style := StyleBoxFlat.new()
		b_style.bg_color = Color(0.04, 0.09, 0.065, 0.94)
		b_style.border_color = POTION_COLORS[i].lerp(SILVER, 0.25)
		b_style.set_border_width_all(2)
		b_style.set_corner_radius_all(5)
		b_style.content_margin_left = 10
		b_style.content_margin_right = 10
		b_style.content_margin_top = 4
		b_style.content_margin_bottom = 4
		var b_hover := b_style.duplicate() as StyleBoxFlat
		b_hover.bg_color = POTION_COLORS[i].darkened(0.50)
		var b_disabled := b_style.duplicate() as StyleBoxFlat
		b_disabled.bg_color = Color(0.03, 0.06, 0.045, 0.70)
		badge.add_theme_stylebox_override("normal", b_style)
		badge.add_theme_stylebox_override("hover", b_hover)
		badge.add_theme_stylebox_override("pressed", b_hover)
		badge.add_theme_stylebox_override("disabled", b_disabled)
		badge.pressed.connect(_choose.bind(i))
		badges_row.add_child(badge)
		_key_badges.append(badge)

	_bottom_stats_slot = VBoxContainer.new()
	_bottom_stats_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_box.add_child(_bottom_stats_slot)
	_bottom_dialogue_slot = VBoxContainer.new()
	_bottom_dialogue_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_box.add_child(_bottom_dialogue_slot)
	_bottom_controls_slot = HBoxContainer.new()
	_bottom_controls_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_box.add_child(_bottom_controls_slot)

	# Shared persistent stats, dialogue, and control buttons (preserves test refs & signal hooks).
	stats = _make_label("", 17, SILVER, HORIZONTAL_ALIGNMENT_LEFT)
	_modal_stats_slot.add_child(stats)

	dialogue = _make_label("", 19, INK, HORIZONTAL_ALIGNMENT_CENTER)
	dialogue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue.custom_minimum_size.y = 38
	_modal_dialogue_slot.add_child(dialogue)

	_controls_row = HBoxContainer.new()
	_controls_row.add_theme_constant_override("separation", 12)
	_controls_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_modal_controls_slot.add_child(_controls_row)

	close_button = Button.new()
	close_button.text = "Leave [Esc]"
	close_button.focus_mode = Control.FOCUS_NONE
	_style_trial_button(close_button, false)
	close_button.pressed.connect(_close)
	_controls_row.add_child(close_button)

	action = Button.new()
	action.focus_mode = Control.FOCUS_NONE
	_style_trial_button(action, true)
	action.pressed.connect(_action_pressed)
	_controls_row.add_child(action)

	overlay.hide()


func _add_briefing_step(parent: VBoxContainer, num: String, title_txt: String, detail_txt: String) -> void:
	var card := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = LIGHT_PARCHMENT
	s.border_color = PARCHMENT_EDGE
	s.set_border_width_all(1)
	s.set_corner_radius_all(5)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	card.add_theme_stylebox_override("panel", s)
	parent.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	var badge := _make_label(num, 22, SLYTHERIN_INK)
	badge.custom_minimum_size.x = 24
	row.add_child(badge)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", 1)
	row.add_child(copy)
	copy.add_child(_make_label(title_txt, 21, SLYTHERIN_INK, HORIZONTAL_ALIGNMENT_LEFT))
	var desc := _make_label(detail_txt, 17, INK, HORIZONTAL_ALIGNMENT_LEFT)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.add_child(desc)


func _add_metric_card(parent: HBoxContainer, heading: String, initial: String, accent: bool) -> Label:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.x = 158
	var s := StyleBoxFlat.new()
	s.bg_color = SLYTHERIN_INK if accent else LIGHT_PARCHMENT
	s.border_color = GOLD if accent else PARCHMENT_EDGE
	s.set_border_width_all(1)
	s.set_corner_radius_all(5)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	card.add_theme_stylebox_override("panel", s)
	parent.add_child(card)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 4)
	card.add_child(stack)
	stack.add_child(_make_label(heading, 14, Color("d4ece0") if accent else MUTED_INK))
	var val := _make_label(initial, 30 if accent else 26, LIGHT_PARCHMENT if accent else INK)
	stack.add_child(val)
	return val


func _play_potion_tone(index: int) -> void:
	if not sly_audio_enabled or not is_instance_valid(potion_player) or DisplayServer.get_name() == "headless":
		return
	var tones: Array[float] = [392.0, 493.88, 587.33]
	var freq: float = 148.0 if index < 0 else tones[clampi(index, 0, 2)]
	var duration := 0.24 if index < 0 else 0.16
	var rate := 22050
	var count := int(rate * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var t := float(i) / float(rate)
		var env := minf(t * 28.0, 1.0) * (1.0 - float(i) / float(count))
		var wave := sin(TAU * freq * t) * 0.25 + sin(TAU * freq * 2.0 * t) * 0.08
		data.encode_s16(i * 2, int(clampf(wave * env, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	potion_player.stream = wav
	potion_player.play()


# =====================================================
# SLYTHERIN CHAMBER DECORATIONS
# =====================================================

func _sly_material(
	color: Color,
	metallic: float,
	glow: float
) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metallic
	mat.roughness = 0.42
	mat.emission_enabled = glow > 0.0
	mat.emission = color
	mat.emission_energy_multiplier = glow
	return mat


func _sly_mesh(
	parent: Node3D,
	mesh: Mesh,
	pos: Vector3,
	mat: Material
) -> MeshInstance3D:
	var object := MeshInstance3D.new()
	object.mesh = mesh
	object.material_override = mat
	parent.add_child(object)
	object.position = pos
	return object


func _sly_sphere(
	parent: Node3D,
	pos: Vector3,
	dimensions: Vector3,
	mat: Material
) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 20
	mesh.rings = 10
	var object := _sly_mesh(parent, mesh, pos, mat)
	object.scale = dimensions
	return object


func _sly_tube(
	parent: Node3D,
	points: PackedVector3Array,
	radius: float,
	mat: Material,
	taper: bool = true
) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 12
	var count := points.size()
	for i in range(count):
		var before := points[maxi(0, i - 1)]
		var after := points[mini(count - 1, i + 1)]
		var tangent := (after - before).normalized()
		var reference := Vector3.UP
		if absf(tangent.dot(reference)) > 0.95:
			reference = Vector3.RIGHT
		var normal := tangent.cross(reference).normalized()
		var binormal := tangent.cross(normal).normalized()
		var progress_value := float(i) / float(count - 1)
		var r := radius
		if taper:
			r *= lerpf(0.28, 1.0, minf(progress_value * 4.0, 1.0))
		for j in range(sides):
			var angle := TAU * float(j) / float(sides)
			var direction := (normal * cos(angle) + binormal * sin(angle))
			surface.set_normal(direction)
			surface.add_vertex(points[i] + direction * r)
	for i in range(count - 1):
		for j in range(sides):
			var a := i * sides + j
			var b := i * sides + (j + 1) % sides
			var c := a + sides
			var d := b + sides
			surface.add_index(a)
			surface.add_index(c)
			surface.add_index(b)
			surface.add_index(b)
			surface.add_index(c)
			surface.add_index(d)
	var mesh := surface.commit()
	_sly_mesh(parent, mesh, Vector3.ZERO, mat)


func _sly_create_serpent(pillar: Node3D) -> void:
	var serpent := Node3D.new()
	serpent.name = "ArchitecturalSerpent"
	pillar.add_child(serpent)
	var points := PackedVector3Array()
	var inward := Vector3(-pillar.position.x, 0, -pillar.position.z).normalized()
	var final_angle := atan2(inward.z, inward.x)
	# Snug coil hugging the 0.54m stone pillar between plinth and capital.
	for i in range(121):
		var t := float(i) / 120.0
		var angle := final_angle + (t - 1.0) * TAU * 2.25
		var point := Vector3(
			cos(angle) * 0.39,
			-1.95 + t * 3.55,
			sin(angle) * 0.39
		)
		points.append(point)
	_sly_tube(serpent, points, 0.14, sly_stone)

	var head := Node3D.new()
	serpent.add_child(head)
	head.position = points[points.size() - 1]
	head.rotation.y = atan2(inward.x, inward.z)
	_sly_sphere(head, Vector3(0, 0.05, 0.16), Vector3(0.48, 0.36, 0.68), sly_stone)
	_sly_sphere(head, Vector3(0, -0.04, 0.44), Vector3(0.38, 0.20, 0.44), sly_stone)
	_sly_sphere(head, Vector3(0, -0.12, 0.34), Vector3(0.38, 0.11, 0.48), sly_stone)
	for side in [-1.0, 1.0]:
		_sly_sphere(head, Vector3(side * 0.19, 0.13, 0.33), Vector3(0.10, 0.08, 0.11), sly_eye)
		var ridge := _sly_sphere(head, Vector3(side * 0.19, 0.19, 0.27), Vector3(0.18, 0.08, 0.26), sly_stone)
		ridge.rotation.z = side * 0.2
	var eye_light := OmniLight3D.new()
	head.add_child(eye_light)
	eye_light.position = Vector3(0, 0.14, 0.58)
	eye_light.light_color = Color(0.12, 0.96, 0.46)
	eye_light.light_energy = 0.25
	eye_light.omni_range = 2.2
	eye_light.shadow_enabled = false
	sly_lights.append(eye_light)
	sly_heads.append(head)
	var idle := head.create_tween().set_loops()
	idle.set_trans(Tween.TRANS_SINE)
	idle.set_ease(Tween.EASE_IN_OUT)
	idle.tween_property(head, "rotation:x", 0.032, 2.5)
	idle.tween_property(head, "rotation:x", -0.032, 2.5)


# =====================================================
# SLYTHERIN WALL CREST (Mounted flush on West Hearth Chimney Breast)
# =====================================================

func _sly_create_crest() -> void:
	var crest := Node3D.new()
	crest.name = "SlytherinRoyalCrest"
	sly_decor.add_child(crest)
	# Mounted flush onto the DungeonHearth chimney breast (front face at x = -4.32).
	crest.position = Vector3(-4.24, 3.45, 0)
	crest.rotation.y = PI / 2.0

	var shield := CylinderMesh.new()
	shield.top_radius = 0.78
	shield.bottom_radius = 0.78
	shield.height = 0.12
	shield.radial_segments = 48
	var background := _sly_mesh(crest, shield, Vector3.ZERO, _sly_material(Color("#09291c"), 0.35, 0.08))
	background.rotation.x = PI / 2.0

	var ring := TorusMesh.new()
	ring.inner_radius = 0.72
	ring.outer_radius = 0.82
	var frame := _sly_mesh(crest, ring, Vector3(0, 0, 0.08), sly_silver)
	frame.rotation.x = PI / 2.0

	var points := PackedVector3Array()
	for i in range(61):
		var t := float(i) / 60.0
		points.append(Vector3(sin(t * TAU * 1.25) * 0.28, -0.54 + t * 1.02, 0.14))
	_sly_tube(crest, points, 0.075, sly_crest)
	var head_position := points[points.size() - 1]
	_sly_sphere(crest, head_position + Vector3(0, 0.02, 0), Vector3(0.25, 0.21, 0.15), sly_crest)
	for side in [-1.0, 1.0]:
		_sly_sphere(crest, head_position + Vector3(side * 0.05, 0.04, 0.08), Vector3(0.036, 0.036, 0.036), sly_eye)

	var symbols := ["◇", "✧", "△", "○", "◇", "✧", "△", "○"]
	for i in range(symbols.size()):
		var angle := TAU * float(i) / float(symbols.size())
		var rune := Label3D.new()
		crest.add_child(rune)
		rune.text = symbols[i]
		rune.font = WIZARD_SERIF
		rune.font_size = 42
		rune.pixel_size = 0.0026
		rune.outline_size = 2
		rune.modulate = Color("#9ed9b5")
		rune.position = Vector3(cos(angle) * 0.62, sin(angle) * 0.62, 0.14)

	var title := Label3D.new()
	crest.add_child(title)
	title.text = "S L Y T H E R I N"
	title.font = WIZARD_SERIF
	title.font_size = 36
	title.pixel_size = 0.0026
	title.outline_size = 4
	title.modulate = SILVER
	title.position = Vector3(0, -0.92, 0.12)

	var light := OmniLight3D.new()
	crest.add_child(light)
	light.position = Vector3(0, 0, 0.65)
	light.light_color = Color("#20e98a")
	light.light_energy = 0.45
	light.omni_range = 3.5
	light.shadow_enabled = false
	sly_lights.append(light)


# =====================================================
# MAGICAL ROOM ATMOSPHERE
# =====================================================

func _sly_lamp_energy_prop(lamp: OmniLight3D) -> String:
	return "base_energy" if lamp.get_script() != null and lamp.get("base_energy") != null else "light_energy"


func _sly_upgrade_flame(
	prop: Node3D,
	mesh_name: String,
	light_name: String,
	tint_emerald: bool
) -> void:
	var flame := prop.get_node_or_null(mesh_name) as MeshInstance3D
	var lamp := prop.get_node_or_null(light_name) as OmniLight3D
	if flame:
		if tint_emerald:
			flame.material_override = _sly_material(Color("#29e98c"), 0.0, 3.0)
		var original_scale := flame.scale
		var flicker := flame.create_tween().set_loops()
		flicker.tween_property(flame, "scale", original_scale * Vector3(0.88, 1.15, 0.88), 0.55)
		flicker.tween_property(flame, "scale", original_scale, 0.65)
	if lamp:
		if tint_emerald:
			lamp.light_color = Color("#39ce83")
			lamp.omni_range = 4.6
		lamp.shadow_enabled = false
		sly_torches.append(lamp)
		sly_torch_energy.append(float(lamp.get(_sly_lamp_energy_prop(lamp))))


func _sly_create_particles(
	count: int,
	one_shot: bool,
	color: Color
) -> CPUParticles3D:
	var magic := CPUParticles3D.new()
	sly_decor.add_child(magic)
	magic.emitting = false
	magic.amount = count
	magic.lifetime = 3.2
	magic.one_shot = one_shot
	magic.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	magic.emission_box_extents = Vector3(3.6, 1.2, 3.6)
	magic.position = Vector3(0, 2.1, 0)
	magic.direction = Vector3.UP
	magic.spread = 180.0
	magic.gravity = Vector3(0, 0.04, 0)
	magic.initial_velocity_min = 0.08
	magic.initial_velocity_max = 0.65
	magic.scale_amount_min = 0.4
	magic.scale_amount_max = 1.1
	magic.explosiveness = 0.95 if one_shot else 0.0
	var particle_mesh := SphereMesh.new()
	particle_mesh.radius = 0.022
	particle_mesh.height = 0.044
	particle_mesh.radial_segments = 6
	particle_mesh.rings = 3
	var material := _sly_material(color, 0.0, 2.0)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	particle_mesh.material = material
	magic.mesh = particle_mesh
	return magic


func _sly_create_floating_books() -> void:
	for i in range(3):
		var book := Node3D.new()
		sly_decor.add_child(book)
		book.position = Vector3(-3.35, 2.25 + float(i) * 0.28, 1.85 + float(i) * 0.52)
		var cover_mat := _sly_material(Color("#163b28") if i != 1 else Color("#3c1218"), 0.15, 0.0)
		var pages_mat := _sly_material(Color("#d4cbb2"), 0.0, 0.0)
		var pages := BoxMesh.new()
		pages.size = Vector3(0.28, 0.075, 0.37)
		_sly_mesh(book, pages, Vector3.ZERO, pages_mat)
		var cover := BoxMesh.new()
		cover.size = Vector3(0.31, 0.025, 0.40)
		_sly_mesh(book, cover, Vector3(0, 0.05, 0), cover_mat)
		_sly_mesh(book, cover, Vector3(0, -0.05, 0), cover_mat)
		var ornament := BoxMesh.new()
		ornament.size = Vector3(0.08, 0.012, 0.08)
		var diamond := _sly_mesh(book, ornament, Vector3(0, 0.071, 0), sly_silver)
		diamond.rotation.y = PI / 4.0
		var y := book.position.y
		var floating := book.create_tween().set_loops()
		floating.set_trans(Tween.TRANS_SINE)
		floating.tween_property(book, "position:y", y + 0.12, 2.4 + i)
		floating.tween_property(book, "position:y", y, 2.4 + i)
		var rotation := book.create_tween().set_loops()
		rotation.tween_property(book, "rotation:y", TAU, 18.0 + i * 3.0).from(0.0)


func _sly_build_chamber() -> void:
	sly_room = get_parent() as Node3D
	if sly_room == null or sly_room.name != "RoomMission2_Snape":
		return
	if is_instance_valid(sly_decor):
		return
	sly_decor = Node3D.new()
	sly_decor.name = "SlytherinVisualEnhancements"
	sly_room.add_child(sly_decor)

	sly_stone = _sly_material(Color("#2b3a34"), 0.16, 0.0)
	sly_stone.roughness = 0.80
	sly_silver = _sly_material(Color("#a7b9b5"), 0.82, 0.05)
	sly_eye = _sly_material(Color("#32ff8e"), 0.25, 0.65)
	sly_crest = _sly_material(Color("#b9c9c3"), 0.78, 0.22)

	for pillar_name in ["PillarNW", "PillarNE", "PillarSW", "PillarSE"]:
		var pillar := sly_room.get_node_or_null(pillar_name) as Node3D
		if pillar:
			_sly_create_serpent(pillar)

	for torch_name in ["SconceW1", "SconceW2", "SconceE1", "SconceE2"]:
		var torch := sly_room.get_node_or_null(torch_name) as Node3D
		if torch:
			_sly_upgrade_flame(torch, "Flame", "SconceLight", true)

	for i in range(1, 5):
		var candle := sly_room.get_node_or_null("Candle%d" % i) as Node3D
		if candle:
			_sly_upgrade_flame(candle, "FlameMesh", "FlameLight", false)

	var furnishings := sly_room.get_node_or_null("SnapeChamberFurnishings") as Node3D
	if furnishings:
		for lamp_path in ["DungeonHearth/FireLight", "EntranceBrazierW/Light", "EntranceBrazierE/Light"]:
			var extra_lamp := furnishings.get_node_or_null(lamp_path) as OmniLight3D
			if extra_lamp:
				sly_torches.append(extra_lamp)
				sly_torch_energy.append(float(extra_lamp.get(_sly_lamp_energy_prop(extra_lamp))))

	_sly_create_crest()
	_sly_create_floating_books()

	sly_dust = _sly_create_particles(32, false, Color("#4ac590"))
	sly_dust.emitting = true
	sly_burst = _sly_create_particles(100, true, Color("#89ffba"))
	sly_burst.emitting = false

	sly_cinematic_camera = Camera3D.new()
	sly_decor.add_child(sly_cinematic_camera)
	sly_cinematic_camera.position = Vector3(2.10, 2.50, 2.10)
	sly_cinematic_camera.fov = 62.0
	sly_cinematic_camera.look_at(sly_room.to_global(Vector3(-4.1, 2.85, -0.4)))

	_sly_setup_audio()


func _sly_setup_audio() -> void:
	sly_audio = AudioStreamPlayer.new()
	add_child(sly_audio)
	sly_audio.volume_db = -15.0


func _sly_play_sound(kind: String) -> void:
	if not sly_audio_enabled or not is_instance_valid(sly_audio) or DisplayServer.get_name() == "headless":
		return
	var rate := 22050
	var duration := 1.6
	if kind == "hiss":
		duration = 1.2
	elif kind == "victory":
		duration = 2.6
	var samples := int(rate * duration)
	var data := PackedByteArray()
	data.resize(samples * 2)
	var previous_noise := 0.0
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in range(samples):
		var t := float(i) / float(rate)
		var envelope := minf(t * 12.0, 1.0) * maxf(0.0, 1.0 - t / duration)
		var value := 0.0
		match kind:
			"hiss":
				var noise := rng.randf_range(-1.0, 1.0)
				value = (noise - previous_noise) * 0.24
				previous_noise = noise
			"crest":
				value = sin(TAU * 523.25 * t) * 0.35 + sin(TAU * 783.99 * t) * 0.22 + sin(TAU * 1046.5 * t) * 0.12
			"victory":
				value = sin(TAU * 261.63 * t) * 0.25 + sin(TAU * 329.63 * t) * 0.20 + sin(TAU * 392.0 * t) * 0.20 + sin(TAU * 523.25 * t) * 0.15
		data.encode_s16(i * 2, int(clampf(value * envelope, -1.0, 1.0) * 32767))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = data
	sly_audio.stream = stream
	sly_audio.play()


# =====================================================
# CINEMATIC SLYTHERIN VICTORY
# =====================================================

func _sly_set_torch_energy(lamp: OmniLight3D, energy: float) -> void:
	lamp.set(_sly_lamp_energy_prop(lamp), energy)


func _sly_animate_torches(multiplier: float) -> void:
	for i in range(sly_torches.size()):
		var lamp := sly_torches[i]
		var target := sly_torch_energy[i] * multiplier
		sly_tween.tween_property(lamp, _sly_lamp_energy_prop(lamp), target, 1.1)


func _sly_aim_cinematic_camera(target_local: Vector3) -> void:
	if is_instance_valid(sly_cinematic_camera) and is_instance_valid(sly_room):
		sly_cinematic_camera.look_at(sly_room.to_global(target_local))


func _sly_victory(token: int) -> void:
	if not is_instance_valid(sly_decor) or not _valid(token) or sly_awakened:
		return
	sly_awakened = true

	# STEP 1: The chamber darkens.
	sly_cinematic_camera.position = Vector3(2.10, 2.50, 2.10)
	_sly_aim_cinematic_camera(Vector3(-4.1, 2.85, -0.4))
	sly_cinematic_camera.make_current()
	sly_tween = create_tween().set_parallel(true)
	sly_tween.set_trans(Tween.TRANS_SINE)
	_sly_animate_torches(0.12)
	for lamp in sly_lights:
		sly_tween.tween_property(lamp, "light_energy", 0.04, 1.1)
	await get_tree().create_timer(1.2, false).timeout
	if not _valid(token):
		return

	# STEP 2: Awaken the Slytherin crest.
	_sly_play_sound("crest")
	sly_tween = create_tween().set_parallel(true)
	sly_tween.set_trans(Tween.TRANS_SINE)
	sly_tween.tween_property(sly_crest, "emission_energy_multiplier", 4.5, 1.0)
	if not sly_lights.is_empty():
		sly_tween.tween_property(sly_lights.back(), "light_energy", 2.8, 1.0)
	await get_tree().create_timer(1.3, false).timeout
	if not _valid(token):
		return

	# STEP 3: The stone serpents awaken & camera pans across crest + NW serpent.
	_sly_play_sound("hiss")
	sly_tween = create_tween().set_parallel(true)
	sly_tween.set_trans(Tween.TRANS_SINE)
	sly_tween.tween_property(sly_eye, "emission_energy_multiplier", 7.0, 0.85)
	for lamp in sly_lights:
		sly_tween.tween_property(lamp, "light_energy", 2.3, 1.0)
	for head in sly_heads:
		sly_tween.tween_property(head, "scale", Vector3(1.12, 1.12, 1.12), 0.9)
	sly_tween.tween_property(sly_cinematic_camera, "position", Vector3(0.2, 2.75, 0.8), 1.2)
	sly_tween.tween_method(_sly_aim_cinematic_camera, Vector3(-4.1, 2.85, -0.4), Vector3(-4.45, 3.85, -4.45), 1.2)
	await get_tree().create_timer(1.3, false).timeout
	if not _valid(token):
		return

	# STEP 4: Emerald magical celebration.
	_sly_play_sound("victory")
	sly_burst.restart()
	sly_burst.emitting = true
	sly_tween = create_tween().set_parallel(true)
	sly_tween.set_trans(Tween.TRANS_SINE)
	_sly_animate_torches(1.35)
	await get_tree().create_timer(3.0, false).timeout
	if not _valid(token):
		return

	# STEP 5: Return to the original gameplay camera.
	trial_camera.make_current()
	sly_tween = create_tween().set_parallel(true)
	_sly_animate_torches(1.0)
	for head in sly_heads:
		sly_tween.tween_property(head, "scale", Vector3.ONE, 0.8)
	sly_tween.tween_property(sly_eye, "emission_energy_multiplier", 2.2, 0.8)


# =====================================================
# RESET VISUAL EFFECTS
# =====================================================

func _sly_reset_visuals() -> void:
	if not is_instance_valid(sly_decor):
		return
	sly_awakened = false
	if sly_tween != null and sly_tween.is_valid():
		sly_tween.kill()
	if is_instance_valid(sly_audio):
		sly_audio.stop()
	if is_instance_valid(sly_burst):
		sly_burst.emitting = false
	sly_eye.emission_energy_multiplier = 0.65
	sly_crest.emission_energy_multiplier = 0.22
	for head in sly_heads:
		head.scale = Vector3.ONE
	for lamp in sly_lights:
		lamp.light_energy = 0.25
	if not sly_lights.is_empty():
		sly_lights.back().light_energy = 0.45
	for i in range(sly_torches.size()):
		_sly_set_torch_energy(sly_torches[i], sly_torch_energy[i])
	if is_instance_valid(sly_cinematic_camera):
		sly_cinematic_camera.position = Vector3(2.10, 2.50, 2.10)
		_sly_aim_cinematic_camera(Vector3(-4.1, 2.85, -0.4))
		if sly_cinematic_camera.current:
			trial_camera.make_current()
