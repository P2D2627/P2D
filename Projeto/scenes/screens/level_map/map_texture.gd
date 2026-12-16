extends RefCounted

const MapDiscovery := preload("res://scenes/screens/level_map/map_discovery.gd")
const CHANNELS: int = 2
const FULL: float = 255.0
const ARRIVED: float = 0.5 / FULL

var texture: ImageTexture = null
var _discovery: MapDiscovery = null
var _image: Image = null
var _bytes: PackedByteArray = PackedByteArray()
var _shown: PackedFloat32Array = PackedFloat32Array()
var _moving: PackedInt32Array = PackedInt32Array()
var _is_moving: PackedByteArray = PackedByteArray()
var _first_known: Vector2i = Vector2i.MAX
var _last_known: Vector2i = Vector2i.MIN


func _init(discovery: MapDiscovery) -> void:
	_discovery = discovery
	var count: int = discovery.size.x * discovery.size.y
	_bytes.resize(count * CHANNELS)
	_shown.resize(count)
	_is_moving.resize(count)
	for index: int in discovery.open_cells():
		_bytes[index * CHANNELS] = int(FULL)
	for index: int in discovery.seen_cells():
		_show(index, discovery.seen_at(index))
	_image = Image.create_from_data(discovery.size.x, discovery.size.y, false, Image.FORMAT_RG8, _bytes)
	texture = ImageTexture.create_from_image(_image)


func reveal(cells: PackedInt32Array) -> void:
	for index: int in cells:
		if _is_moving[index] == 0:
			_is_moving[index] = 1
			_moving.append(index)


func is_moving() -> bool:
	return not _moving.is_empty()


func shown_at(index: int) -> float:
	return _shown[index]


func advance(share: float) -> void:
	if _moving.is_empty():
		return
	var still_moving: PackedInt32Array = PackedInt32Array()
	for index: int in _moving:
		var target: float = _discovery.seen_at(index)
		var shown: float = lerpf(_shown[index], target, share)
		if target - shown <= ARRIVED:
			shown = target
			_is_moving[index] = 0
		else:
			still_moving.append(index)
		_show(index, shown)
	_moving = still_moving
	_image.set_data(_discovery.size.x, _discovery.size.y, false, Image.FORMAT_RG8, _bytes)
	texture.update(_image)


func get_known() -> Rect2:
	return Rect2(_first_known, _last_known - _first_known + Vector2i.ONE) if _first_known <= _last_known else Rect2()


func _show(index: int, shown: float) -> void:
	if shown > 0.0 and _shown[index] == 0.0:
		@warning_ignore("integer_division")
		var cell: Vector2i = Vector2i(index % _discovery.size.x, index / _discovery.size.x)
		_first_known = _first_known.min(cell)
		_last_known = _last_known.max(cell)
	_shown[index] = shown
	_bytes[index * CHANNELS + 1] = roundi(shown * FULL)
