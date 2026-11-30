extends "res://scripts/mission_station.gd"
## Game 3: makes Flitwick's Steady Hand table playable. Press E to play.

## Finishing or leaving a started attempt lets the player continue.
signal attempt_recorded

const RING_RADIUS := 0.052
const RING_TUBE := 0.01
const WIRE_RADIUS := 0.01
const SAMPLES := 600
const MOUSE_SPEED := 0.00135
const MAX_HITS := 999
# Spring-shaped wire: change these to adjust the shape.
const WAVES := 5          # number of up-and-down waves
const WAVE_HEIGHT := 0.34 # how tall each wave is
const WAVE_DEPTH := 0.075 # how far it bends near and far

var points := PackedVector3Array()
var ring: MeshInstance3D
var ring_material: StandardMaterial3D
var game_camera: Camera3D
var hud: CanvasLayer
var info: Label
var trial_status: Label
var hit_count: Label
var keyboard_hint: Label
var buttons: HBoxContainer
var start_button: Button
var leave_button: Button
var sound: AudioStreamPlayer

var player: Node3D = null
var active := false
var started := false
var finished := false
var previous_mouse := Input.MOUSE_MODE_CAPTURED
var touching := false
var progress := 0
var hits := 0
var last_attempt_hits := -1
var last_attempt_elapsed_ms := 0
var _attempt_started_ms := -1


func _ready() -> void:
  super()
  $ProbeRing.visible = false
  $ProbeHandle.visible = false
  _build_points()
  _build_wire()
  _build_ring()
  _build_decorations()
  _build_screen()
  _reset_ring()


# ---------- Interaction ----------
func get_prompt() -> String:
	if GameManager.state == GameManager.MissionState.TRAPPED_IN_ROOM2:
		return super()
	if last_attempt_hits >= 0:
		return "[E] View Flitwick’s Trial Record"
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
	started = false
	previous_mouse = Input.get_mouse_mode()
	GameManager.is_modal_open = true  # freezes player movement
	player.set("velocity", Vector3.ZERO)
	player.emit_signal("interactable_changed", "")
	player.visible = false
	game_camera.make_current()
	hud.visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if last_attempt_hits >= 0:
		_show_record()
	else:
		_set_button_roles(false)
		_reset_ring()
		start_button.grab_focus()
	# Stops this same E press from closing the game again.
	get_viewport().set_input_as_handled()


func _leave() -> void:
	_record_attempt()
	sound.stop()
	active = false
	GameManager.is_modal_open = false
	hud.visible = false
	Input.set_mouse_mode(previous_mouse)
	player.visible = true
	var player_camera: Camera3D = player.get_node("Head/Camera3D")
	player_camera.make_current()

func _start() -> void:
	if not active or (not started and last_attempt_hits >= 0):
		return
	started = true
	_attempt_started_ms = Time.get_ticks_msec()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	_reset_ring()


func _input(event: InputEvent) -> void:
	if not active or get_tree().paused:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("pause"):
		_leave()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		if started:
			_start()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not active or not started or finished:
		return
	if event is InputEventMouseMotion:
		_move_ring(Vector3(event.relative.x, -event.relative.y, 0.0) * MOUSE_SPEED)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_move_ring(Vector3(0.0, 0.0, -0.01))
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_move_ring(Vector3(0.0, 0.0, 0.01))


func _process(delta: float) -> void:
	super(delta)
	if not active or not started or finished:
		return
	var depth := Input.get_axis("move_forward", "move_backward")
	if depth != 0.0:
		_move_ring(Vector3(0.0, 0.0, depth * 0.12 * delta))


# ---------- Game rules ----------
func _reset_ring() -> void:
	progress = 0
	hits = 0
	touching = false
	finished = false
	ring.position = points[0]
	ring_material.albedo_color = Color(1.0, 0.78, 0.2)
	_face_wire()
	_update_info()
	if active and started:
		_play([523.0, 784.0], 0.14)


func _move_ring(step: Vector3) -> void:
	if not active or not started or finished:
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
	_face_wire()

	var now_touching := distance > RING_RADIUS - RING_TUBE - WIRE_RADIUS
	if now_touching != touching:
		touching = now_touching
		if touching:
			hits += 1
			_play([110.0], 0.2)
		_update_hit_count()
	ring_material.albedo_color = Color(1.0, 0.15, 0.15) if touching else Color(1.0, 0.78, 0.2)

	# Completely off the wire: put the ring back on.
	if distance > RING_RADIUS:
		ring.position = points[progress]

	if progress >= SAMPLES - 5:
		finished = true
		_record_attempt()
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		_play([523.0, 659.0, 784.0, 1047.0], 0.18)
		_set_button_roles(true)
		_update_info()
		leave_button.grab_focus()


func _face_wire() -> void:
  var a := points[maxi(0, progress - 3)]
  var b := points[mini(SAMPLES, progress + 3)]
  var normal := ((b - a).normalized() + Vector3(0.0, 0.0, 0.6)).normalized()
  ring.quaternion = Quaternion(Vector3.UP, normal)


func _update_info() -> void:
	buttons.visible = not started or finished
	keyboard_hint.visible = started and not finished
	hit_count.visible = started
	_update_hit_count()
	if finished:
		trial_status.text = "Trial Complete"
		info.text = "Time: %s\nYou reached the end of the wire.\nThe next chamber is open." % _recorded_time()
		start_button.text = "Play Again [R]"
		leave_button.text = "Continue [E]"
	elif started:
		trial_status.text = "Guide the Ring"
		info.text = "Mouse: move the ring along the wire\nW / S or scroll: adjust depth"
	else:
		trial_status.text = "How to Play"
		info.text = "1. Move the mouse to guide the ring along the wire.\n2. Use W / S or scroll to adjust depth.\n3. Reach the end with as few wire touches as possible."
		start_button.text = "Begin Trial"
		leave_button.text = "Leave Trial [E]"


func _record_attempt() -> void:
	if _attempt_started_ms < 0:
		return
	last_attempt_hits = hits
	last_attempt_elapsed_ms = Time.get_ticks_msec() - _attempt_started_ms
	_attempt_started_ms = -1
	attempt_recorded.emit()


func _recorded_time() -> String:
	var seconds := floori(last_attempt_elapsed_ms / 1000.0)
	return "%02d:%02d" % [floori(seconds / 60.0), seconds % 60]


func _show_record() -> void:
	trial_status.text = "Saved Record"
	hit_count.text = "Wire touches: %d" % last_attempt_hits
	hit_count.add_theme_color_override("font_color", Color("f5d98e"))
	hit_count.show()
	info.text = "Time: %s" % _recorded_time()
	keyboard_hint.hide()
	buttons.show()
	start_button.hide()
	leave_button.text = "Close [E]"
	_set_button_roles(true)
	leave_button.grab_focus()


func _update_hit_count() -> void:
	hit_count.text = "Wire touches: %d" % hits
	hit_count.add_theme_color_override("font_color", Color("ffc4ab") if touching else Color("f5d98e"))


func _set_button_roles(result: bool) -> void:
	_style_button(start_button, not result)
	_style_button(leave_button, result)
	buttons.move_child(leave_button, 1 if result else 0)


# ---------- Sound ----------
func _play(notes: Array, length: float) -> void:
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
  copper.metallic = 0.6
  copper.roughness = 0.35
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
  ring_material = _flat(Color(1.0, 0.78, 0.2))
  ring_material.metallic = 0.6
  ring_material.roughness = 0.3
  ring = _add_mesh(torus, ring_material, points[0])


func _build_decorations() -> void:
  # Hanging bulbs and a warning card.
  var bulb := _flat(Color(1.0, 0.65, 0.25), 3.0)
  var cord := _flat(Color(0.05, 0.04, 0.03))
  for x in [-0.6, 0.0, 0.6]:
    var wire_mesh := BoxMesh.new()
    wire_mesh.size = Vector3(0.008, 0.8, 0.008)
    _add_mesh(wire_mesh, cord, Vector3(x, 2.65, -0.1))
    var sphere := SphereMesh.new()
    sphere.radius = 0.04
    sphere.height = 0.1
    _add_mesh(sphere, bulb, Vector3(x, 2.2, -0.1))
  var label := Label3D.new()
  label.text = "Try not to touch the wire!"
  label.font_size = 40
  label.pixel_size = 0.0016
  label.modulate = Color(1.0, 0.9, 0.65)
  label.position = Vector3(0.0, 1.68, -0.1)
  add_child(label)


func _build_screen() -> void:
	game_camera = Camera3D.new()
	game_camera.fov = 60.0
	game_camera.near = 0.05
	game_camera.position = Vector3(0.0, 1.52, 0.9)
	game_camera.rotation.x = -atan2(0.21, 0.95)
	add_child(game_camera)

	hud = CanvasLayer.new()
	hud.layer = 20
	hud.visible = false
	add_child(hud)
	var dock := VBoxContainer.new()
	hud.add_child(dock)
	dock.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dock.anchor_left = 0.225
	dock.anchor_right = 0.775
	dock.offset_bottom = -24
	dock.alignment = BoxContainer.ALIGNMENT_END
	dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := PanelContainer.new()
	dock.add_child(panel)
	var panel_style := _panel_style(Color("172132"), Color("7895b7"), 10)
	panel_style.content_margin_left = 22
	panel_style.content_margin_right = 22
	panel_style.content_margin_top = 16
	panel_style.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", panel_style)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	panel.add_child(content)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 16)
	content.add_child(heading)
	var title := _screen_label(heading, 32, Color("fff0cb"))
	title.text = "Flitwick’s Steady Hand Test"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trial_status = _screen_label(heading, 23, Color("b5dcff"))
	hit_count = _screen_label(content, 21, Color("f5d98e"))
	info = _screen_label(content, 22, Color("f7f1de"))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_theme_constant_override("line_spacing", 4)
	keyboard_hint = _screen_label(content, 18, Color("c2d2e2"))
	keyboard_hint.text = "R: restart    •    E or Esc: leave"
	buttons = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 12)
	content.add_child(buttons)
	leave_button = _screen_button(_leave)
	start_button = _screen_button(_start)

	sound = AudioStreamPlayer.new()
	add_child(sound)


func _screen_label(parent: Control, font_size: int, ink: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", ink)
	parent.add_child(label)
	return label


func _panel_style(fill: Color, border: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	return style


func _screen_button(on_pressed: Callable) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(155, 46)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var focus := _panel_style(Color.TRANSPARENT, Color("fff4d4"), 6)
	focus.set_border_width_all(2)
	button.add_theme_stylebox_override("focus", focus)
	button.pressed.connect(on_pressed)
	buttons.add_child(button)
	return button


func _style_button(button: Button, primary: bool) -> void:
	button.add_theme_font_size_override("font_size", 22 if primary else 20)
	var ink := Color("272015") if primary else Color("f7f1de")
	for color_slot in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color", &"font_hover_pressed_color"]:
		button.add_theme_color_override(color_slot, ink)
	var border := Color("f5d98e") if primary else Color("7895b7")
	button.add_theme_stylebox_override("normal", _panel_style(Color("f1d58c") if primary else Color("26354d"), border, 6))
	button.add_theme_stylebox_override("hover", _panel_style(Color("ffe8ae") if primary else Color("3c5272"), border, 6))
	button.add_theme_stylebox_override("pressed", _panel_style(Color("d2b468") if primary else Color("1a273b"), border, 6))
