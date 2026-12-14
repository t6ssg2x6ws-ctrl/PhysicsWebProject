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
	if DisplayServer.get_name() != "headless":
		_check(Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED, "Mouse is captured while guiding the ring")

	# Check depth feedback at the crest nearest the camera.
	var crest := 0
	for sample in range(1, station.points.size()):
		if station.points[sample].z > station.points[crest].z:
			crest = sample
	station.progress = crest
	station.ring.position = station.points[crest]
	station._move_ring(Vector3(0.0, 0.0, 0.018))
	_check(station._depth_status.text.contains("Push Forward"), "Near drift shows Push Forward (W)")
	station._reset_ring(false)
	_check(station._depth_status.text.contains("Aligned"), "Reset restores centered depth alignment")

	# Complete the course cleanly with 0 contacts
	for sample in range(1, station.points.size()):
		station._move_ring(station.points[sample] - station.ring.position)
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
	station._begin_trial()
	_check(station.trial_state == station.TrialState.COMPLETED and not door4.is_locked, "A finalized trial cannot be restarted")
	_check(station.get_best_result().score == 100, "A flawless run earns 100")
	_check(station._compute_score_and_grade(5).score == 60, "Finishing after five contacts earns 60")
	_check(station._compute_score_and_grade(13).score == 1, "Many contacts still earn the one-point minimum")
	station._leave()

	print("Steady Hand checks finished with %d failure(s)." % _failures)
	get_tree().quit(0 if _failures == 0 else 1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error(message)
