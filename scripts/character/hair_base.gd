class_name HairBase
extends Node3D

## Base class for 3D hair styles.
## Automatically propagates hair color to all child mesh instances or a designated material.

@export var hair_material: StandardMaterial3D

func _ready() -> void:
	if not hair_material:
		hair_material = StandardMaterial3D.new()
		hair_material.roughness = 0.65
		hair_material.metallic_specular = 0.2
		# Apply unique material instance to children
		_apply_material_to_children(self, hair_material)

func set_hair_color(c: Color) -> void:
	if hair_material:
		hair_material.albedo_color = c
	else:
		_tint_children(self, c)

func _apply_material_to_children(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		node.material_override = mat
	for child in node.get_children():
		_apply_material_to_children(child, mat)

func _tint_children(node: Node, c: Color) -> void:
	if node is MeshInstance3D:
		var mat = node.get_active_material(0)
		if mat is StandardMaterial3D:
			mat.albedo_color = c
	for child in node.get_children():
		_tint_children(child, c)
