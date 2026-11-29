extends Node3D

@onready var head: Node3D = $Head
@onready var crown: MeshInstance3D = $Head/Model/Crown
@onready var _mouth_shape := crown.find_blend_shape_by_name(&"Mouth_Open")
@onready var _rest_rotation := head.rotation
@onready var _hover_height := position.y

var _speaking := false
var _elapsed := 0.0
var _hover_time := 0.0
var _speech_weight := 0.0


func set_speaking(speaking: bool) -> void:
	if _speaking == speaking:
		return
	_speaking = speaking
	if speaking and is_zero_approx(_speech_weight):
		_elapsed = 0.0


func _process(delta: float) -> void:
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
