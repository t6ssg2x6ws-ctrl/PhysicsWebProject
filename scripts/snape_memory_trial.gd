extends "res://scripts/mission_station.gd"

signal attempt_recorded
## All gameplay, presentation and session records belong to this station only.
const LEVELS := 5
const MAX_ATTEMPTS := 3
const GREEN := Color(0.35, 0.95, 0.58)
const SILVER := Color(0.78, 0.86, 0.9)
const RED := Color(1.0, 0.19, 0.23)
enum Phase { CLOSED, INTRO, WATCH, INPUT, FEEDBACK, RETRY, LOST, WON }
var phase := Phase.CLOSED
var sequence: Array[int] = []
var level := 1
var cursor := 0
var score := 0
var highest := 0
var last_attempt_score := -1
var _attempt_has_input := false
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

var sly_victory_panel: Control
var sly_victory_title: Label
var sly_victory_subtitle: Label

var sly_cinematic_camera: Camera3D
var sly_tween: Tween
var sly_awakened := false

var sly_audio_enabled := true
var sly_audio: AudioStreamPlayer
var opened := false
var previous_camera: Camera3D
var previous_mouse: int
var trial_camera: Camera3D
var overlay: CanvasLayer
var dialogue: Label
var stats: Label
var action: Button
var progress: ProgressBar
# CLEAR INSTRUCTION UI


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
		pm.emission_energy_multiplier = 0.18
		bm.emission_energy_multiplier = 0.35
		potion_materials.append(pm)
		button_materials.append(bm)
		button_positions.append(caps[i].position)
		var lamp := OmniLight3D.new()
		lamp.light_color = pm.emission
		lamp.light_energy = 0.0
		lamp.omni_range = 0.75
		potions[i].add_child(lamp)
		potion_lights.append(lamp)
		button_tweens.append(null)
		glow_tweens.append(null)
	trial_camera = Camera3D.new()
	add_child(trial_camera)
	trial_camera.position = Vector3(0, 2.45, 2.2)
	trial_camera.look_at(to_global(Vector3(0, 1.0, 0.0)))
	trial_camera.fov = 50.0
	feedback_light = OmniLight3D.new()
	add_child(feedback_light)
	feedback_light.position = Vector3(0, 1.45, 0.15)
	feedback_light.omni_range = 2.0
	feedback_light.light_energy = 0.0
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
	GameManager.is_modal_open = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	trial_camera.make_current()
	overlay.show()
	_new_attempt()

func _new_attempt() -> void:
	generation += 1
	_reset_glows()
	sequence.clear()
	level = 1
	cursor = 0
	score = 0
	_attempt_has_input = false
	mistakes = 0
	attempts_left = MAX_ATTEMPTS
	phase = Phase.INTRO
		var instructions := (
		"1. Watch the glowing potions carefully.\n" +
		"2. Memorize and repeat their exact order.\n" +
		"3. Complete all five rounds to win.\n" +
		"Note: You have only three chances."
	)

	if last_attempt_score >= 0:
		instructions += "\nLast attempt: %d points." % last_attempt_score

	_say(instructions)
	_set_action("Begin trial")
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
	_generate_sequence()
	_refresh()
	_set_action("")
	_say("Round %d. %s" % [level, ["Observe carefully.", "A little concentration, if you please.", "Now, without hesitation.", "The brew grows impatient.", "Your final examination."][level - 1]])
	var token := generation
	await get_tree().create_timer(1.15, false).timeout
	if not _valid(token):
		return
	var duration := maxf(0.28, 0.72 - (level - 1) * 0.11)
	for index in sequence:
		_glow(index, true, 0.10)
		await get_tree().create_timer(duration, false).timeout
		if not _valid(token):
			return
		_glow(index, false, 0.12)
		await get_tree().create_timer(maxf(0.18, duration * 0.42), false).timeout
		if not _valid(token):
			return
	phase = Phase.INPUT
	_say("Repeat the sequence now.\nClick the rune buttons or use keys 1, 2 and 3.")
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
		if index >= 0:
			get_viewport().set_input_as_handled()
			_choose(index)

func _unhandled_input(event: InputEvent) -> void:
	if not opened or phase != Phase.INPUT:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		# Pick the existing 3D caps in screen space; no replacement buttons or shared collision edits.
		var closest := -1
		var distance := 44.0
		for i in range(3):
			var d := trial_camera.unproject_position(caps[i].global_position).distance_to(event.position)
			if d < distance:
				distance = d
				closest = i
		if closest >= 0:
			get_viewport().set_input_as_handled()
			_choose(closest)

func _choose(index: int) -> void:
	if phase != Phase.INPUT:
		return
	_attempt_has_input = true
	phase = Phase.FEEDBACK
	_press(index)
	var token := generation
	if index != sequence[cursor]:
		mistakes += 1
		attempts_left -= 1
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
			_set_action("Retry round")
		else:
			phase = Phase.LOST
			_record_attempt()
			_say("Three mistakes. Class dismissed. Final score: %d. Levels completed: %d/%d. You may leave for Flitwick's chamber or replay the trial." % [score, level - 1, LEVELS])
			_set_action("Replay trial")
		_refresh()
		return
	cursor += 1
	var round_completed := cursor == sequence.size()
	var bonus := 50 if mistakes == 0 else 0
	if round_completed:
		score += level * 100 + bonus
		highest = maxi(highest, level)
	_glow(index, true, 0.08)
	_burst(caps[index].position, GREEN)
	_say("Correct! Continue the sequence.")
	_refresh()
	await get_tree().create_timer(0.24, false).timeout
	if not _valid(token):
		return
	_glow(index, false, 0.13)
	if not round_completed:
		phase = Phase.INPUT
		_refresh()
		return
	if level == LEVELS:
		phase = Phase.WON
		_record_attempt()
		_say("Impressive. Five rounds, and not a single cauldron exploded. Final score: %d. Chances left: %d. Slytherin would approve. Quietly." % [score, attempts_left])
		_set_action("Replay trial")
		_refresh()
		_victory(token)
	else:
		_say("Adequate. Round complete: +%d points. Prepare for a longer sequence." % (level * 100 + bonus))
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
	t.tween_property(potion_materials[index], "emission_energy_multiplier", 5.0 if active else 0.18, duration)
	t.tween_property(potion_lights[index], "light_energy", 0.85 if active else 0.0, duration)

func _press(index: int) -> void:
	if button_tweens[index] != null:
		button_tweens[index].kill()
	var t := create_tween()
	button_tweens[index] = t
	t.tween_property(caps[index], "position", button_positions[index] - Vector3(0, 0.015, 0), 0.07)
	t.parallel().tween_property(button_materials[index], "emission_energy_multiplier", 4.0, 0.07)
	t.tween_property(caps[index], "position", button_positions[index], 0.15)
	t.parallel().tween_property(button_materials[index], "emission_energy_multiplier", 0.35, 0.15)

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

		_flash(
			GREEN if i % 2 == 0 else SILVER,
			2.0
		)

		_burst(
			potions[i].position,
			SILVER if i % 2 == 0 else GREEN
		)

		await get_tree().create_timer(
			0.32, false
		).timeout

	if _valid(token):

		for i in range(3):
			_glow(i, false, 0.5)

		# NEW CINEMATIC CELEBRATION
		_sly_victory(token)

func _reset_glows() -> void:
	for i in range(3):
		if glow_tweens[i] != null:
			glow_tweens[i].kill()
		if button_tweens[i] != null:
			button_tweens[i].kill()
		potion_materials[i].emission_energy_multiplier = 0.18
		potion_lights[i].light_energy = 0.0
		button_materials[i].emission_energy_multiplier = 0.35
		caps[i].position = button_positions[i]
	if flash_tween != null:
		flash_tween.kill()
	feedback_light.light_energy = 0.0
	sparks.emitting = false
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
	phase = Phase.CLOSED
	_reset_glows()
	overlay.hide()
	if is_instance_valid(previous_camera):
		previous_camera.make_current()
	GameManager.is_modal_open = false
	Input.set_mouse_mode(previous_mouse)

func _exit_tree() -> void:
	if opened:
		GameManager.is_modal_open = false
		Input.set_mouse_mode(previous_mouse)

func _say(line: String) -> void:
	dialogue.text = line

func _refresh() -> void:
	var status := "READY"
	var status_color := SILVER

	match phase:
		Phase.INTRO:
			status = "READY TO BEGIN"
			status_color = GREEN

		Phase.WATCH:
			status = "WATCH THE SEQUENCE"
			status_color = Color("#ffd580")

		Phase.INPUT:
			status = "YOUR TURN"
			status_color = GREEN

		Phase.FEEDBACK:
			status = "CHECKING ANSWER"

		Phase.RETRY:
			status = "TRY AGAIN"
			status_color = RED

		Phase.LOST:
			status = "TRIAL FAILED"
			status_color = RED

		Phase.WON:
			status = "VICTORY"
			status_color = GREEN

	stats.text = (
		"%s\n" % status +
		"Level: %d/%d    Score: %d    Chances: %d/%d\n" %
		[level, LEVELS, score, attempts_left, MAX_ATTEMPTS] +
		"Steps: %d/%d    Best Level: %d" %
		[cursor, sequence.size(), highest]
	)

	stats.modulate = status_color

	progress.max_value = maxi(1, sequence.size())
	progress.value = cursor

func _set_action(label: String) -> void:
	action.text = label
	action.visible = not label.is_empty()

func _action_pressed() -> void:
	match phase:
		Phase.INTRO: _start_round()
		Phase.RETRY: _retry()
		Phase.LOST, Phase.WON: _new_attempt()

# =====================================================
# CLEAR GAMEPLAY INSTRUCTIONS
# =====================================================

func _build_ui() -> void:
	overlay = CanvasLayer.new()
	overlay.layer = 20
	add_child(overlay)

	var root := Control.new()
	overlay.add_child(root)

	root.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var panel := PanelContainer.new()
	root.add_child(panel)

	panel.set_anchors_and_offsets_preset(
		Control.PRESET_BOTTOM_WIDE
	)

	panel.offset_left = 180
	panel.offset_right = -180
	panel.offset_top = -18
	panel.offset_bottom = -18

	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN

	var style := StyleBoxFlat.new()

	style.bg_color = Color(0.025, 0.065, 0.045, 0.96)
	style.border_color = Color(0.55, 0.72, 0.65)

	style.set_border_width_all(2)
	style.set_corner_radius_all(10)

	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 10
	style.content_margin_bottom = 10

	panel.add_theme_stylebox_override("panel", style)

	var box := VBoxContainer.new()

	box.add_theme_constant_override("separation", 6)

	panel.add_child(box)

	# Original title

	var title := Label.new()

	title.text = "PROFESSOR SNAPE  •  THE MEMORY TRIAL"

	title.add_theme_color_override("font_color", GREEN)
	title.add_theme_font_size_override("font_size", 22)

	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	box.add_child(title)

	# Clear gameplay statistics

	stats = Label.new()

	stats.add_theme_font_size_override("font_size", 17)
	stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	box.add_child(stats)

	# Original progress bar

	progress = ProgressBar.new()

	progress.custom_minimum_size.y = 8
	progress.show_percentage = false

	var fill := StyleBoxFlat.new()
	fill.bg_color = GREEN

	progress.add_theme_stylebox_override("fill", fill)

	box.add_child(progress)

	# Clear professor dialogue

	dialogue = Label.new()

	dialogue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	dialogue.add_theme_font_size_override("font_size", 18)

	dialogue.add_theme_color_override(
		"font_color", Color("#f0f5f1")
	)

	box.add_child(dialogue)

	# Small keyboard control guide

	var keys := RichTextLabel.new()

	keys.bbcode_enabled = true
	keys.fit_content = true
	keys.scroll_active = false

	keys.mouse_filter = Control.MOUSE_FILTER_IGNORE

	keys.add_theme_font_size_override(
		"normal_font_size", 16
	)

	keys.text = (
		"[color=#ff9292][b][1] LEFT[/b][/color]" +
		"       " +
		"[color=#92b5ff][b][2] TOP[/b][/color]" +
		"       " +
		"[color=#91efac][b][3] RIGHT[/b][/color]"
	)

	box.add_child(keys)

	# Original gameplay buttons

	var controls := HBoxContainer.new()

	controls.add_theme_constant_override(
		"separation", 10
	)

	box.add_child(controls)

	action = Button.new()

	action.focus_mode = Control.FOCUS_NONE

	action.custom_minimum_size = Vector2(150, 34)

	action.add_theme_font_size_override(
		"font_size", 16
	)

	action.pressed.connect(_action_pressed)

	controls.add_child(action)

	var close := Button.new()

	close.text = "Leave [Esc]"
	close.focus_mode = Control.FOCUS_NONE

	close.custom_minimum_size = Vector2(120, 34)

	close.add_theme_font_size_override(
		"font_size", 16
	)

	close.pressed.connect(_close)

	controls.add_child(close)

	overlay.hide()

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
	mat.roughness = 0.38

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


# Creates one continuous curved tube.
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
			r *= lerpf(0.25, 1.0, minf(progress_value * 4.0, 1.0))

		for j in range(sides):

			var angle := TAU * float(j) / float(sides)

			var direction := (
				normal * cos(angle) +
				binormal * sin(angle)
			)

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

	var inward := Vector3(
		-pillar.position.x,
		0,
		-pillar.position.z
	).normalized()

	var final_angle := atan2(inward.z, inward.x)

	# Stone serpent winds around the actual pillar.
	for i in range(121):

		var t := float(i) / 120.0
		var angle := final_angle + (t - 1.0) * TAU * 2.4

		var point := Vector3(
			cos(angle) * 0.51,
			-2.05 + t * 3.65,
			sin(angle) * 0.51
		)

		points.append(point)

	_sly_tube(serpent, points, 0.16, sly_stone)

	# The head remains attached to the upper coil.
	var head := Node3D.new()

	serpent.add_child(head)
	head.position = points[points.size() - 1]

	head.rotation.y = atan2(inward.x, inward.z)

	_sly_sphere(
		head,
		Vector3(0, 0.06, 0.18),
		Vector3(0.56, 0.42, 0.78),
		sly_stone
	)

	# Sculpted muzzle.
	_sly_sphere(
		head,
		Vector3(0, -0.04, 0.49),
		Vector3(0.43, 0.23, 0.48),
		sly_stone
	)

	# Lower jaw.
	_sly_sphere(
		head,
		Vector3(0, -0.13, 0.38),
		Vector3(0.43, 0.12, 0.54),
		sly_stone
	)

	for side in [-1.0, 1.0]:

		# Emerald eyes.
		_sly_sphere(
			head,
			Vector3(side * 0.22, 0.15, 0.37),
			Vector3(0.12, 0.09, 0.13),
			sly_eye
		)

		# Silver eyebrow ridges.
		var ridge := _sly_sphere(
			head,
			Vector3(side * 0.22, 0.22, 0.30),
			Vector3(0.20, 0.09, 0.30),
			sly_stone
		)

		ridge.rotation.z = side * 0.2

	# One light illuminates the sculpted serpent.
	var eye_light := OmniLight3D.new()

	head.add_child(eye_light)
	eye_light.position = Vector3(0, 0.15, 0.65)
	eye_light.light_color = Color(0.05, 1.0, 0.38)
	eye_light.light_energy = 0.15
	eye_light.omni_range = 2.0
	eye_light.shadow_enabled = false

	sly_lights.append(eye_light)
	sly_heads.append(head)

	# Subtle idle animation.
	var idle := head.create_tween().set_loops()

	idle.set_trans(Tween.TRANS_SINE)
	idle.set_ease(Tween.EASE_IN_OUT)

	idle.tween_property(head, "rotation:x", 0.035, 2.5)
	idle.tween_property(head, "rotation:x", -0.035, 2.5)

	# =====================================================
# SLYTHERIN WALL CREST
# =====================================================

func _sly_create_crest() -> void:

	var crest := Node3D.new()
	crest.name = "SlytherinRoyalCrest"

	sly_decor.add_child(crest)

	# Above the west-wall apothecary.
	crest.position = Vector3(-4.69, 3.85, 0)
	crest.rotation.y = PI / 2.0

	var shield := CylinderMesh.new()
	shield.top_radius = 0.90
	shield.bottom_radius = 0.90
	shield.height = 0.15
	shield.radial_segments = 48

	var background := _sly_mesh(
		crest,
		shield,
		Vector3.ZERO,
		_sly_material(Color("#09291c"), 0.4, 0.08)
	)

	background.rotation.x = PI / 2.0

	# Silver outer frame.
	var ring := TorusMesh.new()
	ring.inner_radius = 0.84
	ring.outer_radius = 0.95

	var frame := _sly_mesh(
		crest,
		ring,
		Vector3(0, 0, 0.10),
		sly_silver
	)

	frame.rotation.x = PI / 2.0

	# Raised serpent design.
	var points := PackedVector3Array()

	for i in range(61):

		var t := float(i) / 60.0

		points.append(
			Vector3(
				sin(t * TAU * 1.25) * 0.34,
				-0.64 + t * 1.20,
				0.18
			)
		)

	_sly_tube(crest, points, 0.09, sly_crest)

	var head_position := points[points.size() - 1]

	_sly_sphere(
		crest,
		head_position + Vector3(0, 0.02, 0),
		Vector3(0.30, 0.25, 0.18),
		sly_crest
	)

	for side in [-1.0, 1.0]:

		_sly_sphere(
			crest,
			head_position + Vector3(side * 0.06, 0.05, 0.10),
			Vector3(0.04, 0.04, 0.04),
			sly_eye
		)

	# Ancient symbols around the crest.
	var symbols := [
		"◇", "✧", "△", "○",
		"◇", "✧", "△", "○"
	]

	for i in range(symbols.size()):

		var angle := TAU * float(i) / float(symbols.size())

		var rune := Label3D.new()

		crest.add_child(rune)

		rune.text = symbols[i]
		rune.font_size = 48
		rune.pixel_size = 0.003
		rune.outline_size = 2
		rune.modulate = Color("#9ed9b5")

		rune.position = Vector3(
			cos(angle) * 0.72,
			sin(angle) * 0.72,
			0.18
		)

	var title := Label3D.new()
	crest.add_child(title)

	title.text = "S L Y T H E R I N"
	title.font_size = 40
	title.pixel_size = 0.003
	title.outline_size = 4
	title.modulate = SILVER
	title.position = Vector3(0, -1.05, 0.15)

	var light := OmniLight3D.new()

	crest.add_child(light)
	light.position = Vector3(0, 0, 0.7)
	light.light_color = Color("#20e98a")
	light.light_energy = 0.3
	light.omni_range = 3.5
	light.shadow_enabled = false

	sly_lights.append(light)

# =====================================================
# MAGICAL ROOM ATMOSPHERE
# =====================================================

func _sly_upgrade_flame(
	prop: Node3D,
	mesh_name: String,
	light_name: String
) -> void:

	var flame := prop.get_node_or_null(mesh_name) as MeshInstance3D
	var lamp := prop.get_node_or_null(light_name) as OmniLight3D

	if flame:

		flame.material_override = _sly_material(
			Color("#29e98c"),
			0.0,
			3.2
		)

		var original_scale := flame.scale

		var flicker := flame.create_tween().set_loops()

		flicker.tween_property(
			flame,
			"scale",
			original_scale * Vector3(0.88, 1.15, 0.88),
			0.55
		)

		flicker.tween_property(
			flame,
			"scale",
			original_scale,
			0.65
		)

	if lamp:

		lamp.light_color = Color("#39ce83")
		lamp.omni_range = 4.5
		lamp.shadow_enabled = false

		sly_torches.append(lamp)

		var energy := lamp.light_energy

		if lamp.get_script() != null:
			energy = float(lamp.get("base_energy"))

		sly_torch_energy.append(energy)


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


func _sly_create_wall_details() -> void:

	for side in [-1.0, 1.0]:

		for height in [1.18, 4.45]:

			var strip := BoxMesh.new()
			strip.size = Vector3(0.05, 0.075, 8.7)

			_sly_mesh(
				sly_decor,
				strip,
				Vector3(side * 4.95, height, 0),
				sly_silver
			)

		# Decorative magical symbols above the banners.
		for z in [-2.0, 2.0]:

			var rune := Label3D.new()

			sly_decor.add_child(rune)

			rune.text = "◇   △   ✧   △   ◇"
			rune.font_size = 34
			rune.pixel_size = 0.0035

			rune.modulate = Color("#91b5a5")
			rune.outline_size = 3

			rune.position = Vector3(side * 4.91, 4.0, z)
			rune.rotation.y = -side * PI / 2.0


func _sly_create_floating_books() -> void:

	for i in range(3):

		var book := Node3D.new()
		sly_decor.add_child(book)

		book.position = Vector3(
			-3.65,
			2.5 + float(i) * 0.35,
			-0.8 + float(i) * 0.8
		)

		var cover_mat := _sly_material(
			Color("#163b28"),
			0.15,
			0.0
		)

		var pages_mat := _sly_material(
			Color("#c0bbaa"),
			0.0,
			0.0
		)

		var pages := BoxMesh.new()
		pages.size = Vector3(0.28, 0.075, 0.37)

		_sly_mesh(book, pages, Vector3.ZERO, pages_mat)

		var cover := BoxMesh.new()
		cover.size = Vector3(0.31, 0.025, 0.40)

		_sly_mesh(
			book, cover,
			Vector3(0, 0.05, 0), cover_mat
		)

		_sly_mesh(
			book, cover,
			Vector3(0, -0.05, 0), cover_mat
		)

		var ornament := BoxMesh.new()
		ornament.size = Vector3(0.08, 0.012, 0.08)

		var diamond := _sly_mesh(
			book,
			ornament,
			Vector3(0, 0.071, 0),
			sly_silver
		)

		diamond.rotation.y = PI / 4.0

		var y := book.position.y

		var floating := book.create_tween().set_loops()

		floating.set_trans(Tween.TRANS_SINE)

		floating.tween_property(
			book, "position:y", y + 0.12, 2.4 + i
		)

		floating.tween_property(
			book, "position:y", y, 2.4 + i
		)

		var rotation := book.create_tween().set_loops()

		rotation.tween_property(
			book, "rotation:y", TAU, 18.0 + i * 3.0
		).from(0.0)

func _sly_build_chamber() -> void:

	sly_room = get_parent() as Node3D

	# Never decorate any other room.
	if sly_room == null:
		return

	if sly_room.name != "RoomMission2_Snape":
		return

	if is_instance_valid(sly_decor):
		return

	sly_decor = Node3D.new()
	sly_decor.name = "SlytherinVisualEnhancements"

	sly_room.add_child(sly_decor)

	sly_stone = _sly_material(
		Color("#34443d"),
		0.18,
		0.0
	)

	sly_stone.roughness = 0.82

	sly_silver = _sly_material(
		Color("#a7b9b5"),
		0.82,
		0.05
	)

	sly_eye = _sly_material(
		Color("#32ff8e"),
		0.25,
		0.6
	)

	sly_crest = _sly_material(
		Color("#b9c9c3"),
		0.78,
		0.2
	)

	# Integrate serpents into existing room pillars.
	for pillar_name in [
		"PillarNW",
		"PillarNE",
		"PillarSW",
		"PillarSE"
	]:

		var pillar := sly_room.get_node_or_null(
			pillar_name
		) as Node3D

		if pillar:
			_sly_create_serpent(pillar)

	# Upgrade only the existing Slytherin torches.
	for torch_name in [
		"SconceW1",
		"SconceW2",
		"SconceE1",
		"SconceE2"
	]:

		var torch := sly_room.get_node_or_null(
			torch_name
		) as Node3D

		if torch:
			_sly_upgrade_flame(
				torch, "Flame", "SconceLight"
			)

	# Upgrade existing floating candles.
	for i in range(1, 5):

		var candle := sly_room.get_node_or_null(
			"Candle%d" % i
		) as Node3D

		if candle:
			_sly_upgrade_flame(
				candle, "FlameMesh", "FlameLight"
			)

	_sly_create_crest()
	_sly_create_wall_details()
	_sly_create_floating_books()

	# Subtle ambient emerald particles.
	sly_dust = _sly_create_particles(
		36,
		false,
		Color("#4ac590")
	)

	sly_dust.emitting = true

	# Special victory particles.
	sly_burst = _sly_create_particles(
		100,
		true,
		Color("#89ffba")
	)

	sly_burst.emitting = false

	# Separate cinematic camera.
	# The original gameplay camera is untouched.
	sly_cinematic_camera = Camera3D.new()

	sly_decor.add_child(sly_cinematic_camera)

	sly_cinematic_camera.position = Vector3(2.8, 2.9, 3.1)
	sly_cinematic_camera.fov = 65.0

	sly_cinematic_camera.look_at(
		sly_room.to_global(Vector3(-3.8, 3.3, -2.4))
	)

	_sly_build_victory_ui()

	# =====================================================
# VICTORY USER INTERFACE
# =====================================================

func _sly_build_victory_ui() -> void:

	var root := Control.new()

	overlay.add_child(root)

	root.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	sly_victory_panel = PanelContainer.new()

	root.add_child(sly_victory_panel)

	sly_victory_panel.set_anchors_and_offsets_preset(
		Control.PRESET_TOP_WIDE
	)

	sly_victory_panel.offset_left = 35
	sly_victory_panel.offset_right = -35
	sly_victory_panel.offset_top = 45
	sly_victory_panel.offset_bottom = 205

	sly_victory_panel.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)

	var style := StyleBoxFlat.new()

	style.bg_color = Color(0.015, 0.06, 0.035, 0.94)
	style.border_color = Color("#92d9b3")
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)

	style.shadow_color = Color(0.05, 0.65, 0.3, 0.4)
	style.shadow_size = 12

	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 18
	style.content_margin_bottom = 18

	sly_victory_panel.add_theme_stylebox_override(
		"panel", style
	)

	var layout := VBoxContainer.new()

	sly_victory_panel.add_child(layout)

	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_theme_constant_override("separation", 10)

	var heading := Label.new()

	layout.add_child(heading)

	heading.text = "THE CHAMBER HAS AWAKENED"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	heading.add_theme_color_override(
		"font_color", Color("#a3c1b2")
	)

	heading.add_theme_font_size_override("font_size", 18)
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE

	sly_victory_title = Label.new()

	layout.add_child(sly_victory_title)

	sly_victory_title.text = "VICTORY BELONGS TO SLYTHERIN!"

	sly_victory_title.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)

	sly_victory_title.autowrap_mode = (
		TextServer.AUTOWRAP_WORD_SMART
	)

	sly_victory_title.add_theme_font_size_override(
		"font_size", 36
	)

	sly_victory_title.add_theme_color_override(
		"font_color", Color("#9dffbd")
	)

	sly_victory_title.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)

	sly_victory_subtitle = Label.new()

	layout.add_child(sly_victory_subtitle)

	sly_victory_subtitle.text = (
		"Cunning, ambition, and determination " +
		"have led you to victory."
	)

	sly_victory_subtitle.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)

	sly_victory_subtitle.autowrap_mode = (
		TextServer.AUTOWRAP_WORD_SMART
	)

	sly_victory_subtitle.add_theme_font_size_override(
		"font_size", 20
	)

	sly_victory_subtitle.add_theme_color_override(
		"font_color", SILVER
	)

	sly_victory_subtitle.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)

	sly_victory_panel.hide()

	# Local audio toggle.
	var audio_button := CheckButton.new()

	root.add_child(audio_button)

	audio_button.text = "Sound"
	audio_button.button_pressed = true
	audio_button.focus_mode = Control.FOCUS_NONE

	audio_button.set_anchors_and_offsets_preset(
		Control.PRESET_TOP_RIGHT
	)

	audio_button.offset_left = -135
	audio_button.offset_right = -20
	audio_button.offset_top = 8
	audio_button.offset_bottom = 40

	audio_button.toggled.connect(_sly_toggle_audio)

	sly_audio = AudioStreamPlayer.new()

	add_child(sly_audio)
	sly_audio.volume_db = -15.0

	get_viewport().size_changed.connect(_sly_resize_ui)

	_sly_resize_ui()


func _sly_resize_ui() -> void:

	var width := get_viewport().get_visible_rect().size.x

	sly_victory_title.add_theme_font_size_override(
		"font_size",
		int(clampf(width / 30.0, 20.0, 38.0))
	)

	sly_victory_subtitle.add_theme_font_size_override(
		"font_size",
		int(clampf(width / 55.0, 14.0, 22.0))
	)


func _sly_toggle_audio(enabled: bool) -> void:

	sly_audio_enabled = enabled

	if not enabled and is_instance_valid(sly_audio):
		sly_audio.stop()

	# =====================================================
# PROCEDURAL MAGICAL AUDIO
# =====================================================

func _sly_play_sound(kind: String) -> void:

	if not sly_audio_enabled:
		return

	if not is_instance_valid(sly_audio):
		return

	var rate := 22050
	var duration := 1.6

	if kind == "hiss":
		duration = 1.2

	if kind == "victory":
		duration = 2.6

	var samples := int(rate * duration)

	var data := PackedByteArray()
	data.resize(samples * 2)

	var previous_noise := 0.0
	var rng := RandomNumberGenerator.new()
	rng.randomize()

	for i in range(samples):

		var t := float(i) / float(rate)

		var envelope := (
			minf(t * 12.0, 1.0) *
			maxf(0.0, 1.0 - t / duration)
		)

		var value := 0.0

		match kind:

			"hiss":

				var noise := rng.randf_range(-1.0, 1.0)

				value = (noise - previous_noise) * 0.24
				previous_noise = noise

			"crest":

				value = (
					sin(TAU * 523.25 * t) * 0.35 +
					sin(TAU * 783.99 * t) * 0.22 +
					sin(TAU * 1046.5 * t) * 0.12
				)

			"victory":

				value = (
					sin(TAU * 261.63 * t) * 0.25 +
					sin(TAU * 329.63 * t) * 0.20 +
					sin(TAU * 392.0 * t) * 0.20 +
					sin(TAU * 523.25 * t) * 0.15
				)

		var sample := int(
			clampf(value * envelope, -1.0, 1.0) * 32767
		)

		data.encode_s16(i * 2, sample)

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

func _sly_set_torch_energy(
	lamp: OmniLight3D,
	energy: float
) -> void:

	# Existing torches use flicker_light.gd.
	# Modify their instance energy, not the shared script.
	if lamp.get_script() != null:
		lamp.set("base_energy", energy)
	else:
		lamp.light_energy = energy


func _sly_animate_torches(multiplier: float) -> void:

	for i in range(sly_torches.size()):

		var lamp := sly_torches[i]
		var target := sly_torch_energy[i] * multiplier

		var property := "light_energy"

		if lamp.get_script() != null:
			property = "base_energy"

		sly_tween.tween_property(
			lamp, property, target, 1.1
		)


func _sly_victory(token: int) -> void:

	if not is_instance_valid(sly_decor):
		return

	if not _valid(token):
		return

	if sly_awakened:
		return

	sly_awakened = true

	# STEP 1: The chamber darkens.
	sly_cinematic_camera.make_current()

	sly_tween = create_tween().set_parallel(true)
	sly_tween.set_trans(Tween.TRANS_SINE)

	_sly_animate_torches(0.08)

	for lamp in sly_lights:

		sly_tween.tween_property(
			lamp, "light_energy", 0.04, 1.1
		)

	await get_tree().create_timer(1.2, false).timeout

	if not _valid(token):
		return

	# STEP 2: Awaken the Slytherin crest.
	_sly_play_sound("crest")

	sly_tween = create_tween().set_parallel(true)
	sly_tween.set_trans(Tween.TRANS_SINE)

	sly_tween.tween_property(
		sly_crest,
		"emission_energy_multiplier",
		4.5,
		1.0
	)

	# The crest light is the last architectural light.
	if not sly_lights.is_empty():

		sly_tween.tween_property(
			sly_lights.back(),
			"light_energy",
			2.8,
			1.0
		)

	await get_tree().create_timer(1.3, false).timeout

	if not _valid(token):
		return

	# STEP 3: The stone serpents awaken.
	_sly_play_sound("hiss")

	sly_tween = create_tween().set_parallel(true)
	sly_tween.set_trans(Tween.TRANS_SINE)

	sly_tween.tween_property(
		sly_eye,
		"emission_energy_multiplier",
		7.0,
		0.85
	)

	for lamp in sly_lights:

		sly_tween.tween_property(
			lamp,
			"light_energy",
			2.3,
			1.0
		)

	for head in sly_heads:

		sly_tween.tween_property(
			head,
			"scale",
			Vector3(1.12, 1.12, 1.12),
			0.9
		)

	# Move the camera slowly toward the serpent.
	sly_tween.tween_property(
		sly_cinematic_camera,
		"position",
		Vector3(0.9, 3.15, 1.0),
		1.2
	)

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

	sly_victory_panel.modulate = Color(1, 1, 1, 0)
	sly_victory_panel.show()

	sly_tween.tween_property(
		sly_victory_panel,
		"modulate",
		Color.WHITE,
		0.9
	)

	await get_tree().create_timer(3.2, false).timeout

	if not _valid(token):
		return

	# STEP 5: Return to the original gameplay camera.
	trial_camera.make_current()

	sly_tween = create_tween().set_parallel(true)

	_sly_animate_torches(1.0)

	for head in sly_heads:

		sly_tween.tween_property(
			head, "scale", Vector3.ONE, 0.8
		)

	sly_tween.tween_property(
		sly_eye,
		"emission_energy_multiplier",
		2.0,
		0.8
	)

	# =====================================================
# RESET VISUAL EFFECTS
# =====================================================

func _sly_reset_visuals() -> void:

	if not is_instance_valid(sly_decor):
		return

	sly_awakened = false

	if sly_tween != null:

		if sly_tween.is_valid():
			sly_tween.kill()

	if is_instance_valid(sly_victory_panel):
		sly_victory_panel.hide()

	if is_instance_valid(sly_audio):
		sly_audio.stop()

	if is_instance_valid(sly_burst):
		sly_burst.emitting = false

	sly_eye.emission_energy_multiplier = 0.6
	sly_crest.emission_energy_multiplier = 0.2

	for head in sly_heads:
		head.scale = Vector3.ONE

	for lamp in sly_lights:
		lamp.light_energy = 0.15

	if not sly_lights.is_empty():
		sly_lights.back().light_energy = 0.3

	for i in range(sly_torches.size()):

		_sly_set_torch_energy(
			sly_torches[i],
			sly_torch_energy[i]
		)

	if is_instance_valid(sly_cinematic_camera):

		sly_cinematic_camera.position = Vector3(
			2.8, 2.9, 3.1
		)

		sly_cinematic_camera.look_at(
			sly_room.to_global(
				Vector3(-3.8, 3.3, -2.4)
			)
		)

		if sly_cinematic_camera.current:
			trial_camera.make_current()
