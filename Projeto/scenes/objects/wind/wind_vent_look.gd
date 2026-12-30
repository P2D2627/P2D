@tool
class_name WindVentLook
extends Node2D

## How a WindVent looks: a pile of rocks round its mouth, behind the floor, and the air.

## About how many motes and streaks per lane per this many px of column; at most MAX_MOTES in all.
const MOTE_SPACING: float = 160.0
const MAX_MOTES: int = 360
const PEBBLE_COUNT: int = 7
## How many fading dots trail each particle.
const TRAIL_DOTS: int = 2
const COLUMN_SHADER: Shader = preload("res://scenes/objects/wind/wind_column.gdshader")
## The px the shader divides along and lengths by, to fit them in a vertex colour.
const LENGTH_SCALE: float = 8192.0
const FLOW_WRAP: float = 65536.0
const BASE_TEXTURE: Texture2D = preload("res://assets/sprites/wind/wind_vent_base.png")
const RAMP_SHADER: Shader = preload("res://scenes/others/shaders/color_ramp.gdshader")
## The level's walls, which the pile is set against.
const WALL_MASK: int = 1
## How far behind its mouth a vent looks for the rock it stands on, in px.
const MAX_GAP: float = 200.0

@export var vent: WindVent

@export_group("Body")
## The pile's width, as a share of the mouth's, and how far its foot sinks behind the floor, in px.
@export_range(0.5, 4.0, 0.05) var base_width_share: float = 1.8
@export_range(0.0, 60.0, 1.0, "suffix:px") var base_sink: float = 14.0
## The colour of the pebbles that hop round the mouth before a gust.
@export var rim_colour: Color = Color(0.13, 0.1, 0.1)
## How far the pile shakes at the end of the warning, in px.
@export_range(0.0, 12.0, 0.5, "suffix:px") var shake: float = 3.0

@export_group("Suction")
@export var dust_colour: Color = Color(0.86, 0.8, 0.7, 0.85)
## How long the trail behind each mote is, in px, and how thick, as it is sucked in.
@export_range(0.0, 200.0, 1.0, "suffix:px") var dust_trail: float = 30.0
@export_range(1.0, 12.0, 0.5, "suffix:px") var dust_size: float = 6.0
## How fast the motes are sucked in, in px/s, at the start of the warning and at its end.
@export_range(0.0, 3000.0, 10.0, "suffix:px/s") var suck_speed_start: float = 120.0
@export_range(0.0, 3000.0, 10.0, "suffix:px/s") var suck_speed_end: float = 1100.0
## How high the pebbles hop at the end of the warning, in px.
@export_range(0.0, 40.0, 1.0, "suffix:px") var pebble_hop: float = 14.0

@export_group("Gust")
@export var streak_colour: Color = Color(0.85, 0.9, 0.95, 0.45)
## How wide each particle of air is, and how long the trail of dots behind it, in px.
@export_range(1.0, 16.0, 0.5, "suffix:px") var particle_size: float = 7.0
@export_range(4.0, 400.0, 1.0, "suffix:px") var streak_length: float = 90.0
## How much faster than the wind the particles run.
@export_range(0.5, 4.0, 0.05) var streak_speed_share: float = 1.6

@export_group("Read from afar")
## In the warning the dust runs out the way it will blow, not in to the mouth, and shows in the dark.
@export var warn_flows_out: bool = false
## Off, the heat column is not drawn: for long lanes, where it fills the screen.
@export var draw_column: bool = true

@export_group("Column")
## The palette's colours of the strands' light cores and of their bodies.
@export var light_from: StringName = &"lightning"
@export var body_from: StringName = &"fill"
@export_range(0.0, 1.0, 0.01) var body_alpha: float = 0.05
@export_range(0.0, 1.0, 0.01) var light_alpha: float = 0.2
## How far apart the strands run across the column, in px.
@export_range(8.0, 200.0, 1.0, "suffix:px") var strand_spacing: float = 32.0
## The share of the width, on each side, kept free of strands, so none runs along a side.
@export_range(0.0, 0.45, 0.01) var strand_margin: float = 0.2
## How far the heat bends what is behind, in px.
@export_range(0.0, 40.0, 0.5, "suffix:px") var heat_px: float = 7.0
## How fast the air runs out in a gust; while it inhales it runs in at Suck Speed.
@export_range(0.0, 4000.0, 10.0, "suffix:px/s") var heat_speed: float = 900.0
## The palette's colour the mouth glows as the warning ends, and how far up the column, in px.
@export var glow_from: StringName = &"fire"
@export_range(0.0, 600.0, 1.0, "suffix:px") var glow_reach: float = 160.0
## Drawn over the world, so the screen it bends already holds everything behind it.
@export_range(0, 4096, 1) var column_z: int = 3000

## Each mote: which lane, how far up it (px from the mouth), how far off its middle across.
var _lanes: PackedInt32Array = PackedInt32Array()
var _along: PackedFloat32Array = PackedFloat32Array()
var _across: PackedFloat32Array = PackedFloat32Array()
var _pace: PackedFloat32Array = PackedFloat32Array()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _time: float = 0.0
var _last_phase: WindVent.Phase = WindVent.Phase.REST
## The pile of rocks, and where it sits when it does not shake.
var _base: Sprite2D
var _base_rest: Vector2 = Vector2.ZERO
## How far behind the mouth the rock is, in px, measured once in play; -1 until then.
var _gap: float = -1.0
## Where the air is drawn from: the pile's middle when the pile is behind the mouth, else the mouth.
var _air_start: float = 0.0
## The column: a quad a lane, and the copy of the screen under it that it bends.
var _column: Polygon2D
var _column_copy: BackBufferCopy
var _column_points: PackedVector2Array = PackedVector2Array()
var _column_places: PackedColorArray = PackedColorArray()
var _column_material: ShaderMaterial
## How far the air in the column has moved from the mouth, in px.
var _flow: float = 0.0


func _ready() -> void:
	_rng.randomize()
	if vent == null:
		vent = get_parent() as WindVent
	if vent != null:
		_make_base()
	if not Engine.is_editor_hint() and draw_column:
		_make_column()
	if warn_flows_out:
		# Its dust reads in the dark, like a light.
		var unshaded: CanvasItemMaterial = CanvasItemMaterial.new()
		unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = unshaded


func _process(delta: float) -> void:
	_time += delta
	if Engine.is_editor_hint() or vent == null:
		if _base != null and vent != null:
			_fit_base()
		queue_redraw()
		return
	if _gap < 0.0:
		_gap = _measure_gap()
		if _base != null:
			_fit_base()
	if not _may_be_on_screen():
		_rest_off_screen()
		return
	var phase: WindVent.Phase = vent.get_phase()
	if phase != _last_phase:
		_scatter(phase)
		_last_phase = phase
	_move_motes(phase, delta)
	_shake_base(vent.get_phase_progress() if phase == WindVent.Phase.WARN else 0.0)
	_shape_column(phase, delta)
	queue_redraw()


## True while its pile, or its air blown as far as it could go, is on the screen.
func _may_be_on_screen() -> bool:
	var half: float = vent.width * maxf(base_width_share, 1.0) / 2.0 + particle_size
	return _view_in_local().intersects(Rect2(-half, -vent.max_range, 2.0 * half, vent.max_range + MAX_GAP))


## Off the screen it moves and draws nothing; its air starts over once it comes on.
func _rest_off_screen() -> void:
	if _last_phase == WindVent.Phase.REST:
		return
	_last_phase = WindVent.Phase.REST
	_scatter(WindVent.Phase.REST)
	if _column != null:
		_column.visible = false
		_column_copy.visible = false
	queue_redraw()


func _draw() -> void:
	if vent == null:
		return
	var phase: WindVent.Phase = WindVent.Phase.REST if Engine.is_editor_hint() else vent.get_phase()
	var warning: float = vent.get_phase_progress() if phase == WindVent.Phase.WARN else 0.0
	if phase == WindVent.Phase.WARN:
		_draw_pebbles(warning)
		# The trail is behind each mote: toward the mouth when it flows out, else on the far side.
		var trail: float = dust_trail * (0.4 + warning)
		_draw_motes(dust_colour, 0.35 + 0.65 * warning, dust_size, trail if warn_flows_out else -trail)
	elif phase == WindVent.Phase.BLOW:
		_draw_motes(streak_colour, vent.get_blow_share(), particle_size, streak_length)


## The pile of rocks, coloured by the level's ramp.
func _make_base() -> void:
	_base = Sprite2D.new()
	_base.texture = BASE_TEXTURE
	var palette: LevelPalette = LevelPalette.of(self)
	var ramp: ShaderMaterial = ShaderMaterial.new()
	ramp.shader = RAMP_SHADER
	ramp.set_shader_parameter("ramp", palette.ramp)
	ramp.set_shader_parameter("reverse", palette.reverse)
	_base.material = ramp
	# Behind the pebbles and the air, which the Look draws itself.
	_base.show_behind_parent = true
	add_child(_base)
	_fit_base()


## The pile as wide as Base Width Share of the mouth, its foot Base Sink into the rock, behind the floor's rim.
func _fit_base() -> void:
	var scale_share: float = vent.width * base_width_share / BASE_TEXTURE.get_width()
	_base.scale = Vector2.ONE * scale_share
	_base_rest = Vector2(0.0, maxf(_gap, 0.0) + base_sink - _base_height() / 2.0)
	_base.position = _base_rest
	_air_start = maxf(_base_rest.y, 0.0)


func _base_height() -> float:
	return BASE_TEXTURE.get_height() * vent.width * base_width_share / BASE_TEXTURE.get_width()


## How far behind the mouth the level's rock is, in px: 0 if none within MAX_GAP.
func _measure_gap() -> float:
	var back: Vector2 = global_transform.y.normalized()
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
			global_position - back * 4.0, global_position + back * MAX_GAP, WALL_MASK)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return 0.0
	return maxf((hit.position - global_position).dot(back), 0.0)


## The pile shaking harder as the warning ends.
func _shake_base(warning: float) -> void:
	if _base == null:
		return
	var offset: Vector2 = Vector2(sin(_time * 61.0), cos(_time * 47.0)) * shake * warning * warning
	_base.position = _base_rest + offset


## Pebbles hopping on the pile round the mouth, higher and quicker as the warning ends.
func _draw_pebbles(warning: float) -> void:
	var w: float = vent.width
	var top: float = _base_rest.y - _base_height() * 0.35
	for i: int in PEBBLE_COUNT:
		var x: float = lerpf(-w * 0.6, w * 0.6, (i + 0.5) / PEBBLE_COUNT)
		var hop: float = absf(sin(_time * (9.0 + i * 1.7) + i)) * pebble_hop * warning * warning
		var y: float = top - hop
		draw_circle(Vector2(x, y), 2.5, rim_colour.lightened(0.25))


## Every mote short of its lane's end and near the screen: a round particle with a trail of dots.
func _draw_motes(colour: Color, alpha: float, size: float, tail: float) -> void:
	# A see-through colour draws nothing: skip the motes.
	if alpha <= 0.0 or colour.a <= 0.0:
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
		var head: Vector2 = Vector2(x, _air_start - along)
		if not view.has_point(head):
			continue
		draw_circle(head, size / 2.0, tint)
		# Its trail: smaller, fainter dots behind it, never back past the mouth.
		for dot: int in range(1, TRAIL_DOTS + 1):
			var share: float = float(dot) / (TRAIL_DOTS + 1)
			var back: float = along - tail * share
			if back < 0.0:
				break
			draw_circle(Vector2(x, _air_start - back), size / 2.0 * (1.0 - share * 0.6), Color(tint, tint.a * (1.0 - share)))


## Motes in the sucking or the blowing all up the column, as a phase starts.
func _scatter(phase: WindVent.Phase) -> void:
	_lanes.clear()
	_along.clear()
	_across.clear()
	_pace.clear()
	if phase == WindVent.Phase.REST:
		return
	var lane_width: float = vent.width / vent.get_lane_count()
	var far: float = _far_enough()
	for lane: int in vent.get_lane_count():
		var length: float = minf(vent.get_lane_length(lane), far)
		var count: int = maxi(1, ceili(length / MOTE_SPACING))
		for _mote: int in count:
			if _along.size() >= MAX_MOTES:
				return
			_lanes.append(lane)
			_along.append(_rng.randf_range(0.0, length))
			_across.append(_rng.randf_range(-lane_width, lane_width) * 0.4)
			_pace.append(_rng.randf_range(0.7, 1.3))


## Sucked in toward the mouth in WARN, each mote back at its lane's end once in; blown out in BLOW.
func _move_motes(phase: WindVent.Phase, delta: float) -> void:
	if phase == WindVent.Phase.REST:
		return
	var lengths: PackedFloat32Array = PackedFloat32Array()
	var far: float = _far_enough()
	for lane: int in vent.get_lane_count():
		lengths.append(minf(vent.get_lane_length(lane), far))
	if phase == WindVent.Phase.WARN:
		var speed: float = lerpf(suck_speed_start, suck_speed_end, vent.get_phase_progress())
		for i: int in _along.size():
			var length: float = lengths[_lanes[i]]
			if warn_flows_out:
				_along[i] = fposmod(_along[i] + speed * _pace[i] * delta, maxf(length, 1.0))
				continue
			_along[i] -= speed * _pace[i] * delta
			if _along[i] < 0.0:
				_along[i] += length
	elif phase == WindVent.Phase.BLOW:
		var speed: float = vent.get_strength() * streak_speed_share
		for i: int in _along.size():
			_along[i] += speed * _pace[i] * delta
			var length: float = lengths[_lanes[i]]
			if _along[i] > length:
				_along[i] = fposmod(_along[i], maxf(length, 1.0))


## How far up the column a mote may go before it starts over.
func _far_enough() -> float:
	var view: Rect2 = _view_in_local()
	return clampf(-view.position.y + view.size.length(), MOTE_SPACING, vent.max_range)


## The column's copy of the screen and its quads, over the world, coloured from the level's palette.
func _make_column() -> void:
	var palette: LevelPalette = LevelPalette.of(self)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = COLUMN_SHADER
	material.set_shader_parameter("light_colour", palette.pick(light_from))
	material.set_shader_parameter("body_colour", palette.pick(body_from))
	material.set_shader_parameter("body_alpha", body_alpha)
	material.set_shader_parameter("light_alpha", light_alpha)
	material.set_shader_parameter("strand_spacing", strand_spacing)
	material.set_shader_parameter("strand_margin", strand_margin)
	material.set_shader_parameter("column_width", vent.width)
	material.set_shader_parameter("heat_px", heat_px)
	material.set_shader_parameter("glow_colour", palette.pick(glow_from))
	material.set_shader_parameter("glow_reach", glow_reach)
	_column_material = material
	# A copy of only the column's rect came out empty in the compatibility renderer: the whole screen, then.
	_column_copy = BackBufferCopy.new()
	_column_copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	_column = Polygon2D.new()
	_column.material = material
	for item: Node2D in [_column_copy, _column]:
		item.z_as_relative = false
		item.z_index = column_z
		item.visible = false
		add_child(item)


## While it inhales or blows, on screen, and if its wind is drawn at all: a quad a lane, as far as each reaches.
func _shape_column(phase: WindVent.Phase, delta: float) -> void:
	if _column == null:
		return
	var share: float = 0.0
	var glow: float = 0.0
	if phase == WindVent.Phase.BLOW:
		share = vent.get_blow_share()
		glow = clampf(1.0 - vent.get_phase_progress() * 4.0, 0.0, 1.0)
		_flow += heat_speed * delta
	elif phase == WindVent.Phase.WARN:
		var warning: float = vent.get_phase_progress()
		share = warning * warning
		glow = share
		_flow -= lerpf(suck_speed_start, suck_speed_end, warning) * delta
	var shown: bool = share > 0.0 and streak_colour.a > 0.0
	var count: int = vent.get_lane_count()
	var reach: float = _far_enough()
	var longest: float = 0.0
	if shown:
		for lane: int in count:
			longest = maxf(longest, minf(vent.get_lane_length(lane), reach))
		var box: Rect2 = Rect2(-vent.width / 2.0, -longest, vent.width, longest)
		# Each column copies the whole screen: one off it costs that for nothing.
		shown = box.intersects(_view_in_local())
	_column.visible = shown
	_column_copy.visible = shown
	if not shown:
		return
	# Kept small, so the shader's floats stay sharp after a long play: a jump once in minutes of wind.
	_flow = fposmod(_flow, FLOW_WRAP)
	_column_material.set_shader_parameter("flow_offset", _flow)
	_column_material.set_shader_parameter("glow", glow)
	if _column_points.size() != count * 4:
		_column_points.resize(count * 4)
		_column_places.resize(count * 4)
		var quads: Array = []
		for lane: int in count:
			quads.append(PackedInt32Array([lane * 4, lane * 4 + 1, lane * 4 + 2, lane * 4 + 3]))
		_column.polygons = quads
	var lane_width: float = vent.width / count
	for lane: int in count:
		var length: float = minf(vent.get_lane_length(lane), reach)
		var left: float = -vent.width / 2.0 + lane * lane_width
		var from: float = float(lane) / count
		var to: float = float(lane + 1) / count
		var end: float = (length + _air_start) / LENGTH_SCALE
		_column_points[lane * 4] = Vector2(left, _air_start)
		_column_points[lane * 4 + 1] = Vector2(left + lane_width, _air_start)
		_column_points[lane * 4 + 2] = Vector2(left + lane_width, -length)
		_column_points[lane * 4 + 3] = Vector2(left, -length)
		_column_places[lane * 4] = Color(from, 0.0, end, share)
		_column_places[lane * 4 + 1] = Color(to, 0.0, end, share)
		_column_places[lane * 4 + 2] = Color(to, end, end, share)
		_column_places[lane * 4 + 3] = Color(from, end, end, share)
	_column.polygon = _column_points
	_column.vertex_colors = _column_places


## The screen, in the vent's own space, as the box that holds its four corners.
func _view_in_local() -> Rect2:
	var to_world: Transform2D = get_viewport().get_canvas_transform().affine_inverse()
	var screen: Rect2 = get_viewport_rect()
	var to_local: Transform2D = get_global_transform().affine_inverse() * to_world
	var box: Rect2 = Rect2(to_local * screen.position, Vector2.ZERO)
	box = box.expand(to_local * Vector2(screen.end.x, screen.position.y))
	box = box.expand(to_local * screen.end)
	return box.expand(to_local * Vector2(screen.position.x, screen.end.y))
