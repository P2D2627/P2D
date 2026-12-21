@tool
class_name RouteGate
extends StaticBody2D

## A gate of level 3's rotating routes: open only while it is its colour's turn (RouteRotation).

## It began to open or close on a turn of the rotation, so its Move Sound may be heard.
signal moved_on_a_turn

## The colours that take turns.
enum RouteColor { GREEN, BLUE, YELLOW }

## The group every gate joins, where the RouteRotation finds its level's gates.
const GROUP: StringName = &"route_gates"
const TILE: float = 48.0
## The turns' colours in the HUD: a point of each one's ramp (0.2 along), the ramp that paints its gates.
const COLORS: Dictionary[RouteColor, Color] = {
	RouteColor.GREEN: Color("dd7033"),
	RouteColor.BLUE: Color("fe026f"),
	RouteColor.YELLOW: Color("e9b81e"),
}
## The ramp material that paints each turn's gates (the level file still says green, blue and yellow).
const MATERIALS: Dictionary[RouteColor, Material] = {
	RouteColor.GREEN: preload("res://scenes/objects/gates/route_gate_green_material.tres"),
	RouteColor.BLUE: preload("res://scenes/objects/gates/route_gate_blue_material.tres"),
	RouteColor.YELLOW: preload("res://scenes/objects/gates/route_gate_yellow_material.tres"),
}
## How far inside the gate's box the man must be to keep it from closing, in px.
const SENSOR_INSET: float = 2.0

@export var route_color: RouteColor = RouteColor.GREEN:
	set(value):
		route_color = value
		if is_node_ready():
			_dress()
## The passage's height it bars, in tiles, or its width when it Lies Flat.
@export_range(1, 32) var length_tiles: int = 6:
	set(value):
		length_tiles = value
		_apply_size()
## On, it lies across a shaft; off, it stands in a passage.
@export var lies_flat: bool = false:
	set(value):
		lies_flat = value
		_apply_size()
## Seconds its look takes to change when it opens or closes.
@export_range(0.0, 2.0, 0.05, "suffix:s") var fade_time: float = 0.25
## How much of it still shows while it is open.
@export_range(0.0, 1.0, 0.05) var open_alpha: float = 0.2

## The stretches it closes off with others of its colour, which it never shuts with the man inside.
var segments: Array[RouteSegment] = []

var _is_open: bool = false
## True while it should be closed but the man is still in its way, or would be trapped.
var _waits_for_him: bool = false
## True while the change asked of it came with a turn, so it tells when its look starts to change.
var _heard: bool = false
var _fade: Tween

@onready var _shape: CollisionShape2D = %Shape
@onready var _art: GateArt = %Art
@onready var _sensor: Area2D = %Sensor
@onready var _sensor_shape: CollisionShape2D = %SensorShape
@onready var _move_sound: AudioStreamPlayer2D = %MoveSound


## Before any _ready, so the rotation finds every gate in its own.
func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	_apply_size()
	set_physics_process(false)
	if not Engine.is_editor_hint():
		_show(0.0)


func _physics_process(_delta: float) -> void:
	if not _sensor.has_overlapping_bodies() and not _would_trap_him():
		_bar()


## Fits the stone door, stretched to the gate, and paints it with its turn's ramp.
func _dress() -> void:
	if Engine.is_editor_hint():
		return
	var size: Vector2 = _size()
	_art.build(size, lies_flat)
	_art.position = Vector2(0.0, size.y / 2.0)
	var stretch: Vector2 = Vector2(TILE / _art.door_width_in_cell, length_tiles * TILE / _art.door_height_in_cell)
	for layer: Sprite2D in _layers():
		layer.scale = stretch
		layer.material = MATERIALS[route_color]


## The door and its two frame layers.
func _layers() -> Array[Sprite2D]:
	var layers: Array[Sprite2D] = [_art.get_door()]
	layers.append_array(_art.get_frame_layers())
	return layers


## The colour's own sign, so the colours can be told apart without seeing them: a circle, a square, a triangle.
static func draw_sign(canvas: CanvasItem, of: RouteColor, at: Vector2, radius: float, tint: Color) -> void:
	match of:
		RouteColor.GREEN:
			canvas.draw_circle(at, radius, tint)
		RouteColor.BLUE:
			canvas.draw_rect(Rect2(at - Vector2.ONE * radius * 0.85, Vector2.ONE * radius * 1.7), tint)
		RouteColor.YELLOW:
			canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(0.0, -radius),
					at + Vector2(radius, radius * 0.8), at + Vector2(-radius, radius * 0.8)]), tint)


func is_open() -> bool:
	return _is_open


## Opens it or closes it. It never closes on the man or traps him: it waits until he is out.
## Heard, as on a turn, it emits Moved On A Turn as its look starts to change.
func set_open(open: bool, heard: bool = false) -> void:
	if _is_open == open and not _waits_for_him:
		return
	_is_open = open
	_waits_for_him = false
	_heard = heard
	if not is_node_ready():
		return
	set_physics_process(false)
	if open:
		_shape.set_deferred(&"disabled", true)
		_show(fade_time)
		_tell_it_moved()
		return
	# What the sensor sees is as old as the last physics frame, so it asks on the next one.
	_waits_for_him = true
	set_physics_process(true)


## Whether it bars the way now: closed, with nobody in it.
func is_barring() -> bool:
	return not _is_open and not _waits_for_him


## Plays its Move Sound, as the rotation picks it among the gates that moved on a turn.
func play_move_sound() -> void:
	_move_sound.play()


func _would_trap_him() -> bool:
	for segment: RouteSegment in segments:
		if segment.holds_him():
			return true
	return false


func _bar() -> void:
	_waits_for_him = false
	set_physics_process(false)
	_shape.set_deferred(&"disabled", false)
	_show(fade_time)
	_tell_it_moved()


## Its look starts to change: on a turn, that is heard.
func _tell_it_moved() -> void:
	if not _heard:
		return
	_heard = false
	moved_on_a_turn.emit()


## Puts its look and its wall as they should be, over time seconds.
func _show(time: float) -> void:
	if time <= 0.0:
		_shape.set_deferred(&"disabled", not is_barring())
	var alpha: float = open_alpha if _is_open else 1.0
	if _fade != null and _fade.is_valid():
		_fade.kill()
	# A standing door opens as the other gates' doors do: it plays its opening and is gone, with no fading.
	if _art.stays_in_place() and not Engine.is_editor_hint():
		_set_alpha(1.0)
		if time <= 0.0:
			_art.show_open() if _is_open else _art.show_shut()
			return
		_fade = create_tween()
		if _is_open:
			_art.play_open(time)
			_fade.tween_interval(time)
			_fade.tween_callback(_art.show_open)
		else:
			_art.play_close(time)
			_fade.tween_interval(time)
			_fade.tween_callback(_art.show_shut)
		return
	if time <= 0.0 or Engine.is_editor_hint():
		_set_alpha(alpha)
		return
	_fade = create_tween()
	_fade.tween_method(_set_alpha, _layers()[0].modulate.a, alpha, time)


func _size() -> Vector2:
	var length: float = length_tiles * TILE
	return Vector2(length, TILE) if lies_flat else Vector2(TILE, length)


func _apply_size() -> void:
	if not is_node_ready():
		return
	(_shape.shape as RectangleShape2D).size = _size()
	(_sensor_shape.shape as RectangleShape2D).size = _size() - Vector2.ONE * SENSOR_INSET * 2.0
	_dress()


## Its look's opacity: the door and frames are drawn apart from the gate once the level takes them to its fronts.
func _set_alpha(alpha: float) -> void:
	for layer: Sprite2D in _layers():
		layer.modulate.a = alpha
