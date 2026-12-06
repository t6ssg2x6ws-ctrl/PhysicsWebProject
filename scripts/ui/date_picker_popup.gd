class_name DatePickerPopup
extends PanelContainer

signal date_selected(formatted_date: String)
signal closed()

const SoundFX := preload("res://scripts/audio/sound_fx.gd")
const FIRST_YEAR := 1900
const MONTH_NAMES := [
	"January", "February", "March", "April", "May", "June",
	"July", "August", "September", "October", "November", "December",
]
const DAYS_IN_MONTH := [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]

@onready var year_select: OptionButton = %YearSelect
@onready var month_select: OptionButton = %MonthSelect
@onready var day_select: OptionButton = %DaySelect
@onready var btn_apply: Button = %BtnApply
@onready var btn_close: Button = %BtnClose

var current_year := 0
var current_month := 0
var selected_day := 0


func _ready() -> void:
	year_select.item_selected.connect(_on_year_selected)
	month_select.item_selected.connect(_on_month_selected)
	day_select.item_selected.connect(_on_day_selected)
	btn_apply.pressed.connect(_apply_date)
	btn_close.pressed.connect(hide_calendar)
	for selector in [year_select, month_select, day_select]:
		selector.get_popup().max_size = Vector2i(560, 340)
	year_select.get_popup().search_bar_enabled = true


func open_calendar(initial_date: String = "") -> void:
	_load_date(initial_date)
	_reset_options(year_select, "Select year")
	var latest_year := maxi(Time.get_date_dict_from_system().year, current_year)
	var earliest_year := mini(FIRST_YEAR, current_year) if current_year > 0 else FIRST_YEAR
	for year in range(latest_year, earliest_year - 1, -1):
		year_select.add_item(str(year), year)
	_select_option(year_select, current_year)

	_reset_options(month_select, "Select month")
	for month in range(1, 13):
		month_select.add_item(MONTH_NAMES[month - 1], month)
	_select_option(month_select, current_month)
	month_select.disabled = current_year == 0
	_update_days()
	show()
	year_select.grab_focus()


func hide_calendar() -> void:
	hide()
	closed.emit()


func _load_date(initial_date: String) -> void:
	current_year = 0
	current_month = 0
	selected_day = 0
	var parts := initial_date.replace(" ", "").split("/")
	if parts.size() != 3:
		return
	var year := parts[2].to_int()
	var month := parts[1].to_int()
	var day := parts[0].to_int()
	if year < 1 or year > 2100 or month < 1 or month > 12:
		return
	if day < 1 or day > _days_in_month(year, month):
		return
	current_year = year
	current_month = month
	selected_day = day


func _on_year_selected(index: int) -> void:
	current_year = year_select.get_item_id(index)
	current_month = 0
	selected_day = 0
	month_select.select(0)
	month_select.disabled = false
	_update_days()
	month_select.grab_focus()


func _on_month_selected(index: int) -> void:
	current_month = month_select.get_item_id(index)
	selected_day = 0
	_update_days()
	day_select.grab_focus()


func _on_day_selected(index: int) -> void:
	selected_day = day_select.get_item_id(index)
	btn_apply.disabled = false
	btn_apply.grab_focus()


func _update_days() -> void:
	_reset_options(day_select, "Select day")
	day_select.disabled = current_month == 0
	if not day_select.disabled:
		for day in range(1, _days_in_month(current_year, current_month) + 1):
			day_select.add_item(str(day), day)
		_select_option(day_select, selected_day)
	btn_apply.disabled = selected_day == 0


func _reset_options(selector: OptionButton, placeholder: String) -> void:
	selector.clear()
	selector.add_item(placeholder, 0)
	selector.set_item_disabled(0, true)
	selector.select(0)


func _select_option(selector: OptionButton, value: int) -> void:
	selector.select(selector.get_item_index(value))


func _days_in_month(year: int, month: int) -> int:
	if month == 2 and year % 4 == 0 and (year % 100 != 0 or year % 400 == 0):
		return 29
	return DAYS_IN_MONTH[month - 1]


func _apply_date() -> void:
	if selected_day == 0:
		return
	SoundFX.play_ui(self, &"ui_confirm", -8.0)
	date_selected.emit("%02d / %02d / %04d" % [selected_day, current_month, current_year])
	hide_calendar()
