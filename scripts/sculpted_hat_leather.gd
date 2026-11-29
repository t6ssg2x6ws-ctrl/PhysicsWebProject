@tool
extends Node3D

const SIDES := 112
const CROWN_ROWS := 104
const BRIM_ROWS := 14
const LEATHER := Color(0.39, 0.255, 0.166)
const SOCKET := Color(0.012, 0.007, 0.004)
const MOUTH_Y := 0.134

@onready var crown: MeshInstance3D = $Crown
@onready var brim: MeshInstance3D = $Brim


func _ready() -> void:
	var crown_mesh := ArrayMesh.new()
	crown_mesh.add_blend_shape(&"Speak")
	var open := _build_surface(CROWN_ROWS, _crown_sample, true)
	var shape := []
	shape.resize(Mesh.ARRAY_MAX)
	shape[Mesh.ARRAY_VERTEX] = open[Mesh.ARRAY_VERTEX]
	shape[Mesh.ARRAY_NORMAL] = open[Mesh.ARRAY_NORMAL]
	crown_mesh.add_surface_from_arrays(
		Mesh.PRIMITIVE_TRIANGLES, _build_surface(CROWN_ROWS, _crown_sample), [shape]
	)
	crown.mesh = crown_mesh
	var brim_mesh := ArrayMesh.new()
	brim_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _build_surface(BRIM_ROWS, _brim_sample))
	brim.mesh = brim_mesh


func _build_surface(rows: int, sample: Callable, mouth_open := false) -> Array:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(rows + 1):
		var height := float(row) / rows
		for side in range(SIDES):
			var angle := TAU * side / SIDES
			var point: Vector3 = sample.call(height, angle)
			var grain := _grain(point)
			var color := LEATHER * (0.85 + 0.25 * grain)
			if rows == CROWN_ROWS and cos(angle) > 0.42:
				var hollow := _socket_depth(point.x, point.y)
				hollow = maxf(hollow, _mouth_depth(point.x, point.y))
				color = color.lerp(SOCKET, smoothstep(0.14, 0.66, hollow))
				if mouth_open:
					var distance := point.y - _mouth_line(point.x)
					var spread := 1.0 - smoothstep(0.075, 0.165, absf(point.x))
					var pull := 1.0 - smoothstep(0.023, 0.083, absf(distance))
					point.y += tanh(distance * 100.0) * 0.037 * spread * pull
				if absf(angle - 0.67) < 0.05 and height > 0.48 and fposmod(height * 25.0, 1.0) < 0.38:
					color = color.lerp(Color(0.50, 0.34, 0.20), 0.66)
			color.a = 1.0
			surface.set_color(color)
			surface.add_vertex(point)
	for row in range(rows):
		for side in range(SIDES):
			var a := row * SIDES + side
			var b := row * SIDES + (side + 1) % SIDES
			surface.add_index(a)
			surface.add_index(a + SIDES)
			surface.add_index(b)
			surface.add_index(b)
			surface.add_index(a + SIDES)
			surface.add_index(b + SIDES)
	surface.generate_normals()
	return surface.commit_to_arrays()


func _crown_sample(height: float, angle: float) -> Vector3:
	var taper := pow(1.0 - height, 0.82)
	var folds := (
		sin(height * 49.0 + sin(angle * 3.0) * 1.5)
		+ 0.48 * sin(height * 88.0 + angle * 5.0)
	)
	var radius := maxf(0.001, taper * (0.252 + 0.020 * folds + 0.012 * sin(3.0 * angle)))
	var x := sin(angle) * radius + 0.35 * pow(height, 3.8)
	var y := 0.77 * height - 0.20 * pow(height, 7.0)
	y += sin(angle * 4.0 + height * 15.0) * 0.016 * taper
	var z := 0.92 * cos(angle) * radius + 0.07 * pow(height, 3.0)
	if cos(angle) > 0.42:
		# Sink the leather surface into two cavities. No separate eye geometry.
		var eye_depth := _socket_depth(x, y)
		var brow_height := 0.286 + 0.24 * absf(x)
		var brow := exp(-pow((y - brow_height) / 0.023, 2.0) - pow((absf(x) - 0.085) / 0.068, 2.0))
		var lip_distance := absf(y - _mouth_line(x))
		var lip_fold := exp(-pow((lip_distance - 0.024) / 0.015, 2.0)) * exp(-pow(x / 0.14, 4.0))
		z += 0.039 * brow - 0.128 * eye_depth + 0.035 * lip_fold - 0.11 * _mouth_depth(x, y)
	return Vector3(x, y, z)


func _socket_depth(x: float, y: float) -> float:
	var center := -0.081 if x < 0.0 else 0.089
	var opening_y := (0.258 if x < 0.0 else 0.251) + 0.26 * (absf(x) - absf(center))
	var width := 0.068 if x < 0.0 else 0.064
	var distance := Vector2((x - center) / width, (y - opening_y) / 0.037).length()
	return 1.0 - smoothstep(0.38, 1.0, distance)


func _mouth_line(x: float) -> float:
	return MOUTH_Y + 0.020 * pow(x / 0.15, 2.0) + x * 0.025


func _mouth_depth(x: float, y: float) -> float:
	var distance := Vector2(x / 0.153, (y - _mouth_line(x)) / 0.023).length()
	return 1.0 - smoothstep(0.42, 1.0, distance)


func _brim_sample(inward: float, angle: float) -> Vector3:
	var width := 1.0 - inward
	var radius := lerpf(0.16, 0.405, width)
	radius += 0.024 * width * sin(3.0 * angle + 0.8)
	var x := radius * sin(angle)
	var z := radius * cos(angle) * 0.91
	var y := 0.022 + width * width * (0.036 * sin(2.0 * angle + 0.35) + 0.026 * sin(3.0 * angle))
	y += 0.009 * exp(-pow((width - 0.96) / 0.045, 2.0))
	return Vector3(x, y, z)


func _grain(point: Vector3) -> float:
	var coarse := sin(point.x * 67.0 + point.z * 42.0) * sin(point.y * 97.0)
	var fine := sin(point.x * 363.0 + point.y * 261.0 + point.z * 389.0)
	return 0.5 + 0.32 * coarse + 0.18 * fine
