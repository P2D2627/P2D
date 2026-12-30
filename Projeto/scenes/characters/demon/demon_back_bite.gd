class_name DemonBackBite
extends Area2D

## The bite on a demon's back (ADR 0056): it bites whoever stands on the demon.

## Its Hitbox's hit holds the man, and he broke free: the demon hears these as its own Hitbox's.
signal hold_started(hurtbox: Hurtbox)
signal hold_ended(hurtbox: Hurtbox)

## How much shorter than the man, in px at his head and at his feet.
const ROOM_MARGIN: float = 1.0
## Room, in px, left between the man and the dogs beside the spot he is thrown to, as they move.
const LANDING_MARGIN: float = 16.0
## How far below the demon's feet, in px, the floor he is thrown to may be.
const LANDING_DROP: float = 48.0
## Two ways out this near, in px, are as short: he goes away from the demon's middle.
const SAME_REACH: float = 2.0
## How long, in px, the second look for a wall is: a look moves in 256 steps, too coarse over a long throw.
const CLOSE_LOOK: float = 4.0

@export var hitbox: Hitbox
## The demon whose back it is.
@export var body: PhysicsBody2D
## The physics layers of the walls that can leave the man no room beside the demon.
@export_flags_2d_physics var wall_layers: int = 1

## The bites armed now, of every demon.
static var _armed: Array[DemonBackBite] = []
## The physics frame on which a bite on a back, of any demon, last landed on each man.
static var _last_bite_frames: Dictionary[int, int] = {}

## What the bite does: the demon's stats, which the demon gives it.
var stats: DemonStats = null
## The body in the space above the demon's top, or null.
var _rider: CharacterBody2D = null
var _held_back: bool = false
## The room the man needs beside the demon, as asked of the physics when the bite arms.
var _room: RectangleShape2D = RectangleShape2D.new()
var _room_query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()


func _ready() -> void:
	assert(hitbox != null, "DemonBackBite: assign its Hitbox child to Hitbox.")
	assert(body != null, "DemonBackBite: assign the demon to Body.")
	set_physics_process(false)
	hitbox.pierces_any_invulnerability = true
	_room_query.shape = _room
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	hitbox.hit_landed.connect(_on_hitbox_hit_landed)
	hitbox.hold_started.connect(hold_started.emit)
	hitbox.hold_ended.connect(hold_ended.emit)


## Runs only while a body is above the demon's top.
func _physics_process(_delta: float) -> void:
	if not is_instance_valid(_rider):
		_disarm()
		return
	if not _held_back and KnockOff.floor_body_of(_rider) == body and _may_bite(_rider):
		_arm()


func _exit_tree() -> void:
	_armed.erase(self)


## On, it bites whoever stands on the demon, and the demon is in KnockOff's Stand On Group.
func set_on(on: bool) -> void:
	set_deferred(&"process_mode", PROCESS_MODE_INHERIT if on else PROCESS_MODE_DISABLED)
	if on:
		body.add_to_group(KnockOff.STAND_ON_GROUP)
	else:
		body.remove_from_group(KnockOff.STAND_ON_GROUP)
		_disarm()


func hold_back(held: bool) -> void:
	_held_back = held
	if held:
		_put_away()


## The body above the demon's top, as the one on its back, or null.
func get_rider() -> Node2D:
	return _rider if is_instance_valid(_rider) else null


## Into the physics at the end of this frame's scripts, as out of it, so the last asked for wins.
func _arm() -> void:
	if hitbox.is_active():
		return
	hitbox.damage = stats.get_back_bite_damage()
	_aim()
	hitbox.set_deferred(&"process_mode", PROCESS_MODE_INHERIT)
	hitbox.activate()
	_armed.append(self)


## The rider left: no one to bite until the next one comes.
func _disarm() -> void:
	set_physics_process(false)
	_rider = null
	_put_away()


## Out of the physics at the end of this frame's scripts.
func _put_away() -> void:
	_armed.erase(self)
	hitbox.deactivate()
	hitbox.set_deferred(&"process_mode", PROCESS_MODE_DISABLED)


## Throws the rider over the dogs to the nearest free floor, so the same pack always throws him the same way.
func _aim() -> void:
	var away: float = 1.0 if _rider.global_position.x >= hitbox.global_position.x else -1.0
	var out: Exit = _exit_to(away)
	var other: Exit = _exit_to(-away)
	if other.reach < out.reach - SAME_REACH:
		out = other
	if out.reach == INF:
		# No way out: as far as a lone dog's bite, to the side with room.
		out.side = away if _has_room(away) else -away
		out.distance = stats.back_bite_knockback_distance
	hitbox.knockback_side = out.side
	hitbox.knockback_distance = out.distance
	hitbox.knockback_height = _height_for(out.distance)


## The longer the throw, the higher.
func _height_for(distance: float) -> float:
	var least: float = stats.back_bite_knockback_height
	var share: float = clampf(distance / maxf(stats.back_bite_max_distance, 1.0), 0.0, 1.0)
	return lerpf(least, maxf(least, stats.back_bite_max_height), share)


## The nearest free floor on side, 1 to the right or -1 to the left: no dog, wall, hole nor spikes.
func _exit_to(side: float) -> Exit:
	var out := Exit.new(side)
	var man_half: float = KnockOff.box_of(_rider).size.x / 2.0
	var backs: Array[Vector2] = _backs_toward(side)
	var distance: float = stats.back_bite_knockback_distance
	var landing: float = 0.0
	var index: int = 0
	while index < backs.size():
		landing = distance * _landing_share(distance)
		var back: Vector2 = backs[index]
		index += 1
		if distance - man_half - LANDING_MARGIN < back.y and landing + man_half + LANDING_MARGIN > back.x:
			distance = back.y + man_half + LANDING_MARGIN
	landing = distance * _landing_share(distance)
	var wall: float = _wall_toward(side, landing)
	if wall < landing:
		landing = wall
		for back: Vector2 in backs:
			if landing - man_half < back.y and landing + man_half > back.x:
				return out
	if not _is_safe_floor(_rider.global_position.x + side * landing):
		return out
	out.reach = landing
	# Too many dogs for one throw: he lands on one further on, nearer the way out, and is thrown again.
	out.distance = minf(distance, stats.back_bite_max_distance)
	return out


## The backs of the demons on this one's floor, as from x to y px from the man going to side, nearest first.
func _backs_toward(side: float) -> Array[Vector2]:
	var backs: Array[Vector2] = []
	var own_height: float = KnockOff.box_of(body).size.y
	for node: Node in get_tree().get_nodes_in_group(KnockOff.STAND_ON_GROUP):
		var demon: PhysicsBody2D = node as PhysicsBody2D
		if demon == null or absf(demon.global_position.y - body.global_position.y) > own_height:
			continue
		var half: float = KnockOff.box_of(demon).size.x / 2.0
		var middle: float = side * (demon.global_position.x - _rider.global_position.x)
		backs.append(Vector2(middle - half, middle + half))
	backs.sort_custom(func(one: Vector2, two: Vector2) -> bool: return one.y < two.y)
	return backs


## How much further he lands than thrown: the throw is measured from the back, and the floor is lower.
func _landing_share(distance: float) -> float:
	var height: float = _height_for(distance)
	return (1.0 + sqrt((height + KnockOff.box_of(body).size.y) / height)) / 2.0


## How far, in px up to reach, the man can go to side over the back before a wall.
func _wall_toward(side: float, reach: float) -> float:
	var man: Rect2 = KnockOff.box_of(_rider)
	_room.size = Vector2(man.size.x, man.size.y - 2.0 * ROOM_MARGIN)
	var feet: float = body.global_position.y + KnockOff.box_of(body).position.y
	_room_query.transform = Transform2D(0.0, Vector2(_rider.global_position.x, feet - man.size.y / 2.0))
	_room_query.collision_mask = wall_layers
	var free: float = _free_way(side * reach)
	if free < reach:
		_room_query.transform.origin.x += side * free
		free = minf(free + _free_way(side * CLOSE_LOOK), reach)
	return free


## How far, in px, the room asked for can go along motion, in px across.
func _free_way(motion: float) -> float:
	_room_query.motion = Vector2(motion, 0.0)
	var share: float = get_world_2d().direct_space_state.cast_motion(_room_query)[0]
	_room_query.motion = Vector2.ZERO
	return share * absf(motion)


## True when there is floor at x, near the demon's, and no spikes by it.
func _is_safe_floor(x: float) -> bool:
	var feet: Vector2 = Vector2(x, body.global_position.y)
	var up: float = KnockOff.box_of(body).size.y
	var query := PhysicsRayQueryParameters2D.create(feet + Vector2.UP * up, feet + Vector2.DOWN * LANDING_DROP,
			_rider.collision_mask & ~body.collision_layer)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return false
	var spot: Vector2 = hit[&"position"]
	for node: Node in get_tree().get_nodes_in_group(LethalSpikes.GROUP):
		if (node as LethalSpikes).get_nearest_point(spot).distance_to(spot) < LethalSpikes.TILE:
			return false
	return true


## True when the rider's body fits beside the demon on side, 1 to the right or -1 to the left.
func _has_room(side: float) -> bool:
	var demon_box: Rect2 = KnockOff.box_of(body)
	var man_size: Vector2 = KnockOff.box_of(_rider).size
	_room.size = Vector2(man_size.x + 2.0 * _rider.safe_margin, man_size.y - 2.0 * ROOM_MARGIN)
	var face: float = demon_box.end.x if side > 0.0 else demon_box.position.x
	var middle: Vector2 = body.global_position + Vector2(face + side * _room.size.x / 2.0,
			demon_box.position.y - man_size.y / 2.0)
	_room_query.transform = Transform2D(0.0, middle)
	_room_query.collision_mask = wall_layers
	return get_world_2d().direct_space_state.intersect_shape(_room_query, 1).is_empty()


## True when no bite on a back has landed on man yet.
func _may_bite(man: CharacterBody2D) -> bool:
	var id: int = man.get_instance_id()
	if not _last_bite_frames.has(id):
		return true
	return Engine.get_physics_frames() - _last_bite_frames[id] \
			>= stats.get_back_bite_interval_frames()


## Its bite landed on the rider: it and those armed for him by other demons are put away.
func _on_hitbox_hit_landed(_hurtbox: Hurtbox) -> void:
	for index: int in range(_armed.size() - 1, -1, -1):
		var armed: DemonBackBite = _armed[index]
		if armed != self and armed._rider == _rider:
			armed._put_away()
	_put_away()
	for id: int in _last_bite_frames.keys():
		if not is_instance_id_valid(id):
			_last_bite_frames.erase(id)
	if is_instance_valid(_rider):
		_last_bite_frames[_rider.get_instance_id()] = Engine.get_physics_frames()


func _on_body_entered(entered: Node2D) -> void:
	var rider: CharacterBody2D = entered as CharacterBody2D
	if rider == null or is_instance_valid(_rider):
		return
	_rider = rider
	set_physics_process(true)


func _on_body_exited(exited: Node2D) -> void:
	if exited == _rider:
		_disarm()


## A way off the backs: which side, how far to throw him and how far he lands; INF for none.
class Exit:
	var side: float
	var distance: float = 0.0
	var reach: float = INF

	func _init(to: float) -> void:
		side = to
