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
const EYE_TYPES := {"round": "Original", "wink": "Wink", "smiling_closed": "Smiling Closed", "cat_eyes": "Cat Eyes"}
const EYEBROW_TYPES := {"none": "No Eyebrows", "natural": "Natural", "straight": "Straight", "arched": "Arched", "bold": "Bold"}
const MOUTH_TYPES := {"smile": "Smile", "gentle": "Gentle", "cat": "Cat", "grin": "Grin", "smirk": "Smirk"}
const HAIR_ACCESSORIES := {
	"none": "None", "bow": "Velvet Bow", "star_clip": "Star Clip", "flower": "Daisy", "moon_clip": "Moon Clip",
	"golden_snitch": "Golden Snitch Clip", "lightning_clip": "Lightning Clip", "owl_clip": "Owl Clip",
	"potion_clip": "Potion Bottle Clip", "witch_hat_clip": "Witch Hat Clip",
}
const FACE_STICKERS := {
	"none": "None", "star": "Gold Star", "heart": "Pink Heart", "lightning": "Lightning Bolt",
	"freckles": "Freckles", "dotted_freckles": "Dotted Freckles", "moon": "Silver Moon",
	"forehead_scar": "Forehead Lightning Scar",
}
const WANDS := {
	"none": "No Wand", "holly": "Harry's Holly Wand", "elder": "Elder Wand", "vine": "Vine Wand",
	"willow": "Willow Wand", "hawthorn": "Hawthorn Wand", "ash": "Ash Wand", "yew": "Yew Wand",
	"blackthorn": "Blackthorn Wand", "rowan": "Rowan Wand", "silver_lime": "Silver Lime Wand",
}

# Complete hairstyles
var hair_styles: Array[HairStyleData] = []

# Glasses options
var glasses_styles: Array[Dictionary] = []

func _ready() -> void:
	_init_database()
	current_data.load_from_file(SAVE_PATH)
	reset_appearance()

func commit_appearance(appearance: CharacterCustomizationData) -> void:
	current_data.copy_appearance_from(appearance)
	customization_changed.emit(current_data)


func reset_appearance() -> void:
	commit_appearance(CharacterCustomizationData.new())


func update_hair_style(id: String) -> void:
	current_data.hair_style_id = id
	customization_changed.emit(current_data)

func update_glasses(id: String) -> void:
	current_data.glasses_id = id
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
	get_tree().change_scene_to_file("res://scenes/main.tscn")

# ------------------------------------------------------------------------------
# Built-in Options Database
# ------------------------------------------------------------------------------
func _init_database() -> void:
	_init_skin_colors()
	_init_eye_colors()
	_init_hair_colors()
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
		_create_swatch("skin_warm_clay", "Warm Clay", Color(0.72, 0.47, 0.35)),
		_create_swatch("skin_olive", "Olive", Color(0.72, 0.59, 0.42)),
		_create_swatch("skin_rose_beige", "Rose Beige", Color(0.88, 0.69, 0.64)),
		_create_swatch("skin_bronze", "Deep Bronze", Color(0.53, 0.34, 0.24)),
		_create_swatch("skin_umber", "Deep Umber", Color(0.28, 0.18, 0.15))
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
		_create_swatch("eye_honey", "Honey Gold", Color(0.68, 0.45, 0.18)),
		_create_swatch("eye_sea_glass", "Sea Glass", Color(0.26, 0.64, 0.61)),
		_create_swatch("eye_ice", "Ice Blue", Color(0.50, 0.66, 0.81)),
		_create_swatch("eye_copper", "Copper", Color(0.68, 0.31, 0.20)),
		_create_swatch("eye_moss", "Moss", Color(0.32, 0.40, 0.23))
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
		_create_swatch("hair_lavender", "Dark Purple", Color(0.26, 0.13, 0.38)),
		_create_swatch("hair_silver", "Silver", Color(0.68, 0.69, 0.75)),
		_create_swatch("hair_copper", "Copper", Color(0.74, 0.36, 0.19)),
		_create_swatch("hair_blue", "Midnight Blue", Color(0.12, 0.21, 0.41)),
		_create_swatch("hair_sandy", "Sandy Blonde", Color(0.78, 0.62, 0.40))
	]

func _init_unified_hairstyles() -> void:
	hair_styles = [
		_create_style("none", "No Hair", "", "Keep the head bare"),
		# Masculine styles
		_create_style("hair_boy_short_crop", "Short Crop", "Boy", "Neat, clean tapered cut with layered fringe"),
		_create_style("hair_boy_tousled_messy", "Tousled Messy", "Boy", "Cozy, relaxed textured layered boy cut"),
		_create_style("hair_boy_comma_fringe", "Comma Fringe", "Boy", "Modern side-parted stylish comma bangs"),
		_create_style("hair_boy_spiky_short", "Spiky Textured", "Boy", "Playful textured dynamic short spikes"),
		_create_style("hair_boy_shaggy_wolf", "Shaggy Wolf", "Boy", "Medium layered feathery wolf-cut style"),
		
		_create_style("hair_pixie", "Pixie Cut", "Boy", "A close cut with short, swept layers"),
		_create_style("hair_topknot", "Top Knot", "Boy", "A pulled-back top knot"),
		# Feminine styles
		_create_style("hair_girl_parted_waves", "Parted Waves", "Girl", "Soft parted medium shoulder wavy hair"),
		_create_style("hair_girl_chin_bob", "Chin-Length Bob", "Girl", "Cute curved chin-length bob cut"),
		_create_style("hair_girl_high_ponytail", "High Ponytail", "Girl", "Bouncy swept high ponytail with hair tie"),
		_create_style("hair_girl_twin_pigtails", "Twin Pigtails", "Girl", "Adorable twin flowing side pigtails"),
		_create_style("hair_girl_long_straight", "Long Straight", "Girl", "Elegant cascading layered straight locks"),
		_create_style("hair_crown_braid", "Crown Braid", "Girl", "A braid wrapped around the crown"),
		_create_style("hair_space_buns", "Space Buns", "Girl", "Textured double buns with braided ties"),
		_create_style("hair_curls", "Soft Curls", "Girl", "A full head of soft curls")
	]

func _create_style(id: String, name: String, category: String, desc: String) -> HairStyleData:
	var h = HairStyleData.new()
	h.id = id
	h.name = name
	h.category = category
	h.description = desc
	return h

func _init_glasses() -> void:
	glasses_styles = [
		{
			"id": "none",
			"name": "No Glasses",
			"desc": "Clear face without eyewear"
		},
		{
			"id": "glasses_round_potter",
			"name": "Round Potter",
			"desc": "Iconic circular wire Harry-Potter frames"
		},
		{
			"id": "glasses_square_shaded",
			"name": "Square Shaded",
			"desc": "Square-framed clear lenses, a square take on Round Potter"
		},
		{
			"id": "glasses_oval_wire",
			"name": "Oval Wire",
			"desc": "Delicate thin oval metal rims"
		},
		{"id": "gold_round", "name": "Gold Round", "desc": "Fine gold circular frames"},
		{"id": "cat_eye", "name": "Cat-Eye", "desc": "Swept plum frames with fine gold highlights"},
		{"id": "hexagon", "name": "Hexagon", "desc": "Bronze geometric frames"},
		{"id": "aviator", "name": "Aviator", "desc": "Thin silver teardrop frames"}
	]
