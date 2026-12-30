class_name Imp
extends DemonBase

## The common demon of level 3, greed: small, counting its bag with its back to one side.

## The imp changed from previous to current this physics frame.
signal state_changed(previous: State, current: State)
## The man took its bag, worth value.
signal robbed(value: int)

## What the imp is doing.
enum State { COUNT, LOOK, GUARD, ROBBED, CHASE, SNATCH, RETURN, THROWN, STUNNED, SNEAK, FEIGN, FLEE, ARGUE, PATROL,
		CHARMED, FURIOUS }

## Every imp of the level, for the squeal of a robbed one.
const GROUP: StringName = &"greed_imps"
## How near, in px, a spot it walks to counts as reached.
const ARRIVE_REACH: float = 4.0
## What it drops when eaten, its middle this high, in px, over its feet: a coin's radius.
const COIN_SCENE: PackedScene = preload("res://scenes/objects/coins/coin.tscn")
const COIN_LIFT: float = 24.0
const Scaler = preload("res://scenes/others/text_size/text_scaler.gd")

@export var stats: ImpStats
## The man's key to take its bag, from behind its back.
@export var use_action: StringName = &"interact"
## The bodies it cannot stand on, as the man: it is shoved off his head.
@export_flags_2d_physics var knock_off_layers: int = 2
## Its drawing's tint while charmed, until it has a charmed look of its own.
@export var charmed_tint: Color = Color(1.0, 0.55, 0.85)

var _state: State = State.COUNT
## One ImpState of each State, at its State's index, and the one it is in.
var _states: Array[ImpState] = []
var _current: ImpState = null
## Draws its counts.
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## The man while his body is inside its sight.
var _man: Player = null
## The man while his body is behind its back, within Steal Reach.
var _man_behind: Player = null
## The man who took its bag: it knows where he went, seen or not.
var _robber: Player = null
## Its purse's name in the ledger.
var _id: StringName = &""
var _ledger: CoinLedger
## Where it stands to count, which it goes back to.
var _post_x: float = 0.0
## Where the crucifix that threw it was, along the floor.
var _crucifix_x: float = 0.0
## The other imps inside its sight.
var _imps_seen: Array[Imp] = []
## The neighbour it sneaks at, or argues with.
var _rival: Imp = null
## The neighbour that robbed it, until it turns round and finds out.
var _thief: Imp = null
## Physics frames of fury left since it was robbed.
var _fury_frames_left: int = 0
## Says which way to shove it off a body on Knock Off Layers.
var _knock_off: KnockOff = KnockOff.new(self)

## Sees ahead of it only: the code puts it on the side it faces.
@onready var _sight_area: Area2D = %SightArea
@onready var _sight_shape: CollisionShape2D = %SightShape
## Behind its back: the code puts it on the side it turns away from.
@onready var _steal_area: Area2D = %StealArea
@onready var _steal_shape: CollisionShape2D = %StealShape
## Its drawing, drawn facing right, mirrored with it.
@onready var _art: Node2D = %Art
## Shown while it counts a bag that holds something.
@onready var _bag: CanvasItem = %Bag
## Its hand, on while it chases: snatches a coin and SP off the man it touches.
@onready var _hand: Hitbox = %Hand
@onready var _hand_shape: CollisionShape2D = %HandShape
## What the crucifix pushes.
@onready var _repellable: Repellable = %Repellable
## What the demon's stomach eats.
@onready var _devourable: Devourable = %Devourable
## The Use key over it, shown while the man can take its bag.
@onready var _steal_key: KeyPrompt = %StealKey
## Played when the man takes its bag.
@onready var _steal_sound: AudioStreamPlayer2D = %StealSound
## Played when its hand hits the man and takes a coin of his.
@onready var _attack_sound: AudioStreamPlayer2D = %AttackSound


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	assert(stats != null, "Imp: assign an ImpStats to Stats.")
	assert(stats.count_time_min <= stats.count_time_max,
			"Imp: Count Time Min must be no more than Count Time Max.")
	_rng.seed = randi()
	_steal_key.add_child(Scaler.new(_steal_key))
	_id = StringName("%s/%s" % [owner.name, owner.get_path_to(self)]) if owner != null \
			else StringName(str(get_path()))
	_ledger = (get_node(^"/root/GameState") as GameProgress).ledger
	_ledger.open_purse(_id, stats.bag)
	_make_states()
	_sight_area.body_entered.connect(_on_sight_area_body_entered)
	_sight_area.body_exited.connect(_on_sight_area_body_exited)
	_steal_area.body_entered.connect(_on_steal_area_body_entered)
	_steal_area.body_exited.connect(_on_steal_area_body_exited)
	_hand.hit_landed.connect(_on_hand_hit_landed)
	_repellable.repelled.connect(_on_repellable_repelled)
	_devourable.devoured.connect(_on_devoured)
	stats.changed.connect(_apply_stats)
	_post_x = global_position.x
	turn_to(post_facing())
	_face()
	_current.enter()
	_show_state()


func _physics_process(delta: float) -> void:
	if _fury_frames_left > 0:
		_fury_frames_left -= 1
		if _fury_frames_left == 0:
			_hand.damage = _hand_damage()
	if not is_on_floor():
		velocity += _current.get_gravity() * delta
	var shove: float = _knock_off.update(knock_off_layers, false)
	_current.physics_update(delta)
	if shove != 0.0:
		velocity = Vector2(shove * stats.knock_off_speed, 0.0)
	move_and_slide()
	# Charmed, its reach is a distance to the man, not an area that says when he comes in.
	if _state == State.CHARMED:
		_show_steal_key()
	if Input.is_action_just_pressed(use_action) and not _the_man_is_held() and _a_thief_is_in_reach() \
			and not _a_toll_takes_the_press():
		steal()


## Held in a talk, his key steals nothing.
func _the_man_is_held() -> bool:
	return is_instance_valid(_man) and _man.is_held_still()


func get_state() -> State:
	return _state


## For its states, and the only way the imp changes state.
func change_state(new_state: State) -> void:
	var previous: State = _state
	_current.exit()
	_state = new_state
	_current = _states[new_state]
	if new_state == State.CHASE or new_state == State.FURIOUS:
		_hand.damage = _hand_damage()
		_hand.activate()
	else:
		_hand.deactivate()
	_current.enter()
	_show_state()
	state_changed.emit(previous, new_state)


## For its states: a draw from 0 to 1 from the imp's own generator.
func random_share() -> float:
	return _rng.randf()


## True while the man, alive, is inside its sight.
func sees_the_man() -> bool:
	var man: Player = _seen_man()
	return is_instance_valid(man) and not man.is_dead()


## True while it counts, walks, argues or stares charmed with a bag that holds something out.
func can_be_robbed() -> bool:
	var bag_out: bool = _is_minding_its_bag() or _state == State.ARGUE or _state == State.CHARMED
	return bag_out and _ledger.purse_of(_id) > 0


## The man's press of the Use key behind it: he takes the whole bag, as stolen money.
func steal() -> void:
	if not can_be_robbed():
		return
	var value: int = _ledger.empty_purse(_id)
	_ledger.receive(value, true)
	_robber = _man_behind if is_instance_valid(_man_behind) else _charmed_by as Player
	_fury_frames_left = stats.get_fury_frames()
	change_state(State.ROBBED)
	_steal_sound.play()
	robbed.emit(value)
	var thief_at: Vector2 = _robber.global_position if is_instance_valid(_robber) else global_position
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		var other: Imp = node as Imp
		if other != self and other.global_position.distance_to(global_position) <= stats.alarm_radius:
			other.hear_alarm(thief_at)


## A robbed imp squealed near it: unless it already guards, it turns to where the thief is and guards.
func hear_alarm(thief_at: Vector2) -> void:
	if _is_minding_its_bag():
		turn_to(thief_at.x - global_position.x)
		change_state(State.GUARD)


## For ROBBED: turns to the man who robbed it, wherever he ran to.
func face_the_thief() -> void:
	if is_instance_valid(_robber):
		turn_to(_robber.global_position.x - global_position.x)


## For CHASE: where it starts running, the man who robbed it, within its Leash.
func get_robber_x() -> float:
	var x: float = _robber.global_position.x if is_instance_valid(_robber) else global_position.x
	return clampf(x, _post_x - _leash(), _post_x + _leash())


## For LOOK: faces the other side.
func turn_round() -> void:
	turn_to(-_facing)


## For STUNNED: turns its back on where the crucifix was, so the man can come at its bag.
func turn_back_on_the_crucifix() -> void:
	turn_to(global_position.x - _crucifix_x)


## For LOOK: goes after a neighbour it sees with its back to it and its bag out. True if it went.
func sneak_at_a_back_it_sees() -> bool:
	for other: Imp in _imps_seen:
		if is_instance_valid(other) and other.can_be_robbed() and not is_faced_by(other):
			_rival = other
			change_state(State.SNEAK)
			return true
	return false


## For LOOK, turned round: a robbed imp finds its bag lighter and goes to argue with its thief. True if it went.
func go_after_its_thief() -> bool:
	var thief: Imp = _thief
	_thief = null
	if not is_instance_valid(thief):
		return false
	_rival = thief
	change_state(State.ARGUE)
	return true


## For its states: the neighbour it sneaks at or argues with.
func get_rival() -> Imp:
	return _rival


## For SNEAK: true while other faces it.
func is_faced_by(other: Imp) -> bool:
	return other.get_facing() == signf(global_position.x - other.global_position.x)


## For SNEAK: where it stands right behind other's back.
func back_x_of(other: Imp) -> float:
	return other.global_position.x - other.get_facing() * (other.get_half_size().x + _half_size.x)


## For SNEAK: takes Rob Share of other's bag into its own; other finds out when it turns round.
func rob(other: Imp) -> void:
	var share: int = int(_ledger.purse_of(other.get_purse_id()) * stats.rob_share)
	if _ledger.pass_purse(other.get_purse_id(), _id, share) > 0:
		other.lose_to(self)


func get_purse_id() -> StringName:
	return _id


## Robbed by thief, a neighbour: it finds out the next time it turns round.
func lose_to(thief: Imp) -> void:
	_thief = thief


## For FEIGN: looks away from the neighbour that caught it, as if it were nothing.
func look_away_from_its_rival() -> void:
	if is_instance_valid(_rival):
		turn_to(global_position.x - _rival.global_position.x)


## The imp it robbed came to argue: unless busy, it turns to it and argues. True while they argue.
func argue_with(other: Imp) -> bool:
	if _state == State.ARGUE and _rival == other:
		return true
	if not (_is_minding_its_bag() or _state == State.GUARD):
		return false
	_rival = other
	turn_to(other.global_position.x - global_position.x)
	change_state(State.ARGUE)
	return true


## For its states: true while the man holds any money.
func man_has_money() -> bool:
	return _ledger.man_total() > 0


## For CHASE: true while it sees the man no further than its Leash from its post.
func sees_the_man_within_leash() -> bool:
	return sees_the_man() and absf(_seen_man().global_position.x - _post_x) <= _leash()


## For its states: true for Fury Time after it was robbed.
func is_furious() -> bool:
	return _fury_frames_left > 0


## For CHASE: where the man it sees is, along the floor.
func get_man_x() -> float:
	return _seen_man().global_position.x


func get_post_x() -> float:
	return _post_x


## For its states: walks to x at speed, never off a ledge nor into a wall; true once there or stopped.
func walk_toward(x: float, speed: float, delta: float) -> bool:
	var gap: float = x - global_position.x
	var direction: float = signf(gap)
	if absf(gap) <= ARRIVE_REACH or is_edge_ahead(direction) or is_against_a_wall(direction):
		velocity.x = 0.0
		return true
	turn_to(direction)
	velocity.x = direction * minf(speed, absf(gap) / delta)
	return false


## For the debug view: what it sees, in the world.
func get_sight_rect() -> Rect2:
	var left: float = global_position.x if _facing > 0.0 else global_position.x - stats.sight_distance
	return Rect2(left, global_position.y - stats.sight_height, stats.sight_distance, stats.sight_height)


## Faces gap's side, and its sight, its back, its hand and its drawing with it.
func turn_to(gap: float) -> void:
	var before: float = _facing
	super.turn_to(gap)
	if _facing != before:
		_face()


func _face() -> void:
	_art.scale.x = _facing
	_apply_stats()


func _make_states() -> void:
	_states.resize(State.size())
	_states[State.COUNT] = ImpCountState.new(self)
	_states[State.LOOK] = ImpLookState.new(self)
	_states[State.GUARD] = ImpGuardState.new(self)
	_states[State.ROBBED] = ImpRobbedState.new(self)
	_states[State.CHASE] = ImpChaseState.new(self)
	_states[State.SNATCH] = ImpSnatchState.new(self)
	_states[State.RETURN] = ImpReturnState.new(self)
	_states[State.THROWN] = ImpThrownState.new(self)
	_states[State.STUNNED] = ImpStunnedState.new(self)
	_states[State.SNEAK] = ImpSneakState.new(self)
	_states[State.FEIGN] = ImpFeignState.new(self)
	_states[State.FLEE] = ImpFleeState.new(self)
	_states[State.ARGUE] = ImpArgueState.new(self)
	_states[State.PATROL] = ImpPatrolState.new(self)
	_states[State.CHARMED] = ImpCharmedState.new(self)
	_states[State.FURIOUS] = ImpFuriousState.new(self)
	assert(not _states.has(null), "Imp: every State needs its object in _make_states.")
	_current = _states[_state]


## Its sight ahead, Sight Distance by Sight Height; Steal Reach behind its back and Snatch Reach ahead, as tall as its body.
func _apply_stats() -> void:
	var sight: RectangleShape2D = _sight_shape.shape as RectangleShape2D
	sight.size = Vector2(stats.sight_distance, stats.sight_height)
	_sight_shape.position = Vector2(stats.sight_distance / 2.0 * _facing, -stats.sight_height / 2.0)
	var back: RectangleShape2D = _steal_shape.shape as RectangleShape2D
	back.size = Vector2(stats.steal_reach, 2.0 * _half_size.y)
	_steal_shape.position = Vector2(-(_half_size.x + stats.steal_reach / 2.0) * _facing, -_half_size.y)
	var hand: RectangleShape2D = _hand_shape.shape as RectangleShape2D
	hand.size = Vector2(stats.snatch_reach, 2.0 * _half_size.y)
	_hand_shape.position = Vector2(stats.snatch_reach / 2.0 * _facing, -_half_size.y)
	_hand.damage = _hand_damage()
	_hand.knockback_distance = stats.snatch_knockback_distance
	_hand.knockback_height = stats.snatch_knockback_height
	_hand.grabs = false


## True when the key he pressed pays a toll by him instead: only asked on a press.
func _a_toll_takes_the_press() -> bool:
	for node: Node in get_tree().get_nodes_in_group(TollGate.GROUP):
		if (node as TollGate).takes_the_press():
			return true
	return false


## The man in its sight ahead or, furious, its thief anywhere within Fury Sight Radius: one distance, no area.
func _seen_man() -> Player:
	if _state != State.FURIOUS or not is_instance_valid(_robber):
		return _man
	var radius: float = stats.fury_sight_radius
	return _robber if global_position.distance_squared_to(_robber.global_position) <= radius * radius else _man


func _leash() -> float:
	return stats.fury_leash if is_furious() else stats.leash


## Read by the man after its hand lands, when it is already in SNATCH: so by its fury, not its state.
func _hand_damage() -> float:
	return stats.fury_snatch_damage if is_furious() else stats.snatch_damage


## True while it goes about its bag: counting, looking round or walking its patrol.
func _is_minding_its_bag() -> bool:
	return _state == State.COUNT or _state == State.LOOK or _state == State.PATROL


func _show_state() -> void:
	_bag.visible = can_be_robbed()
	_art.modulate = charmed_tint if _state == State.CHARMED else Color.WHITE
	_show_steal_key()


## The Use key shows while the man is in reach of a bag he can take.
func _show_steal_key() -> void:
	var shown: bool = can_be_robbed() and _a_thief_is_in_reach()
	if _steal_key.visible != shown:
		_steal_key.visible = shown


## The Charm's hook: it stares at the man, whatever it was doing.
func _start_charm() -> void:
	if _state != State.CHARMED:
		change_state(State.CHARMED)


## The man behind its back, or, while it stares charmed, the man who charmed it within Steal Reach on either side.
func _a_thief_is_in_reach() -> bool:
	if is_instance_valid(_man_behind):
		return true
	if _state != State.CHARMED or not is_instance_valid(_charmed_by):
		return false
	var gap: Vector2 = (_charmed_by.global_position - global_position).abs()
	return gap.x <= _half_size.x + stats.steal_reach and gap.y <= 2.0 * _half_size.y


func _on_sight_area_body_entered(body: Node2D) -> void:
	var man: Player = body as Player
	if man != null:
		_man = man
	var imp: Imp = body as Imp
	if imp != null and imp != self:
		_imps_seen.append(imp)


func _on_sight_area_body_exited(body: Node2D) -> void:
	if body == _man:
		_man = null
	var imp: Imp = body as Imp
	if imp != null:
		_imps_seen.erase(imp)


func _on_steal_area_body_entered(body: Node2D) -> void:
	var man: Player = body as Player
	if man != null:
		_man_behind = man
		_show_steal_key()


func _on_steal_area_body_exited(body: Node2D) -> void:
	if body == _man_behind:
		_man_behind = null
		_show_steal_key()


## The crucifix at origin touched it: thrown off away from it, unless flying or still stunned by it.
func _on_repellable_repelled(origin: Vector2) -> void:
	if _state == State.THROWN or _state == State.STUNNED:
		return
	_crucifix_x = origin.x
	var away: float = 1.0 if global_position.x >= origin.x else -1.0
	(_states[State.THROWN] as ImpThrownState).aim(away, _repellable.get_push_share())
	change_state(State.THROWN)


## Its hand touched the man: a coin of his goes into its bag.
func _on_hand_hit_landed(_hurtbox: Hurtbox) -> void:
	_ledger.snatch(_id, stats.snatch_value)
	change_state(State.SNATCH)
	_attack_sound.play()


## Eaten: its bag and its belly fall at its feet as stolen coins of its phase, the last one with what is left.
func _on_devoured() -> void:
	var total: int = _ledger.empty_purse(_id) + stats.belly_coins * stats.snatch_value
	if stats.snatch_value <= 0 or total <= 0:
		return
	var count: int = ceili(float(total) / stats.snatch_value)
	for i: int in count:
		var coin: Coin = COIN_SCENE.instantiate() as Coin
		coin.id = StringName("%s/eaten/%d" % [_id, i])
		coin.value = mini(stats.snatch_value, total - i * stats.snatch_value)
		coin.stolen = true
		coin.position = position + Vector2((i - (count - 1) / 2.0) * stats.drop_gap, -COIN_LIFT)
		_devourable.leave(coin, get_parent())
