extends Node3D

const STONE := preload("res://assets/materials/mat_stone_wall.tres")
const BRASS := preload("res://assets/materials/mat_aged_brass.tres")
const OAK := preload("res://assets/materials/mat_oak_wood.tres")
const HALF_WIDTH := 1.6
const SPRING := 2.72
const PEAK := 4.15
const SEGMENTS := 16


func build(left_hinge: Node3D) -> Node3D:
	left_hinge.position.x = -HALF_WIDTH
	var right_hinge := Node3D.new()
	right_hinge.name = "RightDoorPivot"
	right_hinge.position.x = HALF_WIDTH
	get_parent().add_child(right_hinge)
	var walnut := OAK.duplicate() as StandardMaterial3D
	walnut.albedo_color = Color("806557")
	walnut.normal_scale = 0.38
	_build_leaf(left_hinge, 1.0, walnut)
	_build_leaf(right_hinge, -1.0, walnut)
	_build_surround()
	return right_hinge


func _build_leaf(hinge: Node3D, side: float, walnut: Material) -> void:
	var leaf := StaticBody3D.new()
	leaf.name = "GrandDoorLeaf"
	hinge.add_child(leaf)
	var outline := PackedVector2Array([Vector2(0, 0.02), Vector2(side * 1.582, 0.02)])
	for i in range(SEGMENTS, -1, -1):
		var t := float(i) / SEGMENTS
		outline.append(Vector2(side * 1.582 * pow(t, 1.8), lerpf(SPRING, PEAK, t)))
	_add_prism(leaf, outline, -0.095, 0.095, walnut)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(HALF_WIDTH, SPRING, 0.20)
	collision.shape = shape
	collision.position = Vector3(side * HALF_WIDTH / 2.0, SPRING / 2.0, 0)
	leaf.add_child(collision)

	var trim := PackedVector2Array([
		Vector2(side * 1.46, 3.84), Vector2(side * 1.46, 0.16),
		Vector2(side * 0.14, 0.16), Vector2(side * 0.14, SPRING),
	])
	for i in range(1, SEGMENTS + 1):
		var t := float(i) / SEGMENTS
		trim.append(Vector2(side * (0.14 + 1.32 * pow(t, 1.8)), lerpf(SPRING, 3.84, t)))
	_add_trim(leaf, trim, 0.112, 0.022, BRASS)
	var tracery := PackedVector2Array()
	for i in range(21):
		var t := float(i) / 20.0
		tracery.append(Vector2(side * (0.2 + t * 1.2), 0.23 + 2.9 * pow(sin(PI * t), 1.05)))
	_add_trim(leaf, tracery, 0.115, 0.022, BRASS)
	_add_trim(leaf, PackedVector2Array([Vector2(side * 0.8, 0.18), Vector2(side * 0.8, 3.12)]),
		0.11, 0.015, BRASS)

	# Each leaf carries its half of the seal when the doors swing apart.
	var half_seal := PackedVector2Array()
	for i in range(25):
		var angle := PI * float(i) / 24.0
		half_seal.append(Vector2(side * (1.565 - sin(angle) * 0.31), 1.92 + cos(angle) * 0.31))
	_add_trim(leaf, half_seal, 0.134, 0.046, BRASS)
	var serpent := PackedVector2Array()
	for i in range(25):
		var t := float(i) / 24.0
		serpent.append(Vector2(side * (1.54 - absf(sin(TAU * t)) * 0.20), lerpf(1.69, 2.15, t)))
	_add_trim(leaf, serpent, 0.143, 0.037, BRASS)


func _build_surround() -> void:
	var limestone := StandardMaterial3D.new()
	limestone.albedo_color = Color("80776b")
	limestone.roughness = 0.94
	# Stone spandrels fill the gap between the pointed arch and the lintel.
	for side: float in [-1.0, 1.0]:
		var wing := PackedVector2Array([Vector2(side * HALF_WIDTH, 4.3), Vector2(0, 4.3)])
		for i in range(SEGMENTS, -1, -1):
			var t := float(i) / SEGMENTS
			wing.append(Vector2(side * HALF_WIDTH * (1.0 - pow(t, 1.8)), lerpf(SPRING, PEAK, t)))
		_add_prism(self, wing, -0.25, 0.25, STONE).create_trimesh_collision()
	_add_arch_band(HALF_WIDTH, PEAK, 0.34, 0.29, 0.48, limestone)
	_add_arch_band(1.64, 4.18, 0.069, 0.48, 0.54, limestone)
	_add_arch_band(1.83, 4.37, 0.036, 0.48, 0.51, BRASS)
	for side: float in [-1.0, 1.0]:
		var column := CylinderMesh.new()
		column.top_radius = 0.078
		column.bottom_radius = 0.099
		column.height = SPRING - 0.31
		column.radial_segments = 12
		_attach_mesh(self, column, limestone).position = Vector3(side * 1.79, SPRING / 2.0, 0.48)
		_add_plinth(Vector3(side * 1.77, 0.13, 0.38), Vector3(0.43, 0.26, 0.44), limestone)
		_add_plinth(Vector3(side * 1.77, SPRING - 0.04, 0.38), Vector3(0.40, 0.13, 0.44), limestone)


func _add_arch_band(width: float, height: float, thickness: float, back: float, front: float, material: Material) -> void:
	var band := _arch_outline(width + thickness, height + thickness)
	var inner := _arch_outline(width, height)
	inner.reverse()
	band.append_array(inner)
	_add_prism(self, band, back, front, material)


func _arch_outline(width: float, height: float) -> PackedVector2Array:
	var outline := PackedVector2Array([Vector2(-width, 0)])
	for i in range(SEGMENTS * 2 + 1):
		var signed_t := 1.0 - float(i) / SEGMENTS
		var t := 1.0 - absf(signed_t)
		outline.append(Vector2(-signf(signed_t) * width * (1.0 - pow(t, 1.8)), lerpf(SPRING, height, t)))
	outline.append(Vector2(width, 0))
	return outline


func _add_trim(parent: Node3D, line: PackedVector2Array, z: float, width: float, material: Material) -> void:
	var front_edge := PackedVector2Array()
	var back_edge := PackedVector2Array()
	for i in range(line.size()):
		var tangent := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		var perpendicular := Vector2(-tangent.y, tangent.x) * width / 2.0
		front_edge.append(line[i] + perpendicular)
		back_edge.append(line[i] - perpendicular)
	# A strip of quads avoids triangulating an entire curved inlay.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(line.size() - 1):
		_add_face(surface, front_edge[i], back_edge[i], front_edge[i + 1], z, Vector3.BACK)
		_add_face(surface, front_edge[i + 1], back_edge[i], back_edge[i + 1], z, Vector3.BACK)
	_attach_mesh(parent, surface.commit(), material)


func _add_prism(parent: Node3D, outline: PackedVector2Array, back: float, front: float, material: Material) -> MeshInstance3D:
	var indices := Geometry2D.triangulate_polygon(outline)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, indices.size(), 3):
		var a := outline[indices[i]]
		var b := outline[indices[i + 1]]
		var c := outline[indices[i + 2]]
		_add_face(surface, a, b, c, front, Vector3.BACK)
		_add_face(surface, a, b, c, back, Vector3.FORWARD)
	var clockwise := Geometry2D.is_polygon_clockwise(outline)
	for i in range(outline.size()):
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var edge := (b - a).normalized()
		var normal := Vector3(edge.y, -edge.x, 0)
		if clockwise:
			normal = -normal
		_add_triangle(surface, Vector3(a.x, a.y, back), Vector3(b.x, b.y, back),
			Vector3(a.x, a.y, front), normal)
		_add_triangle(surface, Vector3(b.x, b.y, back), Vector3(b.x, b.y, front),
			Vector3(a.x, a.y, front), normal)
	return _attach_mesh(parent, surface.commit(), material)


func _add_face(surface: SurfaceTool, a: Vector2, b: Vector2, c: Vector2, z: float, normal: Vector3) -> void:
	_add_triangle(surface, Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), Vector3(c.x, c.y, z), normal)


func _add_triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3) -> void:
	var vertices: Array[Vector3] = [a, b, c]
	if (c - a).cross(b - a).dot(normal) <= 0.0:
		vertices = [a, c, b]
	for vertex: Vector3 in vertices:
		surface.set_normal(normal)
		surface.set_uv(Vector2(vertex.x + vertex.z, -vertex.y + vertex.z) * 0.48)
		surface.add_vertex(vertex)


func _add_plinth(center: Vector3, size: Vector3, material: Material) -> void:
	var box := BoxMesh.new()
	box.size = size
	_attach_mesh(self, box, material).position = center


func _attach_mesh(parent: Node3D, mesh: Mesh, material: Material) -> MeshInstance3D:
	var geometry := MeshInstance3D.new()
	geometry.mesh = mesh
	geometry.material_override = material
	parent.add_child(geometry)
	return geometry
