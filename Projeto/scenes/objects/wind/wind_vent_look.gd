@tool
class_name WindVentLook
extends Node2D

## How a WindVent looks, drawn: a placeholder cone of stone, as wide as its mouth, and the air.
## In WARN, motes of dust and ash all along the column are sucked into the mouth, faster and thicker
## as the gust nears, so the man sees it coming wherever he is in the column, the vent on screen or
## not, and pebbles hop round the mouth while the cone shakes. In BLOW, streaks of air run out of the
## mouth up each lane, cut where the lane is stopped. It is drawn in the vent's own space, so a child
## of it with no offset; only the motes near the screen are drawn.

## About how many motes and streaks per lane per this many px of column; at most MAX_MOTES in all.
const MOTE_SPACING: float = 160.0
const MAX_MOTES: int = 360
const PEBBLE_COUNT: int = 7

@export var vent: WindVent

@export_group("Body")
@export var stone_colour: Color = Color(0.32, 0.27, 0.25)
@export var rim_colour: Color = Color(0.13, 0.1, 0.1)
## The cone's height, as a share of the mouth's width.
@export_range(0.2, 2.0, 0.05) var height_share: float = 0.6
## How far the cone shakes at the end of the warning, in px.
@export_range(0.0, 12.0, 0.5, "suffix:px") var shake: float = 3.0

@export_group("Suction")
@export var dust_colour: Color = Color(0.86, 0.8, 0.7, 0.85)
## How long the trail behind each mote is, in px, and how thick, as it is sucked in.
@export_range(0.0, 200.0, 1.0, "suffix:px") var dust_trail: float = 30.0
@export_range(1.0, 12.0, 0.5, "suffix:px") var dust_size: float = 4.0
## How fast the motes are sucked in, in px/s, at the start of the warning and at its end.
@export_range(0.0, 3000.0, 10.0, "suffix:px/s") var suck_speed_start: float = 120.0
@export_range(0.0, 3000.0, 10.0, "suffix:px/s") var suck_speed_end: float = 1100.0
## How high the pebbles hop at the end of the warning, in px.
@export_range(0.0, 40.0, 1.0, "suffix:px") var pebble_hop: float = 14.0

@export_group("Gust")
@export var streak_colour: Color = Color(0.85, 0.9, 0.95, 0.45)
## How long each streak of air is, in px, and how much faster than the wind it runs.
@export_range(4.0, 400.0, 1.0, "suffix:px") var streak_length: float = 90.0
@export_range(0.5, 4.0, 0.05) var streak_speed_share: float = 1.6

## Each mote: which lane, how far up it (px from the mouth), how far off its middle across, and a
## share of speed of its own.
var _lanes: PackedInt32Array = PackedInt32Array()
var _along: PackedFloat32Array = PackedFloat32Array()
var _across: PackedFloat32Array = PackedFloat32Array()
var _pace: PackedFloat32Array = PackedFloat32Array()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _time: float = 0.0
var _last_phase: WindVent.Phase = WindVent.Phase.REST


func _ready() -> void:
	_rng.randomize()
	if vent == null:
		vent = get_parent() as WindVent


func _process(delta: float) -> void:
	_time += delta
	if Engine.is_editor_hint() or vent == null:
		queue_redraw()
		return
	var phase: WindVent.Phase = vent.get_phase()
	if phase != _last_phase:
		_scatter(phase)
		_last_phase = phase
	_move_motes(phase, delta)
	queue_redraw()


func _draw() -> void:
	if vent == null:
		return
	var phase: WindVent.Phase = WindVent.Phase.REST if Engine.is_editor_hint() else vent.get_phase()
	var warning: float = vent.get_phase_progress() if phase == WindVent.Phase.WARN else 0.0
	_draw_body(warning)
	if phase == WindVent.Phase.WARN:
		_draw_pebbles(warning)
		# Sucked in, the trail is on the far side, where each mote comes from.
		_draw_motes(dust_colour, 0.35 + 0.65 * warning, dust_size, -dust_trail * (0.4 + warning))
	elif phase == WindVent.Phase.BLOW:
		_draw_motes(streak_colour, vent.get_blow_share(), 2.0, streak_length)


## The cone below the mouth, shaking harder as the warning ends, and the dark rim of the mouth.
func _draw_body(warning: float) -> void:
	var w: float = vent.width
	var h: float = w * height_share
	var offset: Vector2 = Vector2.ZERO
	if warning > 0.0:
		offset = Vector2(sin(_time * 61.0), cos(_time * 47.0)) * shake * warning * warning
	var cone: PackedVector2Array = PackedVector2Array([
		offset + Vector2(-w * 0.55, 0.0), offset + Vector2(w * 0.55, 0.0),
		offset + Vector2(w * 1.1, h), offset + Vector2(-w * 1.1, h)])
	draw_colored_polygon(cone, stone_colour)
	draw_line(offset + Vector2(-w * 0.5, 2.0), offset + Vector2(w * 0.5, 2.0), rim_colour, 6.0)


## Pebbles hopping round the mouth, higher and quicker as the warning ends.
func _draw_pebbles(warning: float) -> void:
	var w: float = vent.width
	for i: int in PEBBLE_COUNT:
		var x: float = lerpf(-w * 0.9, w * 0.9, (i + 0.5) / PEBBLE_COUNT)
		var hop: float = absf(sin(_time * (9.0 + i * 1.7) + i)) * pebble_hop * warning * warning
		var y: float = absf(x) / (w * 1.1) * w * height_share - 3.0 - hop
		draw_rect(Rect2(x - 2.5, y - 2.5, 5.0, 5.0), rim_colour.lightened(0.25))


## Every mote short of its lane's end and near the screen: a dot, or a streak trailing tail px back
## toward the mouth, or away from it with a tail below 0. alpha scales the colour.
func _draw_motes(colour: Color, alpha: float, size: float, tail: float) -> void:
	if alpha <= 0.0:
		return
	var tint: Color = Color(colour, colour.a * alpha)
	var view: Rect2 = _view_in_local().grow(streak_length)
	for i: int in _along.size():
		var lane: int = _lanes[i]
		if lane >= vent.get_lane_count():
			continue
		var along: float = _along[i]
		if along > vent.get_lane_length(lane):
			continue
		var x: float = vent.get_lane_center(lane) + _across[i]
		var head: Vector2 = Vector2(x, -along)
		if not view.has_point(head):
			continue
		if tail == 0.0:
			draw_rect(Rect2(head - Vector2.ONE * size / 2.0, Vector2.ONE * size), tint)
		else:
			draw_line(head, Vector2(x, -maxf(along - tail, 0.0)), tint, size)


## Motes in the sucking or the blowing all up the column, as a phase starts.
func _scatter(phase: WindVent.Phase) -> void:
	_lanes.clear()
	_along.clear()
	_across.clear()
	_pace.clear()
	if phase == WindVent.Phase.REST:
		return
	var lane_width: float = vent.width / vent.get_lane_count()
	for lane: int in vent.get_lane_count():
		var length: float = minf(vent.get_lane_length(lane), _far_enough())
		var count: int = maxi(1, ceili(length / MOTE_SPACING))
		for _mote: int in count:
			if _along.size() >= MAX_MOTES:
				return
			_lanes.append(lane)
			_along.append(_rng.randf_range(0.0, length))
			_across.append(_rng.randf_range(-lane_width, lane_width) * 0.4)
			_pace.append(_rng.randf_range(0.7, 1.3))


## Sucked in toward the mouth in WARN, each mote back at its lane's end once in; blown out in BLOW,
## each streak back at the mouth once past its lane's end.
func _move_motes(phase: WindVent.Phase, delta: float) -> void:
	if phase == WindVent.Phase.WARN:
		var speed: float = lerpf(suck_speed_start, suck_speed_end, vent.get_phase_progress())
		for i: int in _along.size():
			_along[i] -= speed * _pace[i] * delta
			if _along[i] < 0.0:
				_along[i] += minf(vent.get_lane_length(_lanes[i]), _far_enough())
	elif phase == WindVent.Phase.BLOW:
		var speed: float = vent.get_strength() * streak_speed_share
		for i: int in _along.size():
			_along[i] += speed * _pace[i] * delta
			var length: float = vent.get_lane_length(_lanes[i])
			if _along[i] > minf(length, _far_enough()):
				_along[i] = fposmod(_along[i], maxf(minf(length, _far_enough()), 1.0))


## How far up the column a mote may go before it starts over: past the screen there is no one to see
## it, so motes are kept within a few screens of the mouth's side of the view.
func _far_enough() -> float:
	var view: Rect2 = _view_in_local()
	return clampf(-view.position.y + view.size.length(), MOTE_SPACING, vent.max_range)


## The screen, in the vent's own space, as the box that holds its four corners.
func _view_in_local() -> Rect2:
	var to_world: Transform2D = get_viewport().get_canvas_transform().affine_inverse()
	var screen: Rect2 = get_viewport_rect()
	var to_local: Transform2D = get_global_transform().affine_inverse() * to_world
	var box: Rect2 = Rect2(to_local * screen.position, Vector2.ZERO)
	box = box.expand(to_local * Vector2(screen.end.x, screen.position.y))
	box = box.expand(to_local * screen.end)
	return box.expand(to_local * Vector2(screen.position.x, screen.end.y))
