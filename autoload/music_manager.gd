extends Node

## MusicManager
## Global singleton that loops the background music for the entire game: the
## player entry and customization screens, the lobby, every trial and the
## Sorting Chamber. It lives in an autoload so scene changes and full game
## restarts never interrupt or restart the track.

const MUSIC_PATH := "res://assets/audio/bgm_echoes_of_time.mp3"
const MUSIC_VOLUME_DB := -15.0
## Level used while the Sorting Hat speaks so its voice stays easy to hear.
const DUCKED_VOLUME_DB := -26.0
const FADE_IN_SECONDS := 3.0
const DUCK_FADE_SECONDS := 0.6

var _player: AudioStreamPlayer
var _fade_tween: Tween
var _ducked := false


func _ready() -> void:
	# Keep playing while the pause menu or a modal is open.
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		return
	if not ResourceLoader.exists(MUSIC_PATH):
		push_warning("MusicManager: missing background track at %s" % MUSIC_PATH)
		return
	var stream := load(MUSIC_PATH) as AudioStreamMP3
	if stream == null:
		return
	stream.loop = true
	_player = AudioStreamPlayer.new()
	_player.name = "BackgroundMusic"
	_player.stream = stream
	_player.volume_db = -60.0
	add_child(_player)
	_player.play()
	_fade_to(DUCKED_VOLUME_DB if _ducked else MUSIC_VOLUME_DB, FADE_IN_SECONDS)


## Lowers the music under a spoken line (true) and brings it back afterwards (false).
func set_ducked(ducked: bool) -> void:
	if _ducked == ducked:
		return
	_ducked = ducked
	if _player != null:
		_fade_to(DUCKED_VOLUME_DB if ducked else MUSIC_VOLUME_DB, DUCK_FADE_SECONDS)


func _fade_to(target_db: float, seconds: float) -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_player, "volume_db", target_db, seconds)
