extends Interactable

const SoundFX := preload("res://scripts/audio/sound_fx.gd")
const HouseInfo := preload("res://scripts/house_info.gd")
# The hat speaks assets/audio/hat_<house>.mp3 (or .ogg/.wav) for the house it picks.
const VOICE_PITCH := 0.9  # below 1.0 = deeper and slower
const FALLBACK_PAUSE := 1.2  # used only if a house has no audio file

@onready var _hat = $Hat
@onready var _banner_lights := $"../BannerLights"
@onready var _pause_line: Label3D = $PauseLine
@onready var _popup: CanvasLayer = $HouseReveal
@onready var _reveal_root: Node = $HouseReveal/Dimmer/Center/Scroll/Content
@onready var _house_name: Label = _reveal_root.get_node("TextColumn/HouseName")
@onready var _accept_button: Button = _reveal_root.get_node("TextColumn/AcceptHouse")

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
	_populate_reveal(_assigned_house)
	_popup.show()
	_animate_reveal()
	SoundFX.play_ui(self, &"hat_reveal", -4.0)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_accept_button.grab_focus()


## Fills the reveal card with the crest, title, description and facts of the house.
func _populate_reveal(house: int) -> void:
	var info: Dictionary = HouseInfo.DATA[house]
	var ink: Color = info["ink"]
	var text_column: Node = _reveal_root.get_node("TextColumn")
	var title: Label = text_column.get_node("HouseTitle")
	var rule: ColorRect = text_column.get_node("Rule")
	var tagline: Label = text_column.get_node("Tagline")
	var body_one: Label = text_column.get_node("BodyOne")
	var body_two: Label = text_column.get_node("BodyTwo")
	var facts: Node = _reveal_root.get_node("CrestColumn/Facts")
	var crest: TextureRect = _reveal_root.get_node("CrestColumn/Crest")
	_house_name.text = GameManager.HOUSE_NAMES[house]
	_house_name.add_theme_color_override("font_color", ink)
	title.text = info["title"]
	title.add_theme_color_override("font_color", ink)
	rule.color = Color(ink, 0.8)
	tagline.text = info["tagline"]
	body_one.text = info["body_one"]
	body_two.text = info["body_two"]
	(facts.get_node("FounderValue") as Label).text = info["founder"]
	(facts.get_node("EmblemValue") as Label).text = info["emblem"]
	(facts.get_node("ColoursValue") as Label).text = info["colours"]
	(facts.get_node("ElementValue") as Label).text = info["element"]
	var crest_path: String = HouseInfo.CREST_PATH % String(GameManager.HOUSE_NAMES[house]).to_lower()
	if ResourceLoader.exists(crest_path):
		crest.texture = load(crest_path) as Texture2D
	crest.visible = crest.texture != null


## The crest pops in first, then the house text fades up beside it.
func _animate_reveal() -> void:
	var crest: Control = _reveal_root.get_node("CrestColumn/Crest")
	var facts: Control = _reveal_root.get_node("CrestColumn/Facts")
	var text_column: Control = _reveal_root.get_node("TextColumn")
	crest.modulate.a = 0.0
	facts.modulate.a = 0.0
	text_column.modulate.a = 0.0
	await get_tree().process_frame
	crest.pivot_offset = crest.size * 0.5
	crest.scale = Vector2(0.6, 0.6)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(crest, "modulate:a", 1.0, 0.45)
	tween.tween_property(crest, "scale", Vector2.ONE, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(facts, "modulate:a", 1.0, 0.5).set_delay(0.5)
	tween.tween_property(text_column, "modulate:a", 1.0, 0.6).set_delay(0.3)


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
