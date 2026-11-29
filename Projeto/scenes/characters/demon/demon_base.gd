class_name DemonBase
extends CharacterBody2D

## What every common demon of the levels has, whatever its sin: the level-1 dog (Demon) and the
## level-2 glutton (Glutton) both extend it, and each keeps its own states, its own values and its
## own answer to the crucifix. Here are only what both use: the way it faces, the checks for the end
## of its floor and for a wall ahead, the size of its body, and the hook for the upgrade that
## freezes demons. It has no _ready of its own, so each kind of demon starts as it did. The scene of
## each has its body's CollisionShape2D and a RayCast2D, %LedgeCheck, ahead of its front.

## Which way the demon faces at its post: where the level puts it looking, and where it looks again
## once it is back.
@export var faces_left: bool = false

## 1 when the demon goes right, -1 when left. A dog's lunge warning fixes it until the lunge lands.
var _facing: float = 1.0

## Looks down just ahead of the demon's front. With no floor within its length, the floor ends
## there.
@onready var _ledge_check: RayCast2D = %LedgeCheck
## How far ahead of the demon's middle LedgeCheck looks, in px, set in the scene.
@onready var _ledge_reach: float = absf(_ledge_check.position.x)
@onready var _box: CollisionShape2D = $CollisionShape2D
@onready var _half_size: Vector2 = _box.shape.get_rect().size / 2.0


## 1 when the demon looks right, -1 when left, for what shows it, such as the art. A dog looks at the
## man while it chases him and backs off from him.
func get_facing() -> float:
	return _facing


## Half the size of the demon's body box, in px, for the other demons of a pack, which keep Pack
## Spacing between its body and theirs whatever the size of each.
func get_half_size() -> Vector2:
	return _half_size


## For the Charm (S3.13), the upgrade that freezes the demons near the man for some seconds, longer
## than the crucifix stops them. Empty, and to stay empty until that upgrade is made: for now a
## charmed demon does nothing new. Each kind of demon then fills in its own.
func charm(_seconds: float) -> void:
	pass


## For its states: true when the last move left the demon against a wall of the world, a static
## body or tiles, going in direction. A body that moves, such as the man's, does not count: it would
## make a post of a spot that is free a moment later. Only read while it walks back, patrols,
## searches, paces out of reach or paces as it keeps back from the man, on the frames it touches a
## wall.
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


## For its states: faces the man, or a spot, gap px away along the floor, + to the right. Right
## below him, it keeps its facing.
func turn_to(gap: float) -> void:
	if gap != 0.0:
		_facing = signf(gap)


## For its states: true when the floor ends just ahead of the demon's front, going in direction.
func is_edge_ahead(direction: float) -> bool:
	return not _has_floor_at(_ledge_reach * direction)


## True when LedgeCheck finds floor offset_x px from the demon's middle, + to the right.
func _has_floor_at(offset_x: float) -> bool:
	_ledge_check.position.x = offset_x
	_ledge_check.force_raycast_update()
	return _ledge_check.is_colliding()
