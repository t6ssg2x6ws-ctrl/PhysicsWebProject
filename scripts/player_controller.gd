extends CharacterBody3D

const SoundFX := preload("res://scripts/audio/sound_fx.gd")

@export var walk_speed: float = 4.3
@export var sprint_speed: float = 6.7
@export var jump_velocity: float = 4.4
@export var mouse_sensitivity: float = 0.0022
@export var bob_frequency: float = 2.1
@export var bob_amplitude: float = 0.045
@export_range(-30.0, 30.0) var starting_pitch_degrees: float = 0.0

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var interact_ray: RayCast3D = $Head/Camera3D/InteractRay
@onready var wand_pivot: Node3D = $Head/Camera3D/WandPivot
@onready var lumos_spot: SpotLight3D = $Head/Camera3D/WandPivot/LumosSpot
@onready var lumos_omni: OmniLight3D = $Head/Camera3D/WandPivot/LumosOmni
@onready var wand_tip_mesh: MeshInstance3D = $Head/Camera3D/WandPivot/WandTipMesh

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var bob_time: float = 0.0
var lumos_on: bool = false
var current_interactable: Interactable = null
var shake_intensity: float = 0.0
var shake_timer: float = 0.0
var base_cam_pos: Vector3
var base_wand_pos: Vector3
var _last_step_phase: int = 0
var _was_on_floor: bool = true
var _fall_speed: float = 0.0
var _lumos_ready: bool = false

signal interactable_changed(prompt: String)
signal lumos_toggled(enabled: bool)


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	head.rotation.x = deg_to_rad(starting_pitch_degrees)
	base_cam_pos = camera.position
	base_wand_pos = wand_pivot.position
	_apply_lumos_state(false)
	_lumos_ready = true
	GameManager.camera_shake_requested.connect(_on_camera_shake_requested)


func _on_camera_shake_requested(intensity: float, duration: float) -> void:
	shake_intensity = max(shake_intensity, intensity)
	shake_timer = max(shake_timer, duration)


func _unhandled_input(event: InputEvent) -> void:
	if GameManager.is_modal_open or get_tree().paused:
		return

	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		head.rotate_x(-event.relative.y * mouse_sensitivity)
		head.rotation.x = clamp(head.rotation.x, deg_to_rad(-82.0), deg_to_rad(82.0))

	if event.is_action_pressed("lumos"):
		_apply_lumos_state(not lumos_on)

	if event.is_action_pressed("interact") and current_interactable != null:
		current_interactable.interact(self)
		if GameManager.is_modal_open:
			interactable_changed.emit("")


func _physics_process(delta: float) -> void:
	if GameManager.is_modal_open or get_tree().paused:
		return

	if not is_on_floor():
		velocity.y -= gravity * delta
		_fall_speed = maxf(_fall_speed, -velocity.y)
	elif Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity
		SoundFX.play_ui(self, &"jump", -12.0, randf_range(0.94, 1.06))

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	var target_speed := sprint_speed if Input.is_action_pressed("sprint") else walk_speed

	if direction != Vector3.ZERO:
		var accel := 11.0 if is_on_floor() else 3.5
		velocity.x = move_toward(velocity.x, direction.x * target_speed, accel * delta * target_speed * 0.45)
		velocity.z = move_toward(velocity.z, direction.z * target_speed, accel * delta * target_speed * 0.45)
	else:
		var decel := 14.0 if is_on_floor() else 1.5
		velocity.x = move_toward(velocity.x, 0.0, decel * delta)
		velocity.z = move_toward(velocity.z, 0.0, decel * delta)

	move_and_slide()
	var on_floor_now := is_on_floor()
	if not _was_on_floor and on_floor_now and _fall_speed > 2.2:
		SoundFX.play_ui(self, &"land", clampf(-13.0 + _fall_speed * 0.6, -13.0, -5.0), randf_range(0.92, 1.04))
		_fall_speed = 0.0
	elif on_floor_now:
		_fall_speed = 0.0
	_was_on_floor = on_floor_now
	_update_head_bob_and_shake(delta)
	_update_interact_ray()


func _update_head_bob_and_shake(delta: float) -> void:
	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and horiz_speed > 0.2:
		bob_time += delta * horiz_speed * bob_frequency
		var step_phase := int(floor(bob_time / PI))
		if horiz_speed > 0.8 and step_phase != _last_step_phase:
			_last_step_phase = step_phase
			var sprinting := horiz_speed > walk_speed + 0.6
			var step_key: StringName = [&"step", &"step2", &"step3"].pick_random()
			SoundFX.play_ui(self, step_key, -17.0 if sprinting else -21.0, randf_range(0.92, 1.10))
	else:
		bob_time = 0.0
		_last_step_phase = 0

	var bob_offset := Vector3(
		cos(bob_time * 0.5) * bob_amplitude * 0.5,
		sin(bob_time) * bob_amplitude,
		0.0
	)
	var shake_offset := Vector3.ZERO
	if shake_timer > 0.0:
		shake_timer = max(0.0, shake_timer - delta)
		shake_offset = Vector3(
			randf_range(-1.0, 1.0),
			randf_range(-1.0, 1.0),
			0.0
		) * shake_intensity
		if shake_timer <= 0.0:
			shake_intensity = 0.0

	var speed_factor := clampf(horiz_speed / sprint_speed, 0.0, 1.0)
	camera.position = camera.position.lerp(base_cam_pos + bob_offset * speed_factor + shake_offset, delta * 14.0)
	wand_pivot.position = wand_pivot.position.lerp(
		base_wand_pos + Vector3(bob_offset.x * 0.35, -bob_offset.y * 0.4, 0.0) * speed_factor,
		delta * 10.0
	)


func _update_interact_ray() -> void:
	var found: Interactable = null
	if interact_ray.is_colliding():
		var collider := interact_ray.get_collider()
		if collider is Node:
			found = _find_interactable_ancestor(collider)

	if found != current_interactable:
		current_interactable = found

	if current_interactable != null and current_interactable.can_interact():
		emit_signal("interactable_changed", current_interactable.get_prompt())
	else:
		emit_signal("interactable_changed", "")


func _find_interactable_ancestor(node: Node) -> Interactable:
	var cur := node
	while cur != null:
		if cur is Interactable:
			return cur
		cur = cur.get_parent()
	return null


func _apply_lumos_state(enabled: bool) -> void:
	lumos_on = enabled
	lumos_spot.visible = enabled
	lumos_omni.visible = enabled
	var mat := wand_tip_mesh.get_surface_override_material(0)
	if mat is StandardMaterial3D:
		mat.emission_enabled = enabled
		mat.emission_energy_multiplier = 4.5 if enabled else 0.0
	if _lumos_ready:
		SoundFX.play_ui(self, &"lumos_on" if enabled else &"lumos_off", -8.0 if enabled else -10.0)
	emit_signal("lumos_toggled", lumos_on)
