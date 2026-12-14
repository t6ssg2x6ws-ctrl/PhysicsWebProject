class_name GlassesBase
extends Node3D

## Base class for 3D glasses accessories.
## Manages frame and lens materials.

@export var frame_color: Color = Color(0.2, 0.2, 0.22, 1.0)
@export var lens_tint: Color = Color(0.8, 0.9, 1.0, 0.3)

var frame_material: StandardMaterial3D
var lens_material: StandardMaterial3D

func _ready() -> void:
	_setup_materials()
	_apply_materials(self)

func _setup_materials() -> void:
	frame_material = StandardMaterial3D.new()
	frame_material.albedo_color = frame_color
	frame_material.roughness = 0.4
	frame_material.metallic = 0.3
	frame_material.metallic_specular = 0.5
	
	lens_material = StandardMaterial3D.new()
	lens_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lens_material.albedo_color = lens_tint
	lens_material.roughness = 0.1
	lens_material.metallic_specular = 0.9

func _apply_materials(node: Node) -> void:
	if node is MeshInstance3D:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if node.name.begins_with("Lens"):
			node.material_override = lens_material
		else:
			node.material_override = frame_material
	for child in node.get_children():
		_apply_materials(child)
