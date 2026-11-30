@tool
extends Interactable

const SoundFX := preload("res://scripts/audio/sound_fx.gd")

@export var door_title: String = "NEXT CHAMBER":
	set(value):
		door_title = value
		_update_labels()

@export var is_locked: bool = false:
	set(value):
		is_locked = value
		_update_lock_visuals()

@export var locked_instruction: String = ""

@onready var door_pivot: Node3D = get_node_or_null("DoorPivot")
@onready var right_door_pivot: Node3D = get_node_or_null("RightDoorPivot")
@onready var label_south: Label3D = get_node_or_null("LabelSouth")
@onready var label_north: Label3D = get_node_or_null("LabelNorth")

var is_open: bool = false
var door_tween: Tween = null


func _ready() -> void:
	_update_labels()
	_update_lock_visuals()


func _update_labels() -> void:
	if label_south:
		label_south.text = door_title
	if label_north:
		label_north.text = door_title


func _update_lock_visuals() -> void:
	var glow := Color(0.95, 0.25, 0.2) if is_locked else Color(0.95, 0.78, 0.34)
	for pivot: Node3D in [door_pivot, right_door_pivot]:
		if not pivot:
			continue
		var lock_light := pivot.get_node_or_null("DoorLeaf/LockLight") as OmniLight3D
		if lock_light:
			lock_light.light_color = glow
			lock_light.light_energy = 1.2 if is_locked else 0.75
		var lock_plate := pivot.get_node_or_null("DoorLeaf/LockPlate") as MeshInstance3D
		if lock_plate:
			var mat := lock_plate.get_surface_override_material(0)
			if mat is StandardMaterial3D:
				var dup := mat.duplicate() as StandardMaterial3D
				dup.emission = glow
				lock_plate.set_surface_override_material(0, dup)


func get_prompt() -> String:
	if is_locked:
		if not locked_instruction.is_empty():
			return "[LOCKED] " + locked_instruction
		return "[LOCKED] Complete this Chamber's Trial to unlock %s" % door_title
	return "[E] Close Door" if is_open else "[E] Open Door"


func interact(_player: Node3D) -> void:
	if is_locked:
		_rattle_door()
		GameManager.emit_signal(
			"notification_requested",
			"CHAMBER SEALED",
			locked_instruction if not locked_instruction.is_empty() else "Complete the current room's trial to unseal %s." % door_title,
			Color(0.92, 0.36, 0.28)
		)
		return
	toggle_door()


func toggle_door() -> void:
	is_open = not is_open
	var target_deg := 95.0 if is_open else 0.0
	if not Engine.is_editor_hint():
		SoundFX.play_3d(self, &"door_open" if is_open else &"door_close", global_position, -4.5, randf_range(0.95, 1.05), 18.0)
	if door_tween != null and door_tween.is_running():
		door_tween.kill()
	door_tween = create_tween()
	door_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_append_motion(target_deg, 0.75)


func unlock_and_open() -> void:
	var was_locked := is_locked
	is_locked = false
	if was_locked and not Engine.is_editor_hint():
		SoundFX.play_3d(self, &"door_unlock", global_position, -3.5, 1.0, 22.0)
	if not is_open:
		toggle_door()


func _rattle_door() -> void:
	if door_tween != null and door_tween.is_running():
		return
	if not Engine.is_editor_hint():
		SoundFX.play_3d(self, &"door_locked", global_position, -4.5, randf_range(0.95, 1.05), 16.0)
	door_tween = create_tween()
	_append_motion(2.5, 0.06)
	_append_motion(-1.5, 0.06)
	_append_motion(0.0, 0.08)


func _append_motion(angle: float, duration: float) -> void:
	door_tween.tween_property(door_pivot, "rotation_degrees:y", angle, duration)
	if right_door_pivot:
		door_tween.parallel().tween_property(right_door_pivot, "rotation_degrees:y", -angle, duration)
