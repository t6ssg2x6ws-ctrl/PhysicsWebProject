extends Node

const MainScene := preload("res://scenes/main.tscn")
const Trial := preload("res://scripts/triple_wand_trial.gd")
const Score := preload("res://scripts/triple_wand_score.gd")
const Clues := preload("res://scripts/triple_wand_clues.gd")

var _failures := 0
var _completed := 0
var _accepted := 0


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	var main := MainScene.instantiate()
	add_child(main)
	var trial := main.get_node("RoomMission1_Dumbledore/Station1_WandTrial") as Trial
	var common_room = trial.get_parent()
	var targets := trial.get_voltage_targets()
	var clues := trial.get_voltage_clues()
	_check(targets.size() == 3, "the first attempt has three voltage targets on room load")
	_check_voltage_clues(common_room, targets)
	for operation in Clues.Operation.values():
		for target in range(5, 46):
			_check(is_equal_approx(_solve_clue(Clues.format_calculation(target, operation)), target / 10.0), "every arithmetic operator produces the correct voltage across the target range")
	var player := main.get_node("Player") as CharacterBody3D
	var castle_hud = main.get_node("HUD")
	var player_camera := player.get_node("Head/Camera3D") as Camera3D
	_check(get_viewport().get_camera_3d() == player_camera, "the first-person camera owns the view at startup")
	_check(not common_room.revealed and not common_room.hearth_light.visible, "the room starts with the hearth unlit")
	_check(common_room.has_node("CommonRoomFurnishings/ScarletSettle") and common_room.has_node("CommonRoomFurnishings/LionfrontCabinet"), "both new pieces of common-room furniture are installed")
	_check(not common_room.has_node("BookshelfNW") and not common_room.has_node("BookshelfNE"), "both original Game 1 bookshelves are removed")
	_check(not trial.console_downlight.visible, "the console light is off during exploration")
	_check(trial.console_downlight.light_cull_mask == 2 and trial.console_downlight.light_volumetric_fog_energy == 0.0, "the downlight targets the console layer without lighting room fog")
	for i in range(1, 4):
		var dial := trial.get_node("Knob%d" % i) as MeshInstance3D
		_check(dial.get_layer_mask_value(2), "each knob receives the console-only light")
	_check(castle_hud.control_rows.get_child_count() == 7, "the exploration guide separates the seven controls")
	_check(castle_hud.controls_panel.visible and castle_hud.controls_intro_timer.wait_time == 10.0, "the controls guide opens with a ten-second introduction")
	castle_hud.controls_intro_timer.start(0.03)
	await castle_hud.controls_intro_timer.timeout
	_check(not castle_hud.controls_panel.visible and castle_hud.controls_toggle.visible, "the intro timeout hides the guide and leaves the controls sign")
	var controls_key := InputEventKey.new()
	controls_key.physical_keycode = KEY_H
	controls_key.pressed = true
	get_viewport().push_input(controls_key)
	_check(castle_hud.controls_panel.visible and castle_hud.controls_intro_timer.is_stopped(), "H reopens the guide without another countdown")
	castle_hud.controls_toggle.pressed.emit()
	_check(not castle_hud.controls_panel.visible, "the controls sign can close the reopened guide")
	for fixture in common_room._fixtures:
		_check(not fixture.visible, "the room starts with each main fixture unlit")
	var lumos := InputEventAction.new()
	lumos.action = "lumos"
	lumos.pressed = true
	get_viewport().push_input(lumos)
	_check(player.get_node("Head/Camera3D/WandPivot/LumosSpot").visible, "the F action turns on Lumos during exploration")
	_check(castle_hud._lumos_state_pill.text == "ON", "the guide shows Lumos is on")
	get_viewport().push_input(lumos)
	_check(castle_hud._lumos_state_pill.text == "OFF", "the guide shows Lumos is off")
	trial.trial_completed.connect(func(_result: Dictionary): _completed += 1)
	GameManager.wand_trial_result_accepted.connect(func(_result: Dictionary): _accepted += 1)

	var gate = main.get_node("DoorToDumbledore")
	var guide := main.get_node("BriefingTunnel/TrialGuide") as Interactable
	var spawn := player.global_position
	_check(not castle_hud.objective_panel.visible, "the objective scroll is hidden at the entrance")
	var lobby := main.get_node("RoomAntechamber")
	var rune := lobby.get_node("LobbyRune") as Interactable
	var entrance = main.get_node("EnchantedDoor")
	var approach := Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 1.4))
	var forward := Vector3(0, 0, -2.15)
	var rune_trail := lobby.get_node("RunePath") as MultiMeshInstance3D
	_check(rune_trail.visible and rune_trail.multimesh.instance_count > 30, "golden motes mark the initial route")
	_check(player.test_move(approach, forward), "the closed double doors block the lobby opening")
	entrance.interact(player)
	_check(not entrance.is_open, "the serpent door starts sealed by the lobby rune")
	_check(entrance.lock_plate.visible and entrance.lock_light.light_color.r > entrance.lock_light.light_color.g * 3.0, "the sealed wooden entrance has a visible red lock")
	var rune_target: Vector3 = rune.get_node("Rune").global_position
	player.rotate_y(atan2(player.global_position.x - rune_target.x, player.global_position.z - rune_target.z))
	var head := player.get_node("Head") as Node3D
	head.look_at(rune_target)
	await get_tree().physics_frame
	var ray := player_camera.get_node("InteractRay") as RayCast3D
	ray.force_raycast_update()
	player._update_interact_ray()
	_check(player.current_interactable == rune and rune.get_prompt() == "[E] Awaken the Hall", "the player can target the rune from spawn")
	var activate := InputEventAction.new()
	activate.action = "interact"
	activate.pressed = true
	get_viewport().push_input(activate)
	player.rotation = Vector3.ZERO
	head.rotation = Vector3.ZERO
	_check(not rune.can_interact() and not rune_trail.visible and lobby.get_node("DoorPath").visible, "E switches the lights from the rune route to the door route")
	await get_tree().create_timer(3.8).timeout
	_check(entrance.is_open and not entrance.requires_hall_rune, "the candle and banner sequence opens the serpent door")
	_check(entrance.get_node("RightDoorPivot").rotation_degrees.y < -90.0 and not player.test_move(approach, forward), "both leaves swing clear of the passage")
	_check(lobby.get_node("Candle1/FlameMesh").visible and lobby.get_node("Candle4/FlameMesh").visible, "the floating candles stay lit")
	player.global_position = Vector3(0, 0.05, -2.55)
	await get_tree().create_timer(0.2).timeout
	_check(castle_hud.toast_panel.visible and castle_hud.toast_title.text == "THE DOOR IS SEALED", "lockdown presents the sealed-door warning")
	_check(castle_hud.toast_title.get_theme_font_size("font_size") > castle_hud.toast_action.get_theme_font_size("font_size") and castle_hud.toast_action.get_theme_font_size("font_size") > castle_hud.toast_body.get_theme_font_size("font_size"), "the warning headline, action, and supporting text have descending sizes")
	_check(not castle_hud.objective_panel.visible or castle_hud.toast_panel.get_rect().position.x >= castle_hud.objective_panel.get_rect().end.x + castle_hud.NOTICE_GAP - 1.0, "the warning and objective scrolls never crowd each other")
	trial.interact(player)
	_check(not GameManager.wand_trial_open, "locked chamber requires the lectern")
	gate.interact(player)
	_check(gate.is_locked and not gate.is_open, "the tunnel gate blocks Room 1 before acceptance")
	var gate_leaf := gate.get_node("DoorPivot/DoorLeaf") as Node3D
	_check(not gate_leaf.get_node("WoodSlab").visible and gate_leaf.has_node("Steelwork/Bar7"), "the briefing gate shows steel bars and open gaps")
	player.global_position = Vector3(0, 0.05, -5.8)
	main._physics_process(0.0)
	_check(not castle_hud.lumos_reminder.visible, "the hat waits until the mission is accepted")
	_check(player.test_move(player.global_transform, Vector3(0, 0, -2)), "the closed gate physically blocks the passage")
	guide.interact(player)
	var briefing := castle_hud.get_node("Root/MissionModal/Panel/Margin/VBox/TrialList") as VBoxContainer
	_check(castle_hud.mission_modal.visible and briefing.get_child_count() == 4, "the briefing renders one row per trial")
	for card in briefing.get_children():
		_check(card.get_child(0).get_child_count() == 2, "briefing rows contain only number and game name")
	_check(castle_hud.toast_title.get_theme_font("font") == trial._hud._elapsed.get_theme_font("font"), "the castle and trial share the same UI font")
	var mission_panel := castle_hud.mission_modal.get_node("Panel") as PanelContainer
	var start_panel := trial._hud._start.get_child(0) as PanelContainer
	_check(mission_panel.get_theme_stylebox("panel") == start_panel.get_theme_stylebox("panel"), "the mission and trial use the same scroll frame")
	GameManager.close_mission_modal()
	_check(gate.is_locked and not castle_hud.objective_panel.visible, "closing the guide leaves the gate locked and the objective hidden")
	guide.interact(player)
	var accept_button := castle_hud.mission_modal.get_node("Panel/Margin/VBox/Buttons/AcceptButton") as Button
	_check(accept_button.text == "Accept Mission [E]", "the mission button shows the E shortcut")
	get_viewport().push_input(activate)
	_check(not castle_hud.objective_panel.visible, "accepting the mission in the tunnel keeps the objective hidden")
	main._physics_process(0.0)
	_check(castle_hud.lumos_reminder.visible, "the hat reminds the player near the tunnel exit with Lumos off")
	var tunnel_hat = main.get_node("BriefingTunnel/SortingHat")
	var hat_model := tunnel_hat.get_node("Head/Model") as Node3D
	var crown := hat_model.get_node("Crown") as MeshInstance3D
	var rest_scale := hat_model.scale
	_check(crown.mesh.get_surface_count() == 2 and hat_model.has_node("Brim"), "the Blender crown and brim are in the tunnel")
	var rest_head: Vector3 = tunnel_hat.head.rotation
	var mouth_shape := crown.find_blend_shape_by_name(&"Mouth_Open")
	_check(mouth_shape >= 0, "the Blender mouth shape is available")
	_check(castle_hud.lumos_reminder_text.visible_characters == 0, "the reminder starts with a text reveal")
	tunnel_hat._process(0.05)
	_check(tunnel_hat.head.rotation != rest_head and crown.get_blend_shape_value(mouth_shape) > 0.0, "the 3D head and mouth move during the reveal")
	_check(hat_model.scale == rest_scale, "speech keeps the hat scale fixed")
	castle_hud._lumos_text_tween.custom_step(3.0)
	_check(is_equal_approx(castle_hud.lumos_reminder_text.visible_ratio, 1.0), "the whole reminder stays readable after the reveal")
	tunnel_hat._process(0.25)
	_check(tunnel_hat.head.rotation == rest_head and is_zero_approx(crown.get_blend_shape_value(mouth_shape)), "the hat eases back to rest once the line is complete")
	var hover_height: float = tunnel_hat.position.y
	tunnel_hat._process(0.4)
	_check(not is_equal_approx(tunnel_hat.position.y, hover_height), "the hat keeps hovering after it finishes speaking")
	get_viewport().push_input(lumos)
	main._physics_process(0.0)
	_check(not castle_hud.lumos_reminder.visible, "turning on Lumos dismisses the reminder")
	get_viewport().push_input(lumos)
	_check(not gate.is_locked and gate.is_open, "accepting the guide opens the tunnel gate")
	_check(castle_hud.toast_title.text == "Mission Accepted" and castle_hud.toast_steps.visible and castle_hud.toast_steps.get_child_count() == 3, "accepting the mission reveals three separate steps")
	_check(not castle_hud.objective_panel.visible or castle_hud.toast_panel.get_rect().position.x >= castle_hud.objective_panel.get_rect().end.x + castle_hud.NOTICE_GAP - 1.0, "the accepted notice and objective scrolls keep a visible gap")
	await get_tree().create_timer(0.9).timeout
	_check(not player.test_move(player.global_transform, Vector3(0, 0, -2)), "the open gate leaves the passage clear")
	castle_hud._hide_notice()
	_check(not castle_hud.objective_panel.visible, "dismissing the notice in the tunnel keeps the objective hidden")
	player.global_position = gate.global_position + Vector3(0, 0.05, -0.5)
	main._update_current_chamber()
	_check(castle_hud.objective_panel.visible, "the objective scroll appears when the player crosses into Room 1")
	var chambers := ["RoomMission1_Dumbledore", "RoomMission2_Snape", "RoomMission3_Flitwick", "RoomMission4_Guess"]
	for i in range(chambers.size()):
		var room := main.get_node(chambers[i]) as Node3D
		player.global_position = room.global_position
		main._update_current_chamber()
		_check(castle_hud.objective_panel.visible, "the objective scroll is visible in every trial room")
		for row in range(chambers.size()):
			_check((castle_hud._objective_markers[row].modulate.a == 1.0) == (row == i), "exactly the current room has the objective pointer")
		_check(castle_hud._objective_titles[i].text == castle_hud.TRIALS[i], "objective rows use only the game name")
	player.global_position = spawn
	main._physics_process(0.0)
	_check(not castle_hud.objective_panel.visible, "returning to the entrance hides the objective scroll")
	_check(not castle_hud.lumos_reminder.visible, "the reminder stays in the tunnel exit area")
	_check(castle_hud._objective_markers[3].modulate.a == 0.0, "leaving the trial rooms clears the pointer")
	var locked_door := main.get_node("EnchantedDoor") as Interactable
	castle_hud.set_interact_prompt(locked_door.get_prompt())
	_check(castle_hud.locked_heading.visible and castle_hud.prompt_label.text == "Complete the 4 Chamber Trials first", "the locked door shows its own warning heading and requirement")
	var stations := [
		trial,
		main.get_node("RoomMission2_Snape/Station2_SnapeMemory"),
	]
	for station in stations:
		var prompt: String = station.get_prompt()
		_check(prompt == "[E] " + station.station_title, "the hover prompt shows only the key and trial title")
	_check(main.get_node("RoomMission3_Flitwick/Station3_FlitwickMaze").get_prompt() == "[E] Play Flitwick's Steady Hand Test", "Flitwick's station shows its play prompt")
	_check(main.get_node("RoomMission4_Guess/Station4_GuessSpell").get_prompt() == "[LMB] Click keys  •  [E] Focus", "the cipher station shows its keypad controls")
	castle_hud.set_interact_prompt(trial.get_prompt())
	_check(not castle_hud.locked_heading.visible and castle_hud.prompt_label.get_theme_font_size("font_size") == 24, "normal prompts restore the larger single-line style")
	trial.interact(player)
	_check(GameManager.wand_trial_open and trial.booth_camera.current, "station opens the booth view")
	trial._hud.back_requested.emit()
	_check(player_camera.current and not GameManager.is_modal_open, "Back restores the first-person camera and controls")
	trial.interact(player)
	trial._set_voltage(0, 2.0)
	_check(trial._voltages[0] == 0.0 and trial._started_usec == 0, "READY blocks controls and timer")
	trial._hud.start_requested.emit()
	var started := trial._started_usec
	_check(trial.console_downlight.visible, "a focused overhead light illuminates the active dials")
	trial._hud.start_requested.emit()
	_check(started > 0 and started == trial._started_usec, "repeated Begin keeps the original start")
	await get_tree().create_timer(0.3).timeout

	var knob := trial.get_node("Knob1") as Node3D
	var knob_center := trial.booth_camera.unproject_position(knob.global_position)
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	wheel.position = knob_center
	get_viewport().push_input(wheel, true)
	_check(is_equal_approx(trial._voltages[0], 0.1), "mouse wheel over the in-world knob adjusts voltage")
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = knob_center
	get_viewport().push_input(press, true)
	var drag := InputEventMouseMotion.new()
	drag.position = knob_center + Vector2(25, 0)
	drag.relative = Vector2(25, 0)
	get_viewport().push_input(drag, true)
	press.pressed = false
	press.position = drag.position
	get_viewport().push_input(press, true)
	_check(is_equal_approx(trial._voltages[0], 0.35) and not trial._dragging, "dragging turns the 3D knob and releasing stops it")
	var select_second := InputEventKey.new()
	select_second.physical_keycode = KEY_2
	select_second.pressed = true
	get_viewport().push_input(select_second)
	var right := InputEventKey.new()
	right.physical_keycode = KEY_RIGHT
	right.pressed = true
	get_viewport().push_input(right)
	_check(is_equal_approx(trial._voltages[1], 0.1), "keyboard selects and turns the second dial")

	var pause := InputEventAction.new()
	pause.action = "pause"
	pause.pressed = true
	get_viewport().push_input(pause)
	_check(get_tree().paused, "the castle pause menu still opens")
	var elapsed_before := trial._elapsed_seconds()
	await get_tree().create_timer(0.06, true).timeout
	trial._set_voltage(0, 2.0)
	_check(trial._elapsed_seconds() > elapsed_before and trial._voltages[0] < 1.0, "pausing counts and blocks input")
	get_viewport().push_input(pause)
	_check(not get_tree().paused, "the castle pause menu resumes the trial")

	_check(trial.get_voltage_targets() == targets, "opening the booth and starting the clock do not change the clues")
	_check(trial.get_voltage_clues() == clues, "the calculated clue also stays fixed while playing")
	for core in common_room.voltage_cores:
		_check(not core.get_node("PlaqueLabel").visible, "the core clues are hidden from the booth camera")
	trial._set_voltage(0, targets[0])
	_check(trial._lights[0].visible and not trial._calibrated[0], "An exact voltage glows immediately before it locks")
	trial._update_voltage_locks(0.5)
	trial._step_voltage(0, 0.1)
	_check(not trial._lights[0].visible and not trial._calibrated[0], "Scrolling past the target extinguishes the glow")
	trial._set_voltage(1, targets[1])
	trial._update_voltage_locks(0.5)
	_check(not trial._calibrated[0] and not trial._calibrated[1], "Moving off target cancels the lock and a half-second hold is too short")
	trial._update_voltage_locks(0.5)
	_check(trial._calibrated[1], "A one-second hold locks that wand")
	trial._step_voltage(1, 0.1)
	_check(is_equal_approx(trial._voltages[1], targets[1]), "A locked wand cannot be adjusted")
	_check(not common_room.revealed, "Partial calibration leaves the common room dim")
	trial._step_voltage(0, -0.1)
	trial._set_voltage(2, targets[2])
	trial._update_voltage_locks(1.0)
	_check(common_room.revealed and common_room.hearth_flames.visible, "finishing the trial ignites the hearth")
	_check(not trial.console_downlight.visible, "room lighting takes over after completion")
	for fixture in common_room._fixtures:
		_check(fixture.visible, "finishing the trial ignites each main fixture")
	var final: Dictionary = trial._result.duplicate()
	trial._set_voltage(0, 0.0)
	trial._finish_attempt()
	_check(_completed == 1 and trial._result == final, "three wands finish once and freeze the result")
	_check(float(final.get("completion_time_seconds", 0.0)) >= 0.06, "result stores fractional elapsed time")
	_check(GameManager.get_wand_trial_result() == final and _accepted == 0, "finishing records the result immediately and waits for Continue to open the next door")
	castle_hud._set_paused(true)
	_check(not castle_hud.restart_button.disabled and castle_hud.restart_button.text == "Restart Full Game", "The pause menu offers only a full-game restart")
	castle_hud._set_paused(false)
	await get_tree().create_timer(0.9).timeout
	_check(trial._hud._finish.visible and trial._hud._final_wands.text == "3 / 3", "completion panel shows the wand count")
	_check(trial._hud._final_time.text.contains(".") and trial._hud._final_score.text.ends_with(" / 100"), "completion shows time and score in separate readouts")
	var displayed_time: String = trial._hud._final_time.text
	var displayed_score: String = trial._hud._final_score.text
	trial._hud.continue_requested.emit()
	_check(_accepted == 1 and GameManager.get_wand_trial_result() == final, "Continue hands off the original record once")
	var door = main.get_node("Door2_ToSnape")
	_check(door.is_open and player_camera.current, "Continue restores the player view and opens Game 2's door")
	_check(trial.get_voltage_targets() == targets and trial.get_voltage_clues() == clues, "voltage targets and clues do not change after the completed trial")
	_check_voltage_clues(common_room, targets)
	for core in common_room.voltage_cores:
		_check(core.get_node("PlaqueLabel").visible, "the original clues are still visible in the room")
	_check(trial.get_prompt() == "[E] View Trial Record", "the completed station advertises the record")
	trial.interact(player)
	_check(trial._hud._result_heading.text == "Trial Record" and trial._hud._finish.visible and not trial._hud._start.visible, "reopening only shows the record")
	_check(trial._hud._final_time.text == displayed_time and trial._hud._final_score.text == displayed_score, "the record shows the original time and score")
	var completed_voltages: Array[float] = trial._voltages.duplicate()
	trial._hud.start_requested.emit()
	trial._set_voltage(0, 0.0)
	_check(trial.trial_state == Trial.TrialState.COMPLETED and trial._voltages == completed_voltages, "a completed trial cannot be started or adjusted again")
	trial._hud.continue_requested.emit()
	GameManager.accept_wand_trial_result({"completed": true, "performance_score": -1.0})
	_check(_accepted == 1 and GameManager.get_wand_trial_result() == final and player_camera.current, "closing the record does not change or resubmit the score")
	GameManager.sorting_open = true
	GameManager.accept_house(0)
	castle_hud._set_paused(true)
	_check(not castle_hud.restart_button.disabled and not castle_hud.restart_hint.visible, "accepting a house enables a full restart")
	castle_hud._set_paused(false)
	main.free()
	var restarted := MainScene.instantiate()
	add_child(restarted)
	var fresh_trial := restarted.get_node("RoomMission1_Dumbledore/Station1_WandTrial") as Trial
	_check(fresh_trial.trial_state == Trial.TrialState.READY and GameManager.get_wand_trial_result().is_empty(), "a new playthrough clears the record and unlocks the trial")

	_check(is_equal_approx(final.performance_score, 96.7), "One 0.10 V overshoot and return costs 10 points on that wand")
	_check(Score.calculate(120.0, [140, 210, 270], [1.4, 2.1, 2.7]).performance_score == 100.0, "Direct travel earns 100 regardless of time")
	_check(is_equal_approx(Score.calculate(20.0, [142, 210, 270], [1.4, 2.1, 2.7]).performance_score, 99.7), "Fine adjustments are charged proportionally")
	_check(Score.calculate(20.0, [340, 410, 470], [1.4, 2.1, 2.7]).performance_score == 1.0, "Excessive travel still earns one point")
	print("Triple Wand Trial checks finished with %d failure(s)." % _failures)
	get_tree().quit(0 if _failures == 0 else 1)


func _check_voltage_clues(room: Node, targets: Array[float]) -> void:
	var numerals := ["I", "II", "III"]
	var calculations := 0
	var trial := room.get_node("Station1_WandTrial") as Trial
	for i in range(targets.size()):
		_check(targets[i] >= 0.5 and targets[i] <= 4.5 and is_equal_approx(targets[i], snappedf(targets[i], 0.1)), "each target is in range and reachable with the arrow keys")
		_check(targets.count(targets[i]) == 1, "the three target values are distinct")
		var clue := room.get_node("VoltageCore%s/PlaqueLabel" % numerals[i]) as Label3D
		var lines := clue.text.split("\n", false, 1)
		var knob_symbol := trial.get_node("KnobSymbol%d" % (i + 1)) as Label3D
		_check(lines[0].begins_with(knob_symbol.text + " ") and trial._hud._readouts[i].text.begins_with(knob_symbol.text + " "), "the voltage core, knob and HUD share the same symbol")
		var expression := lines[1]
		if expression != "%.1f V" % targets[i]:
			calculations += 1
		_check(is_equal_approx(_solve_clue(expression), targets[i]), "each clue resolves to the target used by the puzzle")
	_check(calculations == 1, "exactly one of the three cores shows a calculation")


func _solve_clue(clue: String) -> float:
	if clue.ends_with("% of 5 V"):
		return clue.trim_suffix("% of 5 V").to_float() / 20.0
	var expression := clue.trim_prefix("(").trim_suffix(") V")
	var fields := expression.split(" ")
	if fields.size() == 2 and fields[1] == "V":
		return fields[0].to_float()
	if fields.size() == 3:
		var left := fields[0].to_float()
		var right := fields[2].to_float()
		match fields[1]:
			"+": return left + right
			"−": return left - right
			"÷": return left / right
	return NAN


func _check(condition: bool, description: String) -> void:
	if not condition:
		_failures += 1
		push_error(description)
