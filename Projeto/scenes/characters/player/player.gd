class_name Player
extends CharacterBody2D

## A jump off the floor, or off the air a moment after leaving it.
signal jumped(late_frames: int, buffered_frames: int)
## A jump off a wall, touched or left a moment ago.
signal wall_jumped(late_frames: int, buffered_frames: int)
## Back on the floor after the air or a wall.
signal landed
## His head hit a ceiling: once each time it does, on the physics frame after the move that hit it.
signal head_bumped
## He got on a wall: the state turned to ON_WALL, once each time it does.
signal got_on_wall
## The man died: when a grab runs out of time.
signal died

## Where the player is.
enum State { ON_FLOOR, IN_AIR, ON_WALL, GRABBED }

## Name of death's modifier on the player.
const DEATH_SOURCE: StringName = &"death"
## What a death is put down to when whatever killed him does not say.
const UNKNOWN_CAUSE: StringName = &"unknown"
## Radians a surface may lean past Floor Max Angle and still count as a floor or a ceiling.
const FLOOR_ANGLE_THRESHOLD: float = 0.01
## Share of a run step under which the speed counts as on its target.
const RAMP_SNAP_SHARE: float = 0.001
## Px a frame the player is moved into a wall of the level beside him while no run input pushes.
const WALL_HUG_STEP: float = 1.0
const CORNER_SLIP: float = 0.25
## The sides a wall beside him may be on: -1 left, 1 right.
const WALL_SIDES: Array[float] = [-1.0, 1.0]
## The brambles' hold on him (ADR 0067).
const Snag := preload("res://scenes/characters/player/snag.gd")
## His death in brambles (#263).
const BrambleDeath := preload("res://scenes/characters/player/bramble_death.gd")
## Noclip Speed until the debug overlay gives its own, in px/s: about twice his top run speed.
const DEFAULT_NOCLIP_SPEED: float = 1200.0
## A wind's speed up or down, or across, under this many px/s is none.
const WIND_DEAD_ZONE: float = 1.0

@export var stats: PlayerMovementStats
## Where the run and the jump come from.
@export var input: PlayerInput
## The man's Soul Points (SP), the game's health.
@export var soul_points: SoulPoints
## Bodies on these physics layers can't be stood on.
@export_flags_2d_physics var knock_off_layers: int = 0

## The brambles' hold on him, which the strips catch him with; it puts itself here as it gets ready.
var snag: Snag = null
## How he dies when brambles kill him, which the strips call as they do.
var bramble_death: BrambleDeath = null
## Debug only, from the debug overlay's F1 (#273): hits still land, throw him and grab him.
var god_mode: bool = false
## Debug only, from the debug overlay's F2 (#273): he flies with the move keys at Noclip Speed.
var noclip: bool = false:
	set(value):
		if value == noclip:
			return
		noclip = value
		velocity = Vector2.ZERO
		_knockback_frames_left = 0
		_coyote_frames_left = 0
		_wall_coyote_frames_left = 0
		_jump_buffer_frames_left = 0
		if noclip:
			_mask_before_noclip = collision_mask
			collision_mask = 0
		else:
			collision_mask = _mask_before_noclip
## How fast he flies in noclip, in px/s.
var noclip_speed: float = DEFAULT_NOCLIP_SPEED
## In the air until the first move_and_slide() finds the floor.
var _state: State = State.IN_AIR
## Physics frames left in which Jump still works after leaving the floor without jumping.
var _coyote_frames_left: int = 0
## Physics frames left in which Jump still jumps off the last wall touched, after leaving it.
var _wall_coyote_frames_left: int = 0
## The run direction away from the last wall touched: 1 off a wall on the left, -1 on the right.
var _away_from_last_wall: float = 0.0
## Physics frames left in which a press of Jump is kept, waiting for a moment the player can jump.
var _jump_buffer_frames_left: int = 0
## Physics frames left in which the run does nothing after a wall jump.
var _wall_jump_lock_frames_left: int = 0
## What changes the movement now, by who put it there, such as &"crucifix".
var _movement_modifiers: Dictionary[StringName, MovementModifier] = {}
## Every modifier's speed_multiplier, multiplied together; 1 with none.
var _speed_multiplier: float = 1.0
## Every modifier's jump_height_multiplier, multiplied together; 1 with none.
var _jump_height_multiplier: float = 1.0
## True while any modifier blocks jumping.
var _jump_blocked: bool = false
## The wind on him now, by who blows it, such as a vent's name, in px/s.
var _winds: Dictionary[StringName, Vector2] = {}
## Every wind in _winds added together; zero with none.
var _wind: Vector2 = Vector2.ZERO
## The updrafts on him now, by who blows them, in px/s: each takes its speed off his top fall speed.
var _updrafts: Dictionary[StringName, float] = {}
## Every updraft in _updrafts added together; zero with none.
var _updraft: float = 0.0
## Physics frames left of a hit's knockback, which landing ends sooner.
var _knockback_frames_left: int = 0
## True from bounce() until he stops going up: the rise keeps the jump's own gravity.
var _bouncing: bool = false
## Says which way to shove the player off a body on Knock Off Layers.
var _knock_off: KnockOff = KnockOff.new(self)
## True from hold_still() to let_go(): nothing shoves the player off what he stands on.
var _held_still: bool = false
## True from grab() to release(): the next _update_state() puts him in GRABBED.
var _grabbed: bool = false
## True when the last _update_state() found him on the floor, so landing is heard once.
var _was_on_floor: bool = false
## True when the last _update_state() found his head against a ceiling, so a bump is heard once.
var _was_on_ceiling: bool = false
## True once he has died, so he dies once.
var _is_dead: bool = false
## True from pin(): he stays exactly where he is, in the air too.
var _pinned: bool = false
## What he died of, as die() was told; empty while alive.
var _death_cause: StringName = &""
## Which one killed him, when that matters, as the strip of spikes.
var _death_source: StringName = &""
## What the next step would hit, for _assist_onto_a_ledge(): one, kept, so no frame makes a new one.
var _ledge_hit: KinematicCollision2D = KinematicCollision2D.new()
## What a hug's step would hit, for _hug_a_wall(), kept in the same way.
var _wall_hit: KinematicCollision2D = KinematicCollision2D.new()
## True from _hug_a_wall() moving him into a wall to the end of that frame's move.
var _hugging: bool = false
## True when this physics frame began with him going up, for _assist_onto_a_ledge().
var _was_rising: bool = false
## His collision mask before noclip emptied it, given back when noclip ends.
var _mask_before_noclip: int = 0

## The drawing faces left; it is mirrored while the player faces right.
@onready var _sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	assert(stats != null, "Player: assign a PlayerMovementStats resource to Stats.")
	assert(input != null, "Player: assign a PlayerInput node to Input.")
	assert(soul_points != null, "Player: assign a SoulPoints node to Soul Points.")
	assert(stats.min_jump_height <= stats.jump_height,
			"Player: Min Jump Height is above Jump Height in Stats, so every jump is a full jump.")


## A knockback runs instead of the state's own physics until it ends.
func _physics_process(delta: float) -> void:
	if _pinned:
		velocity = Vector2.ZERO
		return
	# Dead, the body stays where it is until the room starts over: with noclip's empty mask.
	if noclip:
		if not _is_dead:
			_fly()
		return
	_was_rising = velocity.y < 0.0
	if not _was_rising:
		_bouncing = false
	_update_state()
	_shove_off_what_cannot_be_stood_on()
	if is_on_floor() and velocity.y >= 0.0 and not _knock_off.is_shoving():
		_knockback_frames_left = 0
	if is_knocked_back():
		_physics_knocked_back(delta)
	else:
		match _state:
			State.ON_FLOOR:
				_physics_on_floor(delta)
			State.IN_AIR:
				_physics_in_air(delta)
			State.ON_WALL:
				_physics_on_wall(delta)
			State.GRABBED:
				_physics_grabbed(delta)
	_assist_onto_a_ledge(delta)
	# Off only while the engine has him on a wall's side as on a floor: on a real one he needs it (#443).
	floor_block_on_wall = _is_on_a_real_floor() or not is_on_floor()
	var wanted: Vector2 = velocity
	move_and_slide()
	_end_the_hug()
	_slip_past_a_corner(wanted, delta)
	_update_facing()


## Where the player is, for what shows or follows it, such as the debug overlay and the animations.
func get_state() -> State:
	return _state


## True standing on a floor: ON_FLOOR, or GRABBED with his feet on it.
func is_standing() -> bool:
	return _state == State.ON_FLOOR or (_state == State.GRABBED and _was_on_floor)


## Puts a change to the movement on the player under source, replacing the one source had.
func add_movement_modifier(source: StringName, modifier: MovementModifier) -> void:
	assert(modifier != null, "Player: %s put no MovementModifier on the player." % source)
	remove_movement_modifier(source)
	_movement_modifiers[source] = modifier
	if not modifier.changed.is_connected(_combine_movement_modifiers):
		modifier.changed.connect(_combine_movement_modifiers)
	_combine_movement_modifiers()


## Takes source's change off the movement; nothing happens if source has none on.
func remove_movement_modifier(source: StringName) -> void:
	var modifier: MovementModifier = _movement_modifiers.get(source)
	if modifier == null:
		return
	_movement_modifiers.erase(source)
	if (modifier not in _movement_modifiers.values()
			and modifier.changed.is_connected(_combine_movement_modifiers)):
		modifier.changed.disconnect(_combine_movement_modifiers)
	_combine_movement_modifiers()


## Puts source's wind on the player, in px/s, replacing the one source had.
func set_wind(source: StringName, wind: Vector2) -> void:
	if wind == Vector2.ZERO:
		clear_wind(source)
		return
	_winds[source] = wind
	_add_up_winds()


## Takes source's wind off; nothing happens if source has none on.
func clear_wind(source: StringName) -> void:
	if _winds.erase(source):
		_add_up_winds()


## Every wind on him, added together, in px/s.
func get_wind() -> Vector2:
	return _wind


## Puts source's updraft on the player, in px/s: his fall tops out at Max Fall Speed less it, and over it he rises.
func set_updraft(source: StringName, speed: float) -> void:
	if speed <= 0.0:
		clear_updraft(source)
		return
	_updrafts[source] = speed
	_add_up_updrafts()


## Takes source's updraft off; nothing happens if source has none on.
func clear_updraft(source: StringName) -> void:
	if _updrafts.erase(source):
		_add_up_updrafts()


## Every updraft on him, added together, in px/s.
func get_updraft() -> float:
	return _updraft


## Share of the running speed kept by every modifier together: 1 with none.
func get_speed_multiplier() -> float:
	return _speed_multiplier


## Share of the jump's height kept by every modifier together: 1 with none.
func get_jump_height_multiplier() -> float:
	return _jump_height_multiplier


## True while any modifier stops the player from jumping.
func is_jump_blocked() -> bool:
	return _jump_blocked


## Throws the player as a hit does (ADR 0021): height px up.
func knock_back(direction: float, distance: float, height: float) -> void:
	var launch: Vector2 = stats.get_knockback_velocity(distance, height)
	velocity = Vector2(direction * launch.x, launch.y)
	_knockback_frames_left = stats.get_knockback_max_frames()
	_bouncing = false


## Throws the player height px up as a jump that high would, as the glutton's trampoline does.
func bounce(height: float) -> void:
	var gravity: float = stats.get_rise_gravity()
	var half_frame_of_gravity: float = gravity / Engine.physics_ticks_per_second / 2.0
	var speed: float = sqrt(2.0 * gravity * height)
	velocity.y = -(speed - half_frame_of_gravity if is_on_floor() else speed + half_frame_of_gravity)
	if is_knocked_back():
		velocity.x = 0.0
	_knockback_frames_left = 0
	_bouncing = true
	# A press kept from before, or coyote frames, would swap the throw for a jump.
	_jump_buffer_frames_left = 0
	_coyote_frames_left = 0


## True while a hit's knockback carries the player, for what shows it, such as the animations.
func is_knocked_back() -> bool:
	return _knockback_frames_left > 0


## True while his feet are on a demon, which is no floor to raise the crucifix on.
func is_on_a_demon() -> bool:
	var floor_body: CollisionObject2D = KnockOff.floor_body_of(self)
	return floor_body != null and floor_body.collision_layer & knock_off_layers != 0


## True while a shove carries him off a body he can't stand on (ADR 0022).
func is_shoved_off() -> bool:
	return _knock_off.is_shoving()


## A demon's grab (ADR 0021): from the next physics frame he is GRABBED until release().
func grab() -> void:
	_grabbed = true
	velocity = Vector2(0.0, clampf(velocity.y, 0.0, stats.grabbed_fall_speed))
	_knockback_frames_left = 0
	_bouncing = false


## Ends grab(): on the next physics frame he is on the floor, in the air or on a wall again.
func release() -> void:
	_grabbed = false


## True from grab() to release(), before the state turns to GRABBED on the next physics frame too.
func is_grabbed() -> bool:
	return _grabbed


## Holds the player where he is for something that is not a grab.
func hold_still() -> void:
	_held_still = true
	velocity = Vector2(0.0, maxf(velocity.y, 0.0))
	_knockback_frames_left = 0


## Ends hold_still(): what he stands on can shove him off again.
func let_go() -> void:
	_held_still = false


func is_held_still() -> bool:
	return _held_still


## Holds him exactly where he is, in the air too, with nothing moving him, gravity included.
func pin() -> void:
	_pinned = true
	velocity = Vector2.ZERO


## The way he faces, as his drawing shows: 1 right, -1 left.
func get_facing() -> float:
	return 1.0 if _sprite.flip_h else -1.0


## Turns his drawing to direction's side (positive right), as a run that way would; 0 leaves it.
func face(direction: float) -> void:
	if direction != 0.0:
		_sprite.flip_h = direction > 0.0


## The man dies at once, as on spikes, whatever his SP: he stops where he is.
func die(cause: StringName = UNKNOWN_CAUSE, source: StringName = &"") -> void:
	if _is_dead or is_invincible():
		return
	_is_dead = true
	_death_cause = cause if not cause.is_empty() else UNKNOWN_CAUSE
	_death_source = source
	add_movement_modifier(DEATH_SOURCE, MovementModifier.new(0.0, 1.0, true))
	hold_still()
	died.emit()


func is_dead() -> bool:
	return _is_dead


## SP the game takes from him, as a hit or brambles do: none while he is invincible.
func lose_sp(amount: float) -> void:
	if not is_invincible():
		soul_points.take_damage(amount)


## True in god mode and in noclip, the debug cheats (#273): nothing takes his SP or kills him.
func is_invincible() -> bool:
	return god_mode or noclip


## What he died of, as die() was told; empty while alive.
func get_death_cause() -> StringName:
	return _death_cause


## Which one killed him, as die() was told: the strip of spikes; empty when it does not matter.
func get_death_source() -> StringName:
	return _death_source


## The grab ran out of time: he dies of what held him.
func _on_grab_escape_died() -> void:
	var grab_escape: GrabEscape = get_node_or_null(^"GrabEscape") as GrabEscape
	die(grab_escape.get_hold_cause() if grab_escape != null else UNKNOWN_CAUSE)


## The engine takes a wall he runs into off a ledge for a floor, and he would sink a px a frame (#443).
func _is_on_a_real_floor() -> bool:
	return is_on_floor() and get_floor_angle(up_direction) <= floor_max_angle + FLOOR_ANGLE_THRESHOLD


## Changes the state from what the last move_and_slide() found.
func _update_state() -> void:
	var on_floor: bool = _is_on_a_real_floor()
	var touched_down: bool = on_floor and not _was_on_floor
	_was_on_floor = on_floor
	var on_ceiling: bool = is_on_ceiling()
	var bumped_head: bool = on_ceiling and not _was_on_ceiling
	_was_on_ceiling = on_ceiling
	var was_on_wall: bool = _state == State.ON_WALL
	if _grabbed:
		_state = State.GRABBED
	elif on_floor:
		_state = State.ON_FLOOR
	elif _held_still:
		_state = State.IN_AIR
	else:
		match _state:
			State.ON_FLOOR, State.IN_AIR, State.GRABBED:
				_state = State.ON_WALL if _is_holding_a_wall() else State.IN_AIR
			State.ON_WALL:
				if _level_wall_normal() == Vector2.ZERO:
					_state = State.IN_AIR
	if touched_down:
		landed.emit()
	if bumped_head:
		head_bumped.emit()
	if _state == State.ON_WALL and not was_on_wall:
		got_on_wall.emit()


## Turns the drawing to the last run direction; standing still keeps the last one.
func _update_facing() -> void:
	var direction: float = input.get_run_direction()
	if direction != 0.0:
		_sprite.flip_h = direction > 0.0
## On every frame he stands on a body on Knock Off Layers.
func _shove_off_what_cannot_be_stood_on() -> void:
	var direction: float = _knock_off.update(knock_off_layers, _held_still or _grabbed,
			KnockOff.STAND_ON_GROUP)
	# A bounce off a demon's top is not a shove off it: it carries him up.
	if direction == 0.0 or _bouncing:
		return
	velocity = Vector2(direction * stats.knock_off_speed, 0.0)
	_knockback_frames_left = stats.get_knockback_max_frames()


## True when the last move_and_slide() touched a wall the player can get on (ADR 0058).
func _is_holding_a_wall() -> bool:
	var normal: Vector2 = _level_wall_normal()
	if normal == Vector2.ZERO:
		return false
	var direction: float = input.get_run_direction()
	return direction == 0.0 or direction == -signf(normal.x)


## The normal of a wall of the level the last move_and_slide() touched; zero for none.
## A demon's side, on Knock Off Layers, is none: he neither slides down it nor jumps off it.
func _level_wall_normal() -> Vector2:
	for index: int in get_slide_collision_count():
		var collision: KinematicCollision2D = get_slide_collision(index)
		if _is_a_level_wall(collision):
			return collision.get_normal()
	return Vector2.ZERO


## True for a collision with a wall, not a floor nor a ceiling, on none of Knock Off Layers.
func _is_a_level_wall(collision: KinematicCollision2D) -> bool:
	var limit: float = floor_max_angle + FLOOR_ANGLE_THRESHOLD
	if collision.get_angle(up_direction) <= limit or collision.get_angle(-up_direction) <= limit:
		return false
	if collision.get_collider() == null:
		return false
	var layers: int = PhysicsServer2D.body_get_collision_layer(collision.get_collider_rid())
	return layers & knock_off_layers == 0


## Lifts the player onto a ledge he falls into with his feet a little below its top (ADR 0059).
func _assist_onto_a_ledge(delta: float) -> void:
	if (velocity.y < 0.0 or _held_still or is_knocked_back()
			or (_state != State.IN_AIR and _state != State.ON_WALL)):
		return
	var side: float = signf(velocity.x)
	# get_wall_normal() only holds while is_on_wall().
	if side == 0.0 and is_on_wall():
		side = -signf(get_wall_normal().x)
	if side == 0.0 or input.get_run_direction() == -side:
		return
	if (input.get_run_direction() == 0.0 and (_hugging or velocity.x == 0.0)
			and not _was_rising):
		return
	var step: Vector2 = Vector2(side * maxf(absf(velocity.x) * delta, 1.0), 0.0)
	if not test_move(global_transform, step, _ledge_hit) or not _is_a_level_wall(_ledge_hit):
		return
	for lift: int in range(1, floori(stats.ledge_assist_height) + 1):
		var up: Vector2 = up_direction * lift
		# A ceiling on his head: past it, test_move() finds room that is not there and he hangs (#443).
		if test_move(global_transform, up):
			return
		if not test_move(global_transform.translated(up), step):
			global_position += up + Vector2(side, 0.0)
			velocity.y = 0.0
			_wall_coyote_frames_left = 0
			_end_the_hug()
			return


## Coyote frames fill up, the wall's coyote frames and a wall jump's lock end.
func _physics_on_floor(delta: float) -> void:
	# Thrown off a demon's top, still touching it: he is on his way up, not standing.
	if _bouncing:
		_apply_run(delta, 1.0, true)
		return
	_coyote_frames_left = stats.get_coyote_frames()
	_wall_coyote_frames_left = 0
	_wall_jump_lock_frames_left = 0
	_keep_jump_press()
	if _jump_buffer_frames_left > 0:
		_jump(delta, 0)
	elif _wind.y < 0.0 or _updraft > 0.0:
		# A wind blowing up stronger than his weight lifts him off the floor, jump or not.
		_apply_vertical_wind(delta)
	_apply_run(delta, 1.0, true)


func _physics_in_air(delta: float) -> void:
	_apply_gravity(delta)
	_apply_vertical_wind(delta)
	_keep_jump_press()
	_keep_wall_touch()
	if _jump_buffer_frames_left > 0 and _wall_coyote_frames_left > 0:
		_wall_jump(delta)
	elif _jump_buffer_frames_left > 0 and _coyote_frames_left > 0:
		_jump(delta, _frames_off_the_floor())
	else:
		_run_down_counters()
	_apply_run(delta, _air_control())
	if _held_still:
		return
	for side: float in WALL_SIDES:
		_hug_a_wall(delta, side)
		if _hugging:
			return


## Gravity pulls as in the air, but the fall stops at wall_slide_speed at once.
func _physics_on_wall(delta: float) -> void:
	_apply_gravity(delta)
	_apply_vertical_wind(delta)
	velocity.y = minf(velocity.y, stats.wall_slide_speed)
	_keep_jump_press()
	_keep_wall_touch()
	var jumps: bool = _jump_buffer_frames_left > 0
	if jumps:
		_wall_jump(delta)
	else:
		_run_down_counters()
	_apply_run(delta, _air_control())
	if not jumps:
		_hug_a_wall(delta, -_away_from_last_wall)


## With no run input and no speed away from side (-1 left, 1 right).
func _hug_a_wall(delta: float, side: float) -> void:
	if side == 0.0 or input.get_run_direction() != 0.0 or velocity.x * side < 0.0:
		return
	# His own speed already carries him a step a frame into it: the hug would only take its place.
	if velocity.x * side * delta >= WALL_HUG_STEP:
		return
	var step: Vector2 = Vector2(side * WALL_HUG_STEP, 0.0)
	var after_this_frame: Transform2D = global_transform.translated(Vector2(0.0, velocity.y * delta))
	if (_is_a_level_wall_within(global_transform, step)
			and _is_a_level_wall_within(after_this_frame, step)):
		velocity.x = step.x / delta
		_hugging = true


## True if a step from where would hit a wall of the level.
func _is_a_level_wall_within(where: Transform2D, step: Vector2) -> bool:
	return test_move(where, step, _wall_hit) and _is_a_level_wall(_wall_hit)


## A hug's speed lasts its own move: once the move has put him against the wall.
func _end_the_hug() -> void:
	if _hugging:
		velocity.x = 0.0
		_hugging = false


func _slip_past_a_corner(wanted: Vector2, delta: float) -> void:
	var left_to_fall: float = wanted.y * delta - get_position_delta().y
	if wanted.y <= 0.0 or _was_on_floor or (left_to_fall < CORNER_SLIP and not is_on_floor()):
		return
	left_to_fall = maxf(left_to_fall, CORNER_SLIP)
	for side: float in WALL_SIDES:
		var out: Vector2 = Vector2(side * CORNER_SLIP, 0.0)
		if wanted.x * side < 0.0 or test_move(global_transform, out):
			continue
		if test_move(global_transform.translated(out), Vector2(0.0, left_to_fall)):
			continue
		var across: float = velocity.x
		global_position += out
		velocity = Vector2(0.0, left_to_fall / delta)
		move_and_slide()
		velocity = Vector2(across, 0.0 if is_on_floor() else wanted.y)
		return


## Noclip's flight: the move keys set his velocity at Noclip Speed, in eight directions.
func _fly() -> void:
	_update_state()
	var direction: Vector2 = Vector2(input.get_run_direction(), input.get_vertical_direction())
	velocity = direction.limit_length(1.0) * noclip_speed
	move_and_slide()
	_update_facing()


## Held by a demon: gravity pulls off the floor, up to Grabbed Fall Speed.
func _physics_grabbed(delta: float) -> void:
	if not is_on_floor():
		_apply_gravity(delta)
		velocity.y = minf(velocity.y, stats.grabbed_fall_speed)
	velocity.x = 0.0
	_jump_buffer_frames_left = 0
	_coyote_frames_left = 0
	_wall_coyote_frames_left = 0
	_wall_jump_lock_frames_left = 0


## A knockback carries the player at the speed across it threw him at: gravity pulls off the floor.
func _physics_knocked_back(delta: float) -> void:
	if not is_on_floor():
		_apply_gravity(delta)
	_keep_jump_press()
	_run_down_counters()
	_knockback_frames_left -= 1


func _apply_gravity(delta: float) -> void:
	velocity.y = move_toward(velocity.y, stats.max_fall_speed, _current_gravity() * delta)


## Falling, and a knockback all the way, use fall_gravity.
func _current_gravity() -> float:
	if velocity.y >= 0.0 or is_knocked_back():
		return stats.fall_gravity
	if input.is_jump_held() or _bouncing:
		return stats.get_rise_gravity()
	return stats.get_jump_cut_gravity()


## Keeps a press of Jump on its own frame and for Jump Buffer's frames after it.
func _keep_jump_press() -> void:
	if _jump_blocked:
		_jump_buffer_frames_left = 0
		return
	if input.is_jump_just_pressed():
		# One frame for the press itself, then Jump Buffer's frames.
		_jump_buffer_frames_left = stats.get_jump_buffer_frames() + 1


## Keeps a touch of a wall on its own frame and for Coyote Time's frames after it.
func _keep_wall_touch() -> void:
	var normal: Vector2 = _level_wall_normal()
	if normal != Vector2.ZERO:
		# One frame for the touch itself, then Coyote Time's frames.
		_wall_coyote_frames_left = stats.get_coyote_frames() + 1
		_away_from_last_wall = signf(normal.x)


## One frame less for a kept press of Jump, both kinds of coyote frames and a wall jump's lock.
func _run_down_counters() -> void:
	if _jump_buffer_frames_left > 0:
		_jump_buffer_frames_left -= 1
	if _coyote_frames_left > 0:
		_coyote_frames_left -= 1
	if _wall_coyote_frames_left > 0:
		_wall_coyote_frames_left -= 1
	if _wall_jump_lock_frames_left > 0:
		_wall_jump_lock_frames_left -= 1


## A jump off the floor, late_frames after leaving it (0 on it).
func _jump(delta: float, late_frames: int) -> void:
	var buffered_frames: int = _frames_the_press_waited()
	_take_off(delta)
	jumped.emit(late_frames, buffered_frames)


## Jumps as from the floor, and also away from the last wall touched at top running speed.
func _wall_jump(delta: float) -> void:
	var late_frames: int = _frames_off_the_wall()
	var buffered_frames: int = _frames_the_press_waited()
	_take_off(delta)
	velocity.x = _away_from_last_wall * _top_run_speed()
	_wall_jump_lock_frames_left = stats.get_wall_jump_lock_frames()
	wall_jumped.emit(late_frames, buffered_frames)


## Uses the kept press and both kinds of coyote frames up.
func _take_off(delta: float) -> void:
	_bouncing = false
	_jump_buffer_frames_left = 0
	_coyote_frames_left = 0
	_wall_coyote_frames_left = 0
	# Physics moves the player at its speed at the start of each frame, which overshoots the peak.
	var half_frame_of_gravity: float = stats.get_rise_gravity() * delta / 2.0
	var jump_velocity: float = stats.get_jump_velocity() * sqrt(_jump_height_multiplier)
	velocity.y = -(jump_velocity - half_frame_of_gravity)


## How many physics frames ago the player left the floor, while coyote frames are left.
func _frames_off_the_floor() -> int:
	return stats.get_coyote_frames() + 1 - _coyote_frames_left


## How many physics frames ago the player last touched a wall.
func _frames_off_the_wall() -> int:
	return stats.get_coyote_frames() + 1 - _wall_coyote_frames_left


## How many physics frames the kept press of Jump has waited.
func _frames_the_press_waited() -> int:
	return stats.get_jump_buffer_frames() + 1 - _jump_buffer_frames_left


## The share of the floor's run control kept off the floor: none while a wall jump's lock lasts.
func _air_control() -> float:
	return 0.0 if _wall_jump_lock_frames_left > 0 else stats.air_control


## Speeds up and slows down with the times in Stats, up to the top speed the modifiers leave.
func _apply_run(delta: float, control: float, on_floor: bool = false) -> void:
	var direction: float = input.get_run_direction()
	var ramp_time: float = stats.time_to_max_speed if direction != 0.0 else stats.time_to_stop
	var top_speed: float = _top_run_speed()
	var target_speed: float = direction * top_speed
	if _wind.x != 0.0:
		target_speed = _wind_run_target(direction, top_speed, on_floor)
		if not on_floor:
			control = stats.wind_grip
	var step: float = top_speed / ramp_time * control * delta
	velocity.x = move_toward(velocity.x, target_speed, step)
	if absf(velocity.x - target_speed) < step * RAMP_SNAP_SHARE:
		velocity.x = target_speed


## The speed across a run aims at in a wind across.
func _wind_run_target(direction: float, top_speed: float, on_floor: bool) -> float:
	if on_floor:
		var push: float = signf(_wind.x) * maxf(absf(_wind.x) - stats.ground_friction, 0.0)
		var run: float = direction * top_speed
		if direction * _wind.x < 0.0:
			run *= maxf(stats.min_ground_share, 1.0 - absf(_wind.x) * stats.ground_drag)
		return run + push
	if _wall_jump_lock_frames_left > 0:
		return _wind.x + _away_from_last_wall * top_speed
	return _wind.x + _run_strength(direction) * top_speed


## How hard the run leans, -1 to 1, on the side of direction: the input's strength.
func _run_strength(direction: float) -> float:
	var strength: float = clampf(input.get_run_strength(), -1.0, 1.0)
	return strength if signf(strength) == direction else direction


## A wind blowing up or down, or an updraft, brings his speed up or down at Wind Lift Accel, on top of gravity.
func _apply_vertical_wind(delta: float) -> void:
	if _wind.y > 0.0:
		if velocity.y < _wind.y:
			velocity.y = move_toward(velocity.y, _wind.y, stats.wind_lift_accel * delta)
		return
	# Blowing up, a wind holds his fall at his weight less its speed, an updraft at his top fall speed less its.
	var slowest: float = INF
	if _wind.y < 0.0:
		slowest = _wind.y + stats.body_weight
	if _updraft > 0.0:
		slowest = minf(slowest, stats.max_fall_speed - _updraft)
	if velocity.y > slowest:
		velocity.y = move_toward(velocity.y, slowest, stats.wind_lift_accel * delta)


## Adds every wind in _winds together, once per change instead of once per frame.
func _add_up_winds() -> void:
	_wind = Vector2.ZERO
	for wind: Vector2 in _winds.values():
		_wind += wind
	if absf(_wind.x) < WIND_DEAD_ZONE:
		_wind.x = 0.0
	if absf(_wind.y) < WIND_DEAD_ZONE:
		_wind.y = 0.0


## Adds every updraft in _updrafts together, once per change instead of once per frame.
func _add_up_updrafts() -> void:
	_updraft = 0.0
	for speed: float in _updrafts.values():
		_updraft += speed
	if _updraft < WIND_DEAD_ZONE:
		_updraft = 0.0


## Max Run Speed, as the modifiers leave it.
func _top_run_speed() -> float:
	return stats.max_run_speed * _speed_multiplier


## Multiplies every modifier's shares together, and blocks jumping if any of them does.
func _combine_movement_modifiers() -> void:
	_speed_multiplier = 1.0
	_jump_height_multiplier = 1.0
	_jump_blocked = false
	for modifier: MovementModifier in _movement_modifiers.values():
		_speed_multiplier *= modifier.speed_multiplier
		_jump_height_multiplier *= modifier.jump_height_multiplier
		_jump_blocked = _jump_blocked or modifier.blocks_jump
