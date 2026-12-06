extends Control

## Displays the illustrated house card with live student fields and button hit areas.

signal edit_character_requested
signal enter_hogwarts_requested

const SoundFX := preload("res://scripts/audio/sound_fx.gd")
const ART_SIZE := Vector2(1536.0, 1024.0)
const STUDENT_NAME_SIZE := 132
const HOUSE_ART := {
	"Gryffindor": preload("res://assets/textures/wizard_id/gryffindor.png"),
	"Slytherin": preload("res://assets/textures/wizard_id/slytherin.png"),
	"Ravenclaw": preload("res://assets/textures/wizard_id/ravenclaw.png"),
	"Hufflepuff": preload("res://assets/textures/wizard_id/hufflepuff.png"),
}

@export var embedded_mode := false

@onready var card: Control = $Card
@onready var artwork: TextureRect = %Artwork
@onready var registry_labels: Control = %RegistryLabels
@onready var line_name: LineEdit = %LineName
@onready var line_roll: LineEdit = %LineRoll
@onready var btn_dob: Button = %BtnDob
@onready var lbl_issued: Label = %LblIssued
@onready var lbl_expiry: Label = %LblExpiry
@onready var date_picker: DatePickerPopup = %DatePickerPopup
@onready var house_grid: GridContainer = %HouseGrid
@onready var btn_back: Button = %BtnBack
@onready var btn_enter: Button = %BtnEnter
@onready var btn_download: Button = %BtnDownload
@onready var toast_label: Label = %ToastLabel

var selected_house := "Gryffindor"
var current_dob_value := ""
var house_locked := false
var _exporting := false
var _toast_tween: Tween


func _ready() -> void:
	var data = CustomizationManager.current_data
	line_name.text = data.student_name
	line_roll.text = data.roll_number
	lbl_expiry.text = data.expiry_date
	_refresh_issue_date()
	_on_date_display_changed(data.date_of_birth)
	if HOUSE_ART.has(data.house):
		selected_house = data.house

	for house_button in house_grid.get_children():
		house_button.pressed.connect(_select_house.bind(house_button.text))
	btn_dob.pressed.connect(_open_date_picker)
	date_picker.date_selected.connect(_on_date_picked)
	date_picker.closed.connect(btn_dob.grab_focus)
	$IssueDateTimer.timeout.connect(_refresh_issue_date)
	btn_back.pressed.connect(_on_back_pressed)
	btn_enter.pressed.connect(_on_enter_pressed)
	btn_download.pressed.connect(_on_download_pressed)
	line_name.text_changed.connect(_on_name_changed)
	line_roll.text_changed.connect(_save_fields_to_manager)
	resized.connect(_fit_card_to_screen)
	house_grid.minimum_size_changed.connect(_fit_card_to_screen)

	var accepted_house := GameManager.get_accepted_house_name()
	if accepted_house.is_empty():
		_show_house_art()
	else:
		lock_house(accepted_house)
	_fit_card_to_screen()


func _input(event: InputEvent) -> void:
	if date_picker.visible and event.is_action_pressed("pause"):
		date_picker.hide_calendar()
		get_viewport().set_input_as_handled()


func lock_house(house_name: String) -> void:
	if not HOUSE_ART.has(house_name):
		return
	house_locked = true
	selected_house = house_name
	CustomizationManager.current_data.house = house_name
	house_grid.hide()
	_show_house_art()
	_fit_card_to_screen()


func _select_house(house_name: String) -> void:
	if house_locked:
		return
	SoundFX.play_ui(self, &"stamp_seal", -6.0)
	selected_house = house_name
	_save_fields_to_manager()
	_show_house_art()


func _show_house_art() -> void:
	artwork.texture = HOUSE_ART[selected_house]
	var hufflepuff := selected_house == "Hufflepuff"
	registry_labels.visible = not hufflepuff
	_place(line_name, Rect2(478, 324, 620, 124) if hufflepuff else Rect2(490, 325, 660, 115))
	_place(line_roll, Rect2(471, 497, 319, 53) if hufflepuff else Rect2(498, 481, 312, 53))
	_place(btn_dob, Rect2(843, 497, 285, 53) if hufflepuff else Rect2(845, 481, 303, 53))
	_place(lbl_issued, Rect2(471, 577, 319, 55) if hufflepuff else Rect2(498, 565, 312, 53))
	_place(lbl_expiry, Rect2(843, 577, 285, 55) if hufflepuff else Rect2(845, 565, 303, 53))
	_place(btn_back, Rect2(102, 864, 332, 67) if hufflepuff else Rect2(75, 846, 316, 68))
	_place(btn_download, Rect2(788, 865, 268, 67) if hufflepuff else Rect2(838, 846, 268, 68))
	_place(btn_enter, Rect2(1084, 855, 349, 77) if hufflepuff else Rect2(1121, 844, 341, 73))
	_fit_student_name()


func _place(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size


func _fit_card_to_screen() -> void:
	var footer_height := 10.0 if house_locked else house_grid.get_combined_minimum_size().y + 15.0
	var available := Vector2(maxf(size.x - 44.0, 1.0), maxf(size.y - footer_height - 40.0, 1.0))
	var fit := minf(available.x / ART_SIZE.x, available.y / ART_SIZE.y)
	var display_size := ART_SIZE * fit
	card.scale = Vector2(fit, fit)
	card.position = ((size - Vector2(0, footer_height) - display_size) * 0.5).round()
	house_grid.size = house_grid.get_combined_minimum_size()
	house_grid.position = Vector2((size.x - house_grid.size.x) * 0.5, card.position.y + display_size.y + 8.0)
	toast_label.position = Vector2(card.position.x, maxf(0, card.position.y - 27.0))
	toast_label.size.x = display_size.x


func _on_name_changed(_text: String) -> void:
	_fit_student_name()
	_save_fields_to_manager()


func _fit_student_name() -> void:
	var font := line_name.get_theme_font("font")
	var inscription := line_name.placeholder_text if line_name.text.is_empty() else line_name.text
	var ink_width := font.get_string_size(inscription, HORIZONTAL_ALIGNMENT_LEFT, -1, STUDENT_NAME_SIZE).x
	var fit := clampi(floori(STUDENT_NAME_SIZE * (line_name.size.x - 24.0) / maxf(ink_width, 1.0)), 30, STUDENT_NAME_SIZE)
	line_name.add_theme_font_size_override("font_size", fit)


func _open_date_picker() -> void:
	SoundFX.play_ui(self, &"ui_click", -8.0)
	date_picker.open_calendar(current_dob_value)


func _on_date_picked(formatted_date: String) -> void:
	_on_date_display_changed(formatted_date)
	_save_fields_to_manager()


func _on_date_display_changed(formatted_date: String) -> void:
	current_dob_value = formatted_date
	btn_dob.text = "Select a date" if current_dob_value.is_empty() else current_dob_value


func _refresh_issue_date() -> void:
	var today := Time.get_date_dict_from_system()
	var issued := "%02d / %02d / %04d" % [today.day, today.month, today.year]
	lbl_issued.text = issued
	var data = CustomizationManager.current_data
	if data.issued_date != issued:
		data.issued_date = issued
		CustomizationManager.customization_changed.emit(data)


func _save_fields_to_manager(_unused: String = "") -> void:
	_refresh_issue_date()
	CustomizationManager.update_student_info(
		line_name.text.strip_edges(),
		line_roll.text.strip_edges(),
		current_dob_value,
		selected_house,
		"Vitamin-C"
	)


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
	if _exporting:
		return
	_exporting = true
	SoundFX.play_ui(self, &"stamp_seal", -6.0)
	_save_fields_to_manager()
	CustomizationManager.save_current_character()

	var focus := get_viewport().gui_get_focus_owner()
	if focus and card.is_ancestor_of(focus):
		focus.release_focus()
	$Card/Actions.hide()
	await RenderingServer.frame_post_draw
	$Card/Actions.show()

	var viewport := get_viewport()
	var image := viewport.get_texture().get_image()
	var success := false
	if image and not image.is_empty():
		var screen_scale := Vector2(image.get_size()) / viewport.get_visible_rect().size
		var logical_rect := card.get_global_rect()
		var pixels := Rect2i(Rect2(logical_rect.position * screen_scale, logical_rect.size * screen_scale))
		var crop := pixels.intersection(Rect2i(Vector2i.ZERO, image.get_size()))
		if crop.has_area():
			var card_image := image.get_region(crop)
			var save_path := "user://hogwarts_id_card.png"
			success = card_image.save_png(save_path) == OK
			if success and OS.has_feature("web"):
				JavaScriptBridge.download_buffer(card_image.save_png_to_buffer(), "hogwarts_id_card.png", "image/png")
	_exporting = false
	_show_toast("ID card saved." if success else "Could not save the ID card.")


func _show_toast(message: String) -> void:
	if _toast_tween:
		_toast_tween.kill()
	toast_label.text = message
	toast_label.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.5)
	_toast_tween.tween_property(toast_label, "modulate:a", 0.0, 0.8)
