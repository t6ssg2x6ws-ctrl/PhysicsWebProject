extends Node

## CustomizationManager
## Global singleton that tracks character customization data, handles saving/loading,
## and facilitates scene transitions.

signal customization_changed(data: CharacterCustomizationData)
signal character_saved(filepath: String)

const SAVE_PATH: String = "user://character_data.json"

var current_data: CharacterCustomizationData = CharacterCustomizationData.new()

# In-memory collections of options
var skin_colors: Array[ColorSwatchData] = []
var eye_colors: Array[ColorSwatchData] = []
var hair_colors: Array[ColorSwatchData] = []
var face_presets: Array[FacePresetData] = []

# Unified complete hairstyles (5 boy + 5 girl cuts)
var hair_styles: Array[HairStyleData] = []

# Glasses options
var glasses_styles: Array[Dictionary] = []

func _ready() -> void:
	_init_database()
	if not current_data.load_from_file(SAVE_PATH):
		_apply_sensible_defaults()

func _apply_sensible_defaults() -> void:
	current_data.skin_color = Color(0.96, 0.82, 0.74, 1.0) # Warm Peach
	current_data.eye_color = Color(0.28, 0.20, 0.16, 1.0) # Cozy Amber Brown
	current_data.hair_color = Color(0.42, 0.27, 0.19, 1.0) # Warm Chestnut
	current_data.face_preset_id = "cheerful"
	current_data.hair_style_id = "hair_boy_short_crop"
	current_data.cheek_style = "pink_cheek"
	current_data.glasses_id = "none"
	current_data.outfit_id = "default"
	current_data.student_name = ""
	current_data.roll_number = ""
	current_data.date_of_birth = ""
	current_data.house = "Gryffindor"
	current_data.organization = "Vitamin-C"

func update_skin_color(c: Color) -> void:
	current_data.skin_color = c
	customization_changed.emit(current_data)

func update_eye_color(c: Color) -> void:
	current_data.eye_color = c
	customization_changed.emit(current_data)

func update_hair_color(c: Color) -> void:
	current_data.hair_color = c
	customization_changed.emit(current_data)

func update_face_preset(id: String) -> void:
	current_data.face_preset_id = id
	customization_changed.emit(current_data)

func update_hair_style(id: String) -> void:
	current_data.hair_style_id = id
	customization_changed.emit(current_data)

func update_cheek_style(id: String) -> void:
	current_data.cheek_style = id
	customization_changed.emit(current_data)

func update_glasses(id: String) -> void:
	current_data.glasses_id = id
	customization_changed.emit(current_data)

func update_outfit(id: String) -> void:
	current_data.outfit_id = id
	customization_changed.emit(current_data)

func update_student_info(p_name: String, p_roll: String, p_dob: String, p_house: String, p_org: String = "Vitamin-C") -> void:
	current_data.student_name = p_name
	current_data.roll_number = p_roll
	current_data.date_of_birth = p_dob
	current_data.house = p_house
	current_data.organization = p_org
	customization_changed.emit(current_data)

func save_current_character() -> bool:
	var success = current_data.save_to_file(SAVE_PATH)
	if success:
		character_saved.emit(SAVE_PATH)
	return success

func load_saved_character() -> bool:
	var success = current_data.load_from_file(SAVE_PATH)
	if success:
		customization_changed.emit(current_data)
	return success

func get_face_preset_by_id(id: String) -> FacePresetData:
	for f in face_presets:
		if f.id == id:
			return f
	return null

func get_hair_style_by_id(id: String) -> HairStyleData:
	for h in hair_styles:
		if h.id == id:
			return h
	return null

func get_glasses_by_id(id: String) -> Dictionary:
	for g in glasses_styles:
		if g["id"] == id:
			return g
	return {}

func transition_to_customizer() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/customization_screen.tscn")

func transition_to_namecard() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/hogwarts_namecard.tscn")

func transition_to_game() -> void:
	get_tree().change_scene_to_file("res://scenes/game/main_game.tscn")

# ------------------------------------------------------------------------------
# Built-in Options Database
# ------------------------------------------------------------------------------
func _init_database() -> void:
	_init_skin_colors()
	_init_eye_colors()
	_init_hair_colors()
	_init_face_presets()
	_init_unified_hairstyles()
	_init_glasses()

func _create_swatch(id: String, name: String, color: Color) -> ColorSwatchData:
	var s = ColorSwatchData.new()
	s.id = id
	s.name = name
	s.color = color
	return s

func _init_skin_colors() -> void:
	skin_colors = [
		_create_swatch("skin_porcelain", "Porcelain Ivory", Color(0.98, 0.90, 0.84)),
		_create_swatch("skin_peach", "Warm Peach", Color(0.96, 0.82, 0.74)),
		_create_swatch("skin_golden", "Golden Honey", Color(0.91, 0.73, 0.60)),
		_create_swatch("skin_caramel", "Warm Caramel", Color(0.80, 0.58, 0.44)),
		_create_swatch("skin_chestnut", "Rich Chestnut", Color(0.60, 0.39, 0.28)),
		_create_swatch("skin_espresso", "Deep Cocoa", Color(0.38, 0.24, 0.17)),
		_create_swatch("skin_sun_kissed", "Sun Kissed", Color(0.92, 0.68, 0.52)),
		_create_swatch("skin_warm_clay", "Warm Clay", Color(0.72, 0.47, 0.35))
	]

func _init_eye_colors() -> void:
	eye_colors = [
		_create_swatch("eye_amber", "Warm Amber", Color(0.35, 0.22, 0.14)),
		_create_swatch("eye_espresso", "Espresso", Color(0.18, 0.13, 0.10)),
		_create_swatch("eye_hazel", "Cozy Hazel", Color(0.40, 0.45, 0.25)),
		_create_swatch("eye_emerald", "Forest Green", Color(0.20, 0.48, 0.32)),
		_create_swatch("eye_sapphire", "Soft Indigo", Color(0.24, 0.36, 0.55)),
		_create_swatch("eye_slate", "Cloudy Slate", Color(0.42, 0.48, 0.52)),
		_create_swatch("eye_violet", "Lilac Twilight", Color(0.48, 0.38, 0.58)),
		_create_swatch("eye_honey", "Honey Gold", Color(0.68, 0.45, 0.18))
	]

func _init_hair_colors() -> void:
	hair_colors = [
		_create_swatch("hair_chestnut", "Chestnut Brown", Color(0.38, 0.24, 0.17)),
		_create_swatch("hair_espresso", "Espresso Black", Color(0.14, 0.11, 0.10)),
		_create_swatch("hair_honey_blonde", "Honey Blonde", Color(0.86, 0.70, 0.44)),
		_create_swatch("hair_platinum", "Dark Wine", Color(0.30, 0.07, 0.16)),
		_create_swatch("hair_auburn", "Warm Auburn", Color(0.60, 0.26, 0.17)),
		_create_swatch("hair_strawberry", "Dark Pink", Color(0.52, 0.16, 0.30)),
		_create_swatch("hair_mint", "Dark Green", Color(0.10, 0.28, 0.16)),
		_create_swatch("hair_lavender", "Dark Purple", Color(0.26, 0.13, 0.38))
	]

func _init_face_presets() -> void:
	face_presets = [
		_create_face_preset("cheerful", "Cheerful", "Happy & Smiling", "smile", Vector3(1.0, 1.0, 1.0), false, false, true),
		_create_face_preset("gentle", "Gentle", "Soft & Calm", "gentle", Vector3(0.95, 0.95, 1.0), false, false, true),
		_create_face_preset("curious", "Curious", "Soft & Curious", "cat", Vector3(1.05, 1.05, 1.0), false, false, true),
		_create_face_preset("sleepy", "Sleepy", "Cozy & Relaxed", "sleepy", Vector3(1.0, 0.4, 1.0), false, true, true),
		_create_face_preset("playful", "Playful", "Winking & Sweet", "playful", Vector3(1.0, 1.0, 1.0), true, false, true)
	]

func _create_face_preset(id: String, name: String, expr: String, mouth: String, eye_scale: Vector3, wink: bool, sleepy: bool, blush: bool) -> FacePresetData:
	var p = FacePresetData.new()
	p.id = id
	p.name = name
	p.expression_name = expr
	p.mouth_style = mouth
	p.eye_scale = eye_scale
	p.eye_winking_right = wink
	p.eye_sleepy = sleepy
	p.blush_visible = blush
	return p

func _init_unified_hairstyles() -> void:
	hair_styles = [
		# Boy Haircuts (5)
		_create_style("hair_boy_short_crop", "Short Crop", "Boy", "res://scenes/character/hair/unified/hair_boy_short_crop.tscn", "Neat, clean tapered cut with layered fringe"),
		_create_style("hair_boy_tousled_messy", "Tousled Messy", "Boy", "res://scenes/character/hair/unified/hair_boy_tousled_messy.tscn", "Cozy, relaxed textured layered boy cut"),
		_create_style("hair_boy_comma_fringe", "Comma Fringe", "Boy", "res://scenes/character/hair/unified/hair_boy_comma_fringe.tscn", "Modern side-parted stylish comma bangs"),
		_create_style("hair_boy_spiky_short", "Spiky Textured", "Boy", "res://scenes/character/hair/unified/hair_boy_spiky_short.tscn", "Playful textured dynamic short spikes"),
		_create_style("hair_boy_shaggy_wolf", "Shaggy Wolf", "Boy", "res://scenes/character/hair/unified/hair_boy_shaggy_wolf.tscn", "Medium layered feathery wolf-cut style"),
		
		# Girl Haircuts (5)
		_create_style("hair_girl_parted_waves", "Parted Waves", "Girl", "res://scenes/character/hair/unified/hair_girl_parted_waves.tscn", "Soft parted medium shoulder wavy hair"),
		_create_style("hair_girl_chin_bob", "Chin-Length Bob", "Girl", "res://scenes/character/hair/unified/hair_girl_chin_bob.tscn", "Cute curved chin-length bob cut"),
		_create_style("hair_girl_high_ponytail", "High Ponytail", "Girl", "res://scenes/character/hair/unified/hair_girl_high_ponytail.tscn", "Bouncy swept high ponytail with hair tie"),
		_create_style("hair_girl_twin_pigtails", "Twin Pigtails", "Girl", "res://scenes/character/hair/unified/hair_girl_twin_pigtails.tscn", "Adorable twin flowing side pigtails"),
		_create_style("hair_girl_long_straight", "Long Straight", "Girl", "res://scenes/character/hair/unified/hair_girl_long_straight.tscn", "Elegant cascading layered straight locks")
	]

func _create_style(id: String, name: String, category: String, scene_path: String, desc: String) -> HairStyleData:
	var h = HairStyleData.new()
	h.id = id
	h.name = name
	h.category = category
	if ResourceLoader.exists(scene_path):
		h.scene = load(scene_path)
	h.description = desc
	return h

func _init_glasses() -> void:
	glasses_styles = [
		{
			"id": "none",
			"name": "No Glasses",
			"scene_path": "",
			"desc": "Clear face without eyewear"
		},
		{
			"id": "glasses_round_potter",
			"name": "Round Potter",
			"scene_path": "res://scenes/character/glasses/glasses_round_potter.tscn",
			"desc": "Iconic circular wire Harry-Potter frames"
		},
		{
			"id": "glasses_square_shaded",
			"name": "Square Shaded",
			"scene_path": "res://scenes/character/glasses/glasses_square_shaded.tscn",
			"desc": "Square-framed clear lenses, a square take on Round Potter"
		},
		{
			"id": "glasses_classic_square",
			"name": "Classic Square",
			"scene_path": "res://scenes/character/glasses/glasses_classic_square.tscn",
			"desc": "Sleek rectangular modern frames",
			"hides_eyes": true
		},
		{
			"id": "glasses_oval_wire",
			"name": "Oval Wire",
			"scene_path": "res://scenes/character/glasses/glasses_oval_wire.tscn",
			"desc": "Delicate thin oval metal rims"
		},
		{
			"id": "glasses_oversized_cozy",
			"name": "Oversized Cozy",
			"scene_path": "res://scenes/character/glasses/glasses_oversized_cozy.tscn",
			"desc": "Warm chunky rounded cozy frames",
			"hides_eyes": true
		},
		{
			"id": "glasses_tinted_shades",
			"name": "Tinted Shades",
			"scene_path": "res://scenes/character/glasses/glasses_tinted_shades.tscn",
			"desc": "Stylized sunglasses with dark tinted lenses",
			"hides_eyes": true
		}
	]
