extends Node3D

const OAK := preload("res://assets/materials/mat_oak_wood.tres")
const BRASS := preload("res://assets/materials/mat_aged_brass.tres")
const SILVER := preload("res://assets/materials/mat_silver.tres")
const PAPER := preload("res://assets/materials/mat_parchment.tres")
const BOOKSHELF := preload("res://scenes/props/bookshelf.tscn")
const BOOK_COVERS := [
	preload("res://assets/materials/mat_gryffindor.tres"),
	preload("res://assets/materials/mat_slytherin.tres"),
	preload("res://assets/materials/mat_ravenclaw.tres"),
	OAK,
]


func _ready() -> void:
	name = "LobbyFurnishings"
	_build_gryffindor_bench()
	_build_slytherin_cabinet()
	_build_ravenclaw_lectern()
	_build_hufflepuff_bench()
	_build_herb_drying_cabinet()
	_build_reading_nook()
	_build_bookcase()
	_build_writing_desk()
	_build_title_wall()


func _velvet() -> StandardMaterial3D:
	var velvet := StandardMaterial3D.new()
	velvet.albedo_color = Color("601d31")
	velvet.roughness = 0.96
	velvet.rim_enabled = true
	velvet.rim = 0.23
	return velvet


func _build_gryffindor_bench() -> void:
	var bench := _body("GryffindorBench", Vector3(-4.23, 0, 1.55), PI / 2.0, Vector3(1.65, 1.22, 0.78))
	var velvet := _velvet()
	_box(bench, Vector3(0, 0.33, 0), Vector3(1.63, 0.23, 0.71), OAK)
	_box(bench, Vector3(0, 0.45, 0.05), Vector3(1.47, 0.035, 0.64), BRASS)
	_box(bench, Vector3(0, 0.77, -0.31), Vector3(1.60, 0.72, 0.16), OAK)
	_round(bench, Vector3(0, 0.83, -0.22), Vector3(0.76, 0.31, 0.13), velvet)
	_round(bench, Vector3(0, 0.50, 0.05), Vector3(0.73, 0.115, 0.31), velvet)
	for side: float in [-1.0, 1.0]:
		for z: float in [-0.30, 0.30]:
			_box(bench, Vector3(side * 0.76, 0.41, z), Vector3(0.14, 0.82, 0.14), OAK)
		_box(bench, Vector3(side * 0.76, 0.78, 0), Vector3(0.16, 0.073, 0.76), OAK)
		_round(bench, Vector3(side * 0.76, 0.84, 0.29), Vector3.ONE * 0.061, BRASS)
	var throw_cloth := _box(bench, Vector3(0.45, 0.82, -0.092), Vector3(0.37, 0.49, 0.035), BOOK_COVERS[0])
	throw_cloth.rotation.z = 0.10
	for y: float in [-0.17, 0.16]:
		_box(throw_cloth, Vector3(0, y, 0.019), Vector3(0.37, 0.029, 0.007), BRASS)

	var trunk := _body("GryffindorTrunk", Vector3(-4.34, 0, 2.51), PI / 2.0, Vector3(0.37, 0.41, 0.48))
	_box(trunk, Vector3(0, 0.18, 0), Vector3(0.37, 0.34, 0.48), OAK)
	_box(trunk, Vector3(0, 0.37, 0), Vector3(0.39, 0.08, 0.50), OAK)
	for x: float in [-0.14, 0.14]:
		_box(trunk, Vector3(x, 0.22, 0.249), Vector3(0.022, 0.33, 0.012), BRASS)
		_box(trunk, Vector3(x, 0.416, 0), Vector3(0.022, 0.012, 0.50), BRASS)
	_box(trunk, Vector3(0, 0.30, 0.255), Vector3(0.08, 0.09, 0.025), BRASS)
	_light(bench, Vector3(0, 1.28, 0.52), Color("ffb681"), 0.65, 2.3)


func _build_reading_nook() -> void:
	var velvet := _velvet()
	var chair := _body("SharedWingbackChair", Vector3(-4.02, 0, 3.55), 1.02, Vector3(1.13, 1.58, 1.03))
	_box(chair, Vector3(0, 0.34, 0), Vector3(0.99, 0.22, 0.91), OAK)
	_round(chair, Vector3(0, 0.50, 0.07), Vector3(0.49, 0.13, 0.43), velvet)
	_round(chair, Vector3(0, 0.98, -0.34), Vector3(0.54, 0.60, 0.17), velvet)
	for side: float in [-1.0, 1.0]:
		for z: float in [-0.33, 0.34]:
			_cylinder(chair, Vector3(side * 0.40, 0.17, z), 0.075, 0.34, OAK)
		_round(chair, Vector3(side * 0.46, 0.68, 0.02), Vector3(0.13, 0.19, 0.47), velvet)
		_round(chair, Vector3(side * 0.41, 1.19, -0.23), Vector3(0.15, 0.32, 0.22), velvet)
		_round(chair, Vector3(side * 0.46, 0.72, 0.46), Vector3.ONE * 0.047, BRASS)

	var table := _body("SharedReadingTable", Vector3(-4.18, 0, 4.53), 0, Vector3(0.59, 0.65, 0.59))
	_cylinder(table, Vector3(0, 0.62, 0), 0.31, 0.08, OAK)
	_cylinder(table, Vector3(0, 0.58, 0), 0.29, 0.022, BRASS)
	_cylinder(table, Vector3(0, 0.31, 0), 0.065, 0.56, OAK)
	_cylinder(table, Vector3(0, 0.053, 0), 0.23, 0.106, OAK)
	for i in range(2):
		var book := _box(table, Vector3(0.08, 0.69 + i * 0.064, 0.07),
			Vector3(0.27, 0.062, 0.21), BOOK_COVERS[i])
		book.rotation.y = i * 0.15 - 0.12
		_box(book, Vector3(0, 0, 0.104), Vector3(0.24, 0.04, 0.012), PAPER)
	_cylinder(table, Vector3(-0.12, 0.68, -0.11), 0.12, 0.04, BRASS)
	_cylinder(table, Vector3(-0.12, 0.84, -0.11), 0.022, 0.30, BRASS)
	var green_glass := StandardMaterial3D.new()
	green_glass.albedo_color = Color("1d7043")
	green_glass.emission_enabled = true
	green_glass.emission = Color("437b33")
	green_glass.emission_energy_multiplier = 0.65
	_round(table, Vector3(-0.12, 1.0, -0.11), Vector3(0.22, 0.083, 0.13), green_glass)
	_light(table, Vector3(-0.12, 0.93, -0.05), Color("ffd386"), 0.75, 2.4)


func _build_bookcase() -> void:
	var case := _body("ReadingBookcase", Vector3(-4.63, 0, 7.93), PI / 2.0, Vector3(2.10, 3.20, 0.62))
	_box(case, Vector3(0, 1.6, -0.27), Vector3(2.12, 3.17, 0.08), OAK)
	for x: float in [-1.0, 1.0]:
		_box(case, Vector3(x, 1.6, 0), Vector3(0.13, 3.19, 0.58), OAK)
	for row in range(5):
		var y := 0.24 + row * 0.57
		_box(case, Vector3(0, y, 0), Vector3(2.08, 0.075, 0.57), OAK)
		for i in range(12):
			var x := -0.82 + i * 0.147
			var height := 0.29 + 0.035 * ((i * 5 + row * 3) % 6)
			var book := _box(case, Vector3(x, y + 0.04 + height / 2, -0.03),
				Vector3(0.126, height, 0.31), BOOK_COVERS[(i + row * 3) % BOOK_COVERS.size()])
			if i % 3 == 0:
				_box(book, Vector3(0, height * 0.25, 0.156), Vector3(0.095, 0.018, 0.009), BRASS)
	_box(case, Vector3(0, 3.12, 0.03), Vector3(2.24, 0.18, 0.65), OAK)
	_box(case, Vector3(0, 2.69, 0.33), Vector3(2.02, 0.034, 0.034), BRASS)
	var ladder := StaticBody3D.new()
	ladder.name = "LibraryLadder"
	ladder.position = Vector3(0.65, 1.30, 0.59)
	ladder.rotation.x = -0.19
	case.add_child(ladder)
	for x: float in [-0.20, 0.20]:
		_box(ladder, Vector3(x, 0, 0), Vector3(0.065, 2.64, 0.089), OAK)
	for i in range(7):
		_box(ladder, Vector3(0, -1.06 + i * 0.36, 0), Vector3(0.43, 0.045, 0.09), OAK)
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.48, 2.64, 0.10)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	ladder.add_child(collision)
	_light(case, Vector3(-0.3, 2.75, 0.75), Color("ffca85"), 0.8, 3.1)


func _build_writing_desk() -> void:
	var desk := _body("SharedWritingDesk", Vector3(4.23, 0, 3.71), -1.30, Vector3(1.88, 1.02, 0.87))
	_box(desk, Vector3(0, 0.88, 0), Vector3(1.88, 0.17, 0.87), OAK)
	_box(desk, Vector3(0, 0.8, 0.37), Vector3(1.64, 0.22, 0.11), OAK)
	_box(desk, Vector3(0, 0.89, 0.438), Vector3(1.66, 0.026, 0.022), BRASS)
	for x: float in [-0.75, 0.75]:
		for z: float in [-0.29, 0.29]:
			_cylinder(desk, Vector3(x, 0.38, z), 0.084, 0.76, OAK)
			_cylinder(desk, Vector3(x, 0.12, z), 0.094, 0.035, BRASS)
	var book_rest := _box(desk, Vector3(-0.12, 1.03, 0.0), Vector3(0.76, 0.045, 0.48), OAK)
	book_rest.rotation.x = 0.32
	for side: float in [-1.0, 1.0]:
		var page := _box(book_rest, Vector3(side * 0.161, 0.041, 0), Vector3(0.31, 0.036, 0.41), PAPER)
		page.rotation.z = side * 0.11
	_cylinder(desk, Vector3(0.64, 1.0, -0.21), 0.15, 0.055, BRASS)
	_cylinder(desk, Vector3(0.64, 1.18, -0.21), 0.027, 0.35, BRASS)
	var amber := StandardMaterial3D.new()
	amber.albedo_color = Color("ffe5ad")
	amber.emission_enabled = true
	amber.emission = Color("ffc978")
	amber.emission_energy_multiplier = 1.25
	_round(desk, Vector3(0.64, 1.39, -0.21), Vector3(0.17, 0.083, 0.17), amber)
	_light(desk, Vector3(0.64, 1.45, -0.17), Color("ffcb88"), 0.9, 2.3)
	var ink := StandardMaterial3D.new()
	ink.albedo_color = Color("302638")
	ink.roughness = 0.21
	_cylinder(desk, Vector3(0.35, 1.02, 0.13), 0.063, 0.11, ink)
	var quill := Node3D.new()
	quill.position = Vector3(0.35, 1.04, 0.13)
	quill.rotation.z = -0.41
	desk.add_child(quill)
	_cylinder(quill, Vector3(0, 0.15, 0), 0.009, 0.29, BRASS)
	_round(quill, Vector3(0.028, 0.25, 0), Vector3(0.046, 0.14, 0.013), PAPER)
	var scrolls := Node3D.new()
	scrolls.position = Vector3(-0.62, 1.02, 0.22)
	scrolls.rotation.z = PI / 2.0
	desk.add_child(scrolls)
	for z: float in [0.0, 0.10]:
		_cylinder(scrolls, Vector3(0, 0, z), 0.044, 0.27, PAPER)
		_cylinder(scrolls, Vector3(0, 0, z), 0.046, 0.024, BOOK_COVERS[0])
	var armillary := Vector3(-0.63, 1.33, -0.19)
	_cylinder(desk, armillary - Vector3(0, 0.28, 0), 0.12, 0.15, BRASS)
	for i in range(3):
		var ring := TorusMesh.new()
		ring.inner_radius = 0.18 - i * 0.022
		ring.outer_radius = ring.inner_radius + 0.014
		var orbit := _place_mesh(desk, ring, armillary, BRASS)
		orbit.rotation = Vector3(0.41 * i, i * 0.65, 0.92 * i)
	_round(desk, armillary, Vector3.ONE * 0.045, BRASS)


func _build_slytherin_cabinet() -> void:
	var cabinet := _body("SlytherinCurioCabinet", Vector3(4.42, 0, 1.55), -PI / 2.0, Vector3(1.64, 1.24, 0.61))
	var walnut := OAK.duplicate() as StandardMaterial3D
	walnut.albedo_color = Color("756457")
	_box(cabinet, Vector3(0, 0.22, 0), Vector3(1.60, 0.27, 0.58), walnut)
	_box(cabinet, Vector3(0, 0.77, -0.27), Vector3(1.55, 0.89, 0.064), walnut)
	for x: float in [-0.78, -0.27, 0.27, 0.78]:
		_box(cabinet, Vector3(x, 0.63, 0), Vector3(0.076, 1.18, 0.57), walnut)
	for y: float in [0.34, 0.72, 1.17]:
		_box(cabinet, Vector3(0, y, 0), Vector3(1.63, 0.06, 0.59), walnut)
	_box(cabinet, Vector3(0, 1.21, 0), Vector3(1.72, 0.08, 0.64), walnut)
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.72, 0.86, 1, 0.12)
	glass.roughness = 0.22
	var emerald := glass.duplicate() as StandardMaterial3D
	emerald.albedo_color = Color(0.13, 0.55, 0.30, 0.72)
	for side: float in [-1.0, 1.0]:
		var glazing := _box(cabinet, Vector3(side * 0.53, 0.75, 0.287), Vector3(0.46, 0.79, 0.012), glass)
		glazing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_round(cabinet, Vector3(side * 0.35, 0.76, 0.318), Vector3.ONE * 0.025, SILVER)
		_add_potion(cabinet, Vector3(side * 0.51, 0.37, 0.05), 0.85, emerald)
		_add_potion(cabinet, Vector3(side * 0.57, 0.75, -0.06), 0.70, glass)
	for i in range(3):
		var y := 0.46 + i * 0.245
		_box(cabinet, Vector3(0, y, 0.28), Vector3(0.46, 0.22, 0.068), walnut)
		_box(cabinet, Vector3(0, y, 0.321), Vector3(0.16, 0.025, 0.024), SILVER)
	_add_potion(cabinet, Vector3(-0.54, 1.25, 0), 1.1, emerald)
	_add_potion(cabinet, Vector3(-0.29, 1.25, 0.10), 0.76, glass)
	_cylinder(cabinet, Vector3(0.48, 1.27, 0), 0.16, 0.04, SILVER)
	for i in range(22):
		var t := float(i) / 21.0
		var angle := t * TAU * 1.11
		var radius := lerpf(0.127, 0.055, t)
		var segment := Vector3(0.48 + cos(angle) * radius, 1.318 + t * 0.27, sin(angle) * radius)
		_round(cabinet, segment, Vector3.ONE * lerpf(0.039, 0.031, t), SILVER)
	var serpent_head := Vector3(0.53, 1.607, 0.064)
	_round(cabinet, serpent_head, Vector3(0.060, 0.037, 0.039), SILVER)
	_round(cabinet, serpent_head + Vector3(0.02, 0.012, 0.033), Vector3.ONE * 0.012, emerald)
	_light(cabinet, Vector3(0.05, 1.67, 0.56), Color("b8e8c9"), 0.65, 2.2)


func _add_potion(parent: Node3D, base: Vector3, size: float, glass: Material) -> void:
	_round(parent, base + Vector3.UP * 0.104 * size, Vector3(0.087, 0.102, 0.087) * size, glass)
	_cylinder(parent, base + Vector3.UP * 0.216 * size, 0.035 * size, 0.085 * size, glass)
	_cylinder(parent, base + Vector3.UP * 0.267 * size, 0.03 * size, 0.035 * size, OAK)


func _build_ravenclaw_lectern() -> void:
	var stand := _body("RavenclawAtlasLectern", Vector3(-4.31, 0, 5.90), PI / 2.0, Vector3(1.13, 1.30, 0.79))
	_box(stand, Vector3(0, 0.085, 0.04), Vector3(0.82, 0.17, 0.65), OAK)
	_box(stand, Vector3(-0.06, 0.64, 0), Vector3(0.53, 1.04, 0.40), OAK)
	for x: float in [-0.26, 0.14]:
		_box(stand, Vector3(x, 0.62, 0.21), Vector3(0.027, 0.82, 0.018), BRASS)
	var rest := _box(stand, Vector3(0, 1.19, 0.036), Vector3(1.09, 0.08, 0.70), OAK)
	rest.rotation.x = 0.36
	var indigo := BOOK_COVERS[2] as Material
	for side: float in [-1.0, 1.0]:
		var page := _box(rest, Vector3(side * 0.19 - 0.095, 0.063, 0.02), Vector3(0.37, 0.047, 0.51), PAPER)
		page.rotation.z = side * 0.067
		_box(page, Vector3(0, 0.027, 0), Vector3(0.31, 0.009, 0.44), indigo)
		for radius: float in [0.073, 0.120]:
			var orbit := TorusMesh.new()
			orbit.inner_radius = radius - 0.005
			orbit.outer_radius = radius
			_place_mesh(page, orbit, Vector3(0, 0.035, 0), BRASS)
		for star_index in range(5):
			var angle := star_index * TAU / 5.0 + side
			_round(page, Vector3(cos(angle) * 0.095, 0.041, sin(angle) * 0.095), Vector3.ONE * 0.011, BRASS)
	var instrument := Vector3(0.43, 1.53, -0.16)
	_cylinder(stand, instrument - Vector3.UP * 0.16, 0.083, 0.27, BRASS)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.113
	ring.outer_radius = 0.143
	_place_mesh(stand, ring, instrument, BRASS).rotation.x = PI / 2.0
	_box(stand, instrument, Vector3(0.221, 0.021, 0.024), BRASS).rotation.z = 0.67
	_round(stand, instrument, Vector3.ONE * 0.028, SILVER)
	_light(stand, Vector3(0, 1.72, 0.55), Color("b8ceff"), 0.72, 2.35)


func _build_hufflepuff_bench() -> void:
	var bench := _body("HufflepuffHerbarium", Vector3(4.41, 0, 5.90), -PI / 2.0, Vector3(1.58, 0.96, 0.63))
	var honey_oak := OAK.duplicate() as StandardMaterial3D
	honey_oak.albedo_color = Color("e9bd7b")
	_box(bench, Vector3(0, 0.89, 0), Vector3(1.65, 0.13, 0.65), honey_oak)
	_box(bench, Vector3(0, 0.30, 0), Vector3(1.46, 0.07, 0.53), honey_oak)
	for x: float in [-0.70, 0.70]:
		for z: float in [-0.25, 0.25]:
			_box(bench, Vector3(x, 0.44, z), Vector3(0.11, 0.88, 0.12), honey_oak)
	var clay := StandardMaterial3D.new()
	clay.albedo_color = Color("a55732")
	clay.roughness = 0.90
	var leaves := StandardMaterial3D.new()
	leaves.albedo_color = Color("598b35")
	leaves.roughness = 0.82
	var soil := StandardMaterial3D.new()
	soil.albedo_color = Color("302217")
	for i in range(3):
		var pot := Vector3(-0.58 + i * 0.37, 0.95, -0.08 + (i % 2) * 0.09)
		_cylinder(bench, pot + Vector3.UP * 0.08, 0.115, 0.16, clay)
		_cylinder(bench, pot + Vector3.UP * 0.164, 0.123, 0.028, clay)
		_cylinder(bench, pot + Vector3.UP * 0.18, 0.096, 0.013, soil)
		_cylinder(bench, pot + Vector3.UP * 0.28, 0.014, 0.21, leaves)
		for j in range(6):
			var angle := j * TAU / 6 + i * 0.5
			var node := Node3D.new()
			node.position = pot + Vector3(0, 0.21 + j * 0.024, 0)
			node.rotation.y = angle
			bench.add_child(node)
			_round(node, Vector3(0.064, 0.035, 0), Vector3(0.100, 0.027, 0.043), leaves)
	var can := Vector3(0.57, 1.08, 0)
	_cylinder(bench, can, 0.102, 0.25, BRASS)
	_box(bench, can + Vector3(-0.136, 0.034, 0), Vector3(0.22, 0.044, 0.045), BRASS).rotation.z = -0.47
	var handle := TorusMesh.new()
	handle.inner_radius = 0.056
	handle.outer_radius = 0.075
	_place_mesh(bench, handle, can + Vector3(0.115, 0.017, 0), BRASS).rotation.x = PI / 2.0
	var wicker := StandardMaterial3D.new()
	wicker.albedo_color = Color("b1844e")
	wicker.roughness = 0.96
	_cylinder(bench, Vector3(-0.35, 0.45, 0), 0.19, 0.23, wicker)
	for i in range(4):
		var band := TorusMesh.new()
		band.inner_radius = 0.167 + i * 0.007
		band.outer_radius = band.inner_radius + 0.018
		_place_mesh(bench, band, Vector3(-0.35, 0.36 + i * 0.06, 0), wicker)
	_cylinder(bench, Vector3(0.37, 0.43, 0.02), 0.109, 0.19, clay)
	_light(bench, Vector3(0.03, 1.67, 0.57), Color("ffe39e"), 0.58, 2.3)


func _build_herb_drying_cabinet() -> void:
	var cabinet := _body("HerbDryingCabinet", Vector3(4.56, 0, 7.78), -PI / 2.0, Vector3(1.48, 1.91, 0.52))
	_box(cabinet, Vector3(0, 0.46, -0.015), Vector3(1.39, 0.71, 0.47), OAK)
	_box(cabinet, Vector3(0, 0.14, 0), Vector3(1.48, 0.12, 0.52), OAK)
	_box(cabinet, Vector3(0, 0.85, 0), Vector3(1.51, 0.10, 0.55), OAK)
	_box(cabinet, Vector3(0, 1.43, -0.22), Vector3(1.4, 0.99, 0.06), OAK)
	_box(cabinet, Vector3(0, 1.89, -0.035), Vector3(1.5, 0.09, 0.43), OAK)
	for x: float in [-0.69, 0.69]:
		_box(cabinet, Vector3(x, 1.38, -0.12), Vector3(0.085, 1.0, 0.28), OAK)
	for i in range(3):
		var x := (i - 1) * 0.44
		_box(cabinet, Vector3(x, 0.54, 0.226), Vector3(0.40, 0.39, 0.075), OAK)
		_box(cabinet, Vector3(x, 0.63, 0.27), Vector3(0.13, 0.08, 0.018), BRASS)
		_box(cabinet, Vector3(x, 0.63, 0.282), Vector3(0.106, 0.056, 0.008), PAPER)
		_round(cabinet, Vector3(x, 0.48, 0.28), Vector3(0.045, 0.025, 0.031), BRASS)

	var amber_glaze := StandardMaterial3D.new()
	amber_glaze.albedo_color = Color("ac693b")
	amber_glaze.roughness = 0.30
	var green_glaze := amber_glaze.duplicate() as StandardMaterial3D
	green_glaze.albedo_color = Color("4f7650")
	_add_potion(cabinet, Vector3(-0.45, 0.90, 0.025), 1.10, amber_glaze)
	_add_potion(cabinet, Vector3(-0.19, 0.90, 0.095), 0.81, green_glaze)
	_box(cabinet, Vector3(0.40, 0.92, 0.055), Vector3(0.36, 0.052, 0.26), PAPER).rotation.y = -0.12
	_box(cabinet, Vector3(0.45, 0.948, 0.035), Vector3(0.22, 0.027, 0.17), BOOK_COVERS[0]).rotation.y = 0.17

	_box(cabinet, Vector3(0, 1.72, 0.005), Vector3(1.22, 0.034, 0.033), BRASS)
	for i in range(3):
		var herbs := StandardMaterial3D.new()
		herbs.albedo_color = [Color("a89448"), Color("77894c"), Color("8b657f")][i]
		herbs.roughness = 0.92
		var x := (i - 1) * 0.34
		_cylinder(cabinet, Vector3(x, 1.64, 0.012), 0.012, 0.17, PAPER)
		for j in range(5):
			var stem := Node3D.new()
			stem.position = Vector3(x, 1.56, 0.021 + j * 0.008)
			stem.rotation.z = (j - 2) * 0.23
			cabinet.add_child(stem)
			_cylinder(stem, Vector3(0, -0.095, 0), 0.008, 0.19, herbs)
			_round(stem, Vector3(0, -0.165 - (j % 2) * 0.022, 0), Vector3(0.024, 0.069, 0.027), herbs)
	_light(cabinet, Vector3(0.24, 1.49, 0.42), Color("ffd5a1"), 0.27, 1.45)


func _build_title_wall() -> void:
	var archive := BOOKSHELF.instantiate() as StaticBody3D
	archive.name = "TitleWallArchive"
	archive.position = Vector3(3.53, 0, 9.60)
	archive.rotation.y = PI
	add_child(archive)
	_box(archive, Vector3(0, 2.52, 0.01), Vector3(2.10, 0.10, 0.53), OAK)
	_box(archive, Vector3(0, 2.48, 0.278), Vector3(1.94, 0.023, 0.017), BRASS)
	_light(archive, Vector3(0, 2.83, 0.42), Color("ffd08d"), 0.65, 2.5)

	var cabinet := _body("AstronomySideboard", Vector3(-3.54, 0, 9.57), PI, Vector3(1.64, 1.04, 0.60))
	_box(cabinet, Vector3(0, 0.53, 0), Vector3(1.57, 0.81, 0.53), OAK)
	_box(cabinet, Vector3(0, 0.99, 0), Vector3(1.69, 0.10, 0.62), OAK)
	_box(cabinet, Vector3(0, 0.93, 0.279), Vector3(1.63, 0.022, 0.022), BRASS)
	for x: float in [-0.51, 0.0, 0.51]:
		_box(cabinet, Vector3(x, 0.70, 0.281), Vector3(0.46, 0.25, 0.05), OAK)
		_round(cabinet, Vector3(x, 0.70, 0.323), Vector3(0.040, 0.023, 0.030), BRASS)
		_box(cabinet, Vector3(x, 0.39, 0.282), Vector3(0.46, 0.31, 0.05), OAK)
	_cylinder(cabinet, Vector3(-0.45, 1.08, 0.04), 0.12, 0.09, BRASS)
	_cylinder(cabinet, Vector3(-0.45, 1.24, 0.04), 0.028, 0.28, BRASS)
	var globe := StandardMaterial3D.new()
	globe.albedo_color = Color("3b5367")
	globe.roughness = 0.73
	_round(cabinet, Vector3(-0.45, 1.44, 0.04), Vector3.ONE * 0.19, globe)
	var orbit := TorusMesh.new()
	orbit.inner_radius = 0.207
	orbit.outer_radius = 0.222
	_place_mesh(cabinet, orbit, Vector3(-0.45, 1.44, 0.04), BRASS).rotation.z = 0.43
	_box(cabinet, Vector3(0.42, 1.08, 0.04), Vector3(0.37, 0.062, 0.29), BOOK_COVERS[2])
	_box(cabinet, Vector3(0.40, 1.13, 0.065), Vector3(0.28, 0.045, 0.22), BOOK_COVERS[0]).rotation.y = -0.17

	# Mount the study chart and the correspondence ledge on the wall.
	var wall := Node3D.new()
	wall.name = "StudyWallShelves"
	wall.position = Vector3(0, 0, 9.96)
	wall.rotation.y = PI
	add_child(wall)
	var chart := _box(wall, Vector3(3.54, 2.56, 0.065), Vector3(1.43, 1.45, 0.10), BRASS)
	_box(chart, Vector3(0, 0, 0.053), Vector3(1.34, 1.36, 0.016), globe)
	for radius: float in [0.26, 0.46, 0.57]:
		var chart_ring := TorusMesh.new()
		chart_ring.inner_radius = radius - 0.008
		chart_ring.outer_radius = radius
		_place_mesh(chart, chart_ring, Vector3(0, 0, 0.065), BRASS).rotation.x = PI / 2.0
	for i in range(8):
		var angle := i * TAU / 8.0
		_round(chart, Vector3(cos(angle) * 0.46, sin(angle) * 0.46, 0.071), Vector3.ONE * 0.027, BRASS)
	_round(chart, Vector3(0, 0, 0.077), Vector3.ONE * 0.064, BRASS)
	_light(wall, Vector3(3.54, 2.02, 0.62), Color("ffc47d"), 0.7, 2.4)
	_box(wall, Vector3(0, 1.36, 0.19), Vector3(2.65, 0.09, 0.38), OAK)
	for x: float in [-1.05, 1.05]:
		_box(wall, Vector3(x, 1.24, 0.09), Vector3(0.09, 0.25, 0.17), OAK)
	for i in range(3):
		_box(wall, Vector3(-0.78, 1.44 + i * 0.052, 0.20), Vector3(0.41 - i * 0.063, 0.052, 0.27),
			BOOK_COVERS[i]).rotation.y = (i - 1) * 0.11
	_cylinder(wall, Vector3(0.74, 1.48, 0.18), 0.088, 0.15, globe)
	_cylinder(wall, Vector3(0.74, 1.56, 0.18), 0.060, 0.025, BRASS)


func _body(body_name: String, center: Vector3, yaw: float, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	body.position = center
	body.rotation.y = yaw
	add_child(body)
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = size.y / 2.0
	body.add_child(collision)
	return body


func _box(parent: Node3D, offset: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _place_mesh(parent, mesh, offset, material)


func _round(parent: Node3D, offset: Vector3, radii: Vector3, material: Material) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 16
	mesh.rings = 8
	_place_mesh(parent, mesh, offset, material).scale = radii


func _cylinder(parent: Node3D, offset: Vector3, radius: float, height: float, material: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius * 0.88
	mesh.height = height
	mesh.radial_segments = 16
	_place_mesh(parent, mesh, offset, material)


func _place_mesh(parent: Node3D, mesh: Mesh, offset: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = offset
	instance.material_override = material
	parent.add_child(instance)
	return instance


func _light(parent: Node3D, offset: Vector3, tint: Color, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.position = offset
	light.light_color = tint
	light.light_energy = energy
	light.omni_range = reach
	light.light_volumetric_fog_energy = 0.07
	parent.add_child(light)
