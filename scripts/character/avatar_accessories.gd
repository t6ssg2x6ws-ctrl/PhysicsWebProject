extends RefCounted
## Builds the original 3D add-ons used by the editor and certificate portrait.

static func make_glasses(style: String) -> Node3D:
	var frames := Node3D.new()
	var colors := {"gold_round": Color("#d3a64e"), "cat_eye": Color("#743350"),
		"hexagon": Color("#ab6b43"), "aviator": Color("#b4bdca")}
	var metal := _material(colors.get(style, Color("#21202a")))
	metal.metallic = 0.45
	var edges := 6 if style == "hexagon" else 24
	for side in [-1.0, 1.0]:
		var center := Vector3(side * 0.17, 0.0, 0.025)
		for index in edges:
			var a := _rim_point(TAU * index / edges, side, style)
			var b := _rim_point(TAU * (index + 1) / edges, side, style)
			_rod(frames, center + a, center + b, 0.009, 0.009, metal)
		_rod(frames, Vector3(side * 0.277, 0.024, 0.019),
			Vector3(side * 0.373, 0.024, -0.20), 0.008, 0.008, metal)
	_rod(frames, Vector3(-0.069, 0.025, 0.025), Vector3(0.069, 0.025, 0.025), 0.009, 0.009, metal)
	if style == "aviator":
		_rod(frames, Vector3(-0.095, 0.072, 0.022), Vector3(0.095, 0.072, 0.022), 0.007, 0.007, metal)
	return frames


static func _rim_point(angle: float, side: float, style: String) -> Vector3:
	var x := cos(angle)
	var y := sin(angle)
	match style:
		"cat_eye":
			y = y * 0.78 + 0.44 * maxf(0.0, side * x) * (0.55 + y * 0.45)
		"aviator":
			x *= 0.89 + 0.25 * y
			y *= 0.93
	return Vector3(x * 0.107, y * 0.102, 0.0)


static func make_hair_accessory(style: String, house_color: Color) -> Node3D:
	var accessory := Node3D.new()
	var gold := _material(Color("#edb84a"))
	var position := Vector3(-0.30, 0.28, 0.32)
	match style:
		"bow":
			var velvet := _material(Color("#b73e65"))
			for side in [-1.0, 1.0]:
				var lobe := _sphere(accessory, position + Vector3(side * 0.063, side * -0.016, 0), Vector3(0.076, 0.047, 0.030), velvet)
				lobe.rotation.z = side * 0.28
			_sphere(accessory, position + Vector3(0, 0, 0.02), Vector3(0.035, 0.033, 0.03), gold)
		"star_clip", "moon_clip":
			_rod(accessory, position + Vector3(-0.073, -0.03, 0), position + Vector3(0.073, 0.03, 0),
				0.012, 0.012, _material(Color("#653949")))
			var shape := "star" if style == "star_clip" else "moon"
			_decal(accessory, shape, position + Vector3(0, 0, 0.018), 0.075, gold)
		"flower":
			var ivory := _material(Color("#fff4d3"))
			for index in 6:
				var angle := TAU * index / 6.0
				var petal := _sphere(accessory, position + Vector3(cos(angle), sin(angle), 0) * 0.044,
					Vector3(0.032, 0.021, 0.014), ivory)
				petal.rotation.z = angle
			_sphere(accessory, position + Vector3(0, 0, 0.02), Vector3(0.028, 0.028, 0.015), gold)
		"headband":
			var band := _material(house_color.lightened(0.20))
			for index in 24:
				var a := PI * index / 24.0
				var b := PI * (index + 1) / 24.0
				_rod(accessory, Vector3(0.46 * cos(a), 0.045 + 0.40 * sin(a), 0.20),
					Vector3(0.46 * cos(b), 0.045 + 0.40 * sin(b), 0.20), 0.024, 0.024, band)
	return accessory


static func make_sticker(style: String) -> Node3D:
	var sticker := Node3D.new()
	var colors := {"star": Color("#ffc957"), "heart": Color("#e55286"),
		"lightning": Color("#ba6548"), "moon": Color("#c5b2f1")}
	if style == "freckles":
		var freckles := _material(Color("#98553e"))
		for side in [-1.0, 1.0]:
			for index in 3:
				_sphere(sticker, Vector3(side * (0.148 + index * 0.025), -0.069 - (index % 2) * 0.017, 0.050 - index * 0.013),
					Vector3(0.009, 0.008, 0.004), freckles)
	elif style == "lightning":
		_decal(sticker, style, Vector3(0.104, 0.205, 0.022), 0.047, _material(colors[style]))
	elif colors.has(style):
		_decal(sticker, style, Vector3(0.235, -0.076, 0.015), 0.045, _material(colors[style]))
	return sticker


static func make_wand(style: String) -> Node3D:
	var wand := Node3D.new()
	# Tilt the wand away from the face and bring the grip in front of the cuff.
	wand.position = Vector3(0.48, 0.285, 0.16)
	wand.rotation = Vector3(0.10, 0.0, -0.08)
	var woods := {"holly": Color("#644233"), "elder": Color("#704735"), "vine": Color("#503146"),
		"willow": Color("#be8757"), "hawthorn": Color("#342929")}
	var wood := _material(woods.get(style, Color.SADDLE_BROWN))
	var trim := _material(Color("#d7a849") if style == "holly" else wood.albedo_color.lightened(0.42))
	_rod(wand, Vector3(0, -0.08, 0), Vector3(0, 0.57, 0), 0.024, 0.006, wood)
	_rod(wand, Vector3(0, -0.10, 0), Vector3(0, 0.09, 0), 0.032, 0.025, trim)
	match style:
		"elder":
			for y in [0.10, 0.21, 0.31, 0.40]:
				_sphere(wand, Vector3(0, y, 0), Vector3(0.027, 0.039, 0.027), wood)
		"vine":
			for index in 5:
				var y := 0.10 + index * 0.072
				var side := 1.0 if index % 2 == 0 else -1.0
				_rod(wand, Vector3(0, y, 0.01), Vector3(side * 0.023, y + 0.034, 0.016), 0.010, 0.004, trim)
		"willow":
			_sphere(wand, Vector3(0, -0.09, 0), Vector3(0.038, 0.039, 0.038), wood)
		"hawthorn":
			for y in [0.00, 0.05, 0.10]:
				_rod(wand, Vector3(0, y, 0), Vector3(0, y + 0.015, 0), 0.035, 0.035, wood)
	return wand


static func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.68
	return material


static func _sphere(parent: Node3D, center: Vector3, radii: Vector3, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 16
	mesh.rings = 8
	var instance := _add_mesh(parent, mesh, center, material)
	instance.scale = radii * 2.0
	return instance


static func _rod(parent: Node3D, start: Vector3, finish: Vector3, base: float, tip: float, material: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = base
	mesh.top_radius = tip
	mesh.height = start.distance_to(finish)
	mesh.radial_segments = 8
	var instance := _add_mesh(parent, mesh, (start + finish) * 0.5, material)
	instance.quaternion = Quaternion(Vector3.UP, (finish - start).normalized())


static func _decal(parent: Node3D, shape: String, center: Vector3, radius: float, material: StandardMaterial3D) -> void:
	var outline := PackedVector2Array()
	match shape:
		"star":
			for i in 10:
				var angle := PI * 0.5 + TAU * i / 10.0
				var size := 1.0 if i % 2 == 0 else 0.43
				outline.append(Vector2(cos(angle), sin(angle)) * size)
		"heart":
			outline = PackedVector2Array([Vector2(0, -1), Vector2(-0.95, 0.05), Vector2(-0.86, 0.62),
				Vector2(-0.48, 0.85), Vector2(0, 0.56), Vector2(0.48, 0.85), Vector2(0.86, 0.62), Vector2(0.95, 0.05)])
		"lightning":
			outline = PackedVector2Array([Vector2(-0.10, 1), Vector2(0.71, 1), Vector2(0.20, 0.22),
				Vector2(0.73, 0.22), Vector2(-0.48, -1), Vector2(-0.17, -0.14), Vector2(-0.65, -0.14)])
		"moon":
			for i in 13:
				var angle := lerpf(0.92, TAU - 0.92, i / 12.0)
				outline.append(Vector2(cos(angle), sin(angle)))
			for i in range(1, 10):
				var y := lerpf(-sin(0.92), sin(0.92), i / 10.0)
				outline.append(Vector2(-0.18 + 0.78 * pow(absf(y) / sin(0.92), 2.0), y))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in Geometry2D.triangulate_polygon(outline):
		var point := outline[index] * radius
		surface.set_normal(Vector3.BACK)
		surface.add_vertex(Vector3(point.x, point.y, 0.0))
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_add_mesh(parent, surface.commit(), center, material)


static func _add_mesh(parent: Node3D, mesh: Mesh, center: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = center
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance
