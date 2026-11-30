extends Interactable

const GrandLobbyPortal := preload("res://scripts/grand_lobby_portal.gd")
const SoundFX := preload("res://scripts/audio/sound_fx.gd")

@export var requires_hall_rune := false
@export var use_grand_portal := false

@onready var door_pivot: Node3D = $DoorPivot
@onready var lock_plate: MeshInstance3D = $DoorPivot/DoorLeaf/LockPlate
@onready var lock_light: OmniLight3D = $DoorPivot/DoorLeaf/LockLight
@onready var spark_particles: CPUParticles3D = $DoorPivot/DoorLeaf/SparkParticles
@onready var repair_particles: CPUParticles3D = $DoorPivot/DoorLeaf/RepairParticles

var is_open: bool = false
var is_broken: bool = false
var door_tween: Tween = null
var _right_hinge: Node3D


func _ready() -> void:
	if use_grand_portal:
		var old_leaf: StaticBody3D = $DoorPivot/DoorLeaf
		old_leaf.position.x = GrandLobbyPortal.HALF_WIDTH - 0.09
		$DoorPivot/DoorLeaf/CollisionShape3D.disabled = true
		for child in old_leaf.get_children():
			if child is MeshInstance3D:
				child.hide()
		lock_plate.show()
		lock_plate.scale.y = 1.45
		for halo: MeshInstance3D in [$DoorPivot/DoorLeaf/LockHaloSouth, $DoorPivot/DoorLeaf/LockHaloNorth]:
			halo.position.z = signf(halo.position.z) * 0.118
			halo.scale *= 0.7
			halo.show()
		var portal := GrandLobbyPortal.new()
		portal.name = "GrandLobbyPortal"
		add_child(portal)
		_right_hinge = portal.build(door_pivot)
	_update_lock_visuals(Color("d41c19") if requires_hall_rune else Color("f2c252"), 0.7)
	var trigger := get_node_or_null("Room2LockTrigger")
	if trigger is Area3D:
		trigger.body_entered.connect(_on_room2_lock_trigger_body_entered)


func get_prompt() -> String:
	if GameManager.state == GameManager.MissionState.EXPLORING_ROOM1 and requires_hall_rune:
		return "[LOCKED] Follow the golden lights to the rune"
	match GameManager.state:
		GameManager.MissionState.EXPLORING_ROOM1, GameManager.MissionState.DOOR_FIXED:
			return "[E] Close Door" if is_open else "[E] Open Door"
		GameManager.MissionState.TRAPPED_IN_ROOM2:
			return "[LOCKED] Read the Trial Guide in the tunnel"
		GameManager.MissionState.MISSION_ACTIVE:
			return "[LOCKED] Complete the 4 Chamber Trials first"
		GameManager.MissionState.PARTS_COLLECTED:
			return "[LOCKED] Visit the Sorting Hat Dais first"
		GameManager.MissionState.SEAL_FORGED:
			return "[E] Cast Reparo — Repair & Unlock Door"
	return ""


func interact(_player: Node3D) -> void:
	match GameManager.state:
		GameManager.MissionState.EXPLORING_ROOM1:
			if requires_hall_rune:
				SoundFX.play_3d(self, &"door_locked", global_position, -6.0, 1.0, 16.0)
			else:
				_toggle_door()
		GameManager.MissionState.DOOR_FIXED:
			_toggle_door()
		GameManager.MissionState.TRAPPED_IN_ROOM2:
			_rattle_locked_door()
			GameManager.emit_signal(
				"notification_requested",
				"WARD LOCK SHATTERED",
				"The entrance is sealed. Read the Trial Guide in the tunnel to continue.",
				Color(0.92, 0.36, 0.28)
			)
		GameManager.MissionState.MISSION_ACTIVE:
			_rattle_locked_door()
			GameManager.emit_signal(
				"notification_requested",
				"CHAMBER DOOR SEALED",
				"Complete all 4 Chamber Trials step by step to unlock the Sorting Hat and open this door.",
				Color(0.92, 0.55, 0.28)
			)
		GameManager.MissionState.PARTS_COLLECTED:
			_rattle_locked_door()
			GameManager.emit_signal(
				"notification_requested",
				"HOUSE SELECTION PENDING",
				"Proceed to the Sorting Hat Dais at the North Altar first.",
				Color(0.95, 0.78, 0.32)
			)
		GameManager.MissionState.SEAL_FORGED:
			_repair_and_open_door()


func open_from_hall_rune() -> void:
	if not requires_hall_rune or GameManager.state != GameManager.MissionState.EXPLORING_ROOM1:
		return
	requires_hall_rune = false
	_update_lock_visuals(Color("f2c252"), 0.7)
	is_open = true
	SoundFX.play_3d(self, &"door_unlock", global_position, -3.0, 1.0, 22.0)
	SoundFX.play_3d(self, &"door_open", global_position, -4.0, 0.92, 22.0)
	_tween_door_angle(95.0, 1.15, Tween.TRANS_CUBIC, Tween.EASE_IN_OUT)


func _toggle_door() -> void:
	is_open = not is_open
	var target_deg := 95.0 if is_open else 0.0
	SoundFX.play_3d(self, &"door_open" if is_open else &"door_close", global_position, -4.0, 1.0, 18.0)
	_tween_door_angle(target_deg, 0.75, Tween.TRANS_CUBIC, Tween.EASE_OUT)


func slam_and_break_lock() -> void:
	if is_broken:
		return
	is_broken = true
	is_open = false
	_tween_door_angle(0.0, 0.2, Tween.TRANS_EXPO, Tween.EASE_IN)
	spark_particles.restart()
	spark_particles.emitting = true
	_update_lock_visuals(Color("d41c19"), 1.0)
	SoundFX.play_3d(self, &"door_slam", global_position, -1.0, 0.95, 24.0)
	GameManager.emit_signal("camera_shake_requested", 0.13, 0.45)
	GameManager.trigger_room2_lockdown()


func _repair_and_open_door() -> void:
	is_broken = false
	repair_particles.restart()
	repair_particles.emitting = true
	_update_lock_visuals(Color(0.35, 0.96, 0.58), 1.6)
	SoundFX.play_3d(self, &"reparo", global_position, -2.0, 1.0, 22.0)
	SoundFX.play_3d(self, &"door_open", global_position, -5.0, 0.96, 20.0)
	GameManager.emit_signal("camera_shake_requested", 0.05, 0.25)
	GameManager.complete_door_repair()
	is_open = true
	_tween_door_angle(95.0, 1.0, Tween.TRANS_CUBIC, Tween.EASE_OUT)


func _rattle_locked_door() -> void:
	if door_tween != null and door_tween.is_running():
		return
	SoundFX.play_3d(self, &"door_locked", global_position, -4.0, 0.95, 16.0)
	spark_particles.restart()
	spark_particles.emitting = true
	door_tween = create_tween()
	_append_door_motion(2.8, 0.06)
	_append_door_motion(-1.5, 0.06)
	_append_door_motion(0.0, 0.08)


func _tween_door_angle(target_deg: float, duration: float, trans: Tween.TransitionType, ease_type: Tween.EaseType) -> void:
	if door_tween != null and door_tween.is_running():
		door_tween.kill()
	door_tween = create_tween()
	door_tween.set_trans(trans).set_ease(ease_type)
	_append_door_motion(target_deg, duration)


func _append_door_motion(target_deg: float, duration: float) -> void:
	door_tween.tween_property(door_pivot, "rotation_degrees:y", target_deg, duration)
	if _right_hinge != null:
		door_tween.parallel().tween_property(_right_hinge, "rotation_degrees:y", -target_deg, duration)


func _update_lock_visuals(glow_color: Color, energy: float) -> void:
	lock_light.light_color = glow_color
	lock_light.light_energy = energy
	var mat := lock_plate.get_surface_override_material(0)
	if mat is StandardMaterial3D:
		mat.emission_enabled = true
		mat.emission = glow_color
		mat.emission_energy_multiplier = 2.2 if energy > 1.0 else 0.9


func _on_room2_lock_trigger_body_entered(body: Node3D) -> void:
	if body.is_in_group("player") and GameManager.state == GameManager.MissionState.EXPLORING_ROOM1:
		slam_and_break_lock()
