@tool
class_name WindVent
extends Node2D

## A vent like a small volcano that only breathes out air, for the gluttony level. Its mouth is at its
## origin and it blows up its local -Y, so turning the node turns the gust. It loops REST, WARN and
## BLOW: in WARN it breathes in, which the look shows as dust sucked into it along the whole column
## and pebbles shaking round its mouth, and in BLOW it breathes out, ramping up and down over Ramp
## Time. Its reach has no end short of Max Range, but the column is cut in lanes, each stopped by
## the first wall, platform or demon in it: a platform narrower than the column only shades the lanes
## behind it. A wide vent blows a wide, weak column and a narrow one a thin, strong one: the strength
## is Base Pressure at Reference Width and goes as one over the width. On the man it puts its wind with
## Player.set_wind(): what that does in the air and on the floor is the player's, in Stats, Wind.

signal warning_started
signal blow_started
signal blow_ended

enum Phase { REST, WARN, BLOW }

## How far in front of the mouth each lane's ray starts, in px, so a vent set on a wall's face never
## hits that wall.
const MOUTH_GAP: float = 2.0
## Where on the man's body the wind is felt, as shares of his height from his feet: a man half in the
## column takes part of the gust.
const BODY_SAMPLES: Array[float] = [0.1, 0.5, 0.9]
## How long the column is drawn in the editor, in px, where no ray runs.
const EDITOR_PREVIEW_LENGTH: float = 1200.0
## A share of the blow's direction this small, across or along, is rounding and counts as none.
const DIRECTION_SNAP: float = 0.0001

## The man it blows on.
@export var player: Player
## Plays Inhale Sound as the warning starts and Gust Sound as the gust does; with no stream, silent.
@export var sound: AudioStreamPlayer2D
@export var inhale_sound: AudioStream
@export var gust_sound: AudioStream

@export_group("Size")
## Width of the mouth and of the column it blows, in px. The look grows with it.
@export_range(16.0, 512.0, 1.0, "suffix:px") var width: float = 128.0:
	set(value):
		width = value
		_resize_lanes()
		queue_redraw()

@export_group("Strength")
## The wind's speed, in px/s, for a vent Reference Width wide. 600 is the run's top speed, so a man
## leaning against it falls straight.
@export_range(50.0, 3000.0, 10.0, "suffix:px/s") var base_pressure: float = 600.0
## The width at which the wind blows at Base Pressure, in px.
@export_range(16.0, 512.0, 1.0, "suffix:px") var reference_width: float = 128.0
## The weakest and the strongest wind any width gives, in px/s.
@export_range(0.0, 3000.0, 10.0, "suffix:px/s") var min_strength: float = 150.0
@export_range(0.0, 5000.0, 10.0, "suffix:px/s") var max_strength: float = 1500.0

@export_group("Timing")
## Seconds it rests, silent, between gusts.
@export_range(0.0, 20.0, 0.05, "suffix:s") var rest_time: float = 2.5
## Seconds it breathes in before a gust: the warning.
@export_range(0.1, 5.0, 0.05, "suffix:s") var warn_time: float = 1.0
## Seconds a gust lasts, ramps included.
@export_range(0.1, 20.0, 0.05, "suffix:s") var blow_time: float = 2.0
## Seconds a gust takes to rise to full strength, and to die down at its end.
@export_range(0.0, 2.0, 0.05, "suffix:s") var ramp_time: float = 0.25
## Seconds into its loop it starts, so vents side by side take turns.
@export_range(0.0, 30.0, 0.05, "suffix:s") var start_offset: float = 0.0
## When on, each rest lasts Rest Time give or take up to Rest Jitter, at random.
@export var random_rest: bool = false
@export_range(0.0, 10.0, 0.05, "suffix:s") var rest_jitter: float = 1.0

@export_group("Reach")
## The furthest a lane reaches with nothing in its way, in px: for the level, no end.
@export_range(100.0, 20000.0, 10.0, "suffix:px") var max_range: float = 8000.0
## About how wide each lane of the column is, in px: the narrower, the closer a shade follows what
## casts it, and the more rays each frame.
@export_range(4.0, 64.0, 1.0, "suffix:px") var lane_spacing: float = 16.0
## What stops a lane: the level's walls, the demons and the one-way platforms.
@export_flags_2d_physics var blocking_layers: int = 1 | 4 | 256

## Where it is in its loop, and for how long it has been there.
var _phase: Phase = Phase.REST
var _phase_elapsed: float = 0.0
## How long this phase lasts: Rest Time, or a jittered one, and the others as set.
var _phase_length: float = 0.0
## How far each lane reaches, in px from the mouth, as of the last physics frame of WARN or BLOW.
var _lane_lengths: PackedFloat32Array = PackedFloat32Array()
## Who it is to the man, so two vents blowing on him add up.
var _source: StringName = &""
## The ray query, kept, so no frame makes a new one.
var _query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.new()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## The man's height, in px, read once from his collision box.
var _body_height: float = 0.0


func _ready() -> void:
	_resize_lanes()
	if Engine.is_editor_hint():
		return
	assert(player != null, "WindVent: assign the Player it blows on.")
	_source = StringName("wind_vent_%d" % get_instance_id())
	_rng.randomize()
	_query.collision_mask = blocking_layers
	_body_height = _read_body_height()
	_enter(Phase.REST)
	_advance(start_offset)


func _exit_tree() -> void:
	if not Engine.is_editor_hint() and is_instance_valid(player):
		player.clear_wind(_source)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_advance(delta)
	if _phase != Phase.REST:
		_cast_lanes()
	_blow_on_the_man()


## In the editor, the column's sides for EDITOR_PREVIEW_LENGTH px, so it can be aimed.
func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var half: float = width / 2.0
	var colour: Color = Color(0.6, 0.85, 1.0, 0.5)
	draw_line(Vector2(-half, 0.0), Vector2(-half, -EDITOR_PREVIEW_LENGTH), colour, 2.0)
	draw_line(Vector2(half, 0.0), Vector2(half, -EDITOR_PREVIEW_LENGTH), colour, 2.0)
	draw_line(Vector2(0.0, -80.0), Vector2(0.0, -200.0), colour, 3.0)
	draw_line(Vector2(0.0, -200.0), Vector2(-20.0, -170.0), colour, 3.0)
	draw_line(Vector2(0.0, -200.0), Vector2(20.0, -170.0), colour, 3.0)


func get_phase() -> Phase:
	return _phase


## How far through its phase it is, 0 to 1.
func get_phase_progress() -> float:
	return clampf(_phase_elapsed / maxf(_phase_length, 0.001), 0.0, 1.0)


## How much of its full strength it blows now, 0 to 1: 0 but in BLOW, where it ramps up and down.
func get_blow_share() -> float:
	if _phase != Phase.BLOW or ramp_time <= 0.0:
		return 1.0 if _phase == Phase.BLOW else 0.0
	var up: float = _phase_elapsed / ramp_time
	var down: float = (_phase_length - _phase_elapsed) / ramp_time
	return clampf(minf(up, down), 0.0, 1.0)


## The wind's full speed for its width, in px/s.
func get_strength() -> float:
	return clampf(base_pressure * reference_width / width, min_strength, max_strength)


## Which way it blows, in the world, with the rounding of a quarter turn taken off.
func get_blow_direction() -> Vector2:
	var direction: Vector2 = -global_transform.y.normalized()
	if absf(direction.x) < DIRECTION_SNAP:
		direction.x = 0.0
	if absf(direction.y) < DIRECTION_SNAP:
		direction.y = 0.0
	return direction.normalized()


func get_lane_count() -> int:
	return _lane_lengths.size()


## The middle of lane, across the mouth, in px from its centre.
func get_lane_center(lane: int) -> float:
	var lane_width: float = width / get_lane_count()
	return -width / 2.0 + lane_width * (lane + 0.5)


## How far lane reaches from the mouth, in px, as of the last frame it breathed.
func get_lane_length(lane: int) -> float:
	return _lane_lengths[lane]


## The wind it puts on a point in the world now, in px/s: its own if the point is in a lane, short
## of what stops it, and nothing otherwise.
func get_wind_at(point: Vector2) -> Vector2:
	if _phase != Phase.BLOW or not _reaches(point):
		return Vector2.ZERO
	return get_blow_direction() * get_strength() * get_blow_share()


## Moves the loop on by time seconds, one phase after another.
func _advance(time: float) -> void:
	_phase_elapsed += time
	while _phase_elapsed >= _phase_length:
		var spare: float = _phase_elapsed - _phase_length
		match _phase:
			Phase.REST:
				_enter(Phase.WARN)
			Phase.WARN:
				_enter(Phase.BLOW)
			Phase.BLOW:
				_enter(Phase.REST)
		_phase_elapsed = spare


func _enter(phase: Phase) -> void:
	var was_blowing: bool = _phase == Phase.BLOW
	_phase = phase
	_phase_elapsed = 0.0
	match phase:
		Phase.REST:
			var jitter: float = _rng.randf_range(-rest_jitter, rest_jitter) if random_rest else 0.0
			_phase_length = maxf(rest_time + jitter, 0.05)
			if was_blowing:
				blow_ended.emit()
		Phase.WARN:
			_phase_length = warn_time
			_play(inhale_sound)
			warning_started.emit()
		Phase.BLOW:
			_phase_length = blow_time
			_play(gust_sound)
			blow_started.emit()


func _play(stream: AudioStream) -> void:
	if sound == null or stream == null:
		return
	sound.stream = stream
	sound.play()


## One ray down the middle of each lane, from the mouth to the first thing in its way.
func _cast_lanes() -> void:
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var direction: Vector2 = get_blow_direction()
	for lane: int in get_lane_count():
		var start: Vector2 = to_global(Vector2(get_lane_center(lane), -MOUTH_GAP))
		_query.from = start
		_query.to = start + direction * max_range
		var hit: Dictionary = space.intersect_ray(_query)
		_lane_lengths[lane] = max_range if hit.is_empty() \
				else start.distance_to(hit.position) + MOUTH_GAP


## Puts on the man the share of the gust his body is in, or takes it off.
func _blow_on_the_man() -> void:
	if not is_instance_valid(player):
		return
	if _phase != Phase.BLOW:
		player.clear_wind(_source)
		return
	var felt: int = 0
	for share: float in BODY_SAMPLES:
		if _reaches(player.global_position + Vector2.UP * _body_height * share):
			felt += 1
	var wind: Vector2 = get_blow_direction() * get_strength() * get_blow_share()
	player.set_wind(_source, wind * felt / BODY_SAMPLES.size())


## True if point is in a lane and short of what stops it.
func _reaches(point: Vector2) -> bool:
	var local: Vector2 = to_local(point)
	var along: float = -local.y
	if along < 0.0 or absf(local.x) > width / 2.0:
		return false
	var lane: int = mini(int((local.x + width / 2.0) / (width / get_lane_count())), get_lane_count() - 1)
	return along <= _lane_lengths[lane]


func _resize_lanes() -> void:
	var count: int = maxi(1, ceili(width / lane_spacing))
	_lane_lengths.resize(count)
	_lane_lengths.fill(max_range)


## The height of the man's collision box, in px; 96 if he has none to read.
func _read_body_height() -> float:
	var box: CollisionShape2D = player.get_node_or_null(^"CollisionShape2D") as CollisionShape2D
	if box == null or box.shape == null:
		return 96.0
	return box.shape.get_rect().size.y
