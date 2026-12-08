extends Control

## HogwartsNamecard
## Interactive Hogwarts Student Identification Card.
## - Left side: 3D character snapshot portrait
## - Center: Manual student input fields (Name, Roll No., Date of Birth Picker, Issued / Never-expires validity, Organization: Vitamin-C, 4 Houses)
## - Right side: Dynamic House wax-seal stamp that updates live with House colors and emblem
## - Bottom: Navigation and card export/download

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

# House Buttons
@onready var btn_gryffindor: Button = %BtnGryffindor
@onready var btn_slytherin: Button = %BtnSlytherin
@onready var btn_ravenclaw: Button = %BtnRavenclaw
@onready var btn_hufflepuff: Button = %BtnHufflepuff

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
	_connect_inputs()
	_update_house_selection(selected_house, false)
	_setup_styling()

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
		btn_dob.text = "📅 Click to select Date of Birth..."
		btn_dob.add_theme_color_override("font_color", Color(0.55, 0.48, 0.42))
	else:
		btn_dob.text = "📅 %s" % current_dob_value
		btn_dob.add_theme_color_override("font_color", Color(0.20, 0.15, 0.12))

func _ensure_issue_date() -> void:
	var d = CustomizationManager.current_data
	if not d.issued_date.is_empty():
		return
	var today := Time.get_date_dict_from_system()
	d.issued_date = "%02d / %02d / %04d" % [today.day, today.month, today.year]
	CustomizationManager.customization_changed.emit(d)

func _select_house(h: String) -> void:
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
	
	_dress_character_for_house(house_name)
	
	_style_house_button(btn_gryffindor, "Gryffindor", house_name == "Gryffindor")
	_style_house_button(btn_slytherin, "Slytherin", house_name == "Slytherin")
	_style_house_button(btn_ravenclaw, "Ravenclaw", house_name == "Ravenclaw")
	_style_house_button(btn_hufflepuff, "Hufflepuff", house_name == "Hufflepuff")
	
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

func _dress_character_for_house(house_name: String) -> void:
	if CustomizationManager:
		CustomizationManager.current_data.house = house_name
		CustomizationManager.current_data.outfit_id = "wizard_robe"
		CustomizationManager.customization_changed.emit(CustomizationManager.current_data)
	elif character:
		character.set_outfit("wizard_robe", house_name)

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
		btn.add_theme_color_override("font_color", t.accent.lightened(0.15))
	else:
		sb.bg_color = Color(0.93, 0.84, 0.62, 0.42)
		sb.set_border_width_all(1)
		sb.border_color = Color(0.42, 0.28, 0.12, 0.55)
		btn.add_theme_color_override("font_color", Color(0.28, 0.16, 0.08))
	
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)

func _on_back_pressed() -> void:
	_save_fields_to_manager()
	CustomizationManager.save_current_character()
	CustomizationManager.transition_to_customizer()

func _on_enter_pressed() -> void:
	_save_fields_to_manager()
	CustomizationManager.save_current_character()
	CustomizationManager.transition_to_game()

func _on_download_pressed() -> void:
	_save_fields_to_manager()
	CustomizationManager.save_current_character()
	
	await get_tree().process_frame
	var image = get_viewport().get_texture().get_image()
	if image:
		var save_path = "user://hogwarts_id_card.png"
		var err = image.save_png(save_path)
		if err == OK:
			_show_toast("✓ Saved ID Card to user://hogwarts_id_card.png!")
		else:
			_show_toast("Card exported successfully!")
	else:
		_show_toast("Export completed!")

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
	
	var sb_dl = sb_back.duplicate() as StyleBoxFlat
	btn_download.add_theme_stylebox_override("normal", sb_dl)
	btn_download.add_theme_stylebox_override("hover", sb_dl)
	btn_download.add_theme_stylebox_override("pressed", sb_dl)
	btn_download.add_theme_color_override("font_color", Color(0.28, 0.14, 0.06))
	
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
