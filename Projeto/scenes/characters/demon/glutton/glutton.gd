class_name Glutton
extends DemonBase

## The common demon of level 2, gluttony (S3.27, S3.28): fat and slow, it only walks to and fro
## along its own floor, never jumping and never chasing. Its only attack is to vomit at the man
## inside its Sight Distance: the spit, an arc that hits him for Spit Damage or leaves a puddle where
## it falls (VomitSpit), or the pour, a stream from its mouth down to the floor for Pour Time
## (VomitPour), only at the edge of its floor, falling off it, each after a warning. The man who lands on its top half is thrown up, as
## on a trampoline (BouncePad), but not one who comes from below. The crucifix stops it where it is,
## and cuts its warning or its pour short, while it reaches it and for Stun Time after: it is a
## CrucifixSensor, which the crucifix reaches and never pushes. What it does in each State is that
## state's own GluttonState, in states/, as with the dogs (ADR 0034): it makes one of each in
## _ready, changes between them only through change_state, and says so with state_changed, for the
## art, the sounds and the tests. When it vomits next, and which way, is drawn in _draw_next_vomit
## alone, so a fixed pattern for each glutton can take the draw's place with nothing else changed.
## Its values are its Stats, such as glutton_stats.tres; where it lives is where the level puts it.

## The glutton changed from previous to current this physics frame.
signal state_changed(previous: State, current: State)

## What the glutton is doing. Each has its own GluttonState in states/, whose doc says when it
## starts and how long it lasts.
enum State { IDLE, PATROL, WARNING, SPIT, POUR, STUNNED }
## The two ways the glutton vomits.
enum Vomit { SPIT, POUR }

## How near an end of its patrol, in px, the glutton has to be to be there.
const PATROL_END_REACH: float = 1.0
const SPIT_SCENE: PackedScene = preload("res://scenes/characters/demon/glutton/vomit_spit.tscn")

@export var stats: GluttonStats

var _state: State = State.IDLE
## One GluttonState of each State, at its State's index, made in _ready, and the one it is in.
var _states: Array[GluttonState] = []
var _current: GluttonState = null
## Where the level put it: the middle of its patrol.
var _post: Vector2 = Vector2.ZERO
## Draws its pauses and its vomits. Each glutton has its own, seeded from the global generator, so
## gluttons put in on the same frame do not vomit in step.
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## The man while his body is inside its sight area.
var _man: Player = null
## Where the man's feet were when the glutton last looked at him: where its spit falls.
var _aim: Vector2 = Vector2.ZERO
## Physics frames left, of its walk and its pauses, before it vomits next, and which way it will.
var _vomit_frames_left: int = 0
var _next_vomit: Vomit = Vomit.SPIT
## The vomit it warns of now, and then makes.
var _coming_vomit: Vomit = Vomit.SPIT

## Where the spit leaves and the stream starts from, set for the glutton facing right.
@onready var _mouth: Marker2D = %Mouth
## Finds the man inside Sight Distance.
@onready var _sight_area: Area2D = %SightArea
@onready var _sight_shape: CollisionShape2D = %SightShape
## The crucifix reaches it here, and never moves it.
@onready var _crucifix_sensor: CrucifixSensor = %CrucifixSensor
## Says when the man lands on its top half.
@onready var _bounce_pad: BouncePad = %BouncePad
@onready var _pour: VomitPour = %Pour


func _ready() -> void:
	assert(stats != null, "Glutton: assign a GluttonStats to Stats.")
	assert(stats.patrol_pause_min <= stats.patrol_pause_max,
			"Glutton: Patrol Pause Min must be no more than Patrol Pause Max.")
	assert(stats.vomit_interval_min <= stats.vomit_interval_max,
			"Glutton: Vomit Interval Min must be no more than Vomit Interval Max.")
	_rng.seed = randi()
	_post = global_position
	_facing = post_facing()
	_make_states()
	_sight_area.body_entered.connect(_on_sight_area_body_entered)
	_sight_area.body_exited.connect(_on_sight_area_body_exited)
	_crucifix_sensor.repelled.connect(_on_crucifix_sensor_repelled)
	_bounce_pad.touched.connect(_on_bounce_pad_touched)
	_bounce_pad.lowest_feet_height = _half_size.y
	stats.changed.connect(_apply_stats)
	_apply_stats()
	_draw_next_vomit(true)


## Gravity pulls it while it is off its floor; its state moves it.
func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	_current.physics_update(delta)
	move_and_slide()


func get_state() -> State:
	return _state


## For its states, and the only way the glutton changes state: the state it leaves tidies up, the
## new one sets up. Changing to the state it is in starts that state again.
func change_state(new_state: State) -> void:
	var previous: State = _state
	_current.exit()
	_state = new_state
	_current = _states[new_state]
	_current.enter()
	state_changed.emit(previous, new_state)


## For its states: where the level put the glutton, the middle of its patrol.
func get_post() -> Vector2:
	return _post


## For its states: a draw from 0 to 1 from the glutton's own generator.
func random_share() -> float:
	return _rng.randf()


## For the states that stop it: walks its patrol again (PATROL), or with no Patrol Width stands where
## it is (IDLE), so a glutton that only stands keeps facing the way it faced.
func walk_on() -> void:
	change_state(State.PATROL if stats.patrol_width > 0.0 else State.IDLE)


## For IDLE and PATROL: runs its wait to the next vomit down by a frame. Once it is over, with the
## man in its sight it starts warning of the vomit drawn (WARNING) and says true; with him out of
## it, or over it, as when he bounces on it, it draws another wait. The pour only falls off the edge
## of its floor, where it is of use: drawn away from an edge, the glutton spits instead.
func vomits_when_due() -> bool:
	if _vomit_frames_left > 0:
		_vomit_frames_left -= 1
		return false
	if not _sees_the_man() or _is_the_man_over_it():
		_draw_next_vomit()
		return false
	_aim = _man.global_position
	_coming_vomit = _next_vomit
	if _coming_vomit == Vomit.POUR and not _pour_falls_off_its_floor():
		_coming_vomit = Vomit.SPIT
	_draw_next_vomit()
	change_state(State.WARNING)
	return true


## For WARNING: the vomit it warns of, and then makes.
func get_coming_vomit() -> Vomit:
	return _coming_vomit


## For WARNING: turns to the man, or to where it last saw him.
func face_the_man() -> void:
	if _sees_the_man():
		_aim = _man.global_position
	turn_to(_aim.x - global_position.x)


## For SPIT: flings the spit from its mouth, in its parent, in an arc onto the man's feet, or onto
## where they were when it last saw him.
func spit() -> void:
	if _sees_the_man():
		_aim = _man.global_position
	var from: Vector2 = get_mouth_position()
	var lump: VomitSpit = SPIT_SCENE.instantiate() as VomitSpit
	add_sibling(lump)
	lump.global_position = from
	lump.launch_at(stats, _aim)


## For POUR: starts the stream Pour Reach ahead of its front, from its mouth's height.
func start_pour() -> void:
	var at: Vector2 = Vector2((_half_size.x + stats.pour_reach) * _facing, _mouth.position.y)
	_pour.start(at, stats.pour_width, stats.pour_max_length, stats.pour_sp_per_second)


## For POUR: ends the stream.
func stop_pour() -> void:
	_pour.stop()


## Where its mouth is in the world: Mouth, set for the glutton facing right, on the side it faces.
func get_mouth_position() -> Vector2:
	return global_position + Vector2(_mouth.position.x * _facing, _mouth.position.y)


func _make_states() -> void:
	_states.resize(State.size())
	_states[State.IDLE] = GluttonIdleState.new(self)
	_states[State.PATROL] = GluttonPatrolState.new(self)
	_states[State.WARNING] = GluttonWarningState.new(self)
	_states[State.SPIT] = GluttonSpitState.new(self)
	_states[State.POUR] = GluttonPourState.new(self)
	_states[State.STUNNED] = GluttonStunnedState.new(self)
	assert(not _states.has(null), "Glutton: every State needs its object in _make_states.")
	_current = _states[_state]


## When the glutton vomits next, and which way: for now, a wait drawn between Vomit Interval Min and
## Max, the first from 0 to Max so a row of gluttons never starts in step, and the pour or the spit
## by Pour Chance. A fixed pattern for each glutton, so the man can learn where they vomit, takes
## this draw's place and nothing else changes.
func _draw_next_vomit(first: bool = false) -> void:
	var share: float = _rng.randf()
	if first:
		_vomit_frames_left = stats.get_first_vomit_wait_frames(share)
	else:
		_vomit_frames_left = stats.get_vomit_wait_frames(share)
	_next_vomit = Vomit.POUR if _rng.randf() < stats.pour_chance else Vomit.SPIT


## True while the man, alive, is inside its sight.
func _sees_the_man() -> bool:
	return is_instance_valid(_man) and not _man.is_dead()


## True when its stream, turned to the man, would fall past the end of its floor: no floor under
## where it falls, Pour Reach past its front.
func _pour_falls_off_its_floor() -> bool:
	var toward: float = signf(_aim.x - global_position.x)
	if toward == 0.0:
		toward = _facing
	return not _has_floor_at((_half_size.x + stats.pour_reach) * toward)


## True while the man's feet are over its top, inside the width of its bounce pad: on it or
## bouncing on it, where its mouth cannot reach him.
func _is_the_man_over_it() -> bool:
	return absf(_man.global_position.x - global_position.x) <= _bounce_pad.get_half_width() \
			and _man.global_position.y < global_position.y - 2.0 * _half_size.y


func _apply_stats() -> void:
	(_sight_shape.shape as CircleShape2D).radius = stats.sight_distance


func _on_sight_area_body_entered(body: Node2D) -> void:
	var man: Player = body as Player
	if man != null:
		_man = man


func _on_sight_area_body_exited(body: Node2D) -> void:
	if body == _man:
		_man = null


## The crucifix reaches the glutton on this physics frame: it stops where it is, or stays stopped
## for Stun Time from now.
func _on_crucifix_sensor_repelled(_origin: Vector2) -> void:
	if _state == State.STUNNED:
		(_states[State.STUNNED] as GluttonStunnedState).refresh()
	else:
		change_state(State.STUNNED)


## The man landed on its top half: it bounces him (Player.bounce) Bounce Jump Share times
## his Jump Height up, as a jump that high with no press, whatever he does with Jump, and he steers
## in the air all the way, as in any jump.
func _on_bounce_pad_touched(man: Player) -> void:
	man.bounce(stats.bounce_jump_share * man.stats.jump_height)
