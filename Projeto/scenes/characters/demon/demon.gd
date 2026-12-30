class_name Demon
extends DemonBase

## A demon that chases the man: the one scene of every level's demons (ADR 0019).

## The demon changed from previous to current this physics frame.
signal state_changed(previous: State, current: State)
## The demon started warning of attack this physics frame, right after state_changed to WARNING.
signal warning_started(attack: DemonAttack)
## The demon's attack landed on a Hurtbox this physics frame.
signal attack_landed(attack: DemonAttack)
## The demon barked this physics frame at a man out of its reach (ADR 0039).
signal barked(hops: bool)
## The demon left its floor this physics frame, jumping up a step or leaping down off its end.
signal took_off
## The demon landed this physics frame from a jump up a step or a leap down off the end of its.
signal landed
## The man's crucifix hit the demon this physics frame and throws it off (ADR 0021).
signal repelled

## What the demon is doing, as the art, the sounds and the tests read it.
enum State {
	IDLE, CHASE, WARNING, LUNGE, REPELLED, RETREAT, GRAB, THROWN, STUNNED, RETURN, OUT_OF_REACH,
	PATROL, ALERT, SEARCH, JUMP, DROP, CHARMED,
}

## How far apart, in px, the floor is looked for along a lunge: half a tile, so no hole is missed.
const FLOOR_CHECK_STEP: float = 24.0
## How near its post, in px, a demon walking back has to be to be there.
const POST_REACH: float = 1.0
## How far above or below its post, in px.
const POST_HEIGHT_TOLERANCE: float = 1.0
## How much higher than its reach, in px, the man has to stand to be out of it.
const REACH_TOLERANCE: float = 1.0
## How far into each other, in px, the demon's body and the man's may be and still only touch.
const OVERLAP_TOLERANCE: float = 1.0
## How far into a step, in px past the demon's front, StepCheck looks down for its top.
const STEP_CHECK_INSET: float = 8.0
## How much higher than a step's top, in px, the demon's jump peaks, so its feet clear the corner.
const JUMP_CLEARANCE: float = 12.0
## How far above and below a spot, in px, the demon looks for a floor's top there.
const FLOOR_UNDER_REACH: float = DemonTrail.SAME_FLOOR_TOLERANCE + 1.0
## How far past Pack Spacing, in px, another demon still counts as in this one's way.
const PACK_TOLERANCE: float = 1.0
## The states in which the demon's own move carries it, a lunge, a throw or a leap.
const STATES_THAT_CARRY_IT: Array[State] = [State.LUNGE, State.THROWN, State.JUMP, State.DROP]
## How far under the demon's feet, in px, its floor may be for its hit to hold: over a lunge's height.
const HOLD_REACH: float = 64.0
## Most px between the floors under the demon and under the man for its hit to hold him.
const HOLD_FLOOR_STEP: float = 48.0
## The states of the hunt, in which the demon goes after the man to attack him (_hunts).
const HUNT_STATES: Array[State] = [State.CHASE, State.WARNING]
## The states in which the demon may hold a turn to attack the man: the chase.
const STATES_WITH_TURN: Array[State] = [State.CHASE, State.WARNING, State.LUNGE]
## How high over a step's top, in px, the demon's feet are as its front gets to the corner.
const CORNER_CLEARANCE: float = JUMP_CLEARANCE / 2.0
## How far under its floor's top, in px, StepCheck looks back along it for where it ends.
const FLOOR_SIDE_DEPTH: float = 2.0
## How near an end of its pacing, in px.
const PACE_END_REACH: float = 1.0
## The most physics frames a leap or a jump is played out for before it counts as landing nowhere.
const MAX_ARC_FRAMES: int = 600

## The demons that hold a turn to attack a man, by his instance id, shared by all demons.
static var _turns: Dictionary[int, Array] = {}

@export var stats: DemonStats
## Bodies on these physics layers can't be stood on.
@export_flags_2d_physics var knock_off_layers: int = 0
## How far past its body, in px, the demon has to be awake.
@export_range(0.0, 4000.0, 8.0, "suffix:px") var activity_reach: float = 0.0

var _state: State = State.IDLE
## One DemonState of each State, at its State's index (ADR 0034), made in _ready.
var _states: Array[DemonState] = []
var _current: DemonState = null
## What keeps the demon from noticing the man, by source, as a tutorial's lesson does.
var _kept_from_noticing_by: Array[StringName] = []
## The man while the demon chases him, and what it remembers of him once he is hidden (ADR 0037).
var _target: DemonTarget = DemonTarget.new()
## The other demons inside the pack area: about on this one's floor, near enough to keep apart from.
var _packmates: Array[Demon] = []
## The attack the demon warns for and then makes, chosen when the warning starts.
var _attack: DemonAttack = null
## Physics frames left, after a bite on the run, before the demon can attack again.
var _recover_frames_left: int = 0
## Physics frames left in which the bite on the run just made can land.
var _bite_frames_left: int = 0
## True from the end of a bite's warning until its Bite Time is over, when the demon backs off.
var _retreat_after_bite: bool = false
## While the demon paces as it keeps back from the man: true as it heads for the far end.
var _paces_out: bool = true
## What the pacing demon found of the other demons on its floor near it on its last pass over them.
var _held_back_by_packmate: Array[bool] = [false, false]
var _overlapping_ahead: PackedInt32Array = [0, 0]
var _overlapping_behind: PackedInt32Array = [0, 0]
## Rolls the attacks' chances.
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Where this demon's Chase Speed, Retreat Speed and Retreat Distance fall within Pack Variation.
var _chase_speed_draw: float = 0.0
var _retreat_speed_draw: float = 0.0
var _retreat_distance_draw: float = 0.0
## Physics frames the demon still waits, able to attack, before it may (Max Hesitation).
var _hesitation_frames_left: int = -1
## The physics frame attack_to_start was last asked on, and its answer then, null for no attack.
var _asked_on_frame: int = -1
var _answer: DemonAttack = null
## The instance id of the man the demon holds a turn to attack, or 0 while it holds none (ADR 0053).
var _turn_man_id: int = 0
## The demon's post, its home, which never changes (ADR 0043): where the level put it.
var _post: Vector2 = Vector2.ZERO
## True once the demon has stood on the floor at its post, and so has the y of its post.
var _post_on_floor: bool = false
## Where along its floor the demon stands and patrols around for now: its post's x, or.
var _stand_x: float = 0.0
## The way the demon came from its post's floor to the one it stands on, which its way back undoes.
var _way: DemonPath = DemonPath.new()
## With Follows Trail, the man's trail since the demon took after him, which it goes by (#271).
var _trail: DemonTrail = DemonTrail.new()
## Physics frames the demon still lets go of the man's trail for, after a step of it stopped it.
var _trail_wait_frames: int = 0
var _trail_landings_seen: int = 0
## True from the frame the demon takes off up a step or down off the end of its floor until it.
var _off_its_floor: bool = false
## Where test_move finds the wall in the demon's way to a man above it.
var _wall_ahead: KinematicCollision2D = KinematicCollision2D.new()
var _room_test: PhysicsTestMotionParameters2D = PhysicsTestMotionParameters2D.new()
var _room_test_skips: RID = RID()
## Says which way to shove the demon off a body on Knock Off Layers.
var _knock_off: KnockOff = KnockOff.new(self)
## True if the demon was shoved off the man on the last physics frame.
var _was_shoving: bool = false
## The way the demon last moved along the floor, 1 for right and -1 for left.
var _last_way: float = 0.0
var _since_turn: float = INF
var _man_side_then: float = 0.0

@onready var _senses: DemonSenses = %Senses
## Finds the other demons within Pack Spacing of this one's body, to either side.
@onready var _pack_area: Area2D = %PackArea
@onready var _pack_shape: CollisionShape2D = %PackShape
## Looks down onto the top of a step just past the demon's front, from Jump Height above its floor.
@onready var _step_check: RayCast2D = %StepCheck
@onready var _repellable: Repellable = %Repellable
@onready var _hitbox: Hitbox = %Hitbox
## Bites whoever lands on its back, with Bites Who Lands On It (ADR 0056).
@onready var _back_bite: DemonBackBite = %BackBite


func _ready() -> void:
	assert(stats != null, "Demon: assign a DemonStats to Stats.")
	for attack: DemonAttack in stats.attacks:
		assert(attack != null and attack.animation in DemonAttack.ANIMATIONS,
				"Demon: every attack in Attacks needs a DemonAttack with one of its ANIMATIONS.")
		assert(attack.lunge_min_distance <= attack.lunge_distance,
				"Demon: an attack's Lunge Min Distance must be no more than its Lunge Distance.")
	assert(stats.patrol_pause_min <= stats.patrol_pause_max,
			"Demon: Patrol Pause Min must be no more than Patrol Pause Max.")
	_rng.seed = randi()
	_chase_speed_draw = _rng.randf_range(-1.0, 1.0)
	_retreat_speed_draw = _rng.randf_range(-1.0, 1.0)
	_retreat_distance_draw = _rng.randf_range(-1.0, 1.0)
	_post = global_position
	_stand_x = _post.x
	_facing = post_facing()
	_make_states()
	_pack_area.body_entered.connect(_on_pack_area_body_entered)
	_pack_area.body_exited.connect(_on_pack_area_body_exited)
	_repellable.repelled.connect(_on_repellable_repelled)
	if stats.ignores_crucifix:
		_repellable.collision_layer = 0
	_hitbox.hit_landed.connect(_on_hitbox_hit_landed)
	_hitbox.hold_started.connect(_on_hitbox_hold_started)
	_hitbox.hold_ended.connect(_on_hitbox_hold_ended)
	_hitbox.hold_check = _can_hold
	_back_bite.hitbox.hold_check = _can_hold
	_back_bite.stats = stats
	_back_bite.hold_started.connect(_on_back_bite_hold_started)
	_back_bite.hold_ended.connect(_on_hitbox_hold_ended)
	stats.changed.connect(_apply_stats)
	_apply_stats()
	ActivityTracker.join(self)


## Its state moves it, then it keeps apart from the pack and from the man's side.
func _physics_process(delta: float) -> void:
	_bite_frames_left = maxi(_bite_frames_left - 1, 0)
	_target.track(delta)
	if stats.follows_trail and _target.has_man():
		_trail_wait_frames = maxi(_trail_wait_frames - 1, 0)
		var man: CharacterBody2D = _target.get_man() as CharacterBody2D
		if man != null:
			_trail.update(man.global_position, _is_on_a_level_floor(man))
			if _trail.get_landings() != _trail_landings_seen:
				_trail_landings_seen = _trail.get_landings()
				_trail_wait_frames = 0
	# The man is the only body on Knock Off Layers it collides with.
	var shove: float = 0.0
	if _was_shoving or _senses.get_man_in_sight_area() != null \
			or stats.sight_distance <= 2.0 * _half_size.y:
		shove = _knock_off.update(knock_off_layers, _state == State.GRAB)
	_was_shoving = shove != 0.0
	if not is_on_floor():
		velocity += _current.get_gravity() * delta
	_current.physics_update(delta)
	if not _packmates.is_empty():
		_keep_apart_from_packmates()
	_stop_at_the_man(delta)
	# Last, over the push apart too: the push and the chase taking turns are the tremble (#271).
	_hold_back_a_quick_turn(delta)
	if shove != 0.0:
		velocity = Vector2(shove * stats.knock_off_speed, 0.0)
	move_and_slide()
	var on_its_floor: bool = is_on_floor() and not _knock_off.is_shoving()
	_way.update(global_position, on_its_floor)
	if not _post_on_floor and on_its_floor and absf(global_position.x - _post.x) <= POST_REACH:
		_post_on_floor = true
		_post.y = global_position.y
	_update_hitbox()


## Leaving the tree, as when freed, the demon gives up its turn to attack.
func _exit_tree() -> void:
	_give_up_turn()


func get_state() -> State:
	return _state


func _make_states() -> void:
	_states.resize(State.size())
	_states[State.IDLE] = DemonIdleState.new(self)
	_states[State.CHASE] = DemonChaseState.new(self)
	_states[State.WARNING] = DemonWarningState.new(self)
	_states[State.LUNGE] = DemonLungeState.new(self)
	_states[State.REPELLED] = DemonRepelledState.new(self)
	_states[State.RETREAT] = DemonRetreatState.new(self)
	_states[State.GRAB] = DemonGrabState.new(self)
	_states[State.THROWN] = DemonThrownState.new(self)
	_states[State.STUNNED] = DemonStunnedState.new(self)
	_states[State.RETURN] = DemonReturnState.new(self)
	_states[State.OUT_OF_REACH] = DemonOutOfReachState.new(self)
	_states[State.PATROL] = DemonPatrolState.new(self)
	_states[State.ALERT] = DemonAlertState.new(self)
	_states[State.SEARCH] = DemonSearchState.new(self)
	_states[State.JUMP] = DemonJumpState.new(self)
	_states[State.DROP] = DemonDropState.new(self)
	_states[State.CHARMED] = DemonCharmedState.new(self)
	assert(not _states.has(null), "Demon: every State needs its object in _make_states.")
	_current = _states[_state]


## True while the demon is after the man and saw him on this physics frame or the one before.
func sees_target() -> bool:
	return _target.sees_him_on(Engine.get_physics_frames())


## For its states: the demon's post, where it walks back to once it gives up (ADR 0043).
func get_post() -> Vector2:
	return _post


## For its states: true when the demon stands at its post, on its post's floor.
func is_at_post() -> bool:
	return absf(_post.x - global_position.x) <= POST_REACH \
			and absf(_post.y - global_position.y) <= POST_HEIGHT_TOLERANCE


## For its states and the debug view.
func get_way_back() -> DemonPath:
	return _way


## For its states: where along its floor the demon stands and patrols around for now.
func get_stand_x() -> float:
	return _stand_x


## For its states: makes where the demon stands the middle of its patrol until it next gives up.
func stand_here() -> void:
	_stand_x = global_position.x


## For its states: true while the demon is on the screen.
func is_on_screen() -> bool:
	return _senses.is_on_screen()


## For the ActivityTracker: the rect of the world the demon has to be awake for.
func get_activity_rect() -> Rect2:
	var reach: float = activity_reach
	if not stats.chases_only_on_screen:
		reach = maxf(reach, stats.sight_distance)
	return Rect2(_box.global_position - _half_size, 2.0 * _half_size).grow(reach)


## For the ActivityTracker: true while the demon is at rest, standing or on patrol on its floor.
func can_sleep() -> bool:
	return (_state == State.IDLE or _state == State.PATROL) and is_on_floor()


## For its states: a draw from 0 to 1 from the demon's own generator, so a seed repeats it.
func random_share() -> float:
	return _rng.randf()


## Keeps the demon from noticing the man for source, until let_notice() with the same source.
func keep_from_noticing(source: StringName) -> void:
	if source not in _kept_from_noticing_by:
		_kept_from_noticing_by.append(source)


## Lets the demon notice the man again for source.
func let_notice(source: StringName) -> void:
	_kept_from_noticing_by.erase(source)


## True while any source keeps the demon from noticing the man.
func is_kept_from_noticing() -> bool:
	return not _kept_from_noticing_by.is_empty()


## For its states: starts the chase when the man is inside the sight area and the demon notices.
func chase_if_it_notices_the_man() -> bool:
	if is_kept_from_noticing():
		return false
	var man: Node2D = _senses.get_man_in_sight_area()
	if man == null or not may_chase_from_here() or not _senses.can_notice(
			man, _facing, stats.sight_distance * stats.sight_behind_share):
		return false
	_target.take(man)
	_reset_trail()
	if not stats.hesitates_before_first_attack:
		_recover_frames_left = 0
		_hesitation_frames_left = 0
	change_state(State.ALERT if stats.alert_time > 0.0 else State.CHASE)
	return true


## For its states: with Chases Only On Screen, only while the demon is on the screen.
func may_chase_from_here() -> bool:
	return not stats.chases_only_on_screen or _senses.is_on_screen()


## For its states: what keeps a chase or a search going.
func may_keep_on_from_here() -> bool:
	return not stats.chases_only_on_screen or _senses.is_on_screen(stats.screen_margin)


## For its states: how far the man is along the floor, in px, + to the right.
func get_gap_to_target() -> float:
	return _target.get_man().global_position.x - global_position.x


## For its states: how fast the man moves, Vector2.ZERO with no man or one that is not a body.
func get_target_velocity() -> Vector2:
	var man: CharacterBody2D = _target.get_man() as CharacterBody2D if _target.has_man() else null
	return man.velocity if man != null else Vector2.ZERO


## For its states: true when the man is a body off any floor.
func is_target_in_the_air() -> bool:
	var man: CharacterBody2D = _target.get_man() as CharacterBody2D if _target.has_man() else null
	return man != null and not man.is_on_floor()


## For its states: how far apart, in px, the man's feet and the demon's are in height.
func get_target_height() -> float:
	return _height_of(_target.get_man())


## For its states: warns of attack, chosen by attack_to_start.
func warn_of(attack: DemonAttack) -> void:
	_attack = attack
	change_state(State.WARNING)
	warning_started.emit(attack)


## For its states: the attack the demon warns of, makes, or made last.
func get_attack() -> DemonAttack:
	return _attack


## For its states: bites where the demon is, at the end of a bite on the run's warning.
func bite() -> void:
	_recover_frames_left = _attack.get_recover_frames()
	_bite_frames_left = _attack.get_bite_frames()
	_retreat_after_bite = stats.retreat_distance > 0.0
	_give_up_turn()
	change_state(State.CHASE)


## For its states: true once the Bite Time of a bite on the run is over.
func should_back_off_after_bite() -> bool:
	return _retreat_after_bite and _bite_frames_left == 0


## For its states: ends a bite under way, and the backing off after it.
func end_bite() -> void:
	_bite_frames_left = 0
	_retreat_after_bite = false


func hold_back_bite(held: bool) -> void:
	_back_bite.hold_back(held)


## For its states: true while the demon, with Waits At Retreat Distance in Stats.
func waits_to_attack() -> bool:
	return stats.waits_at_retreat_distance and _bite_frames_left == 0 \
			and (_recover_frames_left > 0 or _hesitation_frames_left > 0
					or (stats.attackers_per_side > 0 and _turn_man_id == 0))


## For its states: changes to new_state.
func change_state_and_act(new_state: State, delta: float) -> void:
	change_state(new_state)
	_current.physics_update(delta)


## For its states: barks at a man out of its reach, hopping at what stops it on his side if hops.
func bark(hops: bool) -> void:
	barked.emit(hops)


## For its states: true when the man stands out of the demon's reach, on a floor.
func is_man_out_of_reach() -> bool:
	var man: CharacterBody2D = _target.get_man() as CharacterBody2D
	return man != null and is_on_floor() \
			and (man.is_on_floor() or (man.is_on_wall() and man.velocity.y >= 0.0)) \
			and _height_of(man) > stats.get_reach_height() + REACH_TOLERANCE


## How far apart, in px, the man's feet and the demon's are in height, above it or below it.
func _height_of(man: Node2D) -> float:
	return absf(global_position.y - man.global_position.y)


## For its states, with the man out of its reach, gap px away along the floor.
func follows_off_its_floor(gap: float, delta: float) -> bool:
	var feet: float = global_position.y
	if _target.get_man().global_position.y < feet:
		return goes_off_its_floor(gap, feet - stats.jump_height - REACH_TOLERANCE,
				feet - DemonJumpState.LANDED_HIGHER, State.CHASE, delta)
	return goes_off_its_floor(gap, feet + DemonDropState.LANDED_LOWER,
			feet + stats.max_drop + REACH_TOLERANCE, State.CHASE, delta)


## For its states: goes off its floor toward a spot gap px away along it.
func goes_off_its_floor(gap: float, highest: float, lowest: float, for_state: State,
		delta: float) -> bool:
	if lowest < global_position.y:
		return _climbs_toward(gap, highest, lowest, for_state, delta)
	return _drops_toward(gap, highest, lowest, for_state, delta)


## For JUMP and DROP: the demon landed after going off its floor in for_state.
func land_off_its_floor(for_state: State, got_there: bool) -> void:
	var was_off_its_floor: bool = _off_its_floor
	velocity.x = 0.0
	if got_there:
		change_state(for_state)
	elif for_state == State.RETURN:
		stop_returning_here()
	elif for_state == State.SEARCH:
		change_state(State.SEARCH)
		(_states[State.SEARCH] as DemonSearchState).sniff_here()
	else:
		change_state(State.OUT_OF_REACH)
	if was_off_its_floor:
		landed.emit()


## For its states and itself: the demon leaves its floor on this physics frame, in JUMP or DROP.
func take_off() -> void:
	_off_its_floor = true
	took_off.emit()


## For its states, on its way back with steps left on its way (ADR 0042).
func goes_back_a_step(delta: float) -> bool:
	var from: Vector2 = _way.get_last_from()
	var gap: float = from.x - global_position.x
	turn_to(gap)
	return goes_off_its_floor(gap, from.y - DemonPath.SAME_FLOOR_TOLERANCE,
			from.y + DemonPath.SAME_FLOOR_TOLERANCE, State.RETURN, delta)


## For its states: stops on its way back where it is, which it stands and patrols around for now.
func stop_returning_here() -> void:
	stand_here()
	velocity.x = 0.0
	turn_to(post_facing())
	change_state(State.IDLE)


## With Jump Height, goes toward the spot above it, and jumps up the step in its way as it lunges.
func _climbs_toward(gap: float, highest: float, lowest: float, for_state: State,
		delta: float) -> bool:
	if stats.jump_height <= 0.0 or stats.get_jump_gravity() <= 0.0:
		return false
	var direction: float = signf(gap)
	if is_edge_ahead(direction) \
			or not test_move(global_transform, Vector2(gap, 0.0), _wall_ahead):
		return false
	var to_wall: float = absf(_wall_ahead.get_travel().x)
	if to_wall <= _take_off_distance(stats.jump_height):
		var step: float = get_step_height(direction, to_wall)
		var top: float = global_position.y - step
		var fits: bool = step > 0.0 and top >= highest and top <= lowest
		if fits and to_wall <= _take_off_distance(step):
			var take_off_velocity: Vector2 = _jump_up_velocity(direction, step, delta)
			if _arc_runs_into_the_man(take_off_velocity, highest, lowest, delta):
				return false
			_jump_up(direction, take_off_velocity, for_state)
			return true
		if not fits and is_against_a_wall(direction):
			return false
	_walk_toward(gap, for_state, delta)
	return true


## Walks toward the spot gap px away along its floor, in for_state.
func _walk_toward(gap: float, for_state: State, delta: float) -> void:
	if for_state == State.CHASE:
		go_after(gap, delta)
		return
	var speed: float = stats.search_speed if for_state == State.SEARCH else stats.return_speed
	velocity.x = signf(gap) * minf(speed, absf(gap) / delta)


## How far from a step height px high, in px from its front.
func _take_off_distance(height: float) -> float:
	var gravity: float = stats.get_jump_gravity()
	var to_peak: float = sqrt(2.0 * (height + JUMP_CLEARANCE) / gravity)
	var over_the_corner: float = sqrt(2.0 * (JUMP_CLEARANCE - CORNER_CLEARANCE) / gravity)
	return _chase_speed() * (to_peak - over_the_corner)


## With Max Drop, goes toward the spot below it.
func _drops_toward(gap: float, highest: float, lowest: float, for_state: State,
		delta: float) -> bool:
	if stats.max_drop <= 0.0 or stats.get_jump_gravity() <= 0.0:
		return false
	var direction: float = signf(gap)
	if is_edge_ahead(direction):
		var walk: float = maxf(_to_end_of_floor(direction) + _half_size.x - _leap_distance(), 0.0)
		var leap: Vector2 = Vector2(direction * _chase_speed(),
				-stats.get_jump_velocity(JUMP_CLEARANCE) + stats.get_jump_gravity() * delta / 2.0)
		var deepest: float = minf(lowest, global_position.y + stats.max_drop + REACH_TOLERANCE)
		if not _leap_lands(direction * walk, leap, highest, deepest, delta):
			return false
		(_states[State.DROP] as DemonDropState).aim(leap, walk, global_position, for_state)
		if walk > 0.0:
			velocity.x = direction * minf(_chase_speed(), walk / delta)
		else:
			velocity = leap
		change_state(State.DROP)
		if walk <= 0.0:
			take_off()
		return true
	if absf(gap) < 2.0 * _half_size.x:
		return false
	_walk_toward(gap, for_state, delta)
	return true


## How far ahead of the demon's middle, in px going in direction, its floor ends: where StepCheck.
func _to_end_of_floor(direction: float) -> float:
	_step_check.position = Vector2(direction * _ledge_reach, FLOOR_SIDE_DEPTH)
	_step_check.target_position = Vector2(-direction * (_ledge_reach + _half_size.x), 0.0)
	_step_check.force_raycast_update()
	if not _step_check.is_colliding():
		return -_half_size.x
	return (_step_check.get_collision_point().x - global_position.x) * direction


## How far, in px, the demon goes at its Chase Speed in a leap down off a ledge.
func _leap_distance() -> float:
	var gravity: float = stats.get_jump_gravity()
	var to_peak: float = sqrt(2.0 * JUMP_CLEARANCE / gravity)
	var down_to_the_corner: float = sqrt(2.0 * (JUMP_CLEARANCE - CORNER_CLEARANCE) / gravity)
	return _chase_speed() * (to_peak + down_to_the_corner)


## True when the demon, walking walk px along its floor, + to the right.
func _leap_lands(walk: float, leap: Vector2, highest: float, lowest: float, delta: float) -> bool:
	if test_move(global_transform, Vector2(walk, 0.0)):
		return false
	return _arc_lands(global_transform.translated(Vector2(walk, 0.0)), leap, highest, lowest,
			stats.drops_down_shafts, true, delta)


## True when the demon, from at with take-off velocity speed, pulled down by its jump's gravity.
func _arc_lands(at: Transform2D, speed: Vector2, highest: float, lowest: float, slides: bool,
		leaves_out_the_man: bool, delta: float) -> bool:
	if not leaves_out_the_man:
		return _plays_arc(at, speed, highest, lowest, slides, delta)
	var mask: int = collision_mask
	collision_mask = mask & ~knock_off_layers
	var lands: bool = _plays_arc(at, speed, highest, lowest, slides, delta)
	collision_mask = mask
	return lands


## _arc_lands, against what the demon's Collision Mask holds now.
func _plays_arc(at: Transform2D, speed: Vector2, highest: float, lowest: float, slides: bool,
		delta: float) -> bool:
	var gravity: float = stats.get_jump_gravity()
	for _frame: int in MAX_ARC_FRAMES:
		if speed.y > 0.0 and at.origin.y > lowest:
			return false
		var motion: Vector2 = speed * delta
		var slid: int = 0
		while test_move(at, motion, _wall_ahead):
			if _is_the_man(_wall_ahead.get_collider()):
				return false
			var angle: float = _wall_ahead.get_angle(up_direction)
			if angle <= floor_max_angle:
				var top: float = at.origin.y + _wall_ahead.get_travel().y
				return top >= highest and top <= lowest
			if not slides or angle >= PI - floor_max_angle or slid == max_slides:
				return false
			at = at.translated(_wall_ahead.get_travel())
			motion = _wall_ahead.get_remainder().slide(_wall_ahead.get_normal())
			slid += 1
		at = at.translated(motion)
		speed.y += gravity * delta
	return false


## True if body is on Knock Off Layers, as the man is.
func _is_the_man(body: Object) -> bool:
	return body is CollisionObject2D and (body as CollisionObject2D).collision_layer & knock_off_layers != 0


## Where the demon jumps up to for spot, on a floor above its own: spot itself, or.
func _beside_the_man(spot: Vector2) -> Vector2:
	var man: CharacterBody2D = _target.get_man() as CharacterBody2D
	if man == null or not man.is_on_floor() \
			or absf(man.global_position.y - spot.y) > DemonTrail.SAME_FLOOR_TOLERANCE:
		return spot
	var apart: float = _half_size.x + _target.get_half_size().x + JUMP_CLEARANCE
	var man_x: float = man.global_position.x
	if absf(spot.x - man_x) >= apart:
		return spot
	var side: float = signf(global_position.x - man_x)
	return Vector2(man_x + (side if side != 0.0 else -_facing) * apart, spot.y)


## True when StepCheck finds a floor's top at spot, a point of the level, within Floor Under Reach.
func _has_floor_under(spot: Vector2) -> bool:
	_step_check.position = spot - global_position + Vector2.UP * FLOOR_UNDER_REACH
	_step_check.target_position = Vector2(0.0, 2.0 * FLOOR_UNDER_REACH)
	_step_check.force_raycast_update()
	return _step_check.is_colliding()


## With Jump Height, goes toward spot, a floor's top above its own, and jumps up onto it.
func _jumps_to(landing: Vector2, delta: float) -> void:
	var spot: Vector2 = _beside_the_man(landing)
	if spot != landing and not _has_floor_under(spot):
		velocity.x = 0.0
		return
	var gap: float = spot.x - global_position.x
	var direction: float = signf(gap)
	var walk_speed: float = minf(_chase_speed(), absf(gap) / delta)
	var middle_next: float = direction * walk_speed * delta
	var floor_ends: bool = not _has_floor_at(middle_next) \
			and not _has_floor_at(middle_next + direction * 2.0 * _half_size.x)
	var rise: float = global_position.y - spot.y
	var gravity: float = stats.get_jump_gravity()
	if stats.jump_height > 0.0 and gravity > 0.0 and rise <= stats.jump_height + REACH_TOLERANCE:
		var peak: float = rise + JUMP_CLEARANCE
		var air_time: float = sqrt(2.0 * peak / gravity) + sqrt(2.0 * JUMP_CLEARANCE / gravity)
		var speed_x: float = gap / air_time
		if absf(speed_x) > _chase_speed() and (floor_ends or is_against_a_wall(direction)):
			speed_x = direction * _chase_speed()
		if absf(speed_x) <= _chase_speed():
			var take_off_velocity: Vector2 = Vector2(speed_x,
					-stats.get_jump_velocity(peak) + gravity * delta / 2.0)
			if _arc_lands(global_transform, take_off_velocity,
					spot.y - DemonTrail.SAME_FLOOR_TOLERANCE, spot.y + DemonTrail.SAME_FLOOR_TOLERANCE,
					true, false, delta):
				(_states[State.JUMP] as DemonJumpState).aim(speed_x, global_position.y, State.CHASE)
				velocity = take_off_velocity
				change_state(State.JUMP)
				take_off()
				return
	velocity.x = 0.0 if floor_ends else direction * walk_speed


## For its states: the height, in px, of the top of a step to_wall px past the demon's front.
func get_step_height(direction: float, to_wall: float = 0.0) -> float:
	_step_check.position = Vector2(direction * (_half_size.x + to_wall + STEP_CHECK_INSET),
			-stats.jump_height - REACH_TOLERANCE)
	_step_check.target_position = Vector2(0.0, stats.jump_height)
	_step_check.force_raycast_update()
	if not _step_check.is_colliding() or _step_check.get_collision_normal().y >= 0.0:
		return 0.0
	var height: float = global_position.y - _step_check.get_collision_point().y
	var rise: Vector2 = Vector2.UP * (height + JUMP_CLEARANCE)
	if _world_stops(global_transform, rise) or _world_stops(global_transform.translated(rise),
			Vector2(direction * (to_wall + 2.0 * _half_size.x), 0.0)):
		return 0.0
	return height


func _world_stops(from: Transform2D, motion: Vector2) -> bool:
	var man: CollisionObject2D = (_target.get_man() as CollisionObject2D
			if _target.has_man() else null)
	var skips: RID = man.get_rid() if man != null else RID()
	if skips != _room_test_skips:
		_room_test_skips = skips
		_room_test.exclude_bodies = [skips] if skips.is_valid() else []
	_room_test.from = from
	_room_test.motion = motion
	return PhysicsServer2D.body_test_motion(get_rid(), _room_test)


## Takes off up a step with take_off_velocity (_jump_up_velocity).
func _jump_up(direction: float, take_off_velocity: Vector2, for_state: State) -> void:
	(_states[State.JUMP] as DemonJumpState).aim(direction * _chase_speed(), global_position.y,
			for_state)
	velocity = take_off_velocity
	change_state(State.JUMP)
	take_off()


func _jump_up_velocity(direction: float, height: float, delta: float) -> Vector2:
	return Vector2(direction * _chase_speed(),
			-stats.get_jump_velocity(height + JUMP_CLEARANCE) + stats.get_jump_gravity() * delta / 2.0)


func _arc_runs_into_the_man(take_off_velocity: Vector2, highest: float, lowest: float,
		delta: float) -> bool:
	return not _arc_lands(global_transform, take_off_velocity, highest, lowest, true, false, delta) \
			and _arc_lands(global_transform, take_off_velocity, highest, lowest, true, true, delta)


## For its states, after an attack: backs off from the man with Retreat Distance in Stats.
func back_off_or_chase(delta: float) -> void:
	_retreat_after_bite = false
	_retreat_distance_draw = _rng.randf_range(-1.0, 1.0)
	_retreat_speed_draw = _rng.randf_range(-1.0, 1.0)
	if stats.retreat_distance > 0.0 and _target.has_man() \
			and absf(get_gap_to_target()) < retreat_distance():
		if not stats.waits_at_retreat_distance:
			_recover_frames_left = 0
		change_state_and_act(State.RETREAT, delta)
	elif _state != State.CHASE:
		change_state(State.CHASE)


## For its states: true while the demon is after the man.
func has_target() -> bool:
	return _target.has_man()


## For its states: true while the man is still there to chase, not past Lose Distance.
func keeps_after_target(out_of_reach: bool = false) -> bool:
	if not _target.has_man():
		_stop_chasing()
		return false
	var man: Node2D = _target.get_man()
	if not stats.never_gives_up and (not may_keep_on_from_here()
			or global_position.distance_to(man.global_position) > stats.lose_distance):
		_stop_chasing()
		return false
	if _senses.can_see(man):
		_target.saw_him(Engine.get_physics_frames())
	else:
		_target.missed_him()
	if stats.never_gives_up:
		return true
	var blind_frames: int = stats.get_out_of_reach_frames() if out_of_reach \
			else stats.get_give_up_frames()
	if _target.get_unseen_frames() >= blind_frames:
		if stats.search_time > 0.0:
			_forget_target()
			change_state(State.SEARCH)
		else:
			_stop_chasing()
		return false
	return true


## For CHASE, with Follows Trail (#271): goes the man's way by his trail.
func goes_by_trail(delta: float) -> bool:
	if not stats.follows_trail or not is_on_floor():
		return false
	var man: CharacterBody2D = _target.get_man() as CharacterBody2D
	if man != null and _target.sees_him_on(Engine.get_physics_frames()) and man.is_on_floor() \
			and _height_of(man) <= stats.get_reach_height() + REACH_TOLERANCE:
		_trail.clear()
		return false
	if _trail_wait_frames > 0 or not _trail_step_from_here():
		return false
	var from: Vector2 = _trail.get_first_from()
	var to: Vector2 = _trail.get_first_to()
	var gap: float = to.x - global_position.x
	var his_way: float = signf(to.x - from.x) if to.x != from.x else signf(gap)
	var to_where_he_went_off: float = from.x - global_position.x
	if to.y < global_position.y:
		turn_to(gap)
		_jumps_to(to, delta)
	elif to_where_he_went_off * his_way > _half_size.x:
		turn_to(to_where_he_went_off)
		velocity.x = signf(to_where_he_went_off) \
				* minf(_chase_speed(), absf(to_where_he_went_off) / delta)
	else:
		turn_to(gap)
		if not _drops_toward(gap, to.y - DemonTrail.SAME_FLOOR_TOLERANCE,
				to.y + DemonTrail.SAME_FLOOR_TOLERANCE, State.CHASE, delta):
			velocity.x = 0.0
	if _state == State.CHASE and (velocity.x == 0.0 or is_against_a_wall(signf(velocity.x))):
		_trail_wait_frames = stats.get_trail_retry_frames()
		return false
	return true


## For OUT_OF_REACH, with Follows Trail.
func has_trail_to_follow() -> bool:
	return stats.follows_trail and is_on_floor() and _trail_wait_frames == 0 and _trail_step_from_here()


## True when the man's trail has a step for the demon to take from the floor it stands on.
func _trail_step_from_here() -> bool:
	var feet: float = global_position.y
	while not _trail.is_empty() \
			and absf(_trail.get_first_to().y - feet) <= DemonTrail.SAME_FLOOR_TOLERANCE:
		_trail.drop_first()
	if not _trail.is_empty() \
			and absf(_trail.get_first_from().y - feet) <= DemonTrail.SAME_FLOOR_TOLERANCE:
		return true
	return _trail.go_to_floor(feet)


## Lets go of the man's trail and of the wait to try a step of it again.
func _reset_trail() -> void:
	_trail.reset()
	_trail_wait_frames = 0


## True when the man stands on a floor of the level, for his trail: not on a demon's back.
static func _is_on_a_level_floor(man: CharacterBody2D) -> bool:
	return man.is_on_floor() and not (KnockOff.floor_body_of(man) is Demon)


## For its states: the man's x the last time the demon saw him.
func get_last_seen_x() -> float:
	return _target.get_last_seen_x()


## For its states: true when where the demon last saw the man is out of its reach in height.
func last_seen_off_its_floor() -> bool:
	return absf(_target.get_last_seen_y() - global_position.y) \
			> stats.get_reach_height() + REACH_TOLERANCE


## For its states, in SEARCH, with where it last saw the man off its floor (ADR 0042).
func searches_off_its_floor(delta: float) -> bool:
	var spot: Vector2 = Vector2(_target.get_last_seen_x(), _target.get_last_seen_y())
	var gap: float = spot.x - global_position.x
	var reach: float = stats.get_reach_height() + REACH_TOLERANCE
	turn_to(gap)
	if spot.y < global_position.y:
		return goes_off_its_floor(gap, spot.y - reach,
				global_position.y - DemonJumpState.LANDED_HIGHER, State.SEARCH, delta)
	return goes_off_its_floor(gap, global_position.y + DemonDropState.LANDED_LOWER,
			spot.y + reach, State.SEARCH, delta)


## For CHASE: goes after the man, gap px away along the floor, + to the right, as go_after does.
func go_after_or_pace(gap: float, delta: float) -> void:
	var keeps_back: bool = waits_to_attack() or waits_for_the_man_to_take_hits()
	if keeps_back and stats.retreat_pace_width > 0.0 and stats.retreat_distance > 0.0:
		_pace_back(gap, delta)
	else:
		go_after(gap, delta, keeps_back)


## For its states: goes the man's way at Chase Speed.
func go_after(gap: float, delta: float, keeps_back: bool = false) -> void:
	var direction: float = signf(gap)
	var room: float = absf(gap)
	if keeps_back or waits_for_the_man_to_take_hits():
		room -= retreat_distance()
	var ahead: Demon = _packmate_ahead(gap)
	if ahead != null:
		var apart: float = absf(ahead.global_position.x - global_position.x)
		room = minf(room, apart - _apart_from(ahead))
	var top_speed: float = _chase_speed() * _chase_share(direction)
	var speed: float = clampf(room / delta, -retreat_speed(), top_speed)
	if is_on_floor() and is_edge_ahead(direction * signf(speed)):
		velocity.x = 0.0
		return
	velocity.x = direction * speed


## Paces, facing the man, gap px away along the floor, + to the right.
func _pace_back(gap: float, delta: float) -> void:
	var toward: float = signf(gap)
	var apart: float = absf(gap)
	var near: float = retreat_distance()
	var far: float = near + stats.retreat_pace_width
	if apart <= near + PACE_END_REACH:
		_paces_out = true
	elif apart >= far - PACE_END_REACH:
		_paces_out = false
	_scan_packmates_near()
	var paces: float = -toward if _paces_out else toward
	var held_back: bool = _is_pace_held_back(paces)
	if held_back:
		_paces_out = not _paces_out
	var room: float = apart - (far if _paces_out else near)
	var pace_speed: float = _retreat_pace_speed() * _pace_share(toward * signf(room))
	var out_speed: float = retreat_speed() if apart < near else pace_speed
	var in_speed: float = _chase_speed() * _chase_share(toward) if apart > far else pace_speed
	var speed: float = clampf(room / delta, -out_speed, in_speed)
	var goes: float = toward * signf(speed)
	var stops: bool = held_back if goes == paces else _is_pace_held_back(goes)
	if stops:
		velocity.x = 0.0
		return
	velocity.x = toward * speed


## True when an edge of its floor or a wall keeps the demon from going in direction.
func _is_held_back(direction: float) -> bool:
	return (is_on_floor() and is_edge_ahead(direction)) or is_against_a_wall(direction)


## True when the pacing demon has to stop going in direction, 1 for right and -1 for left.
func _is_pace_held_back(direction: float) -> bool:
	return _is_held_back(direction) \
			or (direction != 0.0 and _held_back_by_packmate[_side_of(direction)])


## The share of its Retreat Pace Speed at which the demon paces in direction.
func _pace_share(direction: float) -> float:
	if direction == 0.0:
		return 1.0
	var ahead_of_it: int = _overlapping_ahead[_side_of(direction)]
	var behind_it: int = _overlapping_behind[_side_of(direction)]
	if ahead_of_it + behind_it == 0:
		return 1.0
	return 1.0 + stats.pace_spread * (behind_it - ahead_of_it) / float(ahead_of_it + behind_it)


## One pass over the other demons on its floor near it, for _pace_back: on each side.
func _scan_packmates_near() -> void:
	_held_back_by_packmate.fill(false)
	_overlapping_ahead.fill(0)
	_overlapping_behind.fill(0)
	var own: Vector2 = get_global_position()
	var keeps_apart: bool = stats.pack_spacing > 0.0
	for mate: Demon in _packmates:
		var at: Vector2 = mate.get_global_position()
		var apart: float = at.x - own.x
		var distance: float = absf(apart)
		var overlap: float = _half_size.x + mate.get_half_size().x
		var reach: float = overlap + stats.pack_spacing + PACK_TOLERANCE if keeps_apart else 0.0
		if distance > maxf(reach, overlap):
			continue
		var speed: float = mate.get_velocity().x
		var going: float = signf(speed)
		var stands_in_reach: bool = speed == 0.0 and apart != 0.0 and distance <= reach
		var overlaps_going: bool = going != 0.0 and distance < overlap
		if not (stands_in_reach or overlaps_going) or not mate.is_on_floor() \
				or absf(at.y - own.y) >= _half_size.y:
			continue
		if stands_in_reach:
			_held_back_by_packmate[_side_of(apart)] = true
		elif apart * going > 0.0 or (apart == 0.0 and mate.get_instance_id() < get_instance_id()):
			_overlapping_ahead[_side_of(going)] += 1
		else:
			_overlapping_behind[_side_of(going)] += 1


## 0 for a direction to the left, under 0, and 1 for one to the right; 0 also for no direction.
static func _side_of(direction: float) -> int:
	return 1 if direction > 0.0 else 0


## The share of its Chase Speed at which the demon runs in direction, 1 for right and -1 for left.
func _chase_share(direction: float) -> float:
	if stats.pace_spread <= 0.0 or direction == 0.0:
		return 1.0
	for mate: Demon in _packmates:
		if absf(mate.global_position.x - global_position.x) < _half_size.x + mate.get_half_size().x \
				and signf(mate.velocity.x) == direction and _moves_faster(mate) \
				and _shares_floor_with(mate):
			return 1.0 - stats.pace_spread
	return 1.0


## True when the other demon moves faster than this one now.
func _moves_faster(mate: Demon) -> bool:
	var own: float = absf(velocity.x)
	var other: float = absf(mate.velocity.x)
	return other > own or (other == own and mate.get_instance_id() < get_instance_id())


## This demon's own Chase Speed, by its draw of Pack Variation.
func _chase_speed() -> float:
	return stats.chase_speed * _varied(_chase_speed_draw)


## This demon's own Retreat Pace Speed, by its draw of Pack Variation of Chase Speed.
func _retreat_pace_speed() -> float:
	return stats.retreat_pace_speed * _varied(_chase_speed_draw)


## For its states: this demon's own Retreat Speed, by its draw of Pack Variation.
func retreat_speed() -> float:
	return stats.retreat_speed * _varied(_retreat_speed_draw)


## For its states: this demon's own Retreat Distance, by its draw of Pack Variation.
func retreat_distance() -> float:
	return stats.retreat_distance * _varied(_retreat_distance_draw)


## For its states: the longest, in physics frames, this demon backs off for.
func retreat_max_frames() -> int:
	return stats.get_retreat_max_frames(
			_varied(_retreat_distance_draw), _varied(_retreat_speed_draw))


## The share of a value this demon has for a roll from -1 to 1 within Pack Variation.
func _varied(roll: float) -> float:
	return 1.0 + roll * stats.pack_variation


## True while the demon hunts the man: it chases him or warns of an attack.
func _hunts() -> bool:
	return _state in HUNT_STATES and sees_target()


## With Pack Spacing, the nearest other demon between this one and the man.
func _packmate_ahead(gap: float) -> Demon:
	if stats.pack_spacing <= 0.0:
		return null
	var hunts: bool = _hunts()
	var nearest: Demon = null
	var nearest_apart: float = INF
	for mate: Demon in _packmates:
		if not is_instance_valid(mate) or not mate.has_target() \
				or mate.get_state() == State.RETREAT or (hunts and not _is_at_the_man_s_side(mate)):
			continue
		var apart: float = mate.global_position.x - global_position.x
		var is_ahead: bool = absf(apart) < absf(gap) and (signf(apart) == signf(gap)
				if apart != 0.0 else mate.get_instance_id() < get_instance_id())
		if is_ahead and absf(apart) < nearest_apart:
			nearest = mate
			nearest_apart = absf(apart)
	return nearest


## True when the other demon's body touches or overlaps the body of the man this demon is after.
func _is_at_the_man_s_side(mate: Demon) -> bool:
	return absf(_target.get_man().global_position.x - mate.global_position.x) \
			<= _target.get_half_size().x + mate.get_half_size().x + PACK_TOLERANCE


## For its states: true when, with Pack Spacing, another demon on its floor stands that way.
func is_packmate_in_the_way(direction: float) -> bool:
	if stats.pack_spacing <= 0.0:
		return false
	for mate: Demon in _packmates:
		var ahead: float = (mate.global_position.x - global_position.x) * direction
		if ahead > 0.0 and ahead <= _apart_from(mate) + PACK_TOLERANCE \
				and _shares_floor_with(mate):
			return true
	return false


## For its states: with Pack Spacing, how far, in px, this demon can walk that way.
func room_before_a_packmate(direction: float) -> float:
	var room: float = INF
	if stats.pack_spacing <= 0.0:
		return room
	for mate: Demon in _packmates:
		var ahead: float = (mate.global_position.x - global_position.x) * direction
		if ahead > 0.0 and _shares_floor_with(mate):
			room = minf(room, maxf(ahead - _apart_from(mate), 0.0))
	return room


## For its states: with Pack Spacing, how far, in px.
func room_behind_a_searching_packmate(gap: float) -> float:
	var room: float = INF
	if stats.pack_spacing <= 0.0:
		return room
	for mate: Demon in _packmates:
		if not is_instance_valid(mate) or mate.get_state() != State.SEARCH:
			continue
		var apart: float = mate.global_position.x - global_position.x
		var is_ahead: bool = signf(apart) == signf(gap) if apart != 0.0 \
				else mate.get_instance_id() < get_instance_id()
		if is_ahead:
			room = minf(room, maxf(absf(apart) - _apart_from(mate), 0.0))
	return room


func _stop_chasing() -> void:
	_forget_target()
	stand_or_return()


## Lets go of the man, and stops.
func _forget_target() -> void:
	_target.forget()
	_reset_trail()
	velocity.x = 0.0


## For its states: with Return Speed, walks back to its post, from wherever it stands for now.
func stand_or_return() -> void:
	if stats.return_speed > 0.0 and not is_at_post():
		change_state(State.RETURN)
	else:
		change_state(State.IDLE)


## Never steps into the man's body from the side while their bodies collide.
func _stop_at_the_man(delta: float) -> void:
	var target_box: CollisionShape2D = _target.get_box()
	if (not is_instance_valid(target_box) or velocity.x == 0.0
			or collision_mask & (_target.get_man() as CollisionObject2D).collision_layer == 0):
		return
	var apart: Vector2 = target_box.global_position - _box.global_position
	var touching: Vector2 = _target.get_half_size() + _half_size
	if absf(apart.y) >= touching.y or signf(apart.x) != signf(velocity.x):
		return
	var room: float = maxf(absf(apart.x) - touching.x, 0.0)
	velocity.x = signf(velocity.x) * minf(absf(velocity.x), room / delta)


## True while the demon's body and the man's overlap with their bodies set to collide.
func _passes_through_the_man() -> bool:
	var target_box: CollisionShape2D = _target.get_box()
	if (not is_instance_valid(target_box)
			or collision_mask & (_target.get_man() as CollisionObject2D).collision_layer == 0):
		return false
	var apart: Vector2 = target_box.global_position - _box.global_position
	var touching: Vector2 = _target.get_half_size() + _half_size
	return absf(apart.x) < touching.x - OVERLAP_TOLERANCE \
			and absf(apart.y) < touching.y - OVERLAP_TOLERANCE


## For its states, on each physics frame of delta seconds of the chase.
func attack_to_start(gap: float, delta: float) -> DemonAttack:
	var frame: int = Engine.get_physics_frames()
	if frame != _asked_on_frame:
		_asked_on_frame = frame
		_answer = _choose_attack_to_start(gap, delta)
	return _answer


func _choose_attack_to_start(gap: float, delta: float) -> DemonAttack:
	_recover_frames_left = maxi(_recover_frames_left - 1, 0)
	if not is_on_floor() or _target.get_unseen_frames() != 0 or _recover_frames_left > 0 \
			or waits_for_the_man_to_take_hits() or _passes_through_the_man():
		_hesitation_frames_left = -1
		_give_up_turn()
		return null
	if _hesitation_frames_left < 0:
		_hesitation_frames_left = stats.get_hesitation_frames(_rng.randf()) \
				if stats.max_hesitation > 0.0 else 0
	if _hesitation_frames_left > 0:
		_hesitation_frames_left -= 1
		return null
	if not _takes_turn():
		_hesitation_frames_left = -1
		return null
	for attack: DemonAttack in stats.attacks:
		if _starts(attack, gap, delta):
			_hesitation_frames_left = -1
			return attack
	if _turn_man_id != 0 and not _can_get_nearer(gap):
		_hesitation_frames_left = -1
		_give_up_turn()
	return null


## True when the demon can get nearer to the man, gap px away along the floor.
func _can_get_nearer(gap: float) -> bool:
	if _is_held_back(signf(gap)):
		return false
	var ahead: Demon = _packmate_ahead(gap)
	if ahead == null:
		return true
	var apart: float = absf(ahead.global_position.x - global_position.x)
	return apart > _apart_from(ahead) + PACK_TOLERANCE


## True when the demon, the man gap px away along the floor.
func _starts(attack: DemonAttack, gap: float, delta: float) -> bool:
	if not _has_man_in_range(attack, gap):
		return false
	if attack.keeps_chasing:
		return _rolls(attack, delta)
	if is_man_on_another_floor(attack):
		return _rolls(attack, delta) and get_leap_velocity(attack) != Vector2.ZERO
	return not _is_within_its_wait(gap) and _rolls(attack, delta) and _can_lunge(attack, gap)


## For its states: true when one of its attacks would leap at the man now (#284).
func may_leap_at_the_man() -> bool:
	var gap: float = get_gap_to_target()
	for attack: DemonAttack in stats.attacks:
		if is_man_on_another_floor(attack) and _has_man_in_range(attack, gap):
			return get_leap_velocity(attack) != Vector2.ZERO
	return false


## For its states: true when the attack Leaps To Other Floors and the man stands higher or lower.
func is_man_on_another_floor(attack: DemonAttack) -> bool:
	return attack.leaps_to_other_floors and not attack.keeps_chasing \
			and absf(_target.get_man().global_position.y - global_position.y) > attack.max_height_difference


## For its states: the take-off velocity of the attack's leap at the man where he stands now.
func get_leap_velocity(attack: DemonAttack) -> Vector2:
	var man: Vector2 = _target.get_man().global_position
	var gravity: float = stats.get_jump_gravity()
	var rise: float = global_position.y - man.y
	if stats.jump_height <= 0.0 or gravity <= 0.0 or rise > stats.jump_height + REACH_TOLERANCE:
		return Vector2.ZERO
	var delta: float = 1.0 / Engine.physics_ticks_per_second
	var lowest: float = maxf(rise, 0.0) + JUMP_CLEARANCE
	var highest: float = maxf(lowest, stats.jump_height + JUMP_CLEARANCE)
	var pounce: float = absf(attack.get_lunge_velocity(attack.lunge_distance).x)
	# Each try: its arc's peak (x) and the fastest it may go across (y).
	for arc: Vector2 in [Vector2(lowest, _chase_speed()), Vector2(highest, _chase_speed()),
			Vector2(highest, maxf(pounce, _chase_speed()))]:
		var peak: float = arc.x
		var air_time: float = sqrt(2.0 * peak / gravity) + sqrt(2.0 * (peak - rise) / gravity)
		var speed_x: float = (man.x - global_position.x) / air_time
		if absf(speed_x) > arc.y:
			continue
		var take_off: Vector2 = Vector2(speed_x, -stats.get_jump_velocity(peak) + gravity * delta / 2.0)
		if _arc_lands(global_transform, take_off, man.y - DemonTrail.SAME_FLOOR_TOLERANCE,
				man.y + DemonTrail.SAME_FLOOR_TOLERANCE, true, true, delta):
			return take_off
	return Vector2.ZERO


## For its states: takes off in a leap at take_off velocity (get_leap_velocity), in LUNGE.
func leap(take_off: Vector2) -> void:
	turn_to(take_off.x)
	velocity = take_off
	change_state(State.LUNGE)
	(_states[State.LUNGE] as DemonLungeState).aim_leap(take_off.x)


## True when the attack's lunge, aimed now.
func _can_lunge(attack: DemonAttack, gap: float) -> bool:
	var distance: float = lunge_distance_to(attack, gap)
	return distance > 0.0 and _has_floor_along_lunge(attack, distance)


## For its states: how far the attack's lunge goes from here, in px, to land where the man.
func lunge_distance_to(attack: DemonAttack, gap: float) -> float:
	return attack.get_lunge_distance_to(gap * _facing, _target.get_speed() * _facing)


## True when the man is inside the attack's Attack Range and at about the demon's own height, or.
func _has_man_in_range(attack: DemonAttack, gap: float) -> bool:
	var height: float = absf(_target.get_man().global_position.y - global_position.y)
	var reach: float = stats.jump_height + REACH_TOLERANCE \
			if attack.leaps_to_other_floors and not attack.keeps_chasing else attack.max_height_difference
	return absf(gap) < attack.attack_range and height <= reach


## True when the demon, the man gap px away along the floor, is within its wait.
func _is_within_its_wait(gap: float) -> bool:
	return stats.waits_at_retreat_distance \
			and absf(gap) <= retreat_distance() + stats.retreat_pace_width + PACE_END_REACH


## True when the attack's chance comes up on this physics frame of delta seconds.
func _rolls(attack: DemonAttack, delta: float) -> bool:
	var chance: float = attack.get_chance_in(delta)
	return chance >= 1.0 or _rng.randf() < chance


## True when the demon holds a turn to attack the man it is after, or takes one now.
func _takes_turn() -> bool:
	if stats.attackers_per_side <= 0:
		return true
	var man: Node2D = _target.get_man()
	var man_id: int = man.get_instance_id()
	if _turn_man_id == man_id:
		return true
	_give_up_turn()
	var holders: Array = _turns.get_or_add(man_id, [])
	var on_its_right: bool = global_position.x >= man.global_position.x
	var on_its_side: int = 0
	for holder: Demon in holders:
		if (holder.global_position.x >= man.global_position.x) == on_its_right:
			on_its_side += 1
	if on_its_side >= stats.attackers_per_side:
		return false
	holders.append(self)
	_turn_man_id = man_id
	return true


## Gives up the demon's turn to attack, if it holds one, so another may take it (ADR 0053).
func _give_up_turn() -> void:
	if _turn_man_id == 0:
		return
	var holders: Array = _turns.get(_turn_man_id, [])
	holders.erase(self)
	if holders.is_empty():
		_turns.erase(_turn_man_id)
	_turn_man_id = 0


## Looks for floor up to where the attack's lunge of distance px can land at the farthest.
func _has_floor_along_lunge(attack: DemonAttack, distance: float) -> bool:
	var reach: float = attack.get_lunge_reach(distance)
	var offset: float = _ledge_reach
	while offset < reach:
		if not _has_floor_at(offset * _facing):
			return false
		offset += FLOOR_CHECK_STEP
	return _has_floor_at(reach * _facing)


## For its states: true while the demon waits for the man to take hits, so it starts no attack.
func waits_for_the_man_to_take_hits() -> bool:
	if _is_its_side_taken():
		return true
	if not _target.takes_no_hits():
		return false
	return not stats.attacks_invulnerable_man or not _target.can_be_pierced()


## The pack area reaches a body width and Pack Spacing past this demon's body.
func _apply_stats() -> void:
	_senses.set_sight_distance(stats.sight_distance)
	(_pack_shape.shape as RectangleShape2D).size = Vector2(
			2.0 * (3.0 * _half_size.x + stats.pack_spacing), 2.0 * _half_size.y)
	_back_bite.set_on(stats.bites_who_lands_on_it)


## For its states, and the only way the demon changes state: the state it leaves tidies up.
func change_state(new_state: State) -> void:
	var previous: State = _state
	if new_state not in STATES_WITH_TURN or previous == State.LUNGE:
		_give_up_turn()
	if new_state in STATES_THAT_CARRY_IT:
		_hesitation_frames_left = -1
	_off_its_floor = false
	_current.exit()
	_state = new_state
	_current = _states[new_state]
	_current.enter()
	_update_hitbox()
	state_changed.emit(previous, new_state)


## Keeps the Hitbox on only while the attack under way can land.
func _update_hitbox() -> void:
	var can_land: bool = (_bite_frames_left > 0 or _current.can_land_hit()) \
			and not _passes_through_the_man()
	if not can_land:
		_hitbox.deactivate()
	elif not _hitbox.is_active():
		_hitbox.damage = _attack.damage
		_hitbox.kills = _attack.kills
		_hitbox.knockback_distance = _attack.knockback_distance
		_hitbox.knockback_height = _attack.knockback_height
		_hitbox.pierces_invulnerability = stats.attacks_invulnerable_man
		_hitbox.activate()


## With Pack Spacing, on its floor, steps away at Pack Push Speed from the nearest other demon on.
func _keep_apart_from_packmates() -> void:
	if stats.pack_spacing <= 0.0 or not is_on_floor() or _state in STATES_THAT_CARRY_IT \
			or _state in [State.CHARMED, State.GRAB] or (velocity.x != 0.0 and _hunts()):
		return
	var nearest: Demon = null
	var most_inside: float = PACK_TOLERANCE
	for mate: Demon in _packmates:
		var inside: float = _apart_from(mate) - absf(mate.global_position.x - global_position.x)
		if inside > most_inside and _shares_floor_with(mate) and _yields_to(mate):
			nearest = mate
			most_inside = inside
	if nearest == null:
		return
	var away: float = signf(global_position.x - nearest.global_position.x)
	if away == 0.0:
		away = -1.0 if get_instance_id() < nearest.get_instance_id() else 1.0
	if is_edge_ahead(away):
		return
	velocity.x = away * maxf(stats.pack_push_speed, velocity.x * away)


## Stands the demon still on this frame instead of turning it back along the floor again sooner.
func _hold_back_a_quick_turn(delta: float) -> void:
	_since_turn += delta
	if _state in STATES_THAT_CARRY_IT or not is_on_floor():
		_last_way = 0.0
		return
	var way: float = signf(velocity.x)
	if way == 0.0:
		return
	var man_side: float = signf(get_gap_to_target()) if has_target() else 0.0
	if _last_way != 0.0 and way != _last_way:
		if man_side == _man_side_then and _since_turn < stats.min_turn_time \
				and _state != State.RETREAT:
			velocity.x = 0.0
			return
		_since_turn = 0.0
	_last_way = way
	_man_side_then = man_side


## True when this demon steps away from the other one, too near it, keeping the chase's rules.
func _yields_to(mate: Demon) -> bool:
	if _state == State.RETREAT or mate.get_state() == State.RETREAT:
		return false
	if not has_target():
		return true
	var man_x: float = _target.get_man().global_position.x
	var to_me: float = man_x - global_position.x
	var to_mate: float = man_x - mate.global_position.x
	var man_half: float = _target.get_half_size().x - PACK_TOLERANCE
	if to_me * to_mate < 0.0 and absf(to_me) >= man_half + _half_size.x \
			and absf(to_mate) >= man_half + mate.get_half_size().x:
		return false
	return mate.has_target()


## How far apart, in px, this demon's middle and the other's stand with Pack Spacing between their.
func _apart_from(mate: Demon) -> float:
	return _half_size.x + mate.get_half_size().x + stats.pack_spacing


## True when the other demon stands on about this one's floor: on a floor.
func _shares_floor_with(mate: Demon) -> bool:
	return is_instance_valid(mate) and mate.is_on_floor() \
			and absf(mate.global_position.y - global_position.y) < _half_size.y


func _on_pack_area_body_entered(body: Node2D) -> void:
	var mate: Demon = body as Demon
	if mate != null and mate != self:
		_packmates.append(mate)


func _on_pack_area_body_exited(body: Node2D) -> void:
	_packmates.erase(body as Demon)


func _on_hitbox_hit_landed(_hurtbox: Hurtbox) -> void:
	attack_landed.emit(_attack)


## True with the same floor close under the demon and the man, as in a lunge but not in a fall, and
## no other demon holding him from its side.
func _can_hold(man: CharacterBody2D) -> bool:
	if _is_its_side_taken():
		return false
	var own_floor: float = _floor_under(self, HOLD_REACH, man)
	var his_floor: float = _floor_under(man, HOLD_REACH + 2.0 * _half_size.y, man)
	return own_floor != INF and his_floor != INF and absf(own_floor - his_floor) <= HOLD_FLOOR_STEP


## True while another demon near holds the man from the side this one comes from: one holds per side.
func _is_its_side_taken() -> bool:
	for mate: Demon in _packmates:
		if mate.get_state() == State.GRAB and mate.get_facing() == _facing:
			return true
	return false


## The height of the level's floor at most reach px under body's feet, or INF.
func _floor_under(body: CharacterBody2D, reach: float, man: CharacterBody2D) -> float:
	var feet: Vector2 = body.global_position
	var query := PhysicsRayQueryParameters2D.create(feet + Vector2.UP * _half_size.y,
			feet + Vector2.DOWN * reach, man.collision_mask & ~collision_layer)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	return INF if hit.is_empty() else (hit[&"position"] as Vector2).y


## Its hit holds the man: it stops where it is, falling from there in the middle of a lunge.
func _on_hitbox_hold_started(_hurtbox: Hurtbox) -> void:
	velocity.x = 0.0
	velocity.y = maxf(velocity.y, 0.0)
	change_state(State.GRAB)


## The bite on its back holds the man, as its Hitbox's hit does.
func _on_back_bite_hold_started(hurtbox: Hurtbox) -> void:
	var rider: Node2D = _back_bite.get_rider()
	if not has_target() and rider != null:
		_target.take(rider)
	_on_hitbox_hold_started(hurtbox)


## The man broke free and throws it off, away from him, facing him all the way.
func _on_hitbox_hold_ended(hurtbox: Hurtbox) -> void:
	if _state != State.GRAB:
		return
	_throw_off(hurtbox.global_position, false)


func _start_charm() -> void:
	end_bite()
	if _state != State.CHARMED:
		change_state(State.CHARMED)


## Throws the demon off along the floor, away from from; right on it, the way it faces away from.
func _throw_off(from: Vector2, repelled_on_landing: bool, share: float = 1.0) -> void:
	var direction: float = signf(global_position.x - from.x)
	if direction == 0.0:
		direction = -_facing
	(_states[State.THROWN] as DemonThrownState).aim(direction, repelled_on_landing, share)
	change_state(State.THROWN)


## The touch of the crucifix is a hit (ADR 0021): it throws the demon off, away from the crucifix.
func _on_repellable_repelled(origin: Vector2) -> void:
	if _state != State.THROWN:
		_throw_off(origin, true, _repellable.get_push_share())
		repelled.emit()
