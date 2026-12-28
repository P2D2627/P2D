extends "res://tests/support/player_test.gd"

const LevelStretches := preload("res://scenes/others/path_cover/level_stretches.gd")
const PathRule := preload("res://scenes/others/path_cover/path_rule.gd")
const StretchReach := preload("res://scenes/others/path_cover/stretch_reach.gd")
const LEVELS: Dictionary[String, String] = {
	"res://scenes/levels/lust/level1_lit.tscn": "res://scenes/levels/lust/level1_stretches.res",
	"res://scenes/levels/gluttony/level2_lit.tscn": "res://scenes/levels/gluttony/level2_stretches.res",
	"res://scenes/levels/greed/level3_lit.tscn":"res://scenes/levels/greed/level3_stretches.res",
}
const DOG_SIGHT: float = 1100.0
const SCREEN: Vector2 = Vector2(1920.0, 1080.0)
const ZOOM: float = 1.3
const LEAST_WALK: float = 8.0
const SPOT_STEP: int = 6
const LINE_STEPS_PER_TILE: float = 4.0
const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const CROSSINGS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i(1, 1), Vector2i(1, -1)]
const OPEN_GATES: Dictionary[int, bool] = {}


class LeastWalk:
	extends "res://scenes/others/path_cover/stretch_reach.gd"

	var label: int = 0

	func _entries(window: PackedInt32Array, walked: PackedInt32Array, reached: PackedInt32Array, _own: int) -> PackedInt32Array:
		var least: int = FAR
		for at: int in reached:
			if window[at] == label:
				least = mini(least, walked[at])
		return PackedInt32Array([least])


func _initialize() -> void:
	await process_frame
	var results: Array[bool] = []
	for path: String in LEVELS:
		var level: Level = (load(path) as PackedScene).instantiate() as Level
		var stretches: LevelStretches = load(LEVELS[path]) as LevelStretches
		var rocks: RockMap = RockMap.new(level.get_rock_tiles())
		var name_of_it: String = path.get_file().get_basename()
		results.append(_a_shut_gate_hides_what_is_past_it(name_of_it, stretches))
		results.append(_what_shows_stays_longer_than_it_takes_to_open(name_of_it, stretches))
		results.append(_going_back_and_forth_does_not_blink(name_of_it, stretches))
		results.append(_no_dog_in_the_dark_sees_him(name_of_it, rocks, stretches))
		results.append(_a_stretch_opens_well_before_he_gets_there(name_of_it, rocks, stretches))
		level.free()
	finish(results)


func _going_back_and_forth_does_not_blink(level: String, stretches: LevelStretches) -> bool:
	var rule: PathRule = PathRule.new(stretches)
	var pairs: int = 0
	var blinks: PackedStringArray = []
	for y: int in range(1, stretches.size.y - 1):
		for x: int in range(1, stretches.size.x - 1):
			var one: Vector2i = Vector2i(x, y)
			if stretches.label_at(one) == 0:
				continue
			for step: Vector2i in CROSSINGS:
				var other: Vector2i = one + step
				if stretches.label_at(other) == 0:
					continue
				if stretches.label_at(one + Vector2i(step.x, 0)) == 0 and stretches.label_at(one + Vector2i(0, step.y)) == 0:
					continue
				pairs += 1
				if stretches.label_at(one) == stretches.label_at(other) and stretches.near_to(one) == stretches.near_to(other):
					continue
				rule.shown = {}
				rule.look_from([one], OPEN_GATES)
				rule.look_from([other], OPEN_GATES)
				rule.look_from([one], OPEN_GATES)
				var from_one: Dictionary[int, bool] = rule.shown
				rule.look_from([other], OPEN_GATES)
				if not rule.shown.has_all(from_one.keys()) or rule.shown.size() != from_one.size():
					blinks.append("%s and %s" % [one, other])
	return report(pairs > 0 and blinks.is_empty(), "%s: going back and forth between %d pairs of touching cells, a stretch blinks in %d %s"
			% [level, pairs, blinks.size(), ", ".join(blinks.slice(0, 4))])


func _a_shut_gate_hides_what_is_past_it(level: String, stretches: LevelStretches) -> bool:
	var wrong: PackedStringArray = []
	for index: int in stretches.gates.size():
		var gate: int = stretches.gate_labels[index]
		var shut: Dictionary[int, bool] = {gate: true}
		var beside: Vector2i = _cell_beside(stretches, gate)
		var own: int = stretches.label_at(beside)
		var rule: PathRule = PathRule.new(stretches)
		rule.look_from([beside], OPEN_GATES)
		var when_open: int = rule.shown.size()
		rule = PathRule.new(stretches)
		rule.look_from([beside], shut)
		var around: Dictionary[int, bool] = _reached_around(stretches, own, gate)
		var leaks: Array = rule.shown.keys().filter(func(label: int) -> bool: return not around.has(label))
		if not rule.shown.has(gate) or leaks != [gate] or rule.shown.size() > when_open:
			wrong.append("gate %d from %s shows %s past it" % [index, beside, leaks])
		rule = PathRule.new(stretches)
		rule.look_from([stretches.gates[index].position], shut)
		if rule.shown.size() < 3:
			wrong.append("from inside gate %d he sees only %s" % [index, rule.shown.keys()])
	return report(wrong.is_empty(), "%s: beside each of its %d gates, shut, he sees the gate and not what is past it; inside, both sides: %s"
			% [level, stretches.gates.size(), "yes" if wrong.is_empty() else "; ".join(wrong)])


func _what_shows_stays_longer_than_it_takes_to_open(level: String, stretches: LevelStretches) -> bool:
	var tried: int = 0
	var wrong: int = 0
	for index: int in range(0, stretches.labels.size(), 5):
		var own: int = stretches.labels[index]
		if own == 0:
			continue
		@warning_ignore("integer_division")
		var cell: Vector2i = Vector2i(index % stretches.size.x, index / stretches.size.x)
		for entry: int in stretches.near_to(cell):
			var label: int = StretchReach.label_of(entry)
			if StretchReach.opens(entry) or not _are_linked(stretches, own, label):
				continue
			tried += 1
			var rule: PathRule = PathRule.new(stretches)
			rule.look_from([cell], OPEN_GATES)
			var fresh: bool = rule.shown.has(label)
			rule.shown[label] = true
			rule.look_from([cell], OPEN_GATES)
			wrong += int(fresh or not rule.shown.has(label))
			break
		if tried >= 40:
			break
	return report(tried > 0 and wrong == 0, "%s: at %d cells a little too far from a stretch it does not open, and stays if it showed; %d wrong"
			% [level, tried, wrong])


func _no_dog_in_the_dark_sees_him(level: String, rocks: RockMap, stretches: LevelStretches) -> bool:
	var half: Vector2i = Vector2i((SCREEN / ZOOM / Gate.TILE / 2.0).ceil())
	var floors: Array[Vector2i] = _floors(rocks, stretches)
	var is_floor: Dictionary[Vector2i, bool] = {}
	for cell: Vector2i in floors:
		is_floor[cell] = true
	var hidden: int = 0
	var seen: PackedStringArray = []
	for index: int in range(0, floors.size(), SPOT_STEP):
		var man: Vector2i = floors[index]
		var rule: PathRule = PathRule.new(stretches)
		rule.look_from([man], OPEN_GATES)
		for y: int in range(man.y - half.y, man.y + half.y + 1):
			for x: int in range(man.x - half.x, man.x + half.x + 1):
				var dog: Vector2i = Vector2i(x, y)
				if not is_floor.has(dog) or rule.shown.has(stretches.label_at(dog)):
					continue
				if Vector2(dog - man).length() * Gate.TILE > DOG_SIGHT:
					continue
				hidden += 1
				if _is_clear(rocks, man, dog):
					seen.append("%s from %s" % [man, dog])
	return report(hidden > 0 and seen.is_empty(), "%s: from %d hidden floor cells within a dog's sight, %d have a clear line to him %s"
			% [level, hidden, seen.size(), ", ".join(seen.slice(0, 4))])


func _a_stretch_opens_well_before_he_gets_there(level: String, rocks: RockMap, stretches: LevelStretches) -> bool:
	var walk: LeastWalk = LeastWalk.new(stretches.labels, stretches.size)
	var times: int = 0
	var least: float = INF
	var where: Vector2i = Vector2i.ZERO
	var rule: PathRule = PathRule.new(stretches)
	var floors: Array[Vector2i] = _floors(rocks, stretches)
	for index: int in range(0, floors.size(), 2):
		var man: Vector2i = floors[index]
		rule.shown.clear()
		rule.look_from([man], OPEN_GATES)
		var before: Dictionary[int, bool] = rule.shown
		for side: Vector2i in SIDES:
			var next: Vector2i = man + side
			if stretches.label_at(next) == 0 or not rocks.is_open(next + rocks.origin):
				continue
			rule.shown = {}
			rule.look_from([next], OPEN_GATES)
			for label: int in rule.shown:
				if before.has(label):
					continue
				times += 1
				walk.label = label
				var steps: float = float(walk.from(next.y * stretches.size.x + next.x)[0]) / StretchReach.STEP
				if steps < least:
					least = steps
					where = next
	return report(times > 0 and least >= LEAST_WALK, "%s: a step opened a stretch %d times, the nearest %.1f tiles away on foot, at %s; at least %.1f"
			% [level, times, least, where, LEAST_WALK])


func _floors(rocks: RockMap, stretches: LevelStretches) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y: int in stretches.size.y - 1:
		for x: int in stretches.size.x:
			var cell: Vector2i = Vector2i(x, y)
			if stretches.label_at(cell) > 0 and rocks.is_open(cell + rocks.origin) and rocks.is_rock(cell + Vector2i.DOWN + rocks.origin):
				cells.append(cell)
	return cells


func _is_clear(rocks: RockMap, from: Vector2i, to: Vector2i) -> bool:
	var a: Vector2 = Vector2(from) + Vector2(0.5, 0.5)
	var b: Vector2 = Vector2(to) + Vector2(0.5, 0.5)
	var steps: int = int(maxf(absf(b.x - a.x), absf(b.y - a.y)) * LINE_STEPS_PER_TILE) + 1
	for step: int in steps + 1:
		if rocks.is_rock(Vector2i(a.lerp(b, float(step) / steps)) + rocks.origin):
			return false
	return true


func _cell_beside(stretches: LevelStretches, gate: int) -> Vector2i:
	for index: int in stretches.labels.size():
		if stretches.labels[index] != gate:
			continue
		@warning_ignore("integer_division")
		var cell: Vector2i = Vector2i(index % stretches.size.x, index / stretches.size.x)
		for side: Vector2i in SIDES:
			var label: int = stretches.label_at(cell + side)
			if label > 0 and label != gate:
				return cell + side
	return Vector2i.ZERO


func _reached_around(stretches: LevelStretches, own: int, gate: int) -> Dictionary[int, bool]:
	var reached: Dictionary[int, bool] = {own: true}
	var grew: bool = true
	while grew:
		grew = false
		for index: int in range(0, stretches.links.size(), 2):
			var one: int = stretches.links[index]
			var other: int = stretches.links[index + 1]
			if one != gate and other != gate and reached.has(one) != reached.has(other):
				reached[one] = true
				reached[other] = true
				grew = true
	return reached


func _are_linked(stretches: LevelStretches, one: int, other: int) -> bool:
	for index: int in range(0, stretches.links.size(), 2):
		if stretches.links[index] == mini(one, other) and stretches.links[index + 1] == maxi(one, other):
			return true
	return false
