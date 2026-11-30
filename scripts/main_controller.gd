extends Node3D

@onready var player: CharacterBody3D = $Player
@onready var hud: CanvasLayer = $HUD
@onready var _trial_guide: Node3D = $BriefingTunnel/TrialGuide
@onready var _lobby_return: Marker3D = $LobbyReturn
@onready var _chamber_entrances: Array[Node3D] = [
	$DoorToDumbledore, $Door2_ToSnape, $Door3_ToFlitwick, $Door4_ToGuess, $DoorToSorting,
]


func _ready() -> void:
	GameManager.reset_game()
	GameManager.mission_accepted.connect($DoorToDumbledore.unlock_and_open)
	GameManager.wand_trial_result_accepted.connect(_on_wand_trial_result_accepted)
	$RoomMission2_Snape/Station2_SnapeMemory.attempt_recorded.connect(
		$Door3_ToFlitwick.unlock_and_open, CONNECT_ONE_SHOT
	)
	$RoomMission3_Flitwick/Station3_FlitwickMaze.attempt_recorded.connect(
		$Door4_ToGuess.unlock_and_open, CONNECT_ONE_SHOT
	)
	$RoomMission4_Guess/Station4_GuessSpell.result_accepted.connect(_on_cipher_result_accepted)
	GameManager.sorting_progress_changed.connect(_update_sorting_doors)
	$SortingChamber/ReturnThreshold.body_entered.connect(_on_return_threshold_entered)
	player.interactable_changed.connect(hud.set_interact_prompt)
	player.lumos_toggled.connect(hud.set_lumos_state)
	hud.lumos_speaking_changed.connect($BriefingTunnel/SortingHat.set_speaking)
	hud.set_lumos_state(player.lumos_on)
	_update_current_chamber()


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


func _on_cipher_result_accepted() -> void:
	GameManager.unlock_sorting()
	GameManager.notification_requested.emit(
		"SORTING CHAMBER OPEN",
		"Follow the tunnel beyond Room 4 and walk through the open Sorting Chamber doors.",
		Color("d3a625")
	)


func _update_sorting_doors() -> void:
	if GameManager.accepted_house >= 0:
		$SortingChamber/ReturnDoor.unlock_and_open()
		$SortingChamber/ReturnGlow.show()
	elif GameManager.sorting_unlocked:
		$DoorToSorting.unlock_and_open()


func _on_return_threshold_entered(body: Node3D) -> void:
	if body == player and GameManager.accepted_house >= 0:
		_return_player_to_lobby.call_deferred()


func _return_player_to_lobby() -> void:
	player.global_transform = _lobby_return.global_transform
	player.velocity = Vector3.ZERO
	player.head.rotation.x = 0.0
	player.reset_physics_interpolation()
	_update_current_chamber()
