extends SceneTree

const ENTRY_SCENE := "res://scenes/ui/player_entry.tscn"

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	change_scene_to_file(ENTRY_SCENE)
	await scene_changed
	await process_frame
	var entry = current_scene
	var lobby: Node3D = entry._lobby
	var camera := root.get_camera_3d()
	if not is_instance_valid(lobby) or not is_instance_valid(camera):
		push_error("Welcome did not load the live lobby and camera")
		quit(1)
		return
	var view := camera.global_transform
	_check(camera == lobby.player.camera, "Welcome uses the gameplay camera")
	_check(not lobby.hud.visible and not lobby.player.can_process(), "Welcome disables gameplay input and hides the HUD")

	entry.line_name.clear()
	entry.btn_start.pressed.emit()
	_check(not entry.validation_label.text.is_empty() and not entry._entering, "Blank names keep the welcome screen open")
	entry.line_name.text = "Welcome Tester"
	entry.btn_start.pressed.emit()
	_check(entry._entering and not lobby.player.can_process(), "Gameplay input stays off while the welcome fades")
	await scene_changed
	_check(current_scene == lobby and root.get_camera_3d() == camera, "Entry reuses the same lobby and camera")
	_check(camera.global_transform.is_equal_approx(view), "Camera position and orientation do not jump at handoff")
	_check(lobby.player.can_process() and lobby.hud.visible, "Player controls and HUD resume after the fade")
	_check(root.get_node("CustomizationManager").current_data.student_name == "Welcome Tester", "The submitted name is saved")
	print("Welcome handoff test finished with %d failure(s)." % _failures)
	quit(1 if _failures else 0)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error(message)
