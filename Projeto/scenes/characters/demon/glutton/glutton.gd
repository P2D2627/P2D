class_name Glutton
extends DemonBase

## The common demon of level 2, gluttony (S3.27, S3.28): fat and slow, it only walks to and fro
## along its own floor, never jumping and never chasing. It vomits two ways, each with its own wait
## and each after a warning, and Attacks says which it makes: the spit, an arc at the man inside its
## Sight Distance that hits him for Spit Damage or leaves a puddle where it falls (VomitSpit); and
## the pour, a stream that leaves its mouth and falls off the edge of its floor (VomitPour), when it
## pauses there facing off it, whether the man is about or not. The man who comes down on it is
## thrown up, as on a trampoline (BouncePad), but not one who comes from below. The crucifix stops it
## where it is, and cuts its warning or its pour short, while it reaches it and for Stun Time after:
## it is a CrucifixSensor, which the crucifix reaches and never pushes. What it does in each State
## is that state's own GluttonState, in states/, as with the dogs (ADR 0034): it makes one of each in
## _ready, changes between them only through change_state, and says so with state_changed, for the
## art, the sounds and the tests. When it spits and pours next is drawn in _draw_next_spit and
## _draw_next_pour alone, so a fixed pattern for each glutton can take the draws' place with nothing
## else changed. Its values are its Stats, such as glutton_stats.tres; where it lives, which way it
## faces and which attacks it makes are the level's.

## The glutton changed from previous to current this physics frame.
signal state_changed(previous: State, current: State)

## What the glutton is doing. Each has its own GluttonState in states/, whose doc says when it
## starts and how long it lasts.
enum State { IDLE, PATROL, WARNING, SPIT, POUR, STUNNED }
## The two ways the glutton vomits.
enum Vomit { SPIT, POUR }

## How near an end of its patrol, in px, the glutton has to be to be there.
const PATROL_END_REACH: float = 1.0
## The bits of Attacks.
const ATTACK_SPIT: int = 1
const ATTACK_POUR: int = 2
const SPIT_SCENE: PackedScene = preload("res://scenes/characters/demon/glutton/vomit_spit.tscn")
const POUR_SCENE: PackedScene = preload("res://scenes/characters/demon/glutton/vomit_pour.tscn")

@export var stats: GluttonStats
## Which of its attacks this glutton makes: both, one or neither, as the level wants it. With one
## off, its wait does not even run; with neither, it only walks and bounces the man.
@export_flags("Spit", "Pour") var attacks: int = ATTACK_SPIT | ATTACK_POUR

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
## Physics frames left, of its walk and its pauses, before it may spit and pour next.
var _spit_frames_left: int = 0
var _pour_frames_left: int = 0
## The vomit it warns of now, and then makes.
var _coming_vomit: Vomit = Vomit.SPIT
## The stream its mouth pours now; null while it pours none.
var _stream: VomitPour = null

## Where the spit leaves and the stream starts from, set for the glutton facing right.
@onready var _mouth: Marker2D = %Mouth
## Finds the man inside Sight Distance.
@onready var _sight_area: Area2D = %SightArea
@onready var _sight_shape: CollisionShape2D = %SightShape
## The crucifix reaches it here, and never moves it.
@onready var _crucifix_sensor: CrucifixSensor = %CrucifixSensor
## Says when the man comes down on it.
@onready var _bounce_pad: BouncePad = %BouncePad


func _ready() -> void:
	assert(stats != null, "Glutton: assign a GluttonStats to Stats.")
	assert(stats.patrol_pause_min <= stats.patrol_pause_max,
			"Glutton: Patrol Pause Min must be no more than Patrol Pause Max.")
	assert(stats.spit_interval_min <= stats.spit_interval_max,
			"Glutton: Spit Interval Min must be no more than Spit Interval Max.")
	assert(stats.pour_interval_min <= stats.pour_interval_max,
			"Glutton: Pour Interval Min must be no more than Pour Interval Max.")
	_rng.seed = randi()
	_post = global_position
	_facing = post_facing()
	_make_states()
	_sight_area.body_entered.connect(_on_sight_area_body_entered)
	_sight_area.body_exited.connect(_on_sight_area_body_exited)
	_crucifix_sensor.repelled.connect(_on_crucifix_sensor_repelled)
	_bounce_pad.touched.connect(_on_bounce_pad_touched)
	_bounce_pad.lowest_feet_height = 2.0 * _half_size.y * stats.bounce_from_share
	stats.changed.connect(_apply_stats)
	_apply_stats()
	_draw_next_spit(true)
	_draw_next_pour(true)


## Gravity pulls it while it is off its floor; its state moves it. Its bounce pad throws the man
## from Bounce From Share of its height up, read on every frame so it can be tuned while it runs.
func _physics_process(delta: float) -> void:
	_bounce_pad.lowest_feet_height = 2.0 * _half_size.y * stats.bounce_from_share
	if not is_on_floor():
		velocity += get_gravity() * delta
	_current.physics_update(delta)
	move_and_slide()


## Leaving the tree, as when freed, it stops its stream, so the stream falls and is gone.
func _exit_tree() -> void:
	stop_pour()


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


## For IDLE and PATROL: runs the waits of the attacks it makes down by a frame, and once one is over
## starts warning of it (WARNING) and says true. The pour comes first, and only while it stands at
## rest, as in IDLE, at the edge of its floor facing off it, the man about or not; over elsewhere, its
## wait holds until it next pauses at an edge. The spit needs the man in its sight and not over it,
## as when he bounces on it; with him out of it or over it, it draws another wait.
func vomits_when_due(at_rest: bool) -> bool:
	var pours: bool = attacks & ATTACK_POUR != 0
	var spits: bool = attacks & ATTACK_SPIT != 0
	if pours and _pour_frames_left > 0:
		_pour_frames_left -= 1
	if spits and _spit_frames_left > 0:
		_spit_frames_left -= 1
	if pours and _pour_frames_left == 0 and at_rest and _pour_falls_off_its_floor():
		_draw_next_pour()
		_warn_of(Vomit.POUR)
		return true
	if not spits or _spit_frames_left > 0:
		return false
	_draw_next_spit()
	if not _sees_the_man() or _is_the_man_over_it():
		return false
	_aim = _man.global_position
	_warn_of(Vomit.SPIT)
	return true


## For WARNING: the vomit it warns of, and then makes.
func get_coming_vomit() -> Vomit:
	return _coming_vomit


## For WARNING: before a spit, turns to the man, or to where it last saw him; before a pour it keeps
## facing off the edge.
func face_the_man() -> void:
	if _coming_vomit != Vomit.SPIT:
		return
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


## For POUR: starts a stream from its mouth, the way it faces, in its parent, so the stream falls on
## whatever the glutton does next.
func start_pour() -> void:
	stop_pour()
	_stream = POUR_SCENE.instantiate() as VomitPour
	add_sibling(_stream)
	_stream.global_position = get_mouth_position()
	_stream.start(stats, _facing)


## For POUR: its mouth stops pouring; the stream's last drop falls on its own and the stream is gone.
func stop_pour() -> void:
	if is_instance_valid(_stream):
		_stream.stop()
	_stream = null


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


## When the glutton may spit next: for now, a wait drawn between Spit Interval Min and Max, the
## first from 0 to Max so a row of gluttons never starts in step. A fixed pattern for each glutton,
## so the man can learn where they spit, takes this draw's place and nothing else changes.
func _draw_next_spit(first: bool = false) -> void:
	_spit_frames_left = stats.get_spit_wait_frames(_rng.randf(), first)


## When the glutton may pour next, as _draw_next_spit, between Pour Interval Min and Max.
func _draw_next_pour(first: bool = false) -> void:
	_pour_frames_left = stats.get_pour_wait_frames(_rng.randf(), first)


## Starts warning of vomit, which it then makes.
func _warn_of(vomit: Vomit) -> void:
	_coming_vomit = vomit
	change_state(State.WARNING)


## True while the man, alive, is inside its sight.
func _sees_the_man() -> bool:
	return is_instance_valid(_man) and not _man.is_dead()


## True when its stream, the way it faces, would fall past the end of its floor: nothing in the way
## of its foot, from its mouth to Pour Reach past it, so it never pours into a wall, and no floor
## under the foot's end. Both looks go on LedgeCheck's layers.
func _pour_falls_off_its_floor() -> bool:
	var mouth: Vector2 = get_mouth_position()
	var foot_end: Vector2 = mouth + Vector2(stats.pour_reach * _facing, 0.0)
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(mouth, foot_end,
			_ledge_check.collision_mask, [get_rid()])
	if not get_world_2d().direct_space_state.intersect_ray(query).is_empty():
		return false
	return not _has_floor_at((_mouth.position.x + stats.pour_reach) * _facing)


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


## The man came down on it: it bounces him (Player.bounce) Bounce Jump Share times
## his Jump Height up, as a jump that high with no press, whatever he does with Jump, and he steers
## in the air all the way, as in any jump.
func _on_bounce_pad_touched(man: Player) -> void:
	man.bounce(stats.bounce_jump_share * man.stats.jump_height)
