class_name DemonBase
extends CharacterBody2D

## What every common demon of the levels has, whatever its sin: the level-1 dog.

signal charm_started

## Which way the demon faces at its post: where the level puts it looking.
@export var faces_left: bool = false

## 1 when the demon goes right, -1 when left.
var _facing: float = 1.0
var _charm_frames_left: int = 0
var _charmed_by: Node2D = null

## Looks down just ahead of the demon's front.
@onready var _ledge_check: RayCast2D = %LedgeCheck
## How far ahead of the demon's middle LedgeCheck looks, in px, set in the scene.
@onready var _ledge_reach: float = absf(_ledge_check.position.x)
@onready var _box: CollisionShape2D = $CollisionShape2D
@onready var _half_size: Vector2 = _box.shape.get_rect().size / 2.0


## 1 when the demon looks right, -1 when left, for what shows it, such as the art.
func get_facing() -> float:
	return _facing


## Half the size of the demon's body box, in px, for the other demons of a pack.
func get_half_size() -> Vector2:
	return _half_size


## For the Charm (S3.13), the upgrade that freezes the demons near the man for some seconds.
func charm(seconds: float, by: Node2D) -> void:
	if seconds <= 0.0:
		return
	_charm_frames_left = maxi(_charm_frames_left, roundi(seconds * Engine.physics_ticks_per_second))
	_charmed_by = by
	_hold_still_on_floor()
	_start_charm()
	if is_charmed():
		charm_started.emit()


func is_charmed() -> bool:
	return _charm_frames_left > 0


func get_charm_left() -> float:
	return float(_charm_frames_left) / Engine.physics_ticks_per_second


func get_box_center() -> Vector2:
	return _box.global_position


func stay_charmed() -> bool:
	_hold_still_on_floor()
	if is_instance_valid(_charmed_by):
		turn_to(_charmed_by.global_position.x - global_position.x)
	_charm_frames_left = maxi(_charm_frames_left - 1, 0)
	return _charm_frames_left > 0


func end_charm() -> void:
	_charm_frames_left = 0
	_charmed_by = null


## For its states: true when the last move left the demon against a wall of the world.
func is_against_a_wall(direction: float) -> bool:
	if not is_on_wall():
		return false
	for index: int in get_slide_collision_count():
		var collision: KinematicCollision2D = get_slide_collision(index)
		var collider: Object = collision.get_collider()
		if signf(collision.get_normal().x) == -direction \
				and (collider is StaticBody2D or collider is TileMapLayer):
			return true
	return false


## For its states: 1 for right and -1 for left, the way the demon faces at its post.
func post_facing() -> float:
	return -1.0 if faces_left else 1.0


## For its states: faces the man, or a spot, gap px away along the floor, + to the right.
func turn_to(gap: float) -> void:
	if gap != 0.0:
		_facing = signf(gap)


## For its states: true when the floor ends just ahead of the demon's front, going in direction.
func is_edge_ahead(direction: float) -> bool:
	return not _has_floor_at(_ledge_reach * direction)


func _start_charm() -> void:
	push_error("%s: no charmed state, so the charm is ignored." % name)
	end_charm()


func _hold_still_on_floor() -> void:
	if is_on_floor():
		velocity.x = 0.0


## True when LedgeCheck finds floor offset_x px from the demon's middle, + to the right.
func _has_floor_at(offset_x: float) -> bool:
	_ledge_check.position.x = offset_x
	_ledge_check.force_raycast_update()
	return _ledge_check.is_colliding()
