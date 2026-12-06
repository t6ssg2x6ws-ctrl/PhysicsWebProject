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
	var popup = hat.get_node("HouseReveal")
	var captions: CanvasLayer = hat.get_node("Captions")
	var dialogue: Label = captions.get_node("Panel/Lines/Dialogue")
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
	_press_key(KEY_ESCAPE)
	snape.interact(player)
	_check(snape.dialogue.text.contains("Last attempt: 150 points"), "Reopening the trial shows the recorded score")
	snape.action.pressed.emit()
	await _wait_for_snape_phase(snape, snape.Phase.INPUT)
	_press_key(KEY_1 + (snape.sequence[0] + 1) % 3)
	_press_key(KEY_ESCAPE)
	_check(snape.last_attempt_score == 0 and flitwick_door.is_open, "Leaving after a guess records zero points and keeps the door open")
	flitwick.trial_completed.emit(3, 0)
	_check(not cipher_door.is_locked and cipher_door.is_open, "Flitwick's victory opens Room 4")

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
	_check(GameManager.sorting_open and not popup.visible, "Pressing E starts sorting before showing the result")
	var announced_house: String = GameManager.HOUSE_NAMES[hat._assigned_house]
	var voice: AudioStream = hat._voice_player.stream
	var wait_seconds: float = voice.get_length() / hat._voice_player.pitch_scale if voice else 1.2
	var reveal_timeout := get_tree().create_timer(wait_seconds + 2.0)
	var saw_announcement := false
	while not popup.visible and reveal_timeout.time_left > 0.0:
		if captions.visible and dialogue.text.contains(announced_house):
			saw_announcement = true
		await get_tree().process_frame
	_check(saw_announcement, "The voice caption names the assigned house before the popup")
	_check(not captions.visible, "The voice caption clears when the result appears")
	_check(popup.visible and GameManager.accepted_house == -1, "The house reveal waits for acceptance")
	var banner_lights := chamber.get_node("BannerLights")
	var lit_banners := banner_lights.get_children().filter(func(light: OmniLight3D) -> bool: return light.visible)
	_check(lit_banners.size() == 1, "Exactly one house banner lights up")
	if lit_banners.size() == 1:
		_check(str(lit_banners[0].name) == popup._house_name.text, "The lit banner matches the popup")
	_check(return_door.is_locked, "Seeing the reveal leaves the return door locked")
	_check(popup._front.visible and not popup._back.visible, "The sample scores appear first")
	popup._read_more.pressed.emit()
	await get_tree().create_timer(0.45).timeout
	_check(not popup._front.visible and popup._back.visible, "Why was I chosen flips to the house description")
	popup._back_button.pressed.emit()
	await get_tree().create_timer(0.45).timeout
	_check(popup._front.visible and not popup._back.visible, "Back to results flips to the scores")
	popup._front_accept.pressed.emit()
	await get_tree().process_frame
	_check(GameManager.accepted_house >= 0 and not popup.visible, "Accept House confirms the house assignment")
	_check(return_door.is_open, "Accept House unlocks the return door")
	_check(GameManager.mission_completed and GameManager.namecard_open and GameManager.is_modal_open, "Accept House completes the mission and opens the Hogwarts Namecard directly")

	var overlay := castle.get_node("NamecardOverlay")
	var namecard = overlay.get_active_screen()
	var expected_house := GameManager.get_accepted_house_name()
	_check(namecard != null and namecard.name == "HogwartsNamecard", "HogwartsNamecard opens directly on Accept House without walking through the door")
	if namecard != null:
		_check(namecard.house_locked and namecard.selected_house == expected_house, "Namecard pre-fills and locks the Sorting Hat's house")
		_check(not namecard.house_grid.visible, "Namecard hides manual selection after sorting")
		_check(namecard.artwork.texture.resource_path.ends_with("/wizard_id/%s.png" % expected_house.to_lower()), "Namecard displays the chosen house artwork")
		namecard.btn_back.pressed.emit()
		await get_tree().process_frame
		var customizer = overlay.get_active_screen()
		_check(customizer != null and customizer.name == "CustomizationScreen", "Edit Character opens the character customizer")
		if customizer != null:
			customizer.btn_done.pressed.emit()
			await get_tree().process_frame
		namecard = overlay.get_active_screen()
		_check(namecard != null and namecard.name == "HogwartsNamecard" and namecard.selected_house == expected_house, "Done returns to HogwartsNamecard with house preserved")
		if namecard != null:
			namecard.btn_enter.pressed.emit()
			await get_tree().process_frame
	_check(not GameManager.namecard_open and not GameManager.is_modal_open and castle.hud.visible, "Enter Hogwarts returns to the castle lobby with HUD restored")
	_check(player.position.distance_to(castle.get_node("LobbyReturn").global_position) < 0.6, "Enter Hogwarts places the player in the lobby")
	_check(GameManager.accepted_house >= 0, "The assignment remains accepted in the lobby")

	castle.free()
	var skip_castle := MAIN.instantiate()
	add_child(skip_castle)
	await get_tree().process_frame
	skip_castle.hud._set_paused(true)
	_check(skip_castle.hud.skip_mission_button.visible, "Pause menu shows Skip Mission before sorting")
	skip_castle.hud.skip_mission_button.pressed.emit()
	await get_tree().physics_frame
	await get_tree().process_frame
	var skip_player: CharacterBody3D = skip_castle.get_node("Player")
	var skip_hat = skip_castle.get_node("SortingChamber/HatStation")
	_check(GameManager.sorting_unlocked and not get_tree().paused, "Skip Mission unlocks sorting and unpauses")
	_check(skip_castle.get_node("DoorToSorting").is_open and skip_player.current_interactable == skip_hat, "Skip Mission opens doors and aims player at the Sorting Hat")

	print("Sorting Chamber checks finished with %d failure(s)." % _failures)
	get_tree().quit(_failures)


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
