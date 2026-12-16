class_name CharacterCustomizationData
extends Resource

## Holds all customizable attributes for the character portrait and student profile.
## Can be saved to / loaded from disk (JSON or .tres) and passed between scenes.

@export var appearance_customized := false
@export var skin_color: Color = Color(0.96, 0.82, 0.74, 1.0) # Warm Fair / Peach
@export var eye_color: Color = Color(0.35, 0.22, 0.14)
@export var eye_type_id: String = "none"
@export var eyebrow_type_id: String = "none"
@export var mouth_type_id: String = "none"
@export var hair_color: Color = Color(0.38, 0.24, 0.17)
@export var hair_style_id: String = "none"
@export var glasses_id: String = "none"
@export var hair_accessory_id: String = "none"
@export var face_sticker_id: String = "none"
@export var wand_id: String = "none"

# Hogwarts Student Identity Fields
@export var student_name: String = ""
@export var roll_number: String = ""
@export var date_of_birth: String = ""
@export var house: String = "Gryffindor" # Gryffindor, Hufflepuff, Ravenclaw, Slytherin
@export var organization: String = "Vitamin-C"
@export var issued_date: String = "" # Updated to the local date by the ID card.
@export var expiry_date: String = "NEVER" # Hogwarts ID cards never expire

func copy_appearance_from(source: CharacterCustomizationData) -> void:
	appearance_customized = source.appearance_customized
	skin_color = source.skin_color
	eye_color = source.eye_color
	eye_type_id = source.eye_type_id
	eyebrow_type_id = source.eyebrow_type_id
	mouth_type_id = source.mouth_type_id
	hair_color = source.hair_color
	hair_style_id = source.hair_style_id
	glasses_id = source.glasses_id
	hair_accessory_id = source.hair_accessory_id
	face_sticker_id = source.face_sticker_id
	wand_id = source.wand_id


func to_dict() -> Dictionary:
	return {
		"appearance_customized": appearance_customized,
		"skin_color": skin_color.to_html(true),
		"eye_color": eye_color.to_html(true),
		"eye_type_id": eye_type_id,
		"eyebrow_type_id": eyebrow_type_id,
		"mouth_type_id": mouth_type_id,
		"hair_color": hair_color.to_html(true),
		"hair_style_id": hair_style_id,
		"glasses_id": glasses_id,
		"hair_accessory_id": hair_accessory_id,
		"face_sticker_id": face_sticker_id,
		"wand_id": wand_id,
		"student_name": student_name,
		"roll_number": roll_number,
		"date_of_birth": date_of_birth,
		"house": house,
		"organization": organization,
		"issued_date": issued_date,
		"expiry_date": expiry_date
	}

func from_dict(data: Dictionary) -> void:
	if data.has("skin_color"):
		skin_color = Color.from_string(data["skin_color"], skin_color)
	if data.has("eye_color"):
		eye_color = Color.from_string(data["eye_color"], eye_color)
	var old_face := str(data.get("face_preset_id", ""))
	var old_eyes := {"sleepy": "cat_eyes", "playful": "wink"}
	var old_mouths := {"gentle": "gentle", "curious": "cat", "sleepy": "gentle", "playful": "smirk"}
	eye_type_id = str(data.get("eye_type_id", old_eyes.get(old_face, "none")))
	match eye_type_id:
		"none", "round", "wink", "smiling_closed", "cat_eyes":
			pass
		"sleepy":
			eye_type_id = "cat_eyes"
		_:
			eye_type_id = "round"
	eyebrow_type_id = str(data.get("eyebrow_type_id", "none"))
	mouth_type_id = str(data.get("mouth_type_id", old_mouths.get(old_face, "none")))
	if mouth_type_id == "neutral":
		mouth_type_id = "gentle"
	elif mouth_type_id == "surprised":
		mouth_type_id = "smile"
	if data.has("hair_color"):
		hair_color = Color.from_string(data["hair_color"], hair_color)
	if data.has("hair_style_id"):
		hair_style_id = str(data["hair_style_id"])
	if data.has("glasses_id"):
		glasses_id = str(data["glasses_id"])
		if glasses_id in ["glasses_classic_square", "glasses_oversized_cozy", "glasses_tinted_shades"]:
			glasses_id = "none"
	hair_accessory_id = str(data.get("hair_accessory_id", "none"))
	if hair_accessory_id == "headband":
		hair_accessory_id = "none"
	face_sticker_id = str(data.get("face_sticker_id", "none"))
	wand_id = str(data.get("wand_id", "none"))
	appearance_customized = bool(data["appearance_customized"]) if data.has("appearance_customized") else _has_legacy_appearance(data)
	if not appearance_customized:
		eye_type_id = "none"
		mouth_type_id = "none"
	if data.has("student_name"):
		student_name = str(data["student_name"])
	if data.has("roll_number"):
		roll_number = str(data["roll_number"])
	if data.has("date_of_birth"):
		date_of_birth = str(data["date_of_birth"])
	if data.has("house"):
		house = str(data["house"])
	if data.has("organization"):
		organization = str(data["organization"])
	if data.has("issued_date"):
		issued_date = str(data["issued_date"])
	if data.has("expiry_date"):
		expiry_date = str(data["expiry_date"])

func _has_legacy_appearance(saved: Dictionary) -> bool:
	var defaults := CharacterCustomizationData.new().to_dict()
	# Earlier saves stored these face defaults even when the face was hidden.
	defaults["eye_type_id"] = "round"
	defaults["mouth_type_id"] = "smile"
	for key: String in ["eye_type_id", "eyebrow_type_id", "mouth_type_id", "hair_style_id", "glasses_id",
			"hair_accessory_id", "face_sticker_id", "wand_id"]:
		var value: String = get(key)
		if value != "none" and value != defaults[key]:
			return true
	for key: String in ["skin_color", "eye_color", "hair_color"]:
		if str(saved.get(key, defaults[key])).to_lower() != defaults[key]:
			return true
	return false


func save_to_file(filepath: String = "user://character_data.json") -> bool:
	var file = FileAccess.open(filepath, FileAccess.WRITE)
	if not file:
		push_error("Failed to open file for writing: %s" % filepath)
		return false
	var json_str = JSON.stringify(to_dict(), "\t")
	file.store_string(json_str)
	file.close()
	return true

func load_from_file(filepath: String = "user://character_data.json") -> bool:
	if not FileAccess.file_exists(filepath):
		return false
	var file = FileAccess.open(filepath, FileAccess.READ)
	if not file:
		return false
	var json_str = file.get_as_text()
	file.close()
	var parsed = JSON.parse_string(json_str)
	if parsed is Dictionary:
		from_dict(parsed)
		return true
	return false
