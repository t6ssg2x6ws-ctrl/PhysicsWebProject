class_name DatePickerPopup
extends PanelContainer

## Interactive Mini Calendar / Date Picker for Godot 4.
## Allows selecting Year, Month, and Day with mouse clicks (no typing).

signal date_selected(formatted_date: String)
signal closed()

const SoundFX := preload("res://scripts/audio/sound_fx.gd")

@onready var lbl_month_year: Label = %LblMonthYear
@onready var days_grid: GridContainer = %DaysGrid
@onready var btn_prev_month: Button = %BtnPrevMonth
@onready var btn_next_month: Button = %BtnNextMonth
@onready var btn_prev_year: Button = %BtnPrevYear
@onready var btn_next_year: Button = %BtnNextYear
@onready var btn_close: Button = %BtnClose

var current_year: int = 1998
var current_month: int = 7 # 1-12 (July)
var selected_day: int = 31

const MONTH_NAMES = [
	"January", "February", "March", "April", "May", "June",
	"July", "August", "September", "October", "November", "December"
]

const DAYS_IN_MONTHS = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]

func _ready() -> void:
	btn_prev_month.pressed.connect(_on_prev_month)
	btn_next_month.pressed.connect(_on_next_month)
	btn_prev_year.pressed.connect(_on_prev_year)
	btn_next_year.pressed.connect(_on_next_year)
	btn_close.pressed.connect(hide_calendar)
	
	_render_calendar()

func open_calendar(initial_date_str: String = "") -> void:
	if not initial_date_str.is_empty():
		_parse_date_string(initial_date_str)
	visible = true
	_render_calendar()

func hide_calendar() -> void:
	visible = false
	closed.emit()

func _parse_date_string(date_str: String) -> void:
	# Expects DD / MM / YYYY or DD/MM/YYYY
	var cleaned = date_str.replace(" ", "")
	var parts = cleaned.split("/")
	if parts.size() == 3:
		var d = parts[0].to_int()
		var m = parts[1].to_int()
		var y = parts[2].to_int()
		if d >= 1 and d <= 31: selected_day = d
		if m >= 1 and m <= 12: current_month = m
		if y >= 1900 and y <= 2100: current_year = y

func _is_leap_year(year: int) -> bool:
	return (year % 4 == 0 and year % 100 != 0) or (year % 400 == 0)

func _get_days_in_month(year: int, month: int) -> int:
	if month == 2 and _is_leap_year(year):
		return 29
	return DAYS_IN_MONTHS[month - 1]

# Returns day of week for 1st of month: 0=Monday .. 6=Sunday (Zeller-like formula)
func _get_first_day_of_week(year: int, month: int) -> int:
	var m = month
	var y = year
	if m < 3:
		m += 12
		y -= 1
	var k = y % 100
	var j = int(floor(float(y) / 100.0))
	var h = (1 + int(floor((13 * (m + 1)) / 5.0)) + k + int(floor(k / 4.0)) + int(floor(j / 4.0)) - (2 * j)) % 7
	# Convert Sunday=1, Monday=2 .. Saturday=0 to Monday=0 .. Sunday=6
	var day = ((h + 5) % 7)
	return day

func _on_prev_month() -> void:
	SoundFX.play_ui(self, &"ui_click", -9.0)
	current_month -= 1
	if current_month < 1:
		current_month = 12
		current_year -= 1
	_render_calendar()

func _on_next_month() -> void:
	SoundFX.play_ui(self, &"ui_click", -9.0)
	current_month += 1
	if current_month > 12:
		current_month = 1
		current_year += 1
	_render_calendar()

func _on_prev_year() -> void:
	SoundFX.play_ui(self, &"ui_click", -9.0)
	current_year -= 1
	_render_calendar()

func _on_next_year() -> void:
	SoundFX.play_ui(self, &"ui_click", -9.0)
	current_year += 1
	_render_calendar()

func _render_calendar() -> void:
	lbl_month_year.text = "%s %d" % [MONTH_NAMES[current_month - 1], current_year]
	
	# Clear day buttons
	for child in days_grid.get_children():
		child.queue_free()
	
	var days_in_month = _get_days_in_month(current_year, current_month)
	var first_day = _get_first_day_of_week(current_year, current_month)
	
	# Empty placeholder cells before the 1st
	for i in range(first_day):
		var empty = Control.new()
		empty.custom_minimum_size = Vector2(34, 30)
		days_grid.add_child(empty)
	
	# Day buttons
	for day_num in range(1, days_in_month + 1):
		var btn = Button.new()
		btn.text = str(day_num)
		btn.custom_minimum_size = Vector2(34, 30)
		btn.focus_mode = Control.FOCUS_NONE
		
		var is_selected = (day_num == selected_day)
		_style_day_button(btn, is_selected)
		
		btn.pressed.connect(func(): _select_day(day_num))
		days_grid.add_child(btn)

func _style_day_button(btn: Button, is_selected: bool) -> void:
	var sb = StyleBoxFlat.new()
	sb.set_corner_radius_all(6)
	if is_selected:
		sb.bg_color = Color(0.68, 0.52, 0.22, 1.0) # Antique Gold
		btn.add_theme_color_override("font_color", Color(1.0, 0.98, 0.95))
		btn.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.95))
		btn.add_theme_color_override("font_pressed_color", Color(1.0, 0.98, 0.95))
	else:
		sb.bg_color = Color(0.96, 0.94, 0.90, 1.0)
		btn.add_theme_color_override("font_color", Color(0.30, 0.22, 0.16))
		btn.add_theme_color_override("font_hover_color", Color(0.22, 0.14, 0.08))
		btn.add_theme_color_override("font_pressed_color", Color(0.22, 0.14, 0.08))
	
	var sb_hover = sb.duplicate() as StyleBoxFlat
	if not is_selected:
		sb_hover.bg_color = Color(0.88, 0.82, 0.72, 1.0)
	
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb_hover)
	btn.add_theme_stylebox_override("pressed", sb)

func _select_day(day: int) -> void:
	SoundFX.play_ui(self, &"ui_confirm", -8.0)
	selected_day = day
	var formatted = "%02d / %02d / %04d" % [day, current_month, current_year]
	date_selected.emit(formatted)
	hide_calendar()
