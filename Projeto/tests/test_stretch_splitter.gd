extends "res://tests/support/player_test.gd"

const StretchSplitter := preload("res://scenes/others/path_cover/stretch_splitter.gd")
const ROCK_MARK: String = "#"
const CORRIDOR: PackedStringArray = [
	"##############################",
	"#............................#",
	"#............................#",
	"#............................#",
	"##############################",
]
const TURN_BACK: PackedStringArray = [
	"##############################",
	"#............................#",
	"#............................#",
	"#............................#",
	"########################.....#",
	"########################.....#",
	"########################.....#",
	"#............................#",
	"#............................#",
	"#............................#",
	"##############################",
]
const TWO_HALLS_AND_A_SHAFT: PackedStringArray = [
	"##############################",
	"#............................#",
	"#............................#",
	"#............................#",
	"############...###############",
	"############...###############",
	"############...###############",
	"############...###############",
	"############...###############",
	"############...###############",
	"#............................#",
	"#............................#",
	"#............................#",
	"##############################",
]
const HALL_WITH_A_PLATFORM: PackedStringArray = [
	"####################",
	"#..................#",
	"#..................#",
	"#..................#",
	"#....######........#",
	"#..................#",
	"#..................#",
	"#..................#",
	"####################",
]


func _initialize() -> void:
	await process_frame
	var results: Array[bool] = [
		_a_corridor_is_one_stretch(),
		_a_way_back_is_another_stretch(),
		_a_shaft_stays_apart_from_its_halls(),
		_a_loose_platform_splits_nothing(),
		_a_gate_cuts_its_corridor(),
		_a_gate_in_the_rock_cuts_nothing(),
		_the_same_level_splits_the_same_way(),
	]
	finish(results)


func _a_corridor_is_one_stretch() -> bool:
	var split: StretchSplitter = _split(CORRIDOR)
	var outside: int = split.labels[0]
	return report(split.count == 1 and outside == 0 and split.links().is_empty() and _missing(CORRIDOR, split) == 0,
			"a corridor is one stretch: %d, the outside is %d, %d open cells in none"
			% [split.count, outside, _missing(CORRIDOR, split)])


func _a_way_back_is_another_stretch() -> bool:
	var split: StretchSplitter = _split(TURN_BACK)
	var above: int = _label(split, 2, 2)
	var below: int = _label(split, 2, 8)
	return report(above != below and _missing(TURN_BACK, split) == 0 and not split.links().is_empty(),
			"where the way turns back, above is %d and below is %d, of %d, links %s"
			% [above, below, split.count, split.links()])


func _a_shaft_stays_apart_from_its_halls() -> bool:
	var split: StretchSplitter = _split(TWO_HALLS_AND_A_SHAFT)
	var above: int = _label(split, 2, 2)
	var shaft: int = _label(split, 13, 6)
	var below: int = _label(split, 2, 11)
	var links: PackedInt32Array = split.links()
	return report(split.count == 3 and links == PackedInt32Array([above, shaft, shaft, below]),
			"a shaft between two halls is a stretch of its own: %d, %d and %d of %d, links %s"
			% [above, shaft, below, split.count, links])


func _a_loose_platform_splits_nothing() -> bool:
	var split: StretchSplitter = _split(HALL_WITH_A_PLATFORM)
	return report(split.count == 1 and _label(split, 6, 4) == 1,
			"a loose platform of 6 cells is part of its hall: %d stretch, the platform in %d"
			% [split.count, _label(split, 6, 4)])


func _a_gate_cuts_its_corridor() -> bool:
	var split: StretchSplitter = _split(CORRIDOR, [Rect2i(15, 1, 2, 3)])
	var before: int = _label(split, 5, 2)
	var gate: int = _label(split, 15, 2)
	var after: int = _label(split, 20, 2)
	var links: PackedInt32Array = split.links()
	return report(split.count == 3 and split.gate_labels == PackedInt32Array([gate]) and before != after
			and links.size() == 4 and _is_linked(links, before, gate) and _is_linked(links, gate, after),
			"a gate cuts its corridor in two and is a stretch itself: %d, %d and %d of %d, links %s"
			% [before, gate, after, split.count, links])


func _a_gate_in_the_rock_cuts_nothing() -> bool:
	var split: StretchSplitter = _split(CORRIDOR, [Rect2i(4, 4, 2, 1)])
	return report(split.count == 1 and split.gate_labels == PackedInt32Array([0]),
			"a gate with no open cell has no stretch: %s, of %d" % [split.gate_labels, split.count])


func _the_same_level_splits_the_same_way() -> bool:
	var one: StretchSplitter = _split(TWO_HALLS_AND_A_SHAFT, [Rect2i(12, 6, 3, 1)])
	var other: StretchSplitter = _split(TWO_HALLS_AND_A_SHAFT, [Rect2i(12, 6, 3, 1)])
	return report(one.labels == other.labels and one.links() == other.links(),
			"the same level splits the same way twice, in %d stretches" % one.count)


func _split(map: PackedStringArray, gates: Array[Rect2i] = []) -> StretchSplitter:
	var size: Vector2i = Vector2i(map[0].length(), map.size()) + Vector2i(2, 2)
	var rock: PackedByteArray = PackedByteArray()
	rock.resize(size.x * size.y)
	for y: int in map.size():
		for x: int in map[y].length():
			rock[(y + 1) * size.x + x + 1] = RockMap.ROCK if map[y][x] == ROCK_MARK else RockMap.OPEN
	var moved: Array[Rect2i] = []
	for gate: Rect2i in gates:
		moved.append(Rect2i(gate.position + Vector2i.ONE, gate.size))
	return StretchSplitter.new(rock, size, moved)


func _label(split: StretchSplitter, x: int, y: int) -> int:
	return split.labels[(y + 1) * split.size.x + x + 1]


func _missing(map: PackedStringArray, split: StretchSplitter) -> int:
	var missing: int = 0
	for y: int in map.size():
		for x: int in map[y].length():
			if (map[y][x] == ROCK_MARK) != (_label(split, x, y) == 0):
				missing += 1
	return missing


func _is_linked(links: PackedInt32Array, one: int, other: int) -> bool:
	for index: int in range(0, links.size(), 2):
		if Vector2i(links[index], links[index + 1]) == Vector2i(mini(one, other), maxi(one, other)):
			return true
	return false
