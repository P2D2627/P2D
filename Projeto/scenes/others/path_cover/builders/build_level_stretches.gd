extends SceneTree

const LevelStretches := preload("res://scenes/others/path_cover/level_stretches.gd")
const StretchSplitter := preload("res://scenes/others/path_cover/stretch_splitter.gd")
const StretchReach := preload("res://scenes/others/path_cover/stretch_reach.gd")
const LEVELS: Dictionary[String, String] = {
	"res://scenes/levels/lust/level1_lit.tscn": "res://scenes/levels/lust/level1_stretches.res",
	"res://scenes/levels/gluttony/level2_lit.tscn": "res://scenes/levels/gluttony/level2_stretches.res",
	"res://scenes/levels/greed/level3_lit.tscn": "res://scenes/levels/greed/level3_stretches.res",
}
const FACE_CELLS: float = 1.25
const FADE_CELLS: float = 1.3
const LOOK_CELLS: int = 3

var _stretches: LevelStretches
var _rock: PackedByteArray = PackedByteArray()
var _reach: StretchReach
var _around: PackedInt32Array = PackedInt32Array()
var _looks: Array[PackedInt32Array] = []
var _amounts: Array[PackedInt32Array] = []
var _near_by_row: Array[Dictionary] = []
var _picture_by_row: Array[PackedByteArray] = []
var _lock: Mutex = Mutex.new()


func _initialize() -> void:
	var failed: bool = false
	for path: String in LEVELS:
		var level: Level = (load(path) as PackedScene).instantiate() as Level
		var start: int = Time.get_ticks_msec()
		var stretches: LevelStretches = stretches_of(level)
		level.free()
		var file: String = LEVELS[path]
		var error: Error = ResourceSaver.save(stretches, file, ResourceSaver.FLAG_COMPRESS)
		failed = failed or error != OK
		print("%s: %d stretches, %d links, %d gates, %d numbers in the table, %.1f s, %s" % [file, stretches.count,
				stretches.links.size() / 2.0, stretches.gates.size(), stretches.near.size(),
				(Time.get_ticks_msec() - start) / 1000.0, error_string(error)])
	quit(1 if failed else 0)


func stretches_of(level: Level) -> LevelStretches:
	var rocks: RockMap = RockMap.new(level.get_rock_tiles())
	var rock: PackedByteArray = rocks.get_cells()
	var stretches: LevelStretches = LevelStretches.new()
	stretches.size = rocks.size
	stretches.gates = LevelStretches.cells_of(LevelStretches.gates_in(level), rocks)
	var split: StretchSplitter = StretchSplitter.new(rock, rocks.size, stretches.gates)
	assert(split.count <= LevelStretches.MOST_STRETCHES, "Too many stretches for the picture's 9 bits.")
	stretches.key = LevelStretches.key_of(rock, rocks.size, stretches.gates)
	stretches.count = split.count
	stretches.labels = split.labels
	stretches.links = split.links()
	stretches.gate_labels = split.gate_labels
	_stretches = stretches
	_rock = rock
	_look_along_the_rows()
	_fill_the_table()
	stretches.picture = ImageTexture.create_from_image(_picture())
	return stretches


func _look_along_the_rows() -> void:
	var size: Vector2i = _stretches.size
	_reach = StretchReach.new(_stretches.labels, size)
	_around = StretchReach.padded(_stretches.labels, size, Vector2i(LOOK_CELLS, LOOK_CELLS))
	_looks.clear()
	_amounts.clear()
	for index: int in LevelStretches.TEXELS * LevelStretches.TEXELS:
		_look_from_texel(index)
	_near_by_row.resize(size.y)
	_picture_by_row.resize(size.y)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(_look_along_the_row, size.y))


func _look_along_the_row(y: int) -> void:
	var near: Dictionary[int, PackedInt32Array] = {}
	for cell: int in range(y * _stretches.size.x, (y + 1) * _stretches.size.x):
		if _stretches.labels[cell] > 0:
			near[cell] = _reach.from(cell)
	var picture: PackedByteArray = _picture_of_the_row(y)
	_lock.lock()
	_near_by_row[y] = near
	_picture_by_row[y] = picture
	_lock.unlock()


func _fill_the_table() -> void:
	var known: Dictionary[PackedInt32Array, int] = {PackedInt32Array(): 0}
	var near: PackedInt32Array = PackedInt32Array([0])
	var starts: PackedInt32Array = PackedInt32Array()
	starts.resize(_stretches.labels.size())
	for row: Dictionary in _near_by_row:
		for cell: int in row:
			var around: Array[PackedInt32Array] = []
			for other: int in _reach.touching(cell):
				@warning_ignore("integer_division")
				around.append(_near_by_row[other / _stretches.size.x][other])
			var entries: PackedInt32Array = StretchReach.held(row[cell], around, _stretches.labels[cell])
			if not known.has(entries):
				known[entries] = near.size()
				near.append(entries.size())
				near.append_array(entries)
			starts[cell] = known[entries]
	_stretches.near = near
	_stretches.near_starts = starts


func _picture() -> Image:
	var bytes: PackedByteArray = PackedByteArray()
	for row: PackedByteArray in _picture_by_row:
		bytes.append_array(row)
	var size: Vector2i = _stretches.size * LevelStretches.TEXELS
	return Image.create_from_data(size.x, size.y, false, Image.FORMAT_RG8, bytes)


func _picture_of_the_row(y: int) -> PackedByteArray:
	var texels: int = LevelStretches.TEXELS
	var width: int = _stretches.size.x
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(2 * width * texels * texels)
	for x: int in width:
		var own: int = _stretches.labels[y * width + x]
		if own == 0 and _rock[y * width + x] != RockMap.ROCK:
			continue
		var at: int = (y + LOOK_CELLS) * (width + 2 * LOOK_CELLS) + x + LOOK_CELLS
		for index: int in texels * texels:
			var texel: Vector2i = LevelStretches.texel_of(own, LevelStretches.FULL_AMOUNT) if own > 0 \
					else _nearest_texel(at, _looks[index], _amounts[index])
			@warning_ignore("integer_division")
			var byte: int = 2 * ((index / texels * width + x) * texels + index % texels)
			bytes[byte] = texel.x
			bytes[byte + 1] = texel.y
	return bytes


func _nearest_texel(at: int, looks: PackedInt32Array, amounts: PackedInt32Array) -> Vector2i:
	for index: int in looks.size():
		var label: int = _around[at + looks[index]]
		if label > 0:
			return LevelStretches.texel_of(label, amounts[index])
	return Vector2i.ZERO


func _look_from_texel(index: int) -> void:
	var texels: int = LevelStretches.TEXELS
	@warning_ignore("integer_division")
	var point: Vector2 = (Vector2(index % texels, index / texels) + Vector2(0.5, 0.5)) / texels
	var width: int = _stretches.size.x + 2 * LOOK_CELLS
	var found: Array[Vector3] = []
	for y: int in range(-LOOK_CELLS, LOOK_CELLS + 1):
		for x: int in range(-LOOK_CELLS, LOOK_CELLS + 1):
			var away: float = point.distance_to(point.clamp(Vector2(x, y), Vector2(x + 1, y + 1)))
			if away < FACE_CELLS + FADE_CELLS:
				found.append(Vector3(away, y * width + x, 0.0))
	found.sort()
	var looks: PackedInt32Array = PackedInt32Array()
	var amounts: PackedInt32Array = PackedInt32Array()
	for look: Vector3 in found:
		looks.append(int(look.y))
		amounts.append(roundi(LevelStretches.FULL_AMOUNT * (1.0 - smoothstep(FACE_CELLS, FACE_CELLS + FADE_CELLS, look.x))))
	_looks.append(looks)
	_amounts.append(amounts)
