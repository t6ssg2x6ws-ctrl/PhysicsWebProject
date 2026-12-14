extends "res://scripts/mission_station.gd"

signal trial_completed(result: Dictionary)

enum TrialState { READY, PLAYING, COMPLETED }

const TrialHUD := preload("res://scripts/triple_wand_hud.gd")
const TrialScore := preload("res://scripts/triple_wand_score.gd")
const TrialClues := preload("res://scripts/triple_wand_clues.gd")
const SoundFX := preload("res://scripts/audio/sound_fx.gd")
const WIZARD_SERIF := preload("res://assets/materials/wizard_serif.tres")
const BRASS_MATERIAL := preload("res://assets/materials/mat_aged_brass.tres")
const SLATE_MATERIAL := preload("res://assets/materials/mat_dark_slate.tres")
const WAND_COUNT := 3
const GOLD := Color("ffc66a")
const EMERALD_GOLD := Color("9ef5aa")
const MAX_VOLTAGE := 5.0
const MIN_TARGET_TENTHS := 5
const MAX_TARGET_TENTHS := 45
const TARGET_SPACING_TENTHS := 3
const LOCK_DELAY := 1.0

@export var calibration_sound: AudioStream

@onready var booth_camera: Camera3D = $BoothCamera
@onready var console_downlight: SpotLight3D = $ConsoleDownlight

var trial_state := TrialState.READY
var _open := false
var _started_usec := 0
var _result: Dictionary = {}
var _voltages: Array[float] = [0.0, 0.0, 0.0]
var _targets: Array[float] = []
var _clues: Array[String] = []
var _calibrated: Array[bool] = [false, false, false]
var _dial_travel: Array[int] = [0, 0, 0]
var _lock_delays: Array[float] = [0.0, 0.0, 0.0]
var _selected := 0
var _dragging := false
var _drag_voltage := 0.0
var _knobs: Array[MeshInstance3D] = []
var _dial_bases: Array[Basis] = []
var _wand_materials: Array[StandardMaterial3D] = []
var _tip_materials: Array[StandardMaterial3D] = []
var _led_materials: Array[StandardMaterial3D] = []
var _conduit_materials: Array[StandardMaterial3D] = []
var _selection_rings: Array[MeshInstance3D] = []
var _lights: Array[OmniLight3D] = []
var _sparks: Array[CPUParticles3D] = []
var _wand_tweens: Array[Tween] = [null, null, null]
var _burst: CPUParticles3D
var _success_tween: Tween
var _chime: AudioStreamPlayer
var _previous_camera: Camera3D
var _hud: TrialHUD
var _last_dial_tick_usec: int = 0


func _ready() -> void:
	super._ready()
	_roll_voltage_targets()
	for i in range(WAND_COUNT):
		var knob := get_node("Knob%d" % (i + 1)) as MeshInstance3D
		var plate := get_node("DialPlate%d" % (i + 1)) as MeshInstance3D
		var wand := get_node("Wand%d" % (i + 1)) as MeshInstance3D
		var led := get_node("Led%d" % (i + 1)) as MeshInstance3D
		var symbol := get_node("KnobSymbol%d" % (i + 1)) as Label3D
		symbol.text = TrialClues.SYMBOLS[i]
		_knobs.append(knob)
		_dial_bases.append(plate.basis.orthonormalized())
		_wand_materials.append(_copy_material(wand))
		_led_materials.append(_copy_material(led))
		var tip := wand.get_node_or_null("TipCrystal") as MeshInstance3D
		_tip_materials.append(_copy_material(tip) if tip else null)
		_build_dial_details(plate, wand)
		var light := OmniLight3D.new()
		light.position = led.position + Vector3.UP * 0.08
		light.light_color = GOLD
		light.light_energy = 0.4
		light.omni_range = 0.45
		add_child(light)
		_lights.append(light)
		_sparks.append(_make_sparks(wand.position, false))
	_burst = _make_sparks(Vector3(0.0, 1.03, 0.1), true)
	_chime = AudioStreamPlayer.new()
	_chime.stream = calibration_sound if calibration_sound else _make_chime_stream()
	_chime.volume_db = -12.0
	add_child(_chime)
	_hud = TrialHUD.new()
	add_child(_hud)
	_hud.start_requested.connect(_start_attempt)
	_hud.back_requested.connect(_close_trial)
	_hud.continue_requested.connect(_accept_result)
	_hud.wand_selected.connect(_select_wand)
	_hud.voltage_stepped.connect(_step_voltage)
	_prepare_attempt()
	_hud.hide()


func _build_dial_details(plate: MeshInstance3D, wand: MeshInstance3D) -> void:
	# Recessed dark slate dial face inside the brass plate so ticks read clearly.
	var face := MeshInstance3D.new()
	face.layers = 3
	var face_mesh := CylinderMesh.new()
	face_mesh.top_radius = 0.112
	face_mesh.bottom_radius = 0.112
	face_mesh.height = 0.004
	face.mesh = face_mesh
	face.material_override = SLATE_MATERIAL
	face.position = Vector3(0.0, 0.013, 0.0)
	plate.add_child(face)

	var bezel := MeshInstance3D.new()
	bezel.layers = 3
	var bezel_mesh := TorusMesh.new()
	bezel_mesh.inner_radius = 0.122
	bezel_mesh.outer_radius = 0.136
	bezel.mesh = bezel_mesh
	bezel.material_override = BRASS_MATERIAL
	bezel.position = Vector3(0.0, 0.012, 0.0)
	plate.add_child(bezel)

	var ring := MeshInstance3D.new()
	ring.layers = 3
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.142
	ring_mesh.outer_radius = 0.155
	ring.mesh = ring_mesh
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = GOLD
	ring_mat.emission_enabled = true
	ring_mat.emission = GOLD
	ring_mat.emission_energy_multiplier = 2.2
	ring.material_override = ring_mat
	ring.position = Vector3(0.0, 0.013, 0.0)
	ring.visible = false
	plate.add_child(ring)
	_selection_rings.append(ring)

	for step in range(11):
		var volts := step * 0.5
		var angle_deg := lerpf(135.0, -135.0, volts / MAX_VOLTAGE)
		var rad := deg_to_rad(angle_deg)
		var dir := Vector3(-sin(rad), 0.0, -cos(rad))
		var major := step % 2 == 0
		var tick := MeshInstance3D.new()
		tick.layers = 3
		var tick_mesh := BoxMesh.new()
		tick_mesh.size = Vector3(0.006 if major else 0.004, 0.004, 0.024 if major else 0.014)
		tick.mesh = tick_mesh
		tick.material_override = BRASS_MATERIAL
		tick.position = dir * (0.095 if major else 0.098) + Vector3(0.0, 0.015, 0.0)
		tick.rotation.y = rad
		plate.add_child(tick)

		if major:
			var digit := Label3D.new()
			digit.layers = 3
			digit.text = str(roundi(volts))
			digit.font = WIZARD_SERIF
			digit.font_size = 24
			digit.pixel_size = 0.00125
			digit.outline_size = 4
			digit.modulate = Color(1.0, 0.88, 0.58, 1.0)
			digit.position = dir * 0.129 + Vector3(0.0, 0.018, 0.0)
			digit.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
			plate.add_child(digit)

	# Inlaid rune conduit linking the dial to its lamp and wand cradle.
	var conduit_mat := StandardMaterial3D.new()
	conduit_mat.albedo_color = Color("5a4424")
	conduit_mat.metallic = 0.65
	conduit_mat.roughness = 0.42
	conduit_mat.emission = GOLD
	conduit_mat.emission_enabled = false
	_conduit_materials.append(conduit_mat)

	var upper_strip := MeshInstance3D.new()
	upper_strip.layers = 3
	var upper_mesh := BoxMesh.new()
	upper_mesh.size = Vector3(0.014, 0.006, 0.13)
	upper_strip.mesh = upper_mesh
	upper_strip.material_override = conduit_mat
	upper_strip.position = Vector3(0.0, 0.012, -0.14)
	plate.add_child(upper_strip)

	var lower_strip := MeshInstance3D.new()
	lower_strip.layers = 3
	var lower_mesh := BoxMesh.new()
	lower_mesh.size = Vector3(0.014, 0.006, 0.14)
	lower_strip.mesh = lower_mesh
	lower_strip.material_override = conduit_mat
	lower_strip.position = Vector3(wand.position.x, 0.896, 0.16)
	add_child(lower_strip)


func get_prompt() -> String:
	if trial_state == TrialState.COMPLETED:
		return "[E] View Trial Record"
	return super.get_prompt()


func interact(player: Node3D) -> void:
	if GameManager.state == GameManager.MissionState.TRAPPED_IN_ROOM2:
		super.interact(player)
		return
	if _open or GameManager.is_modal_open:
		return
	_open = true
	_previous_camera = get_viewport().get_camera_3d()
	booth_camera.make_current()
	GameManager.set_wand_trial_open(true)
	SoundFX.play_ui(self, &"ui_modal", -7.0)
	_hud.show()
	if trial_state == TrialState.COMPLETED:
		_hud.show_completion(_result, true)
		return
	_hud.show_instructions()
	_refresh_progress()
	GameManager.mission_station_interacted.emit(station_id, step_number, station_title)


func _process(delta: float) -> void:
	if _success_tween == null or not _success_tween.is_running():
		super._process(delta)
	if trial_state == TrialState.PLAYING:
		_hud.set_elapsed(_elapsed_seconds())
		_update_voltage_locks(delta)


func get_voltage_targets() -> Array[float]:
	return _targets.duplicate()


func get_voltage_clues() -> Array[String]:
	return _clues.duplicate()


func _roll_voltage_targets() -> void:
	var chosen: Array[int] = []
	var next_targets: Array[float] = []
	for i in range(WAND_COUNT):
		var candidates: Array[int] = []
		for volts in range(MIN_TARGET_TENTHS, MAX_TARGET_TENTHS + 1):
			var separated := true
			for other in chosen:
				if absi(volts - other) < TARGET_SPACING_TENTHS:
					separated = false
					break
			if separated:
				candidates.append(volts)
		var next: int = candidates.pick_random()
		chosen.append(next)
		next_targets.append(next / 10.0)
	_targets = next_targets
	_clues = TrialClues.build(_targets)


func _prepare_attempt() -> void:
	if trial_state != TrialState.READY:
		return
	trial_state = TrialState.READY
	console_downlight.hide()
	_started_usec = 0
	_result = {}
	_selected = 0
	_dragging = false
	if _success_tween:
		_success_tween.kill()
	_burst.emitting = false
	for i in range(WAND_COUNT):
		_voltages[i] = 0.0
		_calibrated[i] = false
		_dial_travel[i] = 0
		_lock_delays[i] = 0.0
		_update_knob(i)
		_set_glow(i, false)
	_hud.set_elapsed(0.0)
	_refresh_progress()
	_hud.show_instructions()


func _start_attempt() -> void:
	if not _open or trial_state != TrialState.READY or get_tree().paused:
		return
	_started_usec = Time.get_ticks_usec()
	trial_state = TrialState.PLAYING
	console_downlight.show()
	SoundFX.play_ui(self, &"wand_start", -6.0)
	_hud.show_playing()
	_refresh_progress()


func _elapsed_seconds() -> float:
	# Monotonic wall time includes pauses and time spent outside the window.
	return float(Time.get_ticks_usec() - _started_usec) / 1_000_000.0


func _select_wand(index: int) -> void:
	if trial_state != TrialState.PLAYING or get_tree().paused:
		return
	if index < 0 or index >= WAND_COUNT:
		return
	_selected = index
	_dragging = false
	_refresh_progress()


func _step_voltage(index: int, delta: float) -> void:
	if trial_state != TrialState.PLAYING or get_tree().paused:
		return
	if index < 0 or index >= WAND_COUNT:
		return
	var step := absf(delta)
	_set_voltage(index, snappedf(_voltages[index] + delta, step))


func _set_voltage(index: int, volts: float) -> void:
	if trial_state != TrialState.PLAYING or get_tree().paused:
		return
	if _calibrated[index]:
		return
	var next_volts := snappedf(clampf(volts, 0.0, MAX_VOLTAGE), 0.01)
	if is_equal_approx(_voltages[index], next_volts):
		return
	var now_usec := Time.get_ticks_usec()
	if now_usec - _last_dial_tick_usec >= 55_000:
		_last_dial_tick_usec = now_usec
		SoundFX.play_ui(self, &"dial_tick", -11.0, 0.92 + (next_volts / MAX_VOLTAGE) * 0.24)
	_dial_travel[index] += roundi(absf(next_volts - _voltages[index]) * 100.0)
	_voltages[index] = next_volts
	var at_target := is_equal_approx(next_volts, _targets[index])
	if at_target != (_lock_delays[index] > 0.0):
		_set_glow(index, at_target)
	_lock_delays[index] = LOCK_DELAY if at_target else 0.0
	_update_knob(index)
	_refresh_progress()


func _update_voltage_locks(delta: float) -> void:
	var locked_wand := false
	for i in range(WAND_COUNT):
		if _lock_delays[i] <= 0.0:
			continue
		_lock_delays[i] = maxf(0.0, _lock_delays[i] - delta)
		if _lock_delays[i] == 0.0:
			_calibrated[i] = true
			locked_wand = true
	if locked_wand:
		_refresh_progress()
		if _calibrated.count(true) == WAND_COUNT:
			_finish_attempt()


func _finish_attempt() -> void:
	if trial_state != TrialState.PLAYING or _calibrated.count(true) != WAND_COUNT:
		return
	var elapsed := _elapsed_seconds()
	trial_state = TrialState.COMPLETED
	console_downlight.hide()
	_dragging = false
	_refresh_progress()
	_result = TrialScore.calculate(elapsed, _dial_travel, _targets)
	GameManager.record_wand_trial_result(_result)
	_hud.set_elapsed(elapsed)
	_hud.show_completion(_result)
	_burst.restart()
	_burst.emitting = true
	SoundFX.play_ui(self, &"wand_win", -4.5)
	_success_tween = create_tween()
	_success_tween.tween_property(accent_light, "light_energy", base_energy * 2.6, 0.16)
	_success_tween.tween_property(accent_light, "light_energy", base_energy, 0.75)
	trial_completed.emit(_result.duplicate())


func _accept_result() -> void:
	if not _open or trial_state != TrialState.COMPLETED or get_tree().paused:
		return
	var accepted := _result.duplicate()
	_close_trial()
	GameManager.accept_wand_trial_result(accepted)


func _close_trial() -> void:
	if not _open or trial_state == TrialState.PLAYING:
		return
	_open = false
	SoundFX.play_ui(self, &"ui_back", -8.0)
	_hud.hide()
	_refresh_progress()
	if is_instance_valid(_previous_camera):
		_previous_camera.make_current()
	else:
		booth_camera.clear_current()
	GameManager.set_wand_trial_open(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_dragging = false


func _unhandled_input(event: InputEvent) -> void:
	if not _open or trial_state != TrialState.PLAYING:
		return
	if event is InputEventKey and event.pressed:
		var step := 0.05 if event.shift_pressed else 0.1
		match event.physical_keycode:
			KEY_1, KEY_2, KEY_3:
				_selected = event.physical_keycode - KEY_1
				_dragging = false
				_refresh_progress()
			KEY_KP_1, KEY_KP_2, KEY_KP_3:
				_selected = event.physical_keycode - KEY_KP_1
				_dragging = false
				_refresh_progress()
			KEY_TAB:
				_selected = (_selected + 1) % WAND_COUNT
				_dragging = false
				_refresh_progress()
			KEY_LEFT, KEY_DOWN:
				_step_voltage(_selected, -step)
			KEY_RIGHT, KEY_UP:
				_step_voltage(_selected, step)
			_:
				return
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and _dragging:
			_dragging = false
		elif event.pressed:
			var index := _knob_at(event.position)
			if index < 0:
				return
			_selected = index
			match event.button_index:
				MOUSE_BUTTON_LEFT:
					_dragging = true
					_drag_voltage = _voltages[index]
					_refresh_progress()
				MOUSE_BUTTON_WHEEL_UP:
					_step_voltage(index, 0.1)
				MOUSE_BUTTON_WHEEL_DOWN:
					_step_voltage(index, -0.1)
				_:
					return
		else:
			return
	elif event is InputEventMouseMotion and _dragging:
		_drag_voltage = clampf(_drag_voltage + event.relative.x * 0.01, 0.0, MAX_VOLTAGE)
		_set_voltage(_selected, _drag_voltage)
	else:
		return
	get_viewport().set_input_as_handled()


func _knob_at(point: Vector2) -> int:
	var nearest := -1
	var best_distance := INF
	for i in range(WAND_COUNT):
		var knob_position := _knobs[i].global_position
		var center := booth_camera.unproject_position(knob_position)
		var edge := booth_camera.unproject_position(knob_position + booth_camera.global_basis.x * 0.115)
		var distance := center.distance_to(point)
		if distance <= center.distance_to(edge) and distance < best_distance:
			nearest = i
			best_distance = distance
	return nearest


func _refresh_progress() -> void:
	_hud.set_wands(_voltages, _calibrated, _lock_delays, _selected)
	var show_selection := _open and trial_state == TrialState.PLAYING
	for i in range(_selection_rings.size()):
		_selection_rings[i].visible = show_selection and i == _selected


func _update_knob(index: int) -> void:
	var angle := lerpf(135.0, -135.0, _voltages[index] / MAX_VOLTAGE)
	_knobs[index].basis = _dial_bases[index] * Basis(Vector3.UP, deg_to_rad(angle))


func _copy_material(mesh: MeshInstance3D) -> StandardMaterial3D:
	var material := mesh.get_surface_override_material(0).duplicate() as StandardMaterial3D
	material.emission = GOLD
	mesh.set_surface_override_material(0, material)
	return material


func _set_glow(index: int, active: bool) -> void:
	if _wand_tweens[index]:
		_wand_tweens[index].kill()
	var wand_material := _wand_materials[index]
	var led_material := _led_materials[index]
	var tip_material := _tip_materials[index]
	var conduit_material := _conduit_materials[index]
	wand_material.emission_enabled = active
	led_material.emission_enabled = active
	led_material.albedo_color = EMERALD_GOLD if active else Color("38251b")
	led_material.emission = EMERALD_GOLD if active else GOLD
	led_material.emission_energy_multiplier = 1.65
	wand_material.emission_energy_multiplier = 0.0
	if tip_material:
		tip_material.emission_enabled = active
		tip_material.albedo_color = EMERALD_GOLD if active else Color("4d3b27")
		tip_material.emission = EMERALD_GOLD if active else GOLD
		tip_material.emission_energy_multiplier = 2.6 if active else 0.0
	if conduit_material:
		conduit_material.emission_enabled = active
		conduit_material.emission = GOLD
		conduit_material.emission_energy_multiplier = 1.4 if active else 0.0
	_lights[index].visible = active
	_sparks[index].emitting = active
	if active:
		if _chime and DisplayServer.get_name() != "headless":
			_chime.play()
		var pulse := create_tween().set_trans(Tween.TRANS_SINE)
		pulse.tween_property(wand_material, "emission_energy_multiplier", 1.4, 0.18)
		pulse.tween_property(wand_material, "emission_energy_multiplier", 0.65, 0.4)
		_wand_tweens[index] = pulse


func _make_chime_stream() -> AudioStreamWAV:
	const SAMPLE_RATE := 22050
	const DURATION := 0.24
	var count := int(SAMPLE_RATE * DURATION)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var env := minf(t * 36.0, 1.0) * pow(1.0 - float(i) / float(count), 1.6)
		var wave := sin(TAU * 783.99 * t) * 0.22 + sin(TAU * 1174.66 * t) * 0.12
		data.encode_s16(i * 2, int(clampf(wave * env, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.data = data
	return wav


func _make_sparks(at: Vector3, burst: bool) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.008 if burst else 0.005
	mesh.height = mesh.radius * 2.0
	mesh.radial_segments = 6
	mesh.rings = 3
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = GOLD
	mesh.material = material
	particles.mesh = mesh
	particles.amount = 24 if burst else 7
	particles.lifetime = 0.8 if burst else 1.1
	particles.one_shot = burst
	particles.explosiveness = 0.9 if burst else 0.0
	particles.direction = Vector3.UP
	particles.spread = 65.0 if burst else 30.0
	particles.gravity = Vector3(0.0, -0.36 if burst else 0.035, 0.0)
	particles.initial_velocity_min = 0.2 if burst else 0.02
	particles.initial_velocity_max = 1.1 if burst else 0.16
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents = Vector3(0.4 if burst else 0.14, 0.01, 0.04)
	particles.position = at + Vector3.UP * 0.03
	particles.emitting = false
	add_child(particles)
	return particles
