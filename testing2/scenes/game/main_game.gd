extends Node3D

## MainGame scene
## Demonstrates the customized 3D character inside the main game environment.
## Loads character appearance and Hogwarts student identity from CustomizationManager.

@onready var character: CozyCharacter = $Character
@onready var btn_customize: Button = %BtnCustomize
@onready var character_info_label: Label = %CharacterInfoLabel
@onready var student_badge_label: Label = %StudentBadgeLabel

# Simple character movement / interactive rotation
var move_speed: float = 3.5

func _ready() -> void:
	btn_customize.pressed.connect(_on_customize_pressed)
	_setup_character()
	_setup_ui_styling()

func _setup_character() -> void:
	if CustomizationManager and character:
		character.apply_customization(CustomizationManager.current_data)
		var d = CustomizationManager.current_data
		
		var student_display = d.student_name
		if student_display.is_empty():
			student_display = "Young Wizard"
		
		var roll_display = d.roll_number
		if roll_display.is_empty():
			roll_display = "HOG-NEW"
			
		student_badge_label.text = "Student: %s (%s) — House %s [Org: %s]" % [
			student_display,
			roll_display,
			d.house,
			d.organization
		]
		
		var hair_style = CustomizationManager.get_hair_style_by_id(d.hair_style_id)
		var hair_display = d.hair_style_id.replace("hair_", "").capitalize()
		if hair_style != null:
			hair_display = hair_style.name
		
		character_info_label.text = "Hair: %s | Face: %s" % [
			hair_display,
			d.face_preset_id.capitalize()
		]

func _physics_process(delta: float) -> void:
	# Cozy interactive walk / rotation
	var input_dir = Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input_dir.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input_dir.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input_dir.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input_dir.x += 1.0
	
	if input_dir != Vector2.ZERO:
		input_dir = input_dir.normalized()
		var motion = Vector3(input_dir.x, 0, input_dir.y) * move_speed * delta
		character.position += motion
		
		# Rotate towards movement direction smoothly
		var target_rot_y = atan2(input_dir.x, input_dir.y)
		character.rotation.y = lerp_angle(character.rotation.y, target_rot_y, delta * 8.0)

func _on_customize_pressed() -> void:
	CustomizationManager.transition_to_customizer()

func _setup_ui_styling() -> void:
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.48, 0.38, 0.32, 1.0)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	btn_customize.add_theme_stylebox_override("normal", sb)
	btn_customize.add_theme_stylebox_override("hover", sb)
	btn_customize.add_theme_stylebox_override("pressed", sb)
	btn_customize.add_theme_color_override("font_color", Color(1.0, 0.98, 0.95))
