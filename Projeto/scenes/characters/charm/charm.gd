class_name Charm
extends Node2D

signal used
signal refused
signal recharged

const UPGRADE: StringName = &"charm"
const PROGRESS_PATH: NodePath = ^"/root/GameState"
const SETTINGS_PATH: NodePath = ^"/root/Settings"
const ARC_POINTS: int = 64
const MARKER_POINTS: int = 24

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

@export_group("Wave")
@export var wave_color: Color = Color(1.0, 0.45, 0.75)
@export_range(1.0, 32.0, 1.0, "suffix:px") var wave_width: float = 8.0
@export_range(0.0, 1.0, 0.05) var wave_fill_alpha: float = 0.2

@export_group("Marker")
@export var marker_color: Color = Color(1.0, 0.82, 0.93)
@export_range(2.0, 64.0, 1.0, "suffix:px") var marker_radius: float = 14.0
@export_range(1.0, 16.0, 1.0, "suffix:px") var marker_width: float = 4.0
@export_range(0.0, 128.0, 1.0, "suffix:px") var marker_gap: float = 24.0
@export_range(0.0, 2.0, 0.05, "suffix:s") var end_warning_time: float = 0.5
@export_range(0.5, 3.0, 0.5, "suffix:Hz") var end_blink_rate: float = 2.0
@export_range(0.0, 1.0, 0.05) var end_blink_alpha: float = 0.2

var _rules: CharmRules
var _progress: GameProgress
var _settings: GameSettings
var _reached: Array[DemonBase] = []
var _charmed: Array[DemonBase] = []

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
	_settings = get_node_or_null(SETTINGS_PATH) as GameSettings
	position = body.position
	_rules = CharmRules.new(stats, (body.shape.get_rect().size / 2.0).length())
	_apply_stats()
	set_process(false)


func _process(_delta: float) -> void:
	queue_redraw()
	if not _rules.is_spreading() and not _keeps_any_charmed():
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


func _draw() -> void:
	if _rules.is_spreading():
		_draw_wave()
	for demon: DemonBase in _charmed:
		if is_instance_valid(demon) and demon.is_charmed():
			_draw_marker(demon)


func has_charm() -> bool:
	return _progress != null and _progress.has_upgrade(UPGRADE)


func is_ready() -> bool:
	return _rules.is_ready()


func get_recharge_left() -> float:
	return _rules.get_recharge_left()


func has_crucifix() -> bool:
	return _progress != null and _progress.has_crucifix


func _press() -> void:
	var blocked: bool = has_crucifix() or player.is_held_still() or player.is_dead()
	match _rules.press(has_charm(), blocked):
		CharmRules.Press.USED:
			_reached.clear()
			set_process(true)
			_play(_use_sound)
			used.emit()
		CharmRules.Press.REFUSED:
			_play(_unavailable_sound)
			refused.emit()


func _reach_demons() -> void:
	for found: Node2D in _area.get_overlapping_bodies():
		var demon: DemonBase = found as DemonBase
		if demon != null and demon not in _reached and _rules.reaches(_distance_to(demon)):
			_reached.append(demon)
			demon.charm(stats.charm_time, player)
			if demon.is_charmed() and demon not in _charmed:
				_charmed.append(demon)


func _are_holders_charmed() -> bool:
	var holders: Array[Hitbox] = grab_escape.get_holders()
	if holders.is_empty():
		return false
	for holder: Hitbox in holders:
		var demon: DemonBase = holder.owner as DemonBase if is_instance_valid(holder) else null
		if demon == null or not demon.is_charmed():
			return false
	return true


func _keeps_any_charmed() -> bool:
	for index: int in range(_charmed.size() - 1, -1, -1):
		var demon: DemonBase = _charmed[index]
		if not is_instance_valid(demon) or not demon.is_charmed():
			_charmed.remove_at(index)
	return not _charmed.is_empty()


func _draw_wave() -> void:
	var radius: float = _rules.get_wave_radius()
	if not _is_reduce_motion_on():
		var fill: Color = wave_color
		fill.a = wave_fill_alpha * _get_flashes() * (1.0 - _rules.get_wave_share())
		draw_circle(Vector2.ZERO, radius, fill)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, ARC_POINTS, wave_color, wave_width, true)


func _draw_marker(demon: DemonBase) -> void:
	var above: float = demon.get_half_size().y + marker_gap + marker_radius
	var center: Vector2 = to_local(demon.get_box_center() - Vector2(0.0, above))
	var color: Color = marker_color
	var left: float = demon.get_charm_left()
	if left <= end_warning_time and fposmod(left * end_blink_rate, 1.0) < 0.5:
		color.a = lerpf(1.0, end_blink_alpha, _get_flashes())
	draw_arc(center, marker_radius, 0.0, TAU, MARKER_POINTS, color, marker_width, true)


func _get_flashes() -> float:
	return _settings.get_flashes() if _settings != null else 1.0


func _is_reduce_motion_on() -> bool:
	return _settings != null and _settings.is_reduce_motion_on()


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
