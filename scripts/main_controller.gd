extends Node3D

const NamecardOverlayScript := preload("res://scripts/ui/namecard_overlay.gd")

@onready var player: CharacterBody3D = $Player
@onready var hud: CanvasLayer = $HUD
@onready var _trial_guide: Node3D = $BriefingTunnel/TrialGuide
@onready var _chamber_entrances: Array[Node3D] = [
	$DoorToDumbledore, $Door2_ToSnape, $Door3_ToFlitwick, $Door4_ToGuess, $DoorToSorting,
]

var _namecard_overlay: NamecardOverlay


func _ready() -> void:
	GameManager.reset_game()
	_namecard_overlay = NamecardOverlayScript.new()
	_namecard_overlay.name = "NamecardOverlay"
	add_child(_namecard_overlay)
	_namecard_overlay.closed.connect(hud.show_completion_menu)
	hud.trial_scores_requested.connect(_show_trial_scores)
	GameManager.namecard_open_requested.connect(_namecard_overlay.open_namecard)
	GameManager.skip_mission_requested.connect(_skip_mission_to_sorting)
	GameManager.mission_accepted.connect($DoorToDumbledore.unlock_and_open)
	GameManager.wand_trial_result_accepted.connect(_on_wand_trial_result_accepted)
	$RoomMission2_Snape/Station2_SnapeMemory.attempt_recorded.connect(
		$Door3_ToFlitwick.unlock_and_open, CONNECT_ONE_SHOT
	)
	$RoomMission3_Flitwick/Station3_FlitwickMaze.trial_completed.connect($Door4_ToGuess.unlock_and_open.unbind(2))
	$RoomMission4_Guess/Station4_GuessSpell.result_accepted.connect(_on_cipher_result_accepted)
	GameManager.sorting_progress_changed.connect(_update_sorting_doors)
	player.interactable_changed.connect(hud.set_interact_prompt)
	player.lumos_toggled.connect(hud.set_lumos_state)
	hud.lumos_speaking_changed.connect($BriefingTunnel/SortingHat.set_speaking)
	hud.set_lumos_state(player.lumos_on)
	_update_current_chamber()
	if GameManager.consume_pending_skip_mission():
		_skip_mission_to_sorting.call_deferred()


func _physics_process(_delta: float) -> void:
	_update_current_chamber()
	var player_z := player.global_position.z
	var near_tunnel_exit := player_z <= _trial_guide.global_position.z + 1.0 \
		and player_z >= _chamber_entrances[0].global_position.z - 1.5
	hud.set_lumos_reminder_visible(
		near_tunnel_exit and GameManager.state >= GameManager.MissionState.MISSION_ACTIVE and not player.lumos_on
	)


func _update_current_chamber() -> void:
	# The trial rooms and Sorting Chamber run south to north along the Z axis.
	var chamber := -1
	for i in range(_chamber_entrances.size()):
		if player.global_position.z >= _chamber_entrances[i].global_position.z:
			break
		chamber = i
	hud.set_current_chamber(chamber)


func _on_wand_trial_result_accepted(_result: Dictionary) -> void:
	$Door2_ToSnape.unlock_and_open()
	GameManager.notification_requested.emit(
		"TRIAL RESULT SAVED",
		"Head through the open door to Snape's Memory Trial.",
		Color("d3a625")
	)


func _show_trial_scores() -> void:
	var results: Array[String] = []
	for house in range(GameManager.HOUSE_NAMES.size()):
		results.append(GameManager.get_trial_score(house))
	var wand := GameManager.get_wand_trial_result()
	if wand.has("completion_time_seconds"):
		results[0] += "  ·  %.1f s" % wand.completion_time_seconds
	var steady: Dictionary = $RoomMission3_Flitwick/Station3_FlitwickMaze.get_best_result()
	if not steady.is_empty():
		results[2] += "  ·  %.1f s  ·  %d wire %s" % [
			steady.time, steady.hits, "touch" if steady.hits == 1 else "touches"
		]
	hud.show_trial_scores(results)


func _on_cipher_result_accepted() -> void:
	GameManager.unlock_sorting()
	GameManager.notification_requested.emit(
		"SORTING CHAMBER OPEN",
		"Follow the tunnel beyond Room 4 and walk through the open Sorting Chamber doors.",
		Color("d3a625")
	)


func _update_sorting_doors() -> void:
	if GameManager.accepted_house >= 0:
		if not GameManager.mission_completed:
			GameManager.mark_mission_completed()
			GameManager.request_namecard_open()
	elif GameManager.sorting_unlocked:
		$DoorToSorting.unlock_and_open()


func _skip_mission_to_sorting() -> void:
	if GameManager.accepted_house >= 0:
		return
	if $EnchantedDoor.has_method("open_from_hall_rune"):
		$EnchantedDoor.open_from_hall_rune()
	for door in _chamber_entrances:
		if door.has_method("unlock_and_open"):
			door.unlock_and_open()
	GameManager.skip_to_sorting()
	var chamber := $SortingChamber as Node3D
	player.visible = true
	player.global_position = chamber.to_global(Vector3(0, 0.05, -0.35))
	player.rotation = Vector3.ZERO
	player.head.rotation = Vector3.ZERO
	player.velocity = Vector3.ZERO
	player.camera.make_current()
	player.reset_physics_interpolation()
	player._update_interact_ray()
	_update_current_chamber()
	GameManager.notification_requested.emit(
		"MISSION SKIPPED (TEST)",
		"Press [E] at the Sorting Hat to receive your House and Hogwarts Student Card.",
		Color("d3a625")
	)
