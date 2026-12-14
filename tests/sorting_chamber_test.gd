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
	GameManager.accept_wand_trial_result({"completed": true, "performance_score": 30.0})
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
	_check(snape.last_attempt_score == 5, "Snape records the points earned before losing")
	_check(not flitwick_door.is_locked and flitwick_door.is_open, "Losing Snape's trial opens Flitwick's door")
	_press_key(KEY_ESCAPE)
	snape.interact(player)
	_check(snape.phase == snape.Phase.LOST and snape.last_attempt_score == 5 and not snape.action.visible, "A lost memory trial reopens as a locked record")
	_press_key(KEY_ESCAPE)

	flitwick.interact(player)
	flitwick._begin_trial()
	var away_from_start: Vector3 = (flitwick.points[0] - flitwick.points[1]).normalized()
	for contact in range(5):
		for step in range(3):
			flitwick._move_ring(away_from_start * 0.02)
		for step in range(3):
			flitwick._move_ring(flitwick.points[0] - flitwick.ring.position)
	_check(flitwick.hits == 5 and flitwick.trial_state == flitwick.TrialState.PLAYING, "Each continuous scrape counts once and a fifth contact does not end the trial")
	_check(cipher_door.is_locked and flitwick.get_best_result().is_empty(), "Flitwick saves the score and opens Room 4 only at the goal")
	for sample in range(1, flitwick.points.size()):
		flitwick._move_ring(flitwick.points[sample] - flitwick.ring.position)
	_check(flitwick.trial_won and flitwick.get_best_result().get("score") == 60, "Finishing with five contacts saves 60 points")
	_check(not cipher_door.is_locked and cipher_door.is_open, "Finishing Flitwick's course opens Room 4")
	flitwick._continue_after_win()

	cipher.secret_number = 75
	for guess in [50, 76, 55, 72, 60, 65, 70]:
		cipher.current_input = str(guess)
		cipher._submit_guess()
		if cipher.tries_left > 0:
			cipher._btn.pressed.emit()
			_check(sorting_door.is_locked and cipher.final_score < 0, "A wrong guess with tries left does not finalize the cipher")
	_check(cipher.final_score == 45 and sorting_door.is_locked, "An earlier one-away guess gives 45 after the seventh miss")
	cipher._btn.pressed.emit()
	cipher._start_new_game()
	_check(cipher.tries_left == 0 and cipher.final_score == 45, "The finalized Cipher cannot reset in the same run")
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
	_check(hat._assigned_house == GameManager.TrialHouse.RAVENCLAW, "The highest trial result automatically selects Ravenclaw")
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
	_check(popup._front.visible and not popup._back.visible, "The recorded scores appear first")
	popup._read_more.pressed.emit()
	await get_tree().create_timer(0.45).timeout
	_check(not popup._front.visible and popup._back.visible, "Why was I chosen flips to the house description")
	popup._back_button.pressed.emit()
	await get_tree().create_timer(0.45).timeout
	_check(popup._front.visible and not popup._back.visible, "Back to results flips to the scores")
	var finish_position := player.global_position
	popup._front_accept.pressed.emit()
	await get_tree().process_frame
	_check(GameManager.accepted_house >= 0 and not popup.visible, "Accept House confirms the house assignment")
	_check(return_door.is_locked and not return_door.is_open, "Completion leaves the former lobby return sealed")
	_check(GameManager.mission_completed and GameManager.namecard_open and GameManager.is_modal_open, "Accept House opens the certificate first")
	_press_key(KEY_ESCAPE)
	_check(not castle.hud.pause_overlay.visible and GameManager.namecard_open, "The completion menu waits for Finish")

	var overlay := castle.get_node("NamecardOverlay")
	var namecard = overlay.get_active_screen()
	var expected_house := GameManager.get_accepted_house_name()
	_check(namecard != null and namecard.name == "HogwartsNamecard", "The certificate is the first screen after accepting the house")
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
			_check(namecard.btn_results.visible and namecard.btn_results.text == "Finish", "The certificate has a Finish button")
			namecard.btn_results.pressed.emit()
			await get_tree().process_frame
	_check(not GameManager.namecard_open and castle.hud.visible and get_tree().paused, "Finish opens the completion menu without requiring email")
	_check(castle.hud.pause_title.text == "MISSION COMPLETE" and castle.hud.pause_overlay.visible, "The completion menu appears after Finish")
	_check(castle.hud.namecard_button.visible and castle.hud.restart_button.visible and not castle.hud.restart_button.disabled, "View Student Card and Restart are available")
	_check(not castle.hud.resume_button.visible and not castle.hud.skip_mission_button.visible, "The completion menu has no Resume or Skip action")
	_press_key(KEY_ESCAPE)
	_check(get_tree().paused and castle.hud.pause_overlay.visible, "Escape cannot resume a completed run")
	castle.hud.namecard_button.pressed.emit()
	namecard = overlay.get_active_screen()
	_check(namecard != null and namecard.selected_house == expected_house and get_tree().paused, "View Student Card reopens the same certificate")
	if namecard != null:
		namecard.btn_results.pressed.emit()
		await get_tree().process_frame
	_check(castle.hud.visible and castle.hud.pause_overlay.visible, "Finish returns to the completion menu when viewing the card again")
	_check(player.global_position.is_equal_approx(finish_position), "The player remains in the Sorting Chamber")
	_check(GameManager.get_accepted_house_name() == expected_house, "The assignment is preserved when the card closes")

	# Keep this test runner alive while the real scene transition executes.
	get_tree().current_scene = null
	castle.hud.restart_button.pressed.emit()
	await get_tree().scene_changed
	var player_entry = get_tree().current_scene
	_check(player_entry.restart_mode and player_entry.line_name.text.is_empty(), "Restart asks for a fresh player name")
	_check(not player_entry.btn_skip.visible and not get_tree().paused, "Restart shows the name prompt and requires a full run")
	player_entry.btn_start.pressed.emit()
	_check(not player_entry.validation_label.text.is_empty(), "A blank name cannot start the run")
	player_entry.line_name.text = "New Student"
	player_entry.btn_start.pressed.emit()
	await get_tree().scene_changed
	var new_castle := get_tree().current_scene
	_check(new_castle.scene_file_path == MAIN.resource_path and not GameManager.mission_completed and GameManager.accepted_house < 0, "Submitting the name starts a fresh castle run")
	_check(CustomizationManager.current_data.student_name == "New Student", "The new run uses the submitted name")

	var fresh_cipher = new_castle.get_node("RoomMission4_Guess/Station4_GuessSpell")
	fresh_cipher.secret_number = 75
	for guess in [50, 40, 74, 76, 76, 76, 75]:
		fresh_cipher.current_input = str(guess)
		fresh_cipher._submit_guess()
		fresh_cipher._btn.pressed.emit()
	_check(fresh_cipher.solved and fresh_cipher.final_score == 70, "A seventh-guess solve uses clue penalties instead of near-miss marks")

	castle.free()
	new_castle.free()
	var skip_castle := MAIN.instantiate()
	add_child(skip_castle)
	await get_tree().process_frame
	skip_castle.hud._set_paused(true)
	_check(skip_castle.hud.skip_mission_button.visible, "Pause menu shows Skip Mission before sorting")
	skip_castle.hud.skip_mission_button.pressed.emit()
	var skip_player: CharacterBody3D = skip_castle.get_node("Player")
	var skip_hat = skip_castle.get_node("SortingChamber/HatStation")
	# The raycast can still report the pre-teleport hit until physics advances.
	for frame in range(12):
		if skip_player.current_interactable == skip_hat:
			break
		await get_tree().physics_frame
	_check(GameManager.sorting_unlocked and not get_tree().paused, "Skip Mission unlocks sorting and unpauses")
	_check(skip_castle.get_node("DoorToSorting").is_open and skip_player.current_interactable == skip_hat, "Skip Mission opens doors and aims player at the Sorting Hat")

	GameManager.record_trial_score(GameManager.TrialHouse.GRYFFINDOR, 80)
	GameManager.record_trial_score(GameManager.TrialHouse.SLYTHERIN, 80)
	_check(GameManager.get_leading_houses() == [0, 1], "Two leaders are eligible")
	GameManager.record_trial_score(GameManager.TrialHouse.RAVENCLAW, 80)
	_check(GameManager.get_leading_houses() == [0, 1, 2], "Three leaders are eligible")
	GameManager.record_trial_score(GameManager.TrialHouse.HUFFLEPUFF, 80)
	skip_hat.interact(skip_player)
	var choices = skip_hat.get_node("HouseReveal/Dimmer/Center/Scroll/Pages").get_child(0).get_child(5)
	var options := choices.get_child(0) as OptionButton
	var confirm := choices.get_child(1) as Button
	_check(options.item_count == 5 and confirm.disabled, "A four-way tie offers every house and waits for a choice")
	options.select(3)
	options.item_selected.emit(3)
	confirm.pressed.emit()
	_check(skip_hat._assigned_house == GameManager.TrialHouse.RAVENCLAW, "Confirming a tie choice starts the selected house reveal")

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
