class_name BiggestDemon
extends Demon

## Level 1's biggest dog, at the end of phase 3: the regular dog half again as big in its scene.

## The gates the ring opens.
@export var opens: Array[Gate] = []

@onready var _ring: ProximityUnlocker = %GateRing
@onready var _body_hitbox: Hitbox = %BodyHitbox


func _ready() -> void:
	super()
	_ring.gates = opens
	# Touching it kills, awake or not: this box stays on all the time.
	_body_hitbox.kills = true
	_body_hitbox.activate()
	# Its back bite kills too: no touch of the biggest dog only hurts.
	(get_node(^"BackBite") as DemonBackBite).hitbox.kills = true


## For the ActivityTracker: the regular dog's rect and its ring's whole reach.
func get_activity_rect() -> Rect2:
	var ring: Rect2 = Rect2(_ring.global_position - Vector2.ONE * _ring.reach, Vector2.ONE * 2.0 * _ring.reach)
	return super().merge(ring)
