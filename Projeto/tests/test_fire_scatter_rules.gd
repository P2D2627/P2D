extends "res://tests/support/base_test.gd"

const FireScatterScript = preload("res://scenes/others/fire_scatter/fire_scatter.gd")
const TILE: int = 48
const KIND_SINKS: PackedFloat64Array = [10.0, 30.0]
const MAP_TOP: int = 0
const FLOOR_ROW: int = 10
const FLOOR_LENGTH: int = 400
const ROOF_FROM: int = 300
const ROOF_ROW: int = 8
const START := Vector2i(0, FLOOR_ROW - 1)
const SPIKES_AT := Vector2i(200, FLOOR_ROW)
const SPIKES_WIDTH: int = 40
const LEFT_WALL: int = 10
const RIGHT_WALL: int = 20
const LONE_WALL: int = 100
const WALL_HEIGHT: int = 60
const PLACE_SLACK: float = 0.01

var _failed: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_floors_only_where_open()
	_start_and_spikes_kept_free()
	_walls_only_in_tunnels()
	_walls_only_when_asked()
	_sunk_by_the_thin_base()
	_big_light_spread_out()
	_groups_follow_the_weights()
	_same_seed_same_fires()
	quit(1 if _failed else 0)


func _floors_only_where_open() -> void:
	var rules := FireScatterScript.Rules.new()
	var spots: Array[FireScatterScript.Spot] = _scatter(_floor_map(), rules, false)
	var open_floor: int = 0
	var under_roof: int = 0
	var on_roof: int = 0
	var wrong := PackedStringArray()
	for spot: FireScatterScript.Spot in spots:
		if spot.cell.y == FLOOR_ROW and spot.cell.x < ROOF_FROM:
			open_floor += 1
		elif spot.cell.y == FLOOR_ROW:
			under_roof += 1
		elif spot.cell.y == ROOF_ROW:
			on_roof += 1
		else:
			wrong.append(str(spot.cell))
		if spot.wall_side != 0:
			wrong.append("%s on a wall" % spot.cell)
	_check(open_floor > 0 and on_roof > 0 and under_roof == 0 and wrong.is_empty(),
			"fires lie on the open floor (%d) and on the slab's top (%d), none under the slab %d rows up (%d)%s"
			% [open_floor, on_roof, FLOOR_ROW - ROOF_ROW, under_roof, _listed(wrong)])


func _start_and_spikes_kept_free() -> void:
	var rules := FireScatterScript.Rules.new()
	var reach: int = ceili(SPIKES_WIDTH * 0.5) + rules.spike_margin
	var free := _spots_near(_scatter(_floor_map(), rules, true), reach)
	var control := _spots_near(_scatter(_floor_map(), rules, false), reach)
	_check(free.y == 0 and control.y > 0,
			"no fire within %d tiles of the spikes' middle (%d; %d without the spikes)" % [reach, free.y, control.y])
	var gapless := FireScatterScript.Rules.new()
	gapless.start_gap = 0
	var near_start := _spots_near(_scatter(_floor_map(), gapless, false), reach)
	_check(free.x == 0 and near_start.x > 0,
			"no fire within %d tiles of the start (%d; %d with no gap)" % [rules.start_gap, free.x, near_start.x])


func _spots_near(spots: Array[FireScatterScript.Spot], reach: int) -> Vector2i:
	var counts := Vector2i.ZERO
	var gap: int = FireScatterScript.Rules.new().start_gap
	for spot: FireScatterScript.Spot in spots:
		counts.x += 1 if Vector2(spot.cell - START).length() < gap else 0
		counts.y += 1 if spot.cell.y == SPIKES_AT.y and absi(spot.cell.x - SPIKES_AT.x) <= reach else 0
	return counts


func _walls_only_in_tunnels() -> void:
	var spots: Array[FireScatterScript.Spot] = _scatter(_walls_map(), FireScatterScript.Rules.new(), false)
	var facing_right: int = 0
	var facing_left: int = 0
	var wrong := PackedStringArray()
	for spot: FireScatterScript.Spot in spots:
		if spot.cell.x == LEFT_WALL and spot.wall_side == 1:
			facing_right += 1
		elif spot.cell.x == RIGHT_WALL and spot.wall_side == -1:
			facing_left += 1
		else:
			wrong.append("%s side %d" % [spot.cell, spot.wall_side])
		if spot.cell.y < 1 or spot.cell.y > WALL_HEIGHT - 2:
			wrong.append("%s at a wall's end" % spot.cell)
	_check(facing_right > 0 and facing_left > 0 and wrong.is_empty(),
			"fires lie on both walls of the tunnel, facing into it (%d and %d), none on the lone column nor the outer sides%s"
			% [facing_right, facing_left, _listed(wrong)])


func _walls_only_when_asked() -> void:
	var on := FireScatterScript.Rules.new()
	var off := FireScatterScript.Rules.new()
	off.on_walls = false
	var walls_on: int = _scatter(_walls_map(), on, false).size()
	var walls_off: int = _scatter(_walls_map(), off, false).size()
	var floors_on: String = _describe(_scatter(_floor_map(), on, true))
	var floors_off: String = _describe(_scatter(_floor_map(), off, true))
	_check(walls_on > 0 and walls_off == 0 and not floors_off.is_empty() and floors_off == floors_on,
			"with on_walls off, no fire lies on the tunnel's walls (%d; %d with it on), and the floors keep the same fires"
			% [walls_off, walls_on])


func _sunk_by_the_thin_base() -> void:
	var rules := FireScatterScript.Rules.new()
	var spots: Array[FireScatterScript.Spot] = _scatter(_floor_map(), rules, false)
	spots.append_array(_scatter(_walls_map(), rules, false))
	var kinds: Dictionary[int, bool] = {}
	var wrong := PackedStringArray()
	for spot: FireScatterScript.Spot in spots:
		kinds[spot.kind] = true
		var sink: float = KIND_SINKS[spot.kind] * spot.share + rules.sink_margin
		var expected: float
		var placed: float
		var across: float
		match spot.wall_side:
			0:
				expected = spot.cell.y * TILE + sink
				placed = spot.at.y
				across = absf(spot.at.x - (spot.cell.x + 0.5) * TILE)
			1:
				expected = (spot.cell.x + 1) * TILE - sink
				placed = spot.at.x
				across = absf(spot.at.y - (spot.cell.y + 0.5) * TILE)
			_:
				expected = spot.cell.x * TILE + sink
				placed = spot.at.x
				across = absf(spot.at.y - (spot.cell.y + 0.5) * TILE)
		if absf(placed - expected) > PLACE_SLACK or across > TILE * 0.5 + PLACE_SLACK:
			wrong.append("%s at %s" % [spot.cell, spot.at])
	_check(kinds.size() == KIND_SINKS.size() and wrong.is_empty(),
			"each of %d fires sits in its tile, sunk into the rock by its sheet's thin base at its size, from %d sheets%s"
			% [spots.size(), kinds.size(), _listed(wrong)])


func _big_light_spread_out() -> void:
	var rules := FireScatterScript.Rules.new()
	var spots: Array[FireScatterScript.Spot] = _scatter(_floor_map(), rules, false)
	var spacing: float = rules.lit_spacing * TILE
	var lit: Array[Vector2] = []
	var wrong := PackedStringArray()
	for spot: FireScatterScript.Spot in spots:
		if spot.lit and (not spot.leads or spot.wall_side != 0):
			wrong.append("%s lit beside another" % spot.cell)
		if spot.lit:
			lit.append(spot.at)
	var closest: float = INF
	for a: int in lit.size():
		for b: int in range(a + 1, lit.size()):
			closest = minf(closest, lit[a].distance_to(lit[b]))
	for spot: FireScatterScript.Spot in spots:
		if spot.leads and not spot.lit and not lit.any(func(at: Vector2) -> bool: return at.distance_to(spot.at) < spacing):
			wrong.append("%s dark and far" % spot.cell)
	var close := FireScatterScript.Rules.new()
	close.lit_spacing = 1.0
	var close_lit: int = _scatter(_floor_map(), close, false).filter(
			func(spot: FireScatterScript.Spot) -> bool: return spot.lit).size()
	var walls_lit: int = _scatter(_walls_map(), rules, false).filter(
			func(spot: FireScatterScript.Spot) -> bool: return spot.lit).size()
	_check(lit.size() > 1 and closest >= spacing and close_lit > lit.size() and walls_lit == 0 and wrong.is_empty(),
			"%d first fires of floor groups carry the big light, none closer than %.0f px (closest %.0f), every other first fire within reach of one; %d at 1 tile apart, %d on walls%s"
			% [lit.size(), spacing, closest, close_lit, walls_lit, _listed(wrong)])


func _groups_follow_the_weights() -> void:
	var alone := FireScatterScript.Rules.new()
	alone.group_weights = PackedFloat32Array([1.0, 0.0, 0.0])
	var threes := FireScatterScript.Rules.new()
	threes.group_weights = PackedFloat32Array([0.0, 0.0, 1.0])
	var single: Array[FireScatterScript.Spot] = _scatter(_floor_map(), alone, false)
	var grouped: Array[FireScatterScript.Spot] = _scatter(_floor_map(), threes, false)
	var single_companions: int = single.filter(func(spot: FireScatterScript.Spot) -> bool: return not spot.leads).size()
	var companions: int = grouped.filter(func(spot: FireScatterScript.Spot) -> bool: return not spot.leads).size()
	var leaders: int = grouped.size() - companions
	var rules := FireScatterScript.Rules.new()
	var smallest: float = rules.size_range.x * rules.companion_size.x
	var largest: float = rules.size_range.y * rules.companion_size.y
	var wrong := PackedStringArray()
	for spot: FireScatterScript.Spot in grouped:
		var low: float = rules.size_range.x if spot.leads else smallest
		var high: float = rules.size_range.y if spot.leads else largest
		if spot.share < low - PLACE_SLACK or spot.share > high + PLACE_SLACK:
			wrong.append("%s share %.3f" % [spot.cell, spot.share])
	_check(single_companions == 0 and companions > leaders and companions <= leaders * 2 and wrong.is_empty(),
			"groups of one have no companions (%d); groups of three have %d companions for %d first fires, each within its size%s"
			% [single_companions, companions, leaders, _listed(wrong)])


func _same_seed_same_fires() -> void:
	var rules := FireScatterScript.Rules.new()
	var first: String = _describe(_scatter(_floor_map(), rules, true))
	var again: String = _describe(_scatter(_floor_map(), rules, true))
	var other_seed := FireScatterScript.Rules.new()
	other_seed.random_seed = rules.random_seed + 1
	var other: String = _describe(_scatter(_floor_map(), other_seed, true))
	_check(first == again and first != other, "the same seed gives the same fires, another seed others")


func _scatter(solid: Dictionary[Vector2i, bool], rules: FireScatterScript.Rules, spikes: bool) -> Array[FireScatterScript.Spot]:
	var scatter := FireScatterScript.new(rules, TILE, KIND_SINKS)
	if spikes:
		scatter.avoid_spikes(SPIKES_AT, SPIKES_WIDTH)
	return scatter.scatter(solid, MAP_TOP, START)


func _floor_map() -> Dictionary[Vector2i, bool]:
	var solid: Dictionary[Vector2i, bool] = {}
	for x: int in FLOOR_LENGTH:
		for y: int in range(FLOOR_ROW, FLOOR_ROW + 3):
			solid[Vector2i(x, y)] = true
		if x >= ROOF_FROM:
			solid[Vector2i(x, ROOF_ROW)] = true
	return solid


func _walls_map() -> Dictionary[Vector2i, bool]:
	var solid: Dictionary[Vector2i, bool] = {}
	for y: int in WALL_HEIGHT:
		for x: int in [LEFT_WALL, RIGHT_WALL, LONE_WALL]:
			solid[Vector2i(x, y)] = true
	return solid


func _describe(spots: Array[FireScatterScript.Spot]) -> String:
	var lines := PackedStringArray()
	for spot: FireScatterScript.Spot in spots:
		lines.append("%s %s %d %.4f %d %s %s" % [spot.cell, spot.at, spot.kind, spot.share, spot.wall_side,
				spot.leads, spot.lit])
	return "\n".join(lines)


func _listed(wrong: PackedStringArray) -> String:
	return "" if wrong.is_empty() else "; %d wrong, the first: %s" % [wrong.size(), ", ".join(wrong.slice(0, 6))]


func _check(passed: bool, what: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", what])
	_failed = _failed or not passed
