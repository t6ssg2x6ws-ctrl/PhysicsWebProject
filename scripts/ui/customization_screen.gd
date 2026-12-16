extends Control

signal customization_completed

const SoundFX := preload("res://scripts/audio/sound_fx.gd")
const OptionPreviews := preload("res://scripts/ui/customization_option_previews.gd")
const StorybookPortrait := preload("res://scripts/ui/storybook_portrait.gd")
const TAB_NAMES := ["Skin", "Face", "Hair", "Accessories"]

@export var embedded_mode: bool = false

@onready var avatar_preview: TextureRect = %AvatarPreview
@onready var tab_bar: HBoxContainer = %TabBar
@onready var tab_contents: MarginContainer = %TabContents
@onready var scroll_area: ScrollContainer = %ScrollArea
@onready var btn_done: Button = %BtnDone
@onready var btn_default: Button = %BtnDefault

var draft: CharacterCustomizationData
var panels: Array[VBoxContainer] = []
var options: Dictionary = {}
var portrait := StorybookPortrait.new()


func _ready() -> void:
	draft = CustomizationManager.current_data.duplicate() as CharacterCustomizationData
	avatar_preview.texture = portrait.compose(draft)
	_setup_theme_styling()
	btn_done.pressed.connect(_on_done_pressed)
	btn_default.pressed.connect(_apply_default_look)
	for index in TAB_NAMES.size():
		var tab := Button.new()
		tab.text = TAB_NAMES[index]
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.pressed.connect(switch_tab.bind(index))
		tab_bar.add_child(tab)

		var panel := VBoxContainer.new()
		panel.add_theme_constant_override("separation", 14)
		tab_contents.add_child(panel)
		panels.append(panel)

	_populate_options()
	switch_tab(0)
	_refresh_all_selections()


func _populate_options() -> void:
	_add_swatches(panels[0], "Skin Tone", &"skin_color", CustomizationManager.skin_colors)
	_add_choices(panels[1], "Eye Shape", &"eye_type_id", CustomizationManager.EYE_TYPES)
	_add_swatches(panels[1], "Eye Color", &"eye_color", CustomizationManager.eye_colors)
	_add_choices(panels[1], "Eyebrows", &"eyebrow_type_id", CustomizationManager.EYEBROW_TYPES)
	_add_choices(panels[1], "Mouth Shape", &"mouth_type_id", CustomizationManager.MOUTH_TYPES)

	var hair_group := _add_group(panels[2], "Hairstyles")
	for style in CustomizationManager.hair_styles:
		_add_option(hair_group, &"hair_style_id", style.id, style.name, style.description)
	_add_swatches(panels[2], "Hair Color", &"hair_color", CustomizationManager.hair_colors)

	var frames := _add_group(panels[3], "Glasses")
	for style in CustomizationManager.glasses_styles:
		_add_option(frames, &"glasses_id", style.id, style.name, style.desc)
	_add_choices(panels[3], "Hair Accessories", &"hair_accessory_id", CustomizationManager.HAIR_ACCESSORIES)
	_add_choices(panels[3], "Face Stickers", &"face_sticker_id", CustomizationManager.FACE_STICKERS)
	_add_choices(panels[3], "Wands", &"wand_id", CustomizationManager.WANDS)


func _add_group(panel: VBoxContainer, heading: String) -> HFlowContainer:
	var label := Label.new()
	label.text = heading
	label.add_theme_color_override("font_color", Color("#614c40"))
	label.add_theme_font_size_override("font_size", 18)
	panel.add_child(label)

	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 10)
	flow.add_theme_constant_override("v_separation", 10)
	panel.add_child(flow)
	return flow


func _add_swatches(panel: VBoxContainer, heading: String, property: StringName, swatches: Array[ColorSwatchData]) -> void:
	var group := _add_group(panel, heading)
	for swatch in swatches:
		var button := ColorSwatchButton.new()
		group.add_child(button)
		button.setup(swatch.id, swatch.name, swatch.color)
		button.accessibility_name = swatch.name
		button.focus_mode = Control.FOCUS_ALL
		button.pressed.connect(_select_option.bind(property, swatch.color))
		_register_option(property, button, swatch.color)


func _add_choices(panel: VBoxContainer, heading: String, property: StringName, choices: Dictionary) -> void:
	var group := _add_group(panel, heading)
	for id in choices:
		_add_option(group, property, id, choices[id])


func _add_option(group: HFlowContainer, property: StringName, id: String, label: String, description := "") -> void:
	var button := Button.new()
	button.accessibility_name = label
	button.tooltip_text = label if description.is_empty() else "%s\n%s" % [label, description]
	button.custom_minimum_size = Vector2(86, 108 if property == &"wand_id" else 74)
	button.toggle_mode = true
	button.icon = OptionPreviews.for_option(property, id)
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if button.icon == null:
		button.text = label
	group.add_child(button)
	button.pressed.connect(_select_option.bind(property, id))
	_register_option(property, button, id)


func _register_option(property: StringName, button: Button, value: Variant) -> void:
	if not options.has(property):
		options[property] = []
	options[property].append([button, value])


func _select_option(property: StringName, value: Variant) -> void:
	SoundFX.play_ui(self, &"ui_click", -8.0)
	draft.appearance_customized = true
	draft.set(property, value)
	avatar_preview.texture = portrait.compose(draft)
	_refresh_selection(property)


func _refresh_all_selections() -> void:
	for property in options:
		_refresh_selection(property)


func _apply_default_look() -> void:
	draft.copy_appearance_from(CharacterCustomizationData.new())
	avatar_preview.texture = portrait.compose(draft)
	_refresh_all_selections()
	SoundFX.play_ui(self, &"ui_click", -8.0)


func _refresh_selection(property: StringName) -> void:
	var selected: Variant = draft.get(property)
	for entry in options[property]:
		var button: Button = entry[0]
		if button is ColorSwatchButton:
			# Saved colors are quantized to eight bits per channel.
			button.set_selected(button.swatch_color.to_html() == selected.to_html())
		else:
			_style_selectable_button(button, entry[1] == selected)


func switch_tab(index: int) -> void:
	for i in panels.size():
		panels[i].visible = i == index
		_update_tab_button_style(tab_bar.get_child(i), i == index)
	scroll_area.set_deferred("scroll_vertical", 0)


func _on_done_pressed() -> void:
	SoundFX.play_ui(self, &"ui_confirm", -6.5)
	CustomizationManager.commit_appearance(draft)
	CustomizationManager.save_current_character()
	if embedded_mode:
		customization_completed.emit()
	else:
		CustomizationManager.transition_to_namecard()


func _update_tab_button_style(btn: Button, is_active: bool) -> void:
	var sb = StyleBoxFlat.new()
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	if is_active:
		sb.bg_color = Color(0.48, 0.38, 0.32, 1.0)
		btn.add_theme_color_override("font_color", Color(1.0, 0.98, 0.95))
		btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
		btn.add_theme_color_override("font_pressed_color", Color(1.0, 0.98, 0.95))
	else:
		sb.bg_color = Color(0.93, 0.89, 0.84, 1.0)
		btn.add_theme_color_override("font_color", Color(0.40, 0.33, 0.28))
		btn.add_theme_color_override("font_hover_color", Color(0.25, 0.20, 0.17))
		btn.add_theme_color_override("font_pressed_color", Color(0.25, 0.20, 0.17))
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)

func _style_selectable_button(btn: Button, is_selected: bool) -> void:
	btn.set_pressed_no_signal(is_selected)
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	sb.set_border_width_all(2)
	sb.bg_color = Color("#dfc6a7") if is_selected else Color("#f1e8dc")
	sb.border_color = Color("#81573b") if is_selected else Color("#cbbba9")

	var sb_hover := sb.duplicate() as StyleBoxFlat
	if not is_selected:
		sb_hover.bg_color = Color("#e9dccb")

	btn.add_theme_color_override("font_color", Color("#47362e"))
	btn.add_theme_color_override("font_pressed_color", Color("#47362e"))
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb_hover)
	btn.add_theme_stylebox_override("pressed", sb)
	btn.add_theme_stylebox_override("hover_pressed", sb)

func _setup_theme_styling() -> void:
	var sb_done = StyleBoxFlat.new()
	sb_done.bg_color = Color(0.80, 0.46, 0.36, 1.0)
	sb_done.set_corner_radius_all(12)
	sb_done.content_margin_left = 28
	sb_done.content_margin_right = 28
	sb_done.content_margin_top = 14
	sb_done.content_margin_bottom = 14
	btn_done.add_theme_stylebox_override("normal", sb_done)
	btn_done.add_theme_stylebox_override("hover", sb_done)
	btn_done.add_theme_stylebox_override("pressed", sb_done)
	btn_done.add_theme_color_override("font_color", Color(1.0, 0.98, 0.95))
	btn_done.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.95))
	btn_done.add_theme_color_override("font_pressed_color", Color(1.0, 0.98, 0.95))
	btn_done.add_theme_font_size_override("font_size", 16)
