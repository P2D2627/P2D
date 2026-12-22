class_name SceneFraming
extends Node

signal released(source: StringName)

enum Shot {
	NONE,
	PULL_BACK,
	PAIR,
	ENDING,
}

const GROUP: StringName = &"scene_framers"
const SETTINGS_PATH: NodePath = ^"/root/Settings"
const FIGURE_PATH: NodePath = ^"Sprite"
const MOST_START_SPEED: float = 3.0

@export var camera: GameCamera
@export var bars: TalkFraming
@export var reduce_motion: bool = false

@export_group("Pull Back")
@export_range(1.0, 4.0, 0.05) var close_zoom: float = 3.0
@export_range(1.0, 30.0, 0.5, "suffix:s") var pull_back_time: float = 12.0

@export_group("Two Shot")
@export_range(1.0, 4.0, 0.05) var pair_max_zoom: float = 2.0
@export_range(0.25, 2.0, 0.05) var pair_min_zoom: float = 0.5
@export_range(0.1, 5.0, 0.05, "suffix:s") var enter_time: float = 1.2

@export_group("Room")
@export_range(0.0, 0.8, 0.005) var box_share: float = 0.46
@export_range(0.0, 200.0, 1.0, "suffix:px") var head_gap: float = 8.0
@export_range(0.0, 200.0, 1.0, "suffix:px") var feet_gap: float = 16.0
@export_range(0.0, 600.0, 1.0, "suffix:px") var side_gap: float = 96.0

@export_group("End")
@export_range(0.1, 5.0, 0.05, "suffix:s") var end_time: float = 1.0

var _shot: Shot = Shot.NONE
var _source: StringName = &""
var _starting: bool = false
var _other: Node2D = null
var _anchor: Vector2 = Vector2.ZERO
var _home_centre: Vector2 = Vector2.ZERO
var _home_zoom: float = 1.0
var _from_centre: Vector2 = Vector2.ZERO
var _from_zoom: float = 1.0
var _to_centre: Vector2 = Vector2.ZERO
var _to_zoom: float = 1.0
var _time: float = 0.0
var _move_time: float = 1.0
var _start_speed: float = 0.0
var _along: float = 0.0
var _along_rate: float = 0.0
var _settings: GameSettings


func _enter_tree() -> void:
	add_to_group(GROUP)
	_settings = get_node_or_null(SETTINGS_PATH) as GameSettings


func _ready() -> void:
	if _shot == Shot.NONE:
		set_physics_process(false)


func _physics_process(delta: float) -> void:
	if not _has_man():
		_finish()
		return
	if _starting:
		_starting = false
		_start_shot()
		return
	_time += delta
	var along: float = ease_from(_time / _move_time, _start_speed)
	_along_rate = (along - _along) / delta
	_along = along
	_place_along(along)
	if _time < _move_time:
		return
	if _shot == Shot.PAIR:
		set_physics_process(false)
	else:
		_finish()


func pull_back(source: StringName) -> bool:
	return _ask(source, Shot.PULL_BACK, null)


func frame_pair(source: StringName, other: Node2D) -> bool:
	return is_instance_valid(other) and _ask(source, Shot.PAIR, other)


func end_scene(source: StringName) -> void:
	if source != _source or _shot == Shot.NONE or _shot == Shot.ENDING:
		return
	if _starting:
		_finish()
		return
	var speed: float = 0.0
	if _shot == Shot.PULL_BACK and _along < 1.0:
		speed = _along_rate * end_time / (1.0 - _along)
	_shot = Shot.ENDING
	_start_move(_home_centre, _home_zoom, end_time, speed)
	set_physics_process(true)


func is_framing(source: StringName) -> bool:
	return _shot != Shot.NONE and source == _source


func frames(player: Node2D) -> bool:
	return _has_man() and camera.player == player


func get_room() -> Rect2:
	var screen: Vector2 = _screen()
	var bar_share: float = bars.bar_share if is_instance_valid(bars) else 0.0
	var top: float = screen.y * box_share + head_gap
	var bottom: float = maxf(top + 1.0, screen.y * (1.0 - bar_share) - feet_gap)
	return Rect2(side_gap, top, maxf(1.0, screen.x - 2.0 * side_gap), bottom - top)


func figure_rect(node: Node2D) -> Rect2:
	var figure: Node2D = null
	if node.has_method(&"get_figure"):
		figure = node.call(&"get_figure") as Node2D
	else:
		figure = node.get_node_or_null(FIGURE_PATH) as Node2D
	if is_instance_valid(figure):
		return TalkFraming.drawn_rect(figure)
	return Rect2(node.global_position, Vector2.ZERO)


static func centre_along(anchor: Vector2, from: Vector2, from_zoom: float, to: Vector2, to_zoom: float,
		along: float, zoom: float) -> Vector2:
	var on_screen: Vector2 = ((anchor - from) * from_zoom).lerp((anchor - to) * to_zoom, along)
	return anchor - on_screen / zoom


static func ease_from(done: float, speed: float) -> float:
	var at: float = clampf(done, 0.0, 1.0)
	return clampf(speed, 0.0, MOST_START_SPEED) * TalkShot.carry_along(at) + at * at * (3.0 - 2.0 * at)


func _ask(source: StringName, shot: Shot, other: Node2D) -> bool:
	if _shot != Shot.NONE or not _has_man() or _reduces_motion():
		return false
	_source = source
	_shot = shot
	_other = other
	_starting = true
	set_physics_process(true)
	return true


func _start_shot() -> void:
	_home_centre = camera.get_home_centre()
	_home_zoom = camera.get_home_zoom()
	_anchor = camera.player.global_position
	camera.direct()
	var man: Rect2 = figure_rect(camera.player)
	if _shot == Shot.PULL_BACK:
		_place_at(_shot_centre(man, close_zoom), close_zoom)
		camera.reset_physics_interpolation()
		_start_move(_home_centre, _home_zoom, pull_back_time, 0.0)
		return
	var figures: Rect2 = man.merge(figure_rect(_other)) if is_instance_valid(_other) else man
	var level: float = TalkShot.zoom_to_fit(figures, get_room(), pair_max_zoom, pair_min_zoom)
	_start_move(_shot_centre(figures, level), level, enter_time, 0.0)


func _shot_centre(figures: Rect2, level: float) -> Vector2:
	var screen: Vector2 = _screen()
	var centre: Vector2 = TalkShot.centre_for(figures, get_room(), screen, level, 0.0)
	return camera.centre_to_show(Rect2(centre - screen / (2.0 * level), screen / level), level)


func _start_move(to_centre: Vector2, to_zoom: float, time: float, speed: float) -> void:
	_from_centre = camera.global_position
	_from_zoom = camera.zoom.x
	_to_centre = to_centre
	_to_zoom = to_zoom
	_time = 0.0
	_move_time = time
	_start_speed = speed
	_along = 0.0
	_along_rate = 0.0


func _place_along(along: float) -> void:
	var zoom: float = TalkShot.zoom_along(_from_zoom, _to_zoom, along)
	_place_at(centre_along(_anchor, _from_centre, _from_zoom, _to_centre, _to_zoom, along, zoom), zoom)


func _place_at(centre: Vector2, zoom: float) -> void:
	var screen: Vector2 = _screen()
	camera.global_position = camera.centre_to_show(Rect2(centre - screen / (2.0 * zoom), screen / zoom), zoom)
	camera.zoom = Vector2.ONE * zoom


func _finish() -> void:
	set_physics_process(false)
	if _shot == Shot.NONE:
		return
	if not _starting and is_instance_valid(camera):
		camera.release()
	var source: StringName = _source
	_shot = Shot.NONE
	_source = &""
	_starting = false
	_other = null
	released.emit(source)


func _has_man() -> bool:
	return is_instance_valid(camera) and is_instance_valid(camera.player)


func _reduces_motion() -> bool:
	return reduce_motion or (_settings != null and _settings.is_reduce_motion_on())


func _screen() -> Vector2:
	return camera.get_viewport_rect().size
