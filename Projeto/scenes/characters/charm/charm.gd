class_name Charm
extends Node2D

signal used
signal refused
signal recharged

const CharmWave := preload("res://scenes/characters/charm/charm_wave.gd")
const UPGRADE: StringName = &"charm"
const PROGRESS_PATH: NodePath = ^"/root/GameState"

@export var stats: CharmStats:
	set(value):
		if stats != null and stats.changed.is_connected(_apply_stats):
			stats.changed.disconnect(_apply_stats)
		stats = value
		if stats != null:
			stats.changed.connect(_apply_stats)
		if is_node_ready():
			_apply_stats()
@export var player: Player
@export var body: CollisionShape2D
@export var grab_escape: GrabEscape

var _rules: CharmRules
var _progress: GameProgress
var _reached: Array[DemonBase] = []

@onready var _wave: CharmWave = %Wave
@onready var _shape: CollisionShape2D = %CharmShape
@onready var _area: Area2D = %CharmArea
@onready var _use_sound: AudioStreamPlayer = %UseSound
@onready var _unavailable_sound: AudioStreamPlayer = %UnavailableSound
@onready var _ready_sound: AudioStreamPlayer = %ReadySound


func _ready() -> void:
	assert(stats != null, "Charm: assign a CharmStats resource to Stats.")
	assert(player != null, "Charm: assign the player that charms to Player.")
	assert(body != null, "Charm: assign the player's CollisionShape2D to Body.")
	_progress = get_node_or_null(PROGRESS_PATH) as GameProgress
	position = body.position
	_rules = CharmRules.new(stats, (body.shape.get_rect().size / 2.0).length())
	_apply_stats()
	set_process(false)


func _process(delta: float) -> void:
	var spreading: bool = _rules.is_spreading()
	var radius: float = _rules.get_wave_radius() if spreading else stats.radius
	if not _wave.update(delta, radius, spreading):
		set_process(false)


func _physics_process(_delta: float) -> void:
	var recharged_now: bool = _rules.advance()
	if player.input.is_crucifix_just_pressed():
		_press()
	if _rules.is_spreading():
		_reach_demons()
	if grab_escape != null and grab_escape.is_held() and _are_holders_charmed():
		grab_escape.force_break_free()
	if recharged_now:
		_play(_ready_sound)
		recharged.emit()


func has_charm() -> bool:
	return _progress != null and _progress.has_upgrade(UPGRADE)


## The crucifix key's power now; it recharges while it is not.
func is_active() -> bool:
	return has_charm() and _progress.active_power == UPGRADE


func is_ready() -> bool:
	return _rules.is_ready()


func get_recharge_left() -> float:
	return _rules.get_recharge_left()


func has_crucifix() -> bool:
	return _progress != null and _progress.has_crucifix


func _press() -> void:
	var blocked: bool = has_crucifix() or player.is_held_still() or player.is_dead() or _another_power_is_active()
	match _rules.press(has_charm(), blocked):
		CharmRules.Press.USED:
			_reached.clear()
			_wave.start(_rules.get_wave_radius(), stats.radius)
			set_process(true)
			_play(_use_sound)
			used.emit()
		CharmRules.Press.REFUSED:
			_play(_unavailable_sound)
			refused.emit()


## Another upgrade has the crucifix key: the press is its, so the charm keeps quiet.
func _another_power_is_active() -> bool:
	return _progress != null and not _progress.active_power.is_empty() and _progress.active_power != UPGRADE


func _reach_demons() -> void:
	for found: Node2D in _area.get_overlapping_bodies():
		var demon: DemonBase = found as DemonBase
		if demon != null and demon not in _reached and _rules.reaches(_distance_to(demon)):
			_reached.append(demon)
			demon.charm(stats.charm_time, player)


func _are_holders_charmed() -> bool:
	var holders: Array[Hitbox] = grab_escape.get_holders()
	if holders.is_empty():
		return false
	for holder: Hitbox in holders:
		var demon: DemonBase = holder.owner as DemonBase if is_instance_valid(holder) else null
		if demon == null or not demon.is_charmed():
			return false
	return true


func _distance_to(demon: DemonBase) -> float:
	var gap: Vector2 = (demon.get_box_center() - global_position).abs() - demon.get_half_size()
	return Vector2(maxf(gap.x, 0.0), maxf(gap.y, 0.0)).length()


func _apply_stats() -> void:
	if not is_node_ready():
		return
	var circle: CircleShape2D = _shape.shape as CircleShape2D
	if circle == null:
		circle = CircleShape2D.new()
		_shape.shape = circle
	circle.radius = stats.radius


func _play(sound: AudioStreamPlayer) -> void:
	if sound.stream != null:
		sound.play()
