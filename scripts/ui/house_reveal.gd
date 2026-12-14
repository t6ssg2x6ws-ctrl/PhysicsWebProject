extends CanvasLayer

signal accepted
signal house_chosen(house: int)

const HouseInfo := preload("res://scripts/house_info.gd")
const WIZARD_SERIF := preload("res://assets/materials/wizard_serif.tres")
const INK := Color("362719")
const SECONDARY_INK := Color("5e4a37")
const LINE := Color("baa480")
const BURGUNDY := Color("611a27")
const GOLD := Color("c29a55")
const GOLD_LIGHT := Color("ffe7a5")
const IVORY := Color("fff5df")
const FLIP_HALF_DURATION := 0.16
const TRAITS := [
	"Courage  •  Conviction  •  Boldness",
	"Ambition  •  Strategy  •  Resolve",
	"Wisdom  •  Curiosity  •  Creativity",
	"Loyalty  •  Patience  •  Fairness",
]
const TRIAL_NAMES := [
	"Dumbledore’s Triple Wand Trial",
	"Snape’s Memory Trial",
	"Flitwick’s Steady Hand Test",
	"Cipher Keypad",
]

@onready var _scroll: PanelContainer = $Dimmer/Center/Scroll
@onready var _pages: MarginContainer = $Dimmer/Center/Scroll/Pages

var _front: HBoxContainer
var _back: HBoxContainer
var _house_name: Label
var _read_more: Button
var _back_button: Button
var _front_accept: Button
var _back_accept: Button
var _flipping := false


func _clear_pages() -> void:
	for page in _pages.get_children():
		_pages.remove_child(page)
		page.queue_free()


func present_choice(leaders: Array[int]) -> void:
	_clear_pages()
	var panel := VBoxContainer.new()
	panel.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_theme_constant_override("separation", 12)
	_pages.add_child(panel)
	var title := "Choose Your House" if GameManager.get_trial_score(leaders[0]) == "No recorded result" else "The Houses Are Tied"
	_label(panel, title, 42, BURGUNDY).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in range(TRIAL_NAMES.size()):
		_add_result(panel, GameManager.HOUSE_NAMES[i], GameManager.get_trial_score(i), "", INK)

	var actions := _add_actions_row(panel)
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 18)
	var options := OptionButton.new()
	options.custom_minimum_size.x = 280
	_style_choice_button(options, Color("41131c"))
	options.add_theme_constant_override("arrow_margin", 18)
	options.add_theme_constant_override("icon_max_width", 30)
	options.add_theme_constant_override("h_separation", 10)
	options.add_item("Choose a house", GameManager.HOUSE_NAMES.size())
	options.set_item_disabled(0, true)
	for house in leaders:
		var house_name: String = GameManager.HOUSE_NAMES[house]
		var crest: Texture2D = load(HouseInfo.CREST_PATH % house_name.to_lower())
		options.add_icon_item(crest, house_name, house)
	options.select(0)
	actions.add_child(options)
	_style_house_menu(options.get_popup())
	var confirm := Button.new()
	confirm.text = "Confirm House"
	confirm.custom_minimum_size.x = 218
	_style_choice_button(confirm, BURGUNDY)
	confirm.disabled = true
	actions.add_child(confirm)
	options.item_selected.connect(func(_index: int):
		confirm.disabled = not (options.get_selected_id() in leaders)
	)
	confirm.pressed.connect(func():
		var house := options.get_selected_id()
		if house in leaders:
			hide()
			house_chosen.emit(house)
	)
	show()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	options.grab_focus()


func _style_choice_button(button: Button, fill: Color) -> void:
	button.custom_minimum_size.y = 56
	button.add_theme_font_override("font", WIZARD_SERIF)
	button.add_theme_font_size_override("font_size", 24)
	button.add_theme_color_override("font_color", IVORY)
	button.add_theme_color_override("font_hover_color", GOLD_LIGHT)
	button.add_theme_color_override("font_focus_color", GOLD_LIGHT)
	button.add_theme_color_override("font_pressed_color", GOLD_LIGHT)
	button.add_theme_color_override("font_disabled_color", SECONDARY_INK)
	var normal := _choice_box(fill, GOLD, 12)
	normal.content_margin_left = 20
	normal.content_margin_right = 20
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = fill.lightened(0.10)
	hover.border_color = GOLD_LIGHT
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color("dfcba6")
	disabled.border_color = LINE
	var focus := _choice_box(Color.TRANSPARENT, GOLD_LIGHT, 0)
	focus.draw_center = false
	focus.set_border_width_all(2)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_stylebox_override("focus", focus)


func _style_house_menu(popup: PopupMenu) -> void:
	var menu_theme := Theme.new()
	var lettering := FontVariation.new()
	lettering.base_font = WIZARD_SERIF
	lettering.variation_embolden = 0.35
	menu_theme.set_font("font", "PopupMenu", lettering)
	menu_theme.set_font_size("font_size", "PopupMenu", 23)
	menu_theme.set_color("font_color", "PopupMenu", INK)
	menu_theme.set_color("font_disabled_color", "PopupMenu", SECONDARY_INK)
	menu_theme.set_color("font_hover_color", "PopupMenu", GOLD_LIGHT)
	menu_theme.set_constant("v_separation", "PopupMenu", 11)
	menu_theme.set_constant("h_separation", "PopupMenu", 10)
	menu_theme.set_constant("item_start_padding", "PopupMenu", 10)
	menu_theme.set_constant("item_end_padding", "PopupMenu", 12)
	menu_theme.set_constant("icon_max_width", "PopupMenu", 32)
	var paper := _choice_box(Color("f2e3bf"), GOLD, 8)
	paper.set_border_width_all(2)
	var hover := _choice_box(BURGUNDY, GOLD, 0)
	hover.shadow_color = Color(0.91, 0.65, 0.28, 0.5)
	hover.shadow_size = 3
	menu_theme.set_stylebox("panel", "PopupMenu", paper)
	menu_theme.set_stylebox("hover", "PopupMenu", hover)
	popup.theme = menu_theme
	var tint_text := func(tint: Color):
		menu_theme.set_color("font_color", "PopupMenu", tint)
	popup.about_to_popup.connect(func():
		var shimmer := popup.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		shimmer.tween_method(tint_text, Color("995221"), INK, 0.4)
		popup.popup_hide.connect(shimmer.kill, CONNECT_ONE_SHOT)
	)


func _choice_box(fill: Color, border: Color, vertical_padding: int) -> StyleBoxFlat:
	var style := _box(fill, 7, vertical_padding)
	style.set_border_width_all(1)
	style.border_color = border
	return style


func present(house_index: int) -> void:
	_clear_pages()
	var house: String = GameManager.HOUSE_NAMES[house_index]
	var info: Dictionary = HouseInfo.DATA[house_index]
	var accent: Color = info["ink"]
	var crest_path := HouseInfo.CREST_PATH % house.to_lower()
	var crest: Texture2D = load(crest_path) if ResourceLoader.exists(crest_path) else null
	_front = _add_page()
	_back = _add_page()
	_back.hide()
	_build_front(house, TRAITS[house_index], accent, crest)
	_build_back(house, info, accent, crest)
	_read_more.pressed.connect(_flip.bind(_front, _back, _back_button))
	_back_button.pressed.connect(_flip.bind(_back, _front, _read_more))
	_front_accept.pressed.connect(_accept)
	_back_accept.pressed.connect(_accept)
	show()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_front_accept.grab_focus()


func _flip(outgoing: Control, incoming: Control, next_focus: Button) -> void:
	if _flipping or not visible or not outgoing.visible:
		return
	_flipping = true
	var focused := _scroll.get_viewport().gui_get_focus_owner()
	if focused != null and outgoing.is_ancestor_of(focused):
		focused.release_focus()
	_scroll.pivot_offset = _scroll.size * 0.5
	var turn := create_tween().set_trans(Tween.TRANS_SINE)
	turn.tween_property(_scroll, "scale:x", 0.03, FLIP_HALF_DURATION).set_ease(Tween.EASE_IN)
	turn.tween_callback(outgoing.hide)
	turn.tween_callback(incoming.show)
	turn.tween_property(_scroll, "scale:x", 1.0, FLIP_HALF_DURATION).set_ease(Tween.EASE_OUT)
	await turn.finished
	_flipping = false
	next_focus.grab_focus()


func _accept() -> void:
	if _flipping or not visible:
		return
	hide()
	accepted.emit()


func _build_front(house: String, traits: String, accent: Color, crest: Texture2D) -> void:
	var identity := _identity_column(_front, crest, Vector2(210, 226), 5)
	_label(identity, "The Sorting Hat has chosen", 19, SECONDARY_INK).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_house_name = _label(identity, house, 52, accent)
	_house_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label(identity, traits, 19, accent).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var results := _content_column(_front)
	_label(results, "Trial Results", 34, INK)
	for i in range(TRIAL_NAMES.size()):
		_add_result(results, TRIAL_NAMES[i], GameManager.get_trial_score(i), "", accent)
	var actions := _add_actions_row(results)
	_read_more = _action_button(actions, "Why was I chosen?  →", accent)
	_add_spacing(actions)
	_front_accept = _action_button(actions, "Accept House", accent, true)


func _build_back(house: String, info: Dictionary, accent: Color, crest: Texture2D) -> void:
	var identity := _identity_column(_back, crest, Vector2(172, 184), 9)
	_label(identity, house, 42, accent).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label(identity, info["title"], 21, accent).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var facts := GridContainer.new()
	facts.columns = 2
	facts.add_theme_constant_override("h_separation", 18)
	facts.add_theme_constant_override("v_separation", 4)
	facts.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	identity.add_child(facts)
	for field in ["Founder", "Emblem", "Colours", "Element"]:
		_label(facts, field, 16, SECONDARY_INK)
		_label(facts, info[field.to_lower()], 17, INK)

	var description := _content_column(_back)
	_label(description, "Why %s?" % house, 36, accent)
	_label(description, info["tagline"], 20, accent).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for section in ["body_one", "body_two"]:
		var paragraph := _label(description, info[section], 19, INK)
		paragraph.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		paragraph.add_theme_constant_override("line_spacing", 3)
	var actions := _add_actions_row(description)
	_back_button = _action_button(actions, "←  Back to results", accent)
	_add_spacing(actions)
	_back_accept = _action_button(actions, "Accept House", accent, true)


func _add_page() -> HBoxContainer:
	var page := HBoxContainer.new()
	page.add_theme_constant_override("separation", 27)
	_pages.add_child(page)
	return page


func _identity_column(page: HBoxContainer, texture: Texture2D, crest_size: Vector2, separation: int) -> VBoxContainer:
	var identity := VBoxContainer.new()
	identity.alignment = BoxContainer.ALIGNMENT_CENTER
	identity.custom_minimum_size.x = 308
	identity.add_theme_constant_override("separation", separation)
	page.add_child(identity)
	var crest := TextureRect.new()
	crest.texture = texture
	crest.custom_minimum_size = crest_size
	crest.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	identity.add_child(crest)
	return identity


func _content_column(page: HBoxContainer) -> VBoxContainer:
	var divider := ColorRect.new()
	divider.custom_minimum_size.x = 1
	divider.color = LINE
	page.add_child(divider)
	var content := VBoxContainer.new()
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 9)
	page.add_child(content)
	return content


func _add_result(parent: VBoxContainer, game: String, score: String, detail: String, accent: Color) -> void:
	var panel := PanelContainer.new()
	if detail.is_empty():
		var row_style := _box(Color.TRANSPARENT, 0, 6)
		row_style.border_width_bottom = 1
		row_style.border_color = LINE
		panel.add_theme_stylebox_override("panel", row_style)
	else:
		var highlight := _box(Color("f0dfb9").lerp(accent, 0.13), 5, 8)
		highlight.border_width_left = 4
		highlight.border_color = accent
		panel.add_theme_stylebox_override("panel", highlight)
	parent.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	var name_column := VBoxContainer.new()
	name_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_column.add_theme_constant_override("separation", 2)
	row.add_child(name_column)
	_label(name_column, game, 21, INK)
	if not detail.is_empty():
		_label(name_column, detail, 16, accent)
	var value := _label(row, score, 24, accent if not detail.is_empty() else INK)
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _add_actions_row(parent: VBoxContainer) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	return row


func _add_spacing(row: HBoxContainer) -> void:
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(space)


func _action_button(row: HBoxContainer, caption: String, accent: Color, primary := false) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(215 if primary else 0, 48)
	button.add_theme_font_size_override("font_size", 25 if primary else 21)
	var font_color := Color("fff5df") if primary else accent
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, font_color)
	var normal := _box(accent if primary else Color.TRANSPARENT, 5, 8)
	if not primary:
		normal.set_border_width_all(1)
		normal.border_color = accent
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = accent.lightened(0.10) if primary else Color("f0dfb9").lerp(accent, 0.13)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	row.add_child(button)
	return button


func _label(parent: Control, value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _box(background: Color, radius: int, vertical_spacing: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.set_corner_radius_all(radius)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = vertical_spacing
	style.content_margin_bottom = vertical_spacing
	return style
