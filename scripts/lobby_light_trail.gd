extends MultiMeshInstance3D

const DRIFT_SPEED := 0.48

var _curve: Curve3D
var _length := 0.0
var _travel := 0.0


func configure(points: Array[Vector3]) -> void:
	var curve := Curve3D.new()
	for i in range(points.size()):
		var previous := points[maxi(0, i - 1)]
		var next := points[mini(points.size() - 1, i + 1)]
		var tangent := (next - previous) / 6.0
		curve.add_point(points[i], -tangent, tangent)
	_length = curve.get_baked_length()
	_curve = curve

	var gold := StandardMaterial3D.new()
	gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gold.albedo_color = Color("ffc175")
	gold.emission_enabled = true
	gold.emission = Color("ff9b47")
	gold.emission_energy_multiplier = 2.1
	var mote := SphereMesh.new()
	mote.radius = 0.017
	mote.height = 0.034
	mote.radial_segments = 6
	mote.rings = 3
	mote.material = gold
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mote
	multimesh.instance_count = maxi(48, int(_length * 20))
	var bounds := AABB(points[0], Vector3.ZERO)
	for point in points:
		bounds = bounds.expand(point)
	multimesh.custom_aabb = bounds.grow(0.6)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_update_motes()


func _process(delta: float) -> void:
	if not visible or _curve == null:
		return
	_travel = fposmod(_travel + delta * DRIFT_SPEED, _length)
	_update_motes()


func _update_motes() -> void:
	for i in range(multimesh.instance_count):
		var phase := float(i) * 2.39996
		var distance := fposmod(_travel + (i + 0.4 * sin(phase)) * _length / multimesh.instance_count, _length)
		var point := _curve.sample_baked(distance, true)
		point.x += sin(distance * 4.0 + phase) * 0.13
		point.y += cos(distance * 3.3 + phase) * 0.12
		point.z += sin(phase) * 0.12
		var fade := smoothstep(0.0, 0.25, minf(distance, _length - distance))
		var size := maxf(0.001, fade * (0.56 + 0.34 * sin(phase + distance * 6.0)))
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * size), point))
