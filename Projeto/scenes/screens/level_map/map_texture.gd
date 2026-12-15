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


func _show(index: int, shown: float) -> void:
	_shown[index] = shown
	_bytes[index * CHANNELS + 1] = roundi(shown * FULL)
