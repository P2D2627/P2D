class_name BiggestDemon
extends Demon

## Level 1's biggest dog, at the end of phase 3: the regular dog half again as big in its scene.
## Parked by its statue, it wakes when the man uses it and runs after him.

## What keeps it from noticing the man until he uses its statue.
const PARKED: StringName = &"statue"
## How far round its statue, in px, it stays awake: the man using it is near.
const STATUE_REACH: float = 256.0
const Scaler = preload("res://scenes/others/text_size/text_scaler.gd")

## The statue by it: using it opens its gates and wakes the dog.
@export var statue: GateUnlocker
## Seconds RUN stays on the screen once it wakes, and the share of them it fades out in.
@export_range(0.2, 5.0, 0.1, "suffix:s") var run_text_time: float = 1.5
@export_range(0.0, 1.0, 0.05) var run_text_fade: float = 0.4

## Its own stats while parked, as the level's with no patrol.
var _awake_stats: DemonStats

@onready var _body_hitbox: Hitbox = %BodyHitbox
@onready var _run_text: Label = %RunText


func _ready() -> void:
	super()
	# Touching it kills, awake or not: this box stays on all the time.
	_body_hitbox.kills = true
	_body_hitbox.activate()
	# Its back bite kills too: no touch of the biggest dog only hurts.
	(get_node(^"BackBite") as DemonBackBite).hitbox.kills = true
	_run_text.add_child(Scaler.new(_run_text, Vector2(0.5, 0.5)))
	_run_text.hide()
	if statue != null and not statue.is_activated():
		_park()


## For the ActivityTracker: the regular dog's rect and its statue.
func get_activity_rect() -> Rect2:
	var rect: Rect2 = super()
	return rect.merge(Rect2(statue.global_position, Vector2.ZERO).grow(STATUE_REACH)) if statue != null else rect


## Stands still by its statue, blind to the man, until he uses it.
func _park() -> void:
	keep_from_noticing(PARKED)
	_awake_stats = stats
	stats = stats.duplicate() as DemonStats
	stats.patrol_width = 0.0
	statue.activated.connect(_on_statue_activated, CONNECT_ONE_SHOT)


func _on_statue_activated() -> void:
	# After the statue's cutscene, when there is one: the man sees it wake.
	if statue.cutscene != null and statue.cutscene.is_playing():
		await statue.cutscene.finished
	if not is_inside_tree():
		return
	wake()
	var man: Player = statue.cutscene.player if statue.cutscene != null else _the_man()
	if man != null and not man.is_dead():
		_target.take(man)
		_reset_trail()
		change_state(State.CHASE)
	_shout_run()


## Leaves its post by the statue: it patrols and notices the man again.
func wake() -> void:
	if _awake_stats != null:
		stats = _awake_stats
		_awake_stats = null
	let_notice(PARKED)


func _the_man() -> Player:
	var camera: GameCamera = get_viewport().get_camera_2d() as GameCamera
	return camera.player if camera != null else _target.get_man() as Player if _target.has_man() else null


func _shout_run() -> void:
	_run_text.show()
	_run_text.modulate.a = 1.0
	var tween: Tween = create_tween()
	tween.tween_interval(run_text_time * (1.0 - run_text_fade))
	tween.tween_property(_run_text, ^"modulate:a", 0.0, run_text_time * run_text_fade)
	tween.tween_callback(_run_text.hide)
