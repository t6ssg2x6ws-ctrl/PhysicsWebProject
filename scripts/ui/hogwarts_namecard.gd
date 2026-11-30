extends Control

## HogwartsNamecard
## Interactive Hogwarts Student Identification Card.
## - Left side: 3D character snapshot portrait
## - Center: Manual student input fields (Name, Roll No., Date of Birth Picker, Issued / Never-expires validity, Organization: Vitamin-C, 4 Houses)
## - Right side: Dynamic House wax-seal stamp that updates live with House colors and emblem
## - Bottom: Navigation and card export/download

signal edit_character_requested
signal enter_hogwarts_requested

const SoundFX := preload("res://scripts/audio/sound_fx.gd")

@export var embedded_mode: bool = false

@onready var character: CozyCharacter = $CardContainer/CardBundle/CenterCard/Margin/CardLayout/Content/PortraitColumn/PortraitFrame/ViewportContainer/SubViewport/Character
@onready var line_name: LineEdit = %LineName
@onready var line_roll: LineEdit = %LineRoll
@onready var btn_dob: Button = %BtnDob
@onready var date_picker: Control = %DatePickerPopup
@onready var lbl_organization: Label = %LblOrganization
@onready var lbl_issued: Label = %LblIssued
@onready var lbl_expiry: Label = %LblExpiry
@onready var card_panel: PanelContainer = $CardContainer/CardBundle/CenterCard
@onready var backdrop: ColorRect = $DarkBackdrop
@onready var house_tint: ColorRect = $HouseTint
@onready var gold_frame: Panel = $CardContainer/CardBundle/GoldFrame
@onready var house_heading: Label = $CardContainer/CardBundle/CenterCard/Margin/CardLayout/Content/MiddleSection/HouseSection/Label

# House Buttons & Sorted Crest
@onready var house_grid: GridContainer = %HouseGrid
@onready var btn_gryffindor: Button = %BtnGryffindor
@onready var btn_slytherin: Button = %BtnSlytherin
@onready var btn_ravenclaw: Button = %BtnRavenclaw
@onready var btn_hufflepuff: Button = %BtnHufflepuff
@onready var sorted_house_crest: PanelContainer = %SortedHouseCrest
@onready var sorted_crest_emblem: Label = %SortedCrestEmblem
@onready var sorted_crest_house: Label = %SortedCrestHouse
@onready var sorted_crest_motto: Label = %SortedCrestMotto
@onready var sorted_crest_note: Label = %SortedCrestNote

# Stamp UI
@onready var stamp_panel: PanelContainer = %StampPanel
@onready var stamp_house_name: Label = %StampHouseName
@onready var stamp_emblem: Label = %StampEmblem
@onready var stamp_subtitle: Label = %StampSubtitle

# Bottom Actions
@onready var btn_back: Button = %BtnBack
@onready var btn_enter: Button = %BtnEnter
@onready var btn_download: Button = %BtnDownload
@onready var toast_label: Label = %ToastLabel

var selected_house: String = "Gryffindor"
var current_dob_value: String = ""
var house_locked: bool = false

const HOUSE_THEMES = {
	"Gryffindor": {
		"primary": Color(0.45, 0.0, 0.0),       # Scarlet
		"accent": Color(0.83, 0.65, 0.15),      # Gold
		"light_bg": Color(0.96, 0.90, 0.88),
		"emblem": "🦁",
		"motto": "BRAVERY • VALOUR"
	},
	"Slytherin": {
		"primary": Color(0.10, 0.28, 0.16),     # Emerald Green
		"accent": Color(0.75, 0.75, 0.78),      # Silver
		"light_bg": Color(0.88, 0.94, 0.90),
		"emblem": "🐍",
		"motto": "AMBITION • PRIDE"
	},
	"Ravenclaw": {
		"primary": Color(0.06, 0.12, 0.32),     # Midnight Blue
		"accent": Color(0.70, 0.50, 0.25),      # Bronze
		"light_bg": Color(0.88, 0.90, 0.96),
		"emblem": "🦅",
		"motto": "WISDOM • WIT"
	},
	"Hufflepuff": {
		"primary": Color(0.85, 0.68, 0.18),     # Warm Canary Gold
		"accent": Color(0.22, 0.18, 0.16),      # Soft Charcoal
		"light_bg": Color(0.98, 0.95, 0.85),
		"emblem": "🦡",
		"motto": "LOYALTY • PATIENCE"
	}
}

func _ready() -> void:
	_setup_character()
	_ensure_issue_date()
	_load_existing_student_data()
	_apply_sorting_hat_house_lock()
	_connect_inputs()
	_update_house_selection(selected_house, false)
	_setup_styling()

func _input(event: InputEvent) -> void:
	if date_picker.visible and event.is_action_pressed("pause"):
		date_picker.hide_calendar()
		get_viewport().set_input_as_handled()

func _setup_character() -> void:
	if CustomizationManager and character:
		character.apply_customization(CustomizationManager.current_data)

func _load_existing_student_data() -> void:
	var d = CustomizationManager.current_data
	line_name.text = d.student_name
	line_roll.text = d.roll_number
	current_dob_value = d.date_of_birth
	_update_dob_button_text()
	lbl_issued.text = d.issued_date
	lbl_expiry.text = d.expiry_date
	
	if not d.house.is_empty() and HOUSE_THEMES.has(d.house):
		selected_house = d.house
	else:
		selected_house = "Gryffindor"

func _apply_sorting_hat_house_lock() -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm and gm.has_method("get_accepted_house_name"):
		var hat_house: String = gm.get_accepted_house_name()
		if not hat_house.is_empty():
			lock_house(hat_house)

func lock_house(house_name: String) -> void:
	if not HOUSE_THEMES.has(house_name):
		return
	house_locked = true
	selected_house = house_name
	CustomizationManager.current_data.house = house_name
	for btn in [btn_gryffindor, btn_slytherin, btn_ravenclaw, btn_hufflepuff]:
		btn.disabled = true
		btn.tooltip_text = "Assigned by the Sorting Hat"
	if is_instance_valid(house_grid):
		house_grid.visible = false
	if is_instance_valid(sorted_house_crest):
		sorted_house_crest.visible = true
	if is_instance_valid(house_heading):
		house_heading.text = "SORTED HOUSE CREST"
	_update_house_selection(selected_house, false)

func _connect_inputs() -> void:
	btn_gryffindor.pressed.connect(func(): _select_house("Gryffindor"))
	btn_slytherin.pressed.connect(func(): _select_house("Slytherin"))
	btn_ravenclaw.pressed.connect(func(): _select_house("Ravenclaw"))
	btn_hufflepuff.pressed.connect(func(): _select_house("Hufflepuff"))
	
	btn_dob.pressed.connect(_on_dob_button_pressed)
	if date_picker.has_signal("date_selected"):
		date_picker.connect("date_selected", _on_date_picked)
	
	btn_back.pressed.connect(_on_back_pressed)
	btn_enter.pressed.connect(_on_enter_pressed)
	btn_download.pressed.connect(_on_download_pressed)
	
	line_name.text_changed.connect(_save_fields_to_manager)
	line_roll.text_changed.connect(_save_fields_to_manager)

func _on_dob_button_pressed() -> void:
	SoundFX.play_ui(self, &"ui_click", -8.0)
	if date_picker.has_method("open_calendar"):
		date_picker.open_calendar(current_dob_value)
	else:
		date_picker.visible = true

func _on_date_picked(formatted_date: String) -> void:
	current_dob_value = formatted_date
	_update_dob_button_text()
	_save_fields_to_manager()

func _update_dob_button_text() -> void:
	if current_dob_value.is_empty():
		btn_dob.text = "Select Date of Birth..."
		btn_dob.add_theme_color_override("font_color", Color(0.55, 0.48, 0.42))
		btn_dob.add_theme_color_override("font_hover_color", Color(0.38, 0.30, 0.24))
		btn_dob.add_theme_color_override("font_pressed_color", Color(0.38, 0.30, 0.24))
	else:
		btn_dob.text = current_dob_value
		btn_dob.add_theme_color_override("font_color", Color(0.20, 0.15, 0.12))
		btn_dob.add_theme_color_override("font_hover_color", Color(0.14, 0.08, 0.04))
		btn_dob.add_theme_color_override("font_pressed_color", Color(0.14, 0.08, 0.04))

func _ensure_issue_date() -> void:
	var d = CustomizationManager.current_data
	if not d.issued_date.is_empty():
		return
	var today := Time.get_date_dict_from_system()
	d.issued_date = "%02d / %02d / %04d" % [today.day, today.month, today.year]
	CustomizationManager.customization_changed.emit(d)

func _select_house(h: String) -> void:
	if house_locked:
		return
	SoundFX.play_ui(self, &"stamp_seal", -6.0)
	selected_house = h
	_save_fields_to_manager()
	_update_house_selection(h, true)

func _save_fields_to_manager(_unused: String = "") -> void:
	CustomizationManager.update_student_info(
		line_name.text.strip_edges(),
		line_roll.text.strip_edges(),
		current_dob_value,
		selected_house,
		"Vitamin-C"
	)

func _update_house_selection(house_name: String, animate: bool = true) -> void:
	var theme_data = HOUSE_THEMES[house_name]
	
	_style_house_button(btn_gryffindor, "Gryffindor", house_name == "Gryffindor")
	_style_house_button(btn_slytherin, "Slytherin", house_name == "Slytherin")
	_style_house_button(btn_ravenclaw, "Ravenclaw", house_name == "Ravenclaw")
	_style_house_button(btn_hufflepuff, "Hufflepuff", house_name == "Hufflepuff")

	if is_instance_valid(sorted_house_crest):
		var crest_sb := StyleBoxFlat.new()
		crest_sb.bg_color = theme_data.primary
		crest_sb.set_corner_radius_all(5)
		crest_sb.set_border_width_all(2)
		crest_sb.border_color = theme_data.accent
		crest_sb.shadow_color = Color(theme_data.accent.r, theme_data.accent.g, theme_data.accent.b, 0.35)
		crest_sb.shadow_size = 6
		sorted_house_crest.add_theme_stylebox_override("panel", crest_sb)
		var crest_text: Color = theme_data.accent.lightened(0.15)
		sorted_crest_emblem.text = theme_data.emblem
		sorted_crest_house.text = house_name.to_upper()
		sorted_crest_house.add_theme_color_override("font_color", crest_text)
		sorted_crest_motto.text = theme_data.motto
		sorted_crest_motto.add_theme_color_override("font_color", crest_text)
		sorted_crest_note.add_theme_color_override("font_color", Color(crest_text.r, crest_text.g, crest_text.b, 0.85))
	
	stamp_house_name.text = house_name.to_upper()
	stamp_house_name.add_theme_color_override("font_color", theme_data.accent)
	
	stamp_emblem.text = theme_data.emblem
	stamp_subtitle.text = theme_data.motto
	stamp_subtitle.add_theme_color_override("font_color", theme_data.accent)
	
	var sb = StyleBoxFlat.new()
	sb.bg_color = theme_data.primary
	sb.set_corner_radius_all(75)
	sb.border_width_left = 4
	sb.border_width_top = 4
	sb.border_width_right = 4
	sb.border_width_bottom = 4
	sb.border_color = theme_data.accent
	sb.shadow_color = Color(0, 0, 0, 0.25)
	sb.shadow_size = 8
	stamp_panel.add_theme_stylebox_override("panel", sb)
	
	house_tint.color = Color(theme_data.primary.r, theme_data.primary.g, theme_data.primary.b, 0.14)
	
	var gold_sb := StyleBoxFlat.new()
	gold_sb.bg_color = theme_data.primary.darkened(0.35).lerp(Color(0.42, 0.28, 0.08), 0.45)
	gold_sb.set_border_width_all(2)
	gold_sb.border_color = theme_data.accent.lerp(Color(0.93, 0.80, 0.42), 0.4)
	gold_sb.shadow_color = Color(0.02, 0.0, 0.0, 0.7)
	gold_sb.shadow_size = 28
	gold_sb.shadow_offset = Vector2(0, 10)
	gold_frame.add_theme_stylebox_override("panel", gold_sb)
	
	lbl_expiry.add_theme_color_override("font_color", theme_data.accent)
	
	if animate:
		stamp_panel.pivot_offset = stamp_panel.size / 2.0
		stamp_panel.scale = Vector2(0.85, 0.85)
		var tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(stamp_panel, "scale", Vector2(1.0, 1.0), 0.35)

func _style_house_button(btn: Button, h_name: String, is_selected: bool) -> void:
	var t = HOUSE_THEMES[h_name]
	var sb = StyleBoxFlat.new()
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	
	if is_selected:
		sb.bg_color = t.primary
		sb.set_border_width_all(2)
		sb.border_color = t.accent
		sb.shadow_size = 6
		sb.shadow_color = Color(t.accent.r, t.accent.g, t.accent.b, 0.35)
		var text_col: Color = t.accent.lightened(0.15)
		btn.add_theme_color_override("font_color", text_col)
		btn.add_theme_color_override("font_hover_color", text_col)
		btn.add_theme_color_override("font_pressed_color", text_col)
		btn.add_theme_color_override("font_disabled_color", text_col)
	else:
		sb.bg_color = Color(0.88, 0.80, 0.62, 0.25) if house_locked else Color(0.93, 0.84, 0.62, 0.42)
		sb.set_border_width_all(1)
		sb.border_color = Color(0.42, 0.28, 0.12, 0.30 if house_locked else 0.55)
		var ink_col := Color(0.32, 0.20, 0.10, 0.45) if house_locked else Color(0.28, 0.16, 0.08)
		btn.add_theme_color_override("font_color", ink_col)
		btn.add_theme_color_override("font_hover_color", ink_col)
		btn.add_theme_color_override("font_pressed_color", ink_col)
		btn.add_theme_color_override("font_disabled_color", ink_col)
	
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)
	btn.add_theme_stylebox_override("disabled", sb)

func _on_back_pressed() -> void:
	SoundFX.play_ui(self, &"ui_back", -7.5)
	_save_fields_to_manager()
	CustomizationManager.save_current_character()
	if embedded_mode:
		edit_character_requested.emit()
	else:
		CustomizationManager.transition_to_customizer()

func _on_enter_pressed() -> void:
	SoundFX.play_ui(self, &"ui_confirm", -6.5)
	_save_fields_to_manager()
	CustomizationManager.save_current_character()
	if embedded_mode:
		enter_hogwarts_requested.emit()
	else:
		CustomizationManager.transition_to_game()

func _on_download_pressed() -> void:
	SoundFX.play_ui(self, &"stamp_seal", -6.0)
	_save_fields_to_manager()
	CustomizationManager.save_current_character()
	var actions_row := $CardContainer/CardBundle/CenterCard/Margin/CardLayout/BottomActions as Control
	if is_instance_valid(actions_row):
		actions_row.visible = false
	await get_tree().process_frame
	var image = get_viewport().get_texture().get_image()
	if is_instance_valid(actions_row):
		actions_row.visible = true
	if image:
		var save_path = "user://hogwarts_id_card.png"
		var err = image.save_png(save_path)
		if err == OK:
			_show_toast("Saved ID Card to user://hogwarts_id_card.png")
		else:
			_show_toast("Card exported successfully.")
	else:
		_show_toast("Export completed.")

func _show_toast(msg: String) -> void:
	toast_label.text = msg
	toast_label.modulate.a = 1.0
	var tween = create_tween()
	tween.tween_interval(2.5)
	tween.tween_property(toast_label, "modulate:a", 0.0, 0.8)

func _setup_styling() -> void:
	toast_label.modulate.a = 0.0
	toast_label.add_theme_color_override("font_color", Color(0.25, 0.50, 0.35))
	
	var sb_enter = StyleBoxFlat.new()
	sb_enter.bg_color = Color(0.42, 0.10, 0.08, 1.0)
	sb_enter.set_corner_radius_all(4)
	sb_enter.set_border_width_all(2)
	sb_enter.border_color = Color(0.82, 0.66, 0.28, 1)
	sb_enter.content_margin_left = 22
	sb_enter.content_margin_right = 22
	sb_enter.content_margin_top = 11
	sb_enter.content_margin_bottom = 11
	btn_enter.add_theme_stylebox_override("normal", sb_enter)
	btn_enter.add_theme_stylebox_override("hover", sb_enter)
	btn_enter.add_theme_stylebox_override("pressed", sb_enter)
	btn_enter.add_theme_color_override("font_color", Color(0.96, 0.88, 0.58))
	btn_enter.add_theme_color_override("font_hover_color", Color(1.0, 0.94, 0.70))
	btn_enter.add_theme_color_override("font_pressed_color", Color(0.96, 0.88, 0.58))
	
	var sb_back = StyleBoxFlat.new()
	sb_back.bg_color = Color(0.90, 0.80, 0.58, 0.55)
	sb_back.set_border_width_all(1)
	sb_back.border_color = Color(0.42, 0.26, 0.10, 0.75)
	sb_back.set_corner_radius_all(4)
	sb_back.content_margin_left = 18
	sb_back.content_margin_right = 18
	sb_back.content_margin_top = 11
	sb_back.content_margin_bottom = 11
	btn_back.add_theme_stylebox_override("normal", sb_back)
	btn_back.add_theme_stylebox_override("hover", sb_back)
	btn_back.add_theme_stylebox_override("pressed", sb_back)
	btn_back.add_theme_color_override("font_color", Color(0.28, 0.14, 0.06))
	btn_back.add_theme_color_override("font_hover_color", Color(0.18, 0.08, 0.03))
	btn_back.add_theme_color_override("font_pressed_color", Color(0.18, 0.08, 0.03))
	
	var sb_dl = sb_back.duplicate() as StyleBoxFlat
	btn_download.add_theme_stylebox_override("normal", sb_dl)
	btn_download.add_theme_stylebox_override("hover", sb_dl)
	btn_download.add_theme_stylebox_override("pressed", sb_dl)
	btn_download.add_theme_color_override("font_color", Color(0.28, 0.14, 0.06))
	btn_download.add_theme_color_override("font_hover_color", Color(0.18, 0.08, 0.03))
	btn_download.add_theme_color_override("font_pressed_color", Color(0.18, 0.08, 0.03))
	
	var sb_dob = StyleBoxFlat.new()
	sb_dob.bg_color = Color(0.96, 0.90, 0.72, 0.28)
	sb_dob.set_corner_radius_all(2)
	sb_dob.border_width_bottom = 2
	sb_dob.border_color = Color(0.42, 0.26, 0.10, 0.75)
	sb_dob.content_margin_left = 10
	sb_dob.content_margin_right = 10
	sb_dob.content_margin_top = 7
	sb_dob.content_margin_bottom = 7
	btn_dob.add_theme_stylebox_override("normal", sb_dob)
	btn_dob.add_theme_stylebox_override("hover", sb_dob)
	btn_dob.add_theme_stylebox_override("pressed", sb_dob)
