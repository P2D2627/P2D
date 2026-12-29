extends Node

## Nothing hits the man where he came back until he walks away, and for a moment after.

## Kept up a few frames at a time, so it ends by itself with this node.
const KEEP_UP: float = 0.1

var _man: Node2D
var _hurtbox: Hurtbox
var _spot: Vector2 = Vector2.ZERO
var _radius: float = 0.0
var _leave_time: float = 0.0


## Shields man for time at least; past radius from here, for leave_time more and never again.
func shield(man: Node2D, hurtbox: Hurtbox, radius: float, time: float, leave_time: float) -> void:
	_man = man
	_hurtbox = hurtbox
	_spot = man.global_position
	_radius = radius
	_leave_time = leave_time
	_hurtbox.start_invulnerability(time)


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(_man) or not is_instance_valid(_hurtbox):
		queue_free()
	elif _man.global_position.distance_to(_spot) <= _radius:
		_hurtbox.start_invulnerability(KEEP_UP)
	else:
		_hurtbox.start_invulnerability(_leave_time)
		queue_free()
