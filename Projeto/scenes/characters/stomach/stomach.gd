class_name Stomach
extends Area2D

## The demon's stomach, Beelzebub's gift: the crucifix key bites the nearest Devourable ahead, eats it and gives extra SP.

## Ate target, which is already on its way out.
signal bit(target: Node2D)
## Bit at nothing ahead.
signal missed
## Digested its meal: it can eat again.
signal digested

## The upgrade that gives it.
const UPGRADE: StringName = &"stomach"
## Its MovementModifiers on the man: still while biting, slower while full.
const STILL_SOURCE: StringName = &"stomach_bite"
const FULL_SOURCE: StringName = &"stomach_full"
const GAME_STATE_PATH: NodePath = ^"/root/GameState"
const MORAL_PATH: NodePath = ^"/root/Moral"

@export var stats: StomachStats
@export var player: Player
## Kept closed to hits while he bites.
@export var hurtbox: Hurtbox

## Physics frames left of the bite or the miss that holds him still, of his full belly, and of digestion.
var _still_frames_left: int = 0
var _full_frames_left: int = 0
var _digest_frames_left: int = 0
## The side the bite reaches to: 1 right, -1 left, 0 before the first frame.
var _facing: float = 0.0
var _still: MovementModifier = MovementModifier.new(0.0, 1.0, true)
var _full: MovementModifier = MovementModifier.new()
var _progress: GameProgress
## Each meal is a sin on his record.
var _moral: GameMoral

## Ahead of the man, on the side he faces: the code moves it when he turns.
@onready var _shape: CollisionShape2D = %BiteShape
## Played as a bite that eats starts: the file opens with his mouth opening, and shuts it on the meal.
@onready var _chomp_sound: AudioStreamPlayer = %ChompSound
## Played as a bite at nothing starts.
@onready var _miss_sound: AudioStreamPlayer = %MissSound


func _ready() -> void:
	assert(stats != null, "Stomach: assign a StomachStats resource to Stats.")
	assert(player != null and hurtbox != null, "Stomach: assign the Player and his Hurtbox.")
	_progress = get_node_or_null(GAME_STATE_PATH) as GameProgress
	_moral = get_node_or_null(MORAL_PATH) as GameMoral
	stats.changed.connect(_apply_stats)
	_apply_stats()
	if _progress != null:
		_progress.upgrade_granted.connect(_on_upgrade_granted)
	_switch(has_stomach())


func _physics_process(_delta: float) -> void:
	_face()
	if _still_frames_left > 0:
		_still_frames_left -= 1
		if _still_frames_left == 0:
			player.remove_movement_modifier(STILL_SOURCE)
	if _full_frames_left > 0:
		_full_frames_left -= 1
		if _full_frames_left == 0:
			player.remove_movement_modifier(FULL_SOURCE)
	if _digest_frames_left > 0:
		_digest_frames_left -= 1
		if _digest_frames_left == 0:
			digested.emit()
	if player.input.is_crucifix_just_pressed() and can_bite():
		_bite()


func _exit_tree() -> void:
	player.remove_movement_modifier(STILL_SOURCE)
	player.remove_movement_modifier(FULL_SOURCE)


func has_stomach() -> bool:
	return _progress != null and _progress.has_upgrade(UPGRADE)


## The crucifix key's power now; digestion goes on while it is not.
func is_active() -> bool:
	return has_stomach() and _progress.active_power == UPGRADE


## The active power, not in the middle of a bite, done digesting, and free: never dead, grabbed nor held in a talk.
func can_bite() -> bool:
	return is_active() and _still_frames_left == 0 and _digest_frames_left == 0 \
			and not player.is_dead() and not player.is_grabbed() and not player.is_held_still()


## Seconds of digestion left before it can eat again; 0 when it can.
func get_digest_left() -> float:
	return float(_digest_frames_left) / Engine.physics_ticks_per_second


## Eats the nearest Devourable ahead: extra SP, a sin on his record, still and unhurt for Bite Time, full,
## then digests.
func _bite() -> void:
	var meal: Devourable = _nearest_devourable()
	if meal == null:
		_hold_still(stats.get_miss_frames())
		_miss_sound.play()
		missed.emit()
		return
	_hold_still(stats.get_bite_frames())
	_chomp_sound.play()
	hurtbox.start_invulnerability(stats.bite_time)
	_digest_frames_left = stats.get_digest_frames()
	_full_frames_left = stats.get_full_frames()
	if _full_frames_left > 0:
		player.add_movement_modifier(FULL_SOURCE, _full)
	player.soul_points.feed()
	if _moral != null:
		_moral.record_meal()
	var eaten: Node2D = meal.target
	meal.devour()
	bit.emit(eaten)


func _hold_still(frames: int) -> void:
	_still_frames_left = frames
	if frames > 0:
		player.add_movement_modifier(STILL_SOURCE, _still)


## The Devourable within reach whose demon is nearest the man along the floor.
func _nearest_devourable() -> Devourable:
	var nearest: Devourable = null
	var best: float = INF
	for area: Area2D in get_overlapping_areas():
		var devourable: Devourable = area as Devourable
		if devourable == null or devourable.target.is_queued_for_deletion():
			continue
		var gap: float = absf(devourable.target.global_position.x - player.global_position.x)
		if gap < best:
			best = gap
			nearest = devourable
	return nearest


## Moves the reach to the side he faces, only when he turns.
func _face() -> void:
	var facing: float = player.get_facing()
	if facing == _facing:
		return
	_facing = facing
	_shape.position.x = facing * stats.reach / 2.0


func _apply_stats() -> void:
	(_shape.shape as RectangleShape2D).size = Vector2(stats.reach, stats.reach_height)
	_full.speed_multiplier = stats.full_speed
	_full.jump_height_multiplier = stats.full_jump
	_facing = 0.0


## On only with the upgrade: off, it neither looks for demons nor reads the key.
func _switch(on: bool) -> void:
	set_physics_process(on)
	set_deferred(&"monitoring", on)


func _on_upgrade_granted(id: StringName) -> void:
	if id == UPGRADE:
		_switch(true)
