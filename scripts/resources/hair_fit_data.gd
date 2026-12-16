extends Resource

# Each entry holds X and Y offsets in portrait pixels, then width and height percentages.
const ORIGINAL := Vector4i(0, 0, 100, 100)
const MINIMUM := Vector4i(-180, -180, 60, 60)
const MAXIMUM := Vector4i(180, 180, 160, 170)

@export var by_style: Dictionary[String, Vector4i] = {}


func get_fit(style_id: String) -> Vector4i:
	return by_style.get(style_id, ORIGINAL).clamp(MINIMUM, MAXIMUM)
