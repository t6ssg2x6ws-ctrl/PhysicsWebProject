extends Interactable

const SoundFX := preload("res://scripts/audio/sound_fx.gd")
const HouseReveal := preload("res://scripts/ui/house_reveal.gd")
# The hat speaks assets/audio/hat_<house>.mp3 (or .ogg/.wav) for the house it picks.
const VOICE_PITCH := 0.9  # below 1.0 = deeper and slower
const FALLBACK_PAUSE := 1.2  # used only if a house has no audio file
# Each cue starts at a position in the original voice clip, before pitch adjustment.
const VOICE_CAPTIONS := {
	"Gryffindor": [
		[0.24, "Hmm…"],
		[1.66, "Difficult."],
		[3.12, "Very difficult."],
		[5.02, "I see great courage in you."],
		[7.78, "Yes."],
		[8.86, "Better be…"],
		[9.98, "Gryffindor!"],
	],
	"Hufflepuff": [
		[0.22, "Hmm…"],
		[1.64, "Difficult."],
		[3.18, "Very difficult."],
		[4.78, "I see loyalty, patience, and a kind heart."],
		[8.98, "Better be…"],
		[10.24, "Hufflepuff!"],
	],
	"Ravenclaw": [
		[0.24, "Hmm…"],
		[1.74, "Difficult."],
		[3.20, "Very difficult."],
		[5.04, "I see a sharp mind and a thirst to learn."],
		[8.90, "Better be…"],
		[10.22, "Ravenclaw!"],
	],
	"Slytherin": [
		[0.24, "Hmm…"],
		[1.62, "Difficult."],
		[3.12, "Very difficult."],
		[5.08, "I see cunning and a hunger to prove yourself."],
		[8.98, "Better be…"],
		[10.06, "Slytherin!"],
	],
}

@onready var _hat = $Hat
@onready var _banner_lights := $"../BannerLights"
@onready var _captions: CanvasLayer = $Captions
@onready var _dialogue: Label = $Captions/Panel/Lines/Dialogue
@onready var _popup: HouseReveal = $HouseReveal

var _assigned_house := -1
var _voice_player: AudioStreamPlayer
var _voice_cues: Array = []
var _next_cue := 0


func _ready() -> void:
	set_process(false)
	_popup.accepted.connect(_accept_house)
	_popup.house_chosen.connect(_announce_house)
	_voice_player = AudioStreamPlayer.new()
	_voice_player.pitch_scale = VOICE_PITCH
	add_child(_voice_player)


func _process(_delta: float) -> void:
	# The playback position already accounts for the slower voice pitch.
	var position := _voice_player.get_playback_position()
	while _next_cue < _voice_cues.size() and position >= _voice_cues[_next_cue][0]:
		_dialogue.text = _voice_cues[_next_cue][1]
		_captions.show()
		_next_cue += 1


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
	var leaders := GameManager.get_leading_houses()
	if leaders.size() == 1:
		_announce_house(leaders[0])
	else:
		_popup.present_choice(leaders)


func _announce_house(house: int) -> void:
	if not GameManager.sorting_open or _assigned_house >= 0 or house not in GameManager.get_leading_houses():
		return
	_assigned_house = house
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	var house_name: String = GameManager.HOUSE_NAMES[house]
	_hat.set_speaking(true)
	var voice := _load_voice(_assigned_house)
	if voice != null:
		_voice_cues = VOICE_CAPTIONS.get(house_name, [])
		_next_cue = 0
		_voice_player.stream = voice
		MusicManager.set_ducked(true)
		_voice_player.play()
		set_process(true)
		await _voice_player.finished
		set_process(false)
		MusicManager.set_ducked(false)
	else:
		_dialogue.text = "%s!" % house_name
		_captions.show()
		await get_tree().create_timer(FALLBACK_PAUSE, false).timeout

	_captions.hide()
	_hat.set_speaking(false)
	if not GameManager.sorting_open:
		return

	# Show the result after the announcement.
	var banner_light := _banner_lights.get_node(house_name) as OmniLight3D
	banner_light.show()
	_popup.present(_assigned_house)
	SoundFX.play_ui(self, &"hat_reveal", -4.0)


func _load_voice(house: int) -> AudioStream:
	var base := "res://assets/audio/hat_%s" % String(GameManager.HOUSE_NAMES[house]).to_lower()
	for ext in ["mp3", "ogg", "wav"]:
		var path := "%s.%s" % [base, ext]
		if ResourceLoader.exists(path):
			return load(path) as AudioStream
	return null


func _accept_house() -> void:
	if _assigned_house < 0 or not GameManager.sorting_open:
		return
	SoundFX.play_ui(self, &"hat_accept", -4.5)
	GameManager.accept_house(_assigned_house)
