extends Control

## Displays and emails the personalized house card.

signal edit_character_requested
signal enter_hogwarts_requested

const SoundFX := preload("res://scripts/audio/sound_fx.gd")
const StorybookPortrait := preload("res://scripts/ui/storybook_portrait.gd")
const ART_SIZE := Vector2(1536.0, 1024.0)
const STUDENT_NAME_SIZE := 132
const DELIVERY_SETTING := "certificate_mailer/endpoint"
const DELIVERY_MESSAGE := "Check your email inbox. Your certificate is delivered"
const APPS_SCRIPT_RESPONSE_ORIGIN := "https://script.googleusercontent.com/"
const HOUSE_ART := {
	"Gryffindor": preload("res://assets/textures/wizard_id/gryffindor.png"),
	"Slytherin": preload("res://assets/textures/wizard_id/slytherin.png"),
	"Ravenclaw": preload("res://assets/textures/wizard_id/ravenclaw.png"),
	"Hufflepuff": preload("res://assets/textures/wizard_id/hufflepuff.png"),
}
# The artwork contains a baked avatar. The polygons trace the inner edges
# of its frames so the live portrait can cover it without hiding the crests.
const PORTRAIT_ORIGIN := Vector2(88, 325)
const PORTRAIT_OUTLINES := {
	"Gryffindor": [
		Vector2(107, 429), Vector2(116, 399), Vector2(136, 372), Vector2(153, 358),
		Vector2(188, 343), Vector2(217, 358), Vector2(260, 378), Vector2(306, 352),
		Vector2(337, 334), Vector2(373, 355), Vector2(398, 390), Vector2(411, 429),
		Vector2(416, 645), Vector2(412, 688), Vector2(401, 711), Vector2(382, 734),
		Vector2(352, 750), Vector2(297, 758), Vector2(263, 729), Vector2(236, 757),
		Vector2(181, 754), Vector2(145, 744), Vector2(118, 722), Vector2(109, 694),
	],
	"Hufflepuff": [
		Vector2(106, 403), Vector2(112, 376), Vector2(134, 354), Vector2(158, 341),
		Vector2(195, 332), Vector2(232, 329), Vector2(247, 339), Vector2(269, 329), Vector2(317, 336),
		Vector2(366, 354), Vector2(390, 379), Vector2(393, 408), Vector2(393, 715),
		Vector2(389, 735), Vector2(376, 738), Vector2(322, 738), Vector2(304, 735), Vector2(302, 706),
		Vector2(280, 706), Vector2(245, 694), Vector2(217, 706), Vector2(191, 706),
		Vector2(190, 738), Vector2(117, 738), Vector2(103, 729), Vector2(101, 717),
	],
	"Ravenclaw": [
		Vector2(111, 438), Vector2(121, 403), Vector2(146, 369), Vector2(169, 351),
		Vector2(205, 333), Vector2(232, 354), Vector2(265, 375), Vector2(311, 346),
		Vector2(341, 334), Vector2(374, 358), Vector2(401, 393), Vector2(415, 435),
		Vector2(416, 661), Vector2(412, 689), Vector2(403, 705), Vector2(382, 729),
		Vector2(348, 750), Vector2(294, 756), Vector2(264, 729), Vector2(234, 756),
		Vector2(180, 754), Vector2(142, 743), Vector2(117, 724), Vector2(111, 679),
	],
	"Slytherin": [
		Vector2(107, 445), Vector2(114, 412), Vector2(127, 379), Vector2(148, 361),
		Vector2(176, 342), Vector2(208, 325), Vector2(233, 348), Vector2(269, 372),
		Vector2(297, 349), Vector2(334, 327), Vector2(366, 337), Vector2(386, 354),
		Vector2(403, 388), Vector2(411, 453), Vector2(413, 595), Vector2(408, 633),
		Vector2(413, 699), Vector2(405, 732), Vector2(390, 747), Vector2(371, 754),
		Vector2(293, 756), Vector2(265, 747), Vector2(239, 756), Vector2(198, 755),
		Vector2(158, 758), Vector2(126, 755), Vector2(111, 742), Vector2(109, 706),
	],
}
const PORTRAIT_COLORS := {
	"Gryffindor": Color("#651b25"),
	"Hufflepuff": Color("#64421e"),
	"Ravenclaw": Color("#192e53"),
	"Slytherin": Color("#163e34"),
}

@export var embedded_mode := false

@onready var card: Control = $Card
@onready var artwork: TextureRect = %Artwork
@onready var portrait: Polygon2D = %Portrait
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
@onready var btn_results: Button = %BtnResults
@onready var btn_save: Button = %BtnSave
@onready var certificate_title: Label = %CertificateTitle
@onready var email_popup: Control = %EmailPopup
@onready var email_address: LineEdit = %EmailAddress
@onready var email_title: Label = %EmailTitle
@onready var email_message: Label = %EmailMessage
@onready var btn_cancel_email: Button = %BtnCancelEmail
@onready var btn_send_email: Button = %BtnSendEmail
@onready var mail_request: HTTPRequest = %MailRequest

var portrait_art := StorybookPortrait.new()
var selected_house := "Gryffindor"
var current_dob_value := ""
var house_locked := false
var _sending := false
var _certificate_sent := false
var _reading_mail_result := false
var _email_pattern := RegEx.create_from_string(
	"(?i)^[a-z0-9.!#$%&'*+/=?^_`{|}~-]+@[a-z0-9-]+(?:\\.[a-z0-9-]+)+$"
)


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
	$Card/Actions/PortraitEdit.pressed.connect(_on_back_pressed)
	btn_enter.pressed.connect(_on_enter_pressed)
	if embedded_mode:
		btn_enter.text = "Finish"
		btn_results.show()
		btn_results.pressed.connect(_leave_namecard)
	btn_save.pressed.connect(_open_email_popup)
	btn_cancel_email.pressed.connect(_close_email_popup)
	btn_send_email.pressed.connect(_send_certificate)
	email_address.text_submitted.connect(func(_email: String) -> void: _send_certificate())
	mail_request.request_completed.connect(_on_mail_completed)
	line_name.text_changed.connect(_on_name_changed)
	line_roll.text_changed.connect(_save_fields_to_manager)
	resized.connect(_fit_card_to_screen)
	house_grid.minimum_size_changed.connect(_fit_card_to_screen)
	CustomizationManager.customization_changed.connect(_refresh_portrait)

	var accepted_house := GameManager.get_accepted_house_name()
	if accepted_house.is_empty():
		_show_house_art()
	else:
		lock_house(accepted_house)
	_fit_card_to_screen()


func _input(event: InputEvent) -> void:
	if email_popup.visible and event.is_action_pressed("pause"):
		_close_email_popup()
		get_viewport().set_input_as_handled()
		return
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
	portrait.position = PORTRAIT_ORIGIN
	var outline := PackedVector2Array()
	for point: Vector2 in PORTRAIT_OUTLINES[selected_house]:
		outline.append(point - PORTRAIT_ORIGIN)
	portrait.polygon = outline
	# Center the bust horizontally and align its lower edge with the opening.
	var bounds := Rect2(outline[0], Vector2.ZERO)
	for point in outline:
		bounds = bounds.expand(point)
	var source_size := Vector2(StorybookPortrait.SIZE)
	var draw_size := source_size * (bounds.size.x * 1.10 / source_size.x)
	var draw_origin := Vector2(bounds.get_center().x - draw_size.x / 2.0, bounds.end.y - draw_size.y)
	var uv := PackedVector2Array()
	for point in outline:
		uv.append((point - draw_origin) * source_size / draw_size)
	portrait.uv = uv
	(portrait.material as ShaderMaterial).set_shader_parameter(&"cloth_color", PORTRAIT_COLORS[selected_house])
	_refresh_portrait(CustomizationManager.current_data)
	var hufflepuff := selected_house == "Hufflepuff"
	registry_labels.visible = not hufflepuff
	_place(line_name, Rect2(478, 324, 620, 124) if hufflepuff else Rect2(490, 325, 660, 115))
	_place(line_roll, Rect2(471, 497, 319, 53) if hufflepuff else Rect2(498, 481, 312, 53))
	_place(btn_dob, Rect2(843, 497, 285, 53) if hufflepuff else Rect2(845, 481, 303, 53))
	_place(lbl_issued, Rect2(471, 577, 319, 55) if hufflepuff else Rect2(498, 565, 312, 53))
	_place(lbl_expiry, Rect2(843, 577, 285, 55) if hufflepuff else Rect2(845, 565, 303, 53))
	_place($Card/Actions/PortraitEdit, Rect2(117, 368, 274, 367))
	var footer_y := 861.0 if hufflepuff else 840.0
	_place(btn_back, Rect2(94, footer_y, 320, 62))
	_place(btn_save, Rect2(608, footer_y, 320, 62))
	_place(btn_results, Rect2(1095, footer_y, 320, 62))
	var certificate_y := footer_y - 16.0 if selected_house == "Gryffindor" else footer_y
	_place(certificate_title, Rect2(76, certificate_y, 1384, 62))
	_fit_student_name()


func _refresh_portrait(data: CharacterCustomizationData) -> void:
	portrait.texture = portrait_art.compose(data)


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
	if not _certificate_sent:
		return
	_leave_namecard()


func _leave_namecard() -> void:
	SoundFX.play_ui(self, &"ui_confirm", -6.5)
	_save_fields_to_manager()
	CustomizationManager.save_current_character()
	if embedded_mode:
		enter_hogwarts_requested.emit()
	else:
		CustomizationManager.transition_to_game()


func _open_email_popup() -> void:
	SoundFX.play_ui(self, &"stamp_seal", -6.0)
	if date_picker.visible:
		date_picker.hide_calendar()
	card.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	house_grid.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	email_popup.show()
	if _certificate_sent:
		btn_enter.grab_focus()
		return
	email_message.text = "Enter your email address to receive your certificate."
	email_address.grab_focus()


func _close_email_popup() -> void:
	if _sending or _certificate_sent:
		return
	email_popup.hide()
	card.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	house_grid.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	btn_save.grab_focus()


func _send_certificate() -> void:
	if _sending or _certificate_sent or not email_popup.visible:
		return
	var recipient := email_address.text.strip_edges()
	if _email_pattern.search(recipient) == null:
		email_message.text = "Enter a valid email address."
		email_address.grab_focus()
		return
	var endpoint := str(ProjectSettings.get_setting(DELIVERY_SETTING, "")).strip_edges()
	if endpoint.is_empty():
		email_message.text = "Certificate email is unavailable. Please contact the game organizer."
		return

	_save_fields_to_manager()
	CustomizationManager.save_current_character()
	_set_sending(true)
	email_message.text = "Sending your certificate…"
	email_popup.hide()
	_show_certificate_footer(true)
	await RenderingServer.frame_post_draw
	var png := _capture_card_png()
	_show_certificate_footer(false)
	email_popup.show()
	if png.is_empty():
		_show_mail_error("Could not prepare your certificate. Please try again.")
		return
	var payload := JSON.stringify({"email": recipient, "card_png": Marshalls.raw_to_base64(png)})
	var error := mail_request.request(endpoint, ["Content-Type: text/plain;charset=UTF-8"], HTTPClient.METHOD_POST, payload)
	if error != OK:
		_show_mail_error("Could not connect to the certificate mailer. Please try again.")


func _show_certificate_footer(show_certificate: bool) -> void:
	$Card/Actions.visible = not show_certificate
	certificate_title.visible = show_certificate


func _capture_card_png() -> PackedByteArray:
	var viewport := get_viewport()
	var image := viewport.get_texture().get_image()
	if image == null or image.is_empty():
		return PackedByteArray()
	var card_rect := card.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, card.size)
	var screen_scale := Vector2(image.get_size()) / viewport.get_visible_rect().size
	var origin := (card_rect.position * screen_scale).round()
	var end := (card_rect.end * screen_scale).round()
	var pixels := Rect2i(Rect2(origin, end - origin))
	var crop := pixels.intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	if not crop.has_area():
		return PackedByteArray()
	var card_image := image.get_region(crop)
	if card_image.get_width() > int(ART_SIZE.x):
		var height := roundi(card_image.get_height() * ART_SIZE.x / card_image.get_width())
		card_image.resize(int(ART_SIZE.x), height, Image.INTERPOLATE_LANCZOS)
	return card_image.save_png_to_buffer()


func _set_sending(sending: bool) -> void:
	_sending = sending
	_reading_mail_result = false
	email_address.editable = not sending
	btn_send_email.disabled = sending
	btn_cancel_email.disabled = sending


func _show_mail_error(message: String) -> void:
	_set_sending(false)
	email_message.text = message
	email_address.grab_focus()


func _on_mail_completed(result: int, code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	if not _sending:
		return
	# Apps Script serves the result at a one-time URL. Fetch it without the POST body.
	if result == HTTPRequest.RESULT_REDIRECT_LIMIT_REACHED and code == 302 and not _reading_mail_result:
		for header in headers:
			if not header.to_lower().begins_with("location:"):
				continue
			var location := header.substr("location:".length()).strip_edges()
			if location.begins_with(APPS_SCRIPT_RESPONSE_ORIGIN) and mail_request.request(location) == OK:
				_reading_mail_result = true
				return
			break
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_show_mail_error("Could not reach the certificate mailer. Please try again.")
		return
	var response: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not response is Dictionary or response.get("ok") != true:
		_show_mail_error("Could not confirm that your certificate was sent. Check your email or try again.")
		return
	_set_sending(false)
	_certificate_sent = true
	email_address.clear()
	email_address.hide()
	btn_send_email.hide()
	btn_cancel_email.hide()
	email_title.text = "Check your email inbox."
	email_message.text = DELIVERY_MESSAGE.trim_prefix("Check your email inbox. ")
	btn_enter.show()
	btn_enter.grab_focus()
	SoundFX.play_ui(self, &"ui_confirm", -6.5)
