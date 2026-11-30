extends CanvasLayer

signal start_requested
signal back_requested
signal continue_requested
signal wand_selected(index: int)
signal voltage_stepped(index: int, delta: float)

const GOLD := Color("d3a625")
const BRIGHT_GOLD := Color("ffe184")
const EMERALD := Color("7be098")
const EMERALD_CARD := Color(0.08, 0.21, 0.13, 0.94)
const SELECTED_CARD := Color(0.30, 0.045, 0.065, 0.96)
const DORMANT_CARD := Color(0.14, 0.035, 0.045, 0.88)
const PARCHMENT := Color("e8d6b0")
const INK := Color("38251b")
const WINE := Color("740001")
const MUTED_INK := Color("614736")
const LIGHT_PARCHMENT := Color("f4e5c8")
const PARCHMENT_EDGE := Color("cbb286")
const BURGUNDY := Color(0.20, 0.024, 0.040, 0.93)
const TrialClues := preload("res://scripts/triple_wand_clues.gd")
const SCROLL_FRAME := preload("res://assets/materials/scroll_frame.tres")

var _modal_backdrop: ColorRect
var _display: Control
var _start: CenterContainer
var _finish: CenterContainer
var _start_button: Button
var _continue_button: Button
var _result_heading: Label
var _result_subtitle: Label
var _house_tally: Label
var _elapsed: Label
var _par_hint: Label
var _trial_subtitle: Label
var _start_legend: Label
var _progress: Label
var _instructions: Label
var _final_time: Label
var _final_wands: Label
var _final_score: Label
var _readouts: Array[Label] = []
var _marks: Array[Label] = []
var _meter_fills: Array[ColorRect] = []
var _meter_pips: Array[ColorRect] = []
var _card_styles: Array[StyleBoxFlat] = []
var _badge_styles: Array[StyleBoxFlat] = []
var _tolerance_volts := 0.15
var _fast_benchmark := 20.0
var _transition: Tween


func _ready() -> void:
	layer = 3
	var root := Control.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_modal_backdrop = ColorRect.new()
	_attach_full(root, _modal_backdrop)
	_modal_backdrop.color = Color(0.025, 0.015, 0.018, 0.62)
	_modal_backdrop.hide()
	_display = _build_display(root)
	_start = _build_start(root)
	_finish = _build_finish(root)


func configure_trial(tolerance_volts: float, fast_time: float) -> void:
	_tolerance_volts = tolerance_volts
	_fast_benchmark = fast_time
	if is_instance_valid(_trial_subtitle):
		_trial_subtitle.text = "TRIAL OF COURAGE  ·  TOLERANCE ±%.2f V" % _tolerance_volts
	if is_instance_valid(_start_legend):
		_start_legend.text = "☾ Moon   ·   ✦ Star   ·   ◇ Diamond   ·   Match within ±%.2f V" % _tolerance_volts
	if is_instance_valid(_par_hint):
		_par_hint.text = "Fast Par ≤ %ds" % roundi(_fast_benchmark)


func set_elapsed(seconds: float) -> void:
	var formatted := _format_time(seconds)
	if _elapsed.text != formatted:
		_elapsed.text = formatted


func set_wands(volts: Array[float], calibrated: Array[bool], active: int) -> void:
	var lit_count := calibrated.count(true)
	_progress.text = "%d / 3 WANDS" % lit_count
	_progress.modulate = EMERALD if lit_count == 3 else PARCHMENT
	for i in range(TrialClues.SYMBOLS.size()):
		var is_lit := calibrated[i]
		var is_active := i == active
		_marks[i].modulate = EMERALD if is_lit else (BRIGHT_GOLD if is_active else PARCHMENT.darkened(0.4))
		var badge_style := _badge_styles[i]
		badge_style.bg_color = EMERALD_CARD if is_lit else (SELECTED_CARD if is_active else Color(0.11, 0.025, 0.035, 0.9))
		badge_style.border_color = EMERALD if is_lit else (BRIGHT_GOLD if is_active else PARCHMENT_EDGE.darkened(0.45))

		var state := "Awakened" if is_lit else ("Selected" if is_active else "Dormant")
		_readouts[i].text = "%s %s\n%.2f V · %s" % [TrialClues.SYMBOLS[i], TrialClues.SYMBOL_NAMES[i], volts[i], state]
		_readouts[i].modulate = EMERALD if is_lit else (BRIGHT_GOLD if is_active else PARCHMENT)

		var card_style := _card_styles[i]
		if is_lit:
			card_style.bg_color = EMERALD_CARD
			card_style.border_color = EMERALD
			card_style.set_border_width_all(2)
		elif is_active:
			card_style.bg_color = SELECTED_CARD
			card_style.border_color = BRIGHT_GOLD
			card_style.set_border_width_all(2)
		else:
			card_style.bg_color = DORMANT_CARD
			card_style.border_color = Color(0.58, 0.42, 0.20, 0.72)
			card_style.set_border_width_all(1)

		_update_meter(i, volts[i], is_lit, is_active)


func _update_meter(index: int, volts: float, is_lit: bool, is_active: bool) -> void:
	var ratio := clampf(volts / 5.0, 0.0, 1.0)
	var fill := _meter_fills[index]
	var pip := _meter_pips[index]
	fill.anchor_right = ratio
	fill.color = EMERALD if is_lit else (GOLD if is_active else Color("a87d43"))
	pip.anchor_left = ratio
	pip.anchor_right = ratio
	pip.color = BRIGHT_GOLD if (is_lit or is_active) else PARCHMENT


func show_instructions() -> void:
	_stop_transition()
	_modal_backdrop.modulate.a = 1.0
	_modal_backdrop.show()
	_start.modulate.a = 1.0
	_start.show()
	_finish.hide()
	_display.hide()
	if visible:
		focus_start()


func focus_start() -> void:
	_start_button.grab_focus()


func show_playing() -> void:
	_stop_transition()
	_start_button.release_focus()
	_start_button.disabled = true
	_display.show()
	_instructions.text = "Drag or scroll a 3D knob  ·  Click −0.1 / +0.1 to fine-step  ·  Keys 1–3 & ← / →  ·  Esc Pause"
	_transition = create_tween().set_parallel(true)
	_transition.tween_property(_start, "modulate:a", 0.0, 0.24)
	_transition.tween_property(_modal_backdrop, "modulate:a", 0.0, 0.24)
	_transition.chain().tween_callback(func():
		_start.hide()
		_modal_backdrop.hide()
		_start_button.disabled = false
	)


func show_completion(result: Dictionary, record_only := false) -> void:
	_stop_transition()
	_start.hide()
	_start_button.disabled = false
	_instructions.text = "All three wands are calibrated"
	var elapsed: float = result.completion_time_seconds
	var total_cs := roundi(elapsed * 100.0)
	var whole_seconds := total_cs / 100
	var centiseconds := total_cs % 100
	_final_time.text = "%02d:%02d.%02d" % [floori(whole_seconds / 60.0), whole_seconds % 60, centiseconds]
	_final_wands.text = "3 / 3"
	var score: float = result.performance_score
	_final_score.text = "%.1f / 100" % score
	_result_heading.text = "Trial Record" if record_only else "Trial Complete"
	var rank := "Master Calibration" if score >= 80.0 else ("Distinguished Calibration" if score >= 50.0 else "Steady Calibration")
	_result_subtitle.text = "%s  ·  The Gryffindor Chamber is restored to warm light." % rank
	_house_tally.text = "House Points  ·  Gryffindor +%.1f   Hufflepuff +%.1f   Slytherin +%.1f   Ravenclaw +%.1f" % [
		float(result.get("gryffindor_points", 0.0)),
		float(result.get("hufflepuff_points", 0.0)),
		float(result.get("slytherin_points", 0.0)),
		float(result.get("ravenclaw_points", 0.0)),
	]
	_continue_button.text = "Back to Chamber" if record_only else "Continue"
	if record_only:
		_display.hide()
		_modal_backdrop.modulate.a = 1.0
		_modal_backdrop.show()
		_finish.modulate.a = 1.0
		_finish.show()
		_continue_button.grab_focus()
		return
	_finish.modulate.a = 0.0
	_modal_backdrop.modulate.a = 0.0
	_transition = create_tween()
	_transition.tween_interval(0.48)
	_transition.tween_callback(func():
		_modal_backdrop.show()
		_finish.show()
	)
	_transition.tween_property(_modal_backdrop, "modulate:a", 1.0, 0.28)
	_transition.parallel().tween_property(_finish, "modulate:a", 1.0, 0.3)
	_transition.tween_callback(_continue_button.grab_focus)


func _stop_transition() -> void:
	if _transition:
		_transition.kill()


func _build_display(root: Control) -> Control:
	var margin := MarginContainer.new()
	_attach_full(root, margin)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	var layout := VBoxContainer.new()
	_add(margin, layout)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	_add(layout, top)

	var left := _card(top, false, Vector2(180, 0))
	_add(left, _label("ELAPSED TIME", 14, GOLD))
	_elapsed = _label("00:00", 34, PARCHMENT)
	_add(left, _elapsed)
	_par_hint = _label("Fast Par ≤ %ds" % roundi(_fast_benchmark), 13, PARCHMENT.darkened(0.18))
	_add(left, _par_hint)

	var title := _card(top)
	title.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add(title, _label("Dumbledore's Triple Wand Trial", 30, PARCHMENT))
	_trial_subtitle = _label("TRIAL OF COURAGE  ·  TOLERANCE ±%.2f V" % _tolerance_volts, 14, GOLD)
	_add(title, _trial_subtitle)

	var right := _card(top, false, Vector2(190, 0))
	_progress = _label("0 / 3 WANDS", 15, PARCHMENT)
	_add(right, _progress)
	var marks := HBoxContainer.new()
	marks.alignment = BoxContainer.ALIGNMENT_CENTER
	marks.add_theme_constant_override("separation", 10)
	_add(right, marks)
	for symbol in TrialClues.SYMBOLS:
		var badge := PanelContainer.new()
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.custom_minimum_size = Vector2(36, 34)
		var b_style := _style(Color(0.11, 0.025, 0.035, 0.9), PARCHMENT_EDGE.darkened(0.45), 3.0)
		b_style.set_border_width_all(1)
		b_style.set_corner_radius_all(6)
		badge.add_theme_stylebox_override("panel", b_style)
		marks.add_child(badge)
		_badge_styles.append(b_style)
		var mark := _label(symbol, 22, PARCHMENT)
		mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_marks.append(mark)
		_add(badge, mark)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_add(layout, spacer)

	var bottom := CenterContainer.new()
	_add(layout, bottom)
	var dock := _card(bottom)
	dock.add_theme_constant_override("separation", 8)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	_add(dock, row)

	for i in range(TrialClues.SYMBOLS.size()):
		var w_card := PanelContainer.new()
		w_card.custom_minimum_size = Vector2(196, 0)
		w_card.mouse_filter = Control.MOUSE_FILTER_STOP
		w_card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var c_style := _style(DORMANT_CARD, Color(0.58, 0.42, 0.20, 0.72), 8.0)
		c_style.set_border_width_all(1)
		c_style.set_corner_radius_all(6)
		w_card.add_theme_stylebox_override("panel", c_style)
		w_card.gui_input.connect(_on_wand_card_gui_input.bind(i))
		row.add_child(w_card)
		_card_styles.append(c_style)

		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 6)
		_add(w_card, vbox)

		var readout := _label("", 18, PARCHMENT)
		readout.custom_minimum_size.x = 164
		_readouts.append(readout)
		_add(vbox, readout)

		var track := Control.new()
		track.custom_minimum_size = Vector2(156, 8)
		track.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(track)

		var bg := ColorRect.new()
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bg.color = Color(0.06, 0.02, 0.025, 0.95)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		track.add_child(bg)

		var fill := ColorRect.new()
		fill.anchor_left = 0.0
		fill.anchor_top = 0.0
		fill.anchor_right = 0.0
		fill.anchor_bottom = 1.0
		fill.color = GOLD
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		track.add_child(fill)
		_meter_fills.append(fill)

		for t in range(1, 5):
			var tick := ColorRect.new()
			var frac := float(t) / 5.0
			tick.anchor_left = frac
			tick.anchor_right = frac
			tick.anchor_top = 0.0
			tick.anchor_bottom = 1.0
			tick.offset_left = -0.5
			tick.offset_right = 0.5
			tick.color = Color(0.92, 0.80, 0.58, 0.25)
			tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
			track.add_child(tick)

		var pip := ColorRect.new()
		pip.anchor_left = 0.0
		pip.anchor_right = 0.0
		pip.anchor_top = 0.0
		pip.anchor_bottom = 1.0
		pip.offset_left = -2.0
		pip.offset_right = 2.0
		pip.offset_top = -1.0
		pip.offset_bottom = 1.0
		pip.color = PARCHMENT
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		track.add_child(pip)
		_meter_pips.append(pip)

		var step_row := HBoxContainer.new()
		step_row.alignment = BoxContainer.ALIGNMENT_CENTER
		step_row.add_theme_constant_override("separation", 8)
		_add(vbox, step_row)
		_step_button(step_row, "−0.1 V", func():
			wand_selected.emit(i)
			voltage_stepped.emit(i, -0.1)
		)
		_step_button(step_row, "+0.1 V", func():
			wand_selected.emit(i)
			voltage_stepped.emit(i, 0.1)
		)

	_instructions = _label("", 15, PARCHMENT.darkened(0.08))
	_add(dock, _instructions)
	return margin


func _on_wand_card_gui_input(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		wand_selected.emit(index)


func _build_start(root: Control) -> CenterContainer:
	var center := CenterContainer.new()
	_attach_full(root, center)
	var panel := _card(center, true, Vector2(650, 0))
	_add(panel, _label("CHAMBER I  ·  DUMBLEDORE'S TRIAL", 14, MUTED_INK))
	_add(panel, _label("The Trial of Courage", 40, WINE))
	_add(panel, _divider())
	_instruction_step(panel, "I", "Read the voltage cores", "Explore the room and inspect all three obelisks. Two show a voltage; solve the calculation on the third. Use Back if you need another look.")
	_instruction_step(panel, "II", "Match each symbol to a knob", "Align Moon, Star, and Diamond on the console. Drag or scroll a 3D knob, click −0.1 / +0.1 V, or press 1–3 with ← / →.")
	_instruction_step(panel, "III", "Awaken all three wands", "Calibrate every wand simultaneously within tolerance to stop the clock and restore the chamber's warmth.")
	_start_legend = _label("☾ Moon   ·   ✦ Star   ·   ◇ Diamond   ·   Match within ±%.2f V" % _tolerance_volts, 16, MUTED_INK)
	_add(panel, _start_legend)
	var buttons := _buttons(panel)
	_button(buttons, "Back", func(): back_requested.emit())
	_start_button = _button(buttons, "Begin Trial", func(): start_requested.emit(), true)
	return center


func _build_finish(root: Control) -> CenterContainer:
	var center := CenterContainer.new()
	_attach_full(root, center)
	var panel := _card(center, true, Vector2(650, 0))
	_add(panel, _label("CHAMBER I  ·  DUMBLEDORE'S TRIPLE WAND TRIAL", 14, MUTED_INK))
	_result_heading = _label("Trial Complete", 40, WINE)
	_add(panel, _result_heading)
	_result_subtitle = _label("", 18, INK)
	_result_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_add(panel, _result_subtitle)
	_add(panel, _divider())
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 10)
	_add(panel, stats)
	_final_time = _result_metric(stats, "FINAL TIME", "00:00.00")
	_final_wands = _result_metric(stats, "WANDS AWAKENED", "3 / 3")
	_final_score = _result_metric(stats, "PERFORMANCE", "100.0 / 100", true)
	var tally_card := _inset(panel)
	_house_tally = _label("", 15, MUTED_INK)
	_house_tally.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_add(tally_card, _house_tally)
	var buttons := _buttons(panel)
	_continue_button = _button(buttons, "Continue", func(): continue_requested.emit(), true)
	return center


func _divider() -> HSeparator:
	var sep := HSeparator.new()
	var line := StyleBoxLine.new()
	line.color = Color(0.55, 0.36, 0.16, 0.45)
	line.thickness = 1
	sep.add_theme_stylebox_override("separator", line)
	return sep


func _instruction_step(parent: VBoxContainer, number: String, title: String, detail: String) -> void:
	var card := _inset(parent)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 14)
	_add(card, line)
	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(36, 36)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge_style := _style(WINE, GOLD, 4.0)
	badge_style.set_border_width_all(1)
	badge_style.set_corner_radius_all(18)
	badge.add_theme_stylebox_override("panel", badge_style)
	line.add_child(badge)
	var marker := _label(number, 18, PARCHMENT)
	marker.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_add(badge, marker)
	var copy := VBoxContainer.new()
	copy.add_theme_constant_override("separation", 2)
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add(line, copy)
	var heading := _label(title, 23, WINE)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_add(copy, heading)
	var description := _label(detail, 17, INK)
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_add(copy, description)


func _result_metric(parent: HBoxContainer, heading: String, initial: String, accent := false) -> Label:
	var card := _inset(parent, accent)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.x = 166
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 4)
	_add(card, stack)
	_add(stack, _label(heading, 14, PARCHMENT if accent else MUTED_INK))
	var value := _label(initial, 32 if accent else 28, LIGHT_PARCHMENT if accent else INK)
	_add(stack, value)
	return value


func _inset(parent: Control, accent := false) -> PanelContainer:
	var card := PanelContainer.new()
	var style := _style(WINE if accent else LIGHT_PARCHMENT, GOLD if accent else PARCHMENT_EDGE, 9.0)
	style.set_border_width_all(1)
	card.add_theme_stylebox_override("panel", style)
	_add(parent, card)
	return card


func _card(parent: Control, parchment := false, minimum := Vector2.ZERO) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = minimum
	if parchment:
		panel.add_theme_stylebox_override("panel", SCROLL_FRAME)
	else:
		var style := _style(BURGUNDY, GOLD, 12.0)
		style.content_margin_left = 18.0
		style.content_margin_right = 18.0
		style.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
		style.shadow_size = 10
		panel.add_theme_stylebox_override("panel", style)
	_add(parent, panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 9 if parchment else 3)
	_add(panel, column)
	return column


func _buttons(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	_add(parent, row)
	return row


func _step_button(parent: Control, title: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size = Vector2(72, 26)
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", PARCHMENT)
	button.add_theme_color_override("font_hover_color", BRIGHT_GOLD)
	button.add_theme_color_override("font_pressed_color", PARCHMENT)
	var normal := _style(Color(0.24, 0.06, 0.07, 0.95), Color(0.76, 0.58, 0.24, 0.85), 3.0)
	normal.set_border_width_all(1)
	var hover := _style(Color(0.36, 0.08, 0.09, 1.0), BRIGHT_GOLD, 3.0)
	hover.set_border_width_all(1)
	var pressed := _style(Color(0.16, 0.03, 0.04, 1.0), GOLD, 3.0)
	pressed.set_border_width_all(1)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _button(parent: Control, title: String, action: Callable, primary := false) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size = Vector2(148, 44)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 21 if primary else 18)
	button.add_theme_color_override("font_color", PARCHMENT)
	button.add_theme_color_override("font_hover_color", BRIGHT_GOLD)
	button.add_theme_color_override("font_focus_color", BRIGHT_GOLD)
	button.add_theme_color_override("font_pressed_color", PARCHMENT)
	button.add_theme_stylebox_override("normal", _style(Color("740001") if primary else INK, GOLD, 9.0))
	button.add_theme_stylebox_override("hover", _style(Color("9e101a"), BRIGHT_GOLD, 9.0))
	button.add_theme_stylebox_override("pressed", _style(Color("580207"), GOLD, 9.0))
	var focus_box := _style(Color.TRANSPARENT, BRIGHT_GOLD, 9.0)
	focus_box.draw_center = false
	button.add_theme_stylebox_override("focus", focus_box)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _style(fill: Color, border: Color, padding: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(5)
	style.content_margin_left = padding + 5.0
	style.content_margin_right = padding + 5.0
	style.content_margin_top = padding
	style.content_margin_bottom = padding
	return style


func _label(caption: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = caption
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", size)
	return label


func _attach_full(parent: Control, child: Control) -> void:
	_add(parent, child)
	child.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _add(parent: Control, child: Control) -> void:
	child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(child)


func _format_time(seconds: float) -> String:
	var whole := int(seconds)
	return "%02d:%02d" % [floori(whole / 60.0), whole % 60]
