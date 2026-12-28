extends RefCounted

const ISLAND_CELLS: int = 12
const SPECK_CELLS: int = 24
const PASSAGE_CELLS: int = 6
const OPENING_SHARE: float = 0.5
const DETOUR_SHARE: float = 1.15
const DETOUR_SLACK: float = 3.0
const STEP: int = 10000
const DIAGONAL_STEP: int = 14142
const MAX_SIDE: int = 1023
const DIRECTIONS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 1),
	Vector2i(1, 2), Vector2i(2, 1), Vector2i(-1, 2), Vector2i(-2, 1),
]

var size: Vector2i = Vector2i.ZERO
var labels: PackedInt32Array = PackedInt32Array()
var count: int = 0
var gate_labels: PackedInt32Array = PackedInt32Array()

var _rock: PackedByteArray = PackedByteArray()
var _cells: Dictionary[int, PackedInt32Array] = {}
var _borders: Dictionary[int, Dictionary] = {}
var _passages: Dictionary[Vector4i, bool] = {}
var _walked: PackedInt32Array = PackedInt32Array()
var _walk_marks: PackedInt32Array = PackedInt32Array()
var _walk_mark: int = 0


func _init(rock: PackedByteArray, grid_size: Vector2i, gates: Array[Rect2i] = []) -> void:
	assert(rock.size() == grid_size.x * grid_size.y, "StretchSplitter: one byte for each cell.")
	assert(grid_size.x <= MAX_SIDE and grid_size.y <= MAX_SIDE, "StretchSplitter: the grid is too big.")
	_rock = rock
	size = grid_size
	labels.resize(rock.size())
	_walked.resize(rock.size())
	_walk_marks.resize(rock.size())
	_cover_with_rectangles(_space_inside())
	_find_cells_and_borders()
	_join_the_specks()
	_join_what_sees_itself()
	_number()
	_cut_at(gates)
	_cells.clear()
	_borders.clear()
	_passages.clear()


func links() -> PackedInt32Array:
	var found: Dictionary[Vector2i, bool] = {}
	for step: int in [1, size.x]:
		for cell: int in labels.size() - step:
			var a: int = labels[cell]
			var b: int = labels[cell + step]
			if a != b and a > 0 and b > 0:
				found[Vector2i(mini(a, b), maxi(a, b))] = true
	var pairs: Array[Vector2i] = found.keys()
	pairs.sort()
	var flat: PackedInt32Array = PackedInt32Array()
	for pair: Vector2i in pairs:
		flat.append(pair.x)
		flat.append(pair.y)
	return flat


func _space_inside() -> PackedByteArray:
	var space: PackedByteArray = PackedByteArray()
	space.resize(_rock.size())
	var kinds: PackedInt32Array = PackedInt32Array()
	kinds.resize(_rock.size())
	for cell: int in _rock.size():
		kinds[cell] = 1 if _rock[cell] == RockMap.ROCK else 2
		space[cell] = 1 if _rock[cell] == RockMap.OPEN else 0
	assert(kinds[0] == 2, "StretchSplitter: the grid needs a ring of open cells around the level.")
	for cell: int in _take_piece(kinds, 0):
		space[cell] = 0
	for cell: int in kinds.size():
		if kinds[cell] != 1:
			continue
		var piece: PackedInt32Array = _take_piece(kinds, cell)
		if piece.size() <= ISLAND_CELLS:
			for part: int in piece:
				space[part] = 1
	return space


func _take_piece(kinds: PackedInt32Array, from: int) -> PackedInt32Array:
	var kind: int = kinds[from]
	var width: int = size.x
	var piece: PackedInt32Array = PackedInt32Array([from])
	kinds[from] = 0
	var head: int = 0
	while head < piece.size():
		var cell: int = piece[head]
		head += 1
		var x: int = cell % width
		if x > 0 and kinds[cell - 1] == kind:
			kinds[cell - 1] = 0
			piece.append(cell - 1)
		if x < width - 1 and kinds[cell + 1] == kind:
			kinds[cell + 1] = 0
			piece.append(cell + 1)
		if cell >= width and kinds[cell - width] == kind:
			kinds[cell - width] = 0
			piece.append(cell - width)
		if cell + width < kinds.size() and kinds[cell + width] == kind:
			kinds[cell + width] = 0
			piece.append(cell + width)
	return piece


func _cover_with_rectangles(free: PackedByteArray) -> void:
	var left: int = free.count(1)
	while left > 0:
		var rectangles: PackedInt64Array = _rectangles_in(free)
		rectangles.sort()
		for index: int in range(rectangles.size() - 1, -1, -1):
			var packed: int = rectangles[index]
			var from: int = ((packed >> 30) & MAX_SIDE) * size.x + ((packed >> 20) & MAX_SIDE)
			var height: int = (packed >> 10) & MAX_SIDE
			var width: int = packed & MAX_SIDE
			if not _is_free(free, from, width, height):
				continue
			count += 1
			for row: int in height:
				for cell: int in range(from + row * size.x, from + row * size.x + width):
					labels[cell] = count
					free[cell] = 0
			left -= width * height


func _rectangles_in(free: PackedByteArray) -> PackedInt64Array:
	var found: PackedInt64Array = PackedInt64Array()
	var heights: PackedInt32Array = PackedInt32Array()
	heights.resize(size.x + 1)
	var starts: PackedInt32Array = PackedInt32Array()
	starts.resize(size.x + 1)
	var risen: PackedInt32Array = PackedInt32Array()
	risen.resize(size.x + 1)
	for y: int in size.y:
		for x: int in size.x:
			heights[x] = heights[x] + 1 if free[y * size.x + x] == 1 else 0
		var depth: int = 0
		for x: int in size.x + 1:
			var height: int = heights[x]
			var start: int = x
			while depth > 0 and risen[depth - 1] >= height:
				depth -= 1
				start = starts[depth]
				var tall: int = risen[depth]
				if tall > height:
					found.append(((tall * (x - start)) << 40) | ((y - tall + 1) << 30) | (start << 20)
							| (tall << 10) | (x - start))
			if height > 0:
				starts[depth] = start
				risen[depth] = height
				depth += 1
	return found


func _is_free(free: PackedByteArray, from: int, width: int, height: int) -> bool:
	for row: int in height:
		for cell: int in range(from + row * size.x, from + row * size.x + width):
			if free[cell] == 0:
				return false
	return true


func _find_cells_and_borders() -> void:
	for label: int in range(1, count + 1):
		_cells[label] = PackedInt32Array()
		_borders[label] = {}
	for cell: int in labels.size():
		if labels[cell] > 0:
			_cells[labels[cell]].append(cell)
	for step: int in [1, size.x]:
		for cell: int in labels.size() - step:
			var a: int = labels[cell]
			var b: int = labels[cell + step]
			if a != b and a > 0 and b > 0:
				_borders[a][b] = int(_borders[a].get(b, 0)) + 1
				_borders[b][a] = int(_borders[b].get(a, 0)) + 1


func _join(one: int, other: int) -> void:
	var kept: int = one
	var gone: int = other
	if _cells[kept].size() < _cells[gone].size():
		kept = other
		gone = one
	for cell: int in _cells[gone]:
		labels[cell] = kept
	_cells[kept].append_array(_cells[gone])
	_cells.erase(gone)
	var borders: Dictionary = _borders[gone]
	_borders.erase(gone)
	for next: int in borders:
		_borders[next].erase(gone)
		if next != kept:
			_borders[kept][next] = int(_borders[kept].get(next, 0)) + int(borders[next])
			_borders[next][kept] = _borders[kept][next]


func _join_the_specks() -> void:
	while true:
		var speck: int = 0
		for label: int in _cells:
			var cells: int = _cells[label].size()
			if cells < SPECK_CELLS and (speck == 0 or cells < _cells[speck].size()) and _widest_border(label) > 0:
				speck = label
		if speck == 0:
			return
		_join(speck, _widest_border(speck))


func _widest_border(label: int) -> int:
	var widest: int = 0
	for next: int in _borders[label]:
		if (widest == 0 or int(_borders[label][next]) > int(_borders[label][widest])) \
				and not _is_passage_into(label, next):
			widest = next
	return widest


func _is_passage_into(passage: int, room: int) -> bool:
	if _borders[passage].size() < 2 or _cells[passage].size() < PASSAGE_CELLS:
		return false
	var key: Vector4i = Vector4i(passage, room, _cells[passage].size(), _cells[room].size())
	if not _passages.has(key):
		_passages[key] = _opens_narrowly_into(passage, room)
	return _passages[key]


func _opens_narrowly_into(passage: int, room: int) -> bool:
	var across: int = 0
	var down: int = 0
	for cell: int in _cells[passage]:
		if labels[cell + size.x] == room or labels[cell - size.x] == room:
			across += 1
		if labels[cell + 1] == room or labels[cell - 1] == room:
			down += 1
	var first: Vector2i = size
	var last: Vector2i = Vector2i.ZERO
	for cell: int in _cells[room]:
		var place: Vector2i = _place_of(cell)
		first = first.min(place)
		last = last.max(place)
	var extent: Vector2i = last - first + Vector2i.ONE
	if across >= down:
		return across < OPENING_SHARE * extent.x
	return down < OPENING_SHARE * extent.y


func _join_what_sees_itself() -> void:
	var apart: Dictionary[Vector4i, bool] = {}
	while _join_the_widest_pair(apart):
		pass


func _join_the_widest_pair(apart: Dictionary[Vector4i, bool]) -> bool:
	var pairs: PackedInt64Array = PackedInt64Array()
	for a: int in _borders:
		for b: int in _borders[a]:
			if a < b and not apart.has(Vector4i(a, b, _cells[a].size(), _cells[b].size())):
				pairs.append((int(_borders[a][b]) << 40) | (a << 20) | b)
	pairs.sort()
	for index: int in range(pairs.size() - 1, -1, -1):
		var a: int = (pairs[index] >> 20) & 0xfffff
		var b: int = pairs[index] & 0xfffff
		var a_is_smaller: bool = _cells[a].size() < _cells[b].size()
		if not _is_passage_into(a if a_is_smaller else b, b if a_is_smaller else a) and _sees_itself(a, b):
			_join(a, b)
			return true
		apart[Vector4i(a, b, _cells[a].size(), _cells[b].size())] = true
	return false


func _sees_itself(a: int, b: int) -> bool:
	var cells: PackedInt32Array = _cells[a] + _cells[b]
	for from: int in _ends_of(cells):
		var reached: PackedInt32Array = _walk_from(from, a, b)
		if reached.size() < cells.size():
			return false
		var start: Vector2i = _place_of(from)
		for cell: int in reached:
			var away: Vector2i = _place_of(cell) - start
			var straight: float = sqrt(float(away.x * away.x + away.y * away.y))
			if float(_walked[cell]) / STEP > DETOUR_SHARE * straight + DETOUR_SLACK:
				return false
	return true


func _ends_of(cells: PackedInt32Array) -> Array[int]:
	var ends: Dictionary[int, bool] = {}
	for direction: Vector2i in DIRECTIONS:
		var low: int = cells[0]
		var high: int = cells[0]
		var lowest: int = _along(low, direction)
		var highest: int = lowest
		for cell: int in cells:
			var along: int = _along(cell, direction)
			if along < lowest or (along == lowest and cell < low):
				lowest = along
				low = cell
			if along > highest or (along == highest and cell < high):
				highest = along
				high = cell
		ends[low] = true
		ends[high] = true
	return ends.keys()


func _along(cell: int, direction: Vector2i) -> int:
	@warning_ignore("integer_division")
	return (cell % size.x) * direction.x + (cell / size.x) * direction.y


func _walk_from(from: int, a: int, b: int) -> PackedInt32Array:
	_walk_mark += 1
	var mark: int = _walk_mark
	var width: int = size.x
	var reached: PackedInt32Array = PackedInt32Array([from])
	var queue: PackedInt32Array = PackedInt32Array([from])
	_walked[from] = 0
	_walk_marks[from] = mark
	var head: int = 0
	while head < queue.size():
		var cell: int = queue[head]
		head += 1
		var left: bool = labels[cell - 1] == a or labels[cell - 1] == b
		var right: bool = labels[cell + 1] == a or labels[cell + 1] == b
		var up: bool = labels[cell - width] == a or labels[cell - width] == b
		var down: bool = labels[cell + width] == a or labels[cell + width] == b
		var ways: PackedInt32Array = PackedInt32Array()
		if left:
			ways.append(-1)
		if right:
			ways.append(1)
		if up:
			ways.append(-width)
		if down:
			ways.append(width)
		var straight_ways: int = ways.size()
		if up and left:
			ways.append(-width - 1)
		if up and right:
			ways.append(-width + 1)
		if down and left:
			ways.append(width - 1)
		if down and right:
			ways.append(width + 1)
		for index: int in ways.size():
			var next: int = cell + ways[index]
			if index >= straight_ways and labels[next] != a and labels[next] != b:
				continue
			var gone: int = _walked[cell] + (STEP if index < straight_ways else DIAGONAL_STEP)
			if _walk_marks[next] != mark:
				_walk_marks[next] = mark
				reached.append(next)
			elif _walked[next] <= gone:
				continue
			_walked[next] = gone
			queue.append(next)
	return reached


func _number() -> void:
	var numbers: Dictionary[int, int] = {}
	for cell: int in labels.size():
		var label: int = labels[cell]
		if label == 0:
			continue
		if not numbers.has(label):
			numbers[label] = numbers.size() + 1
		labels[cell] = numbers[label]
	count = numbers.size()


func _cut_at(gates: Array[Rect2i]) -> void:
	var before: int = count
	for gate: Rect2i in gates:
		var label: int = 0
		var box: Rect2i = gate.intersection(Rect2i(Vector2i.ZERO, size))
		for y: int in range(box.position.y, box.end.y):
			for x: int in range(box.position.x, box.end.x):
				var cell: int = y * size.x + x
				if labels[cell] == 0 or _rock[cell] == RockMap.ROCK:
					continue
				if label == 0:
					count += 1
					label = count
				labels[cell] = label
		gate_labels.append(label)
	if count > before:
		_number_the_cut_pieces(before)


func _number_the_cut_pieces(before: int) -> void:
	var left: PackedInt32Array = labels.duplicate()
	var met: Dictionary[int, bool] = {}
	for cell: int in left.size():
		var label: int = left[cell]
		if label == 0 or label > before:
			continue
		var piece: PackedInt32Array = _take_piece(left, cell)
		if not met.has(label):
			met[label] = true
			continue
		count += 1
		for part: int in piece:
			labels[part] = count


func _place_of(cell: int) -> Vector2i:
	@warning_ignore("integer_division")
	return Vector2i(cell % size.x, cell / size.x)
