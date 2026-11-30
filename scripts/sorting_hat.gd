extends Interactable

const HOUSE_NAMES := ["Gryffindor", "Slytherin", "Ravenclaw", "Hufflepuff"]
const HOUSE_INK := [Color("812434"), Color("205033"), Color("233d70"), Color("694607")]
# The hat speaks assets/audio/hat_<house>.mp3 (or .ogg/.wav) for the house it picks.
const VOICE_PITCH := 0.9  # below 1.0 = deeper and slower
const FALLBACK_PAUSE := 1.2  # used only if a house has no audio file

@onready var _hat = $Hat
@onready var _banner_lights := $"../BannerLights"
@onready var _pause_line: Label3D = $PauseLine
@onready var _popup: CanvasLayer = $HouseReveal
@onready var _house_name: Label = $HouseReveal/Dimmer/Center/Scroll/Content/HouseName
@onready var _accept_button: Button = $HouseReveal/Dimmer/Center/Scroll/Content/AcceptHouse

var _assigned_house := -1
var _voice_player: AudioStreamPlayer


func _ready() -> void:
	_accept_button.pressed.connect(_accept_house)
	_voice_player = AudioStreamPlayer.new()
	_voice_player.pitch_scale = VOICE_PITCH
	add_child(_voice_player)


func get_prompt() -> String:
	if not GameManager.sorting_unlocked:
		return "[LOCKED] Complete the four trials."
	return "[E] Sorting Hat" if GameManager.accepted_house < 0 else ""


func interact(_player: Node3D) -> void:
	if not GameManager.sorting_unlocked or GameManager.accepted_house >= 0 or GameManager.is_modal_open:
		return
	GameManager.sorting_open = true
	GameManager.is_modal_open = true
	_pause_line.show()
	# Pick the house first so the matching clip can play, but keep the result hidden.
	_assigned_house = randi_range(0, HOUSE_NAMES.size() - 1)
	_hat.set_speaking(true)
	var voice := _load_voice(_assigned_house)
	if voice != null:
		_voice_player.stream = voice
		_voice_player.play()
		await _voice_player.finished
	else:
		await get_tree().create_timer(FALLBACK_PAUSE, false).timeout

	_pause_line.hide()
	_hat.set_speaking(false)
	if not GameManager.sorting_open:
		return

	# The audio has ended: only now reveal the house.
	var banner_light := _banner_lights.get_node(HOUSE_NAMES[_assigned_house]) as OmniLight3D
	banner_light.show()
	_house_name.text = HOUSE_NAMES[_assigned_house]
	_house_name.add_theme_color_override("font_color", HOUSE_INK[_assigned_house])
	_popup.show()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_accept_button.grab_focus()


func _load_voice(house: int) -> AudioStream:
	var base := "res://assets/audio/hat_%s" % String(HOUSE_NAMES[house]).to_lower()
	for ext in ["mp3", "ogg", "wav"]:
		var path := "%s.%s" % [base, ext]
		if ResourceLoader.exists(path):
			return load(path) as AudioStream
	return null


func _accept_house() -> void:
	if _assigned_house < 0 or not _popup.visible:
		return
	_popup.hide()
	GameManager.accept_house(_assigned_house)
