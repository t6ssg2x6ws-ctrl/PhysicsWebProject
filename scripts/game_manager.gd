extends Node

enum MissionState {
	EXPLORING_ROOM1,
	TRAPPED_IN_ROOM2,
	MISSION_ACTIVE,
	PARTS_COLLECTED,
	SEAL_FORGED,
	DOOR_FIXED,
}

signal state_changed(new_state: int)
signal quest_progress_changed(collected_count: int, total_count: int)
signal notification_requested(title: String, message: String, accent: Color)
signal chamber_sealed_warning_requested
signal mission_accepted
signal mission_modal_requested(visible: bool)
signal camera_shake_requested(intensity: float, duration: float)
signal mission_station_interacted(station_id: String, step_number: int, station_title: String)
signal wand_trial_visibility_changed(open: bool)
signal wand_trial_result_accepted(result: Dictionary)
signal sorting_progress_changed
signal namecard_visibility_changed(open: bool)
signal namecard_open_requested
signal skip_mission_requested
signal trial_overlay_visibility_changed(open: bool)

const TOTAL_PARTS := 3
enum TrialHouse { GRYFFINDOR, SLYTHERIN, RAVENCLAW, HUFFLEPUFF }
const HOUSE_NAMES := ["Gryffindor", "Slytherin", "Ravenclaw", "Hufflepuff"]

var state: MissionState = MissionState.EXPLORING_ROOM1
var collected_parts: Array[String] = []
var is_modal_open: bool = false
var wand_trial_open: bool = false
var sorting_unlocked := false
var sorting_open := false
var accepted_house := -1
var mission_completed := false
var namecard_open := false
var trial_overlay_open := false
var pending_skip_mission := false
var _trial_scores: Dictionary = {}
var _trial_durations: Dictionary = {}
var _wand_trial_result: Dictionary = {}
var _wand_trial_result_accepted := false


func _ready() -> void:
	_ensure_input_actions()


func _ensure_input_actions() -> void:
	var bindings := {
		"move_forward": [KEY_W, KEY_UP],
		"move_backward": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"jump": [KEY_SPACE],
		"sprint": [KEY_SHIFT],
		"interact": [KEY_E],
		"lumos": [KEY_F],
		"toggle_controls": [KEY_H],
		"pause": [KEY_ESCAPE],
	}
	for action_name in bindings.keys():
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
		if InputMap.action_get_events(action_name).is_empty():
			for keycode in bindings[action_name]:
				var ev := InputEventKey.new()
				ev.physical_keycode = keycode
				InputMap.action_add_event(action_name, ev)


func reset_game() -> void:
	state = MissionState.EXPLORING_ROOM1
	collected_parts.clear()
	is_modal_open = false
	sorting_unlocked = false
	sorting_open = false
	accepted_house = -1
	mission_completed = false
	_trial_scores.clear()
	_trial_durations.clear()
	_wand_trial_result.clear()
	_wand_trial_result_accepted = false
	if wand_trial_open:
		set_wand_trial_open(false)
	if namecard_open:
		set_namecard_open(false)
	if trial_overlay_open:
		set_trial_overlay_open(false)
	CustomizationManager.reset_appearance()
	emit_signal("state_changed", state)
	emit_signal("quest_progress_changed", 0, TOTAL_PARTS)


func set_wand_trial_open(open: bool) -> void:
	wand_trial_open = open
	is_modal_open = open
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED)
	wand_trial_visibility_changed.emit(open)


func set_trial_overlay_open(open: bool, show_cursor: bool = true) -> void:
	trial_overlay_open = open
	is_modal_open = open
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE if (open and show_cursor) else Input.MOUSE_MODE_CAPTURED)
	trial_overlay_visibility_changed.emit(open)


func set_namecard_open(open: bool) -> void:
	namecard_open = open
	is_modal_open = open
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED)
	namecard_visibility_changed.emit(open)


func request_namecard_open() -> void:
	if accepted_house < 0:
		return
	namecard_open_requested.emit()


func queue_skip_mission_on_load() -> void:
	pending_skip_mission = true


func consume_pending_skip_mission() -> bool:
	var should_skip := pending_skip_mission
	pending_skip_mission = false
	return should_skip


func request_skip_mission() -> void:
	if accepted_house >= 0:
		return
	skip_mission_requested.emit()


func skip_to_sorting() -> void:
	if accepted_house >= 0:
		return
	if wand_trial_open:
		set_wand_trial_open(false)
	if trial_overlay_open:
		set_trial_overlay_open(false)
	if state == MissionState.TRAPPED_IN_ROOM2 and is_modal_open:
		close_mission_modal()
	is_modal_open = false
	state = MissionState.MISSION_ACTIVE
	sorting_unlocked = true
	emit_signal("state_changed", state)
	sorting_progress_changed.emit()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func mark_mission_completed() -> void:
	if mission_completed:
		return
	mission_completed = true
	sorting_progress_changed.emit()


func get_accepted_house_name() -> String:
	if accepted_house < 0 or accepted_house >= HOUSE_NAMES.size():
		return ""
	return HOUSE_NAMES[accepted_house]


func record_wand_trial_result(result: Dictionary) -> void:
	if _wand_trial_result.is_empty() and result.get("completed", false):
		_wand_trial_result = result.duplicate()
		record_trial_score(TrialHouse.GRYFFINDOR, result.get("performance_score", 1.0),
			result.get("completion_time_seconds", -1.0))


func accept_wand_trial_result(result: Dictionary) -> void:
	record_wand_trial_result(result)
	if _wand_trial_result.is_empty() or _wand_trial_result_accepted:
		return
	_wand_trial_result_accepted = true
	wand_trial_result_accepted.emit(_wand_trial_result.duplicate())


func get_wand_trial_result() -> Dictionary:
	return _wand_trial_result.duplicate()


func record_trial_score(house: TrialHouse, score: float, duration: float = -1.0) -> void:
	if not _trial_scores.has(house):
		_trial_scores[house] = snappedf(clampf(score, 1.0, 100.0), 0.1)
		if duration >= 0.0 and is_finite(duration):
			_trial_durations[house] = duration


func get_trial_result(house: int) -> Dictionary:
	if not _trial_scores.has(house):
		return {}
	return {
		"score": _trial_scores[house],
		"duration": _trial_durations.get(house, -1.0),
	}


func format_trial_duration(seconds: float) -> String:
	if seconds < 0.0:
		return "—"
	var tenths := roundi(seconds * 10.0)
	@warning_ignore("integer_division")
	return "%02d:%02d.%d" % [tenths / 600, (tenths / 10) % 60, tenths % 10]


func get_trial_score(house: int) -> String:
	if not _trial_scores.has(house):
		return "No recorded result"
	var score: float = _trial_scores[house]
	if is_equal_approx(score, roundf(score)):
		return "%d / 100" % roundi(score)
	return "%.1f / 100" % score


func get_leading_houses() -> Array[int]:
	var leaders: Array[int] = []
	var highest := 0.0
	for house in range(HOUSE_NAMES.size()):
		var score: float = _trial_scores.get(house, 0.0)
		if score > highest:
			leaders.clear()
			highest = score
		if is_equal_approx(score, highest):
			leaders.append(house)
	return leaders


func unlock_sorting() -> void:
	if sorting_unlocked:
		return
	sorting_unlocked = true
	sorting_progress_changed.emit()


func accept_house(house: int) -> void:
	if not sorting_open or accepted_house >= 0 or house not in get_leading_houses():
		return
	accepted_house = house
	sorting_open = false
	is_modal_open = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	sorting_progress_changed.emit()


func trigger_room2_lockdown() -> void:
	if state != MissionState.EXPLORING_ROOM1:
		return
	state = MissionState.TRAPPED_IN_ROOM2
	emit_signal("state_changed", state)
	chamber_sealed_warning_requested.emit()


func request_mission_modal() -> void:
	if state != MissionState.TRAPPED_IN_ROOM2:
		return
	is_modal_open = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	emit_signal("mission_modal_requested", true)


func accept_mission() -> void:
	if not is_modal_open or state != MissionState.TRAPPED_IN_ROOM2:
		return
	is_modal_open = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	emit_signal("mission_modal_requested", false)
	state = MissionState.MISSION_ACTIVE
	emit_signal("state_changed", state)
	emit_signal("quest_progress_changed", collected_parts.size(), TOTAL_PARTS)
	mission_accepted.emit()


func close_mission_modal() -> void:
	is_modal_open = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	emit_signal("mission_modal_requested", false)


func collect_part(part_title: String) -> void:
	if state != MissionState.MISSION_ACTIVE:
		return
	if part_title in collected_parts:
		return
	collected_parts.append(part_title)
	emit_signal("quest_progress_changed", collected_parts.size(), TOTAL_PARTS)

	if collected_parts.size() >= TOTAL_PARTS:
		state = MissionState.PARTS_COLLECTED
		emit_signal("state_changed", state)
		emit_signal(
			"notification_requested",
			"ALL RELICS RECOVERED (3/3)",
			"Bring the 3 components to the Arcane Crucible to forge the Reparo Runic Seal.",
			Color(0.45, 0.88, 0.65)
		)
	else:
		emit_signal(
			"notification_requested",
			"RELIC RECOVERED (%d/%d)" % [collected_parts.size(), TOTAL_PARTS],
			"Collected: %s" % part_title,
			Color(0.95, 0.82, 0.42)
		)


func forge_seal() -> void:
	if state != MissionState.PARTS_COLLECTED:
		return
	state = MissionState.SEAL_FORGED
	emit_signal("state_changed", state)
	emit_signal(
		"notification_requested",
		"REPARO RUNIC SEAL FORGED",
		"Return to the broken Serpent Gate and cast Reparo [E] to mend its lock.",
		Color(0.98, 0.84, 0.36)
	)


func complete_door_repair() -> void:
	if state != MissionState.SEAL_FORGED:
		return
	state = MissionState.DOOR_FIXED
	emit_signal("state_changed", state)
	emit_signal(
		"notification_requested",
		"MISSION COMPLETE — DOOR REPAIRED",
		"The ancient ward lock is restored. You may pass freely between the chambers.",
		Color(0.42, 0.92, 0.56)
	)


func get_objective_text() -> String:
	if mission_completed:
		return "Mission complete."
	if sorting_unlocked:
		return "Visit the Sorting Hat in the Sorting Chamber."
	match state:
		MissionState.EXPLORING_ROOM1:
			return "Follow the golden lights to the rune, then pass through the Serpent Gate."
		MissionState.TRAPPED_IN_ROOM2:
			return "Read the Trial Guide [E] and accept the mission to enter the trial rooms."
		MissionState.MISSION_ACTIVE:
			return "Complete the 4 Chamber Trials step by step, then visit the Sorting Hat."
		MissionState.PARTS_COLLECTED:
			return "Visit the Sorting Hat in the Sorting Chamber."
		MissionState.SEAL_FORGED:
			return "Return to the Serpent Gate and cast Reparo [E] to open it."
		MissionState.DOOR_FIXED:
			return "Mission Complete! The Chamber Door is open."
	return ""
