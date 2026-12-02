class_name VomitPour
extends SpDrainArea

## The glutton's pour (S3.28): a stream from its mouth in the shape of an L, the foot Pour Reach px
## ahead of the mouth at its height, and then straight down to whatever is first under its end: a
## floor, however far with no Pour Max Length, or no further than that with one (GluttonStats
## get_pour_fall_limit), or the man, on whose head it lands as on a floor, never falling through
## him. It looks for that on every physics frame, with Landing, as wide as the stream. The stream
## runs along it as liquid does: its front leaves the mouth at Pour Speed and, past the foot, falls
## from no speed down at Pour Gravity, so it takes a while to get down; there it rests, and should
## what it rests on go, as the man stepping out from under it, it falls on from there, from no speed
## again. Once stop() is called, as the glutton stops pouring, its tail leaves the mouth and runs the
## same way, so the last drop makes the whole trip, and the stream is gone once the tail is down,
## on the floor or on the man. The man's raised crucifix pushes it as it pushes all else, through its
## ReachRepellable: the stream, more of it at once than a spit, weighs more (its Weight), but not
## enough to get in, so its fall stops at the edge of the crucifix's reach, as on a floor, an
## umbrella over the man; what of it was already inside as the crucifix went up splashes out as
## spray (VomitSpit.spray), once. With the end of its foot inside that reach, it has no fall at all.
## The crucifix let down, it falls on from where it stopped.
## Only what lies between its tail and its front takes Pour SP Per Second
## from the man in it. It goes in the world, by the glutton, as the spit does, so it falls on
## whatever the glutton does next. Its origin is the mouth; only its own physics frames count, so the
## pause never shortens it.

## How far into what it lands on, in px, the stream reaches, so the man it lands on is inside it.
const CONTACT_DEPTH: float = 6.0
## How long, in px, the second, close look for what the stream lands on is.
const CLOSE_LOOK: float = 128.0
const SPRAY_SCENE: PackedScene = preload("res://scenes/characters/demon/glutton/vomit_spit.tscn")

## On, it draws over its art the pieces that take SP, to see where the stream hurts; off for the
## game once the art is tuned to them.
@export var show_hitbox: bool = true
## The colour those pieces are drawn in, and their outline.
@export var hitbox_color: Color = Color(1.0, 0.1, 0.4, 0.3)
@export var hitbox_outline: Color = Color(1.0, 0.1, 0.4, 0.9)

var _stats: GluttonStats
## 1 when it pours to the right, -1 to the left.
var _way: float = 1.0
## How long its foot and its fall are, in px: the fall down to what is under it now.
var _reach: float = 0.0
var _fall: float = 0.0
## Seconds since it started, and since it was stopped; -1 while its mouth still pours.
var _time: float = 0.0
var _stopped_at: float = -1.0
## Where its front stands along its L, in px from the mouth; and, once it has come to rest on
## something, where it rested and when, so it falls on from there should that go; -1 before.
var _front: float = 0.0
var _rested_at: float = -1.0
var _rested_since: float = 0.0
## True while the crucifix stops its fall short of what it would land on.
var _held_off: bool = false
## How far it would fall with no crucifix, in px.
var _open_fall: float = 0.0

## The stream's two pieces: the foot of the L, ahead of the mouth, and its fall.
@onready var _foot: CollisionShape2D = $Foot
@onready var _drop: CollisionShape2D = $Drop
## Looks down from the end of the foot, as wide as the stream, for what it lands on: the world,
## one-way platforms and the man's body.
@onready var _landing: ShapeCast2D = $Landing
## What the crucifix pushes: the whole of its fall, down to what it would land on with no crucifix,
## so the crucifix finds it before its front gets there and still does once it has stopped it.
@onready var _repellable: ReachRepellable = $Repellable
@onready var _repellable_shape: CollisionShape2D = $Repellable/RepellableShape


## How the stream's front and tail stand along its L, in px from the mouth, at t seconds since they
## left it: Pour Speed along the foot, reach px long, and past it a fall from no speed down at
## gravity px/s².
static func distance_at(t: float, speed: float, gravity: float, reach: float) -> float:
	if t <= 0.0:
		return 0.0
	var along_time: float = reach / speed
	if t <= along_time:
		return speed * t
	var falling: float = t - along_time
	return reach + gravity * falling * falling / 2.0


func _ready() -> void:
	super()
	_foot.shape = RectangleShape2D.new()
	_drop.shape = RectangleShape2D.new()
	_landing.shape = RectangleShape2D.new()
	_repellable_shape.shape = RectangleShape2D.new()
	_repellable_shape.disabled = true
	draining = false
	_show(0.0, 0.0)


## Starts the stream at its mouth, where it is in the world, going way, 1 right or -1 left, with
## the glutton's stats: finds what it falls on, and starts its front off.
func start(stats: GluttonStats, way: float) -> void:
	_stats = stats
	_way = way
	_reach = stats.pour_reach
	sp_per_second = stats.pour_sp_per_second
	_landing.position = Vector2(_way * _reach, 0.0)
	(_landing.shape as RectangleShape2D).size = Vector2(stats.pour_width, 2.0)
	_time = 0.0
	_stopped_at = -1.0
	_front = 0.0
	_rested_at = -1.0
	_find_what_it_falls_on()
	draining = true


## Its mouth stops pouring: the tail leaves it now, and the stream is gone once that is down.
func stop() -> void:
	if _stats != null and _stopped_at < 0.0:
		_stopped_at = _time


## How long the whole L is now, in px: its foot and its fall to what is under it.
func get_length() -> float:
	return _reach + _fall


## How long the foot of its L is, in px, and which way it goes: 1 right, -1 left. For its art.
func get_reach() -> float:
	return _reach


func get_way() -> float:
	return _way


## True once its mouth has stopped and its tail runs down. For its art.
func is_stopped() -> bool:
	return _stopped_at >= 0.0


## Where its front and its tail stand along its L now, in px from the mouth.
func get_front() -> float:
	return _front


## The tail runs as liquid does, never past the front, which may have stopped on the man.
func get_tail() -> float:
	if _stopped_at < 0.0:
		return 0.0
	return minf(minf(_along(_time - _stopped_at), get_length()), _front)


## Where its two pieces lie in the world now, the foot of the L and its fall; an empty one where
## there is none of the stream yet, or none left.
func get_world_pieces() -> Array[Rect2]:
	var pieces: Array[Rect2] = []
	for shape: CollisionShape2D in [_foot, _drop]:
		if shape.disabled:
			pieces.append(Rect2())
		else:
			var size: Vector2 = (shape.shape as RectangleShape2D).size
			pieces.append(Rect2(shape.global_position - size / 2.0, size))
	return pieces


## The stream runs on: it finds what it falls on now, its front and tail move, its pieces follow
## them, and it takes the SP. Gone once its tail is down.
func _physics_process(delta: float) -> void:
	if _stats == null:
		return
	_time += delta
	var was_held_off: bool = _held_off
	var front_before: float = _front
	_find_what_it_falls_on()
	if _held_off and not was_held_off and front_before > _reach + _fall:
		_splash(_fall, front_before, get_tail())
	_move_the_front()
	var tail: float = get_tail()
	if tail >= get_length():
		set_physics_process(false)
		queue_free()
		return
	_show(tail, _front)
	if show_hitbox:
		queue_redraw()
	super(delta)


## With Show Hitbox, its pieces that take SP, over its art, which draws behind it.
func _draw() -> void:
	if not show_hitbox:
		return
	for shape: CollisionShape2D in [_foot, _drop]:
		if shape.disabled:
			continue
		var size: Vector2 = (shape.shape as RectangleShape2D).size
		var rect: Rect2 = Rect2(shape.position - size / 2.0, size)
		draw_rect(rect, hitbox_color)
		draw_rect(rect, hitbox_outline, false, 1.0)


## How far the fall goes now: down to what it would land on (_find_the_landing), cut short at the
## edge of the reach of a crucifix that pushes it, CONTACT_DEPTH inside, so the crucifix goes on
## finding it; none with the end of its foot inside that reach.
func _find_what_it_falls_on() -> void:
	_find_the_landing()
	_open_fall = _fall
	_lay_the_open_fall()
	_held_off = false
	if not _repellable.is_pushed():
		return
	var centre: Vector2 = _repellable.get_origin()
	var radius: float = _repellable.get_reach()
	var across: float = global_position.x + _way * _reach - centre.x
	if absf(across) >= radius:
		return
	var edge_y: float = centre.y - sqrt(radius * radius - across * across)
	var cut: float = maxf(edge_y - global_position.y + CONTACT_DEPTH, 0.0)
	if cut < _fall:
		_fall = cut
		_held_off = true


## Down to the first thing Landing finds under the end of the foot, and CONTACT_DEPTH into it, or
## the fall's limit with nothing there. A long cast finds its contact only roughly, so a second one,
## CLOSE_LOOK px long, looks again round where the first stopped.
func _find_the_landing() -> void:
	var limit: float = _stats.get_pour_fall_limit()
	_fall = limit
	if not _cast(0.0, limit):
		return
	var near: float = maxf(_landing.get_closest_collision_safe_fraction() * limit - CLOSE_LOOK / 2.0,
			0.0)
	if not _cast(near, CLOSE_LOOK):
		_cast(0.0, limit)
	var top: float = INF
	for index: int in _landing.get_collision_count():
		top = minf(top, _landing.get_collision_point(index).y)
	_fall = maxf(top - global_position.y + CONTACT_DEPTH, 1.0)


## Lays what the crucifix pushes along the whole fall it would make with no crucifix, while its
## mouth pours or its tail runs.
func _lay_the_open_fall() -> void:
	var half: float = _stats.pour_width / 2.0
	_repellable_shape.disabled = _fall <= 0.0
	(_repellable_shape.shape as RectangleShape2D).size = Vector2(2.0 * half, _fall)
	_repellable_shape.position = Vector2(_way * _reach, _fall / 2.0)


## As the crucifix first stops its fall, what of the stream was already inside its reach, from the
## cut down to where its front was, splashes: a drop of spray every Pour Width along it, each
## falling as fast as the stream was there, for the crucifix to bounce off as it bounces a spit.
## After that it splashes no more: the crucifix only holds it, as an umbrella.
func _splash(cut: float, front_before: float, tail: float) -> void:
	var from: float = maxf(_reach + cut, tail)
	var to: float = minf(front_before, _reach + _open_fall)
	var along: float = from + _stats.pour_width / 2.0
	while along < to:
		var depth: float = along - _reach
		var at: Vector2 = global_position + Vector2(_way * _reach, depth)
		var drop: VomitSpit = SPRAY_SCENE.instantiate() as VomitSpit
		var parent: Node2D = get_parent() as Node2D
		drop.position = parent.to_local(at) if parent != null else at
		add_sibling(drop)
		drop.spray(_stats, Vector2(0.0, sqrt(2.0 * _stats.pour_gravity * depth)))
		along += _stats.pour_width


## True while the crucifix stops its fall short of what it would land on.
func is_held_off() -> bool:
	return _held_off


## Casts Landing down from from px under the end of the foot, length px long; true if it hits.
func _cast(from: float, length: float) -> bool:
	_landing.position = Vector2(_way * _reach, from)
	_landing.target_position = Vector2(0.0, length)
	_landing.force_shapecast_update()
	return _landing.is_colliding()


## The front runs as liquid does (distance_at); come down to what it falls on, it rests there, and
## should that go, it falls on from where it rested, from no speed.
func _move_the_front() -> void:
	var free: float = _along(_time)
	if _rested_at >= 0.0:
		var since: float = _time - _rested_since
		free = _rested_at + _stats.pour_gravity * since * since / 2.0
	if free >= get_length():
		_front = get_length()
		_rested_at = _front
		_rested_since = _time
	else:
		_front = free


## Lays its pieces along what lies between tail and front. Its art (VomitPourArt) draws them.
func _show(tail: float, front: float) -> void:
	var foot: Rect2 = Rect2()
	var drop: Rect2 = Rect2()
	if _stats != null:
		var half: float = _stats.pour_width / 2.0
		var foot_from: float = maxf(tail, 0.0)
		var foot_to: float = minf(front, _reach)
		if foot_to > foot_from:
			var left: float = minf(_way * foot_from, _way * foot_to)
			foot = Rect2(left, -half, foot_to - foot_from, 2.0 * half)
		var drop_from: float = maxf(tail, _reach) - _reach
		var drop_to: float = minf(front, _reach + _fall) - _reach
		if drop_to > drop_from:
			drop = Rect2(_way * _reach - half, drop_from, 2.0 * half, drop_to - drop_from)
	_lay(_foot, foot)
	_lay(_drop, drop)


## Puts shape on rect, or turns it off for an empty one.
func _lay(shape: CollisionShape2D, rect: Rect2) -> void:
	var empty: bool = rect.size.x <= 0.0 or rect.size.y <= 0.0
	shape.disabled = empty
	if empty:
		return
	(shape.shape as RectangleShape2D).size = rect.size
	shape.position = rect.get_center()


func _along(t: float) -> float:
	return distance_at(t, _stats.pour_speed, _stats.pour_gravity, _reach)
