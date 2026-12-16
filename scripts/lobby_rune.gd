extends Interactable

signal activated

var is_activated := false


func can_interact() -> bool:
	return not is_activated


func get_prompt() -> String:
	return "[E] Awaken the Hall" if can_interact() else ""


func interact(_player: Node3D) -> void:
	activate()


func activate() -> void:
	if is_activated:
		return
	is_activated = true
	activated.emit()
