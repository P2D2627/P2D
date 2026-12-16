extends RefCounted

const UNSEEN: int = 255
const STRAIGHT: int = 5
const DIAGONAL: int = 7
const DEFAULT_REACH: int = 16
const DEFAULT_FADE: int = 7
const MAX_REACH: int = 50
const COMPRESSION: FileAccess.CompressionMode = FileAccess.COMPRESSION_FASTLZ
const ORIGIN_KEY: String = "origin"
const SIZE_KEY: String = "size"
const ROCKS_KEY: String = "rocks"
const STEPS_KEY: String = "steps"

var origin: Vector2i = Vector2i.ZERO
var size: Vector2i = Vector2i.ZERO
var _rock: PackedByteArray = PackedByteArray()
var _steps: PackedByteArray = PackedByteArray()
var _reach: int = DEFAULT_REACH * STRAIGHT
var _fade: int = DEFAULT_FADE * STRAIGHT
var _rocks_mark: int = 0


func _init(rocks: RockMap, reach: int = DEFAULT_REACH, fade: int = DEFAULT_FADE) -> void:
	origin = rocks.origin
	size = rocks.size
	_rock = rocks.get_cells()
	_steps.resize(_rock.size())
	_steps.fill(UNSEEN)
	_reach = clampi(reach, 1, MAX_REACH) * STRAIGHT
	_fade = clampi(fade, 1, MAX_REACH) * STRAIGHT
	_rocks_mark = hash([_rock, _reach])


func walk_to(cell: Vector2i) -> PackedInt32Array:
	var changed: PackedInt32Array = PackedInt32Array()
	var at: Vector2i = cell - origin
	if at.x < 0 or at.y < 0 or at.x >= size.x or at.y >= size.y:
		return changed
	var start: int = at.y * size.x + at.x
	if _rock[start] == RockMap.ROCK or _steps[start] == 0:
		return changed
	_steps[start] = 0
	changed.append(start)
	_spread(changed)
	return changed


func seen_at(index: int) -> float:
	var steps: int = _steps[index]
	if steps >= _reach:
		return 0.0
	return minf(float(_reach - steps) / _fade, 1.0)


func seen(cell: Vector2i) -> float:
	var at: Vector2i = cell - origin
	if at.x < 0 or at.y < 0 or at.x >= size.x or at.y >= size.y:
		return 0.0
	return seen_at(at.y * size.x + at.x)


func is_open_at(index: int) -> bool:
	return _rock[index] == RockMap.OPEN


func open_cells() -> PackedInt32Array:
	var cells: PackedInt32Array = PackedInt32Array()
	var index: int = _rock.find(RockMap.OPEN)
	while index >= 0:
		cells.append(index)
		index = _rock.find(RockMap.OPEN, index + 1)
	return cells


func seen_cells() -> PackedInt32Array:
	var cells: PackedInt32Array = PackedInt32Array()
	for index: int in _steps.size():
		if _steps[index] < _reach:
			cells.append(index)
	return cells


func to_save() -> Dictionary:
	return {ORIGIN_KEY: origin, SIZE_KEY: size, ROCKS_KEY: _rocks_mark, STEPS_KEY: _steps.compress(COMPRESSION)}


func from_save(saved: Dictionary) -> bool:
	var saved_origin: Variant = saved.get(ORIGIN_KEY)
	var saved_size: Variant = saved.get(SIZE_KEY)
	var packed: Variant = saved.get(STEPS_KEY)
	if saved_origin is not Vector2i or saved_size is not Vector2i or packed is not PackedByteArray:
		return false
	if saved_origin != origin or saved_size != size or (packed as PackedByteArray).is_empty():
		return false
	var steps: PackedByteArray = (packed as PackedByteArray).decompress(_rock.size(), COMPRESSION)
	if steps.size() != _rock.size():
		return false
	for index: int in steps.size():
		if _rock[index] == RockMap.ROCK:
			steps[index] = UNSEEN
	_steps = steps
	if saved.get(ROCKS_KEY) != _rocks_mark:
		var known: PackedInt32Array = seen_cells()
		_spread(known)
	return true


func _spread(changed: PackedInt32Array) -> void:
	var width: int = size.x
	var last_column: int = width - 1
	var last_row_start: int = _rock.size() - width
	var next: int = 0
	while next < changed.size():
		var index: int = changed[next]
		next += 1
		var column: int = index % width
		if column == 0 or column == last_column or index < width or index >= last_row_start:
			continue
		var straight: int = _steps[index] + STRAIGHT
		if straight > _reach:
			continue
		var left: bool = _rock[index - 1] == RockMap.OPEN
		var right: bool = _rock[index + 1] == RockMap.OPEN
		var up: bool = _rock[index - width] == RockMap.OPEN
		var down: bool = _rock[index + width] == RockMap.OPEN
		if left and _steps[index - 1] > straight:
			_steps[index - 1] = straight
			changed.append(index - 1)
		if right and _steps[index + 1] > straight:
			_steps[index + 1] = straight
			changed.append(index + 1)
		if up and _steps[index - width] > straight:
			_steps[index - width] = straight
			changed.append(index - width)
		if down and _steps[index + width] > straight:
			_steps[index + width] = straight
			changed.append(index + width)
		var diagonal: int = _steps[index] + DIAGONAL
		if diagonal > _reach:
			continue
		if up and left:
			_improve(index - width - 1, diagonal, changed)
		if up and right:
			_improve(index - width + 1, diagonal, changed)
		if down and left:
			_improve(index + width - 1, diagonal, changed)
		if down and right:
			_improve(index + width + 1, diagonal, changed)


func _improve(index: int, steps: int, changed: PackedInt32Array) -> void:
	if _rock[index] == RockMap.OPEN and _steps[index] > steps:
		_steps[index] = steps
		changed.append(index)
