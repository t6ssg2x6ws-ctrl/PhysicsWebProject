class_name CozyCharacter
extends Node3D
## Blender avatar shared by the editor and the live certificate viewport.

const MODEL := preload("res://assets/models/character/storybook_avatar.glb")
const VARIANTS := preload("res://assets/models/character/storybook_variants.glb")
const SKIN_SHADER := preload("res://assets/shaders/storybook_skin.gdshader")
const IRIS_SHADER := preload("res://assets/shaders/storybook_iris.gdshader")
const HAIR_SHADER := preload("res://assets/shaders/storybook_hair.gdshader")
const MODEL_SCALE := 0.66
const DEFAULT_SKIN := Color(0.96, 0.82, 0.74)
const DEFAULT_IRIS := Color(0.35, 0.22, 0.14)
const KAI_HAIR := Color(0.30, 0.07, 0.16)
const EYE_SCALES := {
	"round": Vector3.ONE, "almond": Vector3(1.04, 0.78, 1.0), "wide": Vector3(1.08, 1.12, 1.0),
	"doe": Vector3(0.93, 1.18, 1.0), "sleepy": Vector3(1.0, 0.37, 1.0),
}
const HOUSE_COLORS := {
	"Gryffindor": [Color("#762c3c"), Color("#b57a32")],
	"Hufflepuff": [Color("#b48a34"), Color("#352e2c")],
	"Ravenclaw": [Color("#30476f"), Color("#9c6441")],
	"Slytherin": [Color("#2b604d"), Color("#a8afb7")],
}

@export var auto_load_from_manager := true
@export var enable_idle_bob := true

@onready var body_root: Node3D = $BodyRoot

var avatar: Node3D
var head_mesh: MeshInstance3D
var left_eye_root: Node3D
var right_eye_root: Node3D
var mouth: MeshInstance3D
var mouth_variant: MeshInstance3D
var current_hair_instance: Node3D
var current_glasses_instance: Node3D
var current_hair_id := ""
var current_glasses_id := ""
var current_house := ""
var accessory_nodes: Dictionary = {}
var accessory_ids: Dictionary = {}

var _parts: Dictionary = {}
var _skin_materials: Dictionary = {}
var _iris_material: ShaderMaterial
var _hair_materials: Dictionary = {}
var _painted_skin: ShaderMaterial
var _robe_colors: Dictionary = {}
var _idle_time := 0.0


func _ready() -> void:
	avatar = MODEL.instantiate() as Node3D
	avatar.scale = Vector3.ONE * MODEL_SCALE
	body_root.add_child(avatar)
	for part in avatar.find_children("*", "MeshInstance3D", true, false):
		_parts[String(part.name)] = part

	var library := VARIANTS.instantiate()
	avatar.add_child(library)
	for part in library.find_children("*", "MeshInstance3D", true, false):
		_parts[String(part.name)] = part
		part.hide()

	head_mesh = _parts["Head"]
	left_eye_root = _make_eye_group("Left")
	right_eye_root = _make_eye_group("Right")
	mouth = _parts["Smile"]
	_prepare_materials()
	for id in ["PlumBuns", "GoldGlasses", "CrescentClip", "StarSticker", "CarvedWand"]:
		_parts[id].hide()

	if auto_load_from_manager:
		CustomizationManager.customization_changed.connect(apply_customization)
		apply_customization(CustomizationManager.current_data)


func _make_eye_group(side: String) -> Node3D:
	var group := Node3D.new()
	group.name = side + "Eye"
	avatar.add_child(group)
	var surface: MeshInstance3D = _parts["Eye" + side]
	group.global_position = surface.global_position
	for prefix in ["Eye", "Lids", "Lashes", "Shine"]:
		_parts[prefix + side].reparent(group, true)
	return group


func _prepare_materials() -> void:
	_painted_skin = ShaderMaterial.new()
	_painted_skin.shader = SKIN_SHADER
	for id in ["Head", "LidsLeft", "LidsRight"]:
		_parts[id].material_override = _painted_skin

	var skin: MeshInstance3D = _parts["Skin"]
	for surface in skin.mesh.get_surface_count():
		var original := skin.get_active_material(surface) as StandardMaterial3D
		var material := original.duplicate() as StandardMaterial3D
		material.vertex_color_use_as_albedo = false
		material.metallic_specular = 0.25
		skin.set_surface_override_material(surface, material)
		_skin_materials[material] = material.albedo_color

	_iris_material = ShaderMaterial.new()
	_iris_material.shader = IRIS_SHADER
	for id in ["EyeLeft", "EyeRight"]:
		_parts[id].material_override = _iris_material

	var uniform: MeshInstance3D = _parts["Uniform"]
	for surface in uniform.mesh.get_surface_count():
		var original := uniform.get_active_material(surface) as StandardMaterial3D
		if original.resource_name in ["HousePrimary", "HouseAccent"]:
			var material := original.duplicate() as StandardMaterial3D
			uniform.set_surface_override_material(surface, material)
			if not _robe_colors.has(original.resource_name):
				_robe_colors[original.resource_name] = []
			_robe_colors[original.resource_name].append(material)


func _prepare_hair(part: MeshInstance3D) -> void:
	var colors: Array[ShaderMaterial] = []
	for surface in part.mesh.get_surface_count():
		var original := part.get_active_material(surface) as StandardMaterial3D
		var material := ShaderMaterial.new()
		material.shader = HAIR_SHADER
		material.set_shader_parameter("base_color", original.albedo_color)
		if original.albedo_texture != null:
			material.set_shader_parameter("use_detail", true)
			material.set_shader_parameter("strand_detail", original.albedo_texture)
		part.set_surface_override_material(surface, material)
		colors.append(material)
	_hair_materials[part] = colors


func apply_customization(data: CharacterCustomizationData) -> void:
	if data == null:
		return

	var skin_ratio := Color(
		data.skin_color.r / DEFAULT_SKIN.r,
		data.skin_color.g / DEFAULT_SKIN.g,
		data.skin_color.b / DEFAULT_SKIN.b,
		1.0
	)
	for material: StandardMaterial3D in _skin_materials:
		material.albedo_color = _skin_materials[material] * skin_ratio
	var linear_skin := data.skin_color.srgb_to_linear()
	var linear_reference := DEFAULT_SKIN.srgb_to_linear()
	_painted_skin.set_shader_parameter("tone_srgb", Vector3(skin_ratio.r, skin_ratio.g, skin_ratio.b))
	_painted_skin.set_shader_parameter("tone_linear", Vector3(
		linear_skin.r / linear_reference.r, linear_skin.g / linear_reference.g, linear_skin.b / linear_reference.b))
	_iris_material.set_shader_parameter("iris_color", data.eye_color)
	_iris_material.set_shader_parameter("recolor", data.eye_color.to_html() != DEFAULT_IRIS.to_html())
	_set_eyes(data.eye_type_id)
	_set_nose(data.nose_type_id)
	_set_mouth(data.mouth_type_id)
	_set_hair(data.hair_style_id, data.hair_color)
	_set_glasses(data.glasses_id)
	_set_house(data.house)

	_set_accessory(&"hair", data.hair_accessory_id, "moon_clip", "CrescentClip")
	_set_accessory(&"sticker", data.face_sticker_id, "star", "StarSticker")
	_set_accessory(&"wand", data.wand_id, "elder", "CarvedWand")
	if data.hair_accessory_id == "headband":
		_tint_headband()


func _set_eyes(id: String) -> void:
	left_eye_root.scale = EYE_SCALES.get(id, Vector3.ONE)
	right_eye_root.scale = Vector3(1.0, 0.13, 1.0) if id == "wink" else left_eye_root.scale


func _set_nose(id: String) -> void:
	for index in head_mesh.get_blend_shape_count():
		head_mesh.set_blend_shape_value(index, 1.0 if head_mesh.mesh.get_blend_shape_name(index) == id else 0.0)
	if _parts.has("Nostrils"):
		_parts["Nostrils"].visible = id != "none"
		_parts["Nostrils"].position.z = {"petite": -0.014, "wide": 0.010}.get(id, 0.0)


func _set_mouth(id: String) -> void:
	if mouth_variant != null:
		mouth_variant.hide()
	mouth_variant = _parts.get("mouth_" + id)
	mouth.visible = mouth_variant == null
	if mouth_variant != null:
		mouth_variant.show()
		return
	mouth.scale = Vector3.ONE
	mouth.rotation.z = 0.0
	match id:
		"gentle":
			mouth.scale = Vector3(0.74, 0.67, 1.0)
		"grin":
			mouth.scale = Vector3(1.22, 1.30, 1.0)
		"smirk":
			mouth.rotation.z = 0.21


func _set_hair(id: String, color: Color) -> void:
	if current_hair_id != id:
		if current_hair_instance != null:
			current_hair_instance.hide()
		current_hair_id = id
		current_hair_instance = _parts.get("PlumBuns" if id == "hair_space_buns" else id)
		if current_hair_instance != null:
			current_hair_instance.show()
	if current_hair_instance == null:
		return
	if not _hair_materials.has(current_hair_instance):
		_prepare_hair(current_hair_instance)
	for material: ShaderMaterial in _hair_materials[current_hair_instance]:
		material.set_shader_parameter("hair_color", color)
		material.set_shader_parameter("recolor", id != "hair_space_buns" or color.to_html() != KAI_HAIR.to_html())


func _set_glasses(id: String) -> void:
	if current_glasses_id == id:
		return
	if current_glasses_instance != null:
		current_glasses_instance.hide()
	current_glasses_id = id
	current_glasses_instance = _parts.get("GoldGlasses" if id == "gold_round" else id)
	if current_glasses_instance != null:
		current_glasses_instance.show()
	var style := CustomizationManager.get_glasses_by_id(id)
	var show_eyes := not bool(style.get("hides_eyes", false))
	left_eye_root.visible = show_eyes
	right_eye_root.visible = show_eyes


func _set_house(house: String) -> void:
	current_house = house if HOUSE_COLORS.has(house) else "Gryffindor"
	var palette: Array = HOUSE_COLORS[current_house]
	for index in 2:
		var slot := "HousePrimary" if index == 0 else "HouseAccent"
		for material: StandardMaterial3D in _robe_colors.get(slot, []):
			material.albedo_color = palette[index]


func _set_accessory(slot: StringName, id: String, modeled_id: String, mesh_id: String) -> void:
	if accessory_ids.get(slot) == id:
		return
	accessory_ids[slot] = id
	var old: MeshInstance3D = accessory_nodes.get(slot)
	if old != null:
		old.hide()
	accessory_nodes.erase(slot)
	var part: MeshInstance3D = _parts.get(mesh_id if id == modeled_id else id)
	if id != "none" and part != null:
		part.show()
		accessory_nodes[slot] = part


func _tint_headband() -> void:
	var headband: MeshInstance3D = _parts["headband"]
	if headband.material_override == null:
		headband.material_override = headband.get_active_material(0).duplicate()
	headband.material_override.albedo_color = HOUSE_COLORS[current_house][0]


func _process(delta: float) -> void:
	if enable_idle_bob:
		_idle_time += delta
		body_root.position.y = sin(_idle_time * 2.2) * 0.012
