class_name BouncePad
extends Area2D

## Where a body works as a trampoline, as the glutton's does (S3.27).

## The man came down on it, over Lowest Feet Height, alive and not held by a demon.
signal touched(man: Player)

## How far, in px, the man's feet may be under the pad's origin as he comes in and still count as.
const LEVEL_TOLERANCE: float = 2.0

## How high over its origin, in px, the man's feet have to be for it to throw him.
var lowest_feet_height: float = 0.0

## Half the width of its reach, in px: what its CollisionShape2D covers either side of its middle.
var _half_width: float = 0.0
## The man while his body is inside it, and whether he came in from below.
var _man: Player = null
var _from_below: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	for child: Node in get_children():
		var box: CollisionShape2D = child as CollisionShape2D
		if box != null and box.shape != null:
			_half_width = box.shape.get_rect().size.x / 2.0


## Runs after the man's own physics, which goes first, so it reads where his move took him.
func _physics_process(_delta: float) -> void:
	_throw_if_on_top()


## Says touched if the man inside it, not come from below, alive and not held.
func _throw_if_on_top() -> void:
	if not is_instance_valid(_man) or _from_below or _man.is_dead() or _man.is_grabbed():
		return
	if _man.velocity.y >= 0.0 \
			and _man.global_position.y <= global_position.y - lowest_feet_height:
		touched.emit(_man)


## Half the width of its reach, in px.
func get_half_width() -> float:
	return _half_width


func _on_body_entered(body: Node2D) -> void:
	var man: Player = body as Player
	if man == null:
		return
	_man = man
	_from_below = man.global_position.y > global_position.y + LEVEL_TOLERANCE
	# At once too, before his next move, which could land him on its top first.
	_throw_if_on_top()


func _on_body_exited(body: Node2D) -> void:
	if body == _man:
		_man = null
		_from_below = false
