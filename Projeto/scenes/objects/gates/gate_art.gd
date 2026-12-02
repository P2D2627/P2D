@tool
class_name GateArt
extends Node2D

## The look of a gate: a door of stone blocks in a frame, a post behind it and a pillar in front.

const STILL_CELL: int = 0
## The group of the node a level puts after its man and dogs and before its rock.
const FRONTS_GROUP: StringName = &"gate_fronts"

## The door's drawing: a horizontal sheet of Door Cells, the still door first.
@export var door_sheet: Texture2D
@export_range(1, 64) var door_cells: int = 20
@export_range(0, 63) var opening_first: int = 1
@export_range(1, 64) var opening_count: int = 10
@export_range(0, 63) var closing_first: int = 11
@export_range(1, 64) var closing_count: int = 9
## The frame's layers, cut to the same box as the door's cells, so they line up with it.
@export var frame_back: Texture2D
@export var frame_front: Texture2D

@export_group("Fit")
## The still door in a cell, in the cell's px, measured on the drawing: its width.
@export var door_width_in_cell: float = 117.0
@export var door_height_in_cell: float = 410.0
@export var door_bottom_middle_in_cell: Vector2 = Vector2(120.5, 526.0)

var _door: Sprite2D
var _back: Sprite2D
var _front: Sprite2D
var _tween: Tween
var _sideways: bool = false
## Under the level's Gate Fronts, what holds the door and the front pillar in the art's place.
var _front_root: Node2D


func _ready() -> void:
	_back = _make_layer(frame_back, 1)
	_door = _make_layer(door_sheet, door_cells)
	_front = _make_layer(frame_front, 1)
	if not Engine.is_editor_hint():
		# After the gate builds it, so a trapdoor is known and stays.
		_move_to_the_fronts.call_deferred()


## The holder goes with the art when the art is freed, and only then.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_front_root):
		_front_root.queue_free()


## Fits the art to a gate Size px big whose origin is the middle of its bottom edge.
func build(size: Vector2, sideways: bool) -> void:
	if _door == null:
		return
	_sideways = sideways
	var factor: float = (size.x / door_height_in_cell) if sideways else (size.x / door_width_in_cell)
	for layer: Sprite2D in [_back, _door, _front]:
		layer.scale = Vector2(factor, factor)
		layer.visible = not sideways or layer == _door
		if sideways:
			# The door's middle a quarter turn round, centred across the box, with its top.
			layer.offset = -(door_bottom_middle_in_cell - Vector2(0.0, door_height_in_cell / 2.0))
			layer.position = Vector2(0.0, -size.y + door_width_in_cell * factor / 2.0)
			layer.rotation = PI / 2.0
		else:
			layer.offset = -door_bottom_middle_in_cell
			layer.position = Vector2.ZERO
			layer.rotation = 0.0
	_show_cell(STILL_CELL)


## True for a door, which stays where it bars the passage while the gate's body slides away.
func stays_in_place() -> bool:
	return not _sideways


## The gate started to open: a door plays its opening over Seconds.
func play_open(seconds: float) -> void:
	if not _sideways:
		_play(opening_first, opening_count, seconds)


## The gate started to shut: a door plays its closing over Seconds.
func play_close(seconds: float) -> void:
	if not _sideways:
		_play(closing_first, closing_count, seconds)


## The gate is out of the way: no door shows.
func show_open() -> void:
	if _sideways:
		return
	_stop()
	_door.visible = false


## The gate bars the passage: the still door.
func show_shut() -> void:
	_stop()
	_show_cell(STILL_CELL)


func get_door() -> Sprite2D:
	return _door


func get_frame_layers() -> Array[Sprite2D]:
	return [_back, _front]


## A standing door's door and front pillar go under the level's Gate Fronts.
func _move_to_the_fronts() -> void:
	if _sideways or _front_root != null or not is_inside_tree():
		return
	var fronts: Node = _find_fronts()
	if fronts == null:
		return
	_front_root = Node2D.new()
	_front_root.name = "%sFront" % get_parent().name
	fronts.add_child(_front_root)
	for layer: Sprite2D in [_door, _front]:
		layer.reparent(_front_root, false)
	var follow := RemoteTransform2D.new()
	add_child(follow)
	follow.remote_path = follow.get_path_to(_front_root)
	# The holder came in at the Gate Fronts' origin: it starts where the art is.
	_front_root.reset_physics_interpolation()


## The art's own level's Gate Fronts.
func _find_fronts() -> Node:
	var ancestor: Node = get_parent()
	while ancestor != null:
		for child: Node in ancestor.get_children():
			if child.is_in_group(FRONTS_GROUP):
				return child
		ancestor = ancestor.get_parent()
	return null


func _make_layer(texture: Texture2D, cells: int) -> Sprite2D:
	var layer := Sprite2D.new()
	layer.texture = texture
	layer.hframes = cells
	layer.centered = false
	add_child(layer)
	return layer


## Cells First to First + Count - 1 in turn, each Seconds / Count, in step with the gate's slide.
func _play(first: int, count: int, seconds: float) -> void:
	_stop()
	_show_cell(first)
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	for cell: int in range(first + 1, first + count):
		_tween.tween_interval(seconds / count)
		_tween.tween_callback(_show_cell.bind(cell))


func _show_cell(cell: int) -> void:
	_door.frame = cell
	_door.visible = true


func _stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
