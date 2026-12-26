@tool
class_name Gate
extends AnimatableBody2D

## A gate that bars a passage until it is unlocked, and then slides out of the way: up, as a door.

## The gate started to slide out of the way.
signal unlocked
## The gate is all the way out of the way and the passage is free.
signal opened
## The gate started to slide back into the passage.
signal locked
## The gate is all the way back and bars the passage again.
signal shut

## Which way a gate slides once unlocked: up, for a door in a passage; left or right.
enum SlideWay { UP, LEFT, RIGHT }

const TILE: float = 48.0
const GROUP: StringName = &"gates"

## How wide it is, in tiles.
@export_range(1, 8) var width_tiles: int = 2:
	set(value):
		width_tiles = value
		_apply_size()
## How tall it is, in tiles: the height of the passage it bars.
@export_range(1, 32) var height_tiles: int = 4:
	set(value):
		height_tiles = value
		_apply_size()
## Which way it slides once unlocked: up by its height, or sideways by its width.
@export var slide_way: SlideWay = SlideWay.UP:
	set(value):
		slide_way = value
		_apply_size()
## Seconds it takes to slide all the way.
@export_range(0.05, 5.0, 0.05, "suffix:s") var slide_time: float = 0.8

var _is_unlocked: bool = false
## Where it bars the passage: its place in the scene.
var _shut_position: Vector2 = Vector2.ZERO
## The slide under way, or null.
var _slide: Tween = null

@onready var _shape: CollisionShape2D = %Shape
@onready var _art: GateArt = %Art
## Plays as it starts to slide open or shut.
@onready var _move_sound: AudioStreamPlayer2D = %MoveSound


func _ready() -> void:
	_apply_size()
	_shut_position = position
	if not Engine.is_editor_hint():
		add_to_group(GROUP)


## Slides the gate out of the way, Slide Way.
func unlock(seconds: float = 0.0) -> void:
	if _is_unlocked:
		return
	_is_unlocked = true
	unlocked.emit()
	var time: float = seconds if seconds > 0.0 else slide_time
	_art.play_open(time)
	_move_sound.play()
	_slide_to(_shut_position + slide_offset(), time, _finish_opening)


## Slides the gate back into the passage, so it bars it again.
func lock(seconds: float = 0.0) -> void:
	if not _is_unlocked:
		return
	_is_unlocked = false
	locked.emit()
	var time: float = seconds if seconds > 0.0 else slide_time
	_art.play_close(time)
	_move_sound.play()
	_slide_to(_shut_position, time, _finish_shutting)


## Puts the gate out of the way at once, with no slide and no signal, as if it had opened long ago.
func open_now() -> void:
	_stop_slide()
	_is_unlocked = true
	_jump_to(_shut_position + slide_offset())
	_art.position = _art_place(position)
	reset_physics_interpolation()
	_art.show_open()


func is_unlocked() -> bool:
	return _is_unlocked


func is_sliding() -> bool:
	return _slide != null and _slide.is_running()


func shut_rect() -> Rect2:
	var box: Rect2 = _box()
	box.position += global_position
	if is_node_ready():
		box.position += _shut_position - position
	return box


## How far the gate moves once unlocked, in px: up by its height, or sideways by its width.
func slide_offset() -> Vector2:
	match slide_way:
		SlideWay.LEFT:
			return Vector2(-width_tiles * TILE, 0.0)
		SlideWay.RIGHT:
			return Vector2(width_tiles * TILE, 0.0)
		_:
			return Vector2(0.0, -height_tiles * TILE)


## Slides to target in seconds, from wherever it is, and calls done there.
func _slide_to(target: Vector2, seconds: float, done: Callable) -> void:
	_stop_slide()
	_slide = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_slide.tween_property(self, ^"position", target, seconds) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_slide.parallel().tween_property(_art, ^"position", _art_place(target), seconds) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_slide.tween_callback(done)


func _jump_to(target: Vector2) -> void:
	position = target
	var body: RID = get_rid()
	PhysicsServer2D.body_set_mode(body, PhysicsServer2D.BODY_MODE_STATIC)
	PhysicsServer2D.body_set_state(body, PhysicsServer2D.BODY_STATE_TRANSFORM, global_transform)
	PhysicsServer2D.body_set_mode(body, PhysicsServer2D.BODY_MODE_KINEMATIC)


## Where the Art goes with the gate at its_position: where the gate is shut.
func _art_place(its_position: Vector2) -> Vector2:
	return _shut_position - its_position if _art.stays_in_place() else Vector2.ZERO


func _stop_slide() -> void:
	if _slide != null and _slide.is_valid():
		_slide.kill()
	_slide = null


func _finish_opening() -> void:
	_art.show_open()
	opened.emit()


func _finish_shutting() -> void:
	_art.show_shut()
	shut.emit()


## The gate's box, with its origin in the middle of its bottom edge.
func _box() -> Rect2:
	var size: Vector2 = Vector2(width_tiles, height_tiles) * TILE
	return Rect2(-size.x / 2.0, -size.y, size.x, size.y)


func _apply_size() -> void:
	if not is_node_ready():
		return
	var box: Rect2 = _box()
	var rectangle: RectangleShape2D = _shape.shape as RectangleShape2D
	rectangle.size = box.size
	_shape.position = box.get_center()
	_art.build(box.size, slide_way != SlideWay.UP)
