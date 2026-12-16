extends Control
## Run this scene on its own to fit the hair layers used by the game.

const Portrait := preload("res://scripts/ui/storybook_portrait.gd")
const HairFitData := preload("res://scripts/resources/hair_fit_data.gd")
const FIT_FILE := "res://data/hair_fits.tres"
const AXIS_LABELS := ["Left / right", "Up / down", "Width", "Height"]

var _draft := HairFitData.new()
var _character := CharacterCustomizationData.new()
var _portrait := Portrait.new()
var _preview := TextureRect.new()
var _style_picker := OptionButton.new()
var _sliders: Array[HSlider] = []
var _values: Array[Label] = []
var _reset := Button.new()
var _save := Button.new()
var _status := Label.new()
var _dragging := false
var _drag_start := Vector2.ZERO
var _drag_offset := Vector2i.ZERO


func _ready() -> void:
	get_window().title = "Hairstyle Fitting"
	_draft.by_style = Portrait.DEFAULT_HAIR_FITS.by_style.duplicate()
	_character.eye_type_id = "round"
	_character.eyebrow_type_id = "natural"
	_character.mouth_type_id = "smile"
	_character.hair_color = Portrait.KAI_HAIR
	_build_interface()
	for style in CustomizationManager.hair_styles:
		_style_picker.add_item(style.name)
		_style_picker.set_item_metadata(_style_picker.item_count - 1, style.id)
	_style_picker.item_selected.connect(_select_style)
	_style_picker.select(1)
	_select_style(_style_picker.selected)


func _build_interface() -> void:
	var background := ColorRect.new()
	background.color = Color("#25202a")
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 28)
	margin.add_child(columns)

	var preview_panel := PanelContainer.new()
	preview_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var preview_background := StyleBoxFlat.new()
	preview_background.bg_color = Color("#e9ddce")
	preview_background.set_corner_radius_all(16)
	preview_panel.add_theme_stylebox_override("panel", preview_background)
	columns.add_child(preview_panel)
	_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview.tooltip_text = "Drag to move the selected hairstyle"
	_preview.gui_input.connect(_on_preview_input)
	preview_panel.add_child(_preview)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_stretch_ratio = 0.7
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	columns.add_child(scroll)
	var controls := VBoxContainer.new()
	controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_theme_constant_override("separation", 18)
	scroll.add_child(controls)

	var title := Label.new()
	title.text = "Hairstyle Fitting"
	title.add_theme_font_size_override("font_size", 38)
	controls.add_child(title)
	var instructions := Label.new()
	instructions.text = "Choose a style, then drag the hair or use the sliders. Save Fits applies your adjustments to the game."
	instructions.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls.add_child(instructions)
	_style_picker.accessibility_name = "Hairstyle"
	controls.add_child(_style_picker)
	for axis in AXIS_LABELS.size():
		_add_slider(controls, axis)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	controls.add_child(actions)
	_reset.text = "Reset This Style"
	_reset.pressed.connect(_reset_style)
	actions.add_child(_reset)
	_save.text = "Save Fits"
	_save.pressed.connect(_save_fits)
	actions.add_child(_save)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls.add_child(_status)


func _add_slider(controls: VBoxContainer, axis: int) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	controls.add_child(row)
	var label := Label.new()
	label.text = AXIS_LABELS[axis]
	label.custom_minimum_size.x = 116
	row.add_child(label)
	var slider := HSlider.new()
	slider.accessibility_name = AXIS_LABELS[axis]
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size.y = 28
	slider.min_value = HairFitData.MINIMUM[axis]
	slider.max_value = HairFitData.MAXIMUM[axis]
	slider.step = 1
	slider.value_changed.connect(_on_slider_changed.bind(axis))
	_sliders.append(slider)
	row.add_child(slider)
	var value := Label.new()
	value.custom_minimum_size.x = 66
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_values.append(value)
	row.add_child(value)


func _select_style(index: int) -> void:
	_character.hair_style_id = _style_picker.get_item_metadata(index)
	var has_hair := _character.hair_style_id != "none"
	_dragging = false
	_preview.mouse_default_cursor_shape = Control.CURSOR_MOVE if has_hair else Control.CURSOR_ARROW
	for slider in _sliders:
		slider.editable = has_hair
	_refresh_style()


func _on_slider_changed(value: float, axis: int) -> void:
	var fit := _draft.get_fit(_character.hair_style_id)
	fit[axis] = int(value)
	_set_fit(fit)


func _on_preview_input(event: InputEvent) -> void:
	if _character.hair_style_id == "none":
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		_drag_start = event.position
		var fit := _draft.get_fit(_character.hair_style_id)
		_drag_offset = Vector2i(fit.x, fit.y)
	elif event is InputEventMouseMotion and _dragging:
		var display_scale := minf(_preview.size.x / Portrait.SIZE.x, _preview.size.y / Portrait.SIZE.y)
		var offset := _drag_offset + Vector2i(((event.position - _drag_start) / display_scale).round())
		var fit := _draft.get_fit(_character.hair_style_id)
		fit.x = offset.x
		fit.y = offset.y
		_set_fit(fit.clamp(HairFitData.MINIMUM, HairFitData.MAXIMUM))


func _set_fit(fit: Vector4i) -> void:
	if fit == HairFitData.ORIGINAL:
		_draft.by_style.erase(_character.hair_style_id)
	else:
		_draft.by_style[_character.hair_style_id] = fit
	_status.text = "Unsaved adjustments." if _has_changes() else ""
	_refresh_style()


func _reset_style() -> void:
	_set_fit(HairFitData.ORIGINAL)


func _refresh_style() -> void:
	var fit := _draft.get_fit(_character.hair_style_id)
	for axis in _sliders.size():
		_sliders[axis].set_value_no_signal(fit[axis])
		_values[axis].text = "%d px" % fit[axis] if axis < 2 else "%d%%" % fit[axis]
	_reset.disabled = fit == HairFitData.ORIGINAL
	_save.disabled = not _has_changes()
	_preview.texture = _portrait.compose(_character, _draft)


func _has_changes() -> bool:
	return _draft.by_style != Portrait.DEFAULT_HAIR_FITS.by_style


func _save_fits() -> void:
	var error := ResourceSaver.save(_draft, FIT_FILE)
	if error != OK:
		_status.text = "Could not save hair fits. " + error_string(error)
		return
	var saved_fits := Portrait.DEFAULT_HAIR_FITS
	saved_fits.by_style = _draft.by_style.duplicate()
	_status.text = "Saved to data/hair_fits.tres."
	_refresh_style()
