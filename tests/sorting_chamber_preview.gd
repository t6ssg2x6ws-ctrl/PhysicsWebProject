extends Node

const CASTLE := preload("res://scenes/main.tscn")


func _ready() -> void:
	_open_preview.call_deferred()


func _open_preview() -> void:
	var castle := CASTLE.instantiate()
	add_child(castle)
	var player = castle.get_node("Player")
	var chamber := castle.get_node("SortingChamber") as Node3D
	player.global_position = chamber.to_global(Vector3(0, 0.05, 3.38))
	player.head.rotation.x = 0.0
	player.reset_physics_interpolation()
	GameManager.state = GameManager.MissionState.MISSION_ACTIVE
	GameManager.state_changed.emit(GameManager.state)
	GameManager.unlock_sorting()
