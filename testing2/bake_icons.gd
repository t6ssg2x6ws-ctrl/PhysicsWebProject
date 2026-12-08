extends Node

const OUT_DIR := "res://assets/icons/customizer"

func _ready() -> void:
	var abs_dir := ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(abs_dir)

	var vp := SubViewport.new()
	vp.size = Vector2i(200, 200)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_4X
	vp.own_world_3d = true
	add_child(vp)

	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.96, 0.92)
	env.ambient_light_energy = 0.55
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	vp.add_child(world_env)

	var key_light := DirectionalLight3D.new()
	key_light.transform = Transform3D(Basis.from_euler(Vector3(-0.55, 0.55, 0.0)), Vector3(2, 3, 2.5))
	key_light.light_color = Color(1.0, 0.96, 0.90)
	key_light.light_energy = 0.85
	vp.add_child(key_light)

	var fill_light := DirectionalLight3D.new()
	fill_light.transform = Transform3D(Basis.from_euler(Vector3(-0.45, -0.75, 0.0)), Vector3(-2.5, 2, 2.5))
	fill_light.light_color = Color(0.90, 0.94, 1.0)
	fill_light.light_energy = 0.38
	vp.add_child(fill_light)

	var cam := Camera3D.new()
	cam.fov = 38.0
	vp.add_child(cam)

	var char_scene: PackedScene = load("res://scenes/character/character.tscn") as PackedScene
	var ch: CozyCharacter = char_scene.instantiate() as CozyCharacter
	ch.auto_load_from_manager = false
	ch.enable_idle_bob = false
	vp.add_child(ch)

	await get_tree().process_frame

	# Base clean data for icons
	var base := CharacterCustomizationData.new()
	base.skin_color = Color(0.96, 0.82, 0.74, 1.0)
	base.eye_color = Color(0.28, 0.20, 0.16, 1.0)
	base.hair_color = Color(0.42, 0.27, 0.19, 1.0)
	base.face_preset_id = "cheerful"
	base.hair_style_id = ""
	base.cheek_style = "pink_cheek"
	base.glasses_id = "none"
	base.outfit_id = "default"

	# Hide body/arms/legs for clean head/face/accessory portraits
	ch.body_mesh.visible = false
	ch.arm_left.visible = false
	ch.arm_right.visible = false
	ch.leg_left.visible = false
	ch.leg_right.visible = false

	# 1. Face Preset Icons (5)
	cam.position = Vector3(0.0, 1.15, 1.58)
	cam.fov = 38.0
	ch.rotation = Vector3.ZERO
	for preset in CustomizationManager.face_presets:
		var d := base.duplicate_data()
		d.face_preset_id = preset.id
		d.hair_style_id = ""
		d.cheek_style = "pink_cheek"
		d.glasses_id = "none"
		ch.apply_customization(d)
		ch.body_mesh.visible = false
		ch.arm_left.visible = false
		ch.arm_right.visible = false
		await _snap(vp, "%s/face_%s.png" % [abs_dir, preset.id])

	# 2. Hair Style Icons (10)
	cam.position = Vector3(0.0, 1.16, 2.18)
	cam.fov = 40.0
	var back_angle_styles := ["hair_boy_shaggy_wolf", "hair_girl_high_ponytail", "hair_girl_long_straight"]
	for style in CustomizationManager.hair_styles:
		var d := base.duplicate_data()
		d.face_preset_id = "gentle"
		d.hair_style_id = style.id
		d.cheek_style = "pink_cheek"
		d.glasses_id = "none"
		ch.rotation.y = 0.62 if style.id in back_angle_styles else 0.28
		ch.apply_customization(d)
		ch.body_mesh.visible = false
		ch.arm_left.visible = false
		ch.arm_right.visible = false
		await _snap(vp, "%s/hair_%s.png" % [abs_dir, style.id])

	# 3. Cheek Style Icons (2)
	cam.position = Vector3(0.0, 1.14, 1.56)
	cam.fov = 38.0
	ch.rotation = Vector3.ZERO
	for cheek_id in ["pink_cheek", "no_cheek"]:
		var d := base.duplicate_data()
		d.face_preset_id = "gentle"
		d.hair_style_id = ""
		d.cheek_style = cheek_id
		d.glasses_id = "none"
		ch.apply_customization(d)
		ch.body_mesh.visible = false
		ch.arm_left.visible = false
		ch.arm_right.visible = false
		await _snap(vp, "%s/cheek_%s.png" % [abs_dir, cheek_id])

	# 4. Glasses Icons (7)
	cam.position = Vector3(0.0, 1.16, 1.58)
	cam.fov = 38.0
	ch.rotation.y = 0.22
	for g in CustomizationManager.glasses_styles:
		var d := base.duplicate_data()
		d.face_preset_id = "gentle"
		d.hair_style_id = ""
		d.cheek_style = "no_cheek"
		d.glasses_id = g["id"]
		ch.apply_customization(d)
		ch.body_mesh.visible = false
		ch.arm_left.visible = false
		ch.arm_right.visible = false
		await _snap(vp, "%s/glasses_%s.png" % [abs_dir, g["id"]])

	print("Baked all customizer icons successfully to ", abs_dir)
	get_tree().quit(0)

func _snap(vp: SubViewport, path: String) -> void:
	for _i in 3:
		await get_tree().process_frame
	var img := vp.get_texture().get_image()
	img.save_png(path)
