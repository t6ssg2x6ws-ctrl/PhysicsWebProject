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
	var snape = castle.get_node("RoomMission2_Snape/Station2_SnapeMemory")
	var flitwick = castle.get_node("RoomMission3_Flitwick/Station3_FlitwickMaze")
	var cipher = castle.get_node("RoomMission4_Guess/Station4_GuessSpell")
	var snape_door = castle.get_node("Door2_ToSnape")
	var flitwick_door = castle.get_node("Door3_ToFlitwick")
	var cipher_door = castle.get_node("Door4_ToGuess")
	var sorting_door = castle.get_node("DoorToSorting")
	var tunnel: Node3D = castle.get_node("SortingTunnel")
	var chamber := castle.get_node("SortingChamber")
	var hat = chamber.get_node("HatStation")
	var popup: CanvasLayer = hat.get_node("HouseReveal")
	var return_door = chamber.get_node("ReturnDoor")
	_check(snape_door.is_locked and flitwick_door.is_locked and cipher_door.is_locked and sorting_door.is_locked, "Trial doors start gated")
	hat.interact(player)
	_check(not GameManager.sorting_open, "The Hat stays inactive before Room 4 is accepted")

	GameManager.trigger_room2_lockdown()
	GameManager.request_mission_modal()
	GameManager.accept_mission()
	GameManager.accept_wand_trial_result({"completed": true})
	_check(snape_door.is_open, "The existing Wand Trial handoff opens Snape's door")
	snape.interact(player)
	_press_key(KEY_ESCAPE)
	_check(flitwick_door.is_locked and snape.last_attempt_score == -1, "Leaving Snape's instructions does not count as an attempt")
	snape.interact(player)
	snape.action.pressed.emit()
	await _wait_for_snape_phase(snape, snape.Phase.INPUT)
	for rune: int in snape.sequence:
		_press_key(KEY_1 + rune)
		if snape.cursor < snape.sequence.size():
			await _wait_for_snape_phase(snape, snape.Phase.INPUT)
	await _wait_for_snape_phase(snape, snape.Phase.INPUT)
	for mistake in range(snape.MAX_ATTEMPTS):
		_press_key(KEY_1 + (snape.sequence[0] + 1) % 3)
		if mistake < snape.MAX_ATTEMPTS - 1:
			await _wait_for_snape_phase(snape, snape.Phase.RETRY)
			snape.action.pressed.emit()
			await _wait_for_snape_phase(snape, snape.Phase.INPUT)
	await _wait_for_snape_phase(snape, snape.Phase.LOST)
	_check(snape.last_attempt_score == 150, "Snape records the points earned before losing")
	_check(not flitwick_door.is_locked and flitwick_door.is_open, "Losing Snape's trial opens Flitwick's door")
	var recorded_time: int = snape.last_attempt_elapsed_ms
	_press_key(KEY_ESCAPE)
	snape.interact(player)
	_check(snape.phase == snape.Phase.RECORD and not snape.action.visible, "Reopening the station shows a read-only record")
	_check(snape.dialogue.text == "Score: 150 points\nTime: %s" % snape._recorded_time(), "Snape's record displays the saved score and time")
	snape.action.pressed.emit()
	_press_key(KEY_1)
	_check(snape.phase == snape.Phase.RECORD and recorded_time == snape.last_attempt_elapsed_ms, "The record ignores play inputs and its time stays fixed")
	_press_key(KEY_ESCAPE)
	flitwick.interact(player)
	_check(flitwick.buttons.visible and not flitwick.started, "Flitwick opens instructions and a Begin Trial button")
	flitwick.start_button.pressed.emit()
	_check(flitwick.started and not flitwick.buttons.visible, "Begin Trial gives control to the ring")
	for sample in range(1, flitwick.points.size()):
		flitwick._move_ring(flitwick.points[sample] - flitwick.ring.position)
	_check(flitwick.finished and flitwick.buttons.visible and flitwick.hit_count.text == "Wire touches: 0", "Completing Flitwick's trial shows the touch count and result buttons")
	_check(not cipher_door.is_locked and cipher_door.is_open, "Flitwick's victory opens Room 4")
	flitwick.leave_button.pressed.emit()
	_check(not flitwick.active and player.visible, "Continue restores first-person control")
	var flitwick_time: int = flitwick.last_attempt_elapsed_ms
	flitwick.interact(player)
	_check(flitwick.trial_status.text == "Saved Record" and not flitwick.start_button.visible, "Flitwick shows a read-only record after the player leaves")
	_check(flitwick.hit_count.text == "Wire touches: 0" and flitwick.info.text.begins_with("Time: "), "Flitwick's record displays the saved touch count and time")
	_press_key(KEY_R)
	flitwick.start_button.pressed.emit()
	_check(not flitwick.started and flitwick.last_attempt_elapsed_ms == flitwick_time, "The saved Flitwick attempt cannot be restarted")
	_press_key(KEY_ESCAPE)

	cipher.current_input = str((cipher.secret_number + 1) % 101)
	cipher._submit_guess()
	cipher._btn.pressed.emit()
	_check(sorting_door.is_locked, "Accepting an incorrect result leaves sorting locked")
	cipher.current_input = str(cipher.secret_number)
	cipher._submit_guess()
	_check(sorting_door.is_locked, "Solving the cipher still requires accepting the result")
	cipher._btn.pressed.emit()
	_check(GameManager.sorting_unlocked and sorting_door.is_open, "Continue opens the Sorting Chamber")
	await get_tree().create_timer(0.8).timeout

	player.position = tunnel.to_global(Vector3(0, 0.05, 2.5))
	player.head.rotation.x = 0.0
	var aisle_z: float = chamber.to_global(Vector3(0, 0, -1)).z
	await _walk_until("move_forward", func() -> bool: return player.position.z < aisle_z)
	await get_tree().physics_frame
	_check(player.position.z < aisle_z, "The player can walk through the tunnel and double doors to the Sorting Chamber aisle")
	_check(player.current_interactable == hat and hat.get_prompt() == "[E] Sorting Hat", "The player can aim at the Hat to interact")
	_check(not GameManager.sorting_open, "Approaching the stool does not start sorting automatically")

	var interact := InputEventKey.new()
	interact.physical_keycode = KEY_E
	interact.pressed = true
	get_viewport().push_input(interact)
	_check(GameManager.sorting_open and not popup.visible, "Pressing E starts the Hat's pause")
	await get_tree().create_timer(1.25).timeout
	_check(popup.visible and GameManager.accepted_house == -1, "The house reveal waits for acceptance")
	var banner_lights := chamber.get_node("BannerLights")
	var lit_banners := banner_lights.get_children().filter(func(light: OmniLight3D) -> bool: return light.visible)
	_check(lit_banners.size() == 1, "Exactly one house banner lights up")
	if lit_banners.size() == 1:
		_check(str(lit_banners[0].name) == hat._house_name.text, "The lit banner matches the popup")
	_check(return_door.is_locked, "Seeing the reveal leaves the return door locked")
	hat._accept_button.pressed.emit()
	_check(GameManager.accepted_house >= 0 and not GameManager.is_modal_open and not popup.visible, "Accept House confirms the assignment and restores movement")
	_check(return_door.is_open, "Accept House opens the return door")
	await get_tree().create_timer(0.8).timeout

	player.position = chamber.to_global(Vector3(3.4, 0.05, -2))
	player.rotation.y = 0.0
	await _walk_until("move_right", func() -> bool: return player.position.z > 0.0)
	_check(player.position.distance_to(castle.get_node("LobbyReturn").global_position) < 0.6, "Walking through the open return door delivers the player to the lobby")
	_check(GameManager.accepted_house >= 0, "The assignment remains accepted in the lobby")
	castle.queue_free()
	await get_tree().process_frame
	_check_early_flitwick_exit()

	print("Sorting Chamber checks finished with %d failure(s)." % _failures)
	get_tree().quit(_failures)


func _check_early_flitwick_exit() -> void:
	var castle := MAIN.instantiate()
	add_child(castle)
	GameManager.state = GameManager.MissionState.MISSION_ACTIVE
	var player := castle.get_node("Player") as Node3D
	var flitwick = castle.get_node("RoomMission3_Flitwick/Station3_FlitwickMaze")
	var cipher_door = castle.get_node("Door4_ToGuess")
	flitwick.interact(player)
	_press_key(KEY_ESCAPE)
	_check(flitwick.last_attempt_hits == -1 and cipher_door.is_locked, "Leaving before Begin Trial keeps the attempt available")
	flitwick.interact(player)
	flitwick.start_button.pressed.emit()
	for step in range(4):
		flitwick._move_ring(Vector3(0, 0, -0.02))
	_press_key(KEY_ESCAPE)
	_check(not flitwick.finished and flitwick.last_attempt_hits == 1 and cipher_door.is_open, "Leaving early records the touches and opens the next chamber")
	flitwick.interact(player)
	_check(flitwick.hit_count.text == "Wire touches: 1" and not flitwick.start_button.visible, "An early exit also shows only the Flitwick record")
	_press_key(KEY_ESCAPE)


func _walk_until(action: StringName, reached: Callable) -> void:
	Input.action_press(action)
	for _frame in range(300):
		await get_tree().physics_frame
		if reached.call():
			break
	Input.action_release(action)


func _press_key(physical_keycode: Key) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = physical_keycode
	key.pressed = true
	get_viewport().push_input(key)


func _wait_for_snape_phase(snape: Node, phase: int) -> void:
	var timeout := get_tree().create_timer(7.0)
	while snape.phase != phase and timeout.time_left > 0.0:
		await get_tree().process_frame
	if snape.phase != phase:
		push_error("Snape's trial did not reach phase %d" % phase)
		get_tree().quit(1)
		await tree_exiting


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error(message)
