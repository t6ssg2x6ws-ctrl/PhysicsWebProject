extends RefCounted
## Composites the same registered PNG layers for the editor and the Wizard ID.

const SIZE := Vector2i(1000, 1120)
const HEAD_PIVOT := Vector2(500, 350)
const HairFitData := preload("res://scripts/resources/hair_fit_data.gd")
const DEFAULT_HAIR_FITS: HairFitData = preload("res://data/hair_fits.tres")
const DIRECTORY := "res://assets/textures/storybook_2d/"
const DEFAULT_SKIN := Color(0.96, 0.82, 0.74)
const DEFAULT_IRIS := Color(0.35, 0.22, 0.14)
const KAI_HAIR := Color(0.30, 0.07, 0.16)
const HOUSES := ["Gryffindor", "Hufflepuff", "Ravenclaw", "Slytherin"]
const LEGACY_HAIR := {
	"hair_short_crop": "hair_boy_short_crop", "hair_bedhead": "hair_boy_tousled_messy",
	"hair_spiky": "hair_boy_spiky_short", "hair_bob": "hair_girl_chin_bob",
	"hair_long": "hair_girl_long_straight", "hair_pigtails": "hair_girl_twin_pigtails",
	"hair_ponytail": "hair_girl_high_ponytail",
}
const WHITE := Color.WHITE
const SOURCE_CACHE_LIMIT := 20
const TINT_CACHE_LIMIT := 10

enum Tint { NONE, SOLID, IRIS, HAIR }

static var source_images: Dictionary = {}
var _tinted: Dictionary = {}
var _last_layers: Array = []
var _portrait_texture: ImageTexture
var composite_image: Image


func compose(data: CharacterCustomizationData, hair_fits: HairFitData = DEFAULT_HAIR_FITS) -> ImageTexture:
	var house: String = data.house if HOUSES.has(data.house) else "Gryffindor"
	var hair: String = LEGACY_HAIR.get(data.hair_style_id, data.hair_style_id)
	var hair_fit := hair_fits.get_fit(hair)
	var hair_layer := "hair/" + hair
	var skin_tint := Color(data.skin_color.r / DEFAULT_SKIN.r, data.skin_color.g / DEFAULT_SKIN.g, data.skin_color.b / DEFAULT_SKIN.b)
	var glasses_id := data.glasses_id if not CustomizationManager.get_glasses_by_id(data.glasses_id).is_empty() else "none"
	var clip_id := data.hair_accessory_id if CustomizationManager.HAIR_ACCESSORIES.has(data.hair_accessory_id) else "none"
	var layers := [
		["house/" + house, Tint.NONE, WHITE],
		["skin/default", Tint.SOLID, skin_tint],
		["nose/button", Tint.SOLID, skin_tint],
		["mouth/" + data.mouth_type_id, Tint.SOLID, skin_tint],
		["eyes/smiling_closed", Tint.NONE, WHITE] if data.eye_type_id == "smiling_closed"
			else ["eyes/" + data.eye_type_id, Tint.IRIS, data.eye_color],
		["brows/" + data.eyebrow_type_id, Tint.NONE, WHITE],
		["sticker/" + data.face_sticker_id, Tint.NONE, WHITE],
		["glasses/" + glasses_id, Tint.NONE, WHITE],
		[hair_layer, Tint.NONE if data.hair_color.to_html() == KAI_HAIR.to_html() else Tint.HAIR, data.hair_color, hair_fit],
		["clip/" + clip_id, Tint.NONE, WHITE],
		["wand/" + data.wand_id, Tint.NONE, WHITE],
	]
	if layers == _last_layers and _portrait_texture != null:
		return _portrait_texture

	var canvas := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	for layer: Array in layers:
		var image := _layer_image(layer)
		if image != null:
			if layer[0] == hair_layer and hair_fit != HairFitData.ORIGINAL:
				_blend_fitted_hair(canvas, image, hair_fit)
			else:
				var bounds := image.get_used_rect()
				canvas.blend_rect(image, bounds, bounds.position)
	_last_layers = layers
	composite_image = canvas
	if _portrait_texture == null:
		_portrait_texture = ImageTexture.create_from_image(canvas)
	else:
		_portrait_texture.update(canvas)
	return _portrait_texture


func _blend_fitted_hair(canvas: Image, hair: Image, fit: Vector4i) -> void:
	var bounds := hair.get_used_rect()
	if not bounds.has_area():
		return
	var scale := Vector2(fit.z, fit.w) / 100.0
	var position := HEAD_PIVOT + (Vector2(bounds.position) - HEAD_PIVOT) * scale + Vector2(fit.x, fit.y)
	var fitted := hair.get_region(bounds)
	var fitted_size := Vector2i((Vector2(bounds.size) * scale).round())
	fitted.resize(fitted_size.x, fitted_size.y, Image.INTERPOLATE_BILINEAR)
	var target := Rect2i(Vector2i(position.round()), fitted_size)
	var visible := target.intersection(Rect2i(Vector2i.ZERO, SIZE))
	if visible.has_area():
		canvas.blend_rect(fitted, Rect2i(visible.position - target.position, visible.size), visible.position)


func _layer_image(layer: Array) -> Image:
	var key: String = layer[0]
	if key.ends_with("/none"):
		return null
	return _get_image(key, layer)


func _source_image(key: String) -> Image:
	if not source_images.has(key):
		var path := DIRECTORY + key + ".png"
		if not ResourceLoader.exists(path, "Texture2D"):
			return null
		var texture := load(path) as Texture2D
		var image := texture.get_image()
		if image.is_compressed():
			image.decompress()
		image.convert(Image.FORMAT_RGBA8)
		if source_images.size() >= SOURCE_CACHE_LIMIT:
			source_images.erase(source_images.keys()[0])
		source_images[key] = image
	return source_images[key]


func _get_image(key: String, layer: Array) -> Image:
	var source := _source_image(key)
	if source == null:
		var group := key.get_slice("/", 0)
		var fallback: String = {"mouth": "smile", "eyes": "round"}.get(group, "")
		if fallback.is_empty() or fallback == key.get_slice("/", 1):
			return null
		return _get_image(group + "/" + fallback, layer)
	var mode: Tint = layer[1]
	var tint: Color = layer[2]
	if mode == Tint.NONE or (mode == Tint.SOLID and tint.is_equal_approx(WHITE)):
		return source
	if mode == Tint.IRIS and tint.to_html() == DEFAULT_IRIS.to_html():
		return source
	var cache_key := [key, mode, tint]
	if _tinted.has(cache_key):
		return _tinted[cache_key]
	var iris_mask: Image
	if mode == Tint.IRIS:
		iris_mask = _source_image("iris/" + key.get_slice("/", 1))
		if iris_mask == null:
			return source
	var recolored := _recolor(source, mode, tint, iris_mask)
	# Keep the most recent tint of each source. The original PNG is shared.
	for old_key: Array in _tinted.keys():
		if old_key[0] == key:
			_tinted.erase(old_key)
	if _tinted.size() >= TINT_CACHE_LIMIT:
		_tinted.erase(_tinted.keys()[0])
	_tinted[cache_key] = recolored
	return recolored


static func _recolor(source: Image, mode: Tint, tint: Color, iris_mask: Image) -> Image:
	var pixels := source.get_data()
	var bounds := source.get_used_rect()
	var iris_pixels := iris_mask.get_data() if iris_mask != null else PackedByteArray()
	if mode == Tint.IRIS and iris_mask != null:
		bounds = bounds.intersection(iris_mask.get_used_rect())
	for y in range(bounds.position.y, bounds.end.y):
		for x in range(bounds.position.x, bounds.end.x):
			var offset := (y * SIZE.x + x) * 4
			if pixels[offset + 3] == 0:
				continue
			var original := Color8(pixels[offset], pixels[offset + 1], pixels[offset + 2])
			var result := original
			match mode:
				Tint.SOLID:
					result = original * tint
				Tint.HAIR:
					var light := original.get_luminance()
					result = Color(tint.r, tint.g, tint.b).lerp(Color.WHITE, light * 0.42)
					result *= lerpf(0.16, 1.12, clampf(light * 2.65, 0.0, 1.0))
				Tint.IRIS:
					var saturation := original.r - original.b
					var iris := iris_pixels[offset + 3] / 255.0 if not iris_pixels.is_empty() else 0.0
					if iris > 0.0:
						# Keep dark pupils and neutral reflections from the original painting.
						var light := original.get_luminance()
						var shade := tint * (light * 1.9 + 0.48)
						var pigment := smoothstep(0.12, 0.26, saturation) * smoothstep(0.08, 0.22, light)
						result = result.lerp(shade, iris * pigment)
			pixels[offset] = roundi(clampf(result.r, 0.0, 1.0) * 255.0)
			pixels[offset + 1] = roundi(clampf(result.g, 0.0, 1.0) * 255.0)
			pixels[offset + 2] = roundi(clampf(result.b, 0.0, 1.0) * 255.0)
	return Image.create_from_data(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8, pixels)
