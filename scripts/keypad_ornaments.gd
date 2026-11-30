## keypad_ornaments.gd
## Visual-only relief for the antique cipher keypad.
##
## Builds raised brass filigree sitting over dark engraved channels, so the
## decoration reads as carved metal rather than glowing lines. Nothing here
## touches input, state, or any gameplay node.
extends Node3D

@export var gold_material: Material
@export var groove_material: Material

# Local Y heights for the three ornament planes (the node sits at console-local
# y = 0.0725).
const FACE_Y := 0.0
const RIM_Y := 0.008
const SCREEN_Y := 0.0665
const PAD_Y := 0.0445

const SCREEN_CX := -0.35
const PAD_CX := 0.34

var _gold: Material
var _groove: Material


func _ready() -> void:
	_gold = gold_material if gold_material != null else _make_gold()
	_groove = groove_material if groove_material != null else _make_groove()
	_build_faceplate()
	_build_display()
	_build_keypad()


# ── fallback materials if the scene does not provide them ────────────────────
func _make_gold() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.60, 0.46, 0.21)
	m.metallic = 1.0
	m.roughness = 0.34
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _make_groove() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.035, 0.026, 0.018)
	m.metallic = 0.35
	m.roughness = 0.70
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


# ══════════════════════════════════════════════════════════════════════════════
# Faceplate: beaded outer rim, twin C-scroll borders, central medallion column.
# ══════════════════════════════════════════════════════════════════════════════
func _build_faceplate() -> void:
	_bead_rect(Vector2.ZERO, Vector2(0.660, 0.320), RIM_Y, 0.048, 0.0042)
	_garland_v(-0.240, 0.240, -0.652, RIM_Y, true)
	_garland_v(-0.240, 0.240, 0.652, RIM_Y, true)
	_central_column()


func _central_column() -> void:
	var x := -0.015
	var top := Vector3(x, FACE_Y, -0.250)
	var bottom := Vector3(x, FACE_Y, 0.250)
	var seg1 := _bezier(
		top,
		Vector3(x - 0.030, FACE_Y, -0.130),
		Vector3(x + 0.020, FACE_Y, -0.020),
		Vector3(x, FACE_Y, 0.060),
		18
	)
	var seg2 := _bezier(
		Vector3(x, FACE_Y, 0.060),
		Vector3(x - 0.030, FACE_Y, 0.140),
		Vector3(x + 0.020, FACE_Y, 0.210),
		bottom,
		18
	)
	_vine(seg1, 0.0032)
	_vine(seg2, 0.0032)

	_leaf(Vector3(x - 0.011, FACE_Y, -0.200), 0.7, 0.016, 0.0075)
	_leaf(Vector3(x + 0.011, FACE_Y, -0.150), 2.4, 0.016, 0.0075)
	_leaf(Vector3(x - 0.013, FACE_Y, -0.090), 0.7, 0.016, 0.0075)
	_leaf(Vector3(x + 0.012, FACE_Y, -0.030), 2.4, 0.016, 0.0075)
	_leaf(Vector3(x - 0.012, FACE_Y, 0.030), 0.7, 0.016, 0.0075)
	_leaf(Vector3(x + 0.012, FACE_Y, 0.090), 2.4, 0.016, 0.0075)
	_leaf(Vector3(x - 0.013, FACE_Y, 0.150), 0.7, 0.016, 0.0075)
	_leaf(Vector3(x + 0.010, FACE_Y, 0.210), 2.4, 0.016, 0.0075)

	_flower(Vector3(x, FACE_Y, -0.170), 0.034, 8, 0.15)
	_flower(Vector3(x, FACE_Y, 0.000), 0.040, 10, 0.35)
	_flower(Vector3(x, FACE_Y, 0.170), 0.034, 8, 0.60)


# ══════════════════════════════════════════════════════════════════════════════
# Display bezel: four floral bosses linked by thin garlands along the rim.
# ══════════════════════════════════════════════════════════════════════════════
func _build_display() -> void:
	var cx := SCREEN_CX
	_garland_h(cx - 0.250, cx + 0.250, -0.292, SCREEN_Y, true)
	_garland_h(cx - 0.250, cx + 0.250, 0.292, SCREEN_Y, true)
	_garland_v(-0.250, 0.250, cx - 0.272, SCREEN_Y, true)
	_garland_v(-0.250, 0.250, cx + 0.272, SCREEN_Y, true)


# ══════════════════════════════════════════════════════════════════════════════
# Keypad bezel: matching floral bosses and garlands.
# ══════════════════════════════════════════════════════════════════════════════
func _build_keypad() -> void:
	var cx := PAD_CX
	_garland_h(cx - 0.270, cx + 0.270, -0.311, PAD_Y, true)
	_garland_h(cx - 0.270, cx + 0.270, 0.311, PAD_Y, true)
	_garland_v(-0.280, 0.280, cx - 0.291, PAD_Y, true)
	_garland_v(-0.280, 0.280, cx + 0.291, PAD_Y, true)


# ══════════════════════════════════════════════════════════════════════════════
# Ornament primitives
# ══════════════════════════════════════════════════════════════════════════════
func _garland_h(x0: float, x1: float, z: float, y: float, flower: bool) -> void:
	var mid := (x0 + x1) * 0.5
	var pts := _bezier(
		Vector3(x0, y, z),
		Vector3(mid - (x1 - x0) * 0.20, y, z - 0.004),
		Vector3(mid + (x1 - x0) * 0.20, y, z + 0.004),
		Vector3(x1, y, z),
		20
	)
	_vine(pts, 0.0026)
	if flower:
		_flower(Vector3(mid, y, z), 0.028, 8, 0.20)
	_leaf(Vector3(x0 + (x1 - x0) * 0.25, y, z), 0.4, 0.013, 0.006)
	_leaf(Vector3(x0 + (x1 - x0) * 0.75, y, z), -0.4, 0.013, 0.006)


func _garland_v(z0: float, z1: float, x: float, y: float, flower: bool) -> void:
	var mid := (z0 + z1) * 0.5
	var pts := _bezier(
		Vector3(x, y, z0),
		Vector3(x - 0.004, y, mid - (z1 - z0) * 0.20),
		Vector3(x + 0.004, y, mid + (z1 - z0) * 0.20),
		Vector3(x, y, z1),
		20
	)
	_vine(pts, 0.0026)
	if flower:
		_flower(Vector3(x, y, mid), 0.028, 8, 0.20)
	_leaf(Vector3(x, y, z0 + (z1 - z0) * 0.25), 1.2, 0.013, 0.006)
	_leaf(Vector3(x, y, z0 + (z1 - z0) * 0.75), -1.2, 0.013, 0.006)


func _vine(points: PackedVector3Array, radius: float) -> void:
	var raised := PackedVector3Array()
	var groove := PackedVector3Array()
	for p in points:
		raised.append(p + Vector3(0, 0.0015, 0))
		groove.append(p + Vector3(0, -0.0010, 0))
	var gm := _tube(groove, radius * 1.7, 8)
	if gm.get_surface_count() > 0:
		_add(gm, _groove, Vector3.ZERO, 0.0, Vector3.ONE, "EngravedChannel")
	var rm := _tube(raised, radius, 8)
	if rm.get_surface_count() > 0:
		_add(rm, _gold, Vector3.ZERO, 0.0, Vector3.ONE, "RaisedFiligree")


func _leaf(pos: Vector3, angle: float, length: float, width: float) -> void:
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 12
	sm.rings = 6
	_add(sm, _gold, pos + Vector3(0, 0.002, 0), -angle, Vector3(length, 0.0035, width), "Leaf")


func _flower(pos: Vector3, radius: float, petals: int, seed_angle: float) -> void:
	# dark ring carved around the flower base
	var ring := TorusMesh.new()
	ring.inner_radius = radius * 1.18
	ring.outer_radius = radius * 1.38
	ring.rings = 24
	ring.ring_segments = 8
	_add(ring, _groove, pos + Vector3(0, -0.0015, 0), 0.0, Vector3.ONE, "FlowerGroove")

	var petal_len := radius * 0.78
	var petal_w := radius * 0.34
	for i in range(petals):
		var ang := seed_angle + TAU * float(i) / float(petals)
		var dir := Vector3(cos(ang), 0, sin(ang))
		var ppos := pos + dir * (radius * 0.52) + Vector3(0, 0.0022, 0)
		var sm := SphereMesh.new()
		sm.radius = 1.0
		sm.height = 2.0
		sm.radial_segments = 12
		sm.rings = 6
		_add(sm, _gold, ppos, -ang, Vector3(petal_len, 0.0035, petal_w), "Petal")

	var center := CylinderMesh.new()
	center.top_radius = radius * 0.30
	center.bottom_radius = radius * 0.38
	center.height = 0.007
	center.radial_segments = 20
	_add(center, _gold, pos + Vector3(0, 0.0045, 0), 0.0, Vector3.ONE, "FlowerCenter")

	var boss := SphereMesh.new()
	boss.radius = radius * 0.14
	boss.height = radius * 0.28
	boss.radial_segments = 12
	boss.rings = 6
	_add(boss, _gold, pos + Vector3(0, 0.0090, 0), 0.0, Vector3.ONE, "FlowerBoss")


func _bead(pos: Vector3, r: float) -> void:
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 12
	sm.rings = 6
	_add(sm, _gold, pos + Vector3(0, 0.0010, 0), 0.0, Vector3.ONE, "Bead")


func _bead_rect(center: Vector2, half: Vector2, y: float, spacing: float, r: float) -> void:
	var nx := maxi(2, int(round(half.x * 2.0 / spacing)))
	var nz := maxi(2, int(round(half.y * 2.0 / spacing)))
	for i in range(nx + 1):
		var x := center.x - half.x + half.x * 2.0 * float(i) / float(nx)
		_bead(Vector3(x, y, center.y - half.y), r)
		_bead(Vector3(x, y, center.y + half.y), r)
	for i in range(1, nz):
		var z := center.y - half.y + half.y * 2.0 * float(i) / float(nz)
		_bead(Vector3(center.x - half.x, y, z), r)
		_bead(Vector3(center.x + half.x, y, z), r)


# ══════════════════════════════════════════════════════════════════════════════
# Geometry helpers
# ══════════════════════════════════════════════════════════════════════════════
func _bezier(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, steps: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var u := 1.0 - t
		out.append(
			p0 * (u * u * u)
			+ p1 * (3.0 * u * u * t)
			+ p2 * (3.0 * u * t * t)
			+ p3 * (t * t * t)
		)
	return out


func _tube(points: PackedVector3Array, radius: float, sides: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(points.size() - 1):
		var a := points[i]
		var b := points[i + 1]
		var d := b - a
		if d.length_squared() < 0.00000001:
			continue
		d = d.normalized()
		var up := Vector3.UP
		if absf(d.dot(up)) > 0.98:
			up = Vector3.RIGHT
		var side := d.cross(up).normalized()
		var up2 := side.cross(d).normalized()
		for j in range(sides):
			var a0 := TAU * float(j) / float(sides)
			var a1 := TAU * float(j + 1) / float(sides)
			var o0 := side * cos(a0) * radius + up2 * sin(a0) * radius
			var o1 := side * cos(a1) * radius + up2 * sin(a1) * radius
			var n0 := o0.normalized()
			var n1 := o1.normalized()
			var p0 := a + o0
			var p1 := a + o1
			var p2 := b + o1
			var p3 := b + o0
			st.set_normal(n0)
			st.add_vertex(p0)
			st.set_normal(n1)
			st.add_vertex(p1)
			st.set_normal(n1)
			st.add_vertex(p2)
			st.set_normal(n0)
			st.add_vertex(p0)
			st.set_normal(n1)
			st.add_vertex(p2)
			st.set_normal(n0)
			st.add_vertex(p3)
	return st.commit()


func _add(mesh: Mesh, mat: Material, pos: Vector3, rot_y: float, scl: Vector3, node_name: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = Vector3(0, rot_y, 0)
	mi.scale = scl
	add_child(mi)
	return mi
