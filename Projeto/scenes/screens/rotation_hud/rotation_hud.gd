class_name RotationHud
extends CanvasLayer

## Level 3's rotating gates at the top of the screen: the colour open now, the time it has, phase 3's count.

## The dial, in px: the gap between signs, their radius, and the bar of time under them.
const SIGN_GAP: float = 72.0
const SIGN_RADIUS: float = 22.0
const SIGN_Y: float = 34.0
const WAITING_SCALE: float = 0.6
const WAITING_TINT: Color = Color(0.5, 0.5, 0.5, 0.6)
const BACK: Color = Color(0.0, 0.0, 0.0, 0.55)
const BAR: Rect2 = Rect2(10.0, 70.0, 220.0, 12.0)
const BAR_BACK: Color = Color(0.0, 0.0, 0.0, 0.8)
## At this many rotations or fewer, the count turns red.
const FEW_LEFT: int = 5
const COUNT_COLOR: Color = Color(1.0, 1.0, 1.0)
const FEW_COLOR: Color = Color(1.0, 0.25, 0.2)

@export var route_rotation: RouteRotation
@export var limit: RotationLimit
## Nothing shows before he reaches this point: the phase before it has no rotating gates.
@export var shown_from: SavePoint
## Off, no sign at the top says which colour is open: the gates themselves show it.
@export var show_dial: bool = false

@onready var _dial: Control = %Dial
@onready var _count: Label = %Count


func _ready() -> void:
	assert(route_rotation != null, "RotationHud: assign the level's RouteRotation.")
	_dial.draw.connect(_draw_dial)
	if not show_dial:
		_dial.hide()
		set_process(false)
	elif shown_from != null:
		var progress: GameProgress = get_node(^"/root/GameState") as GameProgress
		_dial.visible = progress.has_event(shown_from.event)
		shown_from.reached.connect(_dial.show)
	_count.hide()
	if limit != null:
		limit.changed.connect(_show_count)
		_show_count(limit.left())


func _process(_delta: float) -> void:
	_dial.queue_redraw()


func _show_count(left: int) -> void:
	_count.visible = left > 0
	_count.text = "1 rotation left" if left == 1 else "%d rotations left" % left
	_count.add_theme_color_override(&"font_color", FEW_COLOR if left <= FEW_LEFT else COUNT_COLOR)


func _draw_dial() -> void:
	_dial.draw_rect(Rect2(Vector2.ZERO, _dial.size), BACK)
	var order: Array[RouteGate.RouteColor] = route_rotation.order
	var first_x: float = _dial.size.x / 2.0 - SIGN_GAP * (order.size() - 1) / 2.0
	var open: RouteGate.RouteColor = route_rotation.color()
	for index: int in order.size():
		var at: Vector2 = Vector2(first_x + SIGN_GAP * index, SIGN_Y)
		var tint: Color = RouteGate.COLORS[order[index]]
		if order[index] == open:
			RouteGate.draw_sign(_dial, order[index], at, SIGN_RADIUS, tint)
		else:
			RouteGate.draw_sign(_dial, order[index], at, SIGN_RADIUS * WAITING_SCALE, tint * WAITING_TINT)
	var share: float = clampf(route_rotation.time_left() / route_rotation.rotation_time, 0.0, 1.0)
	_dial.draw_rect(BAR, BAR_BACK)
	_dial.draw_rect(Rect2(BAR.position, Vector2(BAR.size.x * share, BAR.size.y)), RouteGate.COLORS[open])
