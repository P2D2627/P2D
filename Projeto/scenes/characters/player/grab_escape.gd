class_name GrabEscape
extends Node

## The grab on the man (ADR 0021).

## A demon grabbed the man; he can't run or jump until broke_free.
signal grabbed
## How far the man has sunk, from 0 at the grab to 1 at his death, at the pace of Time To Die.
signal sink_changed(sink: float)
## The man broke free and moves again.
signal broke_free
## A press of Jump counted towards breaking free (pressed true), or, with Hold To Escape.
signal struggled(pressed: bool)
## The time ran out before the man broke free.
signal died

## Name of the grab when it keeps the crucifix down.
const SOURCE: StringName = &"grab"
## Where the project loads the autoload Settings.
const SETTINGS_PATH: NodePath = ^"/root/Settings"

@export var player: Player
@export var hit_reaction: HitReaction
@export var hurtbox: Hurtbox
## Time to die and what breaks the man free.
@export var stats: GrabStats
## Seconds after breaking free in which no hit lands.
@export_range(0.0, 3.0, 0.05, "suffix:s") var invulnerable_time: float = 1.0

## The grab under way, or the last one; null before the first.
var _rules: GrabRules = null
## True once Jump was pressed in this grab: from then on, holding counts.
var _pressed_in_grab: bool = false
## The Hitboxes holding the man in this grab, GrabRules.MAX_DEMONS at most.
var _holders: Array[Hitbox] = []
## Where Hold To Escape is read; null without the autoload, and then the grab asks for presses.
var _settings: GameSettings


func _ready() -> void:
	assert(player != null, "GrabEscape: assign the Player to Player.")
	assert(hit_reaction != null, "GrabEscape: assign the player's HitReaction to Hit Reaction.")
	assert(hurtbox != null, "GrabEscape: assign the player's Hurtbox to Hurtbox.")
	assert(stats != null, "GrabEscape: assign a GrabStats resource to Stats.")
	_settings = get_node_or_null(SETTINGS_PATH) as GameSettings
	if _settings == null:
		push_warning(("GrabEscape: no Settings at %s, so the grab asks for presses, whatever the "
				+ "Hold To Escape option.") % SETTINGS_PATH)
	hit_reaction.grab_hit.connect(_on_grab_hit)
	player.died.connect(_on_player_died)


## Runs after the player's own physics, which goes first.
func _physics_process(delta: float) -> void:
	if not is_held():
		return
	if player.noclip:
		force_break_free()
		return
	var pressed: bool = player.input.is_jump_just_pressed()
	_pressed_in_grab = _pressed_in_grab or pressed
	var hold: bool = is_hold_to_escape()
	var holding: bool = hold and _pressed_in_grab and player.input.is_jump_held()
	_rules.advance(delta, pressed and not hold, holding, _all_on_the_floor())
	if (pressed and not hold) or holding:
		struggled.emit(not hold)
	match _rules.get_state():
		GrabRules.State.HELD:
			_sink(_rules.get_sink())
		GrabRules.State.FREE:
			_break_free()
		GrabRules.State.DEAD when player.is_invincible():
			force_break_free()
		GrabRules.State.DEAD:
			_sink(_rules.get_sink())
			hurtbox.set_closed(true)
			died.emit()


## True while a demon holds the man and he is alive: a dead man's grab is over.
func is_held() -> bool:
	return _rules != null and _rules.get_state() == GrabRules.State.HELD and not player.is_dead()


func get_holders() -> Array[Hitbox]:
	return _holders.duplicate()


## True if holding Jump breaks the man free, as the player chose in the options; false.
func is_hold_to_escape() -> bool:
	if _settings == null:
		return GameSettings.DEFAULT_HOLD_TO_ESCAPE
	return _settings.is_hold_to_escape_on()


## How near the man is to breaking free, from 0 to 1; 0 while he is not held.
func get_escape_progress() -> float:
	return _rules.get_escape_progress() if is_held() else 0.0


## What holds him, as Hitbox.get_cause() names it: the first that grabbed him while several do.
func get_hold_cause() -> StringName:
	for holder: Hitbox in _holders:
		if is_instance_valid(holder):
			return holder.get_cause()
	return Player.UNKNOWN_CAUSE


## Dead from something else while held, as on spikes: the grab ends as when its own time runs out.
func _on_player_died() -> void:
	if _rules == null or _rules.get_state() != GrabRules.State.HELD:
		return
	hurtbox.set_closed(true)
	died.emit()


func _on_grab_hit(hitbox: Hitbox) -> void:
	if is_held():
		_join(hitbox)
	elif _rules == null or _rules.get_state() == GrabRules.State.FREE:
		_start_grab(hitbox)


func _start_grab(hitbox: Hitbox) -> void:
	_rules = GrabRules.new(stats)
	_pressed_in_grab = false
	hit_reaction.hold()
	player.grab()
	_holders.clear()
	_holders.append(hitbox)
	hitbox.start_hold(hurtbox)
	_close_when_full()
	grabbed.emit()


func _join(hitbox: Hitbox) -> void:
	if _holders.has(hitbox) or not _rules.join():
		return
	_holders.append(hitbox)
	hitbox.start_hold(hurtbox)
	_close_when_full()


## Held by as many demons as can hold him, the man takes no more hits until he breaks free.
func _close_when_full() -> void:
	hurtbox.set_closed(_holders.size() >= GrabRules.MAX_DEMONS)


## The man is invulnerable before the demons let go.
func _break_free() -> void:
	hit_reaction.release()
	player.release()
	hurtbox.start_invulnerability(invulnerable_time)
	hurtbox.set_closed(false)
	_sink(0.0)
	for holder: Hitbox in _holders:
		if is_instance_valid(holder):
			holder.end_hold(hurtbox)
	_holders.clear()
	broke_free.emit()


## The man goes free although the grab's rules did not free him: a debug cheat (#273), the charm.
func force_break_free() -> void:
	_break_free()
	_rules = null


## Tells the man's drawing and the demons holding him how far he has sunk; in the air, none is sunk.
func _sink(sink: float) -> void:
	sink_changed.emit(sink if player.is_on_floor() else 0.0)
	for holder: Hitbox in _holders:
		if is_instance_valid(holder):
			holder.sink_hold(sink if _is_on_the_floor(holder) else 0.0)


## True while the man and every demon holding him stand on the floor.
func _all_on_the_floor() -> bool:
	return player.is_on_floor() and _holders.all(_is_on_the_floor)


## True unless a body that moves, as a demon, holds him with holder from the air; untyped, as it may be freed.
func _is_on_the_floor(holder: Variant) -> bool:
	if not is_instance_valid(holder):
		return true
	var body: CharacterBody2D = (holder as Hitbox).owner as CharacterBody2D
	return body == null or body.is_on_floor()
