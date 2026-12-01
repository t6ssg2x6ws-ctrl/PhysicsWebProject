extends Interactable

const SoundFX := preload("res://scripts/audio/sound_fx.gd")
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


func _exit_tree() -> void:
	if is_instance_valid(MusicManager):
		MusicManager.set_ducked(false)


func get_prompt() -> String:
	if not GameManager.sorting_unlocked:
		return "[LOCKED] Complete the four trials."
	return "[E] Sorting Hat" if GameManager.accepted_house < 0 else ""


func interact(_player: Node3D) -> void:
	if not GameManager.sorting_unlocked or GameManager.accepted_house >= 0 or GameManager.is_modal_open:
		if not GameManager.sorting_unlocked:
			SoundFX.play_3d(self, &"door_locked", global_position, -5.0, 1.0, 14.0)
		return
	GameManager.sorting_open = true
	GameManager.is_modal_open = true
	SoundFX.play_3d(self, &"hat_thinking", global_position, -4.5, 1.0, 16.0)
	_pause_line.show()
	# Pick the house first so the matching clip can play, but keep the result hidden.
	_assigned_house = randi_range(0, GameManager.HOUSE_NAMES.size() - 1)
	_hat.set_speaking(true)
	var voice := _load_voice(_assigned_house)
	if voice != null:
		_voice_player.stream = voice
		MusicManager.set_ducked(true)
		_voice_player.play()
		await _voice_player.finished
		MusicManager.set_ducked(false)
	else:
		await get_tree().create_timer(FALLBACK_PAUSE, false).timeout

	_pause_line.hide()
	_hat.set_speaking(false)
	if not GameManager.sorting_open:
		return

	# The audio has ended: only now reveal the house.
	var banner_light := _banner_lights.get_node(GameManager.HOUSE_NAMES[_assigned_house]) as OmniLight3D
	banner_light.show()
	_house_name.text = GameManager.HOUSE_NAMES[_assigned_house]
	_house_name.add_theme_color_override("font_color", HOUSE_INK[_assigned_house])
	_popup.show()
	SoundFX.play_ui(self, &"hat_reveal", -4.0)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_accept_button.grab_focus()


func _load_voice(house: int) -> AudioStream:
	var base := "res://assets/audio/hat_%s" % String(GameManager.HOUSE_NAMES[house]).to_lower()
	for ext in ["mp3", "ogg", "wav"]:
		var path := "%s.%s" % [base, ext]
		if ResourceLoader.exists(path):
			return load(path) as AudioStream
	return null


func _accept_house() -> void:
	if _assigned_house < 0 or not _popup.visible:
		return
	SoundFX.play_ui(self, &"hat_accept", -4.5)
	_popup.hide()
	GameManager.accept_house(_assigned_house)
