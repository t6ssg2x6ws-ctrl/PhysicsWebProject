extends Node

const MAIN := preload("res://scenes/main.tscn")

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var castle := MAIN.instantiate()
	add_child(castle)
	await get_tree().process_frame
	await get_tree().process_frame

	var player: CharacterBody3D = castle.get_node("Player")
	var room3 := castle.get_node("RoomMission3_Flitwick")
	var details := room3.get_node_or_null("FlitwickChamberDetails")
	var station = room3.get_node("Station3_FlitwickMaze")
	var door4 = castle.get_node("Door4_ToGuess")

	_check(details != null, "Room 3 builds FlitwickChamberDetails")
	_check(not room3.has_node("OverheadCopperArch"), "Old collisionless OverheadCopperArch is removed")
	for expected in [
		"CharmsCredenza",
		"FlitwickPodium",
		"RavenclawSettle",
		"BookshelfSE",
		"CharmsDeskWest",
		"WestWingback",
		"WestSideTable",
		"CharmsDeskEast",
		"CharmsCurioCabinet",
		"CelestialMotes",
	]:
		_check(details != null and details.has_node(expected), "Room 3 contains %s" % expected)

	# Unlock mission so Game 3 can be started
	GameManager.trigger_room2_lockdown()
	GameManager.request_mission_modal()
	GameManager.accept_mission()

	_check(station.get_prompt() == "[E] Play Flitwick's Steady Hand Test", "Prompt matches expected start prompt")
	_check(door4.is_locked and not door4.is_open, "Door 4 starts locked before Game 3 completion")

	station.interact(player)
	_check(station.active and station.trial_state == station.TrialState.READY, "Interacting opens start briefing screen")
	_check(station._start_overlay.visible and not station._play_root.visible and not station._finish_overlay.visible, "Only start overlay is visible in READY")
	_check(Input.get_mouse_mode() == Input.MOUSE_MODE_VISIBLE, "Cursor is visible on start screen")

	station._start_button.pressed.emit()
	_check(station.trial_state == station.TrialState.PLAYING, "Begin Trial switches to PLAYING")
	_check(station._play_root.visible and not station._start_overlay.visible, "Playing HUD becomes visible")
	_check(Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED, "Mouse is captured while guiding the ring")

	# Verify depth alignment feedback updates at a Z-crest where dz/dt == 0 (t = 0.05 -> index 30)
	station.progress = 30
	station.ring.position = station.points[30]
	station._move_ring(Vector3(0.0, 0.0, 0.018))
	_check(station._depth_status.text.contains("Push Forward"), "Near drift shows Push Forward (W)")
	station._reset_ring(false)
	_check(station._depth_status.text.contains("Aligned"), "Reset restores centered depth alignment")

	# Complete the course cleanly with 0 contacts
	station.progress = station.SAMPLES - 5
	station.ring.position = station.points[station.SAMPLES - 5]
	station._move_ring(Vector3(0.01, -0.008, 0.0))
	_check(station.trial_won and station.trial_state == station.TrialState.COMPLETED, "Reaching goal post completes the trial")
	_check(not door4.is_locked and door4.is_open, "Completing Game 3 unlocks and opens Door 4")
	await get_tree().create_timer(0.75).timeout
	_check(station._finish_overlay.visible and not station._play_root.visible, "Completion card appears after celebratory beat")
	_check(Input.get_mouse_mode() == Input.MOUSE_MODE_VISIBLE, "Cursor becomes visible on completion card")
	_check(station._final_contacts.text == "0", "Completion card shows zero contacts")
	_check(station._final_grade.text.begins_with("O · Outstanding"), "Clean run earns O · Outstanding")

	station._continue_button.pressed.emit()
	_check(not station.active and not GameManager.trial_overlay_open, "Continue closes Game 3 overlay")
	_check(station.get_prompt() == "[E] View Steady Hand Record", "Completed station advertises record")

	station.interact(player)
	_check(station.active and station._finish_overlay.visible and station._result_heading.text == "Steady Hand Record", "Reopening shows Trial Record")
	station._practice_button.pressed.emit()
	_check(station.trial_state == station.TrialState.PLAYING and not door4.is_locked, "Practice Again restarts run while keeping Door 4 unlocked")

	print("Steady Hand checks finished with %d failure(s)." % _failures)
	get_tree().quit(0 if _failures == 0 else 1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error(message)
