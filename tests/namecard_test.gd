extends Node

func _ready() -> void:
	await get_tree().process_frame
	print("==================================================")
	print("Running character customizer and namecard tests")
	print("==================================================")
	
	# 1. Autoload verification
	assert(CustomizationManager != null, "CustomizationManager should exist")
	CustomizationManager.current_data = CharacterCustomizationData.new()
	print("[PASS] CustomizationManager autoload is active")
	
	# 2. Database verification
	assert(CustomizationManager.skin_colors.size() > 0, "Skin colors must be populated")
	assert(CustomizationManager.eye_colors.size() > 0, "Eye colors must be populated")
	assert(CustomizationManager.hair_colors.size() > 0, "Hair colors must be populated")
	var dark_green_found := false
	var dark_purple_found := false
	var dark_pink_found := false
	var dark_wine_found := false
	for swatch in CustomizationManager.hair_colors:
		if swatch.name == "Dark Green" and swatch.color.g < 0.35:
			dark_green_found = true
		if swatch.name == "Dark Purple" and swatch.color.r < 0.35 and swatch.color.b < 0.45:
			dark_purple_found = true
		if swatch.name == "Dark Pink" and swatch.color.r < 0.60 and swatch.color.b > swatch.color.g:
			dark_pink_found = true
		if swatch.name == "Dark Wine" and swatch.color.r < 0.40 and swatch.color.g < 0.15 and swatch.color.b < 0.25:
			dark_wine_found = true
	assert(dark_green_found, "Dark Green hair swatch must be present and dark")
	assert(dark_purple_found, "Dark Purple hair swatch must be present and dark")
	assert(dark_pink_found, "Dark Pink hair swatch must be present and dark")
	assert(dark_wine_found, "Dark Wine hair swatch must be present and dark")
	var defaults := CharacterCustomizationData.new()
	assert(defaults.hair_style_id == "none" and defaults.glasses_id == "none", "A new avatar starts bare")
	var legacy := CharacterCustomizationData.new()
	legacy.from_dict({"face_preset_id": "playful", "hair_style_id": "hair_boy_short_crop", "glasses_id": "glasses_round_potter"})
	assert(legacy.eye_type_id == "wink" and legacy.mouth_type_id == "smirk", "Legacy expressions retain recognizable features")
	assert(legacy.hair_style_id == "hair_boy_short_crop" and legacy.glasses_id == "glasses_round_potter")
	assert(CustomizationManager.hair_styles.size() > 11 and CustomizationManager.glasses_styles.size() > 7)
	for category in ["Boy", "Girl"]:
		var styles := CustomizationManager.hair_styles.filter(func(style): return style.category == category)
		assert(styles.size() > 5, "Both hairstyle sets have expanded")

	# 3–5. Every advertised style is backed by a 2D file.
	var portrait_assets := "res://assets/textures/storybook_2d/"
	for style in CustomizationManager.hair_styles:
		if style.id != "none":
			assert(ResourceLoader.exists(portrait_assets + "hair/" + style.id + ".png"))
	for style in CustomizationManager.glasses_styles:
		if style.id != "none":
			assert(ResourceLoader.exists(portrait_assets + "glasses/" + style.id + ".png"))
	print("[PASS] 2D hairstyle and glasses PNGs are available")

	for retired: String in ["glasses_classic_square", "glasses_oversized_cozy", "glasses_tinted_shades"]:
		var retired_save := CharacterCustomizationData.new()
		retired_save.from_dict({"glasses_id": retired})
		assert(retired_save.glasses_id == "none", "Removed eyewear falls back to No Glasses in old saves")
		assert(CustomizationManager.get_glasses_by_id(retired).is_empty())

	var retired_headband := CharacterCustomizationData.new()
	retired_headband.from_dict({"hair_accessory_id": "headband"})
	assert(retired_headband.hair_accessory_id == "none")
	assert(not CustomizationManager.HAIR_ACCESSORIES.has("headband"))


	var image_groups := {
		"eyes": CustomizationManager.EYE_TYPES,
		"brows": CustomizationManager.EYEBROW_TYPES,
		"mouth": CustomizationManager.MOUTH_TYPES,
		"clip": CustomizationManager.HAIR_ACCESSORIES,
		"sticker": CustomizationManager.FACE_STICKERS,
		"wand": CustomizationManager.WANDS,
	}
	for group: String in image_groups:
		for option: String in image_groups[group]:
			if option != "none":
				var path := portrait_assets + group + "/" + option + ".png"
				assert(ResourceLoader.exists(path), "Missing choice image: " + path)
				if group == "wand":
					var wand := load(path) as Texture2D
					assert(wand.get_image().get_used_rect().size.y >= 570, "Full-height wand: " + option)

	# 7. Student data, DatePicker, House, Vitamin-C
	CustomizationManager.update_student_info("Luna Lovegood", "HOG-0077", "13 / 02 / 1981", "Ravenclaw", "Vitamin-C")
	var saved = CustomizationManager.save_current_character()
	assert(saved, "Save to user:// must succeed")
	assert(FileAccess.file_exists("user://character_data.json"), "user://character_data.json must exist")
	
	var loaded = CustomizationManager.load_saved_character()
	assert(loaded, "Load from user:// must succeed")
	assert(CustomizationManager.current_data.student_name == "Luna Lovegood", "Student name persisted")
	assert(CustomizationManager.current_data.organization == "Vitamin-C", "Organization Vitamin-C persisted")
	assert(CustomizationManager.current_data.date_of_birth == "13 / 02 / 1981", "DOB persisted")
	print("[PASS] Student identity (Name, Roll, DOB, House, Org: Vitamin-C) verified and persisted")
	
	# 8. Test Hogwarts Namecard scene & Date Picker
	CustomizationManager.current_data.issued_date = "01 / 01 / 2000"
	var namecard_scene = load("res://scenes/ui/hogwarts_namecard.tscn")
	var namecard = namecard_scene.instantiate()
	add_child(namecard)
	
	var date_picker = namecard.date_picker
	assert(date_picker != null, "DatePickerPopup must exist on namecard")
	date_picker.open_calendar("13 / 02 / 1981")
	assert(date_picker.current_year == 1981, "Date picker parses year correctly")
	assert(date_picker.current_month == 2, "Date picker parses month correctly")
	assert(date_picker.day_select.get_item_index(29) == -1, "February 1981 must stop at 28 days")
	date_picker.hide_calendar()
	date_picker.open_calendar()
	assert(date_picker.month_select.disabled and date_picker.day_select.disabled, "A blank birthday starts with year selection")
	assert(date_picker.btn_apply.disabled, "A partial birthday cannot be applied")
	date_picker.year_select.item_selected.emit(date_picker.year_select.get_item_index(2000))
	assert(not date_picker.month_select.disabled and date_picker.day_select.disabled, "Selecting a year enables month selection")
	date_picker.month_select.item_selected.emit(date_picker.month_select.get_item_index(2))
	assert(not date_picker.day_select.disabled, "Selecting a month enables day selection")
	assert(date_picker.day_select.get_item_index(29) > 0, "February 2000 must include leap day")
	date_picker.day_select.item_selected.emit(date_picker.day_select.get_item_index(29))
	date_picker.btn_apply.pressed.emit()
	assert(namecard.btn_dob.text == "29 / 02 / 2000", "Applying the date updates the ID card")
	assert(CustomizationManager.current_data.date_of_birth == "29 / 02 / 2000", "The completed birthday is saved to the profile")
	var today := Time.get_date_dict_from_system()
	var local_date := "%02d / %02d / %04d" % [today.day, today.month, today.year]
	assert(namecard.lbl_issued.text == local_date, "Today's local date must replace an old issued date")
	assert(namecard.lbl_expiry.text == "NEVER", "Expiry must default to NEVER")
	CustomizationManager.save_current_character()
	CustomizationManager.load_saved_character()
	assert(CustomizationManager.current_data.issued_date == namecard.lbl_issued.text, "Issued date persisted")
	assert(CustomizationManager.current_data.expiry_date == "NEVER", "NEVER expiry persisted")
	print("[PASS] Sequential birthday selection, leap dates and local issue date verified")
	
	# 9. Test startup PlayerEntry auto-fill, single house crest lock, and embedded transitions
	var entry_scene = load("res://scenes/ui/player_entry.tscn")
	var entry = entry_scene.instantiate()
	add_child(entry)
	entry.line_name.text = "   "
	assert(not entry.submit_name() and not entry.validation_label.text.is_empty(), "Empty player name must be rejected")
	entry.line_name.text = "Harry Potter"
	assert(entry.submit_name(), "Valid player name must succeed")
	assert(CustomizationManager.current_data.student_name == "Harry Potter", "PlayerEntry must store player name")

	entry.line_name.text = ""
	entry.prepare_skip_mission()
	assert(CustomizationManager.current_data.student_name == "Test Wizard", "Skip Mission must fill default test name when empty")
	assert(GameManager.consume_pending_skip_mission(), "Skip Mission must queue pending_skip_mission")
	CustomizationManager.current_data.student_name = "Harry Potter"

	var auto_card = namecard_scene.instantiate()
	add_child(auto_card)
	assert(auto_card.line_name.text == "Harry Potter", "HogwartsNamecard must auto-fill the startup player name")

	auto_card.embedded_mode = true
	auto_card.lock_house("Slytherin")
	assert(auto_card.house_locked, "House must be locked after lock_house")
	assert(auto_card.selected_house == "Slytherin", "Locked house must match Sorting Hat result")
	assert(not auto_card.house_grid.visible, "Locked card must hide manual house selection")
	assert(auto_card.artwork.texture.resource_path.ends_with("/wizard_id/slytherin.png"), "Illustrated card must match the locked house")
	auto_card._select_house("Gryffindor")
	assert(auto_card.selected_house == "Slytherin", "Locked house must ignore manual changes")
	
	var customizer_scene = load("res://scenes/ui/customization_screen.tscn")
	var customizer = customizer_scene.instantiate()
	customizer.embedded_mode = true
	add_child(customizer)
	var tabs: Array[String] = []
	for tab: Button in customizer.tab_bar.get_children():
		tabs.append(tab.text)
	assert(tabs == ["Skin", "Face", "Hair", "Accessories"])
	customizer.btn_default.pressed.emit()
	assert(customizer.avatar_preview.texture is ImageTexture, "Kai uses a flat portrait")
	assert(customizer.avatar_preview.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	assert(customizer.avatar_preview.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	assert(customizer.find_children("*", "SubViewport", true, false).is_empty())
	assert(auto_card.find_children("*", "SubViewport", true, false).is_empty())
	assert(customizer.draft.hair_style_id == "none")
	assert(customizer.draft.glasses_id == "none")
	assert(customizer.draft.hair_accessory_id == "none")
	assert(customizer.draft.face_sticker_id == "none")
	assert(customizer.draft.wand_id == "none")
	assert(not customizer.options.has(&"nose_type_id"), "Nose controls are absent")
	assert(not customizer.draft.appearance_customized)
	assert(not CustomizationManager.current_data.appearance_customized)
	assert(customizer.portrait.composite_image.get_data() == auto_card.portrait_art.composite_image.get_data(),
		"The editor and certificate initially use the same default look")
	assert(customizer.draft.eye_type_id == "none" and customizer.draft.mouth_type_id == "none")
	assert(customizer.draft.eyebrow_type_id == "none")
	var no_brows: Image = customizer.portrait.composite_image
	customizer._select_option(&"eyebrow_type_id", "arched")
	assert(customizer.draft.eye_type_id == "none" and customizer.draft.mouth_type_id == "none")
	assert(customizer.portrait.composite_image.get_data() != no_brows.get_data())
	customizer._select_option(&"eyebrow_type_id", "none")
	assert(customizer.portrait.composite_image.get_data() == no_brows.get_data())
	customizer._select_option(&"skin_color", CustomizationManager.skin_colors[3].color)
	assert(customizer.draft.eye_type_id == "none" and customizer.draft.mouth_type_id == "none")
	var skin_only: Image = customizer.portrait.composite_image
	customizer._select_option(&"eye_color", CustomizationManager.eye_colors[9].color)
	assert(skin_only.get_data() == customizer.portrait.composite_image.get_data(),
		"An iris swatch does not add eyes to the blank face")
	customizer._select_option(&"mouth_type_id", "grin")
	assert(customizer.draft.eye_type_id == "none", "A mouth choice does not add eyes")
	var mouth_only: Image = customizer.portrait.composite_image
	var eyes_region := Rect2i(284, 472, 434, 131)
	assert(skin_only.get_region(eyes_region).get_data() == mouth_only.get_region(eyes_region).get_data())
	var nose_layer := load(portrait_assets + "nose/button.png") as Texture2D
	var mouth_layer := load(portrait_assets + "mouth/grin.png") as Texture2D
	for layer: Texture2D in [nose_layer, mouth_layer]:
		assert(layer != null)
		var feature := layer.get_image()
		assert(feature.get_pixel(0, 0).a == 0.0 and feature.get_used_rect().has_area(),
			"The nose and mouth are independent transparent layers")
	customizer._select_option(&"skin_color", CustomizationManager.skin_colors[11].color)
	var deeper: Image = customizer.portrait.composite_image
	for feature_point in [Vector2i(503, 622), Vector2i(503, 668)]:
		assert(deeper.get_pixelv(feature_point).get_luminance() < mouth_only.get_pixelv(feature_point).get_luminance(),
			"Skin tone also tints the nose and mouth")
	assert(customizer.draft.mouth_type_id == "grin" and customizer.draft.eye_type_id == "none")

	customizer.btn_default.pressed.emit()
	for shape: String in CustomizationManager.EYE_TYPES:
		customizer._select_option(&"eye_type_id", shape)
		assert(customizer.draft.mouth_type_id == "none", "Eyes do not add a mouth")
		if shape == "smiling_closed":
			var closed: Image = customizer.portrait.composite_image
			customizer._select_option(&"eye_color", CustomizationManager.eye_colors[8].color)
			assert(customizer.portrait.composite_image.get_data() == closed.get_data())
			customizer._select_option(&"eye_color", CustomizationManager.eye_colors[0].color)
		else:
			_assert_iris_only(customizer, shape)
	assert(customizer.portrait.composite_image.get_size() == Vector2i(1000, 1120))
	customizer._select_option(&"eye_type_id", "round")
	var warm: Image = customizer.portrait.composite_image
	customizer._select_option(&"skin_color", CustomizationManager.skin_colors[11].color)
	var dark: Image = customizer.portrait.composite_image
	var eyelid := Vector2i(390, 484)
	var sclera := Vector2i(350, 540)
	assert(dark.get_pixelv(eyelid).get_luminance() < warm.get_pixelv(eyelid).get_luminance() * .50,
		"The eyelid follows the dark skin tone")
	assert(dark.get_pixelv(sclera) == warm.get_pixelv(sclera), "The sclera keeps its original color")
	customizer.btn_default.pressed.emit()
	assert(CustomizationManager.current_data.hair_style_id == "none", "The preset stays in the preview until Done")
	for property in [&"skin_color", &"eye_type_id", &"eye_color", &"eyebrow_type_id", &"mouth_type_id",
			&"hair_style_id", &"glasses_id", &"hair_accessory_id", &"face_sticker_id", &"wand_id"]:
		if property == &"eye_type_id":
			assert(customizer.options[property].size() == 4)
		elif property == &"eyebrow_type_id":
			assert(customizer.options[property].size() == CustomizationManager.EYEBROW_TYPES.size())
		elif property == &"mouth_type_id":
			assert(customizer.options[property].size() == 5)
		else:
			assert(customizer.options[property].size() >= 6, "Each option group includes multiple choices")
		for option in customizer.options[property]:
			var button: Button = option[0]
			assert(button.text.is_empty() and not button.tooltip_text.is_empty(), "Option tiles use pictures or swatches with hover labels")
			if not button is ColorSwatchButton:
				assert(button.icon != null and not button.accessibility_name.is_empty(), "Every pictured option has an image and an accessible name")
	var original_portrait: PackedByteArray = customizer.portrait.composite_image.get_data()
	var original_card: PackedByteArray = auto_card.portrait_art.composite_image.get_data()
	var changes := {
		"skin_color": CustomizationManager.skin_colors[5].color,
		"eye_color": CustomizationManager.eye_colors[4].color,
		"eye_type_id": "wink", "mouth_type_id": "grin",
		"eyebrow_type_id": "bold",
		"hair_style_id": "hair_girl_twin_pigtails", "glasses_id": "gold_round",
		"hair_accessory_id": "golden_snitch", "face_sticker_id": "dotted_freckles", "wand_id": "rowan",
	}
	for property in changes:
		for option in customizer.options[property]:
			if option[1] == changes[property]:
				option[0].pressed.emit()
		assert(customizer.draft.get(property) == changes[property])
		assert(CustomizationManager.current_data.get(property) != changes[property], "Edits stay in the preview until Done")
	var edited_portrait: PackedByteArray = customizer.portrait.composite_image.get_data()
	assert(edited_portrait != original_portrait, "Image layers update after selecting options")
	assert(auto_card.portrait_art.composite_image.get_data() == original_card, "Draft stays off the card until Done")
	var completed := [false]
	customizer.customization_completed.connect(func(): completed[0] = true)
	customizer.btn_done.pressed.emit()
	for property in changes:
		assert(CustomizationManager.current_data.get(property) == changes[property])
	assert(CustomizationManager.current_data.appearance_customized)
	assert(auto_card.portrait_art.composite_image.get_data() == edited_portrait, "Done places the same composite on the card")
	assert(auto_card.selected_house == "Slytherin", "The card keeps the locked house")
	assert(CustomizationManager.load_saved_character())
	for property in changes:
		var reloaded: Variant = CustomizationManager.current_data.get(property)
		var expected: Variant = changes[property]
		if expected is Color:
			assert(reloaded.to_html() == expected.to_html(), "Saved swatch persists at PNG channel precision")
		else:
			assert(reloaded == expected, "Customizations persist on reload")
	assert(CustomizationManager.current_data.appearance_customized)
	var custom_look := CustomizationManager.current_data.duplicate() as CharacterCustomizationData
	var saved_portrait: PackedByteArray = auto_card.portrait_art.composite_image.get_data()
	customizer.btn_default.pressed.emit()
	assert(not customizer.draft.appearance_customized)
	assert(auto_card.portrait_art.composite_image.get_data() == saved_portrait, "Reset affects the draft until Done")
	customizer.btn_done.pressed.emit()
	assert(not CustomizationManager.current_data.appearance_customized)
	assert(CustomizationManager.current_data.house == "Slytherin")
	assert(auto_card.portrait_art.composite_image.get_data() == original_card, "Done restores the default portrait")
	assert(CustomizationManager.load_saved_character())
	assert(not CustomizationManager.current_data.appearance_customized)
	customizer.hide()
	assert(completed[0], "Embedded customizer Done must emit customization_completed")
	print("[PASS] PlayerEntry auto-fill, single House Crest lock, and embedded customizer transitions verified")

	var entered := [false]
	auto_card.enter_hogwarts_requested.connect(func(): entered[0] = true)
	auto_card.btn_enter.pressed.emit()
	assert(not entered[0] and not auto_card.btn_enter.is_visible_in_tree(), "Enter Hogwarts waits for delivery")
	auto_card.btn_save.pressed.emit()
	assert(auto_card.email_popup.visible and auto_card.email_address.has_focus(), "Save ID Card opens the focused email prompt")
	auto_card.email_address.text = "invalid"
	auto_card.btn_send_email.pressed.emit()
	assert(auto_card.email_message.text == "Enter a valid email address.", "Invalid email stays in the prompt")

	auto_card._set_sending(true)
	auto_card._on_mail_completed(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), '{"ok":false}'.to_utf8_buffer())
	assert(not auto_card.btn_enter.is_visible_in_tree() and not auto_card.btn_send_email.disabled, "A mailer failure offers a retry")
	auto_card._set_sending(true)
	auto_card._on_mail_completed(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), '{"ok":true}'.to_utf8_buffer())
	var confirmation: String = auto_card.email_title.text + " " + auto_card.email_message.text
	assert(confirmation == "Check your email inbox. Your certificate is delivered", "A successful send shows the delivery confirmation")
	assert(auto_card.btn_enter.is_visible_in_tree() and not auto_card.email_address.visible, "Confirmation shows Enter Hogwarts")
	auto_card.btn_enter.pressed.emit()
	assert(entered[0], "Enter Hogwarts emits the embedded return signal")
	print("[PASS] Certificate email prompt, retry, confirmation, and Enter Hogwarts verified")

	CustomizationManager.commit_appearance(custom_look)
	GameManager.reset_game()
	GameManager.accepted_house = GameManager.TrialHouse.SLYTHERIN
	var restarted_overlay := NamecardOverlay.new()
	add_child(restarted_overlay)
	restarted_overlay.open_namecard()
	var restarted_card = restarted_overlay.get_active_screen()
	assert(restarted_card.portrait_art.composite_image.get_data() == original_card,
		"The first certificate after a restart shows the default portrait")
	assert(restarted_card.line_name.text == "Harry Potter" and restarted_card.selected_house == "Slytherin",
		"A new portrait still uses the player name and the assigned house")
	restarted_overlay.close_overlay()
	print("[PASS] Restart restores the default certificate portrait")
	
	print("==================================================")
	print("ALL TESTS PASSED: Character customizer and namecard!")
	print("==================================================")
	get_tree().quit(0)



func _assert_iris_only(customizer: Control, mask_id: String) -> void:
	var baseline: Image = customizer.portrait.composite_image
	var mask_texture := load("res://assets/textures/storybook_2d/iris/" + mask_id + ".png") as Texture2D
	var mask := mask_texture.get_image()
	var bounds := mask.get_used_rect()
	var canvas := baseline.get_size()
	customizer._select_option(&"eye_color", CustomizationManager.eye_colors[8].color)
	var colored: Image = customizer.portrait.composite_image
	assert(baseline.get_data() != colored.get_data(), "The eye swatch changes the iris")
	for outside: Rect2i in [
		Rect2i(0, 0, canvas.x, bounds.position.y),
		Rect2i(0, bounds.end.y, canvas.x, canvas.y - bounds.end.y),
		Rect2i(0, bounds.position.y, bounds.position.x, bounds.size.y),
		Rect2i(bounds.end.x, bounds.position.y, canvas.x - bounds.end.x, bounds.size.y),
	]:
		assert(colored.get_region(outside).get_data() == baseline.get_region(outside).get_data())
	for y in range(bounds.position.y, bounds.end.y):
		for x in range(bounds.position.x, bounds.end.x):
			if mask.get_pixel(x, y).a == 0.0:
				assert(colored.get_pixel(x, y) == baseline.get_pixel(x, y), "The swatch preserves every pixel outside the irises")
	customizer._select_option(&"eye_color", CustomizationManager.eye_colors[0].color)
