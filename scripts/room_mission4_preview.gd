extends Node3D
## Adds camera and ambient rendering only when this room is run directly with F6.
## Main.tscn already provides the player camera and castle environment.


func _ready() -> void:
	call_deferred("_setup_standalone_preview")


func _setup_standalone_preview() -> void:
	if get_tree().current_scene != self:
		return

	var preview_environment := WorldEnvironment.new()
	preview_environment.name = "StandalonePreviewEnvironment"
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.024, 0.028, 0.048, 1.0)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.28, 0.25, 0.3, 1.0)
	environment.ambient_light_energy = 0.65
	environment.glow_enabled = true
	environment.glow_intensity = 0.65
	preview_environment.environment = environment
	add_child(preview_environment)

	var preview_camera := Camera3D.new()
	preview_camera.name = "StandalonePreviewCamera"
	preview_camera.position = Vector3(0.0, 2.8, 7.2)
	preview_camera.fov = 48.0
	add_child(preview_camera)
	preview_camera.look_at(Vector3(0.0, 2.0, 0.5), Vector3.UP)
	preview_camera.make_current()
