class_name BiggestDemon
extends Demon

## Level 1's biggest dog, at the end of phase 3: the regular dog half again as big in its scene.

## The gates the ring opens.
@export var opens: Array[Gate] = []

@onready var _ring: ProximityUnlocker = %GateRing


func _ready() -> void:
	super()
	_ring.gates = opens


## For the ActivityTracker: the regular dog's rect and its ring's whole reach.
func get_activity_rect() -> Rect2:
	var ring: Rect2 = Rect2(_ring.global_position - Vector2.ONE * _ring.reach, Vector2.ONE * 2.0 * _ring.reach)
	return super().merge(ring)
