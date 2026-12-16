extends "res://tests/support/player_test.gd"

const DrawnTiles := preload("res://tests/support/drawn_tiles.gd")
const MapDiscovery := preload("res://scenes/screens/level_map/map_discovery.gd")
const CLOSE: float = 0.001
const CAVE_SIZE: Vector2i = Vector2i(44, 32)
const CAVE_ROCK_SHARE: float = 0.3
const CAVE_SEED: int = 431
const CAVE_WALK: int = 12
const FAR: int = 1 << 30

const TWO_ROOMS: PackedStringArray = [
	"###########",
	"#a..#....b#",
	"#...#.....#",
	"#...#.....#",
	"###########",
]
const ROOMS_JOINED_BELOW: PackedStringArray = [
	"###########",
	"#a..#....b#",
	"#...#.....#",
	"#.........#",
	"###########",
]
const CORRIDOR: PackedStringArray = [
	"##############################",
	"#a...........................#",
	"##############################",
]
const CORNER: PackedStringArray = [
	"######",
	"#a.###",
	"#..###",
	"###.b#",
	"###..#",
	"######",
]
const PLATFORMS: PackedStringArray = [
	"######",
	"#a...#",
	"#----#",
	"#...b#",
	"######",
]


func _initialize() -> void:
	var results: Array[bool] = [
		_check_a_wall_stops_it(),
		_check_it_goes_round(),
		_check_how_far_it_reaches(),
		_check_the_corner(),
		_check_the_platforms(),
		_check_nothing_outside_the_open(),
		_check_against_the_slow_way(),
		_check_save_and_restore(),
		_check_what_a_save_may_not_do(),
		_check_a_save_from_before_a_passage(),
	]
	finish(results)


func _check_a_wall_stops_it() -> bool:
	var map: MapDiscovery = _discovery_of(TWO_ROOMS)
	map.walk_to(DrawnTiles.find(TWO_ROOMS, "a"))
	var same_room: float = map.seen(Vector2i(3, 3))
	var other_room: PackedFloat32Array = _seen_in(map, Rect2i(5, 1, 5, 3))
	var wall: float = map.seen(Vector2i(4, 2))
	return report(is_equal_approx(same_room, 1.0) and _highest(other_room) == 0.0 and wall == 0.0,
			"a wall stops it: his room %.2f (expected 1), the room past the wall %.2f, the wall %.2f (expected 0)"
			% [same_room, _highest(other_room), wall])


func _check_it_goes_round() -> bool:
	var map: MapDiscovery = _discovery_of(ROOMS_JOINED_BELOW)
	map.walk_to(DrawnTiles.find(ROOMS_JOINED_BELOW, "a"))
	var across: Vector2i = Vector2i(5, 1)
	var steps: int = _slow_steps(ROOMS_JOINED_BELOW, [DrawnTiles.find(ROOMS_JOINED_BELOW, "a")])[across]
	var straight_through: int = 4 * MapDiscovery.STRAIGHT
	return report(steps > straight_through and map.seen(across) > 0.0,
			"past the wall it goes round by the passage: %d steps, more than the %d through the rock"
			% [steps, straight_through])


func _check_how_far_it_reaches() -> bool:
	var map: MapDiscovery = _discovery_of(CORRIDOR)
	map.walk_to(Vector2i(1, 1))
	var whole: float = map.seen(Vector2i(10, 1))
	var fading: float = map.seen(Vector2i(13, 1))
	var last: float = map.seen(Vector2i(16, 1))
	var past: PackedFloat32Array = _seen_in(map, Rect2i(17, 1, 12, 1))
	var passed: bool = (is_equal_approx(whole, 1.0) and absf(fading - 4.0 / 7.0) < CLOSE
			and absf(last - 1.0 / 7.0) < CLOSE and _highest(past) == 0.0)
	return report(passed, ("along a corridor: 9 cells away %.2f (expected 1), 12 away %.3f (4/7), "
			+ "15 away %.3f (1/7), 16 and more %.2f (0)") % [whole, fading, last, _highest(past)])


func _check_the_corner() -> bool:
	var map: MapDiscovery = _discovery_of(CORNER)
	map.walk_to(DrawnTiles.find(CORNER, "a"))
	var past: PackedFloat32Array = _seen_in(map, Rect2i(3, 3, 2, 2))
	return report(_highest(past) == 0.0,
			"it does not slip between two rocks that touch at a corner: %.2f past them (expected 0)" % _highest(past))


func _check_the_platforms() -> bool:
	var map: MapDiscovery = _discovery_of(PLATFORMS)
	map.walk_to(DrawnTiles.find(PLATFORMS, "a"))
	var below: float = map.seen(DrawnTiles.find(PLATFORMS, "b"))
	return report(is_equal_approx(below, 1.0), "a one-way platform does not stop it: %.2f below (expected 1)" % below)


func _check_nothing_outside_the_open() -> bool:
	var map: MapDiscovery = _discovery_of(TWO_ROOMS)
	var in_rock: int = map.walk_to(Vector2i.ZERO).size()
	var outside: int = map.walk_to(Vector2i(-40, 7)).size() + map.walk_to(Vector2i(400, 2)).size()
	var first: int = map.walk_to(Vector2i(1, 1)).size()
	var again: int = map.walk_to(Vector2i(1, 1)).size()
	var off_the_map: float = map.seen(Vector2i(400, 2))
	return report(in_rock == 0 and outside == 0 and first > 0 and again == 0 and off_the_map == 0.0,
			("cells changed: from rock %d, from outside the map %d, from a room %d, from the same cell again %d "
			+ "(expected 0, 0, some, 0)") % [in_rock, outside, first, again])


func _check_against_the_slow_way() -> bool:
	var rows: PackedStringArray = _random_cave()
	var map: MapDiscovery = _discovery_of(rows)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = CAVE_SEED
	var walked: Array[Vector2i] = []
	var went_back: int = 0
	var unreported: int = 0
	var before: PackedFloat32Array = _all_seen(map)
	while walked.size() < CAVE_WALK:
		var cell: Vector2i = Vector2i(rng.randi_range(1, CAVE_SIZE.x - 2), rng.randi_range(1, CAVE_SIZE.y - 2))
		if rows[cell.y][cell.x] == DrawnTiles.ROCK_MARK:
			continue
		walked.append(cell)
		var changed: PackedInt32Array = map.walk_to(cell)
		var after: PackedFloat32Array = _all_seen(map)
		for index: int in after.size():
			if after[index] < before[index]:
				went_back += 1
			if after[index] != before[index] and not changed.has(index):
				unreported += 1
		before = after
	var slow: Dictionary[Vector2i, int] = _slow_steps(rows, walked)
	var wrong: int = 0
	var partly: int = 0
	for y: int in rows.size():
		for x: int in rows[y].length():
			var cell: Vector2i = Vector2i(x, y)
			var expected: float = clampf((80.0 - slow.get(cell, FAR)) / 35.0, 0.0, 1.0)
			if absf(map.seen(cell) - expected) > CLOSE:
				wrong += 1
			if expected > 0.0 and expected < 1.0:
				partly += 1
	return report(wrong == 0 and went_back == 0 and unreported == 0 and partly > 0,
			("%d places in a random cave: %d cells differ from the distances worked out again from all of them, "
			+ "%d went back, %d changed without saying (expected 0); %d cells partly seen")
			% [walked.size(), wrong, went_back, unreported, partly])


func _check_save_and_restore() -> bool:
	var map: MapDiscovery = _discovery_of(CORRIDOR)
	map.walk_to(Vector2i(1, 1))
	var written: String = var_to_str(map.to_save())
	var restored: MapDiscovery = _discovery_of(CORRIDOR)
	var taken: bool = restored.from_save(str_to_var(written))
	var same: bool = _all_seen(restored) == _all_seen(map)
	map.walk_to(Vector2i(20, 1))
	restored.walk_to(Vector2i(20, 1))
	var same_after: bool = _all_seen(restored) == _all_seen(map)
	return report(taken and same and same_after,
			"saved and restored, taken %s, the same map %s, and the same after walking on %s (%d characters)"
			% [taken, same, same_after, written.length()])


func _check_what_a_save_may_not_do() -> bool:
	var map: MapDiscovery = _discovery_of(CORRIDOR)
	map.walk_to(Vector2i(1, 1))
	var saved: Dictionary = map.to_save()
	var taken: Array[bool] = []
	var left_empty: bool = true
	var moved: Dictionary = saved.duplicate()
	moved["origin"] = Vector2i(3, 3)
	var short: Dictionary = saved.duplicate()
	short["steps"] = PackedByteArray([1, 2, 3]).compress(MapDiscovery.COMPRESSION)
	var untyped: Dictionary = saved.duplicate()
	untyped["steps"] = "nothing"
	for bad: Dictionary in [{}, moved, short, untyped]:
		var other: MapDiscovery = _discovery_of(CORRIDOR)
		taken.append(other.from_save(bad))
		left_empty = left_empty and _highest(_all_seen(other)) == 0.0
	var other_level: MapDiscovery = _discovery_of(TWO_ROOMS)
	taken.append(other_level.from_save(saved))
	left_empty = left_empty and _highest(_all_seen(other_level)) == 0.0
	var walled: PackedStringArray = CORRIDOR.duplicate()
	walled[1] = "#a..#........................#"
	var changed_level: MapDiscovery = _discovery_of(walled)
	var same_size: bool = changed_level.from_save(saved)
	var in_the_new_rock: float = changed_level.seen(Vector2i(4, 1))
	return report(not taken.has(true) and left_empty and same_size and in_the_new_rock == 0.0,
			("an empty save, one of another place, a short one, a broken one and another level's: taken %s "
			+ "(expected none), maps left empty %s; a cell that is rock now %.2f (expected 0)")
			% [taken, left_empty, in_the_new_rock])


func _check_a_save_from_before_a_passage() -> bool:
	var before: MapDiscovery = _discovery_of(TWO_ROOMS)
	before.walk_to(Vector2i(1, 1))
	var opened: MapDiscovery = _discovery_of(ROOMS_JOINED_BELOW)
	var taken: bool = opened.from_save(before.to_save())
	var fresh: MapDiscovery = _discovery_of(ROOMS_JOINED_BELOW)
	fresh.walk_to(Vector2i(1, 1))
	var same: bool = _all_seen(opened) == _all_seen(fresh)
	var past: float = opened.seen(Vector2i(6, 3))
	var shown: float = fresh.seen(Vector2i(6, 3))
	return report(taken and same and shown > 0.0,
			("a save from before a passage was opened, taken %s: past it %.2f (expected %.2f), and all as if he "
			+ "had walked there today %s") % [taken, past, shown, same])


func _discovery_of(rows: PackedStringArray) -> MapDiscovery:
	var tiles: TileMapLayer = DrawnTiles.tiles_of(rows)
	var map: MapDiscovery = MapDiscovery.new(RockMap.new(tiles))
	tiles.free()
	return map


func _random_cave() -> PackedStringArray:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = CAVE_SEED
	var rows: PackedStringArray = []
	for y: int in CAVE_SIZE.y:
		var row: String = ""
		for x: int in CAVE_SIZE.x:
			var edge: bool = x == 0 or y == 0 or x == CAVE_SIZE.x - 1 or y == CAVE_SIZE.y - 1
			row += DrawnTiles.ROCK_MARK if edge or rng.randf() < CAVE_ROCK_SHARE else "."
		rows.append(row)
	return rows


func _slow_steps(rows: PackedStringArray, from: Array[Vector2i]) -> Dictionary[Vector2i, int]:
	var steps: Dictionary[Vector2i, int] = {}
	for cell: Vector2i in from:
		steps[cell] = 0
	var changing: bool = true
	while changing:
		changing = false
		for y: int in range(1, rows.size() - 1):
			for x: int in range(1, rows[y].length() - 1):
				if rows[y][x] == DrawnTiles.ROCK_MARK:
					continue
				var best: int = steps.get(Vector2i(x, y), FAR)
				for way: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1),
						Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
					if rows[y + way.y][x] == DrawnTiles.ROCK_MARK or rows[y][x + way.x] == DrawnTiles.ROCK_MARK:
						continue
					var length: int = MapDiscovery.STRAIGHT if way.x == 0 or way.y == 0 else MapDiscovery.DIAGONAL
					best = mini(best, int(steps.get(Vector2i(x, y) + way, FAR)) + length)
				if best < int(steps.get(Vector2i(x, y), FAR)):
					steps[Vector2i(x, y)] = best
					changing = true
	return steps


func _all_seen(map: MapDiscovery) -> PackedFloat32Array:
	return _seen_in(map, Rect2i(map.origin, map.size))


func _seen_in(map: MapDiscovery, area: Rect2i) -> PackedFloat32Array:
	var values: PackedFloat32Array = []
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			values.append(map.seen(Vector2i(x, y)))
	return values


func _highest(values: PackedFloat32Array) -> float:
	var highest: float = 0.0
	for value: float in values:
		highest = maxf(highest, value)
	return highest
