extends RefCounted

enum Operation { ADD, SUBTRACT, DIVIDE, PERCENT }

const SYMBOLS := ["☾", "✦", "◇"]
const SYMBOL_NAMES := ["Moon", "Star", "Diamond"]


static func build(target_volts: Array[float]) -> Array[String]:
	var clues: Array[String] = []
	var calculation_core := randi_range(0, target_volts.size() - 1)
	for i in range(target_volts.size()):
		var clue := "%.1f V" % target_volts[i]
		if i == calculation_core:
			clue = format_calculation(roundi(target_volts[i] * 10.0), randi_range(Operation.ADD, Operation.PERCENT))
		clues.append("%s %s\n%s" % [SYMBOLS[i], SYMBOL_NAMES[i].to_upper(), clue])
	return clues


static func format_calculation(tenths: int, operation: int) -> String:
	match operation:
		Operation.ADD:
			var first := randi_range(1, tenths - 1)
			return "(%.1f + %.1f) V" % [first / 10.0, (tenths - first) / 10.0]
		Operation.SUBTRACT:
			var removed := randi_range(1, 50 - tenths)
			return "(%.1f − %.1f) V" % [(tenths + removed) / 10.0, removed / 10.0]
		Operation.DIVIDE:
			var divisor := randi_range(2, 3)
			return "(%.1f ÷ %d) V" % [tenths * divisor / 10.0, divisor]
		Operation.PERCENT:
			return "%d%% of 5 V" % (tenths * 2)
	return ""
