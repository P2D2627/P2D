class_name Repellable
extends Area2D

## Marks what the crucifix pushes away, such as demons and lost souls. It is used through its scene,
## scenes/characters/components/repellable.tscn, which puts it on the repellable physics layer, the one the crucifix
## looks on, and keeps it from looking for anything itself: instance the scene as a child of the
## thing to push, give it a CollisionShape2D child and set Target. It is the only part of that thing
## the crucifix knows: the demon's or the soul's own script only listens to repelled, for an
## animation or to let go of a soul it holds.

## Pushed this physics frame by a crucifix at origin.
signal repelled(origin: Vector2)

## How far under its middle, in px, Keeps To Floor looks for its floor.
const FLOOR_PROBE: float = 8.0

## What moves when pushed. A CharacterBody2D moves with move_and_collide(), so it stops at walls;
## any other Node2D just moves.
@export var target: Node2D
## Pushes sideways only, for what walks, such as demons: the crucifix is held above the man's feet,
## so a push aimed straight at a walker's feet points into the floor and stops there. Off for what
## flies, such as lost souls.
@export var along_floor: bool = false
## How heavy it is to the crucifix: the push moves it Weight times less far, at Repel Speed /
## Weight. 1, as a dog or a soul, it is carried off; a glutton, at 25, only goes 60 px/s, so it walks
## toward the crucifix slower, away faster, and standing it slides off slowly.
@export_range(1.0, 100.0, 0.5) var weight: float = 1.0
## Along Floor, a push never takes its middle past the end of the floor it stands on, so it stays on
## its floor, as a glutton does. Off, a push may take it off an edge.
@export var keeps_to_floor: bool = false


func _ready() -> void:
	assert(target != null, "Repellable: assign the node to push to Target.")


## Pushes target distance / Weight px straight away from origin, and says so with repelled. Right at
## origin, it goes up. Along Floor, it goes sideways away from origin instead, and right below it,
## right; with Keeps To Floor, not past the end of its floor.
func push_away_from(origin: Vector2, distance: float) -> void:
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
