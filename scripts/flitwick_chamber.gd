extends Node3D
## Builds and animates Professor Flitwick's Ravenclaw Charms Classroom & Trial Sanctum.

const OAK := preload("res://assets/materials/mat_oak_wood.tres")
const DARK_OAK := preload("res://assets/materials/sorting_oak.tres")
const BRASS := preload("res://assets/materials/mat_aged_brass.tres")
const COPPER := preload("res://assets/materials/mat_copper.tres")
const SLATE := preload("res://assets/materials/mat_dark_slate.tres")
const STONE := preload("res://assets/materials/mat_stone_wall.tres")
const OBSIDIAN := preload("res://assets/materials/mat_obsidian.tres")
const PARCHMENT := preload("res://assets/materials/mat_parchment.tres")
const BOOK_GRYFF := preload("res://assets/materials/mat_gryffindor.tres")
const BOOK_SLYTH := preload("res://assets/materials/mat_slytherin.tres")
const BOOK_RAVEN := preload("res://assets/materials/mat_ravenclaw.tres")
const CARPET_ALBEDO := preload("res://assets/textures/carpet_albedo.png")
const CARPET_NORMAL := preload("res://assets/textures/carpet_normal.png")
const WIZARD_SERIF := preload("res://assets/materials/wizard_serif.tres")
const STAINED_GLASS_SHADER := preload("res://assets/materials/ravenclaw_stained_glass.gdshader")
const WALLPAPER_SHADER := preload("res://assets/materials/ravenclaw_wallpaper.gdshader")

var _root: Node3D
var _mat_carpet: StandardMaterial3D
var _mat_bronze: StandardMaterial3D
var _mat_velvet: StandardMaterial3D
var _mat_cushion: StandardMaterial3D
var _mat_limestone: StandardMaterial3D
var _mat_recess: StandardMaterial3D
var _mat_inset_wood: StandardMaterial3D
var _mat_sapphire_glow: StandardMaterial3D
var _mat_gold_glow: StandardMaterial3D
var _mat_glass: StandardMaterial3D
var _mat_pages: StandardMaterial3D
var _mat_crest: StandardMaterial3D

var _float_items: Array[Dictionary] = []
var _orrery_rings: Array[MeshInstance3D] = []
var _desk_orrery_rings: Array[MeshInstance3D] = []
var _metronome_arm: Node3D
var _victory_lights: Array[OmniLight3D] = []
var _victory_burst: CPUParticles3D
var _time := 0.0
var _celebrated := false


func _ready() -> void:
	_init_materials()
	_root = Node3D.new()
	_root.name = "FlitwickChamberDetails"
	add_child(_root)

	_build_architecture()
	_build_carpets_and_dais()
	_build_north_teaching_area()
	_build_south_entrance_area()
	_build_west_study_zone()
	_build_east_study_zone()
	_build_enchanted_props()
	_build_atmosphere()

	var station := get_node_or_null("Station3_FlitwickMaze")
	if station and station.has_signal("trial_completed"):
		station.trial_completed.connect(_on_trial_completed)


func _process(delta: float) -> void:
	_time += delta
	for item in _float_items:
		var node := item.node as Node3D
		if not is_instance_valid(node):
			continue
		var phase := _time * float(item.speed) + float(item.offset)
		node.position.y = float(item.base_y) + sin(phase) * float(item.amp)
		if item.spin != 0.0:
			node.rotation.y += delta * float(item.spin)
		if item.rock > 0.0:
			node.rotation.z = sin(phase * 0.8) * float(item.rock)

	for i in range(_orrery_rings.size()):
		if is_instance_valid(_orrery_rings[i]):
			_orrery_rings[i].rotation.y += delta * (0.45 + i * 0.25)
			_orrery_rings[i].rotation.x += delta * (0.22 - i * 0.08)

	for i in range(_desk_orrery_rings.size()):
		if is_instance_valid(_desk_orrery_rings[i]):
			_desk_orrery_rings[i].rotation.y += delta * (0.65 + i * 0.35)

	if is_instance_valid(_metronome_arm):
		_metronome_arm.rotation.z = sin(_time * 3.1) * 0.38


func _init_materials() -> void:
	_mat_carpet = StandardMaterial3D.new()
	_mat_carpet.albedo_color = Color(0.22, 0.36, 0.72)
	_mat_carpet.albedo_texture = CARPET_ALBEDO
	_mat_carpet.normal_enabled = true
	_mat_carpet.normal_scale = 0.85
	_mat_carpet.normal_texture = CARPET_NORMAL
	_mat_carpet.roughness = 0.90
	_mat_carpet.uv1_scale = Vector3(1.5, 4.5, 1.0)

	_mat_bronze = StandardMaterial3D.new()
	_mat_bronze.albedo_color = Color(0.72, 0.50, 0.24)
	_mat_bronze.metallic = 0.84
	_mat_bronze.roughness = 0.29

	_mat_velvet = StandardMaterial3D.new()
	_mat_velvet.albedo_color = Color(0.09, 0.16, 0.38)
	_mat_velvet.roughness = 0.93
	_mat_velvet.rim_enabled = true
	_mat_velvet.rim = 0.24

	_mat_cushion = StandardMaterial3D.new()
	_mat_cushion.albedo_color = Color(0.14, 0.25, 0.54)
	_mat_cushion.roughness = 0.88
	_mat_cushion.rim_enabled = true
	_mat_cushion.rim = 0.28

	_mat_limestone = StandardMaterial3D.new()
	_mat_limestone.albedo_color = Color(0.45, 0.39, 0.34)
	_mat_limestone.roughness = 0.9

	_mat_recess = StandardMaterial3D.new()
	_mat_recess.albedo_color = Color(0.18, 0.15, 0.13)
	_mat_recess.roughness = 0.92

	_mat_inset_wood = StandardMaterial3D.new()
	_mat_inset_wood.albedo_color = Color(0.12, 0.08, 0.055)
	_mat_inset_wood.roughness = 0.68

	_mat_sapphire_glow = _emissive_mat(Color(0.35, 0.72, 1.0), 2.8)
	_mat_gold_glow = _emissive_mat(Color(1.0, 0.80, 0.40), 2.4)

	_mat_glass = StandardMaterial3D.new()
	_mat_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_glass.albedo_color = Color(0.72, 0.86, 1.0, 0.16)
	_mat_glass.roughness = 0.18

	_mat_pages = StandardMaterial3D.new()
	_mat_pages.albedo_color = Color(0.90, 0.84, 0.70)
	_mat_pages.roughness = 0.86

	_mat_crest = StandardMaterial3D.new()
	_mat_crest.albedo_color = Color(0.76, 0.56, 0.26)
	_mat_crest.metallic = 0.82
	_mat_crest.roughness = 0.26
	_mat_crest.emission_enabled = true
	_mat_crest.emission = Color(0.32, 0.64, 1.0)
	_mat_crest.emission_energy_multiplier = 0.25


# ---------- Architecture ----------
func _build_architecture() -> void:
	# Dress corner pillars with stepped plinths, bronze collars, and upper brackets.
	for corner in [Vector2(-4.75, -4.75), Vector2(4.75, -4.75), Vector2(-4.75, 4.75), Vector2(4.75, 4.75)]:
		var p := Node3D.new()
		p.position = Vector3(corner.x, 0.0, corner.y)
		_root.add_child(p)
		_box(p, Vector3(0, 0.14, 0), Vector3(0.72, 0.28, 0.72), SLATE)
		_box(p, Vector3(0, 0.34, 0), Vector3(0.62, 0.12, 0.62), _mat_limestone)
		_box(p, Vector3(0, 1.15, 0), Vector3(0.60, 0.08, 0.60), _mat_bronze)
		_box(p, Vector3(0, 4.46, 0), Vector3(0.60, 0.07, 0.60), _mat_bronze)

	# West & East wall paneling, damask bays, gothic windows, and moonlight beams.
	for side: float in [-1.0, 1.0]:
		var wall := Node3D.new()
		wall.position = Vector3(side * 4.98, 0.0, 0.0)
		wall.rotation.y = -side * PI / 2.0
		_root.add_child(wall)

		_build_wainscot_run(wall, 8.96, 12)
		# Cornice crown
		_box(wall, Vector3(0, 4.66, 0.08), Vector3(9.0, 0.18, 0.18), DARK_OAK)
		_box(wall, Vector3(0, 4.56, 0.10), Vector3(8.98, 0.04, 0.14), _mat_bronze)

		# Flanking Ravenclaw damask wallpaper bays around the central Gothic window.
		for bay_x: float in [-2.85, 2.85]:
			_build_wallpaper_panel(wall, Vector3(bay_x, 2.91, 0.03), Vector2(3.26, 3.40), Vector2(3.4, 2.6))

		# Tall central Gothic Ravenclaw stained-glass window.
		_build_gothic_window(wall, Vector3(0.0, 1.24, 0.04))

		# Soft moonlit beam from window into the room.
		var moon := SpotLight3D.new()
		var moon_pos := Vector3(side * 4.45, 3.75, 0.0)
		moon.transform = Transform3D(Basis.looking_at((Vector3(side * 1.4, 0.2, 0.0) - moon_pos).normalized(), Vector3.UP), moon_pos)
		moon.light_color = Color(0.46, 0.70, 1.0)
		moon.light_energy = 1.9
		moon.spot_range = 7.5
		moon.spot_angle = 44.0
		moon.spot_attenuation = 1.15
		moon.shadow_enabled = false
		_root.add_child(moon)

	# North & South flanking wall sections (on either side of Door4 & Door3).
	for end_z: float in [-4.95, 4.95]:
		var facing := 0.0 if end_z < 0.0 else PI
		for wing_x: float in [-2.91, 2.91]:
			var wing := Node3D.new()
			wing.position = Vector3(wing_x, 0.0, end_z)
			wing.rotation.y = facing
			_root.add_child(wing)
			_build_wainscot_run(wing, 3.14, 4)
			_box(wing, Vector3(0, 4.66, 0.08), Vector3(3.16, 0.18, 0.18), DARK_OAK)
			_box(wing, Vector3(0, 4.56, 0.10), Vector3(3.14, 0.04, 0.14), _mat_bronze)
			_build_wallpaper_panel(wing, Vector3(0.0, 2.91, 0.03), Vector2(3.12, 3.40), Vector2(3.2, 2.6))

	# Hammerbeam timber roof trusses & longitudinal purlins.
	for z_pos: float in [-3.4, -1.15, 1.15, 3.4]:
		_build_roof_truss(z_pos)
	for x_pos: float in [-2.45, 2.45]:
		_box(_root, Vector3(x_pos, 4.88, 0.0), Vector3(0.24, 0.24, 9.8), DARK_OAK)

	# Ravenclaw Bronze Wall Crest mounted high above the North archway.
	_build_ravenclaw_crest(Vector3(0.0, 4.18, -4.68))


func _build_wainscot_run(parent: Node3D, span: float, panel_count: int) -> void:
	_box(parent, Vector3(0, 0.56, 0.02), Vector3(span, 1.12, 0.08), DARK_OAK)
	_box(parent, Vector3(0, 0.08, 0.07), Vector3(span, 0.16, 0.08), DARK_OAK)
	_box(parent, Vector3(0, 1.13, 0.08), Vector3(span + 0.04, 0.09, 0.11), OAK)
	_box(parent, Vector3(0, 1.19, 0.08), Vector3(span + 0.02, 0.032, 0.08), _mat_bronze)

	var step := span / float(panel_count)
	var start_x := -span * 0.5
	for i in range(panel_count + 1):
		var sx := start_x + i * step
		_box(parent, Vector3(sx, 0.62, 0.07), Vector3(0.065, 0.88, 0.06), OAK)
	for i in range(panel_count):
		var px := start_x + (float(i) + 0.5) * step
		_box(parent, Vector3(px, 0.62, 0.06), Vector3(step - 0.14, 0.68, 0.04), _mat_inset_wood)


func _build_wallpaper_panel(parent: Node3D, pos: Vector3, size: Vector2, tiling: Vector2) -> void:
	var quad := QuadMesh.new()
	quad.size = size
	var mat := ShaderMaterial.new()
	mat.shader = WALLPAPER_SHADER
	mat.set_shader_parameter("tile_scale", tiling)
	_place_mesh(parent, quad, pos, mat)


func _build_gothic_window(parent: Node3D, base_pos: Vector3) -> void:
	var win := Node3D.new()
	win.position = base_pos
	parent.add_child(win)

	var glass_quad := QuadMesh.new()
	glass_quad.size = Vector2(2.04, 3.16)
	var glass_mat := ShaderMaterial.new()
	glass_mat.shader = STAINED_GLASS_SHADER
	_place_mesh(win, glass_quad, Vector3(0, 1.58, 0.03), glass_mat)

	# Pointed Gothic stone arch frame (CSGPolygon3D)
	var outer := CSGPolygon3D.new()
	outer.position = Vector3(0, 0, 0.16)
	outer.depth = 0.16
	outer.material = _mat_limestone
	outer.polygon = _arch_ring_polygon(1.16, 1.02, 2.40, 3.30, 3.16)
	win.add_child(outer)

	var inner := CSGPolygon3D.new()
	inner.position = Vector3(0, 0, 0.10)
	inner.depth = 0.12
	inner.material = _mat_recess
	inner.polygon = _arch_ring_polygon(1.03, 0.94, 2.38, 3.17, 3.05)
	win.add_child(inner)

	_box(win, Vector3(0, -0.04, 0.12), Vector3(2.44, 0.14, 0.30), _mat_limestone)
	_box(win, Vector3(0, 1.48, 0.08), Vector3(0.065, 2.86, 0.09), _mat_limestone)
	_box(win, Vector3(0, 1.45, 0.09), Vector3(2.04, 0.068, 0.11), _mat_limestone)


func _arch_ring_polygon(out_w: float, in_w: float, spring_y: float, out_apex: float, in_apex: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var steps := 10
	pts.append(Vector2(-out_w, 0.0))
	pts.append(Vector2(-out_w, spring_y))
	for i in range(1, steps + 1):
		var t := float(i) / float(steps)
		var x := lerpf(-out_w, 0.0, t)
		var y := spring_y + (out_apex - spring_y) * sin(t * PI * 0.5)
		pts.append(Vector2(x, y))
	for i in range(1, steps + 1):
		var t := float(i) / float(steps)
		var x := lerpf(0.0, out_w, t)
		var y := out_apex - (out_apex - spring_y) * (1.0 - cos(t * PI * 0.5))
		pts.append(Vector2(x, y))
	pts.append(Vector2(out_w, 0.0))
	pts.append(Vector2(in_w, 0.0))
	pts.append(Vector2(in_w, spring_y))
	for i in range(1, steps + 1):
		var t := float(i) / float(steps)
		var x := lerpf(in_w, 0.0, t)
		var y := spring_y + (in_apex - spring_y) * sin(t * PI * 0.5)
		pts.append(Vector2(x, y))
	for i in range(1, steps + 1):
		var t := float(i) / float(steps)
		var x := lerpf(0.0, -in_w, t)
		var y := in_apex - (in_apex - spring_y) * (1.0 - cos(t * PI * 0.5))
		pts.append(Vector2(x, y))
	pts.append(Vector2(-in_w, 0.0))
	return pts


func _build_roof_truss(z_pos: float) -> void:
	var truss := Node3D.new()
	truss.position = Vector3(0.0, 0.0, z_pos)
	_root.add_child(truss)
	_box(truss, Vector3(0, 4.78, 0), Vector3(9.85, 0.30, 0.28), DARK_OAK)
	_box(truss, Vector3(0, 4.62, 0), Vector3(0.42, 0.06, 0.32), _mat_bronze)
	for side: float in [-1.0, 1.0]:
		_box(truss, Vector3(side * 4.86, 3.84, 0), Vector3(0.24, 0.32, 0.34), _mat_limestone)
		var brace := _box(truss, Vector3(side * 4.22, 4.28, 0), Vector3(1.18, 0.18, 0.20), DARK_OAK)
		brace.rotation.z = side * 0.68
		_box(truss, Vector3(side * 3.1, 4.78, 0), Vector3(0.14, 0.32, 0.31), _mat_bronze)


func _build_ravenclaw_crest(pos: Vector3) -> void:
	var crest := Node3D.new()
	crest.position = pos
	_root.add_child(crest)

	var disc := CylinderMesh.new()
	disc.top_radius = 0.42
	disc.bottom_radius = 0.42
	disc.height = 0.08
	disc.radial_segments = 32
	var back := _place_mesh(crest, disc, Vector3.ZERO, _mat_velvet)
	back.rotation.x = PI / 2.0

	var ring := TorusMesh.new()
	ring.inner_radius = 0.39
	ring.outer_radius = 0.46
	var rim := _place_mesh(crest, ring, Vector3(0, 0, 0.05), _mat_crest)
	rim.rotation.x = PI / 2.0

	for i in range(8):
		var a := i * TAU / 8.0
		var ray := _box(crest, Vector3(cos(a) * 0.22, sin(a) * 0.22, 0.05), Vector3(0.18, 0.04, 0.03), _mat_crest)
		ray.rotation.z = a
	_sphere(crest, Vector3(0, 0, 0.06), Vector3(0.11, 0.14, 0.06), _mat_sapphire_glow)

	var title := Label3D.new()
	title.text = "RAVENCLAW"
	title.font = WIZARD_SERIF
	title.font_size = 24
	title.pixel_size = 0.0024
	title.outline_size = 4
	title.modulate = Color(0.86, 0.72, 0.38)
	title.position = Vector3(0, -0.56, 0.08)
	crest.add_child(title)

	var light := OmniLight3D.new()
	light.position = Vector3(0, -0.1, 0.48)
	light.light_color = Color(0.45, 0.74, 1.0)
	light.light_energy = 0.45
	light.omni_range = 2.6
	crest.add_child(light)
	_victory_lights.append(light)


# ---------- Carpets & Dais ----------
func _build_carpets_and_dais() -> void:
	# Textured Ravenclaw aisle runner with bronze edging
	_box(_root, Vector3(0, 0.008, 0), Vector3(1.74, 0.015, 9.65), _mat_carpet)
	for side: float in [-1.0, 1.0]:
		_box(_root, Vector3(side * 0.89, 0.009, 0), Vector3(0.07, 0.017, 9.68), _mat_bronze)

	# West & East study rugs
	for side: float in [-1.0, 1.0]:
		var cx := side * 3.48
		var cz := 0.45
		_box(_root, Vector3(cx, 0.008, cz), Vector3(2.44, 0.015, 4.90), _mat_carpet)
		for bx: float in [-1.24, 1.24]:
			_box(_root, Vector3(cx + bx, 0.009, cz), Vector3(0.065, 0.017, 4.96), _mat_bronze)
		for bz: float in [-2.47, 2.47]:
			_box(_root, Vector3(cx, 0.009, cz + bz), Vector3(2.54, 0.017, 0.065), _mat_bronze)

	# Stepped dais bevel & compass star under Station3_FlitwickMaze (keeps top at Y = 0.06)
	_box(_root, Vector3(0, 0.013, 0), Vector3(3.06, 0.026, 2.66), DARK_OAK)
	for i in range(4):
		var a := i * PI / 4.0
		var strip := _box(_root, Vector3(0, 0.0605, 0), Vector3(2.15, 0.003, 0.025), _mat_bronze)
		strip.rotation.y = a


# ---------- North Teaching Area (Credenza, Chalkboard, Flitwick's Podium) ----------
func _build_north_teaching_area() -> void:
	# Dress BookshelfNW with crown, rail, globe & candleholder
	_box(_root, Vector3(-3.05, 2.55, -4.58), Vector3(2.12, 0.09, 0.54), DARK_OAK)
	_box(_root, Vector3(-3.05, 2.49, -4.31), Vector3(1.94, 0.024, 0.02), _mat_bronze)
	_add_globe(_root, Vector3(-3.45, 2.60, -4.56), 0.16)
	_add_book_stack(_root, Vector3(-2.55, 2.60, -4.56), 3)

	# North-East Charms Apparatus Credenza
	var cred := _static_body("CharmsCredenza", Vector3(3.05, 0.0, -4.58), 0.0, Vector3(2.02, 0.94, 0.56))
	_box(cred, Vector3(0, 0.12, 0), Vector3(1.96, 0.24, 0.52), DARK_OAK)
	_box(cred, Vector3(0, 0.48, 0), Vector3(1.92, 0.66, 0.48), OAK)
	_box(cred, Vector3(0, 0.87, 0), Vector3(2.04, 0.08, 0.56), OAK)
	_box(cred, Vector3(0, 0.82, 0.25), Vector3(1.96, 0.026, 0.024), _mat_bronze)
	for i in range(3):
		var dx := (i - 1) * 0.60
		_box(cred, Vector3(dx, 0.54, 0.25), Vector3(0.54, 0.46, 0.04), _mat_inset_wood)
		_sphere(cred, Vector3(dx, 0.56, 0.285), Vector3(0.036, 0.036, 0.028), BRASS)

	# Animated Metronome on Credenza
	_box(cred, Vector3(-0.52, 1.03, 0.0), Vector3(0.14, 0.24, 0.14), DARK_OAK)
	_box(cred, Vector3(-0.52, 0.92, 0.0), Vector3(0.18, 0.03, 0.18), BRASS)
	_metronome_arm = Node3D.new()
	_metronome_arm.position = Vector3(-0.52, 0.96, 0.078)
	cred.add_child(_metronome_arm)
	_box(_metronome_arm, Vector3(0, 0.11, 0), Vector3(0.012, 0.22, 0.01), BRASS)
	_sphere(_metronome_arm, Vector3(0, 0.16, 0.008), Vector3(0.025, 0.025, 0.018), COPPER)

	_add_handbell(cred, Vector3(0.02, 0.91, 0.04))
	_add_book_stack(cred, Vector3(0.58, 0.91, 0.02), 3)

	# Professor Flitwick's Framed Slate Chalkboard above Credenza
	var board := Node3D.new()
	board.position = Vector3(3.05, 2.38, -4.86)
	_root.add_child(board)
	_box(board, Vector3(0, 0, 0), Vector3(2.26, 1.38, 0.06), OAK)
	_box(board, Vector3(0, 0, 0.03), Vector3(2.10, 1.22, 0.03), OBSIDIAN)
	_box(board, Vector3(0, -0.66, 0.08), Vector3(2.22, 0.055, 0.14), OAK)
	for cx: float in [-1.06, 1.06]:
		for cy: float in [-0.62, 0.62]:
			_box(board, Vector3(cx, cy, 0.04), Vector3(0.12, 0.12, 0.04), _mat_bronze)
	for ch_i in range(3):
		var chalk := _cyl(board, Vector3(-0.4 + ch_i * 0.14, -0.62, 0.11), 0.01, 0.08, PARCHMENT)
		chalk.rotation.z = PI / 2.0
	var chalk_text := Label3D.new()
	chalk_text.position = Vector3(0, 0.04, 0.055)
	chalk_text.text = "CHARMS PRACTICAL III  ·  STEADY HAND\nSteer smoothly from Start to Goal\nMind the Z-Depth on every coil\n0 Contacts  =  O.W.L. Outstanding"
	chalk_text.font = WIZARD_SERIF
	chalk_text.font_size = 24
	chalk_text.pixel_size = 0.0028
	chalk_text.outline_size = 4
	chalk_text.modulate = Color(0.84, 0.92, 1.0)
	board.add_child(chalk_text)
	_box(board, Vector3(0, 0.78, 0.22), Vector3(0.84, 0.05, 0.12), BRASS)
	_light(board, Vector3(0, 0.64, 0.50), Color(1.0, 0.86, 0.62), 0.75, 2.6)

	# Flitwick's Teaching Lectern & Iconic Stacked-Books Step (outside Door4 aisle)
	var podium := _static_body("FlitwickPodium", Vector3(1.82, 0.0, -3.95), -0.34, Vector3(0.68, 1.22, 0.90), Vector3(0.0, 0.61, -0.15))
	_box(podium, Vector3(0, 0.06, 0), Vector3(0.56, 0.12, 0.44), DARK_OAK)
	_box(podium, Vector3(0, 0.56, 0), Vector3(0.32, 0.92, 0.28), DARK_OAK)
	var top := _box(podium, Vector3(0, 1.05, 0.02), Vector3(0.62, 0.06, 0.46), OAK)
	top.rotation.x = 0.28
	_add_open_book(top, Vector3(-0.04, 0.045, 0), 0.72)
	var baton := _cyl(top, Vector3(0.20, 0.05, 0.08), 0.008, 0.28, BRASS)
	baton.rotation = Vector3(PI / 2.0, 0.0, 0.4)
	# Stack of 4 thick Charms books behind the lectern for Flitwick to stand on!
	_add_book_stack(podium, Vector3(0, 0.0, -0.36), 4, 1.45)


# ---------- South Entrance Area (Where Game 3 Starts) ----------
func _build_south_entrance_area() -> void:
	# South-West Velvet Settle Bench (clear of Door3's swinging leaf at X = -1.05)
	var bench := _static_body("RavenclawSettle", Vector3(-3.05, 0.0, 4.50), PI, Vector3(1.82, 1.35, 0.74))
	_box(bench, Vector3(0, 0.15, 0), Vector3(1.75, 0.18, 0.66), DARK_OAK)
	_box(bench, Vector3(0, 0.41, 0), Vector3(1.80, 0.14, 0.70), OAK)
	_sphere(bench, Vector3(0, 0.51, 0.03), Vector3(0.76, 0.10, 0.30), _mat_velvet)
	_box(bench, Vector3(0, 0.52, 0.32), Vector3(1.52, 0.03, 0.03), _mat_bronze)
	_box(bench, Vector3(0, 0.88, -0.27), Vector3(1.76, 0.92, 0.13), DARK_OAK)
	_box(bench, Vector3(0, 0.89, -0.19), Vector3(1.56, 0.68, 0.06), _mat_velvet)
	_box(bench, Vector3(0, 1.36, -0.27), Vector3(1.86, 0.11, 0.17), OAK)
	for side: float in [-1.0, 1.0]:
		_box(bench, Vector3(side * 0.82, 0.65, -0.25), Vector3(0.11, 1.30, 0.14), OAK)
		_sphere(bench, Vector3(side * 0.82, 1.43, -0.25), Vector3(0.10, 0.12, 0.10), BRASS)
		_box(bench, Vector3(side * 0.82, 0.72, 0.02), Vector3(0.13, 0.11, 0.62), OAK)
		_box(bench, Vector3(side * 0.82, 0.53, 0.27), Vector3(0.09, 0.39, 0.10), OAK)
		var pillow := _box(bench, Vector3(side * 0.56, 0.73, -0.16), Vector3(0.28, 0.30, 0.13), _mat_cushion)
		pillow.rotation.z = side * 0.32
	# Folded Ravenclaw scarf on seat
	_box(bench, Vector3(-0.34, 0.59, 0.06), Vector3(0.32, 0.05, 0.28), _mat_cushion).rotation.y = 0.22
	_box(bench, Vector3(-0.34, 0.618, 0.06), Vector3(0.32, 0.015, 0.07), _mat_bronze).rotation.y = 0.22

	# South-East Library Bookcase facing North
	var shelf := _static_body("BookshelfSE", Vector3(3.05, 0.0, 4.58), PI, Vector3(2.02, 2.58, 0.52))
	_box(shelf, Vector3(0, 1.25, -0.21), Vector3(1.96, 2.46, 0.05), DARK_OAK)
	for side: float in [-0.96, 0.96]:
		_box(shelf, Vector3(side, 1.25, 0), Vector3(0.08, 2.50, 0.48), DARK_OAK)
	for row in range(5):
		var py := 0.10 + row * 0.60
		_box(shelf, Vector3(0, py, 0), Vector3(1.88, 0.06, 0.45), OAK)
		if row < 4:
			for b in range(11):
				var bx := -0.78 + b * 0.155
				var bh := 0.28 + ((b * 3 + row * 5) % 4) * 0.04
				var cover: Material = [BOOK_RAVEN, BOOK_GRYFF, BOOK_SLYTH, OAK][(b + row) % 4]
				var bk := _box(shelf, Vector3(bx, py + 0.03 + bh * 0.5, 0.02), Vector3(0.13, bh, 0.28), cover)
				if b % 3 == 0:
					_box(bk, Vector3(0, bh * 0.22, 0.145), Vector3(0.10, 0.018, 0.008), BRASS)
	_box(shelf, Vector3(0, 2.53, 0.02), Vector3(2.12, 0.09, 0.54), DARK_OAK)
	_add_desk_lamp(shelf, Vector3(0.42, 2.58, 0.02), 0.72)

	# Warm threshold lanterns flanking the entrance door inside Room 3
	for side: float in [-1.0, 1.0]:
		var lan := Node3D.new()
		lan.position = Vector3(side * 1.62, 2.52, 4.86)
		_root.add_child(lan)
		_box(lan, Vector3(0, 0, 0), Vector3(0.12, 0.28, 0.05), _mat_bronze)
		_box(lan, Vector3(0, 0.04, -0.10), Vector3(0.05, 0.05, 0.18), _mat_bronze)
		_cyl(lan, Vector3(0, -0.09, -0.18), 0.075, 0.18, _mat_gold_glow)
		_light(lan, Vector3(0, -0.12, -0.28), Color(1.0, 0.78, 0.42), 0.85, 3.8)


# ---------- West Study Zone ----------
func _build_west_study_zone() -> void:
	# Detailed Charms Study Desk West
	var desk := _build_study_desk("CharmsDeskWest", Vector3(-4.02, 0.0, -0.55), PI / 2.0)
	_add_desk_lamp(desk, Vector3(-0.56, 0.85, -0.16), 0.85)
	_add_open_book(desk, Vector3(-0.02, 0.86, 0.04), 1.0)
	_add_handbell(desk, Vector3(0.48, 0.85, -0.10))
	_add_inkwell_and_quill(desk, Vector3(0.32, 0.85, 0.18))
	_add_scroll(desk, Vector3(-0.46, 0.865, 0.22), 0.24)

	# Sapphire Velvet Wingback Chair & Side Table
	_build_wingback_chair("WestWingback", Vector3(-3.68, 0.0, 1.55), 1.12)
	var side_tbl := _static_body("WestSideTable", Vector3(-3.98, 0.0, 2.68), 0.0, Vector3(0.68, 0.68, 0.68))
	_cyl(side_tbl, Vector3(0, 0.63, 0), 0.32, 0.07, OAK)
	_cyl(side_tbl, Vector3(0, 0.59, 0), 0.30, 0.022, _mat_bronze)
	_cyl(side_tbl, Vector3(0, 0.31, 0), 0.065, 0.56, DARK_OAK)
	_cyl(side_tbl, Vector3(0, 0.05, 0), 0.24, 0.10, DARK_OAK)
	_add_book_stack(side_tbl, Vector3(0.06, 0.665, 0.05), 2, 0.85)
	_add_hourglass(side_tbl, Vector3(-0.11, 0.665, -0.09))


# ---------- East Study Zone ----------
func _build_east_study_zone() -> void:
	# Detailed Charms Study Desk East
	var desk := _build_study_desk("CharmsDeskEast", Vector3(4.02, 0.0, -0.55), -PI / 2.0)
	_add_desk_lamp(desk, Vector3(0.56, 0.85, -0.16), 0.85)
	_add_open_book(desk, Vector3(-0.16, 0.86, 0.06), 0.95)
	_add_table_armillary(desk, Vector3(0.28, 0.85, -0.04))
	_add_levitation_cloche(desk, Vector3(-0.56, 0.85, 0.10))

	# Glass-Front Charms Curio Cabinet
	var cab := _static_body("CharmsCurioCabinet", Vector3(4.32, 0.0, 1.68), -PI / 2.0, Vector3(1.76, 2.25, 0.54))
	_box(cab, Vector3(0, 0.12, 0), Vector3(1.72, 0.24, 0.52), DARK_OAK)
	_box(cab, Vector3(0, 1.16, -0.22), Vector3(1.66, 2.04, 0.06), DARK_OAK)
	for x: float in [-0.82, 0.0, 0.82]:
		_box(cab, Vector3(x, 1.14, 0.0), Vector3(0.08, 2.08, 0.48), DARK_OAK)
	for y: float in [0.26, 0.78, 1.32, 1.84, 2.18]:
		_box(cab, Vector3(0, y, 0.0), Vector3(1.72, 0.06, 0.49), OAK)
	_box(cab, Vector3(0, 2.23, 0.02), Vector3(1.82, 0.09, 0.54), DARK_OAK)
	# Glass front doors
	for side: float in [-1.0, 1.0]:
		var pane := _box(cab, Vector3(side * 0.41, 1.24, 0.23), Vector3(0.72, 1.82, 0.015), _mat_glass)
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_sphere(cab, Vector3(side * 0.10, 1.24, 0.255), Vector3(0.028, 0.028, 0.024), BRASS)
	# Shelf contents
	_add_handbell(cab, Vector3(-0.44, 0.81, 0.0))
	_add_handbell(cab, Vector3(-0.22, 0.81, 0.04))
	_add_book_stack(cab, Vector3(0.40, 0.81, 0.0), 3, 0.9)
	_sphere(cab, Vector3(-0.40, 1.48, 0.0), Vector3(0.15, 0.15, 0.15), _mat_sapphire_glow)
	_cyl(cab, Vector3(-0.40, 1.36, 0.0), 0.09, 0.04, BRASS)
	_add_book_stack(cab, Vector3(0.38, 1.35, 0.0), 4, 0.88)
	_add_globe(cab, Vector3(0.40, 1.87, 0.0), 0.14)
	_add_hourglass(cab, Vector3(-0.38, 1.87, 0.0))
	_light(cab, Vector3(0.0, 1.56, 0.48), Color(0.56, 0.80, 1.0), 0.65, 2.6)


# ---------- Enchanted Levitating Charms Props ----------
func _build_enchanted_props() -> void:
	# Two rich multi-part levitating spellbooks
	_add_floating_book(Vector3(-2.55, 2.22, 2.35), 0.35, BOOK_RAVEN, 1.25, 0.4)
	_add_floating_book(Vector3(2.55, 2.18, -2.35), -0.45, COPPER, 1.38, 2.1)

	# Floating Brass Armillary Orrery
	var orrery := Node3D.new()
	orrery.position = Vector3(-2.55, 2.38, -2.35)
	_root.add_child(orrery)
	_sphere(orrery, Vector3.ZERO, Vector3(0.11, 0.11, 0.11), _mat_sapphire_glow)
	for i in range(3):
		var ring := TorusMesh.new()
		ring.inner_radius = 0.21 - i * 0.036
		ring.outer_radius = ring.inner_radius + 0.015
		var inst := _place_mesh(orrery, ring, Vector3.ZERO, BRASS)
		inst.rotation = Vector3(0.55 * i, 0.7 * i, 0.35 * i)
		_orrery_rings.append(inst)
	var orr_light := _light(orrery, Vector3.ZERO, Color(0.35, 0.70, 1.0), 1.0, 3.6)
	_victory_lights.append(orr_light)
	_float_items.append({"node": orrery, "base_y": 2.38, "amp": 0.11, "speed": 1.2, "offset": 0.9, "spin": 0.0, "rock": 0.0})

	# Floating Enchanted Handbell & Wingardium Leviosa Golden Feather
	var bell_group := Node3D.new()
	bell_group.position = Vector3(2.55, 2.28, 2.35)
	_root.add_child(bell_group)
	_add_handbell(bell_group, Vector3(0.0, -0.06, 0.0), 1.35)
	# Levitating golden feather alongside the bell
	var feather := Node3D.new()
	feather.position = Vector3(-0.28, 0.10, 0.12)
	feather.rotation = Vector3(0.12, 0.4, 0.22)
	bell_group.add_child(feather)
	_cyl(feather, Vector3(0, 0, 0), 0.005, 0.30, _mat_gold_glow).rotation.z = PI / 2.0
	_sphere(feather, Vector3(0.04, 0.0, 0.0), Vector3(0.14, 0.012, 0.045), _mat_gold_glow)
	var bell_light := _light(bell_group, Vector3.ZERO, Color(0.45, 0.76, 1.0), 0.95, 3.5)
	_victory_lights.append(bell_light)
	_float_items.append({"node": bell_group, "base_y": 2.28, "amp": 0.13, "speed": 1.4, "offset": 1.7, "spin": 0.32, "rock": 0.08})


func _add_floating_book(pos: Vector3, yaw: float, cover_mat: Material, speed: float, offset: float) -> void:
	var book := Node3D.new()
	book.position = pos
	book.rotation = Vector3(0.20, yaw, 0.0)
	_root.add_child(book)
	_box(book, Vector3.ZERO, Vector3(0.30, 0.065, 0.40), _mat_pages)
	_box(book, Vector3(0, 0.045, 0), Vector3(0.33, 0.022, 0.43), cover_mat)
	_box(book, Vector3(0, -0.045, 0), Vector3(0.33, 0.022, 0.43), cover_mat)
	_box(book, Vector3(-0.158, 0, 0), Vector3(0.028, 0.10, 0.43), cover_mat)
	_box(book, Vector3(0.04, 0.06, 0), Vector3(0.08, 0.01, 0.08), BRASS).rotation.y = PI / 4.0
	_light(book, Vector3(0, 0.06, 0), Color(0.38, 0.72, 1.0), 0.72, 3.0)
	_float_items.append({"node": book, "base_y": pos.y, "amp": 0.11, "speed": speed, "offset": offset, "spin": 0.18, "rock": 0.07})


# ---------- Atmosphere & Victory ----------
func _build_atmosphere() -> void:
	var motes := CPUParticles3D.new()
	motes.name = "CelestialMotes"
	motes.position = Vector3(0, 2.3, 0)
	motes.amount = 42
	motes.lifetime = 3.8
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(4.0, 1.6, 4.0)
	motes.direction = Vector3.UP
	motes.spread = 180.0
	motes.gravity = Vector3(0, 0.03, 0)
	motes.initial_velocity_min = 0.05
	motes.initial_velocity_max = 0.22
	motes.scale_amount_min = 0.45
	motes.scale_amount_max = 1.05
	var mesh := SphereMesh.new()
	mesh.radius = 0.016
	mesh.height = 0.032
	mesh.radial_segments = 6
	mesh.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.56, 0.82, 1.0)
	mesh.material = mat
	motes.mesh = mesh
	_root.add_child(motes)

	_victory_burst = CPUParticles3D.new()
	_victory_burst.name = "VictorySparkBurst"
	_victory_burst.position = Vector3(0, 1.5, 0)
	_victory_burst.amount = 64
	_victory_burst.lifetime = 1.6
	_victory_burst.one_shot = true
	_victory_burst.explosiveness = 0.92
	_victory_burst.direction = Vector3.UP
	_victory_burst.spread = 110.0
	_victory_burst.gravity = Vector3(0, -0.4, 0)
	_victory_burst.initial_velocity_min = 0.8
	_victory_burst.initial_velocity_max = 2.4
	_victory_burst.scale_amount_min = 0.8
	_victory_burst.scale_amount_max = 1.6
	_victory_burst.mesh = mesh
	_victory_burst.emitting = false
	_root.add_child(_victory_burst)


func _on_trial_completed(_step: int, _hit_count: int) -> void:
	if _celebrated:
		return
	_celebrated = true
	if is_instance_valid(_victory_burst):
		_victory_burst.restart()
		_victory_burst.emitting = true
	var t := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	t.tween_property(_mat_crest, "emission_energy_multiplier", 2.4, 0.9)
	for lamp in _victory_lights:
		if is_instance_valid(lamp):
			t.tween_property(lamp, "light_energy", lamp.light_energy * 1.85, 0.9)


# ---------- Furniture & Prop Builders ----------
func _build_study_desk(body_name: String, pos: Vector3, yaw: float) -> StaticBody3D:
	var desk := _static_body(body_name, pos, yaw, Vector3(1.62, 0.88, 0.78))
	_box(desk, Vector3(0, 0.81, 0), Vector3(1.62, 0.08, 0.78), OAK)
	_box(desk, Vector3(0, 0.72, 0), Vector3(1.42, 0.14, 0.64), DARK_OAK)
	_box(desk, Vector3(0, 0.852, 0.02), Vector3(0.92, 0.012, 0.48), _mat_velvet)
	for side: float in [-1.0, 1.0]:
		_box(desk, Vector3(side * 0.42, 0.72, 0.335), Vector3(0.46, 0.10, 0.03), OAK)
		_sphere(desk, Vector3(side * 0.42, 0.72, 0.36), Vector3(0.024, 0.024, 0.022), BRASS)
	for x: float in [-0.68, 0.68]:
		for z: float in [-0.28, 0.28]:
			_cyl(desk, Vector3(x, 0.39, z), 0.044, 0.76, DARK_OAK)
			_cyl(desk, Vector3(x, 0.04, z), 0.048, 0.08, BRASS)
	_box(desk, Vector3(0, 0.16, 0), Vector3(1.36, 0.05, 0.07), DARK_OAK)
	return desk


func _build_wingback_chair(body_name: String, pos: Vector3, yaw: float) -> void:
	var chair := _static_body(body_name, pos, yaw, Vector3(1.02, 1.32, 0.94))
	_box(chair, Vector3(0, 0.28, 0), Vector3(0.96, 0.20, 0.88), DARK_OAK)
	_box(chair, Vector3(0, 0.42, 0.02), Vector3(0.86, 0.16, 0.84), _mat_velvet)
	_sphere(chair, Vector3(0, 0.52, 0.06), Vector3(0.40, 0.09, 0.36), _mat_cushion)
	_box(chair, Vector3(0, 0.46, 0.45), Vector3(0.82, 0.026, 0.025), _mat_bronze)
	var back := _box(chair, Vector3(0, 0.86, -0.36), Vector3(0.84, 0.92, 0.18), _mat_velvet)
	back.rotation.x = -0.12
	_box(chair, Vector3(0, 1.31, -0.42), Vector3(0.88, 0.10, 0.14), OAK)
	for side: float in [-1.0, 1.0]:
		_box(chair, Vector3(side * 0.42, 0.62, 0.02), Vector3(0.16, 0.22, 0.82), _mat_velvet)
		_sphere(chair, Vector3(side * 0.42, 0.73, 0.36), Vector3(0.095, 0.095, 0.10), _mat_cushion)
		_box(chair, Vector3(side * 0.39, 1.02, -0.24), Vector3(0.12, 0.44, 0.24), _mat_velvet)
		for z: float in [-0.34, 0.34]:
			_cyl(chair, Vector3(side * 0.38, 0.11, z), 0.055, 0.22, DARK_OAK)
	var pillow := _box(chair, Vector3(-0.18, 0.69, -0.18), Vector3(0.28, 0.26, 0.11), _mat_bronze)
	pillow.rotation = Vector3(0.1, 0.18, -0.25)


func _add_desk_lamp(parent: Node3D, base: Vector3, scale_val: float) -> void:
	var lamp := Node3D.new()
	lamp.position = base
	lamp.scale = Vector3.ONE * scale_val
	parent.add_child(lamp)
	_cyl(lamp, Vector3(0, 0.02, 0), 0.11, 0.04, BRASS)
	_cyl(lamp, Vector3(0, 0.18, 0), 0.022, 0.30, BRASS)
	_sphere(lamp, Vector3(0, 0.35, 0.04), Vector3(0.16, 0.08, 0.12), _mat_gold_glow)
	_light(lamp, Vector3(0, 0.32, 0.08), Color(1.0, 0.82, 0.46), 0.95, 2.8)


func _add_handbell(parent: Node3D, base: Vector3, scale_val: float = 1.0) -> void:
	var bell := Node3D.new()
	bell.position = base
	bell.scale = Vector3.ONE * scale_val
	parent.add_child(bell)
	var body := CylinderMesh.new()
	body.top_radius = 0.036
	body.bottom_radius = 0.072
	body.height = 0.095
	_place_mesh(bell, body, Vector3(0, 0.05, 0), BRASS)
	var rim := TorusMesh.new()
	rim.inner_radius = 0.062
	rim.outer_radius = 0.076
	_place_mesh(bell, rim, Vector3(0, 0.008, 0), BRASS)
	_cyl(bell, Vector3(0, 0.14, 0), 0.015, 0.09, DARK_OAK)
	_sphere(bell, Vector3(0, 0.015, 0), Vector3(0.022, 0.022, 0.022), COPPER)


func _add_open_book(parent: Node3D, base: Vector3, scale_val: float) -> void:
	var book := Node3D.new()
	book.position = base
	book.scale = Vector3.ONE * scale_val
	parent.add_child(book)
	for side: float in [-1.0, 1.0]:
		var page := _box(book, Vector3(side * 0.135, 0.02, 0), Vector3(0.25, 0.032, 0.34), _mat_pages)
		page.rotation.z = side * 0.10
		_box(page, Vector3(0, -0.02, 0), Vector3(0.27, 0.012, 0.36), BOOK_RAVEN)


func _add_book_stack(parent: Node3D, base: Vector3, count: int, scale_val: float = 1.0) -> void:
	var covers: Array[Material] = [BOOK_RAVEN, BOOK_GRYFF, BOOK_SLYTH, COPPER]
	var y := base.y
	for i in range(count):
		var h := 0.055 * scale_val
		var w := (0.34 - i * 0.025) * scale_val
		var d := (0.26 - i * 0.018) * scale_val
		var bk := Node3D.new()
		bk.position = Vector3(base.x, y + h * 0.5, base.z)
		bk.rotation.y = (i - 1) * 0.18
		parent.add_child(bk)
		_box(bk, Vector3.ZERO, Vector3(w * 0.92, h * 0.68, d * 0.92), _mat_pages)
		_box(bk, Vector3(0, h * 0.4, 0), Vector3(w, h * 0.18, d), covers[i % covers.size()])
		_box(bk, Vector3(0, -h * 0.4, 0), Vector3(w, h * 0.18, d), covers[i % covers.size()])
		y += h


func _add_inkwell_and_quill(parent: Node3D, base: Vector3) -> void:
	_cyl(parent, base + Vector3(0, 0.035, 0), 0.038, 0.07, OBSIDIAN)
	_cyl(parent, base + Vector3(0, 0.072, 0), 0.028, 0.012, BRASS)
	var quill := Node3D.new()
	quill.position = base + Vector3(0, 0.05, 0)
	quill.rotation.z = -0.38
	parent.add_child(quill)
	_cyl(quill, Vector3(0, 0.11, 0), 0.005, 0.22, BRASS)
	_sphere(quill, Vector3(0.018, 0.18, 0), Vector3(0.035, 0.09, 0.01), PARCHMENT)


func _add_scroll(parent: Node3D, base: Vector3, yaw: float) -> void:
	var s := _cyl(parent, base, 0.024, 0.26, PARCHMENT)
	s.rotation = Vector3(0, yaw, PI / 2.0)
	_cyl(s, Vector3.ZERO, 0.026, 0.022, BOOK_RAVEN)


func _add_globe(parent: Node3D, base: Vector3, radius: float) -> void:
	_cyl(parent, base + Vector3(0, 0.03, 0), radius * 0.58, 0.06, BRASS)
	_cyl(parent, base + Vector3(0, radius * 0.85, 0), radius * 0.14, radius * 1.1, BRASS)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.18, 0.34, 0.56)
	mat.roughness = 0.55
	var center := base + Vector3(0, radius * 1.7, 0)
	_sphere(parent, center, Vector3.ONE * radius, mat)
	var ring := TorusMesh.new()
	ring.inner_radius = radius * 1.08
	ring.outer_radius = radius * 1.16
	_place_mesh(parent, ring, center, BRASS).rotation.z = 0.41


func _add_hourglass(parent: Node3D, base: Vector3) -> void:
	_cyl(parent, base + Vector3(0, 0.015, 0), 0.07, 0.03, DARK_OAK)
	_cyl(parent, base + Vector3(0, 0.245, 0), 0.07, 0.03, DARK_OAK)
	_cyl(parent, base + Vector3(0, 0.13, 0), 0.042, 0.20, _mat_glass)
	for a: float in [0.0, 2.1, 4.2]:
		_cyl(parent, base + Vector3(cos(a) * 0.055, 0.13, sin(a) * 0.055), 0.008, 0.22, BRASS)


func _add_table_armillary(parent: Node3D, base: Vector3) -> void:
	_cyl(parent, base + Vector3(0, 0.025, 0), 0.095, 0.05, BRASS)
	_cyl(parent, base + Vector3(0, 0.12, 0), 0.02, 0.16, BRASS)
	var center := base + Vector3(0, 0.29, 0)
	_sphere(parent, center, Vector3(0.04, 0.04, 0.04), _mat_sapphire_glow)
	for i in range(2):
		var ring := TorusMesh.new()
		ring.inner_radius = 0.12 - i * 0.025
		ring.outer_radius = ring.inner_radius + 0.012
		var inst := _place_mesh(parent, ring, center, BRASS)
		inst.rotation = Vector3(0.5 * i, 0.8 * i, 0.4 * i)
		_desk_orrery_rings.append(inst)


func _add_levitation_cloche(parent: Node3D, base: Vector3) -> void:
	_cyl(parent, base + Vector3(0, 0.018, 0), 0.095, 0.036, DARK_OAK)
	_cyl(parent, base + Vector3(0, 0.135, 0), 0.082, 0.20, _mat_glass)
	_sphere(parent, base + Vector3(0, 0.235, 0), Vector3(0.082, 0.055, 0.082), _mat_glass)
	_sphere(parent, base + Vector3(0, 0.12, 0), Vector3(0.048, 0.016, 0.022), _mat_gold_glow)


# ---------- Low-level Mesh & Physics Helpers ----------
func _static_body(body_name: String, pos: Vector3, yaw: float, size: Vector3, col_offset := Vector3(0.0, INF, 0.0)) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	body.position = pos
	body.rotation.y = yaw
	_root.add_child(body)
	var shape := BoxShape3D.new()
	shape.size = size
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position = Vector3(0.0, size.y * 0.5, 0.0) if col_offset.y == INF else col_offset
	body.add_child(col)
	return body


func _box(parent: Node3D, offset: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _place_mesh(parent, mesh, offset, material)


func _cyl(parent: Node3D, offset: Vector3, radius: float, height: float, material: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	return _place_mesh(parent, mesh, offset, material)


func _sphere(parent: Node3D, offset: Vector3, radii: Vector3, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 16
	mesh.rings = 8
	var node := _place_mesh(parent, mesh, offset, material)
	node.scale = radii
	return node


func _place_mesh(parent: Node3D, mesh: Mesh, offset: Vector3, material: Material) -> MeshInstance3D:
	var inst := MeshInstance3D.new()
	inst.mesh = mesh
	inst.position = offset
	inst.material_override = material
	parent.add_child(inst)
	return inst


func _light(parent: Node3D, offset: Vector3, tint: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = offset
	light.light_color = tint
	light.light_energy = energy
	light.omni_range = reach
	light.light_volumetric_fog_energy = 0.08
	parent.add_child(light)
	return light


func _emissive_mat(tint: Color, energy: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.emission_enabled = true
	mat.emission = tint
	mat.emission_energy_multiplier = energy
	return mat
