@tool
class_name RouteGate
extends StaticBody2D

## A gate of level 3's rotating routes: open only while it is its colour's turn (RouteRotation).

## The colours that take turns.
enum RouteColor { GREEN, BLUE, YELLOW }

## The group every gate joins, where the RouteRotation finds its level's gates.
const GROUP: StringName = &"route_gates"
const TILE: float = 48.0
const COLORS: Dictionary[RouteColor, Color] = {
	RouteColor.GREEN: Color("0f8a35"),
	RouteColor.BLUE: Color("1690e8"),
	RouteColor.YELLOW: Color("f0b02c"),
}
## How far inside the gate's box the man must be to keep it from closing, in px.
const SENSOR_INSET: float = 2.0
## The drawing, in px: the rails, the gap between bars and their width, and the sign's radius.
const RAIL: float = 8.0
const BAR_GAP: float = 24.0
const BAR_WIDTH: float = 10.0
const SIGN_RADIUS: float = 14.0
const SIGN_BACK: Color = Color(0.08, 0.06, 0.08)

@export var route_color: RouteColor = RouteColor.GREEN:
	set(value):
		route_color = value
		queue_redraw()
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
var _fade: Tween

@onready var _shape: CollisionShape2D = %Shape
@onready var _sensor: Area2D = %Sensor
@onready var _sensor_shape: CollisionShape2D = %SensorShape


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


func _draw() -> void:
	var size: Vector2 = _size()
	var along: Vector2 = Vector2.RIGHT if lies_flat else Vector2.DOWN
	var across: Vector2 = Vector2.DOWN if lies_flat else Vector2.RIGHT
	var half: float = length_tiles * TILE / 2.0
	var color: Color = COLORS[route_color]
	draw_rect(Rect2(-size / 2.0, size), Color(color, 0.35))
	for side: float in [-1.0, 1.0]:
		var rail: Vector2 = across * side * (TILE - RAIL) / 2.0
		draw_line(rail - along * half, rail + along * half, color, RAIL)
	var bars: int = floori(half * 2.0 / BAR_GAP)
	for index: int in bars:
		var at: Vector2 = along * ((index + 0.5) * half * 2.0 / bars - half)
		draw_line(at - across * TILE / 2.0, at + across * TILE / 2.0, color.darkened(0.25), BAR_WIDTH)
	draw_circle(Vector2.ZERO, TILE / 2.0, SIGN_BACK)
	draw_sign(self, route_color, Vector2.ZERO, SIGN_RADIUS, color)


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
func set_open(open: bool) -> void:
	if _is_open == open and not _waits_for_him:
		return
	_is_open = open
	_waits_for_him = false
	if not is_node_ready():
		return
	set_physics_process(false)
	if open:
		_shape.set_deferred(&"disabled", true)
		_show(fade_time)
		return
	# What the sensor sees is as old as the last physics frame, so it asks on the next one.
	_waits_for_him = true
	set_physics_process(true)


## Whether it bars the way now: closed, with nobody in it.
func is_barring() -> bool:
	return not _is_open and not _waits_for_him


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


## Puts its look and its wall as they should be, over time seconds.
func _show(time: float) -> void:
	if time <= 0.0:
		_shape.set_deferred(&"disabled", not is_barring())
	var alpha: float = open_alpha if _is_open else 1.0
	if _fade != null and _fade.is_valid():
		_fade.kill()
	if time <= 0.0:
		modulate.a = alpha
		return
	_fade = create_tween()
	_fade.tween_property(self, ^"modulate:a", alpha, time)


func _size() -> Vector2:
	var length: float = length_tiles * TILE
	return Vector2(length, TILE) if lies_flat else Vector2(TILE, length)


func _apply_size() -> void:
	if not is_node_ready():
		return
	(_shape.shape as RectangleShape2D).size = _size()
	(_sensor_shape.shape as RectangleShape2D).size = _size() - Vector2.ONE * SENSOR_INSET * 2.0
	queue_redraw()
