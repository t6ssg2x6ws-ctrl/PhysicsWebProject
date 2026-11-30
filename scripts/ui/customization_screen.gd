extends Control

## CustomizationScreen
## Controls the split-screen cozy character customizer:
## - Left side: 3D interactive character viewport with drag-to-rotate & zoomed-out framing
## - Right side: Cozy tabbed panel (Face, Skin, Hair, Cheek, Glasses)
## - Bottom: Single "Done ✨" button → Hogwarts Student Namecard

signal customization_completed

const SoundFX := preload("res://scripts/audio/sound_fx.gd")

enum Tab { FACE, SKIN, HAIR, CHEEK, GLASSES }
@export var embedded_mode: bool = false
var current_tab: Tab = Tab.FACE

@onready var character: CozyCharacter = $HSplit/ViewportArea/SubViewportContainer/SubViewport/Character
@onready var sub_viewport_container: SubViewportContainer = $HSplit/ViewportArea/SubViewportContainer

# Tab Buttons
@onready var tab_btn_face: Button = %TabBtnFace
@onready var tab_btn_skin: Button = %TabBtnSkin
@onready var tab_btn_hair: Button = %TabBtnHair
@onready var tab_btn_cheek: Button = %TabBtnCheek
@onready var tab_btn_glasses: Button = %TabBtnGlasses

# Content Panels
@onready var content_face: Control = %ContentFace
@onready var content_skin: Control = %ContentSkin
@onready var content_hair: Control = %ContentHair
@onready var content_cheek: Control = %ContentCheek
@onready var content_glasses: Control = %ContentGlasses

# Face
@onready var face_preset_grid: GridContainer = %FacePresetGrid
@onready var eye_swatch_grid: GridContainer = %EyeSwatchGrid

# Skin
@onready var skin_swatch_grid: GridContainer = %SkinSwatchGrid

# Hair
@onready var hair_swatch_grid: GridContainer = %HairSwatchGrid
@onready var hair_style_grid: GridContainer = %HairStyleGrid

# Cheek
@onready var cheek_grid: GridContainer = %CheekGrid

# Glasses
@onready var glasses_grid: GridContainer = %GlassesGrid

# Bottom Bar
@onready var btn_done: Button = %BtnDone

# Drag-to-rotate state
var is_dragging: bool = false
var drag_velocity: float = 0.0

func _ready() -> void:
	_setup_theme_styling()
	_connect_tab_buttons()
	_connect_bottom_bar()
	_setup_viewport_input()
	
	_populate_face_tab()
	_populate_skin_tab()
	_populate_hair_tab()
	_populate_cheek_tab()
	_populate_glasses_tab()
	
	switch_tab(Tab.FACE)
	_refresh_all_selections()

func _process(delta: float) -> void:
	if not is_dragging and abs(drag_velocity) > 0.001:
		character.rotation.y += drag_velocity * delta
		drag_velocity = lerp(drag_velocity, 0.0, delta * 6.0)

# ------------------------------------------------------------------------------
# 3D Viewport Interaction
# ------------------------------------------------------------------------------
func _setup_viewport_input() -> void:
	sub_viewport_container.gui_input.connect(_on_viewport_gui_input)

func _on_viewport_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			is_dragging = event.pressed
	elif event is InputEventMouseMotion and is_dragging:
		var rot_amount = event.relative.x * 0.012
		character.rotation.y += rot_amount
		drag_velocity = event.relative.x * 0.8

# ------------------------------------------------------------------------------
# Tab Switching
# ------------------------------------------------------------------------------
func _connect_tab_buttons() -> void:
	tab_btn_face.pressed.connect(func(): switch_tab(Tab.FACE))
	tab_btn_skin.pressed.connect(func(): switch_tab(Tab.SKIN))
	tab_btn_hair.pressed.connect(func(): switch_tab(Tab.HAIR))
	tab_btn_cheek.pressed.connect(func(): switch_tab(Tab.CHEEK))
	tab_btn_glasses.pressed.connect(func(): switch_tab(Tab.GLASSES))

func switch_tab(tab: Tab) -> void:
	current_tab = tab
	content_face.visible = (tab == Tab.FACE)
	content_skin.visible = (tab == Tab.SKIN)
	content_hair.visible = (tab == Tab.HAIR)
	content_cheek.visible = (tab == Tab.CHEEK)
	content_glasses.visible = (tab == Tab.GLASSES)
	
	_update_tab_button_style(tab_btn_face, tab == Tab.FACE)
	_update_tab_button_style(tab_btn_skin, tab == Tab.SKIN)
	_update_tab_button_style(tab_btn_hair, tab == Tab.HAIR)
	_update_tab_button_style(tab_btn_cheek, tab == Tab.CHEEK)
	_update_tab_button_style(tab_btn_glasses, tab == Tab.GLASSES)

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

# ------------------------------------------------------------------------------
# Face Tab
# ------------------------------------------------------------------------------
func _populate_face_tab() -> void:
	for child in face_preset_grid.get_children(): child.queue_free()
	for child in eye_swatch_grid.get_children(): child.queue_free()
	
	for preset in CustomizationManager.face_presets:
		var btn = Button.new()
		btn.text = preset.name
		btn.tooltip_text = preset.expression_name
		btn.custom_minimum_size = Vector2(100, 38)
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(func(): _on_face_preset_selected(preset.id))
		face_preset_grid.add_child(btn)
	
	for swatch in CustomizationManager.eye_colors:
		var btn = ColorSwatchButton.new()
		eye_swatch_grid.add_child(btn)
		btn.setup(swatch.id, swatch.name, swatch.color)
		btn.swatch_selected.connect(_on_eye_color_selected)

func _on_face_preset_selected(preset_id: String) -> void:
	SoundFX.play_ui(self, &"ui_click", -8.0)
	CustomizationManager.update_face_preset(preset_id)
	_refresh_face_preset_buttons()

func _on_eye_color_selected(c: Color, _id: String) -> void:
	SoundFX.play_ui(self, &"ui_click", -8.5)
	CustomizationManager.update_eye_color(c)
	_refresh_eye_swatches()

# ------------------------------------------------------------------------------
# Skin Tab
# ------------------------------------------------------------------------------
func _populate_skin_tab() -> void:
	for child in skin_swatch_grid.get_children(): child.queue_free()
	for swatch in CustomizationManager.skin_colors:
		var btn = ColorSwatchButton.new()
		skin_swatch_grid.add_child(btn)
		btn.setup(swatch.id, swatch.name, swatch.color)
		btn.swatch_selected.connect(_on_skin_color_selected)

func _on_skin_color_selected(c: Color, _id: String) -> void:
	SoundFX.play_ui(self, &"ui_click", -8.5)
	CustomizationManager.update_skin_color(c)
	_refresh_skin_swatches()

# ------------------------------------------------------------------------------
# Hair Tab (Color + Unified Hairstyle Grid)
# ------------------------------------------------------------------------------
func _populate_hair_tab() -> void:
	for child in hair_swatch_grid.get_children(): child.queue_free()
	for child in hair_style_grid.get_children(): child.queue_free()
	
	# Hair Colors
	for swatch in CustomizationManager.hair_colors:
		var btn = ColorSwatchButton.new()
		hair_swatch_grid.add_child(btn)
		btn.setup(swatch.id, swatch.name, swatch.color)
		btn.swatch_selected.connect(_on_hair_color_selected)
	
	# Unified Hairstyle Cards
	for style in CustomizationManager.hair_styles:
		var card = Button.new()
		card.text = style.name
		card.tooltip_text = style.description
		card.custom_minimum_size = Vector2(130, 44)
		card.focus_mode = Control.FOCUS_NONE
		card.pressed.connect(func(): _on_hair_style_selected(style.id))
		hair_style_grid.add_child(card)

func _on_hair_color_selected(c: Color, _id: String) -> void:
	SoundFX.play_ui(self, &"ui_click", -8.5)
	CustomizationManager.update_hair_color(c)
	_refresh_hair_swatches()

func _on_hair_style_selected(id: String) -> void:
	SoundFX.play_ui(self, &"ui_click", -8.0)
	CustomizationManager.update_hair_style(id)
	_refresh_hair_style_cards()

# ------------------------------------------------------------------------------
# Cheek Tab
# ------------------------------------------------------------------------------
func _populate_cheek_tab() -> void:
	for child in cheek_grid.get_children(): child.queue_free()
	
	var cheek_options = [
		{"id": "pink_cheek", "label": "🌸 Pink Cheek", "tip": "Soft rosy blush on both cheeks"},
		{"id": "no_cheek",   "label": "✨ No Cheek",   "tip": "Clean face without blush"}
	]
	
	for option in cheek_options:
		var btn = Button.new()
		btn.text = option["label"]
		btn.tooltip_text = option["tip"]
		btn.custom_minimum_size = Vector2(130, 50)
		btn.focus_mode = Control.FOCUS_NONE
		var opt_id = option["id"]
		btn.pressed.connect(func(): _on_cheek_selected(opt_id))
		cheek_grid.add_child(btn)

func _on_cheek_selected(id: String) -> void:
	SoundFX.play_ui(self, &"ui_click", -8.0)
	CustomizationManager.update_cheek_style(id)
	_refresh_cheek_cards()

# ------------------------------------------------------------------------------
# Glasses Tab
# ------------------------------------------------------------------------------
func _populate_glasses_tab() -> void:
	for child in glasses_grid.get_children(): child.queue_free()
	
	for g in CustomizationManager.glasses_styles:
		var btn = Button.new()
		var prefix = "🕶 " if g["id"] != "none" else "✦ "
		btn.text = prefix + g["name"]
		btn.tooltip_text = g["desc"]
		btn.custom_minimum_size = Vector2(130, 44)
		btn.focus_mode = Control.FOCUS_NONE
		var gid = g["id"]
		btn.pressed.connect(func(): _on_glasses_selected(gid))
		glasses_grid.add_child(btn)

func _on_glasses_selected(id: String) -> void:
	SoundFX.play_ui(self, &"ui_click", -8.0)
	CustomizationManager.update_glasses(id)
	_refresh_glasses_cards()

# ------------------------------------------------------------------------------
# Refresh UI Visual States
# ------------------------------------------------------------------------------
func _refresh_all_selections() -> void:
	_refresh_face_preset_buttons()
	_refresh_eye_swatches()
	_refresh_skin_swatches()
	_refresh_hair_swatches()
	_refresh_hair_style_cards()
	_refresh_cheek_cards()
	_refresh_glasses_cards()

func _refresh_face_preset_buttons() -> void:
	var active_id = CustomizationManager.current_data.face_preset_id
	for i in face_preset_grid.get_child_count():
		var btn = face_preset_grid.get_child(i) as Button
		if i < CustomizationManager.face_presets.size():
			_style_selectable_button(btn, CustomizationManager.face_presets[i].id == active_id)

func _refresh_eye_swatches() -> void:
	var cur_col = CustomizationManager.current_data.eye_color
	for child in eye_swatch_grid.get_children():
		if child is ColorSwatchButton:
			child.set_selected(child.swatch_color.is_equal_approx(cur_col))

func _refresh_skin_swatches() -> void:
	var cur_col = CustomizationManager.current_data.skin_color
	for child in skin_swatch_grid.get_children():
		if child is ColorSwatchButton:
			child.set_selected(child.swatch_color.is_equal_approx(cur_col))

func _refresh_hair_swatches() -> void:
	var cur_col = CustomizationManager.current_data.hair_color
	for child in hair_swatch_grid.get_children():
		if child is ColorSwatchButton:
			child.set_selected(child.swatch_color.is_equal_approx(cur_col))

func _refresh_hair_style_cards() -> void:
	var active_id = CustomizationManager.current_data.hair_style_id
	for i in hair_style_grid.get_child_count():
		var btn = hair_style_grid.get_child(i) as Button
		if i < CustomizationManager.hair_styles.size():
			_style_selectable_button(btn, CustomizationManager.hair_styles[i].id == active_id)

func _refresh_cheek_cards() -> void:
	var active_id = CustomizationManager.current_data.cheek_style
	var ids = ["pink_cheek", "no_cheek"]
	for i in cheek_grid.get_child_count():
		var btn = cheek_grid.get_child(i) as Button
		if i < ids.size():
			_style_selectable_button(btn, ids[i] == active_id)

func _refresh_glasses_cards() -> void:
	var active_id = CustomizationManager.current_data.glasses_id
	for i in glasses_grid.get_child_count():
		var btn = glasses_grid.get_child(i) as Button
		if i < CustomizationManager.glasses_styles.size():
			_style_selectable_button(btn, CustomizationManager.glasses_styles[i]["id"] == active_id)

func _style_selectable_button(btn: Button, is_selected: bool) -> void:
	var sb = StyleBoxFlat.new()
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	
	if is_selected:
		sb.bg_color = Color(0.48, 0.38, 0.32, 1.0)
		sb.border_width_left = 2; sb.border_width_top = 2
		sb.border_width_right = 2; sb.border_width_bottom = 2
		sb.border_color = Color(0.30, 0.22, 0.18, 1.0)
		btn.add_theme_color_override("font_color", Color(1.0, 0.98, 0.95))
		btn.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.95))
		btn.add_theme_color_override("font_pressed_color", Color(1.0, 0.98, 0.95))
	else:
		sb.bg_color = Color(0.96, 0.93, 0.89, 1.0)
		sb.border_width_left = 1; sb.border_width_top = 1
		sb.border_width_right = 1; sb.border_width_bottom = 1
		sb.border_color = Color(0.85, 0.80, 0.74, 1.0)
		btn.add_theme_color_override("font_color", Color(0.38, 0.30, 0.25))
		btn.add_theme_color_override("font_hover_color", Color(0.28, 0.20, 0.16))
		btn.add_theme_color_override("font_pressed_color", Color(0.28, 0.20, 0.16))
	
	var sb_hover = sb.duplicate() as StyleBoxFlat
	if not is_selected:
		sb_hover.bg_color = Color(0.91, 0.86, 0.80, 1.0)
	
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb_hover)
	btn.add_theme_stylebox_override("pressed", sb)

# ------------------------------------------------------------------------------
# Bottom Bar
# ------------------------------------------------------------------------------
func _connect_bottom_bar() -> void:
	btn_done.pressed.connect(_on_done_pressed)

func _on_done_pressed() -> void:
	SoundFX.play_ui(self, &"ui_confirm", -6.5)
	CustomizationManager.save_current_character()
	if embedded_mode:
		customization_completed.emit()
	else:
		CustomizationManager.transition_to_namecard()

# ------------------------------------------------------------------------------
# Cozy Theme Styling
# ------------------------------------------------------------------------------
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
