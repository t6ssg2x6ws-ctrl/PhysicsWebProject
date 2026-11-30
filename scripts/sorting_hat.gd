extends Interactable

const HOUSE_NAMES := ["Gryffindor", "Slytherin", "Ravenclaw", "Hufflepuff"]
const HOUSE_INK := [Color("812434"), Color("205033"), Color("233d70"), Color("694607")]
# ==============================================
# HOUSE CELEBRATION THEMES
# ==============================================

const HOUSE_LIGHT := [
	Color("#ff4545"),
	Color("#24e88a"),
	Color("#548aff"),
	Color("#ffc52e")
]

const HOUSE_ACCENT := [
	Color("#efc65b"),
	Color("#c5d8d4"),
	Color("#cd9b65"),
	Color("#dca341")
]

const HOUSE_MOTTO := [
	"Courage and bravery",
	"Cunning and ambition",
	"Wisdom and creativity",
	"Loyalty and dedication"
]

# The hat speaks assets/audio/hat_<house>.mp3 (or .ogg/.wav) for the house it picks.
const VOICE_PITCH := 0.9  # below 1.0 = deeper and slower
const FALLBACK_PAUSE := 1.2  # used only if a house has no audio file

var _voice_player: AudioStreamPlayer
var _house_decor: Node3D
var _house_particles: CPUParticles3D
var _house_tween: Tween
var _house_magic_material: StandardMaterial3D
var _house_accent_material: StandardMaterial3D
@onready var _hat = $Hat
@onready var _banner_lights := $"../BannerLights"
@onready var _pause_line: Label3D = $PauseLine
@onready var _popup: CanvasLayer = $HouseReveal
@onready var _house_name: Label = $HouseReveal/Dimmer/Center/Scroll/Content/HouseName
@onready var _accept_button: Button = $HouseReveal/Dimmer/Center/Scroll/Content/AcceptHouse

var _assigned_house := -1


func _ready() -> void:
	_accept_button.pressed.connect(_accept_house)
	_voice_player = AudioStreamPlayer.new()
	_voice_player.pitch_scale = VOICE_PITCH
	add_child(_voice_player)


func get_prompt() -> String:
	if not GameManager.sorting_unlocked:
		return "[LOCKED] Complete the four trials."
	return "[E] Sorting Hat" if GameManager.accepted_house < 0 else ""


func interact(_player: Node3D) -> void:
	if not GameManager.sorting_unlocked or GameManager.accepted_house >= 0 or GameManager.is_modal_open:
		return
	GameManager.sorting_open = true
	GameManager.is_modal_open = true
	_pause_line.show()
	# Pick the house first so the matching clip can play, but keep the result hidden.
	_assigned_house = randi_range(0, HOUSE_NAMES.size() - 1)
	_hat.set_speaking(true)
	var voice := _load_voice(_assigned_house)
	if voice != null:
		_voice_player.stream = voice
		_voice_player.play()
		await _voice_player.finished
	else:
		await get_tree().create_timer(FALLBACK_PAUSE, false).timeout

	_pause_line.hide()
	_hat.set_speaking(false)
	if not GameManager.sorting_open:
		return

	# The audio has ended: only now reveal the house.
	var banner_light := _banner_lights.get_node(HOUSE_NAMES[_assigned_house]) as OmniLight3D
	banner_light.show()

	_apply_house_atmosphere(_assigned_house)
	_house_name.text = HOUSE_NAMES[_assigned_house]
	_house_name.add_theme_color_override("font_color", HOUSE_INK[_assigned_house])
	_popup.show()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_accept_button.grab_focus()


func _load_voice(house: int) -> AudioStream:
	var base := "res://assets/audio/hat_%s" % String(HOUSE_NAMES[house]).to_lower()
	for ext in ["mp3", "ogg", "wav"]:
		var path := "%s.%s" % [base, ext]
		if ResourceLoader.exists(path):
			return load(path) as AudioStream
	return null


func _accept_house() -> void:
	if _assigned_house < 0 or not _popup.visible:
		return
	_popup.hide()
	GameManager.accept_house(_assigned_house)

# ==============================================
# DYNAMIC HOUSE ATMOSPHERE
# ==============================================

func _apply_house_atmosphere(house: int) -> void:

	if house < 0 or house >= HOUSE_NAMES.size():
		return

	var room := get_parent() as Node3D

	if room == null:
		return

	if room.name != "SortingChamber":
		return

	var primary: Color = HOUSE_LIGHT[house]
	var accent: Color = HOUSE_ACCENT[house]

	if _house_tween != null:
		if _house_tween.is_valid():
			_house_tween.kill()

	if is_instance_valid(_house_decor):
		_house_decor.queue_free()

	_house_decor = Node3D.new()
	_house_decor.name = "HouseCelebration"

	room.add_child(_house_decor)

	_house_magic_material = _create_house_material(
		primary, 2.5, 0.1
	)

	_house_accent_material = _create_house_material(
		accent, 0.8, 0.75
	)

	_house_tween = create_tween().set_parallel(true)

	_house_tween.set_trans(Tween.TRANS_SINE)
	_house_tween.set_ease(Tween.EASE_IN_OUT)

	# Transform the existing window and aisle lights.

	for light_name in ["WindowLight", "AisleLight"]:

		var lamp := room.get_node_or_null(
			light_name
		) as OmniLight3D

		if lamp == null:
			continue

		_house_tween.tween_property(
			lamp,
			"light_color",
			primary.lerp(accent, 0.15),
			1.8
		)

		_house_tween.tween_property(
			lamp,
			"light_energy",
			2.0,
			1.8
		)

	# Highlight the selected house banner.

	for child in _banner_lights.get_children():

		var lamp := child as OmniLight3D

		if lamp == null:
			continue

		if str(lamp.name) == HOUSE_NAMES[house]:

			lamp.show()

			_house_tween.tween_property(
				lamp,
				"light_energy",
				4.5,
				1.6
			)

		else:
			lamp.hide()

	# Transform the existing six floating candles.

	for i in range(1, 7):

		var candle := room.get_node_or_null(
			"Candle%d" % i
		) as Node3D

		if candle == null:
			continue

		_upgrade_house_candle(candle, primary)

	# Additional local magical illumination.

	for x in [-3.4, 3.4]:

		var glow := OmniLight3D.new()

		_house_decor.add_child(glow)

		glow.position = Vector3(x, 2.7, -2.0)

		glow.light_color = primary
		glow.light_energy = 0.0
		glow.omni_range = 6.0
		glow.shadow_enabled = false

		_house_tween.tween_property(
			glow,
			"light_energy",
			1.8,
			2.0
		)

	_create_house_particles(primary)
	_create_house_rings(primary, accent)
	_create_house_title(house)
	_create_house_crystals()

# ==============================================
# MAGIC MATERIALS AND CANDLES
# ==============================================

func _create_house_material(
	color: Color,
	emission_strength: float,
	metallic_value: float
) -> StandardMaterial3D:

	var material := StandardMaterial3D.new()

	material.albedo_color = color

	material.metallic = metallic_value
	material.roughness = 0.35

	material.emission_enabled = true
	material.emission = color

	material.emission_energy_multiplier = emission_strength

	return material


func _upgrade_house_candle(
	candle: Node3D,
	color: Color
) -> void:

	var flame := candle.get_node_or_null(
		"FlameMesh"
	) as MeshInstance3D

	var lamp := candle.get_node_or_null(
		"FlameLight"
	) as OmniLight3D

	if flame != null:

		# Local material override.
		# Other rooms' candles are not affected.

		flame.material_override = _create_house_material(
			color,
			3.0,
			0.0
		)

	if lamp != null:

		_house_tween.tween_property(
			lamp,
			"light_color",
			color,
			1.5
		)

# ==============================================
# HOUSE MAGIC PARTICLES
# ==============================================

func _create_house_particles(color: Color) -> void:

	_house_particles = CPUParticles3D.new()

	_house_decor.add_child(_house_particles)

	_house_particles.emitting = false

	_house_particles.amount = 100
	_house_particles.lifetime = 4.0

	_house_particles.position = Vector3(0, 2.3, -0.5)

	_house_particles.emission_shape = (
		CPUParticles3D.EMISSION_SHAPE_BOX
	)

	_house_particles.emission_box_extents = (
		Vector3(3.7, 1.5, 3.7)
	)

	_house_particles.direction = Vector3.UP

	_house_particles.spread = 100.0

	_house_particles.gravity = Vector3(
		0, 0.035, 0
	)

	_house_particles.initial_velocity_min = 0.08
	_house_particles.initial_velocity_max = 0.65

	_house_particles.scale_amount_min = 0.4
	_house_particles.scale_amount_max = 1.3

	var particle_mesh := SphereMesh.new()

	particle_mesh.radius = 0.025
	particle_mesh.height = 0.05

	particle_mesh.radial_segments = 6
	particle_mesh.rings = 3

	var particle_mat := _create_house_material(
		color, 2.8, 0.0
	)

	particle_mat.shading_mode = (
		BaseMaterial3D.SHADING_MODE_UNSHADED
	)

	particle_mesh.material = particle_mat

	_house_particles.mesh = particle_mesh
	_house_particles.emitting = true

# ==============================================
# ANIMATED MAGIC CIRCLES
# ==============================================

func _create_house_rings(
	primary: Color,
	accent: Color
) -> void:

	var circle := Node3D.new()

	_house_decor.add_child(circle)

	circle.position = Vector3(0, 0.16, -2.8)

	# Two glowing magical rings.

	for i in range(2):

		var ring_mesh := TorusMesh.new()

		ring_mesh.inner_radius = 1.25 + i * 0.28
		ring_mesh.outer_radius = 1.29 + i * 0.28

		ring_mesh.rings = 40
		ring_mesh.ring_segments = 10

		var ring := MeshInstance3D.new()

		ring.mesh = ring_mesh

		ring.material_override = _create_house_material(
			primary if i == 0 else accent,
			2.0,
			0.3
		)

		circle.add_child(ring)

	# Ancient magical runes around the outer ring.

	var symbols := [
		"◇", "✧", "△", "○",
		"◇", "✧", "△", "○",
		"◇", "✧", "△", "○"
	]

	for i in range(symbols.size()):

		var angle := TAU * float(i) / float(symbols.size())

		var rune := Label3D.new()

		circle.add_child(rune)

		rune.text = symbols[i]
		rune.font_size = 52
		rune.pixel_size = 0.004
		rune.outline_size = 2

		rune.modulate = accent

		rune.position = Vector3(
			cos(angle) * 1.44,
			0.03,
			sin(angle) * 1.44
		)

		rune.rotation.x = -PI / 2.0

	# Smooth appearance.

	circle.scale = Vector3(
		0.05, 1.0, 0.05
	)

	var appear := circle.create_tween()

	appear.set_trans(Tween.TRANS_CUBIC)
	appear.set_ease(Tween.EASE_OUT)

	appear.tween_property(
		circle,
		"scale",
		Vector3.ONE,
		1.8
	)

	# Continuous slow rune rotation.

	var rotate := circle.create_tween().set_loops()

	rotate.tween_property(
		circle,
		"rotation:y",
		TAU,
		24.0
	).from(0.0)

# ==============================================
# MAGICAL HOUSE TITLE
# ==============================================

func _create_house_title(house: int) -> void:

	var title := Label3D.new()

	_house_decor.add_child(title)

	title.text = HOUSE_NAMES[house].to_upper()

	title.position = Vector3(
		0, 3.75, -2.8
	)

	title.font_size = 90
	title.pixel_size = 0.004
	title.outline_size = 8

	title.modulate = HOUSE_LIGHT[house]

	title.outline_modulate = Color(
		0.02, 0.02, 0.02, 0.95
	)

	title.billboard = BaseMaterial3D.BILLBOARD_ENABLED

	var motto := Label3D.new()

	_house_decor.add_child(motto)

	motto.text = HOUSE_MOTTO[house]

	motto.position = Vector3(
		0, 3.30, -2.8
	)

	motto.font_size = 42
	motto.pixel_size = 0.004
	motto.outline_size = 5

	motto.modulate = HOUSE_ACCENT[house]

	motto.billboard = BaseMaterial3D.BILLBOARD_ENABLED

	# Fade the text into view.

	var title_color := title.modulate
	var motto_color := motto.modulate

	title.modulate.a = 0.0
	motto.modulate.a = 0.0

	var animation := create_tween().set_parallel(true)

	animation.tween_property(
		title, "modulate", title_color, 1.8
	)

	animation.tween_property(
		motto, "modulate", motto_color, 2.4
	)

# ==============================================
# FLOATING MAGICAL CRYSTALS
# ==============================================

func _create_house_crystals() -> void:

	var locations := [
		Vector3(-3.4, 2.0, -2.8),
		Vector3(3.4, 2.0, -2.8),
		Vector3(-3.8, 2.3, 1.8),
		Vector3(3.8, 2.3, 1.8)
	]

	for i in range(locations.size()):

		var crystal := Node3D.new()

		_house_decor.add_child(crystal)

		crystal.position = locations[i]

		var top_mesh := CylinderMesh.new()

		top_mesh.top_radius = 0.0
		top_mesh.bottom_radius = 0.14
		top_mesh.height = 0.30
		top_mesh.radial_segments = 6

		var top := MeshInstance3D.new()

		top.mesh = top_mesh
		top.material_override = _house_magic_material

		crystal.add_child(top)

		top.position.y = 0.15

		var bottom := MeshInstance3D.new()

		bottom.mesh = top_mesh
		bottom.material_override = _house_accent_material

		crystal.add_child(bottom)

		bottom.position.y = -0.15
		bottom.rotation.z = PI

		# Smooth floating animation.

		var original_y := crystal.position.y

		var floating := crystal.create_tween().set_loops()

		floating.set_trans(Tween.TRANS_SINE)
		floating.set_ease(Tween.EASE_IN_OUT)

		floating.tween_property(
			crystal,
			"position:y",
			original_y + 0.18,
			1.8 + i * 0.25
		)

		floating.tween_property(
			crystal,
			"position:y",
			original_y,
			1.8 + i * 0.25
		)

		var spinning := crystal.create_tween().set_loops()

		spinning.tween_property(
			crystal,
			"rotation:y",
			TAU,
			10.0 + i
		).from(0.0)
