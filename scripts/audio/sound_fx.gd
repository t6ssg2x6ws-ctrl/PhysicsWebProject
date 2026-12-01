extends RefCounted

## Shared procedural sound-effect synthesizer and pooled audio player.
## Generates 16-bit PCM AudioStreamWAV assets on first use and caches them
## so all world interactions, movement, trials, and UI share crisp SFX
## without duplicating WAV builders across scripts.

const SAMPLE_RATE := 22050
const POOL_2D_SIZE := 6
const POOL_3D_SIZE := 8
const POOL_META_KEY := &"_sound_fx_pool"
## Recorded clip used for every door opening (Serpent Gate, chamber doors, sorting doors).
## Falls back to the synthesized creak below if the file is missing.
const DOOR_OPEN_PATH := "res://assets/audio/door_open.mp3"
## Extra loudness for recorded clips that are mastered quieter than the synthesized effects.
const KEY_GAIN_DB := {&"door_open": 5.0}

static var _cache: Dictionary = {}


static func play_ui(caller: Node, key: StringName, volume_db: float = -6.0, pitch_scale: float = 1.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if not is_instance_valid(caller) or not caller.is_inside_tree():
		return
	var stream := _get_stream(key)
	if stream == null:
		return
	var pool := _ensure_pool(caller.get_tree())
	if pool == null:
		return
	var player := pool.next_2d()
	if player == null:
		return
	player.stream = stream
	player.volume_db = volume_db + float(KEY_GAIN_DB.get(key, 0.0))
	player.pitch_scale = maxf(0.25, pitch_scale)
	player.play()


static func play_3d(
	caller: Node3D,
	key: StringName,
	world_pos: Vector3,
	volume_db: float = -4.0,
	pitch_scale: float = 1.0,
	max_distance: float = 16.0
) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if not is_instance_valid(caller) or not caller.is_inside_tree():
		return
	var stream := _get_stream(key)
	if stream == null:
		return
	var pool := _ensure_pool(caller.get_tree())
	if pool == null:
		return
	var player := pool.next_3d()
	if player == null:
		return
	player.global_position = world_pos
	player.max_distance = max_distance
	player.unit_size = clampf(max_distance * 0.25, 1.5, 5.0)
	player.stream = stream
	player.volume_db = volume_db + float(KEY_GAIN_DB.get(key, 0.0))
	player.pitch_scale = maxf(0.25, pitch_scale)
	player.play()


static func _ensure_pool(tree: SceneTree) -> _SoundFXPool:
	if tree == null or tree.root == null:
		return null
	var root := tree.root
	if root.has_meta(POOL_META_KEY):
		var existing := root.get_meta(POOL_META_KEY) as _SoundFXPool
		if is_instance_valid(existing) and existing.is_inside_tree():
			return existing
	var pool := _SoundFXPool.new()
	pool.name = "_SoundFXPool"
	pool.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(pool)
	root.set_meta(POOL_META_KEY, pool)
	return pool


static func _get_stream(key: StringName) -> AudioStream:
	if _cache.has(key):
		return _cache[key] as AudioStream
	var stream := _build_stream(key)
	if stream != null:
		_cache[key] = stream
	return stream


static func _build_stream(key: StringName) -> AudioStream:
	match key:
		&"step":
			return _render_footstep(0.13, 0.10, 11)
		&"step2":
			return _render_footstep(0.12, 0.12, 23)
		&"step3":
			return _render_footstep(0.14, 0.09, 37)
		&"jump":
			return _render_sweep(130.0, 220.0, 0.11, 0.22, 0.16)
		&"land":
			return _render_noise_thud(0.14, 130.0, 46.0, 0.38, 0.34, 24)
		&"lumos_on":
			return _render_notes([
				[523.25, 0.0, 0.11, 0.20, true],
				[783.99, 0.05, 0.14, 0.22, true],
				[1174.66, 0.10, 0.26, 0.24, true],
			], 0.08)
		&"lumos_off":
			return _render_notes([
				[659.25, 0.0, 0.09, 0.18, false],
				[392.00, 0.05, 0.16, 0.18, false],
			], 0.14)
		&"rune_activate":
			return _render_notes([
				[329.63, 0.0, 0.35, 0.24, true],
				[493.88, 0.04, 0.38, 0.20, true],
				[659.25, 0.08, 0.45, 0.22, true],
			], 0.06)
		&"candle_light":
			return _render_notes([
				[440.0, 0.0, 0.12, 0.14, true],
				[880.0, 0.03, 0.18, 0.14, true],
			], 0.18)
		&"hall_awaken":
			return _render_notes([
				[261.63, 0.0, 0.42, 0.22, true],
				[329.63, 0.08, 0.44, 0.22, true],
				[392.00, 0.16, 0.48, 0.24, true],
				[523.25, 0.24, 0.65, 0.28, true],
			], 0.08)
		&"door_unlock":
			return _render_notes([
				[587.33, 0.0, 0.12, 0.22, true],
				[880.00, 0.07, 0.28, 0.26, true],
			], 0.05)
		&"door_open":
			var recorded := _load_recorded(DOOR_OPEN_PATH)
			if recorded != null:
				return recorded
			return _render_sweep(110.0, 72.0, 0.34, 0.30, 0.28)
		&"door_close":
			return _render_noise_thud(0.22, 125.0, 48.0, 0.42, 0.32, 36)
		&"door_locked":
			return _render_notes([
				[110.0, 0.0, 0.12, 0.28, false],
				[92.5, 0.09, 0.14, 0.26, false],
			], 0.22)
		&"door_slam":
			return _render_noise_thud(0.42, 150.0, 34.0, 0.52, 0.45, 48)
		&"reparo":
			return _render_notes([
				[392.00, 0.0, 0.14, 0.20, true],
				[493.88, 0.07, 0.16, 0.22, true],
				[587.33, 0.14, 0.18, 0.24, true],
				[783.99, 0.21, 0.24, 0.26, true],
				[987.77, 0.28, 0.45, 0.24, true],
			], 0.06)
		&"scroll_open":
			return _render_notes([
				[523.25, 0.0, 0.12, 0.14, true],
				[659.25, 0.05, 0.18, 0.14, true],
			], 0.20)
		&"relic_pickup":
			return _render_notes([
				[880.00, 0.0, 0.11, 0.20, true],
				[1108.73, 0.06, 0.14, 0.22, true],
				[1318.51, 0.12, 0.28, 0.24, true],
			], 0.04)
		&"forge_seal":
			return _render_notes([
				[293.66, 0.0, 0.25, 0.24, true],
				[440.00, 0.06, 0.28, 0.24, true],
				[587.33, 0.12, 0.34, 0.26, true],
				[739.99, 0.18, 0.48, 0.26, true],
			], 0.14)
		&"hat_thinking":
			return _render_notes([
				[146.83, 0.0, 0.45, 0.20, true],
				[220.00, 0.06, 0.45, 0.18, true],
				[349.23, 0.12, 0.50, 0.16, true],
			], 0.08)
		&"hat_reveal":
			return _render_notes([
				[392.00, 0.0, 0.16, 0.22, true],
				[493.88, 0.07, 0.18, 0.22, true],
				[587.33, 0.14, 0.22, 0.24, true],
				[783.99, 0.22, 0.48, 0.28, true],
			], 0.05)
		&"hat_accept":
			return _render_notes([
				[523.25, 0.0, 0.12, 0.22, true],
				[783.99, 0.07, 0.30, 0.24, true],
			], 0.03)
		&"dial_tick":
			return _render_notes([
				[1180.0, 0.0, 0.028, 0.18, false],
			], 0.08)
		&"wand_start":
			return _render_notes([
				[523.25, 0.0, 0.10, 0.20, true],
				[783.99, 0.06, 0.20, 0.22, true],
			], 0.04)
		&"wand_win":
			return _render_notes([
				[392.00, 0.0, 0.14, 0.22, true],
				[493.88, 0.08, 0.14, 0.22, true],
				[587.33, 0.16, 0.16, 0.24, true],
				[783.99, 0.24, 0.44, 0.28, true],
			], 0.05)
		&"ui_click":
			return _render_notes([
				[840.0, 0.0, 0.038, 0.18, false],
			], 0.06)
		&"ui_confirm":
			return _render_notes([
				[659.25, 0.0, 0.07, 0.18, true],
				[880.00, 0.05, 0.14, 0.20, true],
			], 0.02)
		&"ui_back":
			return _render_notes([
				[659.25, 0.0, 0.06, 0.16, false],
				[493.88, 0.045, 0.10, 0.16, false],
			], 0.03)
		&"ui_modal":
			return _render_notes([
				[440.0, 0.0, 0.09, 0.14, true],
				[587.33, 0.04, 0.14, 0.14, true],
			], 0.14)
		&"toast_info":
			return _render_notes([
				[987.77, 0.0, 0.16, 0.16, true],
			], 0.02)
		&"toast_warn":
			return _render_notes([
				[196.0, 0.0, 0.14, 0.24, false],
				[146.83, 0.10, 0.22, 0.24, false],
			], 0.08)
		&"toast_mission":
			return _render_notes([
				[293.66, 0.0, 0.14, 0.20, true],
				[369.99, 0.08, 0.15, 0.20, true],
				[440.00, 0.16, 0.18, 0.22, true],
				[587.33, 0.24, 0.42, 0.26, true],
			], 0.04)
		&"stamp_seal":
			return _render_noise_thud(0.15, 165.0, 72.0, 0.34, 0.24, 52)
	return null


## Soft shoe-on-stone footfall: a muffled low-passed scuff plus a faint low thump.
static func _render_footstep(dur: float, scuff: float, seed_val: int) -> AudioStreamWAV:
	var count := maxi(1, int(SAMPLE_RATE * dur))
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var phase := 0.0
	var lp := 0.0
	for i in range(count):
		var u := float(i) / float(count)
		phase += TAU * lerpf(95.0, 55.0, u) / float(SAMPLE_RATE)
		var thump := sin(phase) * minf(u * 60.0, 1.0) * pow(1.0 - u, 3.0)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.14)
		var grit := lp * minf(u * 120.0, 1.0) * pow(1.0 - u, 5.0)
		var sample := clampf((thump * 0.30 + grit * scuff * 3.0) * 0.5, -1.0, 1.0)
		data.encode_s16(i * 2, int(sample * 32767.0))
	return _wrap_wav(data)


static func _load_recorded(path: String) -> AudioStream:
	if ResourceLoader.exists(path):
		return load(path) as AudioStream
	return null


static func _render_notes(notes: Array, noise_level: float) -> AudioStreamWAV:
	var total_sec := 0.05
	for n in notes:
		total_sec = maxf(total_sec, float(n[1]) + float(n[2]))
	var count := maxi(1, int(SAMPLE_RATE * total_sec))
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4096
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var mix := 0.0
		for n in notes:
			var freq := float(n[0])
			var start_t := float(n[1])
			var dur := float(n[2])
			var amp := float(n[3])
			var harmonic := bool(n[4])
			if t < start_t or t > start_t + dur:
				continue
			var local := t - start_t
			var env := minf(local * 90.0, 1.0) * pow(1.0 - local / dur, 1.8)
			var wave := sin(TAU * freq * local)
			if harmonic:
				wave += 0.32 * sin(TAU * freq * 2.0 * local) + 0.10 * sin(TAU * freq * 3.0 * local)
			mix += wave * env * amp
		if noise_level > 0.0:
			var n_env := pow(1.0 - float(i) / float(count), 2.5)
			mix += rng.randf_range(-1.0, 1.0) * noise_level * n_env * 0.45
		data.encode_s16(i * 2, int(clampf(mix, -0.95, 0.95) * 32767.0))
	return _wrap_wav(data)


static func _render_sweep(start_freq: float, end_freq: float, dur: float, amp: float, noise_level: float) -> AudioStreamWAV:
	var count := maxi(1, int(SAMPLE_RATE * dur))
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7711
	var phase := 0.0
	var lp := 0.0
	for i in range(count):
		var u := float(i) / float(count)
		var freq := lerpf(start_freq, end_freq, u)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env := minf(u * 14.0, 1.0) * pow(1.0 - u, 1.4)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.14)
		var sample := (sin(phase) * 0.72 + sin(phase * 1.5) * 0.22 + lp * noise_level) * env * amp
		data.encode_s16(i * 2, int(clampf(sample, -0.95, 0.95) * 32767.0))
	return _wrap_wav(data)


static func _render_noise_thud(
	dur: float,
	start_freq: float,
	end_freq: float,
	amp: float,
	noise_mix: float,
	seed_val: int
) -> AudioStreamWAV:
	var count := maxi(1, int(SAMPLE_RATE * dur))
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var phase := 0.0
	var lp := 0.0
	for i in range(count):
		var u := float(i) / float(count)
		var freq := lerpf(start_freq, end_freq, minf(1.0, u * 1.8))
		phase += TAU * freq / float(SAMPLE_RATE)
		var body_env := minf(u * 40.0, 1.0) * pow(1.0 - u, 2.6)
		var grit_env := minf(u * 60.0, 1.0) * pow(1.0 - u, 4.2)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.25)
		var sample := (sin(phase) * body_env + lp * noise_mix * grit_env) * amp
		data.encode_s16(i * 2, int(clampf(sample, -0.95, 0.95) * 32767.0))
	return _wrap_wav(data)


static func _wrap_wav(data: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.data = data
	return wav


class _SoundFXPool extends Node:
	var _players_2d: Array[AudioStreamPlayer] = []
	var _players_3d: Array[AudioStreamPlayer3D] = []
	var _idx_2d: int = 0
	var _idx_3d: int = 0

	func _ready() -> void:
		for _i in range(6):
			var p := AudioStreamPlayer.new()
			p.process_mode = Node.PROCESS_MODE_ALWAYS
			add_child(p)
			_players_2d.append(p)
		for _i in range(8):
			var p3 := AudioStreamPlayer3D.new()
			p3.process_mode = Node.PROCESS_MODE_ALWAYS
			add_child(p3)
			_players_3d.append(p3)

	func next_2d() -> AudioStreamPlayer:
		if _players_2d.is_empty():
			return null
		for p in _players_2d:
			if not p.playing:
				return p
		var p := _players_2d[_idx_2d % _players_2d.size()]
		_idx_2d += 1
		return p

	func next_3d() -> AudioStreamPlayer3D:
		if _players_3d.is_empty():
			return null
		for p3 in _players_3d:
			if not p3.playing:
				return p3
		var p3 := _players_3d[_idx_3d % _players_3d.size()]
		_idx_3d += 1
		return p3
