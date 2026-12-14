extends RefCounted

const GAME_ID := "triple_wand_trial"
const POINTS_PER_HUNDREDTH_VOLT := 0.5


static func calculate(seconds: float, travel_hundredths: Array[int], targets: Array[float]) -> Dictionary:
	var total := 0.0
	for i in range(targets.size()):
		var direct_travel := roundi(absf(targets[i]) * 100.0)
		var extra_travel := maxi(0, travel_hundredths[i] - direct_travel)
		total += maxf(0.0, 100.0 - extra_travel * POINTS_PER_HUNDREDTH_VOLT)
	return {
		"game_id": GAME_ID,
		"completion_time_seconds": seconds,
		"performance_score": snappedf(maxf(1.0, total / targets.size()), 0.1),
		"wands_awakened": targets.size(),
		"completed": true,
	}
