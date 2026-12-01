extends Node3D

## The Sorting Hat waiting in the briefing tunnel. It greets the player once, the
## first time they reach it (after the Serpent Gate seals), before Game 1 begins.
const WELCOME_PATH := "res://assets/audio/hat_welcome.mp3"
const WELCOME_PITCH := 0.9  # same deeper voice as the house announcements
const WELCOME_DISTANCE := 7.0
const WELCOME_DELAY := 1.2  # let the gate slam and the warning toast land first

## Only the hat in the briefing tunnel greets the player. The Sorting Chamber reuses
## this scene, so it must stay off there or the welcome would replay at the sorting.
@export var greets_player := false

@onready var head: Node3D = $Head
@onready var crown: MeshInstance3D = $Head/Model/Crown
@onready var _mouth_shape := crown.find_blend_shape_by_name(&"Mouth_Open")
@onready var _rest_rotation := head.rotation
@onready var _hover_height := position.y

var _speaking := false
var _elapsed := 0.0
var _hover_time := 0.0
var _speech_weight := 0.0
var _welcome_started := false
var _welcome_active := false
var _welcome_player: AudioStreamPlayer


func set_speaking(speaking: bool) -> void:
	if _speaking == speaking:
		return
	_speaking = speaking
	if speaking and is_zero_approx(_speech_weight):
		_elapsed = 0.0


func _process(delta: float) -> void:
	if not _welcome_started:
		_check_welcome_trigger()
	_hover_time += delta
	position.y = _hover_height + sin(_hover_time * 1.55) * 0.04
	_speech_weight = move_toward(_speech_weight, 1.0 if _speaking else 0.0, delta * 5.0)
	_elapsed += delta
	var syllable := 0.5 + 0.5 * sin(_elapsed * 19.0)
	var opening := syllable * syllable * (0.72 + 0.22 * sin(_elapsed * 7.0))
	head.rotation = _rest_rotation + Vector3(
		sin(_elapsed * 4.3) * 0.044,
		0.0,
		sin(_elapsed * 3.3) * 0.022
	) * _speech_weight
	if _mouth_shape >= 0:
		crown.set_blend_shape_value(_mouth_shape, opening * _speech_weight)


func _exit_tree() -> void:
	if _welcome_active and is_instance_valid(MusicManager):
		MusicManager.set_ducked(false)


func _check_welcome_trigger() -> void:
	if not greets_player or DisplayServer.get_name() == "headless":
		return
	# The gate slams shut behind the player; the hat greets them once they are inside.
	if GameManager.state == GameManager.MissionState.EXPLORING_ROOM1:
		return
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null or global_position.distance_to(player.global_position) > WELCOME_DISTANCE:
		return
	_welcome_started = true
	_play_welcome()


func _play_welcome() -> void:
	if not ResourceLoader.exists(WELCOME_PATH):
		return
	var stream := load(WELCOME_PATH) as AudioStream
	if stream == null:
		return
	await get_tree().create_timer(WELCOME_DELAY, false).timeout
	_welcome_active = true
	_welcome_player = AudioStreamPlayer.new()
	_welcome_player.stream = stream
	_welcome_player.pitch_scale = WELCOME_PITCH
	add_child(_welcome_player)
	MusicManager.set_ducked(true)
	set_speaking(true)
	_welcome_player.play()
	await _welcome_player.finished
	_welcome_active = false
	set_speaking(false)
	MusicManager.set_ducked(false)
	_welcome_player.queue_free()
