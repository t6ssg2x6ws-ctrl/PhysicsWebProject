extends "res://scripts/mission_station.gd"
## Game 3: makes Flitwick's Steady Hand table playable. Press E to play.

## Sent when the player finishes, so the door logic can listen for it.
signal trial_completed(step: int, hit_count: int)

enum TrialState { READY, PLAYING, COMPLETED }

const SoundFX := preload("res://scripts/audio/sound_fx.gd")
const RING_RADIUS := 0.052
const RING_TUBE := 0.01
const WIRE_RADIUS := 0.01
const CLEARANCE := RING_RADIUS - RING_TUBE - WIRE_RADIUS
const SAMPLES := 600
const MOUSE_SPEED := 0.00135
# Spring-shaped wire: change these to adjust the shape.
const WAVES := 5          # number of up-and-down waves
const WAVE_HEIGHT := 0.34 # how tall each wave is
const WAVE_DEPTH := 0.075 # how far it bends near and far
const CAPTURE_GUARD_USEC := 140000
const HIT_COOLDOWN_USEC := 240000

const SCROLL_FRAME := preload("res://assets/materials/scroll_frame.tres")
const WIZARD_SERIF := preload("res://assets/materials/wizard_serif.tres")
const OAK_MAT := preload("res://assets/materials/mat_oak_wood.tres")
const BRASS_MAT := preload("res://assets/materials/mat_aged_brass.tres")

const GOLD := Color("d3a625")
const PARCHMENT := Color("e8d6b0")
const LIGHT_PARCHMENT := Color("f4e5c8")
const PARCHMENT_EDGE := Color("cbb286")
const INK := Color("38251b")
const MUTED_INK := Color("614736")
const WINE := Color("740001")
const RAVEN_CARD := Color(0.055, 0.095, 0.21, 0.93)
const SAPPHIRE_GLOW := Color(0.45, 0.80, 1.0)
const AMBER_WARN := Color(1.0, 0.62, 0.16)
const CRIMSON_HIT := Color(1.0, 0.22, 0.18)

var points := PackedVector3Array()
var ring: MeshInstance3D
var ring_material: StandardMaterial3D
var slate_marker: MeshInstance3D
var slate_marker_mat: StandardMaterial3D
var end_halo_mat: StandardMaterial3D
var game_camera: Camera3D
var table_spot: SpotLight3D
var sound: AudioStreamPlayer

var error_orb_mat: StandardMaterial3D
var error_orb_light: OmniLight3D
var error_flash_tween: Tween
var buzzer_bell: MeshInstance3D
var buzzer_base_pos: Vector3
var buzzer_tween: Tween
var contact_sparks: CPUParticles3D
var win_sparks: CPUParticles3D

# HUD nodes
var hud: CanvasLayer
var _play_root: Control
var _start_overlay: Control
var _finish_overlay: Control
var _start_button: Button
var _practice_button: Button
var _continue_button: Button
var _elapsed_label: Label
var _contacts_label: Label
var _progress_bar: ProgressBar
var _progress_label: Label
var _depth_track: Panel
var _depth_pip: ColorRect
var _depth_status: Label
var info: Label
var hint_label: Label
var _result_heading: Label
var _result_subtitle: Label
var _final_time: Label
var _final_contacts: Label
var _final_grade: Label
var _hud_transition: Tween

var player: Node3D = null
var active := false
var trial_state := TrialState.READY
var finished := false
var trial_won := false
var touching := false
var progress := 0
var hits := 0

var _started_usec := 0
var _elapsed_sec := 0.0
var _capture_guard_until_usec := 0
var _hit_cooldown_until_usec := 0
var _pending_unlock_toast := false

var _best_time := -1.0
var _best_hits := -1
var _best_score := -1.0
var _best_grade := ""
var _last_time := 0.0
var _last_hits := 0
var _last_score := 0.0
var _last_grade := ""


func _ready() -> void:
	super()
	$ProbeRing.visible = false
	$ProbeHandle.visible = false
	_build_points()
	_build_wire()
	_build_slate_trace()
	_build_ring()
	_build_decorations()
	_build_screen()
	_reset_ring(false)


# ---------- Interaction ----------
func get_prompt() -> String:
	if GameManager.state == GameManager.MissionState.TRAPPED_IN_ROOM2:
		return super()
	if trial_won:
		return "[E] View Steady Hand Record"
	return "[E] Play Flitwick's Steady Hand Test"


func interact(who: Node3D) -> void:
	if active or GameManager.is_modal_open:
		return
	if GameManager.state == GameManager.MissionState.TRAPPED_IN_ROOM2:
		super(who)  # "read the lectern first" message
		return
	GameManager.emit_signal("mission_station_interacted", station_id, step_number, station_title)
	player = who
	active = true
	player.set("velocity", Vector3.ZERO)
	player.emit_signal("interactable_changed", "")
	player.visible = false
	table_spot.visible = true
	game_camera.make_current()
	hud.visible = true
	SoundFX.play_ui(self, &"ui_modal", -7.0)
	if trial_won:
		GameManager.set_trial_overlay_open(true, true)
		_show_completed_record()
	else:
		GameManager.set_trial_overlay_open(true, true)
		_show_start_screen()
	# Stops this same E press from closing the game again.
	get_viewport().set_input_as_handled()


func _show_start_screen() -> void:
	_stop_hud_transition()
	trial_state = TrialState.READY
	_reset_ring(false)
	_play_root.hide()
	_finish_overlay.hide()
	_start_overlay.modulate.a = 1.0
	_start_overlay.show()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_start_button.grab_focus()


func _begin_trial() -> void:
	if not active or trial_state == TrialState.PLAYING or get_tree().paused:
		return
	_stop_hud_transition()
	trial_state = TrialState.PLAYING
	_reset_ring(true)
	_start_button.release_focus()
	_start_overlay.hide()
	_finish_overlay.hide()
	_play_root.show()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	var now := Time.get_ticks_usec()
	_started_usec = now
	_capture_guard_until_usec = now + CAPTURE_GUARD_USEC
	_elapsed_sec = 0.0
	_update_info()


func _show_completed_record() -> void:
	_stop_hud_transition()
	trial_state = TrialState.COMPLETED
	finished = true
	touching = false
	progress = SAMPLES
	ring.position = points[SAMPLES]
	_apply_ring_visual(SAPPHIRE_GLOW, 0.8)
	_face_wire()
	_update_slate_marker()
	_play_root.hide()
	_start_overlay.hide()
	_populate_finish_card(true)
	_finish_overlay.modulate.a = 1.0
	_finish_overlay.show()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_continue_button.grab_focus()


func _continue_after_win() -> void:
	SoundFX.play_ui(self, &"ui_confirm", -7.0)
	var show_toast := _pending_unlock_toast
	_pending_unlock_toast = false
	_leave()
	if show_toast:
		GameManager.notification_requested.emit(
			"STEADY HAND MASTERED",
			"The Chamber Door to Guess the Number is now open.",
			SAPPHIRE_GLOW
		)


func _leave() -> void:
	if active:
		SoundFX.play_ui(self, &"ui_back", -8.0)
	_stop_hud_transition()
	active = false
	trial_state = TrialState.READY
	table_spot.visible = false
	hud.visible = false
	if is_instance_valid(player):
		player.visible = true
		var player_camera: Camera3D = player.get_node("Head/Camera3D")
		player_camera.make_current()
	GameManager.set_trial_overlay_open(false)


func _exit_tree() -> void:
	if active:
		GameManager.set_trial_overlay_open(false)


func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("pause"):
		if trial_state == TrialState.COMPLETED:
			_continue_after_win()
		else:
			_leave()
		get_viewport().set_input_as_handled()
		return

	if trial_state == TrialState.READY:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
				_begin_trial()
				get_viewport().set_input_as_handled()
		return

	if trial_state == TrialState.COMPLETED:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.physical_keycode == KEY_R:
				_begin_trial()
				get_viewport().set_input_as_handled()
			elif event.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
				_continue_after_win()
				get_viewport().set_input_as_handled()
		return

	# PLAYING state
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		_reset_ring(true)
		_started_usec = Time.get_ticks_usec()
		_elapsed_sec = 0.0
		_update_info()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		if Time.get_ticks_usec() < _capture_guard_until_usec:
			return
		_move_ring(Vector3(event.relative.x, -event.relative.y, 0.0) * MOUSE_SPEED)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_move_ring(Vector3(0.0, 0.0, -0.01))
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_move_ring(Vector3(0.0, 0.0, 0.01))


func _process(delta: float) -> void:
	super(delta)
	if not active or trial_state != TrialState.PLAYING or finished:
		return
	_elapsed_sec = float(Time.get_ticks_usec() - _started_usec) / 1_000_000.0
	_update_elapsed_display()
	var depth := Input.get_axis("move_forward", "move_backward")
	if depth != 0.0:
		_move_ring(Vector3(0.0, 0.0, depth * 0.12 * delta))


# ---------- Game rules ----------
func _reset_ring(play_start_sound := true) -> void:
	progress = 0
	hits = 0
	touching = false
	finished = false
	_hit_cooldown_until_usec = 0
	ring.position = points[0]
	_apply_ring_visual(Color(0.92, 0.74, 0.28), 0.12)
	_set_orb_idle()
	_set_end_halo_state(false)
	_face_wire()
	_update_slate_marker()
	_update_info()
	if active and play_start_sound:
		_play([523.0, 784.0], 0.14)


func _move_ring(step: Vector3) -> void:
	if finished or trial_state != TrialState.PLAYING:
		return
	# Small steps only, so the ring cannot jump through the wire.
	ring.position += step.limit_length(0.02)

	# Search near the current spot only, so there are no shortcuts.
	var best := progress
	var distance := INF
	for i in range(maxi(0, progress - 30), mini(SAMPLES, progress + 30) + 1):
		var d := ring.position.distance_to(points[i])
		if d < distance:
			distance = d
			best = i
	progress = best

	# Keep the ring physically threaded onto the wire instead of teleporting to center.
	if distance > RING_RADIUS - 0.004:
		var offset := ring.position - points[progress]
		ring.position = points[progress] + offset.limit_length(RING_RADIUS - 0.006)
		distance = ring.position.distance_to(points[progress])

	_face_wire()
	_update_slate_marker()

	var now_touching := distance > CLEARANCE
	var now_usec := Time.get_ticks_usec()
	if now_touching and not touching and now_usec >= _hit_cooldown_until_usec:
		hits += 1
		_hit_cooldown_until_usec = now_usec + HIT_COOLDOWN_USEC
		_trigger_contact_feedback()
		_play([110.0], 0.2)
	touching = now_touching

	if touching:
		_apply_ring_visual(CRIMSON_HIT, 1.5)
	elif distance > CLEARANCE * 0.62:
		_apply_ring_visual(AMBER_WARN, 0.45)
	else:
		_apply_ring_visual(Color(0.92, 0.74, 0.28), 0.12)

	if progress >= SAMPLES - 5:
		_complete_run()
		return
	_update_info()


func _complete_run() -> void:
	finished = true
	trial_state = TrialState.COMPLETED
	_elapsed_sec = maxf(0.01, float(Time.get_ticks_usec() - _started_usec) / 1_000_000.0)
	_last_time = _elapsed_sec
	_last_hits = hits
	var computed := _compute_score_and_grade(_last_time, _last_hits)
	_last_score = computed.score
	_last_grade = computed.grade

	if _best_score < 0.0 or _last_score > _best_score or (is_equal_approx(_last_score, _best_score) and _last_time < _best_time):
		_best_time = _last_time
		_best_hits = _last_hits
		_best_score = _last_score
		_best_grade = _last_grade

	var first_win := not trial_won
	trial_won = true
	if first_win:
		_pending_unlock_toast = true
		trial_completed.emit(step_number, hits)

	ring.position = points[SAMPLES]
	_face_wire()
	_update_slate_marker()
	_apply_ring_visual(SAPPHIRE_GLOW, 1.2)
	_set_end_halo_state(true)
	_trigger_win_feedback()
	_play([523.0, 659.0, 784.0, 1047.0], 0.18)
	_update_info()

	_populate_finish_card(false)
	_stop_hud_transition()
	_finish_overlay.modulate.a = 0.0
	_hud_transition = create_tween()
	_hud_transition.tween_interval(0.5)
	_hud_transition.tween_callback(func():
		if active and trial_state == TrialState.COMPLETED:
			_play_root.hide()
			_finish_overlay.show()
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
			_continue_button.grab_focus()
	)
	_hud_transition.tween_property(_finish_overlay, "modulate:a", 1.0, 0.28)


func _compute_score_and_grade(elapsed: float, hit_count: int) -> Dictionary:
	var penalty := float(hit_count) * 8.0 + maxf(0.0, (elapsed - 14.0) * 0.45)
	var score := clampf(100.0 - penalty, 0.0, 100.0)
	var grade := "P · Completed"
	if hit_count == 0 and score >= 85.0:
		grade = "O · Outstanding"
	elif hit_count <= 2 and score >= 65.0:
		grade = "E · Exceeds Expectations"
	elif hit_count <= 6:
		grade = "A · Acceptable"
	return {"score": score, "grade": grade}


func _face_wire() -> void:
	var a := points[maxi(0, progress - 3)]
	var b := points[mini(SAMPLES, progress + 3)]
	var y_axis := (b - a).normalized()
	var z_ref := Vector3(0.0, -0.25, 1.0).normalized()
	var x_axis := y_axis.cross(z_ref)
	if x_axis.length_squared() < 0.0001:
		x_axis = Vector3.RIGHT
	x_axis = x_axis.normalized()
	var z_axis := x_axis.cross(y_axis).normalized()
	ring.basis = Basis(x_axis, y_axis, z_axis)


func _update_slate_marker() -> void:
	if not is_instance_valid(slate_marker):
		return
	slate_marker.position = Vector3(ring.position.x, 0.943, ring.position.z)
	var gap := absf(points[progress].z - ring.position.z)
	if touching:
		slate_marker_mat.albedo_color = CRIMSON_HIT
		slate_marker_mat.emission = CRIMSON_HIT
	elif gap > 0.018:
		slate_marker_mat.albedo_color = AMBER_WARN
		slate_marker_mat.emission = AMBER_WARN
	else:
		slate_marker_mat.albedo_color = SAPPHIRE_GLOW
		slate_marker_mat.emission = SAPPHIRE_GLOW


func _apply_ring_visual(tint: Color, emission_energy: float) -> void:
	if ring_material == null:
		return
	ring_material.albedo_color = tint
	ring_material.emission_enabled = emission_energy > 0.0
	ring_material.emission = tint
	ring_material.emission_energy_multiplier = emission_energy


func _update_elapsed_display() -> void:
	if not is_instance_valid(_elapsed_label):
		return
	var whole := int(_elapsed_sec)
	var formatted := "%02d:%02d" % [floori(whole / 60.0), whole % 60]
	if _elapsed_label.text != formatted:
		_elapsed_label.text = formatted


func _update_info() -> void:
	if not is_instance_valid(info):
		return
	_update_elapsed_display()
	var pct := clampi(int(round(float(progress) / float(SAMPLES) * 100.0)), 0, 100)
	var coil := clampi(1 + int(floor(float(progress) / float(SAMPLES) * float(WAVES))), 1, WAVES)
	_progress_bar.value = float(pct)
	_progress_label.text = "%d%%  ·  Coil %d / %d" % [pct, coil, WAVES]
	_contacts_label.text = "⚡ %d %s" % [hits, "Contact" if hits == 1 else "Contacts"]
	_contacts_label.add_theme_color_override("font_color", CRIMSON_HIT if hits > 0 else GOLD)

	if finished:
		info.text = "Steady Hand Mastered!  ·  Wire Contacts: %d" % hits
		info.add_theme_color_override("font_color", Color("165a7a"))
		hint_label.text = "Door to Tom Riddle's Cipher is open  ·  Press E or Esc to continue"
		_depth_status.text = "● Course Complete"
		_depth_status.add_theme_color_override("font_color", SAPPHIRE_GLOW)
		_position_depth_pip(0.0, SAPPHIRE_GLOW)
		return

	# Depth gauge update: gap = wire.z - ring.z
	var gap := points[progress].z - ring.position.z
	var norm := clampf(gap / CLEARANCE, -1.0, 1.0)
	var pip_color := SAPPHIRE_GLOW
	if absf(gap) <= 0.011:
		_depth_status.text = "● Depth Aligned"
		pip_color = SAPPHIRE_GLOW
	elif gap < -0.011:
		_depth_status.text = "▲ Push Forward (W)"
		pip_color = CRIMSON_HIT if absf(gap) > 0.022 else AMBER_WARN
	else:
		_depth_status.text = "▼ Pull Back (S)"
		pip_color = CRIMSON_HIT if absf(gap) > 0.022 else AMBER_WARN
	_depth_status.add_theme_color_override("font_color", pip_color)
	_position_depth_pip(norm, pip_color)

	if touching:
		info.text = "⚡ Wire Contact! Steady your wrist and re-center the loop"
		info.add_theme_color_override("font_color", WINE)
	elif absf(gap) > 0.022:
		info.text = "Mind the Z-depth! %s" % _depth_status.text
		info.add_theme_color_override("font_color", Color("8a3b00"))
	else:
		info.text = "Guide the ring smoothly from Start (Left) to Goal (Right)"
		info.add_theme_color_override("font_color", WINE)
	hint_label.text = "Mouse: Steer Ring   ·   W / S or Scroll: Depth   ·   R: Reset   ·   E / Esc: Leave"


func _position_depth_pip(normalized_offset: float, tint: Color) -> void:
	if not is_instance_valid(_depth_track) or not is_instance_valid(_depth_pip):
		return
	var track_w := _depth_track.custom_minimum_size.x
	var pip_w := _depth_pip.size.x
	var half := (track_w - pip_w) * 0.5
	_depth_pip.position.x = half + clampf(normalized_offset, -1.0, 1.0) * (half - 4.0)
	_depth_pip.color = tint


func _populate_finish_card(record_only: bool) -> void:
	var shown_time := _best_time if (record_only and _best_time >= 0.0) else _last_time
	var shown_hits := _best_hits if (record_only and _best_hits >= 0) else _last_hits
	var shown_score := _best_score if (record_only and _best_score >= 0.0) else _last_score
	var shown_grade := _best_grade if (record_only and not _best_grade.is_empty()) else _last_grade

	var whole := int(shown_time)
	var cs := clampi(int((shown_time - whole) * 100.0), 0, 99)
	_final_time.text = "%02d:%02d.%02d" % [floori(whole / 60.0), whole % 60, cs]
	_final_contacts.text = "%d" % shown_hits
	_final_grade.text = "%s\n%.0f / 100" % [shown_grade, shown_score]

	_result_heading.text = "Steady Hand Record" if record_only else "Trial Complete"
	_continue_button.text = "Back to Chamber" if record_only else "Continue"
	if shown_hits == 0:
		_result_subtitle.text = "\"Splendid! Not a single spark — true Charms mastery!\""
	elif shown_hits <= 2:
		_result_subtitle.text = "\"Well guided! Steady wrist and commendable focus.\""
	else:
		_result_subtitle.text = "\"Course cleared! Tom Riddle's Cipher awaits beyond the north door.\""


# ---------- Physical Feedback ----------
func _set_orb_idle() -> void:
	if error_orb_mat == null:
		return
	error_orb_mat.albedo_color = Color(0.28, 0.06, 0.08)
	error_orb_mat.emission = Color(0.45, 0.06, 0.08)
	error_orb_mat.emission_energy_multiplier = 0.25
	error_orb_light.light_energy = 0.0


func _set_end_halo_state(won: bool) -> void:
	if end_halo_mat == null:
		return
	end_halo_mat.albedo_color = Color(0.42, 0.85, 1.0) if won else Color(0.32, 0.68, 1.0)
	end_halo_mat.emission_energy_multiplier = 3.6 if won else 1.6


func _trigger_contact_feedback() -> void:
	if error_orb_mat != null:
		if error_flash_tween != null and error_flash_tween.is_running():
			error_flash_tween.kill()
		error_orb_mat.albedo_color = Color(1.0, 0.18, 0.2)
		error_orb_mat.emission = Color(1.0, 0.15, 0.18)
		error_orb_mat.emission_energy_multiplier = 4.0
		error_orb_light.light_color = Color(1.0, 0.22, 0.22)
		error_orb_light.light_energy = 1.6
		error_flash_tween = create_tween()
		error_flash_tween.tween_property(error_orb_mat, "emission_energy_multiplier", 0.25, 0.35)
		error_flash_tween.parallel().tween_property(error_orb_light, "light_energy", 0.0, 0.35)
	if is_instance_valid(buzzer_bell):
		if buzzer_tween != null and buzzer_tween.is_running():
			buzzer_tween.kill()
		buzzer_bell.position = buzzer_base_pos
		buzzer_tween = create_tween()
		for offset in [Vector3(0.012, 0.008, 0), Vector3(-0.012, 0.0, 0), Vector3(0.008, 0.006, 0), Vector3.ZERO]:
			buzzer_tween.tween_property(buzzer_bell, "position", buzzer_base_pos + offset, 0.045)
	if is_instance_valid(contact_sparks):
		contact_sparks.position = ring.position
		contact_sparks.restart()
		contact_sparks.emitting = true


func _trigger_win_feedback() -> void:
	if error_orb_mat != null:
		if error_flash_tween != null and error_flash_tween.is_running():
			error_flash_tween.kill()
		error_orb_mat.albedo_color = Color(0.38, 0.72, 1.0)
		error_orb_mat.emission = SAPPHIRE_GLOW
		error_orb_mat.emission_energy_multiplier = 2.8
		error_orb_light.light_color = SAPPHIRE_GLOW
		error_orb_light.light_energy = 1.5
	if is_instance_valid(win_sparks):
		win_sparks.position = points[SAMPLES]
		win_sparks.restart()
		win_sparks.emitting = true


# ---------- Sound ----------
func _play(notes: Array, length: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var rate := 22050
	var count := int(rate * length)
	var data := PackedByteArray()
	data.resize(count * notes.size() * 2)
	var offset := 0
	for pitch in notes:
		for i in count:
			var fade := 1.0 - float(i) / count
			var value := sin(TAU * pitch * i / rate) * fade * 0.35
			data.encode_s16(offset, int(value * 32767.0))
			offset += 2
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	sound.stream = wav
	sound.play()


# ---------- Building ----------
func _build_points() -> void:
	# A smooth spring-like wave from the left post to the right post.
	var curve := Curve3D.new()
	curve.bake_interval = 0.005
	for i in 201:
		var t := i / 200.0
		var angle := TAU * WAVES * t
		var y := 1.18 + WAVE_HEIGHT * 0.5 * (1.0 - cos(angle))
		var z := -0.05 + WAVE_DEPTH * sin(angle)
		curve.add_point(Vector3(-0.46 + 0.92 * t, y, z))
	var total := curve.get_baked_length()
	for i in SAMPLES + 1:
		points.append(curve.sample_baked(total * i / SAMPLES))


func _build_wire() -> void:
	# Hide the old straight wire pieces on the table.
	for i in range(1, 5):
		get_node("WireSeg%d" % i).visible = false
	for i in range(1, 6):
		get_node("Joint%d" % i).visible = false
	var copper := _flat(Color(0.85, 0.5, 0.28))
	copper.metallic = 0.78
	copper.roughness = 0.24
	for i in range(0, SAMPLES, 4):
		var from := points[i]
		var to := points[i + 4]
		var mesh := CylinderMesh.new()
		mesh.top_radius = WIRE_RADIUS
		mesh.bottom_radius = WIRE_RADIUS
		mesh.height = from.distance_to(to) + 0.004
		mesh.radial_segments = 10
		var piece := _add_mesh(mesh, copper, (from + to) * 0.5)
		piece.quaternion = Quaternion(Vector3.UP, (to - from).normalized())


func _build_slate_trace() -> void:
	# Etched inlaid copper-sapphire guide line on the dark slate base directly below the 3D coil.
	var trace_mat := _flat(Color(0.28, 0.56, 0.88), 0.75)
	trace_mat.metallic = 0.45
	trace_mat.roughness = 0.35
	for i in range(0, SAMPLES, 6):
		var from := Vector3(points[i].x, 0.9415, points[i].z)
		var to := Vector3(points[i + 6].x, 0.9415, points[i + 6].z)
		var seg_len := from.distance_to(to)
		var dir := (to - from).normalized()
		if dir.length_squared() > 0.0001:
			var strip := BoxMesh.new()
			strip.size = Vector3(0.007, 0.003, seg_len + 0.004)
			var node := _add_mesh(strip, trace_mat, (from + to) * 0.5)
			node.basis = Basis.looking_at(dir, Vector3.UP)

	var dot_mesh := CylinderMesh.new()
	dot_mesh.top_radius = 0.017
	dot_mesh.bottom_radius = 0.02
	dot_mesh.height = 0.004
	slate_marker_mat = _flat(SAPPHIRE_GLOW, 1.8)
	slate_marker = _add_mesh(dot_mesh, slate_marker_mat, Vector3(points[0].x, 0.943, points[0].z))


func _add_mesh(mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	add_child(node)
	return node


func _flat(color: Color, glow := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow
	return material


func _build_ring() -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = RING_RADIUS - RING_TUBE
	torus.outer_radius = RING_RADIUS + RING_TUBE
	ring_material = _flat(Color(0.92, 0.74, 0.28), 0.12)
	ring_material.metallic = 0.8
	ring_material.roughness = 0.24
	ring = _add_mesh(torus, ring_material, points[0])

	# Brass ferrule, conductive collar, carved oak wand handle, and pommel cap.
	var ferrule := MeshInstance3D.new()
	var ferrule_mesh := CylinderMesh.new()
	ferrule_mesh.top_radius = 0.008
	ferrule_mesh.bottom_radius = 0.011
	ferrule_mesh.height = 0.048
	ferrule.mesh = ferrule_mesh
	ferrule.material_override = BRASS_MAT
	ferrule.position = Vector3(0.0, 0.0, RING_RADIUS + 0.024)
	ferrule.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	ring.add_child(ferrule)

	var handle := MeshInstance3D.new()
	var handle_mesh := CylinderMesh.new()
	handle_mesh.top_radius = 0.011
	handle_mesh.bottom_radius = 0.016
	handle_mesh.height = 0.19
	handle.mesh = handle_mesh
	handle.material_override = OAK_MAT
	handle.position = Vector3(0.0, 0.0, RING_RADIUS + 0.13)
	handle.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	ring.add_child(handle)

	var pommel := MeshInstance3D.new()
	var pommel_mesh := SphereMesh.new()
	pommel_mesh.radius = 0.018
	pommel_mesh.height = 0.036
	pommel.mesh = pommel_mesh
	pommel.material_override = BRASS_MAT
	pommel.position = Vector3(0.0, 0.0, RING_RADIUS + 0.228)
	ring.add_child(pommel)


func _build_decorations() -> void:
	var orb := get_node_or_null("ErrorOrb") as MeshInstance3D
	if orb:
		error_orb_mat = orb.get_surface_override_material(0).duplicate() as StandardMaterial3D
		orb.set_surface_override_material(0, error_orb_mat)
		error_orb_light = OmniLight3D.new()
		error_orb_light.position = orb.position + Vector3(0, 0.08, 0)
		error_orb_light.omni_range = 1.4
		error_orb_light.light_energy = 0.0
		add_child(error_orb_light)
		_set_orb_idle()
	var end_halo := get_node_or_null("EndHalo") as MeshInstance3D
	if end_halo:
		end_halo_mat = end_halo.get_surface_override_material(0).duplicate() as StandardMaterial3D
		end_halo.set_surface_override_material(0, end_halo_mat)
	buzzer_bell = get_node_or_null("BuzzerBell") as MeshInstance3D
	if buzzer_bell:
		buzzer_base_pos = buzzer_bell.position

	table_spot = SpotLight3D.new()
	var spot_pos := Vector3(0.0, 2.35, 0.42)
	table_spot.transform = Transform3D(Basis.looking_at((Vector3(0.0, 1.15, -0.05) - spot_pos).normalized(), Vector3.UP), spot_pos)
	table_spot.light_color = Color(0.90, 0.95, 1.0)
	table_spot.light_energy = 2.8
	table_spot.spot_range = 3.4
	table_spot.spot_angle = 50.0
	table_spot.shadow_enabled = true
	table_spot.visible = false
	add_child(table_spot)

	contact_sparks = _make_sparks(Color(1.0, 0.48, 0.18), 16, 0.45)
	win_sparks = _make_sparks(SAPPHIRE_GLOW, 32, 0.9)


func _make_sparks(color: Color, amount: int, lifetime: float) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.007
	mesh.height = 0.014
	mesh.radial_segments = 6
	mesh.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mesh.material = mat
	particles.mesh = mesh
	particles.amount = amount
	particles.lifetime = lifetime
	particles.one_shot = true
	particles.explosiveness = 0.92
	particles.direction = Vector3.UP
	particles.spread = 80.0
	particles.gravity = Vector3(0.0, -1.8, 0.0)
	particles.initial_velocity_min = 0.35
	particles.initial_velocity_max = 1.25
	particles.emitting = false
	add_child(particles)
	return particles


# ---------- UI & Screen ----------
func _build_screen() -> void:
	game_camera = Camera3D.new()
	game_camera.fov = 56.0
	game_camera.near = 0.05
	var cam_pos := Vector3(0.0, 1.60, 0.98)
	game_camera.transform = Transform3D(Basis.looking_at((Vector3(0.0, 1.26, -0.05) - cam_pos).normalized(), Vector3.UP), cam_pos)
	add_child(game_camera)

	hud = CanvasLayer.new()
	hud.layer = 12
	hud.visible = false
	add_child(hud)

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(root)

	_play_root = _build_play_hud(root)
	_start_overlay = _build_start_overlay(root)
	_finish_overlay = _build_finish_overlay(root)
	_play_root.hide()
	_start_overlay.hide()
	_finish_overlay.hide()

	sound = AudioStreamPlayer.new()
	add_child(sound)


func _build_play_hud(root: Control) -> Control:
	var container := Control.new()
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(container)

	# Top status strip
	var top_margin := MarginContainer.new()
	top_margin.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	for side in ["left", "right", "top"]:
		top_margin.add_theme_constant_override("margin_" + side, 22)
	top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container.add_child(top_margin)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 14)
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.add_child(top_row)

	# Left card: Timer + Contacts
	var left_col := _raven_card(top_row, Vector2(180, 0))
	_add_ui(left_col, _ui_label("⌛  ELAPSED", 13, GOLD))
	_elapsed_label = _ui_label("00:00", 30, LIGHT_PARCHMENT)
	_add_ui(left_col, _elapsed_label)
	_contacts_label = _ui_label("⚡ 0 Contacts", 15, GOLD)
	_add_ui(left_col, _contacts_label)

	# Center card: Title + Course Progress
	var center_col := _raven_card(top_row, Vector2(280, 0), true)
	_add_ui(center_col, _ui_label("Flitwick's Steady Hand Test", 24, LIGHT_PARCHMENT))
	_add_ui(center_col, _ui_label("CHARMS PRACTICAL  ·  TRIAL OF PRECISION", 12, GOLD))

	_progress_bar = ProgressBar.new()
	_progress_bar.min_value = 0.0
	_progress_bar.max_value = 100.0
	_progress_bar.value = 0.0
	_progress_bar.show_percentage = false
	_progress_bar.custom_minimum_size = Vector2(240, 10)
	_progress_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.03, 0.05, 0.11, 0.95)
	bar_bg.border_color = Color("8a6a32")
	bar_bg.set_border_width_all(1)
	bar_bg.set_corner_radius_all(4)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = SAPPHIRE_GLOW
	bar_fill.set_corner_radius_all(3)
	_progress_bar.add_theme_stylebox_override("background", bar_bg)
	_progress_bar.add_theme_stylebox_override("fill", bar_fill)
	_add_ui(center_col, _progress_bar)

	_progress_label = _ui_label("0%  ·  Coil 1 / 5", 14, PARCHMENT)
	_add_ui(center_col, _progress_label)

	# Right card: Live Depth Gauge
	var right_col := _raven_card(top_row, Vector2(262, 0))
	_add_ui(right_col, _ui_label("Z-DEPTH ALIGNMENT", 13, GOLD))

	var gauge_row := HBoxContainer.new()
	gauge_row.alignment = BoxContainer.ALIGNMENT_CENTER
	gauge_row.add_theme_constant_override("separation", 6)
	_add_ui(right_col, gauge_row)
	_add_ui(gauge_row, _ui_label("W", 13, PARCHMENT))

	_depth_track = Panel.new()
	_depth_track.custom_minimum_size = Vector2(204, 22)
	_depth_track.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_depth_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var track_style := StyleBoxFlat.new()
	track_style.bg_color = Color(0.03, 0.05, 0.11, 0.95)
	track_style.border_color = Color("8a6a32")
	track_style.set_border_width_all(1)
	track_style.set_corner_radius_all(4)
	_depth_track.add_theme_stylebox_override("panel", track_style)
	_add_ui(gauge_row, _depth_track)
	_add_ui(gauge_row, _ui_label("S", 13, PARCHMENT))

	var safe_zone := ColorRect.new()
	safe_zone.color = Color(0.32, 0.72, 1.0, 0.24)
	safe_zone.size = Vector2(70, 18)
	safe_zone.position = Vector2((204.0 - 70.0) * 0.5, 2.0)
	safe_zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_depth_track.add_child(safe_zone)

	var center_tick := ColorRect.new()
	center_tick.color = Color(0.85, 0.75, 0.45, 0.65)
	center_tick.size = Vector2(2, 20)
	center_tick.position = Vector2(101.0, 1.0)
	center_tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_depth_track.add_child(center_tick)

	_depth_pip = ColorRect.new()
	_depth_pip.size = Vector2(10, 16)
	_depth_pip.position = Vector2(97.0, 3.0)
	_depth_pip.color = SAPPHIRE_GLOW
	_depth_pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_depth_track.add_child(_depth_pip)

	_depth_status = _ui_label("● Depth Aligned", 15, SAPPHIRE_GLOW)
	_add_ui(right_col, _depth_status)

	# Bottom parchment instruction strip (auto-centered, never clips on resize)
	var bottom_center := CenterContainer.new()
	bottom_center.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_center.offset_top = -108.0
	bottom_center.offset_bottom = -16.0
	bottom_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container.add_child(bottom_center)

	var bottom_panel := PanelContainer.new()
	bottom_panel.custom_minimum_size = Vector2(720, 0)
	bottom_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_panel.add_theme_stylebox_override("panel", SCROLL_FRAME)
	bottom_center.add_child(bottom_panel)

	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 3)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_panel.add_child(stack)

	info = _ui_label("", 20, WINE)
	stack.add_child(info)
	hint_label = _ui_label("", 15, INK)
	stack.add_child(hint_label)
	return container


func _build_start_overlay(root: Control) -> Control:
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.02, 0.03, 0.08, 0.52)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(630, 0)
	panel.add_theme_stylebox_override("panel", SCROLL_FRAME)
	center.add_child(panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)

	col.add_child(_ui_label("Flitwick's Steady Hand Test", 36, WINE))
	col.add_child(_ui_label("CHARMS PRACTICAL  ·  TRIAL OF WIT & PRECISION", 14, MUTED_INK))
	_instruction_step(col, "1", "Guide the conductive ring", "Move your mouse gently to steer the wand loop from the left Start Post\nacross all five copper coils to the right Goal Post.")
	_instruction_step(col, "2", "Mind the Z-depth curve", "The enchanted spiral bends toward and away from you.\nUse W / S or the Mouse Wheel while watching the Depth Gauge.")
	_instruction_step(col, "3", "Keep a steady wrist", "Touching the copper wire sparks the buzzer and records a contact.\nFinish the course to unlock Tom Riddle's Cipher.")

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 14)
	col.add_child(buttons)

	_ui_button(buttons, "Back [Esc]", _leave, false)
	_start_button = _ui_button(buttons, "Begin Trial", _begin_trial, true)
	return shade


func _build_finish_overlay(root: Control) -> Control:
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.02, 0.03, 0.08, 0.56)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(620, 0)
	panel.add_theme_stylebox_override("panel", SCROLL_FRAME)
	center.add_child(panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	panel.add_child(col)

	_result_heading = _ui_label("Trial Complete", 38, WINE)
	col.add_child(_result_heading)
	_result_subtitle = _ui_label("", 18, INK)
	_result_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_result_subtitle)

	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 10)
	col.add_child(stats)
	_final_time = _result_metric(stats, "FINAL TIME", "00:00.00")
	_final_contacts = _result_metric(stats, "WIRE CONTACTS", "0")
	_final_grade = _result_metric(stats, "O.W.L. GRADE", "O · 100 / 100", true)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 14)
	col.add_child(buttons)

	_practice_button = _ui_button(buttons, "Practice Again", _begin_trial, false)
	_continue_button = _ui_button(buttons, "Continue", _continue_after_win, true)
	return shade


func _raven_card(parent: Control, minimum: Vector2, expand := false) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = minimum
	if expand:
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = RAVEN_CARD
	style.border_color = Color("b68a3e")
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	style.shadow_size = 8
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 3)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(col)
	return col


func _instruction_step(parent: VBoxContainer, number: String, title: String, detail: String) -> void:
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = LIGHT_PARCHMENT
	style.border_color = PARCHMENT_EDGE
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	card.add_theme_stylebox_override("panel", style)
	parent.add_child(card)

	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	card.add_child(line)

	var marker := _ui_label(number, 22, WINE)
	marker.custom_minimum_size.x = 26
	line.add_child(marker)

	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", 2)
	line.add_child(copy)

	var heading := _ui_label(title, 22, WINE)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	copy.add_child(heading)

	var body := _ui_label(detail, 17, INK)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.add_child(body)


func _result_metric(parent: HBoxContainer, heading: String, initial: String, accent := false) -> Label:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.x = 160
	var style := StyleBoxFlat.new()
	style.bg_color = Color("132652") if accent else LIGHT_PARCHMENT
	style.border_color = GOLD if accent else PARCHMENT_EDGE
	style.set_border_width_all(2 if accent else 1)
	style.set_corner_radius_all(5)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	card.add_theme_stylebox_override("panel", style)
	parent.add_child(card)

	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 4)
	card.add_child(stack)

	stack.add_child(_ui_label(heading, 13, GOLD if accent else MUTED_INK))
	var value := _ui_label(initial, 22 if accent else 28, LIGHT_PARCHMENT if accent else INK)
	stack.add_child(value)
	return value


func _ui_button(parent: Control, title: String, action: Callable, primary: bool) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size = Vector2(150, 44)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", WIZARD_SERIF)
	button.add_theme_font_size_override("font_size", 20 if primary else 17)
	button.add_theme_color_override("font_color", PARCHMENT)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", PARCHMENT)
	var fill := Color("163069") if primary else INK
	var hover_fill := Color("204490") if primary else Color("543828")
	var press_fill := Color("0e2048") if primary else Color("2a1a12")
	button.add_theme_stylebox_override("normal", _btn_style(fill, GOLD))
	button.add_theme_stylebox_override("hover", _btn_style(hover_fill, GOLD))
	button.add_theme_stylebox_override("pressed", _btn_style(press_fill, GOLD))
	button.add_theme_stylebox_override("focus", _btn_style(hover_fill, PARCHMENT))
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _btn_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(5)
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	return style


func _ui_label(caption: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = caption
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", WIZARD_SERIF)
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", size)
	return label


func _add_ui(parent: Control, child: Control) -> void:
	child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(child)


func _stop_hud_transition() -> void:
	if _hud_transition != null and _hud_transition.is_running():
		_hud_transition.kill()
