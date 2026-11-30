extends Node3D

signal awakened

const OAK := preload("res://assets/materials/mat_oak_wood.tres")
const PARCHMENT := preload("res://assets/materials/mat_parchment.tres")
const LightTrail := preload("res://scripts/lobby_light_trail.gd")
const LobbyFurnishings := preload("res://scripts/lobby_furnishings.gd")
const SoundFX := preload("res://scripts/audio/sound_fx.gd")

@onready var _candles: Array[Node3D] = [$Candle3, $Candle4, $Candle1, $Candle2]
@onready var _banners: Array[Node3D] = [
	$BannerRavenclaw, $BannerHufflepuff, $BannerGryffindor, $BannerSlytherin,
]
@onready var _sconces: Array[Node3D] = [$SconceW1, $SconceW2, $SconceE1, $SconceE2]

var _banner_lights: Array[OmniLight3D] = []
var _books: Array[Node3D] = []
var _rune_path: Node3D
var _door_path: Node3D
var _sealed_crest: Node3D
var _ward_light: OmniLight3D
var _ambience: AudioStreamPlayer3D
var _time := 0.0
var _is_awake := false


func _ready() -> void:
	$LobbyRune.activated.connect(_awaken_hall)
	for candle in _candles:
		_set_candle_lit(candle, false)
	for sconce in _sconces:
		sconce.get_node("SconceLight").base_energy = 0.65
	$Chandelier/ChandelierLight.base_energy = 0.4
	for i in range(1, 7):
		$Chandelier.get_node("Flame%d" % i).hide()

	var colors := [Color("639cff"), Color("ffd460"), Color("ff675b"), Color("55ed9a")]
	for i in range(_banners.size()):
		_banner_lights.append(_add_light(_banners[i], Vector3(0, 0.25, 0.75), colors[i], 0.0, 2.1))

	_rune_path = _create_path("RunePath", [
		Vector3(0.20, 0.23, 7.0), Vector3(-0.35, 0.30, 6.3),
		Vector3(-0.88, 0.38, 5.85), Vector3(-1.15, 0.72, 5.45),
		Vector3(-1.55, 1.28, 5.24),
	])
	_door_path = _create_path("DoorPath", [
		Vector3(-1.52, 1.15, 4.95), Vector3(-1.27, 0.48, 4.35),
		Vector3(-0.47, 0.28, 3.55), Vector3(-0.16, 0.32, 2.5),
		Vector3(0.12, 0.46, 1.32), Vector3(0.0, 0.6, 0.33),
	])
	_door_path.hide()
	_create_door_crest()
	add_child(LobbyFurnishings.new())
	_create_floating_books()
	_start_ambience()


func _process(delta: float) -> void:
	_time += delta
	$LobbyRune/RuneLight.light_energy = 0.8 if _is_awake else 1.65 + sin(_time * 3.0) * 0.3
	_ward_light.light_energy = 1.5 + sin(_time * 5.2) * 0.4 + sin(_time * 17.0) * 0.18
	for i in range(_books.size()):
		var phase := _time * 1.3 + i * 1.8
		_books[i].position.y = 1.78 + i * 0.38 + sin(phase) * 0.14
		_books[i].rotation = Vector3(0.12 * sin(phase), phase * 0.22, 0.17 * cos(phase))


func _exit_tree() -> void:
	if is_instance_valid(_ambience):
		_ambience.stop()
		_ambience.stream = null


func _awaken_hall() -> void:
	_is_awake = true
	_rune_path.hide()
	_door_path.show()
	SoundFX.play_3d(self, &"rune_activate", $LobbyRune.global_position, -2.5, 1.0, 20.0)
	var sequence := create_tween()
	for i in range(_candles.size()):
		sequence.tween_callback(_set_candle_lit.bind(_candles[i], true))
		sequence.tween_callback(
			SoundFX.play_3d.bind(self, &"candle_light", _candles[i].global_position, -7.0, 0.94 + i * 0.05, 16.0)
		)
		var glow := _banner_lights[i]
		sequence.tween_property(glow, "light_energy", 2.7, 0.15)
		sequence.tween_property(glow, "light_energy", 0.5, 0.32).set_delay(0.12)
	sequence.tween_callback(_open_passage)


func _open_passage() -> void:
	for sconce in _sconces:
		sconce.get_node("SconceLight").base_energy = 2.4
	$Chandelier/ChandelierLight.base_energy = 2.6
	for i in range(1, 7):
		$Chandelier.get_node("Flame%d" % i).show()
	_sealed_crest.hide()
	_ward_light.hide()
	SoundFX.play_3d(self, &"hall_awaken", Vector3(0, 2.2, 4.5), -2.5, 1.0, 24.0)
	awakened.emit()


func _set_candle_lit(candle: Node3D, lit: bool) -> void:
	candle.get_node("FlameMesh").visible = lit
	candle.get_node("FlameLight").visible = lit


func _create_path(path_name: String, points: Array[Vector3]) -> MultiMeshInstance3D:
	var path := LightTrail.new()
	path.name = path_name
	path.configure(points)
	add_child(path)
	return path


func _create_door_crest() -> void:
	_sealed_crest = Node3D.new()
	_sealed_crest.name = "SealedCrest"
	_sealed_crest.position = Vector3(0, 2.1, 0.10)
	add_child(_sealed_crest)
	var slit := _add_box(_sealed_crest, Vector3(0, 0, 0.012), Vector3(0.016, 4.12, 0.018),
		_emissive_material(Color("64cbff"), 3.8))
	slit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sparks := CPUParticles3D.new()
	sparks.position = Vector3(0, 0, 0.06)
	sparks.amount = 10
	sparks.lifetime = 0.65
	sparks.direction = Vector3(0, 1, 0.25)
	sparks.spread = 40.0
	sparks.gravity = Vector3(0, -0.9, 0)
	sparks.initial_velocity_min = 0.35
	sparks.initial_velocity_max = 0.85
	var spark_mesh := SphereMesh.new()
	spark_mesh.radius = 0.012
	spark_mesh.height = 0.024
	spark_mesh.material = _emissive_material(Color("82d9ff"), 3.2)
	sparks.mesh = spark_mesh
	_sealed_crest.add_child(sparks)
	_ward_light = _add_light(self, Vector3(0, 2.15, 0.53), Color("5dbdff"), 1.5, 3.7)
	_add_light(self, Vector3(0, 2.0, -1.2), Color("6ebcff"), 2.0, 4.0)


func _create_floating_books() -> void:
	var covers: Array[Material] = [
		preload("res://assets/materials/mat_gryffindor.tres"),
		preload("res://assets/materials/mat_ravenclaw.tres"),
		OAK,
	]
	for i in range(covers.size()):
		var book := Node3D.new()
		book.position = Vector3(3.97 + i * 0.16, 1.78 + i * 0.38, 3.18 + i * 0.29)
		add_child(book)
		_add_box(book, Vector3.ZERO, Vector3(0.29, 0.07, 0.39), PARCHMENT)
		_add_box(book, Vector3(0, 0.045, 0), Vector3(0.32, 0.02, 0.42), covers[i])
		_add_box(book, Vector3(0, -0.045, 0), Vector3(0.32, 0.02, 0.42), covers[i])
		_add_box(book, Vector3(-0.15, 0, 0), Vector3(0.03, 0.1, 0.42), covers[i])
		_books.append(book)


func _add_box(parent: Node3D, offset: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var geometry := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	geometry.mesh = box
	geometry.material_override = material
	geometry.position = offset
	parent.add_child(geometry)
	return geometry


func _add_light(parent: Node3D, offset: Vector3, tint: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = offset
	light.light_color = tint
	light.light_energy = energy
	light.omni_range = reach
	light.light_volumetric_fog_energy = 0.12
	parent.add_child(light)
	return light


func _emissive_material(tint: Color, energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.emission_enabled = true
	material.emission = tint
	material.emission_energy_multiplier = energy
	return material


func _start_ambience() -> void:
	if DisplayServer.get_name() == "headless":
		return
	# Whole cycles at the loop boundary keep the layered hum free of clicks.
	const SAMPLE_RATE := 12000
	const SAMPLE_COUNT := SAMPLE_RATE * 4
	var samples := PackedByteArray()
	samples.resize(SAMPLE_COUNT * 2)
	for i in range(SAMPLE_COUNT):
		var t := float(i) / SAMPLE_RATE
		var swell := 0.7 + 0.3 * cos(TAU * 0.5 * t)
		var hum := sin(TAU * 55.0 * t) * 0.2 + sin(TAU * 82.5 * t) * 0.12 \
			+ sin(TAU * 110.0 * t) * 0.05
		samples.encode_s16(i * 2, int(hum * swell * 32767.0))
	var tone := AudioStreamWAV.new()
	tone.format = AudioStreamWAV.FORMAT_16_BITS
	tone.mix_rate = SAMPLE_RATE
	tone.data = samples
	tone.loop_mode = AudioStreamWAV.LOOP_FORWARD
	tone.loop_end = SAMPLE_COUNT
	_ambience = AudioStreamPlayer3D.new()
	_ambience.position = Vector3(0, 1.65, 4.8)
	_ambience.stream = tone
	_ambience.volume_db = -14.0
	_ambience.unit_size = 3.0
	_ambience.max_distance = 10.0
	add_child(_ambience)
	_ambience.play()
