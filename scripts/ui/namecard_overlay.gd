class_name NamecardOverlay
extends CanvasLayer

## Modal overlay that hosts the Hogwarts Student Namecard and Character Customizer
## on top of the active castle world without resetting castle state.

signal closed

const NAMECARD_SCENE := preload("res://scenes/ui/hogwarts_namecard.tscn")
const CUSTOMIZER_SCENE := preload("res://scenes/ui/customization_screen.tscn")

var _active_screen: Control = null


func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()


func open_namecard() -> void:
	GameManager.set_namecard_open(true)
	show()
	var card := NAMECARD_SCENE.instantiate()
	card.embedded_mode = true
	card.edit_character_requested.connect(_open_customizer)
	card.enter_hogwarts_requested.connect(close_overlay)
	_swap_screen(card)


func _open_customizer() -> void:
	GameManager.set_namecard_open(true)
	show()
	var customizer := CUSTOMIZER_SCENE.instantiate()
	customizer.embedded_mode = true
	customizer.customization_completed.connect(open_namecard)
	_swap_screen(customizer)


func close_overlay() -> void:
	_clear_screen()
	hide()
	GameManager.set_namecard_open(false)
	closed.emit()


func get_active_screen() -> Control:
	return _active_screen


func _swap_screen(next_screen: Control) -> void:
	_clear_screen()
	_active_screen = next_screen
	add_child(next_screen)


func _clear_screen() -> void:
	if is_instance_valid(_active_screen):
		_active_screen.queue_free()
	_active_screen = null
