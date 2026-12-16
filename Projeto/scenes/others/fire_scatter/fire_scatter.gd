extends RefCounted

const Rules := preload("res://scenes/others/fire_scatter/fire_scatter_rules.gd")


class Spot:
	var at := Vector2.ZERO
	var cell := Vector2i.ZERO
	var kind: int = 0
	var share: float = 1.0
	var wall_side: int = 0
	var leads: bool = true
	var lit: bool = false


var _rules: Rules
var _tile: float = 1.0
var _kind_sinks: PackedFloat64Array
var _rng := RandomNumberGenerator.new()
var _solid: Dictionary[Vector2i, bool] = {}
var _by_spikes: Dictionary[Vector2i, bool] = {}
var _start := Vector2i.ZERO
var _spots: Array[Spot] = []
var _taken: Dictionary[Vector2i, Array] = {}
var _bucket: int = 1


func _init(rules: Rules, tile_size: int, kind_sinks: PackedFloat64Array) -> void:
	_rules = rules
	_tile = float(tile_size)
	_kind_sinks = kind_sinks
	_bucket = maxi(ceili(rules.group_gap.x), 1)


func avoid_spikes(base: Vector2i, width_tiles: int) -> void:
	var reach: int = ceili(float(width_tiles) * 0.5) + _rules.spike_margin
	for dx: int in range(-reach, reach + 1):
		_by_spikes[base + Vector2i(dx, 0)] = true


func scatter(solid: Dictionary[Vector2i, bool], map_top: int, start: Vector2i) -> Array[Spot]:
	_solid = solid
	_start = start
	_rng.seed = _rules.random_seed
	_spots = []
	_taken.clear()
	var floors: Array[Vector2i] = []
	for cell: Vector2i in solid:
		if cell.y - _rules.open_above >= map_top and _is_open_floor(cell) and not _by_spikes.has(cell):
			floors.append(cell)
	for run: Rect2i in _runs_of(floors):
		_scatter_on_run(run.position, Vector2i.RIGHT, run.size.x, 0)
	if _rules.on_walls:
		for side: int in [-1, 1]:
			for run: Rect2i in _wall_runs(side):
				_scatter_on_run(Vector2i(run.position.y, run.position.x), Vector2i.DOWN, run.size.x, side)
	_choose_lit()
	return _spots


func _scatter_on_run(first: Vector2i, along: Vector2i, length: int, wall_side: int) -> void:
	var placed: Array[Spot] = []
	var last: float = float(length - 1)
	var gap: Vector2 = _rules.group_gap
	var at: float = _rng.randf_range(0.0, (gap.x + gap.y) * 0.5)
	while at <= last:
		var cell: Vector2i = first + along * roundi(at)
		if Vector2(cell - _start).length() >= _rules.start_gap and not _is_near(cell, gap.x):
			_add_group(first, along, last, at, wall_side, placed)
		at += _rng.randf_range(gap.x, gap.y)
	for spot: Spot in placed:
		_take(spot)


func _add_group(first: Vector2i, along: Vector2i, last: float, at: float, wall_side: int,
		into: Array[Spot]) -> void:
	var share: float = _rng.randf_range(_rules.size_range.x, _rules.size_range.y)
	into.append(_spot(first, along, at, share, wall_side, true))
	var direction: float = 1.0 if _rng.randf() < 0.5 else -1.0
	for _companion: int in _rng.rand_weighted(_rules.group_weights):
		var reach: float = _rng.randf_range(_rules.companion_reach.x, _rules.companion_reach.y)
		var beside: float = at + direction * reach
		if beside < 0.0 or beside > last:
			beside = at - direction * reach
		direction = -direction
		if beside < 0.0 or beside > last:
			continue
		var smaller: float = share * _rng.randf_range(_rules.companion_size.x, _rules.companion_size.y)
		into.append(_spot(first, along, beside, smaller, wall_side, false))


func _spot(first: Vector2i, along: Vector2i, at: float, share: float, wall_side: int, leads: bool) -> Spot:
	var spot := Spot.new()
	spot.kind = _rng.randi_range(0, _kind_sinks.size() - 1)
	spot.share = share
	spot.wall_side = wall_side
	spot.leads = leads
	spot.cell = first + along * roundi(at)
	var centre: Vector2 = (Vector2(first) + Vector2.ONE * 0.5) * _tile + Vector2(along) * at * _tile
	var sink: float = _kind_sinks[spot.kind] * share + _rules.sink_margin
	if wall_side == 0:
		spot.at = centre - Vector2(0.0, _tile * 0.5 - sink)
	else:
		spot.at = centre + Vector2(float(wall_side) * (_tile * 0.5 - sink), 0.0)
	return spot


func _choose_lit() -> void:
	var leaders: Array[Spot] = []
	for spot: Spot in _spots:
		if spot.leads and spot.wall_side == 0:
			leaders.append(spot)
	leaders.sort_custom(func(a: Spot, b: Spot) -> bool: return a.at.x < b.at.x)
	var spacing: float = _rules.lit_spacing * _tile
	var lit: Array[Vector2] = []
	for spot: Spot in leaders:
		spot.lit = true
		for other: Vector2 in lit:
			if other.distance_to(spot.at) < spacing:
				spot.lit = false
				break
		if spot.lit:
			lit.append(spot.at)


func _wall_runs(side: int) -> Array[Rect2i]:
	var faces: Array[Vector2i] = []
	for cell: Vector2i in _solid:
		if _is_wall_face(cell, side) and _is_wall_face(cell + Vector2i.UP, side) \
				and _is_wall_face(cell + Vector2i.DOWN, side) and _faces_tunnel(cell, side):
			faces.append(Vector2i(cell.y, cell.x))
	return _runs_of(faces)


func _is_wall_face(cell: Vector2i, side: int) -> bool:
	if not _solid.has(cell):
		return false
	for k: int in range(1, _rules.wall_open + 1):
		if _solid.has(cell + Vector2i(side * k, 0)):
			return false
	return true


func _faces_tunnel(cell: Vector2i, side: int) -> bool:
	for k: int in range(_rules.wall_open + 1, _rules.tunnel_max_width + 1):
		if _solid.has(cell + Vector2i(side * k, 0)):
			return true
	return false


func _is_open_floor(cell: Vector2i) -> bool:
	if not _solid.has(cell):
		return false
	for k: int in range(1, _rules.open_above + 1):
		if _solid.has(cell + Vector2i.UP * k):
			return false
	return true


func _is_near(cell: Vector2i, distance: float) -> bool:
	var home: Vector2i = _bucket_of(cell)
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			for other: Vector2i in _taken.get(home + Vector2i(dx, dy), []):
				if Vector2(cell - other).length() < distance:
					return true
	return false


func _take(spot: Spot) -> void:
	_spots.append(spot)
	var home: Vector2i = _bucket_of(spot.cell)
	if not _taken.has(home):
		_taken[home] = []
	_taken[home].append(spot.cell)


func _bucket_of(cell: Vector2i) -> Vector2i:
	return Vector2i(floori(float(cell.x) / _bucket), floori(float(cell.y) / _bucket))


static func _runs_of(cells: Array[Vector2i]) -> Array[Rect2i]:
	var sorted: Array[Vector2i] = cells.duplicate()
	sorted.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	var runs: Array[Rect2i] = []
	var start: int = 0
	for k: int in range(1, sorted.size() + 1):
		if k < sorted.size() and sorted[k].y == sorted[k - 1].y and sorted[k].x == sorted[k - 1].x + 1:
			continue
		runs.append(Rect2i(sorted[start], Vector2i(k - start, 1)))
		start = k
	return runs
