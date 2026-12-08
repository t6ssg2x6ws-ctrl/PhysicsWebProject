class_name CharacterCustomizationData
extends Resource

## Holds all customizable attributes for the 3D cozy character and student profile.
## Can be saved to / loaded from disk (JSON or .tres) and passed between scenes.

@export var skin_color: Color = Color(0.96, 0.82, 0.74, 1.0) # Warm Fair / Peach
@export var eye_color: Color = Color(0.35, 0.22, 0.15, 1.0) # Warm Amber Brown
@export var face_preset_id: String = "cheerful"
@export var hair_color: Color = Color(0.42, 0.28, 0.20, 1.0) # Chestnut Brown

# Complete Unified Hairstyle (Balanced Boy + Girl cuts)
@export var hair_style_id: String = "hair_boy_short_crop"

# Cheek Customization ("pink_cheek" or "no_cheek")
@export var cheek_style: String = "pink_cheek"

# Glasses Customization ("none", "glasses_round_potter", "glasses_classic_square", etc.)
@export var glasses_id: String = "none"

# Outfit Customization ("default" or "wizard_robe")
@export var outfit_id: String = "default"

# Hogwarts Student Identity Fields
@export var student_name: String = ""
@export var roll_number: String = ""
@export var date_of_birth: String = ""
@export var house: String = "Gryffindor" # Gryffindor, Hufflepuff, Ravenclaw, Slytherin
@export var organization: String = "Vitamin-C"
@export var issued_date: String = "" # Set to real system date when the card is first opened/registered
@export var expiry_date: String = "NEVER" # Hogwarts ID cards never expire

func to_dict() -> Dictionary:
	return {
		"skin_color": skin_color.to_html(true),
		"eye_color": eye_color.to_html(true),
		"face_preset_id": face_preset_id,
		"hair_color": hair_color.to_html(true),
		"hair_style_id": hair_style_id,
		"cheek_style": cheek_style,
		"glasses_id": glasses_id,
		"outfit_id": outfit_id,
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
	if data.has("face_preset_id"):
		face_preset_id = str(data["face_preset_id"])
	if data.has("hair_color"):
		hair_color = Color.from_string(data["hair_color"], hair_color)
	if data.has("hair_style_id"):
		hair_style_id = str(data["hair_style_id"])
	if data.has("cheek_style"):
		cheek_style = str(data["cheek_style"])
	if data.has("glasses_id"):
		glasses_id = str(data["glasses_id"])
	if data.has("outfit_id"):
		outfit_id = str(data["outfit_id"])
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

func duplicate_data() -> CharacterCustomizationData:
	var copy = CharacterCustomizationData.new()
	copy.skin_color = skin_color
	copy.eye_color = eye_color
	copy.face_preset_id = face_preset_id
	copy.hair_color = hair_color
	copy.hair_style_id = hair_style_id
	copy.cheek_style = cheek_style
	copy.glasses_id = glasses_id
	copy.outfit_id = outfit_id
	copy.student_name = student_name
	copy.roll_number = roll_number
	copy.date_of_birth = date_of_birth
	copy.house = house
	copy.organization = organization
	copy.issued_date = issued_date
	copy.expiry_date = expiry_date
	return copy
