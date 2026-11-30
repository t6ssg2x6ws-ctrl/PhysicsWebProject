extends Node3D

@onready var _prompt: Label = $Controls/Prompt


func _ready() -> void:
	GameManager.reset_game()
	GameManager.unlock_sorting()
	$Player.interactable_changed.connect(_update_prompt)


func _update_prompt(prompt: String) -> void:
	_prompt.text = prompt if $Player.current_interactable == $SortingChamber/HatStation else ""
