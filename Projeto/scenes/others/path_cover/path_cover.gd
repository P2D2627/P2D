extends CanvasLayer

const LevelStretches := preload("res://scenes/others/path_cover/level_stretches.gd")
const PathRule := preload("res://scenes/others/path_cover/path_rule.gd")
const BUILDER: String = "res://scenes/others/path_cover/builders/build_level_stretches.gd"
const TO_HIS_MIDDLE: Vector2 = Vector2(0.0, -12.0)
const NOWHERE: Vector2i = Vector2i(-10000, -10000)
const MARGIN: int = 4
const GROWTH: int = 32

static var _checked_keys: Dictionary[int, bool] = {}

@export var enabled: bool = true:
	set(value):
		enabled = value
		_turn_on_or_off()
@export_range(0.0, 2.0, 0.05, "suffix:s") var fade_time: float = 0.3
@export_range(1.0, 50.0, 0.5, "suffix:tiles") var jump_tiles: float = 8.0

var _stretches: LevelStretches
var _rule: PathRule
var _tiles: TileMapLayer
var _origin: Vector2i = Vector2i.ZERO
var _man: Node2D
var _gates: Array[Gate] = []
var _cell: Vector2i = NOWHERE
var _shut: int = 0
var _view: Rect2 = Rect2()
var _view_is_cut_to: bool = false
var _view_cells: Array[Vector2i] = []
var _amounts: PackedFloat32Array = PackedFloat32Array()
var _changing: Dictionary[int, bool] = {}
var _shown_image: Image
var _shown: ImageTexture
var _first: Vector2 = Vector2.ZERO
var _texels_per_px: Vector2 = Vector2.ONE
var _corner: Vector2i = NOWHERE
var _mask_is_old: bool = true

@onready var _mask: SubViewport = %Mask
@onready var _mask_rect: ColorRect = %MaskRect
@onready var _mask_material: ShaderMaterial = _mask_rect.material as ShaderMaterial
@onready var _screen_material: ShaderMaterial = (%Screen as ColorRect).material as ShaderMaterial


func _ready() -> void:
	_turn_on_or_off()


func set_up(stretches: LevelStretches, tiles: TileMapLayer, man: Node2D, gates: Array[Gate]) -> void:
	if not _are_of(stretches, tiles, gates):
		push_error("%s is of another rock or other gates, so nothing is covered. Run godot --headless --script %s"
				% [stretches.resource_path, BUILDER])
		return
	_stretches = stretches
	_rule = PathRule.new(stretches)
	_tiles = tiles
	_origin = tiles.get_used_rect().grow(1).position
	_man = man
	_gates = gates
	_amounts.resize(stretches.count + 1)
	_shown_image = Image.create_empty(stretches.count + 1, 1, false, Image.FORMAT_R8)
	_shown = ImageTexture.create_from_image(_shown_image)
	var tile: Vector2 = Vector2(tiles.tile_set.tile_size) * tiles.global_scale
	_first = tiles.to_global(tiles.map_to_local(_origin)) - tile / 2.0
	_texels_per_px = Vector2.ONE * LevelStretches.TEXELS / tile
	_mask_material.set_shader_parameter(&"level", stretches.picture)
	_mask_material.set_shader_parameter(&"shown", _shown)
	_screen_material.set_shader_parameter(&"mask", _mask.get_texture())
	_turn_on_or_off()


func is_on() -> bool:
	return enabled and _rule != null


func amount_of(label: int) -> float:
	return _amounts[label]


func amount_at(point: Vector2) -> float:
	return _amounts[_stretches.label_at(_cell_at(point))] if is_on() else 1.0


func _process(delta: float) -> void:
	var cell: Vector2i = _his_cell()
	var shut: int = _shut_gates()
	var cutscene: CameraCutscene = CameraCutscene.playing_in(get_tree())
	var view: Rect2 = cutscene.get_shown_view() if cutscene != null else Rect2()
	var time: float = delta
	if cell != NOWHERE and (cell != _cell or shut != _shut or view != _view):
		if Vector2(cell - _cell).length() > jump_tiles:
			time = INF
		_cell = cell
		_shut = shut
		if view != _view:
			if cutscene != null:
				_view_is_cut_to = cutscene.is_a_cut()
			if _view_is_cut_to:
				time = INF
			_view = view
			_view_cells = _cells_shown_in(view)
		_look()
	_fade(time)
	_aim()


static func _are_of(stretches: LevelStretches, tiles: TileMapLayer, gates: Array[Gate]) -> bool:
	if _checked_keys.has(stretches.key):
		return true
	var rocks: RockMap = RockMap.new(tiles)
	if LevelStretches.key_of(rocks.get_cells(), rocks.size, LevelStretches.cells_of(gates, rocks)) != stretches.key:
		return false
	_checked_keys[stretches.key] = true
	return true


func _his_cell() -> Vector2i:
	var cell: Vector2i = _cell_at(_man.global_position + TO_HIS_MIDDLE)
	return cell if _stretches.label_at(cell) > 0 else _cell


func _shut_gates() -> int:
	var shut: int = 0
	for index: int in _gates.size():
		if not _gates[index].is_unlocked() and not _gates[index].is_sliding():
			shut |= 1 << index
	return shut


func _cells_shown_in(view: Rect2) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if not view.has_area():
		return cells
	for index: int in _gates.size():
		if view.intersects(_gates[index].shut_rect()):
			cells.append(_rule.side_of_gate(index, _cell))
	if cells.is_empty():
		var middle: Vector2i = _open_cell_nearest_the_middle_of(view)
		if middle != NOWHERE:
			cells.append(middle)
	return cells


func _open_cell_nearest_the_middle_of(view: Rect2) -> Vector2i:
	var low: Vector2i = _cell_at(view.position)
	var high: Vector2i = _cell_at(view.end)
	var middle: Vector2i = _cell_at(view.get_center())
	var nearest: Vector2i = NOWHERE
	for y: int in range(low.y, high.y + 1):
		for x: int in range(low.x, high.x + 1):
			var cell: Vector2i = Vector2i(x, y)
			if _stretches.label_at(cell) > 0 and middle.distance_squared_to(cell) < middle.distance_squared_to(nearest):
				nearest = cell
	return nearest


func _cell_at(point: Vector2) -> Vector2i:
	return _tiles.local_to_map(_tiles.to_local(point)) - _origin


func _look() -> void:
	var shut: Dictionary[int, bool] = {}
	for index: int in _gates.size():
		if _shut & (1 << index) != 0:
			shut[_stretches.gate_labels[index]] = true
	var before: Dictionary[int, bool] = _rule.shown
	var cells: Array[Vector2i] = [_cell]
	cells.append_array(_view_cells)
	_rule.look_from(cells, shut)
	for label: int in before:
		if not _rule.shown.has(label):
			_changing[label] = true
	for label: int in _rule.shown:
		if not before.has(label):
			_changing[label] = true


func _fade(time: float) -> void:
	if _changing.is_empty():
		return
	var step: float = time / fade_time if fade_time > 0.0 else INF
	for label: int in _changing.keys():
		var target: float = 1.0 if _rule.shown.has(label) else 0.0
		_amounts[label] = move_toward(_amounts[label], target, step)
		_shown_image.set_pixel(label, 0, Color(smoothstep(0.0, 1.0, _amounts[label]), 0.0, 0.0))
		if _amounts[label] == target:
			_changing.erase(label)
	_shown.update(_shown_image)
	_mask_is_old = true


func _aim() -> void:
	var canvas: Transform2D = get_viewport().canvas_transform
	var start: Vector2 = (canvas.affine_inverse().origin - _first) * _texels_per_px
	var span: Vector2 = get_viewport().get_visible_rect().size / canvas.get_scale() * _texels_per_px
	var corner: Vector2i = Vector2i(start.floor()) - Vector2i(MARGIN, MARGIN)
	_fit_the_mask(Vector2i(span.ceil()) + Vector2i.ONE * (2 * MARGIN + 1))
	_screen_material.set_shader_parameter(&"start", start - Vector2(corner))
	_screen_material.set_shader_parameter(&"span", span)
	if corner == _corner and not _mask_is_old:
		return
	_corner = corner
	_mask_is_old = false
	_mask_material.set_shader_parameter(&"corner", Vector2(corner))
	_mask.render_target_update_mode = SubViewport.UPDATE_ONCE


func _fit_the_mask(needed: Vector2i) -> void:
	if needed.x <= _mask.size.x and needed.y <= _mask.size.y:
		return
	_mask.size = _mask.size.max(Vector2i((Vector2(needed) / GROWTH).ceil()) * GROWTH)
	_mask_rect.size = _mask.size
	_mask_material.set_shader_parameter(&"cells", Vector2(_mask.size))
	_screen_material.set_shader_parameter(&"cells", Vector2(_mask.size))
	_mask_is_old = true


func _turn_on_or_off() -> void:
	visible = is_on()
	set_process(is_on())
