class_name CozyCharacter
extends Node3D

## Cozy 3D Character controller
## Manages skin tone, facial expression, eyes, blush, unified hair, cheek, and glasses.
## All model components attach cleanly to Marker3D anchors for effortless model swapping.

@export var auto_load_from_manager: bool = true
@export var enable_idle_bob: bool = true

# Anchors for modular attachment
@onready var head_anchor: Marker3D = $BodyRoot/HeadAnchor
@onready var face_anchor: Marker3D = $BodyRoot/HeadAnchor/FaceAnchor
@onready var hair_anchor: Marker3D = $BodyRoot/HeadAnchor/HairAnchor
@onready var glasses_anchor: Marker3D = $BodyRoot/HeadAnchor/FaceAnchor/GlassesAnchor
@onready var outfit_anchor: Marker3D = $BodyRoot/OutfitAnchor

# Mesh Instances
@onready var head_mesh: MeshInstance3D = $BodyRoot/HeadAnchor/HeadMesh
@onready var body_mesh: MeshInstance3D = $BodyRoot/BodyMesh
@onready var arm_left: MeshInstance3D = $BodyRoot/ArmLeft
@onready var arm_right: MeshInstance3D = $BodyRoot/ArmRight
@onready var leg_left: MeshInstance3D = $BodyRoot/LegLeft
@onready var leg_right: MeshInstance3D = $BodyRoot/LegRight
@onready var left_iris: MeshInstance3D = $BodyRoot/HeadAnchor/FaceAnchor/LeftEye/Iris
@onready var right_iris: MeshInstance3D = $BodyRoot/HeadAnchor/FaceAnchor/RightEye/Iris
@onready var left_eye_root: Node3D = $BodyRoot/HeadAnchor/FaceAnchor/LeftEye
@onready var right_eye_root: Node3D = $BodyRoot/HeadAnchor/FaceAnchor/RightEye
@onready var left_eye_white: MeshInstance3D = $BodyRoot/HeadAnchor/FaceAnchor/LeftEye/White
@onready var right_eye_white: MeshInstance3D = $BodyRoot/HeadAnchor/FaceAnchor/RightEye/White
@onready var left_blush: MeshInstance3D = $BodyRoot/HeadAnchor/FaceAnchor/LeftBlush
@onready var right_blush: MeshInstance3D = $BodyRoot/HeadAnchor/FaceAnchor/RightBlush
@onready var mouth: MeshInstance3D = $BodyRoot/HeadAnchor/FaceAnchor/Mouth
@onready var body_root: Node3D = $BodyRoot

# Materials (unique instances for independent color)
var skin_material: StandardMaterial3D
var eye_material: StandardMaterial3D
var blush_material: StandardMaterial3D
var mouth_material: StandardMaterial3D
var mouth_smile_mesh: ArrayMesh
var mouth_cat_mesh: ArrayMesh
var robe_pants_material: StandardMaterial3D

# Live instances
var current_hair_instance: HairBase = null
var current_hair_id: String = ""
var current_glasses_instance: Node3D = null
var current_glasses_id: String = ""
var current_outfit_instance: Node3D = null
var current_outfit_id: String = "default"
var current_house: String = "Gryffindor"

# Idle animation state
var idle_time: float = 0.0
var base_body_pos_y: float = 0.0

func _ready() -> void:
	base_body_pos_y = body_root.position.y
	_setup_materials()
	
	if auto_load_from_manager and CustomizationManager:
		CustomizationManager.customization_changed.connect(apply_customization)
		apply_customization(CustomizationManager.current_data)

func _setup_materials() -> void:
	skin_material = StandardMaterial3D.new()
	skin_material.roughness = 0.7
	skin_material.metallic_specular = 0.15
	head_mesh.material_override = skin_material
	
	eye_material = StandardMaterial3D.new()
	eye_material.roughness = 0.3
	left_iris.material_override = eye_material
	right_iris.material_override = eye_material
	
	blush_material = StandardMaterial3D.new()
	blush_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	blush_material.albedo_color = Color(1.0, 0.42, 0.48, 0.72)
	blush_material.roughness = 0.9
	left_blush.material_override = blush_material
	right_blush.material_override = blush_material
	
	mouth_material = StandardMaterial3D.new()
	mouth_material.albedo_color = Color(0.86, 0.46, 0.48)
	mouth_material.roughness = 0.55
	mouth_material.metallic_specular = 0.3
	mouth_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mouth_smile_mesh = _build_smile_mesh()
	mouth_cat_mesh = _build_cat_mouth_mesh()
	mouth.mesh = mouth_smile_mesh
	mouth.material_override = mouth_material

	robe_pants_material = StandardMaterial3D.new()
	robe_pants_material.albedo_color = Color(0.08, 0.08, 0.095, 1.0)
	robe_pants_material.roughness = 0.88

## Builds a curved, lip-shaped smile (a thick arc) to replace the old box mesh.
func _build_smile_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segments: int = 24
	var outer_radius: float = 0.085
	var inner_radius: float = 0.058
	var start_angle: float = deg_to_rad(200.0)
	var sweep: float = deg_to_rad(140.0)
	var normal := Vector3(0.0, 0.0, 1.0)
	for i in range(segments):
		var t0: float = float(i) / float(segments)
		var t1: float = float(i + 1) / float(segments)
		var a0: float = start_angle + sweep * t0
		var a1: float = start_angle + sweep * t1
		var o0 := Vector3(cos(a0) * outer_radius, sin(a0) * outer_radius, 0.0)
		var o1 := Vector3(cos(a1) * outer_radius, sin(a1) * outer_radius, 0.0)
		var i0 := Vector3(cos(a0) * inner_radius, sin(a0) * inner_radius, 0.0)
		var i1 := Vector3(cos(a1) * inner_radius, sin(a1) * inner_radius, 0.0)
		for v in [o0, o1, i0, i0, o1, i1]:
			st.set_normal(normal)
			st.add_vertex(v)
	return st.commit()

## Builds a cat-style "ω" mouth: two rounded lobes meeting at a center point.
func _build_cat_mouth_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_arc_band(st, Vector2(-0.03, 0.0), PI, PI, 0.042, 0.018)
	_add_arc_band(st, Vector2(0.03, 0.0), PI, PI, 0.042, 0.018)
	return st.commit()

## Appends a curved band (arc with thickness) to the SurfaceTool.
func _add_arc_band(st: SurfaceTool, center: Vector2, start_angle: float, sweep: float, outer_radius: float, inner_radius: float) -> void:
	var segments: int = 16
	var normal := Vector3(0.0, 0.0, 1.0)
	for i in range(segments):
		var a0: float = start_angle + sweep * float(i) / float(segments)
		var a1: float = start_angle + sweep * float(i + 1) / float(segments)
		var o0: Vector2 = center + Vector2(cos(a0), sin(a0)) * outer_radius
		var o1: Vector2 = center + Vector2(cos(a1), sin(a1)) * outer_radius
		var i0: Vector2 = center + Vector2(cos(a0), sin(a0)) * inner_radius
		var i1: Vector2 = center + Vector2(cos(a1), sin(a1)) * inner_radius
		for v in [o0, o1, i0, i0, o1, i1]:
			st.set_normal(normal)
			st.add_vertex(Vector3(v.x, v.y, 0.0))

func _process(delta: float) -> void:
	if enable_idle_bob:
		idle_time += delta
		body_root.position.y = base_body_pos_y + sin(idle_time * 2.2) * 0.015
		head_anchor.rotation.z = sin(idle_time * 1.5) * 0.02
		head_anchor.rotation.x = cos(idle_time * 1.2) * 0.015

## Main customization application method — called whenever data changes
func apply_customization(data: CharacterCustomizationData) -> void:
	if not data:
		return
	
	set_skin_color(data.skin_color)
	set_eye_color(data.eye_color)
	set_face_preset(data.face_preset_id)
	set_hair_style(data.hair_style_id, data.hair_color)
	set_cheek_style(data.cheek_style)
	set_glasses(data.glasses_id)
	set_outfit(data.outfit_id, data.house)

# --- Color Setters ---
func set_skin_color(c: Color) -> void:
	if skin_material:
		skin_material.albedo_color = c

func set_eye_color(c: Color) -> void:
	if eye_material:
		eye_material.albedo_color = c

# --- Face Preset ---
func set_face_preset(preset_id: String) -> void:
	var preset = CustomizationManager.get_face_preset_by_id(preset_id)
	if not preset:
		return
	
	left_eye_root.scale = preset.eye_scale
	if preset.eye_winking_right:
		right_eye_root.scale = Vector3(1.1, 0.15, 1.0)
	else:
		right_eye_root.scale = preset.eye_scale
	
	if preset.eye_sleepy:
		left_eye_root.scale = Vector3(1.0, 0.35, 1.0)
		right_eye_root.scale = Vector3(1.0, 0.35, 1.0)
	
	# Blush is controlled per-preset; cheek_style overrides it in set_cheek_style
	left_blush.visible = preset.blush_visible
	right_blush.visible = preset.blush_visible
	
	mouth.mesh = mouth_cat_mesh if preset.mouth_style == "cat" else mouth_smile_mesh
	match preset.mouth_style:
		"cat":
			mouth.scale = Vector3(1.0, 1.0, 1.0)
			mouth.rotation.z = 0.0
		"smile":
			mouth.scale = Vector3(1.0, 0.2, 0.5)
			mouth.rotation.z = 0.08
		"gentle":
			mouth.scale = Vector3(0.7, 0.4, 0.4)
			mouth.rotation.z = 0.0
		"open":
			mouth.scale = Vector3(1.1, 1.2, 0.6)
			mouth.rotation.z = 0.0
		"sleepy":
			mouth.scale = Vector3(0.5, 0.3, 0.4)
			mouth.rotation.z = 0.0
		"playful":
			mouth.scale = Vector3(0.9, 0.7, 0.5)
			mouth.rotation.z = 0.15

# --- Cheek / Blush Toggle ---
func set_cheek_style(style: String) -> void:
	var show_blush: bool = (style == "pink_cheek")
	left_blush.visible = show_blush
	right_blush.visible = show_blush

# --- Unified Hair ---
func set_hair_style(style_id: String, color: Color) -> void:
	if current_hair_id != style_id or current_hair_instance == null:
		_instantiate_hair(style_id)
	if current_hair_instance:
		current_hair_instance.set_hair_color(color)

func _instantiate_hair(style_id: String) -> void:
	# Remove old hair
	if current_hair_instance and is_instance_valid(current_hair_instance):
		current_hair_instance.queue_free()
		current_hair_instance = null
	
	var hair_data = CustomizationManager.get_hair_style_by_id(style_id)
	if not hair_data:
		return
	
	current_hair_id = style_id
	var scene_to_load = hair_data.scene
	if not scene_to_load:
		var path = "res://scenes/character/hair/unified/%s.tscn" % style_id
		if ResourceLoader.exists(path):
			scene_to_load = load(path)
	
	if scene_to_load:
		var instance = scene_to_load.instantiate()
		hair_anchor.add_child(instance)
		if instance is HairBase:
			current_hair_instance = instance

# --- Glasses ---
func set_glasses(glasses_id: String) -> void:
	_set_eyes_visible(not _glasses_hide_eyes(glasses_id))
	_set_eye_whites_visible(glasses_id.is_empty() or glasses_id == "none")
	
	if current_glasses_id == glasses_id and current_glasses_instance != null:
		return
	
	# Remove old glasses
	if current_glasses_instance and is_instance_valid(current_glasses_instance):
		current_glasses_instance.queue_free()
		current_glasses_instance = null
	
	current_glasses_id = glasses_id
	
	if glasses_id == "none" or glasses_id == "":
		return
	
	var g_data = CustomizationManager.get_glasses_by_id(glasses_id)
	if g_data.is_empty():
		return
	
	var path: String = g_data.get("scene_path", "")
	if path == "" or not ResourceLoader.exists(path):
		return
	
	var scene = load(path)
	if scene:
		var instance = scene.instantiate()
		glasses_anchor.add_child(instance)
		current_glasses_instance = instance

func _glasses_hide_eyes(glasses_id: String) -> bool:
	if glasses_id.is_empty() or glasses_id == "none":
		return false
	var g_data: Dictionary = CustomizationManager.get_glasses_by_id(glasses_id)
	return bool(g_data.get("hides_eyes", false))

func _set_eyes_visible(is_visible: bool) -> void:
	if left_eye_root:
		left_eye_root.visible = is_visible
	if right_eye_root:
		right_eye_root.visible = is_visible

## Hides the white eye spheres while glasses are worn so they don't poke through the frames.
func _set_eye_whites_visible(is_visible: bool) -> void:
	if left_eye_white:
		left_eye_white.visible = is_visible
	if right_eye_white:
		right_eye_white.visible = is_visible

# --- Outfit / Wizard Robe Set ---
func set_outfit(outfit_id: String, house_name: String = "Gryffindor") -> void:
	var normalized_outfit := outfit_id if not outfit_id.is_empty() else "default"
	current_house = house_name

	if normalized_outfit == "wizard_robe":
		_set_default_body_visible(false)
		if leg_left:
			leg_left.material_override = robe_pants_material
		if leg_right:
			leg_right.material_override = robe_pants_material

		if current_outfit_id != "wizard_robe" or current_outfit_instance == null or not is_instance_valid(current_outfit_instance):
			_clear_outfit_instance()
			var robe_path := "res://scenes/character/outfits/wizard_robe.tscn"
			if ResourceLoader.exists(robe_path):
				var robe_scene: PackedScene = load(robe_path) as PackedScene
				if robe_scene:
					var robe_instance: Node3D = robe_scene.instantiate() as Node3D
					if robe_instance:
						outfit_anchor.add_child(robe_instance)
						current_outfit_instance = robe_instance
			current_outfit_id = "wizard_robe"

		if current_outfit_instance and current_outfit_instance.has_method("set_house"):
			current_outfit_instance.set_house(house_name)
		if current_outfit_instance and current_outfit_instance.has_method("set_skin_material"):
			current_outfit_instance.set_skin_material(skin_material)
	else:
		_clear_outfit_instance()
		current_outfit_id = "default"
		_set_default_body_visible(true)
		if leg_left:
			leg_left.material_override = null
		if leg_right:
			leg_right.material_override = null

func _set_default_body_visible(is_visible: bool) -> void:
	if body_mesh:
		body_mesh.visible = is_visible
	if arm_left:
		arm_left.visible = is_visible
	if arm_right:
		arm_right.visible = is_visible

func _clear_outfit_instance() -> void:
	if current_outfit_instance and is_instance_valid(current_outfit_instance):
		current_outfit_instance.queue_free()
	current_outfit_instance = null
