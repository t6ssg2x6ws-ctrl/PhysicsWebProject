extends Node

func _ready() -> void:
	print("==================================================")
	print("Running Unified Hair, Cheek & Glasses System Test")
	print("==================================================")
	
	# 1. Autoload verification
	assert(CustomizationManager != null, "CustomizationManager should exist")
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
	assert(CustomizationManager.face_presets.size() > 0, "Face presets must be populated")
	assert(CustomizationManager.hair_styles.size() == 10, "Must have exactly 10 unified hairstyles (5 boy + 5 girl)")
	assert(CustomizationManager.glasses_styles.size() == 7, "Must have 7 glasses options (1 none + 6 frames)")
	
	var boy_count = 0
	var girl_count = 0
	for s in CustomizationManager.hair_styles:
		if s.category == "Boy":
			boy_count += 1
		elif s.category == "Girl":
			girl_count += 1
	assert(boy_count == 5, "Must have exactly 5 boy haircuts, got: %d" % boy_count)
	assert(girl_count == 5, "Must have exactly 5 girl haircuts, got: %d" % girl_count)
	print("[PASS] Database: 10 unified hairstyles (%d boy + %d girl), 7 glasses, %d face presets, %d skin colors" % [
		boy_count, girl_count,
		CustomizationManager.face_presets.size(),
		CustomizationManager.skin_colors.size()
	])
	
	# 3. Instantiate character & test anchors
	var char_scene = load("res://scenes/character/character.tscn")
	var char_instance: CozyCharacter = char_scene.instantiate()
	add_child(char_instance)
	
	assert(char_instance.head_anchor != null, "HeadAnchor Marker3D verified")
	assert(char_instance.face_anchor != null, "FaceAnchor Marker3D verified")
	assert(char_instance.hair_anchor != null, "HairAnchor Marker3D verified (unified)")
	assert(char_instance.glasses_anchor != null, "GlassesAnchor Marker3D verified")
	print("[PASS] Marker3D anchors verified: HeadAnchor, FaceAnchor, HairAnchor, GlassesAnchor")
	
	# 4. Cycle all 10 unified hairstyles
	for style in CustomizationManager.hair_styles:
		CustomizationManager.update_hair_style(style.id)
		char_instance.apply_customization(CustomizationManager.current_data)
		assert(char_instance.current_hair_instance != null, "Hair instance must exist for: %s" % style.id)
	print("[PASS] All 10 unified hairstyles mount successfully on HairAnchor")
	
	# 5. Test cheek toggle
	CustomizationManager.update_cheek_style("pink_cheek")
	char_instance.apply_customization(CustomizationManager.current_data)
	assert(char_instance.left_blush.visible == true, "Pink cheek: left blush should be visible")
	assert(char_instance.right_blush.visible == true, "Pink cheek: right blush should be visible")
	
	CustomizationManager.update_cheek_style("no_cheek")
	char_instance.apply_customization(CustomizationManager.current_data)
	assert(char_instance.left_blush.visible == false, "No cheek: left blush should be hidden")
	assert(char_instance.right_blush.visible == false, "No cheek: right blush should be hidden")
	print("[PASS] Cheek toggle (pink_cheek / no_cheek) works correctly")
	
	# 6. Test glasses mounting (skip "none")
	for g in CustomizationManager.glasses_styles:
		if g["id"] == "none":
			continue
		CustomizationManager.update_glasses(g["id"])
		char_instance.apply_customization(CustomizationManager.current_data)
		assert(char_instance.current_glasses_instance != null, "Glasses instance must exist for: %s" % g["id"])
		var hides_eyes := bool(g.get("hides_eyes", false))
		var eyes_visible := not hides_eyes
		assert(char_instance.left_eye_root.visible == eyes_visible, "Eye visibility mismatch for: %s" % g["id"])
		assert(char_instance.right_eye_root.visible == eyes_visible, "Eye visibility mismatch for: %s" % g["id"])
	CustomizationManager.update_glasses("none")
	char_instance.apply_customization(CustomizationManager.current_data)
	assert(char_instance.left_eye_root.visible, "Eyes should be visible with no glasses")
	assert(char_instance.right_eye_root.visible, "Eyes should be visible with no glasses")
	print("[PASS] All 6 glasses frames mount/unmount; sunglasses hide eyes")
	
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
	var completed := [false]
	customizer.customization_completed.connect(func(): completed[0] = true)
	customizer._on_done_pressed()
	assert(completed[0], "Embedded customizer Done must emit customization_completed")
	print("[PASS] PlayerEntry auto-fill, single House Crest lock, and embedded customizer transitions verified")
	
	print("==================================================")
	print("ALL TESTS PASSED: Unified Hair, Cheek & Glasses!")
	print("==================================================")
	get_tree().quit(0)
