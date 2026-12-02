class_name VomitSpit
extends CharacterBody2D

## The glutton's spit (S3.28): a lump flung from its mouth in an arc that falls on the man's feet.
## Hitting his body, through HitArea, it takes Spit Damage from him and is gone; hitting a floor, a
## top that faces up, or a wall, it leaves a puddle (VomitPuddle) there, lying on the floor or
## clinging to the wall, and is gone; a ceiling only stops it. As a puddle's spill (spill_from), it
## is what was left of a puddle past an edge, a thick drop that falls off it: it hurts no one, slides
## down a wall it meets, never sticking to it, and on a floor makes a puddle as wide as what was left.
## The man's raised crucifix reaches it through its Repellable, a ReachRepellable, which moves nothing:
## the spit bounces off the edge of that reach as a ball off a wall, with no speed gained, and it is
## a drip from then on: it hurts no one, and it falls with gravity and makes a puddle of Puddle Width
## where it lands. As spray (spray), it is a bit of the pour that was inside the crucifix's reach as
## it went up: it bounces off as the spit does, hurts no one and is gone where it lands, with no
## puddle.
## It moves with move_and_collide, so a one-way platform lets it up through and stops it coming
## down, and it is on no layer, so nothing stops on it. It goes in the glutton's parent, so it flies
## on whatever the glutton does next.

## The puddle's scene, loaded as the spit leaves one, not with the spit: a puddle spills spits, so
## each preloading the other would be a loop.
const PUDDLE_SCENE_PATH: String = "res://scenes/characters/demon/glutton/vomit_puddle.tscn"
## The least upward share of a surface's normal for the spit to count it a floor it leaves a puddle
## on, and the least sideways share for a wall: past 45 degrees from flat it is a wall, and one
## that faces down past that is a ceiling.
const FLOOR_NORMAL_UP: float = 0.7
## Seconds a spit that falls on nothing flies before it is gone.
const MAX_FLIGHT_TIME: float = 5.0
## Speed, in px/s, at which a spill leaves the edge it falls off: enough to clear it, as thick vomit
## flows off rather than leaping.
const SPILL_SPEED: float = 120.0

## The glutton's Stats: its gravity, its damage and the puddle it leaves.
var _stats: GluttonStats
## As a spill or a drip, the width of the puddle it makes; 0 for a spit.
var _spill_width: float = 0.0
## True as the pour's spray: no puddle where it lands.
var _spray: bool = false
## Physics frames left before a spit that falls on nothing is gone.
var _frames_left: int = 0
## True once it has hit something, so it hits once.
var _done: bool = false

@onready var _hit_area: Area2D = $HitArea
## The spit's body, whose edge, not its middle, comes down on the floor.
@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _repellable: Repellable = $Repellable


## The take-off velocity of a spit from from to to, both in the world, for an arc that peaks
## arc_height px over the higher of the two and falls at gravity px/s²: up as fast as it takes to
## rise to the peak, and across fast enough to get to to's x as it comes down to to's y. The spit
## gains its gravity before each move, so half a frame of it goes on the upward speed to keep the
## arc on its sums.
static func get_launch_velocity(from: Vector2, to: Vector2, arc_height: float,
		gravity: float) -> Vector2:
	var peak_y: float = minf(from.y, to.y) - arc_height
	var up_speed: float = sqrt(2.0 * gravity * (from.y - peak_y))
	var time: float = up_speed / gravity + sqrt(2.0 * (to.y - peak_y) / gravity)
	var frame_time: float = 1.0 / Engine.physics_ticks_per_second
	return Vector2((to.x - from.x) / time, -(up_speed + gravity * frame_time / 2.0))


func _ready() -> void:
	_hit_area.body_entered.connect(_on_hit_area_body_entered)
	_repellable.repelled.connect(_on_repellable_repelled)


## Flings the spit, in the tree, from where it is onto to, in the world, with the glutton's stats:
## its middle aimed its radius over to, so its edge comes down on to's height.
func launch_at(stats: GluttonStats, to: Vector2) -> void:
	var radius: float = (_shape.shape as CircleShape2D).radius
	launch(stats, get_launch_velocity(global_position, to + Vector2(0.0, -radius),
			stats.spit_arc_height, stats.spit_gravity))


## Flings the spit at launch_velocity, with the glutton's stats.
func launch(stats: GluttonStats, launch_velocity: Vector2) -> void:
	_stats = stats
	velocity = launch_velocity
	_frames_left = roundi(MAX_FLIGHT_TIME * Engine.physics_ticks_per_second)


## As a puddle's spill, in the tree: falls off edge, a floor's end in the world, going along, from
## just past it and just over the floor's height, so it never touches the edge, and makes a puddle
## width px wide where it lands.
func spill_from(stats: GluttonStats, edge: Vector2, along: Vector2, width: float) -> void:
	var radius: float = (_shape.shape as CircleShape2D).radius
	global_position = edge + along * (radius + 1.0) + Vector2(0.0, -radius - 1.0)
	_spill_width = width
	launch(stats, along * SPILL_SPEED)


## As the pour's spray, in the tree: a drop of the stream flying at launch_velocity from where it
## is, inside the crucifix's reach, for the crucifix to bounce off as it bounces a spit. It hurts no
## one and is gone where it lands, with no puddle.
func spray(stats: GluttonStats, launch_velocity: Vector2) -> void:
	_spray = true
	launch(stats, launch_velocity)


## True while it is a puddle's spill, a drip the crucifix pushed or spray: nothing that hurts.
func is_spill() -> bool:
	return _spill_width > 0.0 or _spray


func _physics_process(delta: float) -> void:
	if _done or _stats == null:
		return
	_frames_left -= 1
	if _frames_left <= 0:
		_end()
		return
	velocity.y += _stats.spit_gravity * delta
	var hit: KinematicCollision2D = move_and_collide(velocity * delta)
	if hit == null:
		return
	if _spray:
		_end()
		return
	var surface: Vector2 = hit.get_normal()
	if surface.y <= -FLOOR_NORMAL_UP:
		_leave_puddle(hit.get_position(), Vector2.UP)
	elif absf(surface.x) >= FLOOR_NORMAL_UP:
		if is_spill():
			velocity.x = 0.0
			return
		_leave_puddle(hit.get_position(), Vector2(signf(surface.x), 0.0))
	_end()


## A puddle where it hit, at at in the world, in the spit's parent, on a surface that faces
## facing: up for a floor, left or right for a wall. Put there before it goes in the tree, where it
## finds how far the surface goes.
func _leave_puddle(at: Vector2, facing: Vector2) -> void:
	var puddle: VomitPuddle = (load(PUDDLE_SCENE_PATH) as PackedScene).instantiate() as VomitPuddle
	puddle.stats = _stats
	puddle.normal = facing
	puddle.width = _spill_width
	var parent: Node2D = get_parent() as Node2D
	puddle.position = parent.to_local(at) if parent != null else at
	add_sibling(puddle)


func _end() -> void:
	_done = true
	queue_free()


## The crucifix at origin reached it, through its Repellable: it is a drip from now on, and it
## bounces off the edge of that reach as a ball off a wall: what of its flight went at the crucifix
## turns round, as fast, and the rest goes on. It gains no speed, and it does nothing while it already
## flies away.
func _on_repellable_repelled(origin: Vector2) -> void:
	if _stats == null:
		return
	if not is_spill():
		_spill_width = _stats.puddle_width
	var normal: Vector2 = origin.direction_to(global_position)
	if normal == Vector2.ZERO:
		normal = Vector2.UP
	var into: float = velocity.dot(normal)
	if into < 0.0:
		velocity -= 2.0 * into * normal


func _on_hit_area_body_entered(body: Node2D) -> void:
	var man: Player = body as Player
	if man == null or _done or is_spill():
		return
	SpDrainArea.take_sp(man, _stats.spit_damage, SpDrainArea.VOMIT_CAUSE)
	_end()
