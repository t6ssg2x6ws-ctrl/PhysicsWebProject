class_name WizardRobe
extends Node3D

## WizardRobe
## Procedural cozy 3D Hogwarts Wizard Robe Set modeled after the stylized uniform:
## - Open flared black wizard robe with wide bell sleeves & skin-toned hands
## - Inner charcoal-grey sweater vest with house-colored V-neck & hem stripes
## - White collared shirt & striped house necktie
## - 2x2 checkered House crest shield badge on the left chest
## - Striped house scarf wrapped around the neck with fringed front tail

const HOUSE_PALETTES := {
	"Gryffindor": {
		"primary": Color(0.65, 0.10, 0.10, 1.0),   # Scarlet Crimson
		"accent": Color(0.90, 0.70, 0.18, 1.0),    # Gryffindor Gold
		"crest_border": Color(0.90, 0.70, 0.18, 1.0)
	},
	"Slytherin": {
		"primary": Color(0.09, 0.38, 0.21, 1.0),   # Emerald Green
		"accent": Color(0.78, 0.80, 0.84, 1.0),    # Slytherin Silver
		"crest_border": Color(0.78, 0.80, 0.84, 1.0)
	},
	"Ravenclaw": {
		"primary": Color(0.10, 0.20, 0.50, 1.0),   # Midnight Sapphire
		"accent": Color(0.78, 0.54, 0.25, 1.0),    # Ravenclaw Bronze
		"crest_border": Color(0.78, 0.54, 0.25, 1.0)
	},
	"Hufflepuff": {
		"primary": Color(0.90, 0.70, 0.18, 1.0),   # Canary Yellow Gold
		"accent": Color(0.16, 0.14, 0.13, 1.0),    # Badger Charcoal
		"crest_border": Color(0.90, 0.70, 0.18, 1.0)
	}
}

var current_house: String = "Gryffindor"

# Shared materials
var robe_black_mat: StandardMaterial3D
var robe_lining_mat: StandardMaterial3D
var vest_grey_mat: StandardMaterial3D
var shirt_white_mat: StandardMaterial3D
var house_primary_mat: StandardMaterial3D
var house_accent_mat: StandardMaterial3D
var crest_border_mat: StandardMaterial3D
var skin_mat: StandardMaterial3D

var hand_left: MeshInstance3D
var hand_right: MeshInstance3D

func _ready() -> void:
	_init_materials()
	_build_robe_geometry()
	set_house(current_house)

func _init_materials() -> void:
	robe_black_mat = StandardMaterial3D.new()
	robe_black_mat.albedo_color = Color(0.10, 0.10, 0.115, 1.0)
	robe_black_mat.roughness = 0.86
	robe_black_mat.metallic_specular = 0.12

	robe_lining_mat = StandardMaterial3D.new()
	robe_lining_mat.albedo_color = Color(0.04, 0.04, 0.05, 1.0)
	robe_lining_mat.roughness = 0.92

	vest_grey_mat = StandardMaterial3D.new()
	vest_grey_mat.albedo_color = Color(0.28, 0.29, 0.32, 1.0)
	vest_grey_mat.roughness = 0.88
	vest_grey_mat.metallic_specular = 0.10

	shirt_white_mat = StandardMaterial3D.new()
	shirt_white_mat.albedo_color = Color(0.96, 0.96, 0.95, 1.0)
	shirt_white_mat.roughness = 0.75

	house_primary_mat = StandardMaterial3D.new()
	house_primary_mat.roughness = 0.78
	house_primary_mat.metallic_specular = 0.15

	house_accent_mat = StandardMaterial3D.new()
	house_accent_mat.roughness = 0.72
	house_accent_mat.metallic_specular = 0.20

	crest_border_mat = StandardMaterial3D.new()
	crest_border_mat.roughness = 0.45
	crest_border_mat.metallic = 0.25

func set_house(house_name: String) -> void:
	var key := house_name if HOUSE_PALETTES.has(house_name) else "Gryffindor"
	current_house = key
	if not house_primary_mat:
		return
	var palette: Dictionary = HOUSE_PALETTES[key]
	house_primary_mat.albedo_color = palette["primary"]
	house_accent_mat.albedo_color = palette["accent"]
	crest_border_mat.albedo_color = palette["crest_border"]

func set_skin_material(mat: StandardMaterial3D) -> void:
	skin_mat = mat
	if hand_left and mat:
		hand_left.material_override = mat
	if hand_right and mat:
		hand_right.material_override = mat

func get_house_palette(house_name: String) -> Dictionary:
	var key := house_name if HOUSE_PALETTES.has(house_name) else "Gryffindor"
	return HOUSE_PALETTES[key]

# ------------------------------------------------------------------------------
# Procedural Cozy Mesh Builders
# ------------------------------------------------------------------------------
func _build_robe_geometry() -> void:
	_build_inner_vest()
	_build_shirt_and_tie()
	_build_outer_cloak()
	_build_bell_sleeves()
	_build_house_crest()
	_build_scarf()

func _add_mesh_node(node_name: String, mesh: Mesh, mat: Material, xform: Transform3D = Transform3D.IDENTITY) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = mat
	mi.transform = xform
	add_child(mi)
	return mi

func _build_inner_vest() -> void:
	# Tapered elliptical grey sweater vest from y=0.20 to y=0.73
	var rings := [
		{"y": 0.20, "rx": 0.355, "rz": 0.295},
		{"y": 0.34, "rx": 0.340, "rz": 0.285},
		{"y": 0.52, "rx": 0.305, "rz": 0.260},
		{"y": 0.66, "rx": 0.275, "rz": 0.238},
		{"y": 0.73, "rx": 0.250, "rz": 0.220},
	]
	var vest_mesh := _create_closed_frustum(rings, 28)
	_add_mesh_node("InnerVest", vest_mesh, vest_grey_mat)

	# Bottom hem stripes (accent thin stripe above primary wider stripe, matching photo)
	var hem_primary := _create_front_band_mesh(0.224, 0.244, 0.353, 0.349, 0.298, 0.295, 0.56, 20)
	_add_mesh_node("VestHemStripePrimary", hem_primary, house_primary_mat)

	var hem_accent := _create_front_band_mesh(0.246, 0.259, 0.349, 0.347, 0.295, 0.293, 0.56, 20)
	_add_mesh_node("VestHemStripeAccent", hem_accent, house_accent_mat)

func _build_shirt_and_tie() -> void:
	# White shirt V-triangle inlaid cleanly on upper chest
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p_bot := Vector3(0.0, 0.495, 0.270)
	var p_top_l := Vector3(-0.112, 0.715, 0.228)
	var p_top_r := Vector3(0.112, 0.715, 0.228)
	var p_top_c := Vector3(0.0, 0.725, 0.240)
	_add_tri(st, p_bot, p_top_l, p_top_c)
	_add_tri(st, p_bot, p_top_c, p_top_r)
	st.generate_normals()
	_add_mesh_node("ShirtFront", st.commit(), shirt_white_mat)

	# Shirt collar flaps
	var collar_mesh := BoxMesh.new()
	collar_mesh.size = Vector3(0.064, 0.042, 0.020)
	var col_l_xform := Transform3D(Basis.from_euler(Vector3(-0.22, 0.15, -0.45)), Vector3(-0.048, 0.676, 0.245))
	var col_r_xform := Transform3D(Basis.from_euler(Vector3(-0.22, -0.15, 0.45)), Vector3(0.048, 0.676, 0.245))
	_add_mesh_node("CollarLeft", collar_mesh, shirt_white_mat, col_l_xform)
	_add_mesh_node("CollarRight", collar_mesh, shirt_white_mat, col_r_xform)

	# V-neck sweater trim (accent inner, primary outer)
	var trim_len := 0.250
	var trim_box_inner := BoxMesh.new()
	trim_box_inner.size = Vector3(0.014, trim_len, 0.018)
	var trim_box_outer := BoxMesh.new()
	trim_box_outer.size = Vector3(0.018, trim_len + 0.01, 0.018)

	for side: float in [-1.0, 1.0]:
		var suffix: String = "Left" if side < 0 else "Right"
		var angle_z: float = side * 0.45
		var rot := Basis.from_euler(Vector3(-0.19, side * 0.12, angle_z))
		var pos_in := Vector3(side * 0.058, 0.602, 0.252)
		var pos_out := Vector3(side * 0.070, 0.598, 0.248)
		_add_mesh_node("VTrimInner" + suffix, trim_box_inner, house_accent_mat, Transform3D(rot, pos_in))
		_add_mesh_node("VTrimOuter" + suffix, trim_box_outer, house_primary_mat, Transform3D(rot, pos_out))

	# Striped necktie knot + blade
	var knot_mesh := BoxMesh.new()
	knot_mesh.size = Vector3(0.036, 0.032, 0.024)
	_add_mesh_node("TieKnot", knot_mesh, house_primary_mat, Transform3D(Basis.from_euler(Vector3(-0.18, 0, 0)), Vector3(0.0, 0.662, 0.252)))

	var tie_segments := 5
	for i in tie_segments:
		var t := float(i) / float(tie_segments)
		var seg_h := 0.027
		var seg_w := lerpf(0.026, 0.040, t)
		var seg_y := 0.635 - float(i) * (seg_h - 0.002)
		var seg_z := lerpf(0.256, 0.273, t)
		var seg_mesh := BoxMesh.new()
		seg_mesh.size = Vector3(seg_w, seg_h, 0.016)
		var mat := house_accent_mat if (i % 2 == 0) else house_primary_mat
		_add_mesh_node("TieSeg_%d" % i, seg_mesh, mat, Transform3D(Basis.from_euler(Vector3(-0.19, 0, 0)), Vector3(0.0, seg_y, seg_z)))

	# Pointed tie tip
	var tip_mesh := PrismMesh.new()
	tip_mesh.size = Vector3(0.038, 0.028, 0.016)
	_add_mesh_node("TieTip", tip_mesh, house_primary_mat, Transform3D(Basis.from_euler(Vector3(PI - 0.19, 0, 0)), Vector3(0.0, 0.503, 0.275)))

func _build_outer_cloak() -> void:
	# Thick open A-line black robe wrapping back and sides with front opening
	var levels := [
		{"y": 0.15, "rx": 0.455, "rz": 0.385, "open": 0.56},
		{"y": 0.30, "rx": 0.425, "rz": 0.360, "open": 0.52},
		{"y": 0.48, "rx": 0.385, "rz": 0.325, "open": 0.48},
		{"y": 0.64, "rx": 0.340, "rz": 0.285, "open": 0.44},
		{"y": 0.74, "rx": 0.305, "rz": 0.255, "open": 0.40},
	]
	var thickness := 0.032
	var arc_steps := 32

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var outer_rings: Array = []
	var inner_rings: Array = []

	for lvl in levels:
		var y: float = lvl["y"]
		var rx: float = lvl["rx"]
		var rz: float = lvl["rz"]
		var open_a: float = lvl["open"]
		var start_a := open_a
		var end_a := TAU - open_a

		var o_ring: Array[Vector3] = []
		var i_ring: Array[Vector3] = []
		for s in range(arc_steps + 1):
			var a := lerpf(start_a, end_a, float(s) / float(arc_steps))
			var sx := sin(a)
			var cz := cos(a)
			o_ring.append(Vector3(rx * sx, y, rz * cz))
			i_ring.append(Vector3((rx - thickness) * sx, y, (rz - thickness) * cz))
		outer_rings.append(o_ring)
		inner_rings.append(i_ring)

	# Outer shell, inner shell, front lapels, bottom hem, top shoulder cap
	for l in range(levels.size() - 1):
		var o0: Array[Vector3] = outer_rings[l]
		var o1: Array[Vector3] = outer_rings[l + 1]
		var i0: Array[Vector3] = inner_rings[l]
		var i1: Array[Vector3] = inner_rings[l + 1]

		for s in range(arc_steps):
			# Outer surface (CW from outside -> normals pointing outward)
			_add_quad(st, o0[s], o1[s], o1[s + 1], o0[s + 1])
			# Inner surface (CW from inside -> normals pointing inward)
			_add_quad(st, i0[s + 1], i1[s + 1], i1[s], i0[s])

		# Front lapel edges closing thickness
		_add_quad(st, o0[0], o1[0], i1[0], i0[0])
		_add_quad(st, i0[arc_steps], i1[arc_steps], o1[arc_steps], o0[arc_steps])

	# Bottom hem cap (CW from below)
	var ob: Array[Vector3] = outer_rings[0]
	var ib: Array[Vector3] = inner_rings[0]
	for s in range(arc_steps):
		_add_quad(st, ib[s], ob[s], ob[s + 1], ib[s + 1])

	# Top shoulder cap (CW from above)
	var ot: Array[Vector3] = outer_rings[levels.size() - 1]
	var it: Array[Vector3] = inner_rings[levels.size() - 1]
	for s in range(arc_steps):
		_add_quad(st, ot[s], it[s], it[s + 1], ot[s + 1])

	st.generate_normals()
	_add_mesh_node("RobeCloak", st.commit(), robe_black_mat)

func _build_bell_sleeves() -> void:
	for side: float in [-1.0, 1.0]:
		var suffix: String = "Left" if side < 0 else "Right"
		var sleeve_root := Node3D.new()
		sleeve_root.name = "SleeveGroup" + suffix
		sleeve_root.position = Vector3(side * 0.255, 0.645, 0.0)
		# Angle outward ~34 deg (like the A-pose in the photo) and slightly forward
		sleeve_root.rotation = Vector3(-0.08, 0.0, side * 0.58)
		add_child(sleeve_root)

		# Flared hollow bell sleeve via frustum + inner cuff (ordered bottom-to-top)
		var s_levels := [
			{"y": -0.37, "rx": 0.168, "rz": 0.168},
			{"y": -0.18, "rx": 0.135, "rz": 0.135},
			{"y": 0.02,  "rx": 0.110, "rz": 0.110},
		]
		var sleeve_mesh := _create_closed_frustum(s_levels, 20)
		var sleeve_mi := MeshInstance3D.new()
		sleeve_mi.name = "Sleeve" + suffix
		sleeve_mi.mesh = sleeve_mesh
		sleeve_mi.material_override = robe_black_mat
		sleeve_root.add_child(sleeve_mi)

		# Dark recessed inner cuff disc
		var cuff_disc := CylinderMesh.new()
		cuff_disc.top_radius = 0.145
		cuff_disc.bottom_radius = 0.145
		cuff_disc.height = 0.02
		var cuff_mi := MeshInstance3D.new()
		cuff_mi.name = "CuffInside" + suffix
		cuff_mi.mesh = cuff_disc
		cuff_mi.material_override = robe_lining_mat
		cuff_mi.position = Vector3(0.0, -0.365, 0.0)
		sleeve_root.add_child(cuff_mi)

		# Cute rounded skin-toned hand peeking out of the sleeve
		var hand_mesh := SphereMesh.new()
		hand_mesh.radius = 0.074
		hand_mesh.height = 0.16
		var hand_mi := MeshInstance3D.new()
		hand_mi.name = "Hand" + suffix
		hand_mi.mesh = hand_mesh
		hand_mi.position = Vector3(0.0, -0.395, 0.0)
		if skin_mat:
			hand_mi.material_override = skin_mat
		sleeve_root.add_child(hand_mi)

		if side < 0:
			hand_left = hand_mi
		else:
			hand_right = hand_mi

func _build_house_crest() -> void:
	# Positioned on wearer's left chest (viewer's right, +X)
	var crest_root := Node3D.new()
	crest_root.name = "HouseCrest"
	crest_root.position = Vector3(0.205, 0.535, 0.278)
	crest_root.rotation = Vector3(-0.18, 0.48, 0.0)
	add_child(crest_root)

	# Shield outer border
	var border_mesh := _create_shield_mesh(0.095, 0.112, 0.012)
	var border_mi := MeshInstance3D.new()
	border_mi.name = "CrestBorder"
	border_mi.mesh = border_mesh
	border_mi.material_override = crest_border_mat
	crest_root.add_child(border_mi)

	# 2x2 checkered quadrants inside the shield (matching the photo)
	var q_w := 0.036
	var q_h := 0.042
	var q_box := BoxMesh.new()
	q_box.size = Vector3(q_w, q_h, 0.008)

	var quads := [
		{"name": "QTopLeft",  "pos": Vector3(-0.019,  0.022, 0.006), "mat": house_primary_mat},
		{"name": "QTopRight", "pos": Vector3( 0.019,  0.022, 0.006), "mat": house_accent_mat},
		{"name": "QBotLeft",  "pos": Vector3(-0.019, -0.020, 0.006), "mat": house_accent_mat},
		{"name": "QBotRight", "pos": Vector3( 0.019, -0.020, 0.006), "mat": house_primary_mat},
	]
	for q in quads:
		var mi := MeshInstance3D.new()
		mi.name = q["name"]
		mi.mesh = q_box
		mi.material_override = q["mat"]
		mi.position = q["pos"]
		crest_root.add_child(mi)

func _build_scarf() -> void:
	var scarf_root := Node3D.new()
	scarf_root.name = "Scarf"
	add_child(scarf_root)

	# 1. Cozy striped neck wrap ring around the collar (y = 0.725)
	var collar_segs := 16
	var rx := 0.255
	var rz := 0.228
	var tube_r := 0.056

	for i in range(collar_segs):
		var a0 := (float(i) / float(collar_segs)) * TAU
		var a1 := (float(i + 1) / float(collar_segs)) * TAU
		var seg_mesh := _create_torus_arc_segment(rx, rz, tube_r, a0, a1, 4, 12)
		var mi := MeshInstance3D.new()
		mi.name = "ScarfCollarSeg_%d" % i
		mi.mesh = seg_mesh
		# Alternate primary/accent every 2 segments for clean bold scarf stripes
		mi.material_override = house_primary_mat if ((i >> 1) % 2 == 0) else house_accent_mat
		mi.position = Vector3(0.0, 0.725, 0.0)
		scarf_root.add_child(mi)

	# 2. Cozy scarf wrap knot on front-left
	var knot_mesh := SphereMesh.new()
	knot_mesh.radius = 0.072
	knot_mesh.height = 0.115
	var knot_mi := MeshInstance3D.new()
	knot_mi.name = "ScarfKnot"
	knot_mi.mesh = knot_mesh
	knot_mi.material_override = house_accent_mat
	knot_mi.position = Vector3(-0.115, 0.695, 0.232)
	knot_mi.scale = Vector3(1.15, 0.9, 0.85)
	scarf_root.add_child(knot_mi)

	# 3. Striped hanging scarf tail draping down viewer's left side (x < 0)
	var tail_stripes := 8
	var tail_top_y := 0.665
	var tail_bot_y := 0.235
	var stripe_h := (tail_top_y - tail_bot_y) / float(tail_stripes)

	for i in range(tail_stripes):
		var t := (float(i) + 0.5) / float(tail_stripes)
		var sy := lerpf(tail_top_y, tail_bot_y, t)
		var sx := lerpf(-0.145, -0.220, t)
		var sz := lerpf(0.255, 0.340, t)
		var rot_y := lerpf(-0.42, -0.46, t)

		var stripe_box := BoxMesh.new()
		stripe_box.size = Vector3(0.105, stripe_h + 0.002, 0.028)
		var mi := MeshInstance3D.new()
		mi.name = "ScarfTailSeg_%d" % i
		mi.mesh = stripe_box
		mi.material_override = house_primary_mat if (i % 2 == 0) else house_accent_mat
		mi.position = Vector3(sx, sy, sz)
		mi.rotation = Vector3(-0.22, rot_y, -0.16)
		scarf_root.add_child(mi)

	# 4. Cute little fringe tassels at the bottom of the scarf tail
	var tassel_mesh := CylinderMesh.new()
	tassel_mesh.top_radius = 0.009
	tassel_mesh.bottom_radius = 0.006
	tassel_mesh.height = 0.042
	for j in range(4):
		var offset_x := lerpf(-0.036, 0.036, float(j) / 3.0)
		var t_mi := MeshInstance3D.new()
		t_mi.name = "ScarfFringe_%d" % j
		t_mi.mesh = tassel_mesh
		t_mi.material_override = house_accent_mat if (j % 2 == 0) else house_primary_mat
		t_mi.position = Vector3(-0.226 + offset_x * 0.9, tail_bot_y - 0.022, 0.346 - offset_x * 0.4)
		t_mi.rotation = Vector3(-0.22, -0.46, -0.16)
		scarf_root.add_child(t_mi)

# ------------------------------------------------------------------------------
# Low-level SurfaceTool Geometry Helpers
# ------------------------------------------------------------------------------
func _add_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

func _add_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_add_tri(st, a, b, c)
	_add_tri(st, a, c, d)

func _create_closed_frustum(levels: Array, radial_steps: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var rings: Array = []
	for lvl in levels:
		var ring: Array[Vector3] = []
		var y: float = lvl["y"]
		var rx: float = lvl["rx"]
		var rz: float = lvl["rz"]
		for s in range(radial_steps + 1):
			var a := (float(s) / float(radial_steps)) * TAU
			ring.append(Vector3(rx * sin(a), y, rz * cos(a)))
		rings.append(ring)

	for l in range(levels.size() - 1):
		var r0: Array[Vector3] = rings[l]
		var r1: Array[Vector3] = rings[l + 1]
		for s in range(radial_steps):
			_add_quad(st, r0[s], r1[s], r1[s + 1], r0[s + 1])

	# Bottom cap (CW from below)
	var b_center := Vector3(0.0, levels[0]["y"], 0.0)
	var b_ring: Array[Vector3] = rings[0]
	for s in range(radial_steps):
		_add_tri(st, b_center, b_ring[s], b_ring[s + 1])

	# Top cap (CW from above)
	var t_center := Vector3(0.0, levels[levels.size() - 1]["y"], 0.0)
	var t_ring: Array[Vector3] = rings[levels.size() - 1]
	for s in range(radial_steps):
		_add_tri(st, t_center, t_ring[s + 1], t_ring[s])

	st.generate_normals()
	return st.commit()

func _create_front_band_mesh(y0: float, y1: float, rx0: float, rx1: float, rz0: float, rz1: float, half_angle: float, steps: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in range(steps):
		var a0 := lerpf(-half_angle, half_angle, float(s) / float(steps))
		var a1 := lerpf(-half_angle, half_angle, float(s + 1) / float(steps))
		var p00 := Vector3(rx0 * sin(a0), y0, rz0 * cos(a0))
		var p01 := Vector3(rx0 * sin(a1), y0, rz0 * cos(a1))
		var p11 := Vector3(rx1 * sin(a1), y1, rz1 * cos(a1))
		var p10 := Vector3(rx1 * sin(a0), y1, rz1 * cos(a0))
		_add_quad(st, p00, p10, p11, p01)
	st.generate_normals()
	return st.commit()

func _create_shield_mesh(width: float, height: float, depth: float) -> ArrayMesh:
	var hw := width * 0.5
	var hh := height * 0.5
	var profile := [
		Vector2(-hw, hh),
		Vector2(hw, hh),
		Vector2(hw, -hh * 0.25),
		Vector2(hw * 0.55, -hh * 0.72),
		Vector2(0.0, -hh),
		Vector2(-hw * 0.55, -hh * 0.72),
		Vector2(-hw, -hh * 0.25),
	]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var f_center := Vector3(0.0, 0.0, depth * 0.5)
	var b_center := Vector3(0.0, 0.0, -depth * 0.5)
	var n := profile.size()
	for i in range(n):
		var p0: Vector2 = profile[i]
		var p1: Vector2 = profile[(i + 1) % n]
		var f0 := Vector3(p0.x, p0.y, depth * 0.5)
		var f1 := Vector3(p1.x, p1.y, depth * 0.5)
		var b0 := Vector3(p0.x, p0.y, -depth * 0.5)
		var b1 := Vector3(p1.x, p1.y, -depth * 0.5)
		_add_tri(st, f_center, f0, f1)
		_add_tri(st, b_center, b1, b0)
		_add_quad(st, f0, b0, b1, f1)
	st.generate_normals()
	return st.commit()

func _create_torus_arc_segment(rx: float, rz: float, tube_r: float, a_start: float, a_end: float, u_steps: int, v_steps: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var grid: Array = []
	for u in range(u_steps + 1):
		var a := lerpf(a_start, a_end, float(u) / float(u_steps))
		var center := Vector3(rx * sin(a), 0.0, rz * cos(a))
		var radial := Vector3(sin(a), 0.0, cos(a)).normalized()
		var ring: Array[Vector3] = []
		for v in range(v_steps + 1):
			var phi := (float(v) / float(v_steps)) * TAU
			var offset := radial * (tube_r * cos(phi)) + Vector3(0.0, tube_r * sin(phi), 0.0)
			ring.append(center + offset)
		grid.append(ring)

	for u in range(u_steps):
		var r0: Array[Vector3] = grid[u]
		var r1: Array[Vector3] = grid[u + 1]
		for v in range(v_steps):
			_add_quad(st, r0[v], r0[v + 1], r1[v + 1], r1[v])

	st.generate_normals()
	return st.commit()
