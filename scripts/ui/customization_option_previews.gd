extends RefCounted

const DIRECTORY := "res://assets/textures/storybook_2d/thumbs/"
const GROUPS := {
	&"eye_type_id": "eyes",
	&"eyebrow_type_id": "brows",
	&"mouth_type_id": "mouth",
	&"hair_style_id": "hair",
	&"glasses_id": "glasses",
	&"hair_accessory_id": "clip",
	&"face_sticker_id": "sticker",
	&"wand_id": "wand",
}


static func for_option(property: StringName, id: String) -> Texture2D:
	var folder: String = GROUPS.get(property, "")
	if folder.is_empty():
		return null
	var choice := "none" if id == "none" else folder + "/" + id
	return load(DIRECTORY + choice + ".png") as Texture2D
