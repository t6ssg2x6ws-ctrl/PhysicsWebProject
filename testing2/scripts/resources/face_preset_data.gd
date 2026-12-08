class_name FacePresetData
extends Resource

## Data definition for a facial expression preset.
@export var id: String = ""
@export var name: String = ""
@export var expression_name: String = "" # e.g. "Cheerful", "Gentle", "Curious", "Sleepy", "Playful"
@export var mouth_style: String = "smile" # "smile", "gentle", "open", "sleepy", "playful", "cat"
@export var eye_scale: Vector3 = Vector3(1.0, 1.0, 1.0)
@export var eye_winking_right: bool = false
@export var eye_sleepy: bool = false
@export var blush_visible: bool = true
@export var blush_color: Color = Color(1.0, 0.45, 0.5, 0.55)
