class_name Repellable
extends Area2D

## Marks what the crucifix pushes away, such as demons, lost souls and the gluttons' vomit.

## Pushed this physics frame by a crucifix at origin.
signal repelled(origin: Vector2)

## How far under its middle, in px, Keeps To Floor looks for its floor.
const FLOOR_PROBE: float = 8.0
## A common dog's Weight: the one the crucifix's Repel Force and the dogs' throw are tuned for.
const REFERENCE_WEIGHT: float = 10.0

## What moves when pushed.
@export var target: Node2D
## Pushes sideways only, for what walks, such as demons: the crucifix is held above the man's feet.
@export var along_floor: bool = false
## How heavy it is to the crucifix, which every Repellable must say.
@export_range(0.5, 1000.0, 0.5) var weight: float = 0.0
## Along Floor, a push never takes its middle past the end of the floor it stands on.
@export var keeps_to_floor: bool = false


func _ready() -> void:
	assert(target != null, "Repellable: assign the node to push to Target.")
	assert(weight > 0.0, "Repellable: give it a Weight; every one the crucifix pushes has one.")


## How far it is thrown, against a common dog: REFERENCE_WEIGHT / Weight, 1 for a common dog.
func get_push_share() -> float:
	return REFERENCE_WEIGHT / weight


## Pushes target distance / Weight px straight away from origin.
func push_away_from(origin: Vector2, distance: float, _reach: float) -> void:
	var direction: Vector2 = origin.direction_to(target.global_position)
	if along_floor:
		direction = Vector2.LEFT if target.global_position.x < origin.x else Vector2.RIGHT
	elif direction == Vector2.ZERO:
		direction = Vector2.UP
	var motion: Vector2 = direction * distance / weight
	var body: CharacterBody2D = target as CharacterBody2D
	if body != null:
		if not (along_floor and keeps_to_floor) or _has_floor_under(body, motion):
			body.move_and_collide(motion)
	else:
		target.global_position += motion
	repelled.emit(origin)


## True when there is floor right under body's middle once moved by motion, on what body stands on.
func _has_floor_under(body: CharacterBody2D, motion: Vector2) -> bool:
	var from: Vector2 = body.global_position + motion + Vector2(0.0, -1.0)
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(from,
			from + Vector2(0.0, FLOOR_PROBE + 1.0), body.collision_mask, [body.get_rid()])
	return not body.get_world_2d().direct_space_state.intersect_ray(query).is_empty()
